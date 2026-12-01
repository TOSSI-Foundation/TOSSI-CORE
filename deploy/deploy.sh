#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 TOSSI Foundation
# SPDX-License-Identifier: Apache-2.0
#
# deploy/deploy.sh: TOSSI Core on this machine without the agents, by the release steps of TOSSI-DEPLOY.
# A thin entry: every step is TOSSI-DEPLOY's own (Ansible), run in order.
#
#   ./deploy/deploy.sh [--vars FILE] [--no-k8s]        install: Kubernetes, TOSSI NMS, TOSSI Core, health check
#   ./deploy/deploy.sh --remove [--with-k8s]           remove TOSSI Core and TOSSI NMS (and Kubernetes)
#
#   --vars FILE   your settings (PLMN, data interface, UPF mode, UE pool): a YAML file in the shape of
#                 TOSSI-DEPLOY's vars/main.yml, laid over it
#   --no-k8s      use the Kubernetes this machine already runs
#
# TOSSI-DEPLOY is used from $TOSSI_DEPLOY_DIR, else ../TOSSI-DEPLOY beside this repository, else cloned once into
# .tossi-deploy/ here.
set -euo pipefail
here=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
remove=no k8s=yes vars=""
while [ $# -gt 0 ]; do
	case "$1" in
	--remove) remove=yes ;;
	--with-k8s) k8s=remove ;;
	--no-k8s) k8s=no ;;
	--vars) vars=$(readlink -f "${2:?--vars needs a file}"); shift ;;
	-h | --help) sed -n '5,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
	*) echo "unknown option $1 (see --help)" >&2; exit 2 ;;
	esac
	shift
done
[ -z "$vars" ] || [ -f "$vars" ] || { echo "no such file: $vars" >&2; exit 2; }

dep=${TOSSI_DEPLOY_DIR:-}
[ -n "$dep" ] || { [ -x "$here/../TOSSI-DEPLOY/tossi" ] && dep=$(cd "$here/../TOSSI-DEPLOY" && pwd); } || true
if [ -z "$dep" ]; then
	dep=$here/.tossi-deploy
	[ -x "$dep/tossi" ] || git clone --depth 1 https://github.com/TOSSI-Foundation/TOSSI-DEPLOY "$dep"
fi
cd "$dep"
step() { echo; echo "== $*"; }
make_() { ./tossi make "$1" ${vars:+"$vars"}; }

if [ $remove = yes ]; then
	step "remove TOSSI Core";  make_ tossi-5gc-uninstall
	step "remove TOSSI NMS";   make_ tossi-nms-uninstall
	if [ $k8s = remove ]; then step "remove Kubernetes"; make_ tossi-k8s-uninstall; fi
	echo; echo "TOSSI Core removed."
	exit 0
fi

step "check this machine";      ./tossi preflight
step "this machine as the release's server"; ./tossi target host local
if [ $k8s = yes ]; then step "Kubernetes (kubeadm, Calico, Multus)"; make_ tossi-k8s-install; fi
step "TOSSI NMS: the core's configuration store";  make_ tossi-nms-install
step "TOSSI Core: user plane network and every network function"; make_ tossi-5gc-install
step "health check";            make_ tossi-verify
echo
echo "TOSSI Core is running in the namespace tossi-core. Add subscribers in TOSSI NMS: http://<this machine>:5000"
