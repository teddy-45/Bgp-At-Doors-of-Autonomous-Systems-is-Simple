#!/bin/sh
set -eu

# eth0 connects router-tbesbess-1 to the underlay switch.
ip address replace 10.1.1.1/24 dev eth0
ip link set eth0 up

# Bridge the local host's Ethernet frames into the VXLAN tunnel.
if ! ip link show br0 >/dev/null 2>&1; then
    ip link add br0 type bridge
fi
ip link set eth1 master br0
ip link set eth1 up
ip link set br0 up

# Replace the old tunnel when reapplying or switching modes.
if ip link show vxlan10 >/dev/null 2>&1; then
    ip link del vxlan10
fi
# Join the shared multicast group for flooded traffic.
ip link add vxlan10 type vxlan id 10 \
    local 10.1.1.1 group 239.1.1.1 dev eth0 dstport 4789
ip link set vxlan10 master br0
ip link set vxlan10 up
