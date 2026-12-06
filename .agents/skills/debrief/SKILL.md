---
name: debrief
description: Capture decisions and status changes from the current session into the repo's durable docs (ROADMAP, design docs, workarounds ledger, cheat sheet) and agent memory. Use at the end of a working session or after a huddle/design decision, or when the operator says "debrief" or "wrap up".
disable-model-invocation: true
---

# Debrief

Make sure nothing decided in this session lives only in the chat.

1. **Harvest.** List concrete outcomes from this session:
   - decisions made, with their reasons
   - status changes, e.g. done, blocked or deferred
   - workarounds added or resolved
   - new gotchas
   - changes to the workflow, agents, skills or task-runner targets

   Ignore discussion that didn't settle anything.
2. **Confirm.** Show the list to the operator in a few lines and fix anything they correct.
3. **Write.** Delegate the edits to `docy-boi` in Claude Code. In other tools, make them yourself.
   - `docs/ROADMAP.md`: update status, add next steps.
   - `docs/design/*.md`: update `Status:` and the decision sections.
   - `docs/workarounds.md`: add new W-entries, mark resolved ones `Resolved`.
   - `docs/CHEATSHEET.md` and `AGENTS.md`: only when the workflow, agents, skills, rules or targets changed.
   - Agent or auto memory: only durable, non-obvious facts such as gotchas and preferences, never status.
4. **Report.** List the files changed. Suggest a commit message, but do not commit unless asked.

Never put session state into `.claude/agents/*.md`. Agent definitions are stateless roles.
