-- The proof that `prova init project` produces a *working* prova project — not just files on disk,
-- but a project whose own proof suite runs green, with the shared `lib` package wired and the `soak`
-- capability actually gating a test. Black-box throughout: render into a tempdir, then drive the
-- rendered project's `prova` and read its report. No white-box peeking at the archetype internals.
--
-- The nested run uses `$PROVA_BIN` if set (so a dev can pin the binary under test), else `prova` on
-- PATH — the version a real user would have installed.

local ARCHETYPE = prova.root -- this repo *is* the archetype under test
local PROVA = os.getenv("PROVA_BIN") or "prova"

-- One render, shared by every check below. The archetype is promptless — a headless render with no
-- answers is the whole interface, and this proof holds it to that.
local rendered = prova.fixture("rendered", Scope.File, function(ctx)
	return archetect.render({
		source = ARCHETYPE,
		destination = ctx:tempdir(),
	})
end)

-- Layout + no un-rendered `{{ }}` markers, via the declarative harness on the existing render.
archetect.verify(rendered, {
	name = "prova-init-project",
	expected_files = {
		".prova/prova.toml",
		".prova/packages/lib/init.lua",
		".prova/packages/lib/prova.toml",
		"proofs/example.prova.lua",
		".gitignore",
		".github/workflows/proofs.yaml",
	},
})

-- The CI half of "works out of the box". `expected_files` above proves the workflow was rendered;
-- this proves it is a real workflow rather than a plausible-looking file: valid YAML, triggered on
-- push and PR, and actually wired to the action that installs prova and runs the suite. A `{% raw %}`
-- slip or a renamed action would leave the file present and the CI silently doing nothing.
prova.test("the generated CI workflow is valid and runs the suite via run-action", function(t)
	local tree = t:use(rendered)
	local doc = yaml.decode(fs.read(tree.path .. "/.github/workflows/proofs.yaml"))

	t:expect(doc.name):equals("Proofs")
	t:expect(doc.on.pull_request ~= nil, "must run on pull requests"):equals(true)
	t:expect(doc.on.push.branches):equals({ "main" })

	local steps = doc.jobs.proofs.steps
	local uses = {}
	for _, step in ipairs(steps) do
		if step.uses then
			table.insert(uses, step.uses)
		end
	end
	-- Every action is pinned to a full commit SHA (the version rides in a trailing comment), so a
	-- project whose policy forbids moving tags can adopt the workflow as rendered.
	local names = {}
	for _, u in ipairs(uses) do
		local name, ref = u:match("^([^@]+)@(.+)$")
		t:expect(ref ~= nil and ref:match("^%x+$") ~= nil and #ref == 40, u .. " is not pinned to a commit SHA")
			:equals(true)
		table.insert(names, name)
	end
	t:expect(names):contains("actions/checkout")
	t:expect(names):contains("prova-rs/run-action")

	-- No un-rendered template markers survived the `{% raw %}` wrapper.
	t:expect(fs.read(tree.path .. "/.github/workflows/proofs.yaml")):never():contains("{%")
end)

-- A fresh project starts on prova's current surface: no retired keys, no stale floor, no retired proof
-- spelling. A standards package that checks for any of these must pass a just-scaffolded project.
prova.test("the rendered project uses no retired prova surface", function(t)
	local tree = t:use(rendered)
	local manifest = toml.decode(fs.read(tree.path .. "/.prova/prova.toml"))

	t:expect(manifest.run.config, "[run] config is retired; capabilities live in [capabilities]"):equals(nil)
	t:expect(manifest.capabilities.soak ~= nil, "soak must be declared in [capabilities]"):equals(true)
	t:expect(manifest.requires.prova):equals(">= 0.30")
	t:expect(fs.exists(tree.path .. "/.prova/config.lua"), "the retired companion must not render"):equals(false)

	local r = shell.run(PROVA .. " run --list", { cwd = tree.path })
	t:expect(r.code, "prova run --list failed:\n" .. r.stderr):equals(0)
	t:expect(r.stdout .. r.stderr):never():contains("deprecated")
end)

--- Run `prova --format json` in `dir` and return the `run_finished` summary event (or nil).
local function run_suite(dir, env)
	local r = shell.run(PROVA .. " --format json", { cwd = dir, env = env })
	local summary
	for line in r.stdout:gmatch("[^\n]+") do
		local ok, ev = pcall(json.decode, line)
		if ok and type(ev) == "table" and ev.type == "run_finished" then
			summary = ev
		end
	end
	return r, summary
end

prova.describe("the rendered project", function()
	-- The load-bearing proof: the scaffolded suite passes on its own, and the soak gate skips (not
	-- fails) the one capability-gated proof when PROVA_SOAK is absent. That transitively proves the
	-- `lib` package loads (the shared-library proof requires it) and that the `[capabilities]` entry resolves `soak` from it.
	prova.test("runs green, with the soak proof skipped", function(t)
		local tree = t:use(rendered)
		local r, summary = run_suite(tree.path, nil)
		t:expect(r.code, "prova exited non-zero:\n" .. r.stderr):equals(0)
		t:expect(summary ~= nil, "no run_finished event in prova output"):equals(true)
		t:expect(summary.failed, "the scaffolded suite had failures"):equals(0)
		t:expect(summary.passed >= 2, "expected at least two starter proofs to pass"):equals(true)
		t:expect(summary.skipped, "exactly the soak proof should skip"):equals(1)
	end)

	-- The other half of the gate: with the capability present, the soak proof runs rather than skips.
	prova.test("runs the soak proof when PROVA_SOAK is set", function(t)
		local tree = t:use(rendered)
		local r, summary = run_suite(tree.path, { PROVA_SOAK = "1" })
		t:expect(r.code, "prova exited non-zero:\n" .. r.stderr):equals(0)
		t:expect(summary.skipped, "nothing should skip once soak is available"):equals(0)
		t:expect(summary.failed, "the soak run had failures"):equals(0)
	end)
end)
