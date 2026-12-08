local commands = {}
local last_url, net_cb, discord_req, toasted

astral = {
	i18n = { t = function(k, d) return k .. ":" .. (d and d.animal or "") end },
	commands = { register = function(spec) commands[spec.name] = spec end },
	net = {
		request = function(opts, cb)
			last_url = opts.url
			net_cb = cb
		end,
	},
	discord = {
		request = function(opts, cb)
			discord_req = opts
			cb({ ok = true })
		end,
	},
	json = { decode = function(v) return v end },
	ui = { toast = function(msg) toasted = msg end },
}

dofile(arg[1])
assert(commands.catfact and commands.dogfact and commands.duckfact and commands.foxfact and commands.birdfact)

commands.catfact.execute({}, { channel_id = "10" })
assert(last_url == "https://catfact.ninja/fact")
net_cb({ status = 200, json = { fact = "Cats sleep a lot." } })
assert(discord_req.body.content == "Cats sleep a lot.")

commands.dogfact.execute({}, { channel_id = "10" })
assert(last_url == "https://dogapi.dog/api/v2/facts?limit=1")
net_cb({ status = 200, json = { data = { { attributes = { body = "Dogs have great noses." } } } } })
assert(discord_req.body.content == "Dogs have great noses.")

commands.foxfact.execute({}, { channel_id = "10" })
net_cb({ status = 500 })
assert(toasted == "FAILED:fox")
