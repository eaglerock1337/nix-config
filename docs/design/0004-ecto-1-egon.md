# 0004: Ecto-1 bring-up — egon.eagleworld.net

- **Status**: Draft
- **Date**: 2026-12-06
- **Scope**: new host `egon` (Ecto-1 node 1); new Ecto-1 GitOps repo; nix-config `flake.nix`, `hosts/`, `lib/`

## Context

Ecto-1 is a new k3s cluster, separate from HLC (ROADMAP: priority 1). Its
hardware has been bought. It starts as one node and can grow to four. It gets
its own GitOps repo and ArgoCD instance, and follows the HLC provisioning
pattern (NixOS from this flake → k3s → ArgoCD app-of-apps).

Already in the repo:
- `modules/nixos/operator.nix` names `slimer` as the Ecto-1 operator user.
- `lib/hlc.nix` (`mkHlcNode` / `mkHlcProvision`) is HLC-specific: Pi hardware,
  USB RAID1 root, `marks.dev`, and an IP rule keyed on the hostname.

Background (marks.dev `site/ecto-1.md`): Ecto-1 replaces the aging servers
`delorean` (web/file server) and `yanosh` (offline), plus the Plex role on
`stapler`. It will have four Ryzen nodes named `egon`, `peter`, `ray` and
`winston`, and runs the same stack as HLC. Planned workloads:
- the `eagleworld.net` homepage and reverse proxy, plus `old.` and `minecraft.`
  legacy sites
- a fileserver for HLC's Nextcloud
- the Plex stack
- game servers: Vintage Story, Skyrim Together, BeamMP, Satisfactory,
  Minecraft and Tekkit

egon hardware: the operator confirmed the purchases on 2026-12-06. This list
supersedes [`docs/ecto-1-hardware-handoff.md`](../ecto-1-hardware-handoff.md)
wherever they differ. It is installed in one case, except the HBA (in transit),
the 20 mm fans and the front-USB adapter. Nothing has been enumerated yet.
- **CPU / board**: Ryzen 9 9900X (x86_64) on an ASRock Rack AM5D4ID-2T/BCM.
  - It boots UEFI, so the Pi workarounds (W-010, W-011, SD bootstrap,
    `raid-fallback`) don't apply.
- **RAM**: 2× KLEVV Bolt V 2×16 GB DDR5-6000 CL28, 64 GB total.
  - These are consumer non-ECC UDIMMs.
  - Expect the 4-DIMM (2DPC) setup to train below 6000; record what
    `dmidecode` reports.
- **BMC**: AST2600 with IPMI and remote KVM. This gives out-of-band console and
  virtual-media install and recovery.
- **NIC**: 2× 10GBASE-T (RJ45) on Broadcom BCM57416 (`bnxt_en`), plus one
  1 GbE RJ45 port (LAN1) [STH review; ASRock QIG].
  - Interface names come from enumeration and are never hard-coded.
  - The Switch Pro 48 has 48× 1 GbE RJ45 and 4× 10G SFP+. A 10G link needs a
    10GBASE-T SFP+ module; otherwise the port negotiates at 1 GbE.
