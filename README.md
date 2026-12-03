# TOSSI Core

**An open, agent-operated 5G standalone core from the TOSSI Foundation.**

TOSSI Core is a complete 5G standalone (SA) core network: every network function from AMF to UPF, plus positioning
(LMF), sensing (SenF) and mission-critical services (MCX). It is built to be run by software agents: the **Tossi ANAF**
agents (Autonomous Network Agentic Framework) deploy it, watch it, repair it and change it from an operator's intent,
while every network function stays a plain, standard 3GPP function that also runs on its own.

This repository is the umbrella of the core: it brings every network function together at matching versions, as git
submodules, so one checkout builds the whole core.

---

## Contents

- [What is inside](#what-is-inside)
- [How it fits together](#how-it-fits-together)
- [Requirements](#requirements)
- [Option 1: deploy with TOSSI-DEPLOY (recommended)](#option-1-deploy-with-tossi-deploy-recommended)
- [Option 2: deploy by hand, without the agents](#option-2-deploy-by-hand-without-the-agents)
- [Connecting a gNB](#connecting-a-gnb)
- [The agents (Tossi ANAF)](#the-agents-tossi-anaf)
- [Related repositories](#related-repositories)
- [Developing](#developing)
- [Licence](#licence)

---

## What is inside

| Folder | Repository | Network function |
|---|---|---|
| `nfs/amf` | [tossi-amf](https://github.com/TOSSI-Foundation/tossi-amf) | Access and Mobility Management Function |
| `nfs/smf` | [tossi-smf](https://github.com/TOSSI-Foundation/tossi-smf) | Session Management Function |
| `nfs/upf` | [tossi-upf](https://github.com/TOSSI-Foundation/tossi-upf) | User Plane Function (BESS data plane and PFCP agent) |
| `nfs/eupf` | [tossi-eupf](https://github.com/TOSSI-Foundation/tossi-eupf) | User Plane Function, eBPF/XDP alternative |
| `nfs/nrf` | [tossi-nrf](https://github.com/TOSSI-Foundation/tossi-nrf) | Network Repository Function |
| `nfs/ausf` | [tossi-ausf](https://github.com/TOSSI-Foundation/tossi-ausf) | Authentication Server Function |
| `nfs/udm` | [tossi-udm](https://github.com/TOSSI-Foundation/tossi-udm) | Unified Data Management |
| `nfs/udr` | [tossi-udr](https://github.com/TOSSI-Foundation/tossi-udr) | Unified Data Repository |
| `nfs/pcf` | [tossi-pcf](https://github.com/TOSSI-Foundation/tossi-pcf) | Policy Control Function |
| `nfs/nssf` | [tossi-nssf](https://github.com/TOSSI-Foundation/tossi-nssf) | Network Slice Selection Function |
| `nfs/nef` | [tossi-nef](https://github.com/TOSSI-Foundation/tossi-nef) | Network Exposure Function |
| `nfs/nwdaf` | [tossi-nwdaf](https://github.com/TOSSI-Foundation/tossi-nwdaf) | Network Data Analytics Function |
| `nfs/lmf` | [tossi-lmf](https://github.com/TOSSI-Foundation/tossi-lmf) | Location Management Function (UE positioning) |
| `nfs/senf` | [tossi-senf](https://github.com/TOSSI-Foundation/tossi-senf) | Sensing Function |
| `nfs/mcx` | [tossi-mcx](https://github.com/TOSSI-Foundation/tossi-mcx) | Mission-critical push-to-talk, data and video (MCPTT, MCData, MCVideo) |
| `libs/tossi-libs` | [tossi-libs](https://github.com/TOSSI-Foundation/tossi-libs) | Shared Go libraries: OpenAPI models, NAS, NGAP, logging |
| `pod-init/` | this repository | The init container of the network functions' pods |
| `deploy/` | this repository | TOSSI Core without the agents: `make install` |

Every submodule is pinned to the commit this repository was released with.

**User plane choices.** The BESS UPF runs in `af_packet` mode (any NIC, the default), `af_xdp` mode, or DPDK mode
(hugepages and a DPDK-capable NIC). The eUPF is an eBPF/XDP user plane. The deployment picks a mode the server can run
and the subnets its network leaves free.

**Around the core.** MongoDB (subscriber and session data) and Kafka (analytics events) run beside the network
functions. IMS voice (Kamailio CSCFs with SETU) can be deployed with the core as an option.

---

## How it fits together

```
                  operator: TOSSI NMS (web)  ·  intents
                                  │
          ┌───────────────────────┴────────────────────────┐
          │  Tossi ANAF agents                              │
          │  Multi-Domain Orchestrator · Agent Registry     │
          │  Orchestration (intents) · Deployment Agent     │
          │  Core Domain Agents: control plane, user plane  │
          └───────────────────────┬────────────────────────┘
                                  │ observe · decide · act
   ┌──────────────────────────────┴──────────────────────────────────┐
   │ TOSSI Core (Kubernetes namespace tossi-core)                    │
   │  AMF · SMF · NRF · AUSF · UDM · UDR · PCF · NSSF · NEF · NWDAF  │
   │  LMF · SenF · MCX · UPF (BESS or eUPF) · MongoDB · Kafka        │
   └──────┬─────────────────────────────────────────────┬────────────┘
       N2 (AMF, SCTP)                              N3 (UPF, GTP-U)      N6 (internet)
          └──────────────── any 3GPP gNB ──────────────┘
```

**TOSSI NMS** is the core's configuration store and the operator's console. Every network function reads its
configuration from it, and the UDR reads the subscribers from its database. The core always runs with the NMS. The
agents are optional.

---

## Requirements

| | Minimum | Recommended |
|---|---|---|
| CPU | 4 cores, x86-64 with AVX (MongoDB needs it) | 8 cores |
| Memory | 8 GB | 16 GB |
| Disk | 20 GB free | 30 GB free |
| OS | Ubuntu 22.04 or 24.04 | |

Also: sudo rights, no active host firewall (ufw), IPv6 not disabled. The DPDK user plane needs hugepages and a
DPDK-capable NIC; the default user plane needs neither. Kubernetes is installed for you if the server has none.

---

## Option 1: deploy with TOSSI-DEPLOY (recommended)

[TOSSI-DEPLOY](https://github.com/TOSSI-Foundation/TOSSI-DEPLOY) installs the platform on a server with one command:
Kubernetes, the TOSSI NMS and the Tossi ANAF agents. You then deploy TOSSI Core from the NMS, on this server or on
any server you connect.

```bash
git clone https://github.com/TOSSI-Foundation/TOSSI-DEPLOY
cd TOSSI-DEPLOY
./tossi install
```

`./tossi install` installs the platform with every product's agents (core, RAN, SMO). To install only what the core
needs:

```bash
./tossi install --core
```

`--core` installs Kubernetes, TOSSI NMS, the Tossi ANAF agents and the core's Deployment Agent, and leaves out the RAN
and SMO agents (add them later with `./tossi add --ran` or `./tossi add --smo`). `./tossi preflight` checks the server
first without changing anything.

If sudo asks for a password, export it first (read from the environment, never written to disk):

```bash
export TOSSI_SUDO_PASS='<sudo password>'
```

Then:

1. Open `http://<server>:5000` and create your account. The first account is the administrator.
2. Open **Deploy**. Pick the server, the PLMN, the subscribers, the data networks and the user plane, and deploy
   **TOSSI CORE**. The Deployment Agent checks the server, sets up the user plane network, installs the core and
   shows every step in the page.
3. Check the core:

   ```bash
   ./tossi test      # pods, PFCP, N2 and the subscriber API
   ./tossi status    # pods, user plane, images and the Deployment Agent's view
   ```

**Remove.** Destroy the core from the NMS Deploy page, then remove the platform:

```bash
./tossi uninstall --with-stacks          # the NMS and agents (and any core still running)
./tossi uninstall --with-stacks --all    # also Kubernetes and every TOSSI setting on this server
```

---

## Option 2: deploy by hand, without the agents

The `deploy/` folder installs the whole TOSSI Core with one command: Ansible playbooks and the core's own Helm chart,
every setting in one YAML file. It runs every network function (NRF, AMF, SMF, AUSF, UDM, UDR, PCF, NSSF, NEF, NWDAF,
LMF, SenF, MCX), the UPF, the configuration store, MongoDB and Kafka. No NMS and no agents.

**You need:** a Kubernetes cluster (any distribution) with Helm and Multus, the SCTP kernel module, and
`ansible-core` on the server (`pip install --user ansible-core`). Keep the disk under 80% full: above 85% Kubernetes
deletes unused images and every install downloads them again.

### Step 1: get the code

```bash
git clone --recurse-submodules https://github.com/TOSSI-Foundation/TOSSI-CORE
cd TOSSI-CORE/deploy
```

Every command below runs in this folder.

### Step 2: set your values

Edit `vars/core.yml`. Every value has a working default; the ones a real site sets are marked `# CHANGE ME`:

| Setting | What it is | Default |
|---|---|---|
| `k8s.kubeconfig`, `k8s.become` | your cluster's kubeconfig; `become: true` when only root reads it (RKE2, K3s) | `~/.kube/config` |
| `network.plmn`, `network.tac`, `network.slice` | PLMN, tracking area and slice; your gNBs and SIMs use the same | 001/01, TAC 1, SST 1 / SD 010203 |
| `network.dnns` | data networks and their UE address pools | `internet`, 172.250.0.0/16 |
| `subscribers` | your SIMs: IMSI, K, OPc | test SIMs (below) |
| `upf.type` and its mode | the user plane (table below) | BESS `af_packet` |
| `upf.access`, `upf.core` | two small networks between the UPF and this server; both must be free on your LAN | 192.168.252.0/24, 192.168.250.0/24 |
| `upf.ran_subnet` | where your gNBs' N3 addresses are | 172.20.0.0/16 |
| `upf.macvlan.parent` | the NIC the UPF's macvlans sit on | the default-route NIC |
| `store.admin_password` | the configuration store's first account | change it |
| `log_level`, `log_color` | `info` or `debug`; coloured lines in `kubectl logs` | `info`, on |

### Step 3: install

```bash
make install
```

It checks the server first (cluster, Helm, Multus, SCTP, free subnets and ports), downloads the images, sets up the
UPF's host network, installs the chart, writes the PLMN, slices, data networks and subscribers into the core, and
checks the result. It ends with a summary like this:

```
TOSSI Core is up in namespace tossi-core: 17 components
user plane: bess-af_packet, N3 192.168.252.3 (gateway 192.168.252.1), N6 192.168.250.3 (gateway 192.168.250.1)
N2: SCTP <server address>:38412   PLMN 001/01 TAC 1 slice 1/010203
subscribers: 5 readable through the store
```

### Step 4: check at any time

```bash
make status
```

Every pod running, every network function registered at the NRF, the AMF listening on SCTP 38412, the UPF associated
with the SMF over PFCP, and every subscriber readable.

### Step 5: connect a gNB

Set in the gNB:

| gNB setting | Value |
|---|---|
| AMF (N2) | the server's address, SCTP port 38412 (the `N2:` line of the summary) |
| PLMN, TAC, slice, DNN | the same as `vars/core.yml` |
| UPF (N3, GTP-U) | the UPF's access address (the `N3` in the summary) |

- **A gNB on the same server** (host networking) works as it is: the UPF routes the server's own address back to it.
- **A gNB on another server:** put its N3 subnet in `upf.ran_subnet`, and on the gNB's server add a route to the
  access subnet through this server (`ip route add 192.168.252.0/24 via <this server>`).

**Test SIMs.** The defaults hold five test SIMs, so a UE simulator attaches at once: `001010000000001` and
`001010000000002` (3GPP TS 35.208 test set 1), and `001010100000001`, `001010100007487`, `001010100007488` (the TOSSI RAN
simulator's UEs). Replace them with your own SIMs on a real network.

### Change a setting

Edit `vars/core.yml` and run `make install` again: it changes only what differs. A new subscriber is added; an
existing one is never overwritten.

### Remove

```bash
make remove
```

Removes the release, the namespace, the data folders and the UPF's host network (gateways, routes, NAT). Kubernetes
and anything else on the server stay as they are.

### UPF modes

| `upf.type` | mode setting | needs |
|---|---|---|
| `bess` | `bess.mode: af_packet` (default) | any NIC (two macvlans) |
| `bess` | `bess.mode: af_xdp` | two whole NICs (`upf.whole_nics`) |
| `bess` | `bess.mode: dpdk` | SR-IOV VFs bound to vfio-pci, 1 GiB hugepages |
| `eupf` | `eupf.attach: generic` | any NIC (two macvlans) |
| `eupf` | `eupf.attach: native` | two whole NICs with native XDP |

To switch, change the setting and run `make install` again.

---

## Connecting a gNB

Point the gNB's N2 at the AMF (SCTP port 38412 on the core server's address) with the same PLMN, tracking area and
slice as the core. Its N3 (GTP-U) goes to the UPF's access address, which the deployment shows when it ends. A gNB on
another server works the same way: with Option 1 the Deployment Agent sets the N3 routes in both directions; with
Option 2 see its Step 5.

---

## The agents (Tossi ANAF)

Tossi ANAF runs TOSSI Core as a team of agents. Each agent watches what it owns, finds the cause of a fault, and acts
with a lease so that two agents never change the same thing at once. Every action is recorded.

| Agent | What it does |
|---|---|
| **Deployment Agent** | Checks a server, prepares its user plane network, installs and upgrades the core, takes back what a failed step changed |
| **Core control-plane agent** | Watches the AMF, SMF, NRF and the other control-plane functions: registrations, sessions, heartbeats; repairs them |
| **Core user-plane agent** | Watches the UPF: PFCP associations, N3/N6 paths, routes and NAT; repairs the data path |
| **Infrastructure agent** | Watches each server: nodes, pods, network interfaces, clocks |
| **Multi-Domain Orchestrator** | Sees the whole network, decides which agent acts on an incident, runs operator intents |
| **Agent Registry and Orchestration** | Where agents announce their skills, and where an intent becomes a plan of agent steps |

**Operator intents.** An operator can ask in plain words ("add a data network for cameras", "connect this gNB to the
core"). The orchestration reads the intent, plans it as steps of the agents' skills, shows the plan, and runs a step that
changes the network only after the operator approves it.

**Self-healing.** When a network function fails, the agent that owns it finds the cause from logs, metrics and the
network's state, picks a fix from what it has learned and from the operator's runbooks, applies it under a lease, and
checks that the service is back.

---

## Related repositories

| Repository | What it is |
|---|---|
| [TOSSI-DEPLOY](https://github.com/TOSSI-Foundation/TOSSI-DEPLOY) | The installer: `./tossi`, the release steps (Ansible), the image pins (`release.yaml`) |
| [TOSSI-ANAF](https://github.com/TOSSI-Foundation/TOSSI-ANAF) | The agents: Deployment Agent, core control- and user-plane agents, infrastructure agent, Multi-Domain Orchestrator |
| [tossi-anaf-registry](https://github.com/TOSSI-Foundation/tossi-anaf-registry) | The Agent Registry |
| [tossi-anaf-orchestration](https://github.com/TOSSI-Foundation/tossi-anaf-orchestration) | The orchestration: from an intent to a plan of agent steps |
| [tossi-nms](https://github.com/TOSSI-Foundation/tossi-nms) | TOSSI NMS: the core's configuration store and the operator's console |

---

## Developing

```bash
git clone --recurse-submodules https://github.com/TOSSI-Foundation/TOSSI-CORE
cd TOSSI-CORE
go work sync      # go.work links every network function to the local libs/tossi-libs
```

A change to `libs/tossi-libs` builds against every network function at once. To change one network function, work in
its own repository, then move its submodule here. Each network function's repository builds its own image; TOSSI-DEPLOY
(`release.yaml`) pins the images a release installs.

---

## Licence

Apache License 2.0, see [LICENSE](LICENSE). Each network function's repository carries its own licence files.

TOSSI Core is developed by coRAN LABS Private Limited and the TOSSI Foundation. It is derived from
[Aether SD-Core](https://github.com/omec-project) and [free5GC](https://www.free5gc.org/) (Apache-2.0),
with the user plane from SD-Core UPF / BESS (Apache-2.0 / BSD-3-Clause) and
[eUPF by Edgecom LLC](https://github.com/edgecomllc/eupf) (Apache-2.0). The upstream copyright
notices are kept in every file and in each repository's NOTICE file.

TOSSI Core is not affiliated with or endorsed by the Linux Foundation, the Open Networking Foundation,
the Aether project, Intel, Canonical, free5GC or Edgecom.
