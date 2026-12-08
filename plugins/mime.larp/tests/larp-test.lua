local open_editor, handle, intercept
local storage = {}
local account = "10"
local closed, refreshed, alerted, editor
local build = {
	text = function(text) return { text = text } end,
	input = function(_, fields) return fields end,
	buttons = function(entries) return entries end,
}
astral = {
	i18n = { t = function(key, fields) return fields and fields.field .. ": " .. fields.value or key end },
	ui = {
		build = build,
		alert = function(_, message) alerted = message end,
		sheet = function(spec, callback)
			editor, handle = spec, callback
			return { close = function() closed = true end }
		end,
		refresh = function() refreshed = true end,
	},
	settings = { button = function(_, _, action) open_editor = action end },
	discord = { me = function() return account end },
	storage = {
		get = function(key, fallback)
			local copy = {}
			for field, value in pairs(storage[key] or fallback) do copy[field] = value end
			return copy
		end,
		set = function(key, value) storage[key] = value end,
	},
	text = { truncate = function(value, limit) return value:sub(1, limit) end },
	net = { intercept = function(hook) intercept = hook end },
	json = { decode = function(body) return body end, encode = function(body) return body end },
}

dofile(arg[1])
assert(intercept.method == "GET")
storage["profile:10"] = { display_name = "Legacy display name" }
open_editor()
assert(editor.items[3].change_action == "bio" and editor.items[3].value == "")
handle("bio", "  Local bio  ")
handle("pronouns", ("a"):rep(45))
assert(not storage["profile:10"].bio)
handle("save")
assert(closed and refreshed)
assert(not storage["profile:10"].display_name)

local request = { path = "/api/v9/users/10/profile" }
local response = { status = 200, body = { user = { id = "10", global_name = "Original name" }, user_profile = { bio = "Original" } } }
assert(not intercept.response({ path = "/api/v9/users/20/profile" }, response))
local rewritten = intercept.response(request, response).body
assert(rewritten.user.global_name == "Original name")
assert(rewritten.user_profile.bio == "Local bio" and rewritten.user_profile.pronouns == ("a"):rep(40))

open_editor()
handle("bio", " ")
handle("pronouns", "")
account = "20"
handle("save")
assert(not storage["profile:20"] and storage["profile:10"].bio == "Local bio")

account = "10"
open_editor()
assert(editor.items[2].text == "BIO: Local bio" and editor.items[3].value == "Local bio")
assert(editor.items[6][2].action == "clear")
handle("clear")
assert(not intercept.response(request, response))

account = nil
open_editor()
assert(alerted == "SIGN_IN")
