# P3 — Discovering VXLAN endpoints with BGP EVPN

P3 connects three hosts across a routed IP network. Each host attaches to a
separate leaf router. The leaves use VXLAN to carry Ethernet frames between
hosts, with the same **VNI 10**, UDP port **4789**, and Linux bridge **br0**
used in P2.

OSPF gives each router a path to the other routers' loopback addresses.
BGP EVPN tells each leaf which VXLAN tunnel endpoints (VTEPs) participate
in VNI 10 and which host MAC addresses are reachable through each endpoint.

## Topology

![P3 topology: router 1 linked to routers 2, 3 and 4, which join three hosts into one network over VXLAN](topology.svg)

<details>
<summary>Text version</summary>

```text
                          router-tbesbess-1
                         eth0   eth1   eth2
                         /       |       \
                     /           |           \
                eth0            eth1            eth2
       router-tbesbess-2  router-tbesbess-3  router-tbesbess-4
                eth1            eth0            eth0
                  |              |               |
                eth1            eth0            eth0
         host-tbesbess-1   host-tbesbess-2   host-tbesbess-3
```

</details>

| Node | Interface | Address | Purpose |
| --- | --- | --- | --- |
| router-tbesbess-1 | lo | 1.1.1.1/32 | BGP route reflector |
| router-tbesbess-1 | eth0 | 10.1.1.1/30 | Link to router 2 |
| router-tbesbess-1 | eth1 | 10.1.1.5/30 | Link to router 3 |
| router-tbesbess-1 | eth2 | 10.1.1.9/30 | Link to router 4 |
| router-tbesbess-2 | eth0 | 10.1.1.2/30 | Underlay link to router 1 |
| router-tbesbess-2 | lo | 1.1.1.2/32 | Tunnel endpoint for host 1 |
| router-tbesbess-3 | eth1 | 10.1.1.6/30 | Underlay link to router 1 |
| router-tbesbess-3 | lo | 1.1.1.3/32 | Tunnel endpoint for host 2 |
| router-tbesbess-4 | eth2 | 10.1.1.10/30 | Underlay link to router 1 |
| router-tbesbess-4 | lo | 1.1.1.4/32 | Tunnel endpoint for host 3 |
| host-tbesbess-1 | eth1 | 192.168.10.1/24 | Overlay host |
| host-tbesbess-2 | eth0 | 192.168.10.2/24 | Overlay host |
| host-tbesbess-3 | eth0 | 192.168.10.3/24 | Overlay host |

Each leaf bridges its host-facing interface to `vxlan10`. Router 1 forwards
the outer IP packets between leaves without opening the VXLAN frames.
Router 4 leaves `eth1` unused. Host 1 leaves `eth0` unused. The hosts receive
the addresses above only during the connectivity test.

## VTEP discovery and MAC learning

| EVPN route | Information advertised | Effect on remote leaves |
| --- | --- | --- |
| Type 3 (IMET) | A VTEP participates in VNI 10 | Add the VTEP to the flood list |
| Type 2 (MAC/IP) | A local MAC and an optional IP address | Map the MAC to the originating VTEP |

Each leaf opens an iBGP session to router 1 in AS **65000**. Router 1 accepts
peers dynamically from `1.1.1.0/29` and reflects EVPN routes between leaves.
For example, router 4 learns about host 1 through router 1, but sends VXLAN
traffic for that host to router 2 at `1.1.1.2`.

## Files

```text
P3/
├── docker/
│   ├── host/Dockerfile
│   └── router/
│       ├── Dockerfile
│       └── confs/
│           ├── router-1.conf
│           ├── router-2.conf
│           ├── router-3.conf
│           └── router-4.conf
├── scripts/
│   ├── host.sh
│   └── router.sh
├── P3.gns3project
├── README.md
└── topology.svg
```

The images include their startup scripts under `/opt/p3/`. Each GNS3 start
command passes the node number to its script. The router script configures
the Linux interfaces and loads the corresponding FRR configuration. The host
script sends an ARP probe before assigning any IPv4 address.

## Setup

The project was tested on a Kali Linux virtual machine. To run this lab,
use a Linux system with Docker and GNS3 configured to run Docker nodes
and open their consoles. The Linux kernel must support bridges and VXLAN.

### 1. Load or build the images

**Architecture compatibility**

The portable project includes Linux ARM64 images. Check the architecture of
the Docker server that runs the GNS3 nodes with `docker info --format '{{.Architecture}}'`.
On x86-64 (`x86_64` or `amd64`, Intel or AMD), use **Option B**. On ARM64
(`aarch64` or `arm64`), either option works.

On ARM64, run `make load` from the repository root to load the embedded images
for all three labs. Run `make clean` to remove the local BADASS image tags.
Cleanup stops if Docker refuses to remove an image in use.
The project archives stay intact.

For this lab alone, run one option from `P3/` before importing the project.

**Option A — Load the prebuilt images (ARM64)**

```sh
unzip -p P3.gns3project P3-images.tar | docker image load
```

**Option B — Build from source (x86-64 or ARM64)**

The Dockerfiles leave the target architecture unspecified. By default,
Docker builds for the builder's native platform. Use this option after
editing the source files.

