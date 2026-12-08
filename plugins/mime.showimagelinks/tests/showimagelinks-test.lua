local gw_cb
local calls = {}

astral = {
	Event = { Gateway = "gateway" },
	i18n = { t = function(k) return k end },
	settings = { switch = function() end, get = function() return true end },
	net = { intercept = function() end },
	events = { on = function(_ev, cb) gw_cb = cb end },
	json = { decode = function(v) return v end },
	messages = {
		set_text = function(ch, id, text)
			calls[#calls + 1] = { ch = ch, id = id, text = text }
		end,
	},
}

dofile(arg[1])
gw_cb({
	data = {
		id = "1",
		channel_id = "10",
		content = "https://img.example/a.png",
		embeds = { { type = "image", url = "https://img.example/a.png" } },
	},
})
assert(#calls == 1 and calls[1].text == "https://img.example/a.png")

gw_cb({
	data = {
		id = "2",
		channel_id = "10",
		content = "caption https://img.example/a.png",
		embeds = { { type = "image", url = "https://img.example/a.png" } },
	},
})
assert(#calls == 1)
