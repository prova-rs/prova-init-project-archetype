-- Starter proofs — delete them once your own exist; they're here to show the shape of a suite and
-- that the scaffold works end to end. Run `prova` from the project root.
--
-- Each proof names the claim it discharges with `covers`, an address into docs/design/. `prova
-- attest` checks every claim there has a passing proof; `prova specs backfill` checks every proof
-- here has a claim.

local lib = require("lib") -- the project's shared library package (.prova/packages/lib)

prova.test("the shared library package is wired", { covers = "docs/design/README.md#greeting" }, function(t)
	t:expect(lib.greeting("prova")):equals("hello, prova")
end)

prova.test("shared fixtures come from the library", { covers = "docs/design/README.md#counter-starts-at-zero" }, function(t)
	-- `lib.counter` is defined once in the library and reused here.
	t:expect(t:use(lib.counter).value):equals(0)
end)

-- A capability-gated proof. `soak` is declared in .prova/prova.toml and is present only when
-- PROVA_SOAK is set, so this skips gracefully in a normal run and executes under `PROVA_SOAK=1` —
-- no new flags at the call site, just `requires`.
--
-- It covers a backlog item rather than a claim: a default run skips it, and a skipped proof attests
-- nothing, so binding it to a claim would fail `prova attest` in every run without PROVA_SOAK. See
-- docs/design/README.md for when to promote it.
prova.test("soak: the suite holds up under an extended run", {
	requires = { "soak" },
	covers = "docs/design/README.md#greeting-under-soak",
}, function(t)
	for i = 1, 10000 do
		t:expect(lib.greeting("prova " .. i)):equals("hello, prova " .. i)
	end
end)
