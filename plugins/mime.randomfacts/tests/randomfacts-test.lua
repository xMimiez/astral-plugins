local command, net_cb, discord_req, discord_cb, toasted

astral = {
	i18n = { t = function(k) return k end },
	commands = { register = function(spec) command = spec end },
	net = {
		request = function(opts, cb)
			assert(opts.url == "https://uselessfacts.jsph.pl/api/v2/facts/random")
			net_cb = cb
		end,
	},
	discord = {
		request = function(opts, cb)
			discord_req = opts
			discord_cb = cb
		end,
	},
	json = { decode = function(v) return v end },
	ui = { toast = function(msg) toasted = msg end },
}

dofile(arg[1])
assert(command.name == "randomfact")
assert(command.execute({}, {}) == "SEND_FAILED")

command.execute({}, { channel_id = "123" })
net_cb({ status = 500 })
assert(toasted == "FAILED" and discord_req == nil)

toasted = nil
command.execute({}, { channel_id = "123" })
net_cb({ status = 200, json = { text = "Honey never spoils." } })
assert(discord_req.method == "POST" and discord_req.path == "/channels/123/messages")
assert(discord_req.body.content == "Honey never spoils.")
discord_cb({ ok = true })
assert(toasted == nil)

discord_cb({ ok = false })
assert(toasted == "SEND_FAILED")
