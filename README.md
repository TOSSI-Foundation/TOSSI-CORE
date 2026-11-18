# TOSSI Core

An open 5G standalone core from the TOSSI Foundation: AMF, SMF, UPF, NRF, AUSF, UDM, UDR, PCF, NSSF, NEF, NWDAF, plus LMF (positioning) and MCX (mission-critical push-to-talk, data and video).

This repository brings every network function together at matching versions, as git submodules, and installs the core with one command.

> **Draft.** `deploy/deploy.sh`, `deploy/test.sh`, `deploy/values.yaml` and `deploy/helm/tossi-core` are still to be added (see the repository plan).

---

## Two ways to run TOSSI Core

### 1. Recommended: with TOSSI agents (TOSSI Deploy)

TOSSI Deploy installs the whole platform on a server with one command: Kubernetes, TOSSI NMS, the TOSSI agents that watch the network and repair it, and the RAN deployment services. You then deploy TOSSI Core and a TOSSI RAN configuration from the NMS.

```bash
git clone https://github.com/TOSSI-Foundation/TOSSI-DEPLOY
cd TOSSI-DEPLOY
./tossi install
```

1. Open `http://<server>:5000` and create your account. The first one is the administrator.
2. Go to **Deploy**, set the PLMN, subscribers and user plane, and deploy **TOSSI Core**.
3. Check the core end to end with five simulated UEs: `./tossi test`

Full guide: the [TOSSI-DEPLOY README](https://github.com/TOSSI-Foundation/TOSSI-DEPLOY).

### 2. Core only (no agents)

Runs the 5G core and TOSSI NMS (the core's configuration server and subscriber store) on an existing Kubernetes cluster, without the agents.

**You need:**
- Kubernetes 1.28 or newer, with SCTP enabled (for N2);
- Helm 3;
- Multus, for the UPF's N3 and N6 interfaces;
- an x86-64 server with at least 4 CPUs, 8 GB RAM and 40 GB disk;
- for the DPDK user plane: hugepages and a DPDK-capable NIC. The default `af_packet` user plane needs neither.

**Install:**

```bash
git clone --recurse-submodules https://github.com/TOSSI-Foundation/TOSSI-CORE
cd TOSSI-CORE
# set your PLMN, slice, DNN / UE pool and the N2, N3, N6 interfaces first
$EDITOR deploy/values.yaml
./deploy/deploy.sh
```

`deploy.sh` checks the cluster (SCTP, Multus, Helm), then installs TOSSI Core 1.0.0 in the namespace `tossi-core`. Run it again after changing `values.yaml`; it upgrades in place.

**Check:**

```bash
kubectl -n tossi-core get pods      # every pod Running
./deploy/test.sh                    # 5 simulated UEs register and pass data
```

Add subscribers in TOSSI NMS at `http://<server>:5000`.

**Remove:**

```bash
./deploy/deploy.sh --remove
```

---

## What is inside

| Folder | Repository | Network function |
|---|---|---|
| `nfs/amf` | [tossi-amf](https://github.com/TOSSI-Foundation/tossi-amf) | Access and Mobility Management |
| `nfs/smf` | [tossi-smf](https://github.com/TOSSI-Foundation/tossi-smf) | Session Management |
| `nfs/upf` | [tossi-upf](https://github.com/TOSSI-Foundation/tossi-upf) | User Plane (BESS data plane + PFCP agent) |
| `nfs/eupf` | [tossi-eupf](https://github.com/TOSSI-Foundation/tossi-eupf) | User Plane, eBPF alternative |
| `nfs/nrf` | [tossi-nrf](https://github.com/TOSSI-Foundation/tossi-nrf) | Network Repository |
| `nfs/ausf` | [tossi-ausf](https://github.com/TOSSI-Foundation/tossi-ausf) | Authentication Server |
| `nfs/udm` | [tossi-udm](https://github.com/TOSSI-Foundation/tossi-udm) | Unified Data Management |
| `nfs/udr` | [tossi-udr](https://github.com/TOSSI-Foundation/tossi-udr) | Unified Data Repository |
| `nfs/pcf` | [tossi-pcf](https://github.com/TOSSI-Foundation/tossi-pcf) | Policy Control |
| `nfs/nssf` | [tossi-nssf](https://github.com/TOSSI-Foundation/tossi-nssf) | Network Slice Selection |
| `nfs/nef` | [tossi-nef](https://github.com/TOSSI-Foundation/tossi-nef) | Network Exposure |
| `nfs/nwdaf` | [tossi-nwdaf](https://github.com/TOSSI-Foundation/tossi-nwdaf) | Network Data Analytics |
| `nfs/lmf` | [tossi-lmf](https://github.com/TOSSI-Foundation/tossi-lmf) | Location Management (positioning) |
| `nfs/mcx` | [tossi-mcx](https://github.com/TOSSI-Foundation/tossi-mcx) | Mission-critical services (MCPTT, MCData, MCVideo) |
| `libs/tossi-libs` | [tossi-libs](https://github.com/TOSSI-Foundation/tossi-libs) | shared Go libraries: OpenAPI, NAS, NGAP, logging |
| `pod-init/` | (this repo) | the init container of the network functions' pods (image `tossi-core-pod-init`) |
| `deploy/` | (this repo) | one-command install, test and values |

Every submodule is pinned to the same release tag as this repository.

## Images

Each network function's own repository builds and publishes its image, named after that repository and tagged with the release. This repository builds one image itself: `pod-init/` (the init container of the network functions' pods), published as `tossi-core-pod-init`:

```
tossi-dockerhub/tossi-amf:1.0.0
tossi-dockerhub/tossi-upf-bess:1.0.0     # repos that build several images: <repo>-<part>
tossi-dockerhub/tossi-core-pod-init:1.0.0
```

`deploy/values.yaml` pins exactly these versions, so a TOSSI-CORE release always installs the images built from the submodules it pins.

## Developing

```bash
git clone --recurse-submodules https://github.com/TOSSI-Foundation/TOSSI-CORE
cd TOSSI-CORE
go work sync       # go.work links every NF to the local libs/tossi-libs, so a library change builds everywhere at once
```

To change one network function, work in its own repository, tag a release, then move the submodule here.

## Licence

Each network function keeps the licence of the project it comes from (Apache-2.0 for the omec-project and free5GC components). See `LICENSES/` and `UPSTREAM.md` in each repository.
