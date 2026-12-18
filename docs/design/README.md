# Design docs

Write a design doc **before** bringing in new technology or making an
architectural decision that crosses hosts or repos. Examples: a new flake
input, a task runner, a secrets system, a cluster provisioning model, a
storage backend. Routine changes don't need one.

- File name: `NNNN-short-slug.md`. Copy [TEMPLATE.md](TEMPLATE.md), or run `/design-doc <slug>`.
- Status lifecycle: `Draft` → `Accepted` → `Implemented`, or `Rejected`, or `Superseded by NNNN`.
- Keep it short. It records a decision and its reasons. Tasks belong in the
  plan or PR, not here.
- Get a second opinion on high-stakes docs with `/second-opinion <path>`.

## Index

| # | Title | Status |
|---|-------|--------|
| [0004](0004-ecto-1-egon.md) | Ecto-1 bring-up: egon.eagleworld.net | Accepted |
