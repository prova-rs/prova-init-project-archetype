# Starter suite

This document describes the starter proofs a render writes to `proofs/example.prova.lua`, and how
they behave when you run the rendered project.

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
