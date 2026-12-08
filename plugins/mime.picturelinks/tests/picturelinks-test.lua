local command, action_fn, sheet_spec, sheet_cb, opened, copied, toasted

astral = {
	OptionType = { String = 3 },
	SheetItemType = { Image = "image", Buttons = "buttons" },
	i18n = { t = function(k) return k end },
	commands = { register = function(spec) command = spec end },
	discord = {
		user = function() return nil end,
		raw_message = function() return { author = { id = "957164619061932045" } } end,
		request = function(_opts, cb)
			cb({ ok = true, body = { id = "957164619061932045", username = "mime", avatar = "a_123", banner = "b_456" } })
		end,
	},
	json = { decode = function(v) return v end },
	ui = {
		sheet = function(spec, cb) sheet_spec = spec; sheet_cb = cb end,
		open = function(url) opened = url end,
		copy = function(v) copied = v end,
		toast = function(msg) toasted = msg end,
		message_action = function(_l, cb) action_fn = cb end,
	},
}

dofile(arg[1])
assert(command.execute({ id = "bad" }) == "INVALID")
command.execute({ id = "957164619061932045" })
assert(sheet_spec and #sheet_spec.items == 4)
sheet_cb({ action = "open_avatar" })
assert(opened == "https://cdn.discordapp.com/avatars/957164619061932045/a_123.gif?size=1024")
sheet_cb({ action = "copy_banner" })
assert(copied == "https://cdn.discordapp.com/banners/957164619061932045/b_456.png?size=1024" and toasted == "COPIED")

sheet_spec = nil
action_fn({ channel_id = "10", message_id = "20" })
assert(sheet_spec ~= nil)
