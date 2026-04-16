# delay_monitor.py
# Ryu Controller for Network Delay Measurement
# Includes:
# - Learning Switch Logic
# - Flow Rule Installation
# - Basic Delay Monitoring (Echo + Logging)

from ryu.base import app_manager
from ryu.controller import ofp_event
from ryu.controller.handler import MAIN_DISPATCHER, CONFIG_DISPATCHER
from ryu.controller.handler import set_ev_cls
from ryu.ofproto import ofproto_v1_3
from ryu.lib.packet import packet, ethernet

import time

class DelayMonitor(app_manager.RyuApp):
    OFP_VERSIONS = [ofproto_v1_3.OFP_VERSION]

    def __init__(self, *args, **kwargs):
        super(DelayMonitor, self).__init__(*args, **kwargs)
        
        # Store MAC → Port mapping
        self.mac_to_port = {}
        
        # Store time for delay measurement
        self.start_time = time.time()

    # -----------------------------------------
    # When switch connects to controller
    # -----------------------------------------
    @set_ev_cls(ofp_event.EventOFPSwitchFeatures, CONFIG_DISPATCHER)
    def switch_features_handler(self, ev):
        datapath = ev.msg.datapath
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser

        # Install default rule (table-miss)
        match = parser.OFPMatch()
        actions = [parser.OFPActionOutput(ofproto.OFPP_CONTROLLER)]

        self.add_flow(datapath, 0, match, actions)
        self.logger.info("Switch connected, default flow added")

        # Send echo request to measure delay
        self.send_echo_request(datapath)

    # -----------------------------------------
    # Function to add flow rule
    # -----------------------------------------
    def add_flow(self, datapath, priority, match, actions):
        parser = datapath.ofproto_parser
        ofproto = datapath.ofproto

        inst = [parser.OFPInstructionActions(
            ofproto.OFPIT_APPLY_ACTIONS, actions)]

        mod = parser.OFPFlowMod(
            datapath=datapath,
            priority=priority,
            match=match,
            instructions=inst
        )

        datapath.send_msg(mod)

    # -----------------------------------------
    # Packet In Handler (Learning Switch Logic)
    # -----------------------------------------
    @set_ev_cls(ofp_event.EventOFPPacketIn, MAIN_DISPATCHER)
    def packet_in_handler(self, ev):
        msg = ev.msg
        datapath = msg.datapath
        parser = datapath.ofproto_parser
        ofproto = datapath.ofproto

        in_port = msg.match['in_port']
        dpid = datapath.id

        # Initialize dictionary for switch
        self.mac_to_port.setdefault(dpid, {})

        pkt = packet.Packet(msg.data)
        eth = pkt.get_protocol(ethernet.ethernet)

        dst = eth.dst
        src = eth.src

        # Learn MAC address
        self.mac_to_port[dpid][src] = in_port

        # Decide output port
        if dst in self.mac_to_port[dpid]:
            out_port = self.mac_to_port[dpid][dst]
        else:
            out_port = ofproto.OFPP_FLOOD

        actions = [parser.OFPActionOutput(out_port)]

        # Install flow rule
        match = parser.OFPMatch(in_port=in_port, eth_dst=dst)
        self.add_flow(datapath, 1, match, actions)

        # Send packet out
        out = parser.OFPPacketOut(
            datapath=datapath,
            buffer_id=msg.buffer_id,
            in_port=in_port,
            actions=actions,
            data=msg.data
        )
        datapath.send_msg(out)

        # Log packet timing
        self.logger.info("Packet handled at time: %s", time.time())

    # -----------------------------------------
    # Send Echo Request (Delay Measurement)
    # -----------------------------------------
    def send_echo_request(self, datapath):
        parser = datapath.ofproto_parser
        
        self.echo_sent_time = time.time()
        echo_req = parser.OFPEchoRequest(datapath, data=b'ping')
        datapath.send_msg(echo_req)

        self.logger.info("Echo request sent")

    # -----------------------------------------
    # Handle Echo Reply
    # -----------------------------------------
    @set_ev_cls(ofp_event.EventOFPEchoReply, MAIN_DISPATCHER)
    def echo_reply_handler(self, ev):
        now = time.time()
        delay = now - self.echo_sent_time

        self.logger.info("Echo reply received")
        self.logger.info("Controller-Switch Delay: %.6f seconds", delay)