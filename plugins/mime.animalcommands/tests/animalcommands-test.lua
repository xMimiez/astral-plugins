local commands = {}
local settings = { enable_dog = true, enable_cat = false, enable_otter = true }
local net_cb, discord_req, toasted

astral = {
	i18n = { t = function(k, d) return k .. ":" .. (d and d.animal or "") end },
	settings = {
		section = function() return { switch = function() end } end,
		get = function(k, fb) if settings[k] ~= nil then return settings[k] end return fb end,
	},
	commands = { register = function(spec) commands[spec.name] = spec end },
	net = { request = function(_opts, cb) net_cb = cb end },
	discord = { request = function(opts, cb) discord_req = opts; cb({ ok = true }) end },
	json = { decode = function(v) return v end },
	ui = { toast = function(msg) toasted = msg end },
}

dofile(arg[1])
assert(commands.dog and commands.cat and commands.fox and commands.duck and commands.otter)
assert(commands.cat.execute({}, { channel_id = "10" }) == "DISABLED:cat")

commands.dog.execute({}, { channel_id = "10" })
net_cb({ status = 200, json = { message = "https://images.dog.ceo/a.jpg" } })
assert(discord_req.body.content == "https://images.dog.ceo/a.jpg")

commands.otter.execute({}, { channel_id = "10" })
net_cb({ status = 200, json = { loc = "/img/ott/1.jpg" } })
assert(discord_req.body.content == "https://api.tinyfox.dev/img/ott/1.jpg")

commands.dog.execute({}, { channel_id = "10" })
net_cb({ status = 500 })
assert(toasted == "FAILED:dog")
