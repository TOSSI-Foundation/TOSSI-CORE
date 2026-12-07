<!-- SPDX-FileCopyrightText: 2026 TOSSI Foundation -->
<!-- SPDX-License-Identifier: Apache-2.0 -->

<p align="center">
  <img src="docs/images/tossi_logo.webp" width="96" alt="TOSSI logo">
</p>

<h1 align="center">TOSSI Core</h1>

<p align="center">
  The 5G standalone core of TOSSI: every network function at matching versions, in one checkout.
</p>

<p align="center">
  <a href="https://github.com/TOSSI-Foundation/TOSSI-CORE"><b>Source code</b></a>
  &nbsp;·&nbsp;
  <a href="https://tossi.org/docs/">Documentation</a>
  &nbsp;·&nbsp;
  <a href="#deploy-by-hand">Deploy by hand</a>
  &nbsp;·&nbsp;
  <a href="#build-from-source">Build from source</a>
</p>

## Overview

TOSSI Core is a 5G standalone (SA) core network: every network function from AMF to UPF, plus positioning (LMF),
sensing (SenF) and mission critical services (MCX). It can be run by the Tossi ANAF agents (Autonomous Network
Agentic Framework), which deploy, watch and repair it. Every network function is still a standard 3GPP function
that also runs without the agents.

This repository is the umbrella of the core. It ties the network function repositories together as git submodules,
each pinned to the commit this repository was released with, and a Go workspace (`go.work`) builds them against one
copy of the shared library. It also holds `deploy/`, which installs the whole core without the agents, and
`pod-init/`, the init container of the network functions' pods.

