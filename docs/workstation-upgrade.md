# Workstation upgrade: 25.11 to 26.05

Work on `upgrade/workstations-26.05`, starting at
`d84b68fe1dc4af6d13425908eec4930ee0ed83bd`. Leave changes uncommitted for
operator review. Do not push, activate a candidate, log out, or reboot as part
of automated validation. The operator controls those steps.

## Release inputs and compatibility

Silicon and Gibson use `nixpkgs-workstation` and `home-manager-workstation`.
Home Manager follows the workstation nixpkgs input. Existing inputs remain
pinned for the cluster, SD images, and provisioning tools.

```bash
make update INPUTS="nixpkgs-workstation home-manager-workstation"
```

Without `INPUTS`, `make update` still updates everything. Do not use that form
for this workstation upgrade. Keep all `system.stateVersion` and
`home.stateVersion` values unchanged.

Required compatibility changes:

- Use Fastfetch on 26.05, where Neofetch was removed. Retain Neofetch on the
  cluster's older nixpkgs so its closures remain unchanged.
- Use the current `thunar` and `xkill` package names on workstations.
- Explicitly retain GTK4's Gruvbox theme and Neovim's Python/Ruby providers.
- Replace the broken Enso LightDM greeter with the GTK greeter. Preserve the
  background, Gruvbox theme, font, and default `none+i3` session. The login
  screen's layout will change; this is an intentional compatibility change.

