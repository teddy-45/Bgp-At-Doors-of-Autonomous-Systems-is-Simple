# BADASS — BGP At Doors of Autonomous Systems is Simple

How does a router know where to send an Ethernet frame when the destination
host lives across an IP network? These three GNS3 labs follow that question
from a pair of Docker devices to a small data center running BGP EVPN.

Each lab includes a portable GNS3 project, Dockerfiles, and a walkthrough
with commands and expected results. You can run the labs independently.

## The labs

The pictures show the devices, links, and addresses in each lab. In P2 and P3,
blue marks the underlay, the IP network between the routers. Amber marks the
overlay, the Ethernet network the hosts share across it.

### [P1 — Docker and GNS3](P1/README.md)

![P1 topology: a host and a router that are not connected to each other](P1/topology.svg)

**What you build:** an Alpine host and a router running FRRouting (FRR).

**What to look for:** both consoles open and the routing daemons start
automatically.

### [P2 — VXLAN](P2/README.md)

![P2 topology: two routers linked by a switch, with a VXLAN tunnel joining the host behind each router](P2/topology.svg)

**What you build:** two hosts on one Ethernet network across two VXLAN tunnel
endpoints (VTEPs).

**What to look for:** capture the same ARP broadcast with a static peer and a
multicast group. Compare the outer destination IPs.

### [P3 — BGP EVPN](P3/README.md)

![P3 topology: router 1 linked to routers 2, 3 and 4, which join three hosts into one network over VXLAN](P3/topology.svg)

**What you build:** three VTEPs connected through an OSPF router that also
reflects BGP routes.

**What to look for:** watch the flood list populate before hosts start, then
follow a host MAC across the network before assigning IPv4. The hosts get the
addresses shown here only for the ping test at the end.

### What changes from P2 to P3

P2 and P3 both carry Ethernet frames in **VNI 10** over UDP port **4789**.
In P2, each VTEP learns remote MAC locations from incoming frames. In P3,
OSPF provides routes to the VTEP loopbacks and EVPN advertises VNI membership
and MAC reachability. VXLAN still carries the host traffic.

## Requirements

The labs were tested in a Kali Linux virtual machine. Use a Linux GNS3 server
with Docker, working Docker consoles, and kernel support for bridges and VXLAN.
Use Wireshark to inspect packets. The optional root Makefile uses GNU Make,
Bash, and unzip.

## Quick start

Run the commands from the repository root on the Docker server used by GNS3.
Check its architecture before importing any project.

```sh
docker info --format '{{.Architecture}}'
```

**ARM64** (`aarch64` or `arm64`) — Load the six images embedded in the
archives. This replaces matching local image tags.

```sh
make load
```

**x86-64** (`x86_64` or `amd64`) — Build native images using the commands in
the [P1](P1/README.md#setup), [P2](P2/README.md#setup), or
[P3](P3/README.md#setup) guide. Skip `make load` on this architecture.

In GNS3, choose **File → Import portable project** and select the
`.gns3project` file inside the corresponding lab directory.

| Project | Start first | First check |
| --- | --- | --- |
| `P1/P1.gns3project` | Both devices | Run `vtysh -c 'show daemons'` on the router. |
| `P2/P2.gns3project` | All five devices | From host 1, run `ping -c 3 192.168.10.2` in static mode. |
| `P3/P3.gns3project` | Only the four routers | After convergence, run `vtysh -c 'show bgp l2vpn evpn route type 3'` on router 4. Expect three routes. |

For P3, leave the hosts stopped until you have inspected the initial EVPN
routes. The [P3 walkthrough](P3/README.md#verify-the-result) shows when to
start each host and assign its address.

## Managing local images

If GNS3 tries to pull a `badass-host` or `badass-router` image, check
`docker image ls` on the same server. Each project uses its own pair of
tags, such as `badass-host:p1` and `badass-router:p1`. Load or build any
missing images before retrying the import.

To remove the six local image tags, run `make clean`. Docker can refuse
removal if a container still references an image, including a stopped
container. In that case cleanup stops at the conflict. The command leaves
the project archives and GNS3 containers intact.
