#!/bin/bash
# ================================================
#   Wireshark / TShark Capture Script
#   Captures ICMP and OpenFlow traffic
# ================================================

GREEN='\033[1;32m'
YELLOW='\033[1;33m'
BLUE='\033[1;34m'
NC='\033[0m'

mkdir -p screenshots results

echo -e "${BLUE}================================================${NC}"
echo -e "${BLUE}   Wireshark Capture for Delay Measurement${NC}"
echo -e "${BLUE}================================================${NC}"

# Check tshark is installed
if ! command -v tshark &> /dev/null; then
    echo -e "${YELLOW}tshark not found. Installing...${NC}"
    sudo apt install tshark -y
fi

echo -e "${YELLOW}Choose capture mode:${NC}"
echo "  1) Capture ICMP (ping) traffic"
echo "  2) Capture OpenFlow (controller) traffic"
echo "  3) Capture everything and save to file"
read -p "Enter choice [1-3]: " CHOICE

TIMESTAMP=$(date +%Y%m%d_%H%M%S)

case $CHOICE in
    1)
        echo -e "${GREEN}Capturing ICMP traffic on s1-eth1 for 30 seconds...${NC}"
        echo -e "${YELLOW}Run your ping tests now in another terminal!${NC}"
        sudo tshark -i s1-eth1 -f "icmp" -w "results/icmp_capture_${TIMESTAMP}.pcap" -a duration:30
        echo -e "${GREEN}Saved: results/icmp_capture_${TIMESTAMP}.pcap${NC}"
        ;;
    2)
        echo -e "${GREEN}Capturing OpenFlow traffic on lo (port 6653) for 30 seconds...${NC}"
        sudo tshark -i lo -f "tcp port 6653" -w "results/openflow_capture_${TIMESTAMP}.pcap" -a duration:30
        echo -e "${GREEN}Saved: results/openflow_capture_${TIMESTAMP}.pcap${NC}"
        ;;
    3)
        echo -e "${GREEN}Capturing all traffic on s1-eth1 for 60 seconds...${NC}"
        echo -e "${YELLOW}Run your full test suite now!${NC}"
        sudo tshark -i s1-eth1 -w "results/full_capture_${TIMESTAMP}.pcap" -a duration:60 &
        TSHARK_PID=$!

        # Also open Wireshark GUI if available
        if command -v wireshark &> /dev/null; then
            echo -e "${GREEN}Opening Wireshark GUI...${NC}"
            sudo wireshark -i s1-eth1 -k &
        fi

        wait $TSHARK_PID
        echo -e "${GREEN}Saved: results/full_capture_${TIMESTAMP}.pcap${NC}"
        ;;
    *)
        echo "Invalid choice."
        exit 1
        ;;
esac

echo ""
echo -e "${BLUE}To open the capture file in Wireshark:${NC}"
echo "  wireshark results/*.pcap"
echo ""
echo -e "${BLUE}Useful Wireshark Filters:${NC}"
echo "  ICMP only        : icmp"
echo "  OpenFlow only    : openflow_v4"
echo "  Ping replies     : icmp.type == 0"
echo "  Ping requests    : icmp.type == 8"
echo "  High delay pkts  : frame.time_delta > 0.1"
