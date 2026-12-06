# Roadmap

Status of each project and what's next. Updated by `/debrief`. Last updated: 2026-12-06.

**Priority order:** Ecto-1 bring-up → HLC k3s cluster → Gibson install. Cross-cutting work gets pulled in wherever it unblocks one of these.

**End-state goal (all clusters):** a declarative path from bare metal to managed k8s.
- New machine → NixOS provisioned from this flake.
- k3s roles, labels and disks declared in Nix.
- ArgoCD bootstrapped, and from then on it owns everything in-cluster (Longhorn, ingress, certs, apps) via app-of-apps.
- Semi-manual task-runner steps are acceptable along the way.

## Silicon (ThinkPad X1 Carbon): live

- Running the full config and iterating, mostly desktop and gaming tweaks.
- Open polish items (from README): GRUB theme, power settings, polybar battery and click actions, GTK theming via home-manager, OS keyring, disk encryption.

## Gibson (desktop, RTX 3080): config ready, not installed

Phases 1–2 of the old spec 002 are done: scaffold and repo restructure. What's left (details in `docs/archive/specs/002-gibson-nixos-onboard/tasks.md`):

1. **Install**
   - Real `hardware-configuration.nix`.
   - Mounts: `/` on 2TB NVMe; Ubuntu NVMe at `/mnt/ubuntu`, games XFS at `/srv` and HDD at `/mnt/hdd`, all three `nofail`.
   - GRUB dual-boot with os-prober, plus a manual Ubuntu fallback entry.
   - Suspend, NetworkManager, an NVIDIA TTY fallback.
2. **Desktop**
   - Triple-monitor xrandr and workspace-to-monitor mapping.
   - Directional workspace moves.
   - glx picom.
   - Polybar without battery.
   - Per-host assets.
3. **Peripherals**
   - xpad controller test.
   - `hardware.new-lg4ff` for the G29.
   - HID udev `uaccess` rules.
4. **Audio**: verify PipeWire 5.1 and NVIDIA HDMI deprioritization.
5. **Dedup** (W-018)
   - i3 `common.nix` plus per-host deltas.
   - `custom.hostProfile` options plus a single parameterized `polybar.nix`.
   - Review the other duplicated modules.
6. **Validation**: Silicon stays unchanged, plus a daily-workflow test on both hosts.

## HLC: Happy Little Cloud (Pi cluster): NixOS done, k3s not started

**Done**
- NixOS provisioned on hlc-401 and hlc-501/502/504/505/506/508:
  - USB RAID1 root, NVMe `/srv`.
  - Provisioning, update, rollback and recovery targets.
- k3s is installed but deliberately stopped (`modules/nixos/k8s.nix`). `docs/k3s-runbook.md` is a manual runbook.

**Not yet usable**
- Snapshot 2026-12-06:
  - hlc-501..506 and hlc-508 are up on NixOS 25.11. hlc-503 is reachable from gibson; silicon had a stale known_hosts entry.
  - hlc-401 (init server) is provisioned but not answering ping. Needs triage before k3s bring-up.
  - hlc-507 is down until its USB-C power adapter is replaced.
  - hlc-503 is still in Makefile `DECOM_HOSTS` and W-015 is still open, both from the 2026-05 USB-controller defect. Confirm its state, then remove it from the list and resolve W-015.
- hlc-402..404 still run Debian and host marks.dev and mr-poopybutthole. They stay untouched until the new cluster reaches parity and DNS cuts over.

**GitOps** (`~/git/happy-little-cloud`)
- Helm app-of-apps for the sites.
- ArgoCD, cert-manager and NFS storage were installed by hand. The root Application is not in git, and there is no Longhorn or MetalLB.
- Known and accepted: an AWS access key ID and an old join token are committed in that public repo. They get rotated out when HLC is re-bootstrapped from scratch on current k8s, with proper secrets management.

**Next**
- Declarative k3s roles (server/agent), a token from secrets, node labels.
- Bootstrap ArgoCD with the root app.
- Longhorn on the Pi 5 NVMe, using the storage-class tiers planned in nixy-boi memory.
- Cut over, then reflash 402–404.

**Open workarounds**: W-002, W-010–W-019 (see `docs/workarounds.md`).

## Ecto-1: new separate cluster, starting next

