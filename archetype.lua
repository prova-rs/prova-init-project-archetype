local context = Context.new()

-- ── Render ──────────────────────────────────────────────────────────────
-- Promptless by design: one fixed shape, the core of a project. Nothing to ask; just announce what
-- was written, and what else a project can add when it needs it.
directory.render("contents", context)

output.print("")
output.print("Prova package created:")
output.print("  .prova/prova.toml             the manifest")
output.print("  .prova/packages/lib/          the shared library: require(\"lib\") from any proof")
output.print("  proofs/example.prova.lua      three starter proofs: replace them with your own")
output.print("  .github/workflows/proofs.yaml CI: installs prova and runs this suite on push and PR")
output.print("")
output.print("When you need more:")
output.print("  a spec your proofs discharge          prova learn claims")
output.print("  an environment the proofs run against prova learn topologies")
output.print("  what a test needs, and CI guarantees  prova learn capabilities")
output.print("  a proof that fails on a broken system prova learn effect")
