# prova-init-project-archetype

An [Archetect](https://github.com/archetect/archetect) archetype that scaffolds a
[Prova](https://github.com/prova-rs/prova) **package** — one `prova.toml`-rooted unit that runs its own
proofs. This is the default shape, and only the core: prova's own files tucked into a `.prova/` nook,
a shared `lib` package ready to grow into, three starter proofs that run green the moment they land,
and CI. Specs, topologies and capabilities are opt-in; the render ends by naming the `prova learn`
topic for each.

It's wired into prova's built-in `prova init` catalog, so the usual way to use it is:

```bash
prova init project
```

(or `archetect render https://github.com/prova-rs/prova-init-project-archetype.git#v3` directly).

Its sibling is
[`prova-init-package-archetype`](https://github.com/prova-rs/prova-init-package-archetype): the same
package shape, but its `prova.toml` also wears the `[package]` hat and it ships an entry module plus a
self-test.

## Prompts

**None.** The archetype is promptless by design — the default package is one fixed, complete shape, so
a headless render with no answers is the whole interface:

```sh
archetect render <git-url>#v3 --destination <dir> --headless
```

That promptlessness is itself held under proof (`proofs/render_test.lua`), so if a prompt is ever
added, the headless render starts failing and the interface change becomes visible rather than silent.

## What it generates

```
<project>/
├── .gitignore              ignores /.luarc.json — the machine-local editor pointer
├── .github/workflows/
│   └── proofs.yaml         CI: installs prova and runs the suite on push + PR
├── proofs/
│   └── example.prova.lua   three starter proofs: a lib helper, a shared fixture, a real process
└── .prova/                 the nook: prova's own files, out of the way
    ├── prova.toml          the manifest — home is the nook's PARENT (the project root);
    │                       [run], a ci profile, and requires prova >= 0.30
    └── packages/
        └── lib/            the project's shared library
            ├── prova.toml  its [package] manifest — `lib` is a package too
            └── init.lua    the namespace — `require("lib")` from any proof
```

Note what is **not** there: any entry for prova's generated state. The `--last-failed` record and
held-topology run-state live in `.prova/var/`, which carries its own `.gitignore` of `*` — so nothing
generated ever needs a line in the project's ignore file, at any nesting depth.

A spec is opt-in. To make design docs the spec your proofs discharge, add a `[[specs.source]]` to
the manifest and `covers` to the proofs (`prova learn claims`); CI can then gate on `prova attest`
and `prova specs backfill` after the suite.

CI is wired the same way you run it locally: the workflow's main step is
[`prova-rs/run-action`](https://github.com/prova-rs/run-action), which installs a released prova,
puts it on PATH, and runs the suite the manifest declares. There is no separate CI command to keep in
step with the local one — `prova` is both. Not on GitHub? Delete `.github/` and run `prova` from
whatever runs your builds; the manifest is the whole
contract. Both actions ride floating major tags (`@v5`, `@v1`), so compatible fixes arrive without a
bump. A project whose policy requires commit SHAs pins them in its own copy.

The manifest sits at `.prova/prova.toml` (the hidden-nested layout), which means **home is the project
root** — the nook's parent. So `proofs/` stays visible at the root where an editor attaches, while
`packages` points *into* the nook. See prova's
[layout design doc](https://github.com/prova-rs/prova/blob/main/docs/design/ide-and-layout.md) for the
four manifest locations and why the root is always the base.

## Design

The design docs in [`docs/design/`](docs/design/) are the spec. They state what the archetype
guarantees about what it renders:

- [Rendering](docs/design/rendering.md) — the promptless interface and the layout on disk.
- [Manifest](docs/design/manifest.md) — what `.prova/prova.toml` declares.
- [CI](docs/design/ci.md) — the rendered GitHub Actions workflow.
- [Starter suite](docs/design/starter-suite.md) — how the starter proofs behave when you run them.
- [Registry identity](docs/design/registry.md) — what `archetype.yaml` declares for registration.

Each normative sentence carries a `<!-- claim: id -->` anchor. Each proof in `proofs/` names the
claims it discharges with `covers`. The root `prova.toml` declares `docs/design` as a spec source,
so prova reconciles the two in both directions:

```sh
prova owed             # claims no proof covers
prova specs backfill   # proofs no claim backs; exits non-zero if any
prova attest           # every claim covered by a proof that passed in the last run; exits non-zero if not
```

When you change what the archetype renders, change the doc first. Anchor the new sentence, watch
`prova owed` list it, then add or extend a proof that `covers` it. CI runs `prova attest` and
`prova specs backfill` after the suite, so a claim without a passing proof, or a proof without a
claim, fails the build.

## Testing locally

The archetype carries its own black-box proof suite: render into a tempdir, then run the *rendered*
project's `prova` and read its report — so "it generated files" is never mistaken for "it works".

```sh
prova                             # the archetype's own proofs
PROVA_BIN=/path/to/prova prova    # pin the binary under test
prova attest                      # then: every claim in docs/design/ proven by that run
prova specs backfill              # and every proof backed by a claim
```

While iterating before cutting a tag, render against the local working copy with `--local`:

```sh
archetect render --local <git-url> --dest /tmp/out
```

## Release versioning

Releases are automated by the
[`archetect-actions/repository-release`](https://github.com/archetect-actions/repository-release)
action under `.github/workflows/`. Consumers reference a specific version by suffixing the git URL
with `#v3` (or `#v3.0`, etc.) — which is how prova's built-in catalog pins it, so scaffolding doesn't
drift when `main` moves.

## Author

Jimmie Fulton <jimmie.fulton@gmail.com>
