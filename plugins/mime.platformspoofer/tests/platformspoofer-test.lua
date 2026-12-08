local handler, types
local selected = "desktop"

astral = {
	Event = { GatewaySend = "gateway.send" },
	i18n = { t = function(k) return k end },
	settings = {
		section = function() return { choice = function() end } end,
		option = function(v, title) return { value = v, title = title } end,
		get = function() return selected end,
	},
	events = {
		on = function(_ev, fn, t)
			handler = fn
			types = t
		end,
	},
}

dofile(arg[1])
assert(types and types[1] == "2")

local out = handler({ data = { token = "x", properties = { os = "iOS", browser = "Discord iOS" } } })
assert(out and out.properties.browser == "Discord Client" and out.properties.os == "iOS")

selected = "web"
local web = handler({ data = { properties = { browser = "Discord iOS" } } })
assert(web and web.properties.browser == "Discord Web")

selected = "mobile"
assert(handler({ data = { properties = { browser = "Discord iOS" } } }) == nil)
