# Design

The docs in this folder are your project's spec. They say what must be true, and the proofs in
`proofs/` show that it is. Replace this starter with your own docs as the project grows.

## How the chain works

A normative sentence carries a `<!-- claim: id -->` anchor on the line before it. The anchor renders
as nothing, so the prose still reads as prose. Prose without an anchor stays invisible to prova: most
prose is reasoning, not contract.

A proof names the claims it discharges with `covers`:

```lua
prova.test("the shared library package is wired", {
	covers = "docs/design/README.md#greeting",
}, function(t) … end)
```

`.prova/prova.toml` declares this folder under `[[specs.source]]`, and three commands reconcile the
docs with the proofs:

```sh
prova owed            # claims no proof covers yet; a report, never a failure
prova specs backfill  # proofs no claim backs; exits non-zero if any
prova attest          # every claim covered by a proof that passed in the last run; exits non-zero if not
```

Run `prova` first: `attest` reads the record that run leaves behind. CI runs all three in that order,
so a claim without a passing proof, or a proof without a claim, fails the build.

When you add behavior, write the claim first. `prova owed` lists it as UNPROVEN. Then write the proof
that covers it, and the chain is green again.

## The starter's claims

<!-- claim: greeting -->
`lib.greeting(name)` returns `hello, <name>`.

<!-- claim: counter-starts-at-zero -->
A proof that uses the shared `lib.counter` fixture gets a counter whose value starts at zero.

## Captured, not owed

A `<!-- backlog: id -->` anchor captures an obligation without owing it yet. `prova attest` ignores
it, and `prova specs promote <id>` turns it into a claim when you're ready.

The soak proof covers the item below. It runs only when `PROVA_SOAK` is set, so a default run skips
it, and a skipped proof attests nothing. Promote the item once your CI runs a soak lane and attests
that run.

<!-- backlog: greeting-under-soak -->
`lib.greeting` returns the same answer across an extended run.
