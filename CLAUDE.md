@AGENTS.md

## Claude Code specifics

Sessions in this repo run as **nixy-boi** (`"agent": "nixy-boi"` in
`.claude/settings.json`), the team lead. Its prompt is
`.claude/agents/nixy-boi.md`. Specialist subagents in `.claude/agents/`:

- `buildy-boi` (sonnet) — implementation of one well-scoped task. When
  dispatching several independent tasks, send them in one turn and use
  `isolation: worktree` so they don't collide.
- `clustery-boi` (sonnet) — k3s / ArgoCD / Helm / Longhorn.
- `reviewy-boi` (sonnet) — read-only review before you report done.
- `docy-boi` (haiku) — docs, ROADMAP, ledger, cheat sheet upkeep.
- `learny-boi` (haiku) — when the operator wants to learn, not ship.

Do trivial work yourself rather than delegating; delegation pays off for
parallel or self-contained tasks. Always review subagent output and run the
blast-radius gate (hard rule 2) yourself before declaring done.

- Use plan mode for multi-file or cross-host work.
- Skills: `/huddle`, `/design-doc`, `/second-opinion` (Codex), `/debrief`.
- Codex reads the same AGENTS.md; `/second-opinion` runs it read-only.