```sh
docker build -f docker/host/Dockerfile -t badass-host:p3 .
docker build -f docker/router/Dockerfile -t badass-router:p3 .
```

Both builds use `P3/` as their context so Docker can copy the startup scripts
and FRR configurations into the images. Rebuild after editing these files.

### 2. Configure the GNS3 nodes

Choose **File → Import portable project** and select `P3.gns3project`.
The project already contains the links and start commands. If recreating the
nodes manually, use the following settings:

| Node | Adapters | Start command |
| --- | --- | --- |
| router-tbesbess-1 | 3 | `/bin/sh /opt/p3/router.sh 1` |
| router-tbesbess-2 | 2 | `/bin/sh /opt/p3/router.sh 2` |
| router-tbesbess-3 | 2 | `/bin/sh /opt/p3/router.sh 3` |
| router-tbesbess-4 | 3 | `/bin/sh /opt/p3/router.sh 4` |
| host-tbesbess-1 | 2 | `/bin/sh /opt/p3/host.sh 1` |
| host-tbesbess-2 | 1 | `/bin/sh /opt/p3/host.sh 2` |
| host-tbesbess-3 | 1 | `/bin/sh /opt/p3/host.sh 3` |

Start **only the four routers**. Leave the hosts stopped until you have
checked the EVPN routes. Use fresh nodes after rebuilding the images.

## Verify the result

### Underlay connectivity and BGP sessions

In router 1's GNS3 console:

```sh
vtysh -c 'show ip ospf neighbor'
vtysh -c 'show bgp l2vpn evpn summary'
```

Expect three OSPF neighbors in the `Full` state and three established iBGP
sessions. A number in `State/PfxRcd` counts received prefixes.

In router 4's console:

```sh
vtysh -c 'show ip route ospf'
ping -I 1.1.1.4 -c 3 1.1.1.2
vtysh -c 'show bgp l2vpn evpn summary'
```

The route to router 2 should use `10.1.1.9` through `eth2`. The ping should
receive replies. Router 4 has one BGP peer, the reflector at `1.1.1.1`.

### VTEP discovery

With all hosts still stopped, run on router 4:

```sh
vtysh -c 'show evpn vni 10'
vtysh -c 'show bgp l2vpn evpn route type 3'
vtysh -c 'show bgp l2vpn evpn route type 2'
bridge fdb show dev vxlan10
```

Expect three Type 3 routes including router 4's own route. The forwarding
database should contain two all-zero MAC entries with destinations
`1.1.1.2` and `1.1.1.3`. No host MACs should appear in Type 2 routes yet.

### MAC learning before IPv4 assignment

Start host 1 and run in its console:

```sh
ip -4 addr show dev eth1
ip link show eth1
```

Expect no `inet` line. Find the MAC after `link/ether`. The startup probe
sent from `0.0.0.0` lets router 2 learn this MAC on its access port.

On routers 2, 1, and 4, follow the same MAC through the EVPN table:

```sh
vtysh -c 'show bgp l2vpn evpn route type 2'
```

Router 4 should show `1.1.1.2` as the next hop. Repeat with host 3, then
host 2, using `eth0` on both.

On router 4, check `bridge fdb show dev vxlan10`. Host 1's MAC should
point to `dst 1.1.1.2`. Router 1 reflected the route, but router 2 terminates
the tunnel for host 1.

### Host connectivity

In each host's startup shell, apply the address and port selected by its script:

```sh
ip addr replace "$IP/24" dev "$PORT"
ip -br -4 addr
```

In host 1's console:

```sh
ping -c 3 192.168.10.2
ping -c 3 192.168.10.3
```

From host 2, also ping `192.168.10.3`. All three pairs should receive replies.

### Packet captures

Start a GNS3 capture on the link between routers 1 and 2. In Wireshark,
filter with:

```text
ospf || tcp.port == 179 || udp.port == 4789
```

Repeat the ping from host 1 to host 3. Expand an ICMP echo request:

| Captured field | Expected value |
| --- | --- |
| Outer IPv4 | 1.1.1.2 → 1.1.1.4 |
| UDP destination port | 4789 |
| VNI | 10 |
| Inner IPv4 | 192.168.10.1 → 192.168.10.3 |
| ICMP | Echo request |

## Persistence and portable export

Each boot reconstructs the router interfaces and starts FRR. The leaves
relearn EVPN routes as sessions come up. Restarting a host returns it to
the unnumbered state for the MAC learning demonstration.

Stop the nodes, choose **File → Export portable project**, include base
images, and save the ZIP-format archive as `P3/P3.gns3project`. From `P3/`, inspect
the exported files with `unzip -l P3.gns3project`. If GNS3 omitted the Docker
images, include both tags in the archive:

```sh
docker image save -o P3-images.tar badass-router:p3 badass-host:p3
zip -m P3.gns3project P3-images.tar
```

The `-m` option moves the tar file into the ZIP. Check the archive and
confirm that the Docker manifest lists both image tags:

```sh
unzip -tq P3.gns3project
unzip -p P3.gns3project P3-images.tar | tar -xOf - manifest.json
```

Import as a separate project and repeat the checks, starting with the
routers alone. Keep the scripts, Dockerfiles, and commented FRR configurations
alongside the archive.
