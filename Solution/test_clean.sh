#!/bin/bash
# Colors
GREEN='\033[1;32m'
RED='\033[1;31m'
BLUE='\033[1;34m'
YELLOW='\033[1;33m'
NC='\033[0m'
PASS="✔"
FAIL="✖"

clear
echo -e "${BLUE}"
echo "==============================================="
echo "     NETWORK DELAY MEASUREMENT DASHBOARD"
echo "==============================================="
echo -e "${NC}"

# Clean Mininet
sudo mn -c > /dev/null 2>&1

# Start Ryu Controller
gnome-terminal -- bash -c "source ~/ryu-env/bin/activate && ryu-manager delay_monitor.py; exec bash" > /dev/null 2>&1
sleep 3

echo -e "${YELLOW}Initializing Network...${NC}"
sleep 1

# -------- TEST 1: Connectivity --------
echo -e "${YELLOW}Running Connectivity Test...${NC}"
PING_OUTPUT=$(sudo python3 - << 'PYEOF'
from mininet.net import Mininet
from mininet.topo import Topo
import importlib.util, sys

spec = importlib.util.spec_from_file_location("topology", "topology.py")
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)

from mininet.node import RemoteController
net = Mininet(topo=mod.MyTopo(), controller=RemoteController)
net.start()

# pingall
result = net.pingAll()
print(f"PINGALL_LOSS:{result}")

# h1 ping h2
h1 = net.get('h1')
h2 = net.get('h2')
h3 = net.get('h3')

out12 = h1.cmd('ping -c 3 ' + h2.IP())
print("PING_H1_H2:" + out12)

out13 = h1.cmd('ping -c 3 ' + h3.IP())
print("PING_H1_H3:" + out13)

net.stop()
PYEOF
)

echo ""
echo "-----------------------------------------------"
echo -e "${BLUE} TEST RESULTS ${NC}"
echo "-----------------------------------------------"

# Connectivity check
LOSS=$(echo "$PING_OUTPUT" | grep 'PINGALL_LOSS' | cut -d':' -f2 | tr -d ' ')
echo -n "Connectivity Test        : "
if [[ "$LOSS" == "0.0" || "$LOSS" == "0" ]]; then
    echo -e "${GREEN}${PASS} PASS${NC}"
    CONN_PASS=1
else
    echo -e "${RED}${FAIL} FAIL (loss=${LOSS}%)${NC}"
    CONN_PASS=0
fi

# Extract h1->h2 avg delay
D2=$(echo "$PING_OUTPUT" | grep -A 20 'PING_H1_H2' | grep 'rtt\|round-trip' | head -1 | awk -F'/' '{print $5}' | sed 's/[^0-9.]//g')

# Extract h1->h3 avg delay
D1=$(echo "$PING_OUTPUT" | grep -A 20 'PING_H1_H3' | grep 'rtt\|round-trip' | head -1 | awk -F'/' '{print $5}' | sed 's/[^0-9.]//g')

# -------- TEST 2: Same Switch (h1-h3) --------
echo -n "Same Switch Delay (h1-h3): "
if [[ ! -z "$D1" ]] && (( $(echo "$D1 < 5" | bc -l) )); then
    echo -e "${GREEN}${PASS} LOW (${D1} ms)${NC}"
    SAME_PASS=1
else
    echo -e "${RED}${FAIL} HIGH (${D1:-N/A} ms)${NC}"
    SAME_PASS=0
fi

# -------- TEST 3: Multi-Hop (h1-h2) --------
echo -n "Multi-Hop Delay (h1-h2)  : "
if [[ ! -z "$D2" ]] && (( $(echo "$D2 < 50" | bc -l) )); then
    echo -e "${GREEN}${PASS} NORMAL (${D2} ms)${NC}"
    HOP_PASS=1
else
    echo -e "${RED}${FAIL} HIGH (${D2:-N/A} ms)${NC}"
    HOP_PASS=0
fi

echo ""
echo -e "${YELLOW}Applying Artificial Delay...${NC}"

# -------- TEST 4: Delay Injection --------
DELAY_OUTPUT=$(sudo python3 - << 'PYEOF'
from mininet.net import Mininet
import importlib.util

spec = importlib.util.spec_from_file_location("topology", "topology.py")
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)

from mininet.node import RemoteController
net = Mininet(topo=mod.MyTopo(), controller=RemoteController)
net.start()

s1 = net.get('s1')
h1 = net.get('h1')
h2 = net.get('h2')

# Apply 100ms delay on s1-eth3
s1.cmd('tc qdisc del dev s1-eth3 root netem 2>/dev/null')
s1.cmd('tc qdisc add dev s1-eth3 root netem delay 100ms')

out = h1.cmd('ping -c 3 ' + h2.IP())
print("DELAY_PING:" + out)

net.stop()
PYEOF
)

D3=$(echo "$DELAY_OUTPUT" | grep -A 20 'DELAY_PING' | grep 'rtt\|round-trip' | head -1 | awk -F'/' '{print $5}' | sed 's/[^0-9.]//g')

echo -n "Delay Injection Test     : "
if [[ ! -z "$D3" ]] && (( $(echo "$D3 > 50" | bc -l) )); then
    echo -e "${GREEN}${PASS} SUCCESS (${D3} ms)${NC}"
    DELAY_PASS=1
else
    echo -e "${RED}${FAIL} FAILED (${D3:-N/A} ms)${NC}"
    DELAY_PASS=0
fi

echo ""
echo "-----------------------------------------------"
echo -e "${BLUE} FINAL STATUS ${NC}"
echo "-----------------------------------------------"

if [[ $CONN_PASS -eq 1 && $SAME_PASS -eq 1 && $HOP_PASS -eq 1 && $DELAY_PASS -eq 1 ]]; then
    echo -e "${GREEN} ALL TEST CASES PASSED ✔${NC}"
else
    echo -e "${RED} SOME TESTS FAILED ✖${NC}"
fi

echo ""
echo -e "${BLUE}===============================================${NC}"
