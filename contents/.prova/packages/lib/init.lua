-- The project's shared library. Anything reused across proof suites (helpers, fixtures, topologies)
-- lives here, and `require("lib")` reaches it from any proof. The directory name under
-- .prova/packages/ is the require() name.

local lib = {}

--- A helper.
---@param name string
---@return string
function lib.greeting(name)
	return "hello, " .. name
end

--- A shared fixture: defined once, used from any suite with `t:use(lib.counter)`. Fixtures are lazy
--- and scoped, so it costs nothing until a test asks for it.
lib.counter = prova.fixture("lib.counter", Scope.Test, function(ctx)
	local n = { value = 0 }
	ctx:defer(function()
		n.value = nil
	end) -- teardown, LIFO within the scope
	return n
end)

return lib
