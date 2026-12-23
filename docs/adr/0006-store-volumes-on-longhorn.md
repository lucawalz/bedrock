# 6. Store volumes on Longhorn

Date: 2026-11-07

Longhorn turns the nodes' local disks into replicated volumes, so that data survives the loss of any one node. Copies follow the value of the data. The default is one replica per node, data that can be fetched again gets one replica and no backup, and databases that already replicate themselves get a single replica on their own node. Volumes with an off-site backup are encrypted, so that the copies outside the house are ciphertext; one key serves every encrypted volume and is also held offline, because losing it loses every encrypted volume and backup. Declared sizes may exceed the disks, since a volume can grow but never shrink, and alerts watch the real headroom.

## Rejected

- Rook with Ceph: it expects more nodes and resources than three mini PCs can spare.
- local-path: it pins a volume to one node without replication.
- OpenEBS: its snapshot and backup integration fits the recovery plan less well.
- Shrinking declared sizes to fit the disks: Longhorn cannot shrink a volume, so each change is a migration.
