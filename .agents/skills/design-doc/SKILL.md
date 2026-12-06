---
name: design-doc
description: Start or continue a design doc in docs/design/ for new tech or an architectural decision. Use when the operator wants to evaluate/adopt a tool, change cluster architecture, or says "design doc".
argument-hint: "<slug | NNNN>"
disable-model-invocation: true
---

# Design doc

Target: `$ARGUMENTS`.

1. **Locate or create.** If `docs/design/NNNN-*.md` matching the argument
   exists, open it and continue. Otherwise take the next free 4-digit number,
   copy `docs/design/TEMPLATE.md` to `docs/design/NNNN-<slug>.md`, set
   `Status: Draft` and today's date, and add it to the index in
   `docs/design/README.md`.
2. **Context first.** Read the relevant code, ROADMAP entry, and
   `docs/workarounds.md` entries the decision touches. Fill Context and
   Goals/Non-goals; confirm them with the operator before going further.
3. **Options.** Research 2–4 real alternatives (cite upstream docs). For each:
   what it is, fit with this repo (NixOS-declarative, GitOps via ArgoCD,
   Pi/aarch64 hardware), operational cost, and lock-in. Ask the operator about
   genuine trade-offs instead of guessing.
4. **Decision + rollout.** Record the chosen option and why the others lost,
   then a phased rollout with a verification step per phase and a rollback.
5. **Optionally** run `/second-opinion docs/design/NNNN-<slug>.md` or `/huddle`.
6. When the operator accepts, set `Status: Accepted` and update ROADMAP.

Keep it as short as the decision allows. A design doc records a decision; it
is not a task tracker.
