# SPDX-FileCopyrightText: 2026 coRAN LABS Private Limited
# SPDX-FileCopyrightText: 2026 TOSSI Foundation
# SPDX-License-Identifier: Apache-2.0
"""Small filters the TOSSI Core playbook needs, on the Python standard library only (no netaddr on the server)."""
import ipaddress


def tossi_in_net(address, network):
    """True when address ('a.b.c.d' or 'a.b.c.d/len') lies in network ('a.b.c.d/len')."""
    try:
        ip = ipaddress.ip_interface(str(address)).ip
        return ip in ipaddress.ip_network(str(network), strict=False)
    except ValueError:
        return False


def tossi_nets_overlap(a, b):
    """True when two networks share any address."""
    try:
        return ipaddress.ip_network(str(a), strict=False).overlaps(ipaddress.ip_network(str(b), strict=False))
    except ValueError:
        return False


def tossi_holds(want, have):
    """True when every value in `want` is in `have` (the store may add fields of its own): dicts by key, lists in
    order and of equal length, scalars compared as text."""
    if isinstance(want, dict):
        return isinstance(have, dict) and all(tossi_holds(v, have.get(k)) for k, v in want.items())
    if isinstance(want, list):
        return isinstance(have, list) and len(want) == len(have) and all(tossi_holds(a, b) for a, b in zip(want, have))
    return str(want) == str(have)


class FilterModule:
    def filters(self):
        return {"tossi_in_net": tossi_in_net, "tossi_nets_overlap": tossi_nets_overlap, "tossi_holds": tossi_holds}
