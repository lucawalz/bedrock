# 2. Declare every host with NixOS flakes

Date: 2026-11-07

Every machine, the three cluster nodes and the router, is a NixOS configuration in one flake. The nodes are generated from a shared inventory, disks are declared with disko and host secrets with agenix. A host configured by hand drifts from anything written down, and the aim is that any machine can be reinstalled from this repository and its secrets. The router belongs to the same flake so that the network is reviewed and applied like everything else. The price is that builds need a Linux machine, because the admin Mac cannot build the closures, and that firmware stays outside Nix and is patched by hand.

## Rejected

- Ansible: it describes steps rather than a state, so a playbook and the machine drift apart, which is what this repository exists to prevent.
- Configuring hosts by hand: nothing records the result, and a lost disk cannot be reproduced.
