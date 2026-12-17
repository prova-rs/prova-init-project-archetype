-- The proof that `prova init project` produces a *working* prova project — not just files on disk,
-- but a project whose own proof suite runs green, with the shared `lib` package wired, and nothing
-- rendered beyond the core. Black-box throughout: render into a tempdir, then drive the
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
	".github/workflows/proofs.yaml",
	".gitignore",
	".prova/packages/lib/init.lua",
	".prova/packages/lib/prova.toml",
	".prova/prova.toml",
	"proofs/example.prova.lua",
}

--- Every file under `root`, relative to it, sorted.
local function files_under(root)
	local out = {}
	for _, path in ipairs(fs.glob(root, "**/*")) do
		if pcall(fs.read, path) then -- directories don't read
			out[#out + 1] = path:sub(#root + 2)
		end
	end
	table.sort(out)
	return out
end

prova.describe("prova-init-project", function()
	-- A headless render with no answers succeeding at all is the promptless proof: an added prompt
	-- would make the fixture fail here.
	prova.test("layout: the core, and nothing else", { covers = { R .. "promptless", R .. "layout" } }, function(t)
		local tree = t:use(pristine)
		t:expect(files_under(tree.path)):equals(EXPECTED_FILES)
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
	covers = { M .. "prova-floor", M .. "no-retired-surface" },
}, function(t)
	local tree = t:use(rendered)
	local manifest = toml.decode(fs.read(tree.path .. "/.prova/prova.toml"))

	t:expect(manifest.run.config, "[run] config is retired; capabilities live in [capabilities]"):equals(nil)
	t:expect(manifest.requires.prova):equals(">= 0.30")
	t:expect(fs.exists(tree.path .. "/.prova/config.lua"), "the retired companion must not render"):equals(false)

	local r = shell.run(PROVA .. " run --list", { cwd = tree.path })
	t:expect(r.code, "prova run --list failed:\n" .. r.stderr):equals(0)
	t:expect(r.stdout .. r.stderr):never():contains("deprecated")
end)

prova.test("the rendered manifest declares only what the starter suite uses", {
	covers = M .. "core-only",
}, function(t)
	local tree = t:use(rendered)
	local manifest = toml.decode(fs.read(tree.path .. "/.prova/prova.toml"))
	local keys = {}
	for k in pairs(manifest) do
		keys[#keys + 1] = k
	end
	table.sort(keys)
	t:expect(keys):equals({ "profiles", "requires", "run" })
	t:expect(manifest.run.packages, "require(\"lib\") reaches the shared package"):equals(".prova/packages")
end)

-- What a person or an agent reads right after `prova init project`: what was written and what else
-- there is, each by its topic. Read the consumer's way: prova init, with this checkout as the source.
prova.test("init says what it wrote and what else a project can add", {
	covers = R .. "says-what-else",
}, function(t)
	local config = t:tempdir("xdg") .. "/config"
	fs.mkdir(config .. "/prova")
	fs.write(config .. "/prova/config.toml", string.format('[init.project]\nsource = %q\n', ARCHETYPE))
	local dest = t:tempdir("dest")
	local r = shell.run({ PROVA, "init", "project", "--headless", "--no-ide" }, {
		cwd = dest,
		env = { XDG_CONFIG_HOME = config },
	})
	t:expect(r.code, r.stdout .. r.stderr):equals(0)
	for _, topic in ipairs({ "claims", "topologies", "capabilities", "effect" }) do
		t:expect(r.stdout, "names `prova learn " .. topic .. "`"):contains("prova learn " .. topic)
	end
	t:expect(r.stdout):contains("proofs/example.prova.lua")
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
	-- The load-bearing proof: the scaffolded suite passes on its own, which transitively proves the
	-- `lib` package loads (two starter proofs require it).
	prova.test("runs green: three starter proofs, all passing", {
		covers = { S .. "starter-green", M .. "lib-package-wired" },
	}, function(t)
		local tree = t:use(rendered)
		local r, summary = run_suite(tree.path, nil)
		t:expect(r.code, "prova exited non-zero:\n" .. r.stdout .. r.stderr):equals(0)
		t:expect(summary ~= nil, "no run_finished event in prova output"):equals(true)
		t:expect(summary.passed):equals(3)
		t:expect(summary.failed):equals(0)
		t:expect(summary.skipped):equals(0)
	end)

	prova.test("the starter proofs show a lib helper, a shared fixture and a real probe", {
		covers = S .. "starter-shapes",
	}, function(t)
		local tree = t:use(pristine)
		local body = fs.read(tree.path .. "/proofs/example.prova.lua")
		t:expect(body):contains('require("lib")')
		t:expect(body):contains("t:use(lib.")
		t:expect(body):contains("shell.run(")
		t:expect(body, "the starter binds to no spec"):never():contains("covers")
	end)
end)
