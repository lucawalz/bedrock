# 1. Reconcile the cluster from git with the Flux Operator

Date: 2026-11-07

Flux applies everything in the cluster from this repository and the private secrets repository, and the Flux Operator installs Flux itself from a declared instance. Anything changed by hand is temporary, and a lost cluster is rebuilt from git with a bootstrap script and the offline keys. Order comes from declared dependencies between Kustomizations, because a cold start exposes gaps that a running cluster hides. A failed upgrade is retried, never rolled back: a rollback has no target when the first install fails, which stranded releases on the first cold rebuild, and a visible stall is safer than an automatic rollback in the middle of an upgrade of a stateful component. Recovery is a fix in git.

## Rejected

- Argo CD: it brings its own UI, resource types and a heavier presence than one operator needs.
- Plain `flux bootstrap`: it leaves a frozen install, where every controller change is regenerated and committed by hand.
- Automatic rollback of failed releases: it fails on first installs and leaves stateful components in a worse state than a stall.
