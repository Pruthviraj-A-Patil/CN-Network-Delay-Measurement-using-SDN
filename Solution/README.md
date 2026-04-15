# 🌐 Network Delay Measurement using SDN (Ryu + Mininet)

## 📌 Overview

This project implements a Software Defined Networking (SDN) based system to measure and analyze network delay. It uses the Ryu controller for network intelligence and Mininet for emulation.

The system evaluates delay at two levels:

* Between controller and switches
* Between hosts across different network paths

---

## 🧠 Key Features

* SDN-based forwarding using Ryu controller
* Real-time delay monitoring using OpenFlow Echo messages
* RTT measurement using ICMP (ping)
* Artificial delay injection using Linux traffic control (tc netem)
* Automated testing with pass/fail evaluation
* Packet-level verification using Wireshark

---

## 🖧 Network Topology

```
       h1
        |
       s1 ---- s2 ---- h2
        |
       h3
```

* h1 & h3 → Same switch (low delay path)
* h1 → h2 → Multi-hop path (higher delay)

---

## 📁 Project Files

* `topology.py` → Defines network structure
* `delay_monitor.py` → Ryu controller logic
* `test_clean.sh` → Automated test execution 
* `wireshark_capture.sh` → Packet capture tool 
* `results/` → Stores outputs and logs

---

## ⚙️ Requirements

* Ubuntu Linux
* Mininet
* Python 3.8
* Ryu Controller
* Wireshark / Tshark

---

## ▶️ How to Run

### Step 1: Start Controller

```
source ~/ryu-env/bin/activate
ryu-manager delay_monitor.py
```

### Step 2: Run Tests

```
chmod +x test_clean.sh
./test_clean.sh
```

---

## 🧪 Test Cases

| Test            | Description              | Expected              |
| --------------- | ------------------------ | --------------------- |
| Connectivity    | All hosts reachable      | 0% loss               |
| Same Switch     | h1 → h3                  | Very low delay        |
| Multi-Hop       | h1 → h2                  | Slightly higher delay |
| Delay Injection | Artificial delay applied | RTT increases         |

---

## 📊 Sample Output

```
Connectivity Test        : ✔ PASS
Same Switch Delay        : ✔ LOW (~0.09 ms)
Multi-Hop Delay          : ✔ NORMAL (~0.08 ms)
Delay Injection Test     : ✔ SUCCESS (~136 ms)

ALL TEST CASES PASSED ✔
```

---

## 🔍 Wireshark Analysis

Captured:

* ICMP packets (ping)
* OpenFlow control messages

Filters:

* `icmp`
* `openflow_v4`
* `icmp.type == 8` (request)
* `icmp.type == 0` (reply)

---

## 🧩 Technologies Used

* Mininet (Network Emulation)
* Ryu (SDN Controller)
* OpenFlow Protocol
* Linux tc netem
* Wireshark

---

## 👨‍💻 Conclusion

This project demonstrates how SDN enables dynamic control of network behavior. It shows how delay can be monitored, analyzed, and modified in real time using programmable networking.

---

## 👤 Author

Pruthviraj
(Network Delay Measurement Project)
