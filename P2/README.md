# P2 — Extending an Ethernet network with VXLAN

P2 connects two hosts across an IP network using VXLAN. Each host attaches to a
separate router, but both hosts behave as members of the same Ethernet network.
The routers encapsulate the hosts' Ethernet frames in UDP/IP packets, carry them
across the underlay, and restore the original frames at the other end.

The project demonstrates two configurations in sequence: static VXLAN with an
explicit remote endpoint, then multicast VXLAN using a shared multicast group.
Both use **VNI 10**, UDP port **4789**, and a Linux bridge named **br0**.

## Topology

![P2 topology: two routers linked by a switch, with a VXLAN tunnel joining the host behind each router](topology.svg)

<details>
<summary>Text version</summary>

```text
                        switch-tbesbess-1
                         /             \
                      eth0             eth0
             router-tbesbess-1   router-tbesbess-2
                      eth1             eth1
                        |               |
                      eth0             eth0
               host-tbesbess-1   host-tbesbess-2
```

</details>

| Node | Interface | Address | Purpose |
| --- | --- | --- | --- |
| router-tbesbess-1 | eth0 | 10.1.1.1/24 | Underlay / tunnel endpoint |
| router-tbesbess-2 | eth0 | 10.1.1.2/24 | Underlay / tunnel endpoint |
| host-tbesbess-1 | eth0 | 192.168.10.1/24 | Overlay host |
| host-tbesbess-2 | eth0 | 192.168.10.2/24 | Overlay host |

On each router, `br0` joins the host-facing `eth1` to `vxlan10`. The underlay
interface `eth0` stays outside the bridge. Neither `br0`, `eth1`, nor `vxlan10`
needs an IP address for this setup. The hosts share a subnet and need no default
gateway to communicate with each other.

The routers act as VXLAN tunnel endpoints (VTEPs). Linux bridges and VXLAN
interfaces handle this part; BGP and OSPF are not needed for the P2 topology.

## Static and multicast modes

| Mode | Flooding destination | Configuration |
| --- | --- | --- |
| Static | The other router's underlay IP | `remote 10.1.1.x` |
| Multicast | Shared group `239.1.1.1` | `group 239.1.1.1` |

In static mode, each VTEP explicitly names its peer. In multicast mode, both
VTEPs join the same group, allowing broadcasts and unknown destination traffic
to reach participating endpoints without listing each peer. MAC locations are
learned from received traffic; learned unicast can then travel directly to the
remote VTEP.

## Files

```text
P2/
├── docker/
│   ├── host/Dockerfile
│   └── router/
│       ├── Dockerfile
│       └── confs/frr.conf
├── scripts/
│   ├── host-1.sh
│   ├── host-2.sh
│   ├── static/
│   │   ├── router-1.sh
│   │   └── router-2.sh
│   └── multicast/
│       ├── router-1.sh
│       └── router-2.sh
├── P2.gns3project
├── README.md
└── topology.svg
```

Each script contains the explicit commands for one node in this topology.
Both images include the scripts at `/opt/p2/`. A node's GNS3 start command
selects its script; configuration environment variables are not used.
The scripts only configure networking. The start commands launch FRR where
needed and open an interactive shell afterward.

## Setup

The project was tested on a Kali Linux virtual machine. To run this lab,
use a Linux system with Docker and GNS3 configured to run Docker nodes
and open their consoles. The Linux kernel must support bridges and VXLAN.

The host image installs `iproute2` for the full `ip` command, including
`address replace`. The router receives it through FRR's dependencies, so both
devices use the same networking commands without BusyBox-specific workarounds.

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

For this lab alone, run one option from `P2/` before importing the project.

**Option A — Load the prebuilt images (ARM64)**

```sh
unzip -p P2.gns3project P2-images.tar | docker image load
```

**Option B — Build from source (x86-64 or ARM64)**

The Dockerfiles leave the target architecture unspecified. By default,
Docker builds for the builder's native platform. Use this option after
editing the source files.

```sh
docker build -f docker/host/Dockerfile -t badass-host:p2 .
docker build -f docker/router/Dockerfile -t badass-router:p2 .
```

The build context is all of P2 so Docker can copy `scripts/` into each image.
These are P2-specific images with lab configuration recipes included; P1's
images remain the reusable baseline. Rebuild after editing a script.

### 2. Configure the GNS3 nodes

Choose **File → Import portable project** and select `P2.gns3project`.
The saved topology starts in static mode. Start all nodes and verify static
mode before switching to multicast in step 3.

If recreating the lab manually, use one adapter per host and two per
router. Add the built-in Ethernet switch, then name and connect nodes as shown
in the topology. Create fresh P2 nodes when moving from the old images:
rebuilding a tag does not update existing containers.

While the nodes are stopped, set each node's **Start command** in its GNS3
configuration to the command below. Remove any old P2 configuration environment
variables to avoid confusion; these scripts do not read them.

**host-tbesbess-1**

```sh
/bin/sh -c 'sh /opt/p2/host-1.sh && exec /bin/sh'
```

**host-tbesbess-2**

```sh
/bin/sh -c 'sh /opt/p2/host-2.sh && exec /bin/sh'
```

