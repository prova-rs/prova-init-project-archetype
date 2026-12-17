# Rendering

This document describes how the archetype renders and what lands on disk. For what the rendered
manifest says, see [Manifest](manifest.md). For the CI workflow, see [CI](ci.md). For the starter
proofs, see [Starter suite](starter-suite.md).

Each normative statement carries a `<!-- claim: id -->` anchor. A proof in `proofs/` names the claims
it discharges with `covers`, and `prova owed` lists any claim that no proof covers.

## The interface

<!-- claim: promptless -->
The archetype asks nothing. A headless render with no answers is the whole interface, so
`prova init project --headless` and `archetect render <source> --headless` both succeed as-is.

If a prompt is ever added, the headless render fails, and the interface change shows up as a red
proof instead of a silent one.

## The layout

<!-- claim: layout -->
A render produces the core of a project and nothing else: prova's own files in a `.prova/` nook and
the proofs at the root. It writes exactly `.prova/prova.toml`, `.prova/packages/lib/init.lua`,
`.prova/packages/lib/prova.toml`, `proofs/example.prova.lua`, `.gitignore`, and
`.github/workflows/proofs.yaml`. Specs, topologies and capabilities are opt-in, added when a project
needs them.

<!-- claim: says-what-else -->
After rendering, the archetype names what it wrote and what else a project can add, each by the
`prova learn` topic that teaches it: `claims` (a spec the proofs discharge), `topologies` (an
environment the proofs run against), `capabilities` (what a test needs, and what CI guarantees) and
`effect` (seeing a proof fail).

<!-- claim: fully-rendered -->
No template marker survives a render. No rendered file contains `{{`, `{%` or `{#`.

<!-- claim: ignores-editor-pointer -->
The rendered `.gitignore` ignores `/.luarc.json`, the machine-local editor pointer. It has no entry
for prova's run state, because `.prova/var/` ignores itself.
