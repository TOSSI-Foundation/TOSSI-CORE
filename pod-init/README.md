<!--
SPDX-FileCopyrightText: 2021 Open Networking Foundation <info@opennetworking.org>

SPDX-License-Identifier: Apache-2.0
-->

# pod-init

Small image used by TOSSI Core pods as an init and helper container. It
packages network utilities (`bind-tools`: `dig`, `nslookup`, `host`) that pod
startup scripts use to wait for services and resolve names.

## Build

```
make docker-build
```

The image is named `tossi/pod-init`.

## Reach out to us

Raise a GitHub issue in this repository.