- **NVMe**: Samsung 9100 PRO 2 TB, a PCIe 5.0 drive.
  - The M.2 slot is Gen5 x4 per STH (the handoff's "Gen4" is wrong), so it
    should run at full speed.
  - It runs hot in a 1U chassis, so watch its thermals.
  - It holds the OS and the fast tier. There is no root redundancy; the
    operator accepted that on 2026-12-06.
- **HBA**: LSI SAS 9211-8i (SAS2008, PCIe 2.0 x8, `mpt3sas`), on an x8
  ribbon.
  - The board has no onboard SATA, so all SATA goes through this card.
  - It needs IT-mode firmware for plain disk passthrough. Verify on arrival.
- **SATA**: 2× Silicon Power A55 2 TB SSDs in the 6-bay hot-swap cage. They
  hold bulk workload storage until the NAS exists, and are offline until the
  HBA arrives.
  - TRIM through SAS2008 may be unavailable. Check `lsblk -D` before relying on
    `fstrim`.
- Disks are addressed only by `/dev/disk/by-id`, because the HBA can reorder
  enumeration.

Storage tiers and durability, as stated by the operator on 2026-12-06:
- **NVMe**: the OS, plus workloads that need fast disk (databases).
- **SATA SSDs**: bulk workload storage for now.
- **NAS** (future; 8–12× 3.5" HDDs, outside the nodes): long-term bulk media.
  It does not exist yet and gets its own design.
- **OS**: must be recoverable in a DR scenario.
- **Databases**: backed up regularly.
- **Ephemeral workloads**: may be lost.

Network, as reported by the operator on 2026-12-06:
- egon goes on **VLAN 52 "eagleworld.net"**, subnet `10.23.52.0/24`, routed
  by the Switch Pro 48 at L3.
- VLANs stay isolated. The only traffic between them is what the switch L3
  explicitly allows.
- Today eagleworld.net is served by delorean on VLAN 1 (Default, on the UDM).
- VLAN 42 will replace Default on the Switch Pro, but that migration hasn't
  started.

The Pro 48 can be a VLAN's router and serve DHCP for it
([UniFi tech specs](https://techspecs.ui.com/unifi/switching/usw-pro-48),
[L3 help article](https://help.ui.com/hc/en-us/articles/360042281174)).

**Scope of this doc**: take egon from bare metal to the same end state HLC
reaches today. That state is NixOS provisioned from this flake, with k3s
installed, enabled but stopped (`modules/nixos/k8s.nix`), and
`k8s-health-check` passing. Cluster topology, ArgoCD, StorageClasses, and DB
backup tooling belong to the k8s cluster-management doc (candidate 0002).

## Goals / Non-goals

- Goal: egon is installed from this flake with nixos-anywhere. Disks are
  declared in disko by `by-id`. No hand-edited state on the host.
- Goal: **OS DR means a rebuild from git.** On a fresh NVMe, one command brings
  the host back. Reinstalling the OS onto the same NVMe keeps the fast-data
  area.
- Goal: the SATA SSDs (phase 4) serve as bulk workload storage, in a Longhorn
  SATA StorageClass with replica 2.
- Requirements this hands to the k8s/DR docs (0002/0005):
  - DBs live on the NVMe fast tier.
  - Short term, DB backups go to a separate volume in the SATA class
    (replica 2), so they survive an NVMe failure.
  - Off-prem copies go to Backblaze B2 (pencilled in), encrypted client-side,
    with the keys escrowed outside the cluster.
- Goal: static addressing on VLAN 52, with names under `eagleworld.net`, and a
  documented list of the inter-VLAN flows egon needs.
- Goal: k3s enabled but stopped, the same state as HLC (k8s doc hand-off).
- Goal: zero blast radius. silicon, gibson and every hlc-* evaluate unchanged.
- Non-goal: root redundancy (single NVMe accepted).
- Non-goal: the NAS (separate design once the hardware exists).
- Non-goal: k3s topology, ArgoCD, Longhorn, backup tooling (k8s doc).
- Non-goal: UniFi configuration as code. VLAN, routing and DHCP stay
  hand-managed; this doc only lists the requirements.
- Non-goal: BMC configuration in Nix (set up out-of-band, by hand).
- Non-goal: disk encryption and Secure Boot, for parity with HLC. Changing that
  is a security-posture decision and gets its own doc.
- Non-goal: generalizing `lib/hlc.nix`. Shared cluster helpers come with the k8s
  doc, once two real clusters show what is actually common.
- Non-goal: migrating services off delorean, yanosh or stapler.

## Decision

_Proposed, pending operator choices on the open questions._

**1. Flake composition: a parallel Ecto module with no new inputs.**
- `egon = nixpkgs.lib.nixosSystem { … }` in `flake.nix`, built from:
  - `disko.nixosModules.disko`
  - home-manager
  - `hosts/egon/configuration.nix`
- `modules/nixos/server/ecto/` mirrors `hlc/`:
  - `options.nix` and `default.nix`, which import `../common.nix` and
    `../../k8s.nix`
  - operator `slimer`, `networking.domain = "eagleworld.net"`
  - the MOTD and the prompt glyph
- `modules/hardware/am5d4id.nix` (new hardware module; needs operator
  approval):
  - `kvm-amd`, AMD microcode, `bnxt_en`, `mpt3sas`, `nvme`
  - systemd-boot
  - It is populated from `nixos-anywhere --generate-hardware-config
    nixos-generate-config` on the first install, then reviewed and committed.
- `disko/ecto.nix`: device paths are host options set to `by-id` values,
  mirroring `hlc.disko.*`.
- `home/slimer.nix` holds the operator's home-manager config (a copy of
  `bob.nix`'s shape).

**2. Install path: a per-host installer ISO booted through BMC virtual media,
then a single nixos-anywhere run.**
- `packages.x86_64-linux.egon-installer` is built on
  `installation-cd-minimal.nix` and adds:
  - the operator keys for root SSH
  - hostname `egon`
  - the same bond and static `10.23.52.110/24` as the installed system, so the switch's LACP config never has to change
- This mirrors HLC's per-host SD images. Nobody types at a console, and the
  install doesn't depend on DHCP on VLAN 52.
- nixos-anywhere detects the installer and skips kexec
  ([reference](https://nix-community.github.io/nixos-anywhere/reference.html)).
  There is no Pi-style phase splitting (W-010 and W-011 don't apply), and no
  `-provision` mini-closure, because gibson builds x86 natively and pushes over
  LAN.

**3. NVMe layout: GPT with an ESP and one LVM PV.**

| Part / LV | Size | FS | Mount | Notes |
|-----------|------|----|-------|-------|
| ESP | 1 GiB | vfat | `/boot` | systemd-boot |
| LV `root` | 256 GiB | ext4 | `/` | OS, `/nix`, `/var/lib/rancher` (etcd, containerd images) |
| LV `fast` | 1 TiB | xfs | `/srv/fast` | fast-tier PVs (DBs). Longhorn supports ext4/xfs |
| free | ~600 GiB | — | — | grow `root` or `fast` online when the split proves wrong |

- `reprovision` gets a "preserve `fast`" mode, the analog of HLC's
  `skipNvmeFormat`. An OS reinstall then reformats only the ESP and `root`.

**4. SATA (phase 4, after the HBA arrives): two independent Longhorn disks.**
- Operator decision, 2026-12-06. Each SSD gets its own xfs filesystem, mounted
  by `by-id` at `/srv/sata0` and `/srv/sata1`.
- No mdadm. Longhorn holds replica 2 across the two disks.
- Consequence for the k8s doc: with one node, replica 2 only schedules if
  Longhorn's node-level replica anti-affinity is soft (allowed on the same
  node). Disk-level anti-affinity then keeps the two replicas on different
  SSDs. Once peter joins, replicas spread across nodes.

**5. Networking: static, declared in Nix with systemd-networkd, bonded.**
- Everything lives on VLAN 52 (`10.23.52.0/24`), BMCs included. Each node gets
  a block of ten addresses; cluster-wide addresses start at `.100`. Operator
  plan, 2026-12-06:

  | Address | Use |
  |---------|-----|
  | `.1` | gateway (Switch Pro L3) |
  | `.100`–`.109` | cluster-wide: `.100` k8s API VIP, the rest for LB/ingress (k8s doc) |
  | `.110` | egon: primary (bond) |
  | `.111` | egon: second NIC, if it ever gets its own address |
  | `.115` | egon: BMC |
  | `.120` / `.121` / `.125` | peter: primary / second / BMC |
  | `.130` / `.131` / `.135` | ray |
  | `.140` / `.141` / `.145` | winston |

- **Link**: the two BCM57416 ports form an 802.3ad (LACP) bond at 1 GbE each,
  giving 2 Gbps aggregate. Any single flow is still capped at 1 Gbps.
- The bond is defined in systemd-networkd, with its members matched by MAC
  (recorded after enumeration). LAN1 is unused.
- **Switch side**: every cluster port lands on the Switch Pro 48 (operator,
  2026-12-06). Each node's two ports form a UniFi aggregate whose port profile
  has native VLAN 52, so the host sends and receives untagged frames and Nix
  configures no VLAN interface. The BMC port also uses native VLAN 52.
- 10G SFP+ ports on the switch are reserved for the NAS. The Nix side doesn't
  change if the nodes later move to 10G.
- Static addressing makes egon independent of where DHCP for VLAN 52 lives,
  and matches the explicit-IP style HLC uses.
- **BMC / LOM**: the end state is a dedicated **LOM VLAN 60,
  `10.23.60.0/24`** (operator, 2026-12-06).
  - The main network (VLAN 1, later 42) can reach it; the production VLANs
    (50, 52) cannot.
  - BMCs keep their last octet there, so egon's becomes `10.23.60.115`.
  - Only the BMC port is on VLAN 60. Node data ports never are.
- **Interim (provisioning)**: the BMC sits on VLAN 52 at `.115`, with the main
  network allowed in on 443 and 623/udp.
  - Accepted risk: until the move, anything on the nodes can reach the BMC at
    L2.
  - The move to VLAN 60 is a 0006 task. It changes only the BMC address and
    nothing in Nix.
- **Resolvers**: `10.23.1.120` (pihole, VLAN 1, moving to VLAN 42 later),
  then the UDM (`10.23.1.1`; the UDM answers on `.1` of each VLAN it routes). Both are
  reached through firewall holes from VLAN 52.
  - Once the 0007 DNS fleet exists, its VRRP VIP on VLAN 42 goes first and
    these become fallbacks. The firewall allows port 53 to the fleet's
    addresses (operator, 2026-12-06). There is no per-VLAN DNS IP and no NAT.
  - The resolver list is a single option in the Ecto module, so the fleet
    cutover and the pihole move are one-line changes.
  - Nodes must never depend on an in-cluster DNS service for their own boot.
- **Names**: the host's primary FQDN is `egon.eagleworld.net`
  (`networking.domain`; the Makefile uses it).
  - Both `egon.eagleworld.net` and `egon.marks.dev` get A records on pihole,
    pointing to `.110`.
  - The search domains are `eagleworld.net` and `marks.dev`.
- **Services pick a domain by purpose**: game servers under `eagleworld.net`,
  personal cloud (Nextcloud, primarily on HLC) under `marks.dev`. That's an
  ingress/cert concern for the k8s doc, not a host one.
- `/etc/hosts` gets the Ecto peers, like `hlc/hosts.nix` does.

**Required flows** (switch ACLs or UDM rules, managed by hand):

| From | To | Ports | Why |
|------|----|-------|-----|
| egon | internet | 80, 443 | nix cache, container registries |
| egon | pihole `10.23.1.120`, UDM `10.23.1.1` | 53/udp+tcp | name resolution |
| egon | NTP | 123/udp | time (etcd needs it) |
| VLAN 1 workstations (silicon, gibson) | egon | 22, 6443 | operator SSH, nixos-anywhere, kube API |
| (later) egon | HLC 10.23.50.0/24 | TBD | Nextcloud fileserver, per the k8s doc |

Path: VLAN 52 is switch-routed, VLAN 1 is UDM-routed, so VLAN 52 ↔ VLAN 1
traffic crosses the switch→UDM transit link and is subject to UDM firewall
policy. Verify flows from the hosts (phase 2), not just by reading the
controller UI. Getting the UniFi config itself in order is a separate side
quest (ROADMAP, candidate design 0006).

**6. Makefile: reuse the generic targets and add one cluster lookup.**
- `ECTO_HOSTS := egon peter ray winston`. For these hosts:
  - the domain is `eagleworld.net`
  - the user is `slimer`
  - the IP comes from a small name→octet table instead of the `hlc-VN` rule
- `dry-run`, `build`, `update-node`, `smoke-test` and `rollback` work as-is
  once those variables resolve.
- New targets:
  - `build-installer HOST=` builds the per-host installer ISO
  - `provision-x86 HOST=` runs `nixos-anywhere --flake .#$(HOST) --target-host
    root@$(IP)`
- If design 0001 (just) lands first, these go into the justfile instead.

## Alternatives considered

| Area | Option | Why not (now) |
|------|--------|---------------|
| Composition | Generalize `lib/hlc.nix` into `mkClusterNode` | Touches all 12 HLC hosts for one new node; the k8s doc is the better place, with two real clusters as evidence |
| Install | Stock NixOS ISO with a passwd typed at the BMC console | Manual console step; the per-host ISO is the same effort, scripted |
| Install | PXE/netboot (pixiecore) | New infrastructure on a VLAN that has none yet; worth it only at many more nodes |
| Install | nixos-anywhere kexec from another distro | Needs some Linux on the box first; kexec network-loss reports ([discourse](https://discourse.nixos.org/t/nixos-anywhere-bootstrap-fails-with-network-connectivity-loss-after-kexec/72416)) |
| NVMe | Plain partitions (HLC style) | The root/fast split is a guess; LVM makes fixing it a non-event |
| NVMe | ZFS | Out-of-tree module pins kernels; not an ext4/xfs Longhorn disk; snapshot benefits overlap Longhorn/DB-level backups |
| NVMe | btrfs | Not a supported Longhorn disk filesystem; little gain over LVM+ext4 for a rebuild-from-git OS |
| SATA | mdadm RAID1, 2 TB | Operator prefers 4 TB raw with Longhorn replica 2; redundancy lives in one layer, not two |
| Network | Single 10G link via SFP+ module | The few SFP+ ports go to the NAS; a 2×1 GbE LACP bond is enough for now |
| Network | DHCP reservation | Ties install and boot to VLAN 52 DHCP placement (switch vs. UDM), which is still in flux |

## Rollout & verification

Non-target hosts that must not change (hard rule 2): `silicon`, `gibson`,
`hlc-401..404`, and `hlc-501..508`. Capture `make dry-run` for each before and
after every phase. On the HLC hosts, ignore only the known initrd-secrets trio.

0. **Hardware commissioning** (manual, no repo change)
   - First power-on uses a local console (monitor and keyboard). Check that it
     POSTs and that all four DIMMs are seen, then enter BIOS.
   - BMC:
     - Give it a static `10.23.52.115` (interim, VLAN 52).
     - Change the factory password.
     - Disable IPMI cipher 0 and any discovery services you don't use.
     - Confirm it uses the dedicated MGMT port, not NC-SI shared over LAN1.
     - Update the BIOS/BMC firmware so the 9900X is supported.
     - Set a PPT/Eco limit: the 9900X's 120 W TDP means roughly 162 W PPT, and
       the A45 cooler is rated for 145 W.
   - Verify BMC web/KVM access from silicon or gibson, then boot any live ISO
     through BMC virtual media and run the enumeration list from handoff §5.
   - Verify: all four DIMMs trained (`dmidecode`), NVMe link Gen5 x4
     (`lspci -vv`), temperatures stable under `stress-ng`.
   - Rollback: n/a.
1. **Repo scaffolding**
   - Add the Ecto module, the `egon` host, disko, the installer, and the
     Makefile lookup.
   - Verify: `make dry-run HOST=egon` and `make flake-check` pass; every
     non-target dry-run is unchanged.
   - Rollback: revert the commit.
2. **Install**
   - `make build-installer HOST=egon`, then mount the ISO via BMC virtual media
     and boot it.
   - `make provision-x86 HOST=egon` generates the hardware config. Review and
     commit it.
   - Verify: `make smoke-test HOST=egon`, then run `k8s-health-check` on egon
     (all PASS, k3s inactive).
   - Verify flows: from egon, `dig` the resolver, `curl -I https://cache.nixos.org`,
     `timedatectl` synced. From silicon, `ssh` and `nc -zv 10.23.52.110 6443`
     (refused is fine; a timeout means it's filtered). From another VLAN, the
     BMC at `.115` must time out.
   - Verify bond: `cat /proc/net/bonding/bond0` shows both members with LACP
     partner info.
   - Rollback: re-run the install; nothing else depends on egon yet.
3. **DR drill**
   - Run `reprovision HOST=egon` with `fast` preserved.
   - Verify: a sentinel file on `/srv/fast` survives, and the host comes back
     identical.
   - Rollback: same as phase 2.
4. **SATA** (after the HBA arrives)
   - Confirm IT-mode firmware, `mpt3sas`, and the `by-id` paths. Check TRIM
     with `lsblk -D`.
   - Add the SATA disks to disko as a non-destructive addition: format only
     the new disks as xfs, mounted at `/srv/sata0` and `/srv/sata1`.
   - Verify: mounts after reboot, SMART is readable through the HBA, the
     hot-swap pull/insert test passes, and the bond still passes 2 Gbps
     aggregate (parallel `iperf3`).
   - Rollback: drop the SATA entries from disko; the data on the SSDs is not
     yet in use.

## Open questions

- None blocking. Ready for review.

Resolved 2026-12-06:
- NVMe split: 256 GiB root / 1 TiB fast, grow as needed.
- SATA: two independent Longhorn disks, replica 2.
- Backups: short term, a SATA-class volume; off-prem, Backblaze B2 (pencilled
  in), encrypted client-side.
- Resolver: pihole `10.23.1.120`, then the UDM. Later the 0007 fleet VIP on
  VLAN 42 goes first (option a: no per-VLAN IP, no NAT).
- Names: `egon.eagleworld.net` primary, `egon.marks.dev` alias. Services choose
  a domain by purpose.
- Switch: all cluster ports on the Pro 48, native VLAN 52, with per-node LACP
  aggregates.
