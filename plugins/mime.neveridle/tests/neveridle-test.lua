local handler, types, resends = nil, nil, 0
local enabled = true

astral = {
	Event = { GatewaySend = "gateway.send" },
	i18n = { t = function(k) return k end },
	settings = {
		switch = function() end,
		get = function() return enabled end,
		on_change = function(_k, cb) cb() end,
	},
	events = {
		on = function(_ev, fn, t)
			handler = fn
			types = t
		end,
	},
	gateway = {
		resend_presence = function() resends = resends + 1 end,
	},
}

dofile(arg[1])
assert(types and types[1] == "3" and resends == 1)
assert(handler({ data = { status = "dnd", afk = false } }) == nil)

local out = handler({ data = { status = "idle", afk = true, since = 12345, activities = {} } })
assert(out and out.status == "online" and out.afk == false and out.since == 0)

enabled = false
assert(handler({ data = { status = "idle", afk = true } }) == nil)
