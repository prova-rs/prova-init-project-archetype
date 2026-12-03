local context = Context.new()

-- ── Render ──────────────────────────────────────────────────────────────
-- Promptless by design: the default package is one fixed, full shape — a .prova/ nook (manifest,
-- a shared `lib` package) plus a starter proofs/ suite. Nothing to ask; just announce.
directory.render("contents", context)

output.print("")
output.print("Prova package created:")
output.print("  .prova/               manifest and the project's own packages")
output.print("  .prova/packages/lib/  the shared library — require(\"lib\") from any proof")
output.print("  proofs/               starter suite — replace with your own proofs")
output.print("  docs/design/          the spec — claims your proofs discharge with `covers`")
output.print("  .github/workflows/    CI — installs prova and runs this same suite on push + PR")
output.print("")
output.print("Run `prova` from the project root to execute it, then `prova attest` and")
output.print("`prova specs backfill` to check the docs and the proofs agree.")
