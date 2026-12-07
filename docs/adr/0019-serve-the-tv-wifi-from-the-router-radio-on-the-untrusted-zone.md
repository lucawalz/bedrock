# 19. Serve the TV Wi-Fi from the router radio on the untrusted zone

Date: 2026-12-07

## Status

Accepted

## Context

The LG TV needs Wi-Fi, and it is the least trusted device in the house: it phones home to LG and runs software the owner cannot audit. It belongs in the untrusted zone (`10.30.0.0/24`), where the router firewall allows internet egress and denies the home subnet and VLAN 20. The zone existed only as a wired VLAN, so it had no Wi-Fi. A TV also ignores the DNS server it is given when it has one hardcoded, so the zone needs DNS enforced by the router, not by DHCP alone.

## Decision

- The Raspberry Pi router serves the SSID `bedrock-tv` from its onboard radio `wlan0` with hostapd: 5 GHz, channel 36, country code `DE`, Wi-Fi 4 and Wi-Fi 5. Authentication is WPA2-PSK in `wpa2-sha1` mode, so the TV needs no protected management frames. The password is the agenix secret `secrets/tv-wifi-password.age`, passed through the module's password-file option.
- The radio is bridged into `br30`, the same bridge that carries VLAN 30. The zone keeps its address `10.30.0.1/24`, its kea pool and its firewall rules, so Wi-Fi clients and wired clients are treated alike. hostapd starts only after the `br30` device exists.
- The router redirects every port 53 query from `br30`, TCP and UDP, to AdGuard with a DNAT rule, and rejects port 853, so the TV cannot bypass AdGuard through a hardcoded resolver or DNS-over-TLS.
- AdGuard adds the HaGeZi LG webOS blocklist to cut the TV's telemetry.

## Alternatives considered

- A VLAN-aware access point would give better range and more radios, but costs hardware for one TV.
- The ISP router's guest Wi-Fi costs nothing, but its clients bypass AdGuard and the router firewall, so the DNS enforcement and the zone rules would not apply. Rejected.
- The Pi's onboard radio is free and keeps every rule in one place, at the price of limited range and a single radio. Chosen.

## Consequences

- Casting and LAN discovery from home devices to the TV do not work, because the zone is isolated from the home subnet. Controlling the TV from a phone on the home Wi-Fi fails the same way.
- DNS-over-HTTPS to a hardcoded IP address cannot be blocked by port, so a TV that uses it can still bypass AdGuard.
- The Pi now carries the TV's Wi-Fi traffic. Range depends on where the Pi sits, and the single radio limits the zone to one SSID on one channel.
- Replacing `secrets/tv-wifi-password.age` and deploying the router changes the Wi-Fi password.
