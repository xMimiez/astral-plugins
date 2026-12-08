local action_fn, req, toasted

astral = {
	i18n = { t = function(k) return k end },
	discord = {
		request = function(opts, cb)
			req = opts
			cb({ ok = true })
		end,
	},
	ui = {
		message_action = function(_l, cb) action_fn = cb end,
		toast = function(m) toasted = m end,
	},
}

dofile(arg[1])
action_fn({ channel_id = "10", message_id = "20" })
assert(req and req.method == "DELETE" and req.path == "/channels/10/messages/20")
assert(toasted == nil)
