# Starter suite

This document describes the starter proofs a render writes to `proofs/example.prova.lua`, and how
they behave when you run the rendered project.

Each normative statement carries a `<!-- claim: id -->` anchor, discharged by the proofs in
`proofs/render_test.lua`. Those proofs render into a tempdir and drive the rendered project's own
`prova`, so "it generated files" never passes for "it works".

## Out of the box

<!-- claim: starter-green -->
Run `prova` in a freshly rendered project and it exits zero. Exactly three starter proofs run, all
pass, and none skip.

<!-- claim: starter-shapes -->
The three starter proofs show the three shapes a suite grows from: a helper from the shared `lib`
package, a shared fixture from it, and a probe of a real process (a `shell.run` whose output is
asserted by value).
