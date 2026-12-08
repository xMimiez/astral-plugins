local command, menu_cb, opened

astral = {
	i18n = { t = function(k) return k end },
	discord = { channel_guild = function(ch) return ch == "10" and "99" or nil end },
	commands = { register = function(spec) command = spec end },
	ui = {
		open = function(url) opened = url end,
		menu_action = function(_label, cb) menu_cb = cb end,
	},
}

dofile(arg[1])
assert(command.execute({}, {}) == "NO_CHANNEL" and opened == nil)

command.execute({}, { channel_id = "10", guild_id = "99" })
assert(opened == "discord://-/channels/99/10/0")

menu_cb({ channel_id = "20" })
assert(opened == "discord://-/channels/@me/20/0")
