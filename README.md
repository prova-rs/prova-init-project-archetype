# prova-init-project-archetype

An [Archetect](https://github.com/archetect/archetect) archetype that scaffolds a
[Prova](https://github.com/prova-rs/prova) **package** — one `prova.toml`-rooted unit that runs its own
proofs. This is the default shape: prova's own files tucked into a `.prova/` nook, a shared `lib`
package ready to grow into, and a starter proof suite that runs green the moment it lands.

It's wired into prova's built-in `prova init` catalog, so the usual way to use it is:

```bash
prova init project
```

(or `archetect render https://github.com/prova-rs/prova-init-project-archetype.git#v1` directly).

Its sibling is
[`prova-init-package-archetype`](https://github.com/prova-rs/prova-init-package-archetype): the same
package shape, but its `prova.toml` also wears the `[package]` hat and it ships an entry module plus a
self-test.

## Prompts

**None.** The archetype is promptless by design — the default package is one fixed, complete shape, so
a headless render with no answers is the whole interface:

```sh
archetect render <git-url>#v1 --destination <dir> --headless
```

That promptlessness is itself held under proof (`proofs/render_test.lua`), so if a prompt is ever
added, the headless render starts failing and the interface change becomes visible rather than silent.

## What it generates

```
<project>/
├── .gitignore              ignores /.luarc.json — the machine-local editor pointer
├── .github/workflows/
│   └── proofs.yaml         CI: installs prova and runs the suite on push + PR
├── docs/design/
│   └── README.md           the starter spec: the docs → claims → proofs chain, and the
│                           claims the starter proofs discharge with `covers`
├── proofs/
│   └── example.prova.lua   starter suite — replace with your own proofs
└── .prova/                 the nook: prova's own files, out of the way
    ├── prova.toml          the manifest — home is the nook's PARENT (the project root);
    │                       declares [capabilities], docs/design as its [[specs.source]],
    │                       and requires prova >= 0.30
    └── packages/
        ├── README.md
        └── lib/            the project's shared library
            ├── prova.toml  its [package] manifest — `lib` is a package too
            ├── init.lua    the namespace — `require("lib")` from any proof; exports the
            │               `soak` capability predicate
            └── README.md
```

Note what is **not** there: any entry for prova's generated state. The `--last-failed` record and
held-topology run-state live in `.prova/var/`, which carries its own `.gitignore` of `*` — so nothing
generated ever needs a line in the project's ignore file, at any nesting depth.

A new project starts with its spec chain wired. `docs/design/` holds design docs whose normative
sentences carry `<!-- claim: id -->` anchors, and each starter proof names the claim it discharges
with `covers`. Run `prova`, then `prova attest` to check every claim has a passing proof, and `prova
specs backfill` to check every proof has a claim. `prova owed` lists what is still unproven. The
starter's soak proof is skipped by default, so it covers a backlog item rather than a claim; the
starter spec explains when to promote it.

CI is wired the same way you run it locally: the workflow's main step is
[`prova-rs/run-action`](https://github.com/prova-rs/run-action), which installs a released prova,
puts it on PATH, and runs the suite the manifest declares. There is no separate CI command to keep in
step with the local one — `prova` is both. After the suite, the workflow runs `prova attest` and
`prova specs backfill`, so the spec chain gates every push and pull request. Not on GitHub? Delete
`.github/` and run the same three commands from whatever runs your builds; the manifest is the whole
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

While iterating before cutting a `v1` tag, render against the local working copy with `--local`:

```sh
archetect render --local <git-url> --dest /tmp/out
```

## Release versioning

Releases are automated by the
[`archetect-actions/repository-release`](https://github.com/archetect-actions/repository-release)
action under `.github/workflows/`. Consumers reference a specific version by suffixing the git URL
with `#v1` (or `#v1.3`, etc.) — which is how prova's built-in catalog pins it, so scaffolding doesn't
drift when `main` moves.

## Author

Jimmie Fulton <jimmie.fulton@gmail.com>
