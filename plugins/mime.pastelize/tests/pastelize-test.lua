local styler
local override = false

astral = {
	TextKind = { Author = "author", Message = "message" },
	i18n = { t = function(k) return k end },
	settings = {
		switch = function() end,
		get = function(k, fb)
			if k == "overrideRoles" then return override end
			return fb
		end,
	},
	ui = { style_text = function(fn) styler = fn end },
}

dofile(arg[1])
assert(styler({ kind = "message", user_id = "123" }) == nil)

local c1 = styler({ kind = "author", user_id = "957164619061932045" })
local c2 = styler({ kind = "author", user_id = "957164619061932045" })
assert(type(c1) == "number" and c1 == c2 and (c1 >> 24) == 0xFF)

-- Skips users with a colored role unless overrideRoles is enabled
local colored_node = {
	kind = "author",
	user_id = "957164619061932045",
	guild = function() return { roles = { r1 = { color = 0x5865F2 } } } end,
	member = function() return { roles = { "r1" } } end,
}
assert(styler(colored_node) == nil)
override = true
assert(styler(colored_node) == c1)