**router-tbesbess-1 — static**

```sh
/bin/sh -c 'sh /opt/p2/static/router-1.sh && /usr/lib/frr/frrinit.sh start && exec /bin/sh'
```

**router-tbesbess-2 — static**

```sh
/bin/sh -c 'sh /opt/p2/static/router-2.sh && /usr/lib/frr/frrinit.sh start && exec /bin/sh'
```

GNS3 prepares the interfaces before running the start command. Hosts receive
their addresses; routers create the underlay, bridge, and VXLAN interface, then
start FRR. No script-copy step or container ID is needed. Start the nodes and
verify static mode using the checks below.

The scripts allow reapplying the same configuration. They do not remove
unrelated IP addresses from previous experiments, so use dedicated P2 nodes.
Replacing `vxlan10` resets tunnel learning and briefly interrupts traffic.

### 3. Demonstrate multicast mode

Stop both routers and replace their start commands with:

**router-tbesbess-1 — multicast**

```sh
/bin/sh -c 'sh /opt/p2/multicast/router-1.sh && /usr/lib/frr/frrinit.sh start && exec /bin/sh'
```

**router-tbesbess-2 — multicast**

```sh
/bin/sh -c 'sh /opt/p2/multicast/router-2.sh && /usr/lib/frr/frrinit.sh start && exec /bin/sh'
```

Start both routers and repeat the verification. Hosts need no changes.
To switch back, restore both static start commands and restart the routers.

## Verify the result

### Connectivity

In router 1's GNS3 console, test the underlay:

```sh
ping -c 3 10.1.1.2
```

In host 1's console, test the overlay:

```sh
ping -c 3 192.168.10.2
```

Both should receive replies in either mode. The first test verifies the IP path
between VTEPs; the second verifies the full bridge and VXLAN path between hosts.

### Interfaces and MAC learning

In each router's console:

```sh
ip -d link show vxlan10
bridge link
bridge fdb show br br0
bridge fdb show dev vxlan10
```

Expect VNI `10`, UDP destination port `4789`, and either the static `remote`
address or multicast `group 239.1.1.1`. Both `eth1` and `vxlan10` should belong
to `br0` and be in the forwarding state.

Immediately after host-to-host traffic, the forwarding database should show
local host MACs on `eth1`, remote host MACs on `vxlan10`, and remote MAC-to-VTEP
mappings. Dynamic entries age out, so generate fresh host traffic if needed.
Pinging only the underlay does not populate these host MAC entries.

For multicast membership, also check:

```sh
ip maddr show dev eth0
```

Expect membership in `239.1.1.1`.

### Packet captures

Start a GNS3 capture on a router-to-switch link. In Wireshark, filter with:

```text
udp.port == 4789
```

To trigger a fresh ARP request, run on host 1 before pinging host 2:

```sh
ip neigh del 192.168.10.2 dev eth0
ping -c 3 192.168.10.2
```

If the neighbor entry does not exist, proceed with the ping.

| Captured field | Static ARP request | Multicast ARP request |
| --- | --- | --- |
| Outer source IP | 10.1.1.1 | 10.1.1.1 |
| Outer destination IP | 10.1.1.2 | 239.1.1.1 |
| Outer destination MAC | Router 2 eth0 MAC | 01:00:5e:01:01:01 |
| UDP destination port | 4789 | 4789 |
| VNI | 10 | 10 |
| Inner destination MAC | ff:ff:ff:ff:ff:ff | ff:ff:ff:ff:ff:ff |
| ARP target IP | 192.168.10.2 | 192.168.10.2 |

The capture should expose the complete encapsulation:

```text
Outer Ethernet → IPv4 → UDP → VXLAN → Inner Ethernet → ARP or IPv4/ICMP
```

A successful host ping, matching captures, and learned MAC entries demonstrate
that the same Ethernet network spans both VTEPs in each mode.

## Persistence and portable export

The images contain the configuration scripts; GNS3 saves the per-node start
commands and topology. Each boot reconstructs addresses, bridges, and VXLAN
interfaces. Dynamic ARP and MAC entries are learned again from traffic. The
archive does not preserve a snapshot of the running kernel network state.

Restore both routers' **static** start commands for the first demonstration.
Stop the nodes, choose **File → Export portable project**, include base images,
and save the ZIP-format archive as `P2/P2.gns3project`. Keep the build files,
scripts, and README alongside it.

From `P2/`, run `unzip -l P2.gns3project` to inspect the export. If GNS3
omitted the Docker images or you rebuilt them, package the current tags:

```sh
docker image save -o P2-images.tar badass-router:p2 badass-host:p2 &&
    zip -m P2.gns3project P2-images.tar
```

The `-m` option removes the standalone tar after adding it to the ZIP.
Check the archive and confirm both tags appear in the Docker manifest:

```sh
unzip -tq P2.gns3project
unzip -p P2.gns3project P2-images.tar | tar -xOf - manifest.json
```

Import as a separate project and start all nodes. Host-to-host ping should work
without manual network commands. Verify static captures and MAC learning,
then select the multicast start commands, restart both routers, and repeat the
checks. Re-export after changing images or saved node settings.
Repeat the checks on the system that will run the exported project.
