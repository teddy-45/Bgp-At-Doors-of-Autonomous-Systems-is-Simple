#!/bin/sh
set -eu
# Host 1 uses its second adapter in the subject diagram.
case "${1:-}" in
    1) port=eth1 ;;
    2|3) port=eth0 ;;
    *) echo "Expected host number 1 through 3" >&2; exit 2 ;;
esac
export PORT=$port IP=192.168.10.$1
ip link set "$PORT" up
# An ARP probe teaches the leaf our MAC without assigning an IPv4 address.
arping -D -I "$PORT" -c 2 "$IP" || echo "Probe failed or address already in use" >&2
echo 'For the ping test run: ip addr replace "$IP/24" dev "$PORT"'
exec /bin/sh
