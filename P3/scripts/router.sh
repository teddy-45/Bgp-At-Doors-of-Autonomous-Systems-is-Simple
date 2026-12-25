#!/bin/sh
set -eu
# GNS3 start command supplies the router number from the subject.
case "${1:-}" in
    1) ip address replace 10.1.1.1/30 dev eth0
       ip address replace 10.1.1.5/30 dev eth1
       ip address replace 10.1.1.9/30 dev eth2
       for port in eth0 eth1 eth2; do ip link set "$port" up; done
       # The reflector is also the only IP transit path between leaves.
       if [ "$(cat /proc/sys/net/ipv4/ip_forward)" != 1 ]; then
           sysctl -w net.ipv4.ip_forward=1
       fi ;;
    2) uplink=eth0; access=eth1; address=10.1.1.2 ;;
    3) uplink=eth1; access=eth0; address=10.1.1.6 ;;
    4) uplink=eth2; access=eth0; address=10.1.1.10 ;;
    *) echo "Expected router number 1 through 4" >&2; exit 2 ;;
esac
ip link set lo up
ip address replace "1.1.1.$1/32" dev lo

if [ "$1" != 1 ]; then
    ip address replace "$address/30" dev "$uplink"
    ip link set "$uplink" up
    # Only the host link and the tunnel belong to br0.
    if ! ip link show br0 >/dev/null 2>&1; then ip link add br0 type bridge; fi
    ip link set "$access" master br0
    ip link set "$access" up
    ip link set br0 up
    if ip link show vxlan10 >/dev/null 2>&1; then ip link del vxlan10; fi
    # FRR installs remote MACs and flood destinations from EVPN.
    ip link add vxlan10 type vxlan id 10 local "1.1.1.$1" dstport 4789 nolearning
    ip link set vxlan10 master br0
    bridge link set dev vxlan10 learning off
    ip link set vxlan10 up
fi

cp "/opt/p3/confs/router-$1.conf" /etc/frr/frr.conf
chown frr:frr /etc/frr/frr.conf
chmod 640 /etc/frr/frr.conf
/usr/lib/frr/frrinit.sh start
exec /bin/sh
