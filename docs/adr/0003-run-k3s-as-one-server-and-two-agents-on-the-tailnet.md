# 3. Run K3s as one server and two agents on the tailnet

Date: 2026-11-07

Three small PCs run K3s with one server, two agents and embedded etcd, and all three carry workloads and storage. The bundled ingress, load balancer, storage, DNS and metrics are switched off, so that Flux installs and versions their replacements. The API has a single point of failure: running workloads survive the loss of the server, and recovery is a rebuild from git. Address ranges and policies leave room for a target of three servers and three agents. Pod traffic between nodes runs over the tailnet inside WireGuard, although the nodes share a switch. It was moved there to reach cloud nodes that no longer exist, and it has not been moved back. The price is lower throughput on a local path and a pod network that depends on Tailscale.

## Rejected

- kubeadm: heavier to run and operate than three nodes warrant.
- k0s: comparable to K3s, but with weaker NixOS support.
- Docker Compose or Nomad: neither offers the Kubernetes API that everything else here builds on.
- Two servers: etcd loses quorum when either fails, so two are worse than one.
- The bundled components: they would compete with the ones Flux manages.
