local command, sheet_cb, discord_req, toasted
local stored = {}

astral = {
	SheetItemType = { Text = "text", Buttons = "buttons" },
	ButtonRole = { Destructive = "destructive" },
	i18n = { t = function(k, d) return d and k .. ":" .. tostring(d.count) or k end },
	commands = { register = function(spec) command = spec end },
	discord = {
		stored_scan = function() return stored end,
		request = function(opts, cb)
			discord_req = opts
			cb({ ok = true })
		end,
	},
	ui = {
		sheet = function(_spec, cb) sheet_cb = cb end,
		toast = function(msg) toasted = msg end,
	},
}

dofile(arg[1])
assert(command.execute() == "NOTHING")

stored = {
	{ key = "1", value = { id = "10", guild_id = "99", last_message_id = "500" } },
	{ key = "2", value = { id = "11", last_message_id = "501" } }, -- DM skipped
}
command.execute()
assert(sheet_cb ~= nil)
sheet_cb({ action = "confirm" })
assert(discord_req.method == "POST" and discord_req.path == "/read-states/ack-bulk")
assert(#discord_req.body.read_states == 1 and discord_req.body.read_states[1].channel_id == "10")
assert(toasted == "DONE:1")
