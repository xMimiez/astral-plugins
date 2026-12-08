local intercept, command, sheet_cb, discord_req, toasted
local always = false

astral = {
	SheetItemType = { Text = "text", Buttons = "buttons" },
	ButtonRole = { Destructive = "destructive" },
	i18n = { t = function(k) return k end },
	settings = {
		switch = function() end,
		get = function() return always end,
	},
	net = { intercept = function(spec) intercept = spec end },
	commands = { register = function(spec) command = spec end },
	ui = {
		sheet = function(_spec, cb) sheet_cb = cb end,
		toast = function(msg) toasted = msg end,
	},
	discord = {
		request = function(opts, cb)
			discord_req = opts
			cb({ ok = true })
		end,
	},
}

dofile(arg[1])
assert(intercept.request({ url = "https://discord.com/api/v9/channels/55" }) == nil)
always = true
local mod = intercept.request({ url = "https://discord.com/api/v9/channels/55" })
assert(mod and mod.url == "https://discord.com/api/v9/channels/55?silent=true")
assert(intercept.request({ url = "https://discord.com/api/v9/channels/55?silent=true" }) == nil)

assert(command.execute({}, { channel_id = "55", guild_id = "99" }) == "NOT_GROUP")
command.execute({}, { channel_id = "55" })
assert(sheet_cb ~= nil)
sheet_cb({ action = "confirm" })
assert(discord_req.method == "DELETE" and discord_req.path == "/channels/55?silent=true")
assert(toasted == "LEFT")
