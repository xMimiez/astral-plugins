local gw_cb
local played = 0
local stopped = 0

astral = {
	Event = { Gateway = "gateway" },
	i18n = { t = function(k) return k end },
	settings = { switch = function() end, get = function() return true end },
	events = { on = function(_ev, fn) gw_cb = fn end },
	audio = {
		stop = function() stopped = stopped + 1 end,
		stream = function(url)
			assert(url:find("overused%20thud.ogg", 1, true))
			played = played + 1
		end,
	},
}

dofile(arg[1])
gw_cb({ type = "MESSAGE_CREATE", data = { content = "hello world" } })
assert(played == 0)

gw_cb({ type = "MESSAGE_CREATE", data = { content = "bruh \xF0\x9F\x97\xBF" } })
assert(played == 1 and stopped == 1)

gw_cb({ type = "MESSAGE_REACTION_ADD", data = { emoji = { name = "\xF0\x9F\x97\xBF" } } })
assert(played == 2)
