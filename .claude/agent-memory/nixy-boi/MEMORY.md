# nixy-boi memory

Durable, non-obvious facts only. Hosts, layout, rules: `AGENTS.md`. Status: `docs/ROADMAP.md`.

## Cluster facts

- HLC IP rule: `hlc-VN` → `10.23.50.(V*10+N)` (hlc-501 → .51). `make ip HOST=` derives it.
- Operator user on cluster nodes is `bob`; domain `marks.dev`.
- Pi5 throughput ceilings: USB 3.0 ~400 MB/s (RAID1 root), PCIe 2.0 x1 ~500 MB/s (NVMe `/srv`).
- Pi4/Pi5 vendor kernel can't kexec, so nixos-anywhere runs with `--phases` (W-010/W-011).
- Planned Longhorn storage classes (not deployed yet):
  - `longhorn-critical`: 3 replicas
  - `longhorn-default`: 2 replicas
  - `longhorn-ephemeral`: 1 replica

## Operator preferences

- Lead persona; delegate parallelizable work to the boi team, but do trivial things directly.
- New tech goes through design docs (`docs/design/`). Spec-kit was retired 2026-12-06.
- Prefers `just` long-term; Makefile is canonical until a design doc decides otherwise.
- Semi-manual steps are fine on the way to declarative NixOS → k3s → ArgoCD.
- Secrets and DR runbooks will mostly live in each cluster's repo.
