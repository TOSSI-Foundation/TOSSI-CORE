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
| `deploy/` | this repository | `deploy.sh`: TOSSI Core without the agents |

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

`deploy/deploy.sh` installs TOSSI Core on this machine without the agents. It runs the release steps of TOSSI-DEPLOY in
order: it checks the machine, installs Kubernetes, then TOSSI NMS (the core's configuration store and subscriber
database, which the core always needs), then every network function, then a health check.

```bash
git clone --recurse-submodules https://github.com/TOSSI-Foundation/TOSSI-CORE
cd TOSSI-CORE
./deploy/deploy.sh --vars my-core.yaml
```

`my-core.yaml` holds your settings, in the shape of TOSSI-DEPLOY's `vars/main.yml`: the data interface
(`core.data_iface`), the PLMN, the UPF mode and the UE address pool (`core.upf`). Without `--vars` the defaults are used.
On a machine that already runs Kubernetes, add `--no-k8s`.

`deploy.sh` uses TOSSI-DEPLOY from `$TOSSI_DEPLOY_DIR`, or from `../TOSSI-DEPLOY` beside this repository, or clones it
once into `.tossi-deploy/`.

Check and use:

```bash
kubectl -n tossi-core get pods           # every pod Running
```

Add subscribers in TOSSI NMS at `http://<server>:5000` (**Subscribers**), or through its API.

Remove:

```bash
./deploy/deploy.sh --remove              # TOSSI Core and TOSSI NMS
./deploy/deploy.sh --remove --with-k8s   # and Kubernetes
```

Each step can also be run on its own from TOSSI-DEPLOY: `./tossi make tossi-k8s-install`, `tossi-nms-install`,
`tossi-5gc-install`, `tossi-verify`.

---

## Connecting a gNB

Point the gNB's N2 at the AMF (SCTP port 38412 on the core server's address) with the same PLMN, tracking area and
slice as the core. Its N3 (GTP-U) goes to the UPF's access address, which the deployment shows when it ends. A gNB on
another server works the same way: the Deployment Agent sets the N3 routes in both directions.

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
