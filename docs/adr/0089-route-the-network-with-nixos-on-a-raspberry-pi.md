# 89. Route the network with NixOS on a Raspberry Pi

Date: 2026-06-12

A Raspberry Pi running NixOS is the router, firewall, DHCP and DNS server for the cluster, instead of a firewall appliance. The ISP router has no zones, and the Pi was at hand. Its rules are declared in the same flake as the nodes, so a firewall change is reviewed and applied like any other. The network is split into a trusted zone for the servers and an untrusted zone, and the firewall keeps both away from the home network. Each zone's number is part of its addresses, so an address shows where it belongs. The price is that features an appliance bundles are assembled by hand, and that one small computer is the only way in and out of the cluster's network.

## Rejected

- OPNsense: it does not run on the Pi's processor, and its configuration lives in its own interface rather than in git.
- VyOS: declarative, but a second configuration system beside NixOS.
- A consumer router with custom firmware: its configuration lives on the device.
- One flat home network: a compromised service could reach personal devices.
- Addresses in the usual home ranges: they say nothing about the zone and collide with common defaults.
