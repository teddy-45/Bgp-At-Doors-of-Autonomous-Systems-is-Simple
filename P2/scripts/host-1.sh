#!/bin/sh
set -eu

# Overlay address of host-tbesbess-1; no gateway is needed within this subnet.
ip address replace 192.168.10.1/24 dev eth0
ip link set eth0 up
