-- The proof that `prova init project` produces a *working* prova project — not just files on disk,
-- but a project whose own proof suite runs green, with the shared `lib` package wired and the `soak`
-- capability actually gating a test. Black-box throughout: render into a tempdir, then drive the
-- rendered project's `prova` and read its report. No white-box peeking at the archetype internals.
--
-- The nested run uses `$PROVA_BIN` if set (so a dev can pin the binary under test), else `prova` on
-- PATH — the version a real user would have installed.

local ARCHETYPE = prova.root -- this repo *is* the archetype under test
local PROVA = os.getenv("PROVA_BIN") or "prova"

-- One render, shared by the proofs that drive the rendered project. The archetype is promptless — a
-- headless render with no answers is the whole interface, and these proofs hold it to that.
local rendered = prova.fixture("rendered", Scope.File, function(ctx)
	return archetect.render({
		source = ARCHETYPE,
		destination = ctx:tempdir(),
	})
end)

-- Claim addresses in the design docs (docs/design/). Each proof names the claims it discharges with
-- `covers`; `prova owed` lists claims nothing covers, `prova specs backfill` proofs nothing backs.
local R = "docs/design/rendering.md#"
local M = "docs/design/manifest.md#"
local C = "docs/design/ci.md#"
local S = "docs/design/starter-suite.md#"

-- The static checks read their own render, so nothing a nested `prova` run writes into `rendered`
-- (run state under .prova/var/, the editor pointer) can leak into what they inspect.
local pristine = prova.fixture("pristine", Scope.File, function(ctx)
	return archetect.render({
		source = ARCHETYPE,
		destination = ctx:tempdir(),
	})
end)

local EXPECTED_FILES = {
	".prova/prova.toml",
	".prova/packages/README.md",
	".prova/packages/lib/init.lua",
	".prova/packages/lib/prova.toml",
	".prova/packages/lib/README.md",
	"proofs/example.prova.lua",
	"docs/design/README.md",
	".gitignore",
	".github/workflows/proofs.yaml",
}

