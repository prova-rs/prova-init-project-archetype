# Starter suite

This document describes the starter proofs a render writes to `proofs/example.prova.lua`, the
starter spec in `docs/design/README.md`, and how they behave when you run the rendered project.

Each normative statement carries a `<!-- claim: id -->` anchor, discharged by the proofs in
`proofs/render_test.lua`. Those proofs render into a tempdir and drive the rendered project's own
`prova`, so "it generated files" never passes for "it works".

## Out of the box

<!-- claim: starter-green -->
Run `prova` in a freshly rendered project and it exits zero. At least two starter proofs pass and
none fail.

## The soak gate

<!-- claim: soak-skips-by-default -->
Without `PROVA_SOAK`, exactly one starter proof skips: the soak proof, which `requires` the `soak`
capability. A skip is the correct outcome, not a failure.

<!-- claim: soak-runs-when-enabled -->
With `PROVA_SOAK` set, nothing skips and the soak proof passes.

## The starter spec

The starter spec explains the docs, claims and proofs chain, and holds the claims the starter proofs
discharge. Nothing in it is vacuous: each claim is something a starter proof checks.

<!-- claim: starter-proofs-bound -->
Every starter proof that runs by default covers a claim in `docs/design/README.md`, and every claim
there is covered by one of them.

<!-- claim: soak-is-backlog -->
The soak proof covers a backlog item, not a claim. A default run skips it, and a skipped proof
attests nothing, so a claim bound to it would fail `prova attest` in every run without
`PROVA_SOAK`. The starter spec says when to promote the item.

<!-- claim: chain-green -->
In a freshly rendered project, after `prova` runs, `prova specs backfill` and `prova attest` both
exit zero, and `prova owed` lists no unproven claim.
