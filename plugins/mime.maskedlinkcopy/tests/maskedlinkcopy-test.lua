local action_fn, copied, opened, toasted, sheet_cb
local current_msg

astral = {
	SheetItemType = { Heading = "heading", Text = "text", Buttons = "buttons" },
	i18n = { t = function(k) return k end },
	discord = { raw_message = function() return current_msg end },
	clipboard = { set = function(v) copied = v end },
	ui = {
		message_action = function(_l, fn) action_fn = fn end,
		toast = function(m) toasted = m end,
		open = function(u) opened = u end,
		sheet = function(_spec, cb) sheet_cb = cb end,
	},
}

dofile(arg[1])
current_msg = { content = "no links here" }
action_fn({ channel_id = "1", message_id = "2" })
assert(toasted == "NONE")

current_msg = { content = "click [here](https://example.com/a)" }
action_fn({ channel_id = "1", message_id = "2" })
assert(copied == "https://example.com/a" and toasted == "COPIED")

current_msg = { content = "[one](https://a.test) and [two](<https://b.test/x>)" }
action_fn({ channel_id = "1", message_id = "2" })
assert(sheet_cb ~= nil)
sheet_cb({ action = "open:2" })
assert(opened == "https://b.test/x")
