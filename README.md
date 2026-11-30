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
├── proofs/
│   └── example.prova.lua   starter suite — replace with your own proofs
└── .prova/                 the nook: prova's own files, out of the way
    ├── prova.toml          the manifest — home is the nook's PARENT (the project root);
    │                       declares [capabilities] and requires prova >= 0.30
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

CI is wired the same way you run it locally: the workflow's only real step is
[`prova-rs/run-action`](https://github.com/prova-rs/run-action), which installs a released prova,
puts it on PATH, and runs the suite the manifest declares. There is no separate CI command to keep in
step with the local one — `prova` is both. Not on GitHub? Delete `.github/` and run `prova` from
whatever runs your builds; the manifest is the whole contract. Both actions in the workflow are pinned
to full commit SHAs with the version in a trailing comment, so it satisfies policies that forbid
moving tags; let Dependabot keep the pins current.

The manifest sits at `.prova/prova.toml` (the hidden-nested layout), which means **home is the project
root** — the nook's parent. So `proofs/` stays visible at the root where an editor attaches, while
`packages` points *into* the nook. See prova's
[layout design doc](https://github.com/prova-rs/prova/blob/main/docs/design/ide-and-layout.md) for the
four manifest locations and why the root is always the base.

## Testing locally

The archetype carries its own black-box proof suite: render into a tempdir, then run the *rendered*
project's `prova` and read its report — so "it generated files" is never mistaken for "it works".

```sh
prova                             # the archetype's own proofs
PROVA_BIN=/path/to/prova prova    # pin the binary under test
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
