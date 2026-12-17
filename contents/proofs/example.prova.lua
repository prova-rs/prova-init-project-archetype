-- Starter proofs: the three shapes a suite grows from. Replace them with your own; `prova learn
-- authoring` is the guide, and `prova learn effect` says what to assert so a proof fails on a broken
-- system.

local lib = require("lib") -- the project's shared library (.prova/packages/lib)

prova.test("a helper from the shared library", function(t)
	t:expect(lib.greeting("prova")):equals("hello, prova")
end)

prova.test("a fixture from the shared library", function(t)
	t:expect(t:use(lib.counter).value):equals(0)
end)

-- A real process, asserted by what it produced: the shape of every proof of a running system.
prova.test("a real process, asserted by its output", function(t)
	local r = shell.run({ "sh", "-c", "printf %s ready" })
	t:expect(r.code):equals(0)
	t:expect(r.stdout):equals("ready")
end)