Review the [NixOS release notes](https://nixos.org/manual/nixos/stable/release-notes#sec-release-26.05)
and Home Manager release notes in the locked source before future updates.
Do not suppress broken-package checks or restore the old failed lockfile.

## Baseline and recovery anchors

Evidence for this preparation is under `/tmp/nixos-workstation-upgrade/`.
It includes a copy of the original source, original lockfile, generated desktop
files, live i3 configuration, display modes, and a desktop screenshot. Copy
evidence elsewhere before a reboot if the machine clears `/tmp` on boot.

At the start of this upgrade:

| Role | Generation | Store path |
| --- | --- | --- |
| Active system | 356 | `/nix/store/9067j0ixxf44zsbbn2d2hbnyy4ji8b05-nixos-system-silicon-25.11.20260410.54170c5` |
| Booted system | 355 | `/nix/store/0gkmplnij9878iiqw6273lfsj55jfgjr-nixos-system-silicon-25.11.20260410.54170c5` |

Both use Linux 6.12.80 and the same Home Manager generation. The active
generation adds nix-ld and associated system environment/service changes.
There is no desktop-file difference between these two generations.

Both closures have indirect GC roots in this checkout:

```text
.git/upgrade-active-system
.git/upgrade-booted-system
```

Retain these roots and system generations through acceptance. Do not run
generation-deleting garbage collection. The booted generation is the
previously boot-tested fallback; the active generation matches the current
user environment. Verify both entries in GRUB before staging. Reading
`/boot/grub/grub.cfg` requires operator sudo access on silicon:

```bash
sudo rg -n 'Generation (355|356)|system-(355|356)-link' /boot/grub/grub.cfg
```

The failed June attempt remains in `stash@{0}: broken-upgrade`. It upgraded
many unrelated inputs. Its generated i3 and Polybar configurations do not
establish the reported workspace/bar failure's cause. Compared with today's
baseline, its i3 configuration uses the older RandR scaling command.

Before trial, back up mutable application settings and important data using
the usual backup procedure. Nix generations do not roll back browser profiles,
editor state, keyrings, or other application-data migrations.

## Build and review

Reuse existing Make targets. No new repository targets are required:

```bash
make dry-run HOST=silicon
make dry-run HOST=gibson
make build HOST=silicon
make build HOST=gibson
```

Each build replaces the checkout's `result` symlink. During this preparation,
`NIX_FLAGS` supplies `--out-link` paths under
`/tmp/nixos-workstation-upgrade/candidate/` instead, keeping the existing
image result intact. Build links protect candidate closures while they exist.

Before staging, review `git diff` and confirm:

- Only the workstation input pair was added; all previous lock nodes and
  root input mappings are preserved.
- Compare all 44 cluster outputs: 12 normal systems, 12 provisioning systems,
  8 bare systems, and 12 SD images. Evaluate sequentially to avoid retaining
  dozens of NixOS module evaluations in RAM. SD-image paths must match.
  System paths can change because the initrd SSH-key copy script embeds the
  whole flake source path. For those differences, recursively compare the
  derivations and require that the only leaf change is the source path of the
  byte-identical initrd key. Any other difference blocks rollout. This existing
  source-path dependency prevents literal system-path equality even for
  documentation-only edits; do not change cluster modules to hide it.
- Candidate generated desktop files retain workspace names and bindings,
  application assignments, layout restoration, monitor commands, Polybar
  modules/fonts, compositor settings, and lock dependencies. Ignore only store
  path differences during comparison; explain other changes.
- The candidate i3 binary accepts its generated config with `i3 -C -c PATH`.
- Home Manager activation is built, the default session is `none+i3`, and
  existing state versions and provider/theme behavior are preserved.
- Review initrd, kernel, graphics, authentication, and service changes. A build
  cannot prove hardware behavior or successful graphical login.

Gibson requires build validation only. Do not deploy or install it; NVIDIA,
multi-monitor behavior, and surround audio require later hardware acceptance.

## Operator-controlled trial

### Preparation results (2026-10-16)

- Both workstation dry-runs and full system builds passed. Home Manager
  activation packages are present for both hosts.
- Silicon's generated i3, Polybar, and merged Picom configurations are
  byte-for-byte identical to the captured live baseline. Candidate i3 syntax
  checks passed for both hosts. Workspace bindings, theme/provider defaults,
  state versions, session selection, and desktop/lock dependencies were checked.
- An isolated Xvfb session using candidate i3, Picom, and Polybar passed
  workspace switching for all ten decorated names, absence of i3bar, and
  Picom/Polybar startup. The candidate FiraCode Nerd Font file is byte-identical
  to the live font used by the virtual session.
  All `exec` and `exec_always` directives were removed from the temporary test
  i3 config. This validates the component combination without running login
  startup actions or touching the live desktop. It does not validate GPU
  acceleration, physical monitors, authentication, or suspend/resume.
- The existing lock nodes and root input mappings are unchanged. The failed
  upgrade stash is untouched. No new repository Make targets were added.
- All 44 cluster outputs were compared: the 12 SD images are identical; the
  32 system outputs differ only through the byte-identical initrd key's source
  path. Recursive comparison of 56 differing derivation pairs found no other
  dependency, source, builder, argument, or environment changes after accounting
  for the resulting output paths. Evidence: `cluster-result.txt` and
  `verify-cluster.py` in the temporary evidence directory.
- No candidate has been activated or staged for boot. The system profile,
  active/booted paths, and live Polybar/Picom service PIDs are unchanged.

Review artifacts are linked at:

```text
/tmp/nixos-workstation-upgrade/candidate/silicon-system
/tmp/nixos-workstation-upgrade/candidate/gibson-system
```

Silicon builds `q4lj4515i33id626adzd1hx0qrmq3480-nixos-system-silicon-26.05.20261015.26f4107`;
Gibson builds `gpqdyajg7cz8y377hw6nsp3pviwljfzi-nixos-system-gibson-26.05.20261015.26f4107`.
Silicon moves from Linux 6.12.80 to 6.18.56, enables systemd initrd by the
release default, moves Picom 12.5 to 13, and uses D-Bus Broker. i3 remains
4.24 and Polybar remains 3.7.2. Deprecated Picom options are accepted by the
candidate; clean them up separately after hardware acceptance.

GRUB entry inspection still requires operator sudo access. Builds and virtual
tests have not established successful physical boot/login. Hardware acceptance
and the cleanup below remain pending operator review and the controlled trial.

### Stage and reboot

Only after code review and successful builds, inspect the activation changes:

```bash
sudo nixos-rebuild dry-activate --flake .#silicon
```

Then stage the next boot without switching the running desktop:

```bash
sudo nixos-rebuild boot --flake .#silicon
```

Do not use `make local-switch`, `nr`, or `gpnr` for the release trial. Reboot
when ready, then select the existing i3 session at LightDM. Verify
`readlink -f /run/booted-system` matches the reviewed candidate and inspect
`systemctl status home-manager-eaglerock.service`.

Record pass/fail for:

- Super+1–0 workspace switching and labels; moving windows; app assignments;
  resize mode; scratchpad; initial terminal layout.
- One Polybar, no i3bar; expected module values, glyphs, colors, and clicks.
  Compare with the baseline: the volume module is defined but not currently
  included in `modules-right`.
- Laptop resolution/DPI, external display attach/detach, workspace placement,
  fullscreen behavior, transparency, and wallpaper.
- Rofi, Alacritty, notifications, VS Code/extensions, browser, and file manager.
- Wi-Fi, audio/volume keys, brightness, screen lock/unlock, suspend/resume,
  lid behavior, and normal thermal/power operation.
- New failures in system/user services and relevant boot/session journals.

The initial baseline has only the laptop panel connected. External-monitor
acceptance remains an operator check even if generated configuration matches.

## Recovery

If graphical login or boot fails, select generation 355 or 356 in GRUB.
If a TTY is usable, stage the exact recorded active fallback instead of
assuming `--rollback` will select the right generation after repeated trials:

```bash
cd /home/eaglerock/git/nix-config
rollback_system=$(readlink -f .git/upgrade-active-system)
test -x "$rollback_system/bin/switch-to-configuration" && \
sudo nix-env --profile /nix/var/nix/profiles/system --set "$rollback_system" && \
sudo "$rollback_system/bin/switch-to-configuration" boot
```

Reboot when ready. Use `.git/upgrade-booted-system` instead to select the
previously boot-tested generation. After recovery, verify Home Manager
activation, generated-file links, workspace behavior, Polybar, and locking.

Before any subsequent rebuild, use the matching original source/lockfile.
Preserve the upgrade diff first; do not reset or overwrite uncommitted work.
The untouched baseline revision and temporary source copy identify that state.

## Cleanup after acceptance

Keep cleanup separate from the release diff. Picom has competing systemd and
i3 launch paths; following the symlinks confirms both use the same merged
configuration, which also contains repeated settings. Investigate the duplicate
launches and definitions, then retain one owner with the observed appearance.
Check numeric versus decorated
external-workspace assignments separately. Neither change is required merely
because the duplication exists; prove the effect and retest affected behavior.
