#!/bin/sh
set -eu

# Overlay address of host-tbesbess-2; no gateway is needed within this subnet.
ip address replace 192.168.10.2/24 dev eth0
ip link set eth0 up
