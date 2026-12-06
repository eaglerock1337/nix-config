# AGENTS.md — nix-config

Canonical context for any AI agent (Claude Code, Codex, …) working in this repo.
Operator quick reference: [docs/CHEATSHEET.md](docs/CHEATSHEET.md). Status and
goals: [docs/ROADMAP.md](docs/ROADMAP.md).

## What this is

Peter Marks' (eaglerock) declarative NixOS flake for workstations and k3s
cluster nodes. NixOS 25.11 stable, home-manager integrated. The operator is a
career sysadmin/SRE: use precise technical vocabulary, skip beginner framing.

| Host | Hardware / role | State |
|------|-----------------|-------|
| `silicon` | ThinkPad X1 Carbon, i3 laptop | Live, iterating |
| `gibson` | Desktop, RTX 3080, dual-boot Ubuntu | Config scaffolded, NixOS not installed |
| `hlc-401` | Pi 4, HLC k3s init server | NixOS provisioned; **unreachable since 2026-12-06** |
| `hlc-501..508` | Pi 5, HLC workers, NVMe `/srv` for Longhorn | NixOS provisioned (except 503/507) |
| `hlc-402..404` | Pi 4, old Debian cluster serving marks.dev + mr-poopybutthole | **Dry-run only — never touch live** |
| `hlc-503` | Pi 5 | Online (2026-12-06), but still listed in `DECOM_HOSTS`; see ROADMAP |
| `hlc-507` | Pi 5, broken USB-C power adapter | Down; in `DECOM_HOSTS` until it's replaced |
| `ecto-1` | New separate cluster, 1 → up to 4 nodes | Planned |

## Layout

```
flake.nix                  # pure composition: inputs + nixosConfigurations
lib/hlc.nix                # mkHlcNode / mkHlcProvision / mkSdImages helpers
hosts/<host>/              # per-host configuration.nix (+ hardware-configuration.nix)
modules/nixos/             # system modules: common, k8s, operator, shell/, workstation/, server/
modules/nixos/server/hlc/  # HLC cluster module (options, hosts, raid-fallback, provision)
modules/home/              # home-manager: base, server, workstation/ (i3, polybar, vscode…), colors.nix
modules/hardware/          # x1-carbon, gibson, rpi/ (rpi4, rpi5, sd bootstrap)
disko/                     # rpi4/rpi5 disk layouts (USB RAID1 root, NVMe /srv)
home/                      # eaglerock.nix (all workstations), bob.nix (cluster operator)
scripts/                   # smoke-test.sh, wipe-disks.sh
docs/                      # roadmap, design docs, workarounds ledger, runbooks, archive
```

## Commands

The Makefile is the interface (`make help`). The repo may move to `just`
(see ROADMAP); whichever task runner exists is canonical.

- Local: `local-dry`, `local-switch`, `flake-check`, `update`
- Any host: `dry-run HOST=`, `build HOST=`
- Cluster ops: `update-node`, `smoke-test`, `rollback`, `ip` (all `HOST=`)
- Provisioning: `build-image`, `flash-image`, `provision[-stage1..3]`, `reprovision`, `provision-reinstall`
- Recovery: `recover`, `recover-status`, `recover-wipe`, `recover-sd-boot`

## Hard rules

1. **No raw nix commands.** Agents never run `nix build`, `nix eval`,
   `nixos-rebuild`, etc. directly — use a task-runner target. If none fits, ask
   the operator to add one or for one-time permission. *Why: targets encode
   host-correct invocations and guards (e.g. `DECOM_HOSTS`).*
2. **Blast-radius no-op.** A change aimed at host X must leave every other host
   evaluating identically: compare `make dry-run HOST=<other>` before and
   after for each affected non-target host. No "while we're in here" edits to
   other hosts without explicit operator approval. *Why: a Gibson refactor
   once silently broke Silicon.*
   Known noise: on HLC hosts, `append-initrd-secrets` → `boot.json` →
   toplevel change on *any* repo edit, because `raid-fallback.nix` references
   the initrd host key by in-repo path (flake-source hash). Ignore exactly that
   trio; anything else changing is real.
3. **Operator data is authoritative.** When reported output contradicts your
   model, say so explicitly and ask for a disambiguating data point — never
   silently assume the operator misread or ran it on the wrong host. State
   your confidence when it is partial. *Why: a 2026-04 debug session derailed
   and corrupted a branch this way.*

Also: never run live operations against `hlc-402..404` or `DECOM_HOSTS`.
Boot, kernel, and hardware (power/thermal) changes get extra scrutiny and
`build-vm` where feasible. No secrets in git.

## Conventions

- 2-space indent; comments explain *why*.
- Colors only from `modules/home/colors.nix` (Gruvbox Dark everywhere).
- Package lists alphabetized; one concern per module; no speculative abstractions.
- Unfree packages: explicit allowlist, discuss before adding.
- Stable nixpkgs only. Claude Code and Codex self-install to `~/.local/bin` (nix-ld).

## Workflow

- **Small change**: do it, dry-run, report.
- **Multi-file / cross-host change**: plan first, then implement.
- **New tech or architectural decision**: design doc in `docs/design/`
  ([README](docs/design/README.md), [template](docs/design/TEMPLATE.md)) before code.
- **Workarounds**: entry in [docs/workarounds.md](docs/workarounds.md) with an
  exit condition; the code site comments its W-ID.
- **State lives in docs, not agent definitions**: ROADMAP, design docs, ledger.
- The spec-kit era (specs 001/002, the constitution) is archived in
  `docs/archive/` — historical reference only.

## Team

Roles any agent can be asked to play. Claude Code definitions live in
`.claude/agents/`; in Codex, just say "act as <role>".

| Role | Responsibility |
|------|----------------|
| nixy-boi (lead) | Talks with the operator, designs, decomposes, dispatches, integrates; owns the blast-radius gate |
| buildy-boi | Implements one scoped NixOS/Makefile/script task and dry-runs it |
| clustery-boi | k3s, ArgoCD app-of-apps, Helm, Longhorn — mostly in cluster repos |
| reviewy-boi | Read-only review of a diff against the hard rules |
| docy-boi | Runbooks, README, ROADMAP, workarounds ledger, cheat sheet |
| learny-boi | Concise tutor: explains concepts with sources |

Shared workflow skills live in `.agents/skills/` (read by Codex; symlinked into
`.claude/skills/` for Claude): `huddle`, `design-doc`, `second-opinion`, `debrief`.

## Related repos

- `~/git/happy-little-cloud` — HLC GitOps: ArgoCD app-of-apps (Helm), app charts.
- Ecto-1 cluster repo — TBD.
