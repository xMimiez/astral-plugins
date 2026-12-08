local browse, handle, receive, current
local hash = "fa27a98f9e79f31e12b972753feab7e4"
local build = {
	text = function(text) return text end,
	image = function(url) return url end,
	row = function(_, items) return items end,
	column = function(_, items) return items end,
	buttons = function(items) return { type = "buttons", buttons = items } end,
}
astral = {
	i18n = { t = function(key, data) return data and data.page .. "/" .. data.pages or key end },
	ui = {
		build = build,
		sheet = function(spec, handler)
			current = spec.items
			handle = handler
			return { update = function(_, state) current = state.items end }
		end,
	},
	net = {
		request = function(options, callback)
			assert(options.url == "https://decor.fieryflames.dev/api/decorations/presets")
			receive = callback
		end,
	},
	json = { decode = function(body) return body end },
	settings = { button = function(_, _, action) browse = action end },
}

dofile(arg[1])
browse()
assert(current[1] == "LOADING")
local decorations = { { hash = "../no", alt = "invalid" } }
for index = 1, 13 do
	decorations[#decorations + 1] = { hash = hash, alt = "Decoration " .. index }
end
receive({ status = 200, body = { { name = "Set", decorations = decorations } } })
assert(current[1] == "1/2" and #current == 14)
assert(current[2][1] == "https://ugc.decor.fieryflames.dev/" .. hash .. ".png")
assert(current[2][2][1] == "Decoration 1" and current[2][2][2] == "Set")
assert(current[14].buttons[1].disabled and not current[14].buttons[2].disabled)
handle(current[14].buttons[2].action)
assert(current[1] == "2/2" and current[2][2][1] == "Decoration 13" and current[3].buttons[2].disabled)
handle(current[3].buttons[1].action)
assert(current[1] == "1/2")

browse()
receive({ status = 500 })
assert(current[1] == "FAILED")
browse()
receive({ status = 200, body = {} })
assert(current[1] == "EMPTY")
browse()
handle("closed")
receive({ status = 500 })
assert(current[1] == "LOADING")
