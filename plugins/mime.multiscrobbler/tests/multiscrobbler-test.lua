local gw_fn, resent
local net_cb
local cfg = { enabled = true, username = "mime", apiKey = "abc123", appName = "Last.fm" }

astral = {
	Event = { GatewaySend = "gateway.send" },
	i18n = { t = function(k) return k end },
	settings = {
		section = function() return { switch = function() end, text = function() end } end,
		get = function(k, fb) if cfg[k] ~= nil then return cfg[k] end return fb end,
	},
	events = { on = function(_ev, cb) gw_fn = cb end },
	gateway = { resend_presence = function() resent = (resent or 0) + 1 end },
	time = { every = function() end },
	net = { request = function(_opts, cb) net_cb = cb end },
	json = {
		decode = function()
			return {
				recenttracks = {
					track = {
						{ name = "Song A", artist = { ["#text"] = "Artist B" }, ["@attr"] = { nowplaying = "true" } },
					},
				},
			}
		end,
	},
}

dofile(arg[1])
assert(net_cb ~= nil)
net_cb({ ok = true, body = "{}" })
assert(resent == 1)

local out = gw_fn({ data = { status = "online", activities = {} } })
assert(out and #out.activities == 1)
assert(out.activities[1].type == 2 and out.activities[1].details == "Song A" and out.activities[1].state == "by Artist B")