- Hardware purchased. It starts as a single node and grows to at most 4.
- It gets its own GitOps repo (TBD) and its own ArgoCD, using the same provisioning pattern as HLC.
- Design: [0004](design/0004-ecto-1-egon.md) (Draft, in review). It covers egon
  from bare metal to the HLC end state, with k3s installed and stopped.
- Hardware: [handoff](ecto-1-hardware-handoff.md) plus the operator-confirmed
  purchases in 0004. The HBA is in transit, so the SATA SSDs come online
  later.
- Network: VLAN 52 `10.23.52.0/24`, routed by the Switch Pro 48. Nodes get
  blocks of ten from `.110` (egon), `.120` (peter), `.130` (ray) and `.140`
  (winston). Cluster-wide addresses start at `.100`.

## Cross-cutting

- **initrd host key in git** (W-019): known and accepted until secrets management lands. It only matters for node bootstrap and RAID-fallback rescue.
- **Secrets**: sops-nix is a flake input but unused. Using it would close W-002 and W-012 (signing key). Cluster secrets most likely live in each cluster repo.
- **Task runner**: the operator wants `just`. Decide whether to migrate the Makefile or run both side by side.
- **DR runbooks**: per cluster, in each cluster repo. This repo's `make recover*` targets cover node-level recovery.
- **Internal DNS fleet** (candidate 0007; operator idea, 2026-12-06):
  - **Shape**: about 3 identical NixOS nodes on the permanent main network
    (VLAN 42), outside the rack (closet via conduit). Each one does
    filtering, internal zones, and other DNS-like services such as NTP.
    Redundancy comes from multiple physical hosts, all configured
    declaratively.
  - **Hardware**: spare Pi 3s (1 GB RAM; 3B is 100 Mbit, 3B+ about 300 Mbit,
    which is plenty for DNS). They boot from SD, so the OS should be
    read-mostly with logs in RAM. Today's pihole Pi 4 could join the fleet or
    retire.
  - **Stack to evaluate**: per node, a filtering resolver, an authoritative
    server for internal zones, and a recursive resolver. For the filter, Blocky
    is stateless and config-only, so identical nodes need no gravity sync;
    the alternatives are AdGuard Home and the NixOS pihole module. For the
    internal zones (split-horizon `marks.dev` / `eagleworld.net`), Knot, NSD
    or CoreDNS. For recursion, unbound. Plus external-dns from the clusters
    (RFC2136) and chrony.
  - **Reaching it from every VLAN, two options to compare**:
    - (a) Nodes stay on VLAN 42 only. A keepalived/VRRP VIP floats between
      them, and each VLAN gets a firewall hole to `VIP:53`. VLAN isolation
      stays intact. Drops 0004's per-VLAN `.10` idea, so clients use the
      VIP instead.
    - (b) Nodes are trunked into every VLAN, with a VRRP `.10` in each. This
      keeps per-VLAN `.10`, but every DNS box becomes multi-homed across all
      VLANs, so forwarding must be hard-off. It's also a lateral-movement
      path.
    - Gateway DNAT doesn't help for an in-subnet `.10`: clients ARP for it
      locally, and the switch-routed VLAN 52 has no NAT at all.

## Candidate design docs

| # | Topic |
|---|-------|
| 0001 | Task runner: make → just |
| 0002 | Cluster provisioning model: NixOS k3s roles, join tokens, labels and taints; bootstrapping ArgoCD and the root app; shared by HLC and Ecto-1 |
| 0003 | Secrets: sops-nix and age, host keys, the boundary between nix-config and the cluster repos, SealedSecrets/ESO in-cluster |
| 0004 | Ecto-1 bring-up: hardware, network, disks, Longhorn, repo layout |
| 0005 | DR strategy: etcd snapshots, Longhorn backups, rebuild-from-git drill |
| 0006 | UniFi network config: audit VLANs, L3 routing, inter-VLAN policy (VLAN 1/42/50/52), VLAN 1 → 42 migration; decide whether to manage it as code |
| 0007 | Internal DNS fleet: ~3 identical NixOS Pi 3 nodes on VLAN 42 (filtering, authoritative internal zones, recursion, NTP); HA via VRRP; reachability per VLAN, either one VIP or a per-VLAN `.10` (see Cross-cutting) |
