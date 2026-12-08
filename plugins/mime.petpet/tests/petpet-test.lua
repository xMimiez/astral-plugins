local command, post_req, toasted
local cached = nil

astral = {
	OptionType = { String = 3 },
	i18n = { t = function(k) return k end },
	commands = { register = function(spec) command = spec end },
	discord = {
		user = function() return cached end,
		request = function(opts, cb)
			if opts.method == "GET" then
				cb({ ok = true, body = { id = "957164619061932045", avatar = "abc" } })
			else
				post_req = opts
				cb({ ok = true })
			end
		end,
	},
	json = { decode = function(v) return v end },
	ui = { toast = function(msg) toasted = msg end },
}

dofile(arg[1])
assert(command.execute({ user_id = "bad" }, { channel_id = "10" }) == "INVALID")

command.execute({ user_id = "<@957164619061932045>" }, { channel_id = "10" })
assert(post_req and post_req.path == "/channels/10/messages")
assert(post_req.body.content:find("https://api.popcat.xyz/pet?image=https%3A%2F%2Fcdn.discordapp.com%2Favatars%2F957164619061932045%2Fabc.png", 1, true))
assert(toasted == nil)
