# P1 — Docker network devices in GNS3

P1 prepares the two reusable devices used throughout BADASS: a lightweight
Linux host and a router running FRRouting (FRR). GNS3 manages both devices as Docker
containers.

The result is a GNS3 project where both nodes boot, open consoles, and provide
the software needed for later network experiments. The router starts Zebra,
BGP, OSPF, and IS-IS automatically. Interface addresses are left unconfigured
so the same images can be reused in different topologies.

## Topology

![P1 topology: a host and a router that are not connected to each other](topology.svg)

<details>
<summary>Text version</summary>

```text
      host-tbesbess-1           router-tbesbess-1
            eth0                       eth0
         (unused)                   (unused)
```

</details>

| Node | Interface | Address | Purpose |
| --- | --- | --- | --- |
| host-tbesbess-1 | eth0 | Unassigned | Alpine shell and BusyBox utilities |
| router-tbesbess-1 | eth0 | Unassigned | FRR routing services |

The two nodes run independently. GNS3 opens a console for each container.
Each device has its own interfaces and routing table.
P1 leaves the nodes disconnected so you can verify their startup before
adding links and addresses in P2.

## Host and router images

Both images use `alpine:3.22`. The host uses the built-in BusyBox utilities.
The router installs FRR, which also brings in Bash and iproute2.

| Component | Role |
| --- | --- |
| zebra | Connects FRR to Linux interfaces and the kernel routing table |
| bgpd | Implements BGP |
| ospfd | Implements OSPF for IPv4 |
| isisd | Implements IS-IS |
| watchfrr | Supervises FRR daemons |
| vtysh | Provides a shared configuration and inspection CLI |

The Dockerfile enables `bgpd`, `ospfd`, and `isisd` in the package's supplied
`daemons` file. FRR's startup machinery also starts its supporting services.
The supplied `vtysh.conf` already enables integrated configuration.

`confs/frr.conf` defines BGP AS **65000** and an OSPF instance, both with router
ID **1.1.1.1**, and sends logs to stdout. Router IDs identify protocol instances;
they do not assign `1.1.1.1` to an interface. Later topologies must give routers
appropriate individual IDs and protocol settings.

There are no BGP neighbors or OSPF-enabled interfaces in this baseline. IS-IS
is enabled as a service without an adjacency configuration. P1 verifies the
available services and baseline startup, not route exchange between peers.

## Files

```text
P1/
├── docker/
│   ├── host/Dockerfile
│   └── router/
│       ├── Dockerfile
│       └── confs/frr.conf
├── P1.gns3project
├── README.md
└── topology.svg
```

P1 needs no separate network configuration scripts. Its baseline configuration
is included in the router image, and its startup command launches FRR.
`P1.gns3project` is the portable project archive; rebuilding an image does not
automatically update an existing container or this archive.

## Setup

The project was tested on a Kali Linux virtual machine. To run this lab,
use a Linux system with Docker and GNS3 configured to run Docker nodes
and open their consoles.

Run `docker info` on the GNS3 server to check that Docker is accessible.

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

For this lab alone, run one option from `P1/` before importing the project.

**Option A — Load the prebuilt images (ARM64)**

```sh
unzip -p P1.gns3project P1-images.tar | docker image load
```

**Option B — Build from source (x86-64 or ARM64)**

The Dockerfiles leave the target architecture unspecified. By default,
Docker builds for the builder's native platform. Use this option after
editing the source files.

```sh
docker build -t badass-host:p1 docker/host
docker build -t badass-router:p1 docker/router
```

Each build context includes the files its Dockerfile references. The router
configuration is copied into `/etc/frr/frr.conf` with ownership and permissions
that allow FRR to read it.

### 2. Configure the GNS3 nodes

Import `P1.gns3project` using **File → Import portable project**. To recreate
the topology manually, create a Docker template for each image on the local
server. Add one node per template with one adapter each. Leave the nodes
disconnected and use the names and start commands from the saved project.

| Node | Image | Start command |
| --- | --- | --- |
| host-tbesbess-1 | `badass-host:p1` | `/bin/sh` |
| router-tbesbess-1 | `badass-router:p1` | `/bin/sh -c "/usr/lib/frr/frrinit.sh start && exec /bin/sh"` |

The router starts FRR before opening an interactive shell. The saved GNS3
start command overrides the image default. Start both nodes and open their
consoles. Each should display a `/ #` prompt. Create fresh nodes after rebuilding an image.

## Verify the result

### Host and interface state

In the host's GNS3 console:

```sh
cat /etc/alpine-release
busybox
ip addr
ip route
```

Expect an accessible Alpine shell, BusyBox utilities, and an Ethernet
interface without a configured lab IPv4 address. The IPv4 routing table should
have no lab route or default gateway.

Check `ip addr` and `ip route` on the router as well. Loopback addresses
`127.0.0.1` and `::1`, and automatic IPv6 link-local addresses beginning with
`fe80::`, are normal. Neither image assigns a lab address to an interface.

### Routing services

In the router's GNS3 console:

```sh
/usr/lib/frr/frrinit.sh status
vtysh -c "show running-config"
```

Expect the required daemons to report running. The configuration should
include:

```text
router bgp 65000
 bgp router-id 1.1.1.1
!
router ospf
 ospf router-id 1.1.1.1
```

A successful `vtysh` connection alone does not prove every daemon is healthy;
check the service status too. If startup fails, inspect the container on the
GNS3 server:

```sh
docker ps -a --format 'table {{.ID}}\t{{.Names}}\t{{.Status}}'
docker logs --tail 100 CONTAINER_ID
```

Replace `CONTAINER_ID` with the router's actual container ID. The expected
end result is two usable GNS3 nodes and a router that loads its baseline
configuration automatically whenever a fresh container starts.

## Persistence and portable export

The router loads `/etc/frr/frr.conf` from its image at startup. GNS3 stores
the node names and start commands. Rebuild the router image after editing
the baseline configuration. Rebuilds can pick up newer patches within the
Alpine 3.22 release series.

Stop the nodes, choose **File → Export portable project**, include the base images,
and save the ZIP-format archive as `P1/P1.gns3project`. Keep the Dockerfiles and
commented FRR configuration alongside the archive.

From `P1/`, run `unzip -l P1.gns3project` to inspect the export. If GNS3
omitted the Docker images or you rebuilt them, package the current tags:

```sh
docker image save -o P1-images.tar badass-router:p1 badass-host:p1 &&
    zip -m P1.gns3project P1-images.tar
```

The `-m` option removes the standalone tar after adding it to the ZIP.
Check the archive and confirm both tags appear in the Docker manifest:

```sh
unzip -tq P1.gns3project
unzip -p P1.gns3project P1-images.tar | tar -xOf - manifest.json
```

Import the archive as a separate project and repeat the console, interface,
and daemon checks. Refresh the export after changing the images or
project configuration.
