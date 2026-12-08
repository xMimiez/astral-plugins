local command, opened

astral = {
	i18n = { t = function(k) return k end },
	commands = { register = function(spec) command = spec end },
	discord = {
		request = function(_opts, cb)
			cb({ ok = true, body = '[{"id":"100000000000000001"}]' })
		end,
	},
	json = { decode = function() return { { id = "100000000000000001" } } end },
	ui = {
		open = function(url) opened = url end,
		menu_action = function() end,
		toast = function() end,
	},
}

dofile(arg[1])
assert(command.execute({}, {}) == "NO_CHANNEL")
command.execute({}, { guild_id = "11", channel_id = "22" })
assert(opened == "discord://-/channels/11/22/100000000000000001")
