---
name: huddle
description: Get the boi team's perspectives on a topic in parallel and synthesize one recommendation. Use when the operator says "huddle", "scrum", "what does the team think", or wants several angles on a design question before deciding.
argument-hint: "[agent ...] <topic> [--quick]"
disable-model-invocation: true
---

# Huddle

Gather multiple specialist perspectives on `$ARGUMENTS`, then synthesize.

1. **Pick participants.** If agents are named, use those. Otherwise choose the
   2–4 roles from AGENTS.md § Team whose domain the topic actually touches
   (skip the rest — silence is fine).
2. **Fan out in parallel.** In Claude Code, launch all participant subagents
   in a single turn. Give each the topic, the relevant file paths, and the
   instruction: answer from your role only; with `--quick` 2–3 sentences,
   otherwise up to ~250 words including risks and a recommendation. In tools
   without subagents (e.g. Codex), write each role's view yourself in turn,
   staying in role.
3. **Synthesize** for the operator:
   - **Recommendation** — one paragraph.
   - **Per role** — one line each with its key point.
   - **Disagreements / open questions** — explicit; don't paper over dissent.
   - **Next step** — e.g. "write design doc", "ask operator X", "implement".

Do not edit files during a huddle. If a decision is reached, offer `/debrief`
or `/design-doc` to record it.