prova.describe("prova-init-project", function()
	-- A headless render with no answers succeeding at all is the promptless proof: an added prompt
	-- would make the fixture fail here.
	prova.test("layout", { covers = { R .. "promptless", R .. "layout" } }, function(t)
		local tree = t:use(pristine)
		for _, rel in ipairs(EXPECTED_FILES) do
			t:expect(fs.exists(tree.path .. "/" .. rel), rel .. " must render"):equals(true)
		end
	end)

	prova.test("fully rendered", { covers = R .. "fully-rendered" }, function(t)
		local tree = t:use(pristine)
		local files = 0
		for _, path in ipairs(fs.glob(tree.path, "**/*")) do
			local ok, body = pcall(fs.read, path) -- directories don't read; skip them
			if ok then
				files = files + 1
				for _, marker in ipairs({ "{{", "{%", "{#" }) do
					t:expect(body, path .. " holds a template marker"):never():contains(marker)
				end
			end
		end
		t:expect(files >= #EXPECTED_FILES, "the scan must see every rendered file"):equals(true)
	end)

	prova.test("the .gitignore ignores the editor pointer and nothing of prova's state", {
		covers = R .. "ignores-editor-pointer",
	}, function(t)
		local tree = t:use(pristine)
		local lines = {}
		for line in fs.read(tree.path .. "/.gitignore"):gmatch("[^\n]+") do
			if not line:match("^#") then
				lines[#lines + 1] = line
			end
		end
		t:expect(lines):contains("/.luarc.json")
		for _, line in ipairs(lines) do
			t:expect(line, "no entry for prova's run state"):never():contains("var")
		end
	end)
end)

-- The CI half of "works out of the box". `expected_files` above proves the workflow was rendered;
-- this proves it is a real workflow rather than a plausible-looking file: valid YAML, triggered on
-- push and PR, and actually wired to the action that installs prova and runs the suite. A `{% raw %}`
-- slip or a renamed action would leave the file present and the CI silently doing nothing.
prova.test("the generated CI workflow is valid and runs the suite via run-action", {
	covers = { C .. "ci-triggers", C .. "ci-runs-the-suite", R .. "fully-rendered" },
}, function(t)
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
	-- Floating major tags on purpose: a project picks up compatible fixes without bumping a pin.
	t:expect(uses):contains("actions/checkout@v5")
	t:expect(uses):contains("prova-rs/run-action@v1")

	-- No un-rendered template markers survived the `{% raw %}` wrapper.
	t:expect(fs.read(tree.path .. "/.github/workflows/proofs.yaml")):never():contains("{%")
end)

-- A fresh project starts on prova's current surface: no retired keys, no stale floor, no retired proof
-- spelling. A standards package that checks for any of these must pass a just-scaffolded project.
prova.test("the rendered project uses no retired prova surface", {
	covers = { M .. "soak-capability", M .. "prova-floor", M .. "no-retired-surface" },
}, function(t)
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

-- The rendered CI gates the spec chain: the suite first, so the run record exists, then attest and
-- backfill. Out of order, attest would read no record and fail every claim.
prova.test("the generated CI workflow gates the spec chain after the suite", {
	covers = C .. "ci-gates-the-chain",
}, function(t)
	local tree = t:use(rendered)
	local doc = yaml.decode(fs.read(tree.path .. "/.github/workflows/proofs.yaml"))

	local suite, attest, backfill
	for i, step in ipairs(doc.jobs.proofs.steps) do
		if step.uses == "prova-rs/run-action@v1" then
			suite = i
		elseif step.run == "prova attest" then
			attest = i
		elseif step.run == "prova specs backfill" then
			backfill = i
		end
	end
	t:expect(suite ~= nil, "the suite step must exist"):equals(true)
	t:expect(attest ~= nil, "a `prova attest` step must exist"):equals(true)
	t:expect(backfill ~= nil, "a `prova specs backfill` step must exist"):equals(true)
	t:expect(attest > suite, "attest must run after the suite"):equals(true)
	t:expect(backfill > attest, "backfill must run after attest"):equals(true)
end)

prova.test("the rendered manifest declares docs/design as its spec source", {
	covers = M .. "declares-spec-source",
}, function(t)
	local tree = t:use(rendered)
	local manifest = toml.decode(fs.read(tree.path .. "/.prova/prova.toml"))
	t:expect(manifest.specs ~= nil, "the manifest must carry [specs]"):equals(true)
	t:expect(manifest.specs.source):equals({ { type = "directory", path = "docs/design" } })
	t:expect(fs.exists(tree.path .. "/docs/design/README.md"), "the declared source must exist"):equals(true)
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
	prova.test("runs green, with the soak proof skipped", {
		covers = { S .. "starter-green", S .. "soak-skips-by-default", M .. "lib-package-wired", M .. "soak-capability" },
	}, function(t)
		local tree = t:use(rendered)
		local r, summary = run_suite(tree.path, nil)
		t:expect(r.code, "prova exited non-zero:\n" .. r.stderr):equals(0)
		t:expect(summary ~= nil, "no run_finished event in prova output"):equals(true)
		t:expect(summary.failed, "the scaffolded suite had failures"):equals(0)
		t:expect(summary.passed >= 2, "expected at least two starter proofs to pass"):equals(true)
		t:expect(summary.skipped, "exactly the soak proof should skip"):equals(1)
	end)

	-- The other half of the gate: with the capability present, the soak proof runs rather than skips.
	prova.test("runs the soak proof when PROVA_SOAK is set", {
		covers = { S .. "soak-runs-when-enabled", M .. "soak-capability" },
	}, function(t)
		local tree = t:use(rendered)
		local r, summary = run_suite(tree.path, { PROVA_SOAK = "1" })
		t:expect(r.code, "prova exited non-zero:\n" .. r.stderr):equals(0)
		t:expect(summary.skipped, "nothing should skip once soak is available"):equals(0)
		t:expect(summary.failed, "the soak run had failures"):equals(0)
	end)
end)

-- The spec chain, end to end, in a project of its own: these proofs leave a run record behind and read
-- it back, so they must not share a tree with the proofs above, whose nested runs would overwrite it.
local chained = prova.fixture("chained", Scope.File, function(ctx)
	return archetect.render({
		source = ARCHETYPE,
		destination = ctx:tempdir(),
	})
end)

--- Run one prova verb in `dir`; return its exit code and its stdout and stderr together.
local function verb(dir, args, env)
	local r = shell.run(PROVA .. " " .. args, { cwd = dir, env = env })
	return r.code, r.stdout .. r.stderr
end

prova.describe("the rendered project's spec chain", function()
	-- The default run: the CI shape. Every claim attests, every proof is backed, nothing is unproven.
	-- The attest count is asserted, not just its exit: attest exits zero when there are no claims at
	-- all, so a starter spec that lost its anchors would otherwise pass here.
	prova.test("is green after a default run", {
		covers = { S .. "chain-green", S .. "starter-proofs-bound" },
	}, function(t)
		local tree = t:use(chained)
		local r, summary = run_suite(tree.path, nil)
		t:expect(r.code, "prova exited non-zero:\n" .. r.stderr):equals(0)
		t:expect(summary.skipped, "the soak proof skips by default"):equals(1)

		local code, out = verb(tree.path, "specs backfill")
		t:expect(code, "prova specs backfill:\n" .. out):equals(0)
		t:expect(out):contains("nothing to backfill")

		code, out = verb(tree.path, "attest")
		t:expect(code, "prova attest:\n" .. out):equals(0)
		t:expect(out):contains("2 of 2 attested")

		code, out = verb(tree.path, "owed")
		t:expect(code, "prova owed:\n" .. out):equals(0)
		t:expect(out):never():contains("UNPROVEN")
		t:expect(out):never():contains("DANGLING")
	end)

	-- The skipped soak proof is backed by a backlog item, which attest does not gate. That is what
	-- keeps the default run green above; here the item is shown to be the soak proof's, and cold.
	prova.test("binds the soak proof to a backlog item, not a claim", {
		covers = S .. "soak-is-backlog",
	}, function(t)
		local tree = t:use(chained)
		local code, out = verb(tree.path, "specs --backlog")
		t:expect(code, "prova specs --backlog:\n" .. out):equals(0)
		t:expect(out):contains("docs/design/README.md#greeting-under-soak")

		code, out = verb(tree.path, "owed")
		t:expect(out):contains("BACKLOGGED")
		t:expect(out):contains("soak: the suite holds up under an extended run")

		code, out = verb(tree.path, "specs --claims")
		t:expect(out):never():contains("greeting-under-soak")
	end)
end)
