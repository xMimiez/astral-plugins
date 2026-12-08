local intercept_fn, command, confirm_cb, discord_req, toasted
local enabled = true

astral = {
	i18n = { t = function(k) return k end },
	settings = { switch = function() end, get = function() return enabled end },
	net = { intercept = function(spec) intercept_fn = spec.request end },
	commands = { register = function(spec) command = spec end },
	discord = { request = function(opts, cb) discord_req = opts; cb({ ok = true }) end },
	ui = { confirm = function(_s, cb) confirm_cb = cb end, toast = function(m) toasted = m end },
}

dofile(arg[1])
local r = intercept_fn({ path = "/api/v9/channels/123" })
assert(r and r.path == "/api/v9/channels/123?silent=true")
assert(intercept_fn({ path = "/api/v9/channels/123/messages/456" }) == nil)

assert(command.execute({}, { channel_id = "123", guild_id = "99" }) == "ONLY_GROUP_DM")
command.execute({}, { channel_id = "123" })
confirm_cb(true)
assert(discord_req and discord_req.path == "/channels/123?silent=true" and toasted == "LEFT_OK")
