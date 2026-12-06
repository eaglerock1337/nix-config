# Cheat sheet

## Start

```bash
claude                   # main thread runs as nixy-boi (default agent for this repo)
claude --agent <name>    # override the default agent for one session
codex                    # reads the same AGENTS.md; "act as reviewy-boi" etc.
```

## Who to ask

| Agent | Model | Ask it for… |
|-------|-------|-------------|
| nixy-boi | opus | Planning, design calls, anything cross-host. The default. |
| buildy-boi | sonnet | "Implement X in module Y and dry-run it" |
| clustery-boi | sonnet | k3s, ArgoCD, Helm, Longhorn, cluster repos |
| reviewy-boi | sonnet | "Review my diff" (read-only; reports findings only) |
| docy-boi | haiku | Update runbook, ROADMAP, ledger or cheat sheet |
| learny-boi | haiku | "Explain X" (short, with sources; remembers what it has covered) |

Address one directly with `@buildy-boi …`, or let nixy-boi delegate.

## Skills

| Skill | Example |
|-------|---------|
| `/huddle [agents] <topic> [--quick]` | `/huddle --quick should we adopt just?` |
| `/design-doc <slug>` | `/design-doc cluster-provisioning` |
| `/second-opinion [path\|--base main]` | `/second-opinion docs/design/0002-cluster-provisioning.md` |
| `/debrief` | Run at the end of a session to sync ROADMAP, design docs and the ledger |

## Flow by size

- **Small change**: ask → nixy-boi edits → `make local-dry` → you run `make local-switch`
- **Multi-file / cross-host change**: plan mode → buildy-boi/clustery-boi in parallel worktrees → reviewy-boi → blast-radius dry-runs → you approve
- **New tech**: `/design-doc` → `/huddle` → `/second-opinion` → Accepted → build as above → `/debrief`

## Hard rules

1. Agents use make targets only, never raw nix commands.
2. Other hosts must dry-run identically before and after a change.
3. Operator-reported data is authoritative. Conflicts get raised, never assumed away.

hlc-402..404 and `DECOM_HOSTS` are never touched live. Secrets never go in git.

## Make targets

| Target | Does |
|--------|------|
| `make local-dry` / `make local-switch` | Dry-run / apply this machine |
| `make dry-run HOST=h` / `make build HOST=h` | Evaluate / build any host |
| `make update-node HOST=h` | Deploy to a cluster node |
| `make smoke-test HOST=h` | SSH reachability check |
| `make rollback HOST=h` | Roll back to the previous generation |
| `make flake-check` / `make update` | Check the flake / update inputs |
| `make help` | Everything else (provisioning, recovery) |

## Where things live

| Path | What |
|------|------|
| `AGENTS.md` | Rules and context for every LLM |
| `docs/ROADMAP.md` | Status and next steps per project |
| `docs/design/` | Design docs (decisions) |
| `docs/workarounds.md` | W-NNN ledger of deliberate deviations |
| `docs/k3s-runbook.md` | k3s operations |
| `docs/archive/` | Spec-kit era history |
| `.claude/agents/` | Agent role definitions |
| `.agents/skills/` | Shared skills (symlinked into `.claude/skills/`) |
