# Manifest

This document describes the manifest a render writes to `.prova/prova.toml`. For the files around
it, see [Rendering](rendering.md).

Each normative statement carries a `<!-- claim: id -->` anchor, discharged by the proofs in
`proofs/render_test.lua`.

## Where things resolve

The manifest lives in the `.prova/` nook, so home is the nook's parent: the project root. Every path
in the manifest resolves against that root.

<!-- claim: lib-package-wired -->
The manifest declares `.prova/packages` as the packages directory, so `require("lib")` reaches the
shared library from any proof with no per-package entry.

## The prova it needs

<!-- claim: prova-floor -->
The manifest requires `prova = ">= 0.30"`. An older prova refuses the project up front instead of
failing mid-run on a feature it lacks.

<!-- claim: no-retired-surface -->
A fresh project uses no retired prova surface. The manifest has no `[run] config` key, no
`.prova/config.lua` renders, and `prova run --list` prints no deprecation warning.

## What it leaves out

<!-- claim: core-only -->
The manifest declares only what the starter suite uses: `[run]`, `[profiles.ci]` and `[requires]`.
It declares no `[capabilities]` and no `[[specs.source]]`; a project adds them when it needs them.