TOSSI Core is based on Aether SD-Core (Open Networking Foundation), which is derived from free5GC, with the user plane
from the SD-Core UPF and BESS, and eUPF by Edgecom LLC.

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
| `nfs/mcx` | [tossi-mcx](https://github.com/TOSSI-Foundation/tossi-mcx) | Mission critical push-to-talk, data and video (MCPTT, MCData, MCVideo) |
| `libs/tossi-libs` | [tossi-libs](https://github.com/TOSSI-Foundation/tossi-libs) | Shared Go libraries: OpenAPI models, NAS, NGAP, logging |
| `pod-init/` | this repository | Init container image of the network functions' pods (`bind-tools`) |
| `deploy/` | this repository | TOSSI Core without the agents: `make install` |

**User plane.** The BESS UPF runs in `af_packet` mode (any NIC, the default), `af_xdp` mode, or DPDK mode (hugepages
and a DPDK-capable NIC). The eUPF is an eBPF/XDP user plane.

**Around the core.** MongoDB (subscriber and session data) and Kafka (analytics events for the NWDAF) run beside the
network functions.

## How it fits together

```
                  operator: TOSSI NMS (web)  ·  intents
                                  │
          ┌───────────────────────┴────────────────────────┐
          │  Tossi ANAF agents (optional)                   │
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

The network functions read their configuration from a configuration store: TOSSI NMS when the core is deployed with
the platform, or the store that `deploy/` installs. The UDR reads the subscribers from its database.

## Requirements

| | Minimum | Recommended |
|---|---|---|
| CPU | 4 cores, x86-64 with AVX (MongoDB needs it) | 8 cores |
| Memory | 8 GB | 16 GB |
| Disk | 20 GB free | 30 GB free |
| OS | Ubuntu 22.04 or 24.04 | |

The DPDK user plane needs hugepages and a DPDK-capable NIC; the default user plane needs neither.

## Deploy with the agents

The TOSSI-DEPLOY installer sets up Kubernetes, TOSSI NMS and the Tossi ANAF agents on a server with one command.
TOSSI Core is then deployed from the NMS **Deploy** page.

```bash
./tossi install --core    # Kubernetes, TOSSI NMS, the agents and the core's Deployment Agent
./tossi test              # pods, PFCP, N2 and the subscriber API
./tossi status            # pods, user plane, images and the Deployment Agent's view
```

`./tossi install` without `--core` also installs the RAN and SMO agents. `./tossi preflight` checks the server
without changing anything. See the TOSSI-DEPLOY README for the full steps.

## Deploy by hand

The `deploy/` folder installs the whole TOSSI Core without the NMS and the agents: Ansible playbooks and the core's own
Helm chart (`deploy/chart`), with every setting in `deploy/vars/core.yml`. It runs the NRF, AMF, SMF, AUSF, UDM, UDR,
PCF, NSSF, NEF, NWDAF, LMF, SenF, MCX, the UPF, the configuration store, MongoDB and Kafka.

**You need:** a Kubernetes cluster with Helm and Multus, the SCTP kernel module, and `ansible-core`
(`pip install --user ansible-core`). Keep the disk under 80% full: above 85% Kubernetes deletes unused images and
every install downloads them again.

### Step 1: get the code

```bash
git clone --recurse-submodules https://github.com/TOSSI-Foundation/TOSSI-CORE
cd TOSSI-CORE/deploy
```

### Step 2: set your values

Edit `vars/core.yml`. Every value has a working default; the ones a real site sets are marked `# CHANGE ME`:

| Setting | What it is | Default |
|---|---|---|
| `k8s.kubeconfig`, `k8s.become` | the cluster's kubeconfig; `become: true` when only root reads it (RKE2, K3s) | `~/.kube/config` |
| `network.plmn`, `network.tac`, `network.slice` | PLMN, tracking area and slice; gNBs and SIMs use the same | 001/01, TAC 1, SST 1 / SD 010203 |
| `network.dnns` | data networks and their UE address pools | `internet`, 172.250.0.0/16 |
| `subscribers` | SIMs: IMSI, K, OPc | test SIMs (below) |
| `upf.type` and its mode | the user plane (table below) | BESS `af_packet` |
| `upf.access`, `upf.core` | two small networks between the UPF and this server; both must be free | 192.168.252.0/24, 192.168.250.0/24 |
| `upf.ran_subnet` | where the gNBs' N3 addresses are | 172.20.0.0/16 |
| `upf.macvlan.parent` | the NIC the UPF's macvlans sit on | the default-route NIC |
| `store.admin_password` | the configuration store's first account | change it |
| `log_level`, `log_color` | `info` or `debug`; coloured lines in `kubectl logs` | `info`, on |

**Test SIMs.** The defaults hold five test SIMs: `001010000000001` and `001010000000002` (3GPP TS 35.208 test set 1),
and `001010100000001`, `001010100007487`, `001010100007488` (the TOSSI RAN simulator's UEs). Replace them on a real
network.

### Step 3: install, check, remove

```bash
make install   # install the whole core; run again after changing vars/core.yml
make status    # pods, NRF registrations, AMF on SCTP 38412, PFCP association, subscribers
make remove    # the release, the namespace, the data folders and the UPF's host network
```

`make install` checks the server first (cluster, Helm, Multus, SCTP, free subnets and ports), pulls the images, sets up
the UPF's host network, installs the chart, writes the PLMN, slices, data networks and subscribers, and checks the
result. Running it again changes only what differs: a new subscriber is added, an existing one is never overwritten.
`make remove` leaves Kubernetes and the rest of the server as they are.

### UPF modes

| `upf.type` | Mode setting | Needs |
|---|---|---|
| `bess` | `bess.mode: af_packet` (default) | any NIC (two macvlans) |
| `bess` | `bess.mode: af_xdp` | two whole NICs (`upf.whole_nics`) |
| `bess` | `bess.mode: dpdk` | SR-IOV VFs bound to vfio-pci, 1 GiB hugepages |
| `eupf` | `eupf.attach: generic` | any NIC (two macvlans) |
| `eupf` | `eupf.attach: native` | two whole NICs with native XDP |

## Connecting a gNB

| gNB setting | Value |
|---|---|
| AMF (N2) | the server's address, SCTP port 38412 |
| PLMN, TAC, slice, DNN | the same as the core |
| UPF (N3, GTP-U) | the UPF's access address (`upf.access.upf`, default 192.168.252.3) |

A gNB on the same server with host networking works as it is. For a gNB on another server, put its N3 subnet in
`upf.ran_subnet`, and on the gNB's server add a route to the access subnet through this server
(`ip route add 192.168.252.0/24 via <this server>`). With the agents, the Deployment Agent sets these routes.

## Build from source

```bash
git clone --recurse-submodules https://github.com/TOSSI-Foundation/TOSSI-CORE
cd TOSSI-CORE
go work sync      # go.work links every network function to the local libs/tossi-libs
```

A change to `libs/tossi-libs` builds against every network function at once. To change one network function, work in
its own repository, then move its submodule here. Each network function's repository builds its own image.

The `pod-init` image is built with `make docker-build` in `pod-init/`.

## Project layout

```text
nfs/          the network functions, one git submodule each
libs/         tossi-libs, the shared Go library (git submodule)
deploy/       Ansible playbooks, Helm chart and vars/core.yml for a standalone install
pod-init/     init container image of the network functions' pods
go.work       Go workspace over every network function and libs/tossi-libs
```

## License

Licensed under the Apache License, Version 2.0 (see [LICENSE](LICENSE)). Each network function's repository carries
its own licence files. This repository and the network functions contain code from the projects listed in References;
their copyright notices are kept in the source files, in [NOTICE](NOTICE) and in each repository's own NOTICE file.

TOSSI Core is not affiliated with or endorsed by the Linux Foundation, the Open Networking Foundation, the Aether
project, Intel, Canonical, free5GC or Edgecom. Their names are used only to say where the code comes from.

## References

| Project | Use in this repository | Licence |
|---|---|---|
| [Aether SD-Core](https://github.com/omec-project) | Upstream of the control plane network functions, the SD-Core UPF and `pod-init/` | Apache-2.0 |
| [free5GC](https://www.free5gc.org/) | Upstream of SD-Core's control plane network functions | Apache-2.0 |
| [SD-Core UPF](https://github.com/omec-project/upf) | Upstream of tossi-upf | Apache-2.0 |
| BESS (Berkeley Extensible Software Switch) | Data plane of tossi-upf | BSD-3-Clause |
| [eUPF by Edgecom LLC](https://github.com/edgecomllc/eupf) | Upstream of tossi-eupf | Apache-2.0 |
| [tossi-libs](https://github.com/TOSSI-Foundation/tossi-libs) | Shared Go library of every network function (`libs/tossi-libs`) | Apache-2.0 |
| TOSSI-DEPLOY | Installer of the platform and the agents | Apache-2.0 |
| TOSSI NMS | Configuration store and operator console of the core | Apache-2.0 |
| [TOSSI-ANAF](https://github.com/TOSSI-Foundation/TOSSI-ANAF) | Agents that deploy, watch and repair the core | Apache-2.0 |
| 3GPP TS 23.501 | System architecture for the 5G System | Specification |
| 3GPP TS 23.502 | Procedures for the 5G System | Specification |
| 3GPP TS 24.501 | Non-Access-Stratum (NAS) protocol for 5GS | Specification |
| 3GPP TS 38.413 | NG Application Protocol (NGAP) | Specification |
| 3GPP TS 29.244 | PFCP: interface between the control plane and the user plane | Specification |
| 3GPP TS 29.281 | GPRS Tunnelling Protocol User Plane (GTPv1-U) | Specification |
| 3GPP TS 35.208 | Milenage test data (test SIMs) | Specification |
