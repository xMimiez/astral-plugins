local open_editor, handle, rename, intercept
local storage = {}
local account = "10"
local closed, refreshed, alerted, editor
local build = {
	text = function(text) return { text = text } end,
	input = function(_, fields) return fields end,
	button = function(_, action) return { action = action } end,
}
astral = {
	i18n = { t = function(key) return key end },
	Target = { ProfileName = "profile.name" },
	ui = {
		build = build,
		alert = function(_, message) alerted = message end,
		sheet = function(spec, callback)
			editor, handle = spec, callback
			return { close = function() closed = true end }
		end,
		refresh = function() refreshed = true end,
		relabel = function(target, callback)
			assert(target == "profile.name")
			rename = callback
		end,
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
assert(not rename({ user_id = account }))
open_editor()
assert(editor.items[3].change_action == "display_name" and editor.items[3].value == "")
handle("display_name", ("a"):rep(35))
handle("bio", "  Local bio  ")
handle("pronouns", "they/them")
assert(not rename({ user_id = account }))
handle("save")
assert(closed and refreshed)
assert(rename({ user_id = account }) == ("a"):rep(32))
assert(not rename({ user_id = "20" }))

local request = { path = "/api/v9/users/10/profile" }
local response = { status = 200, body = { user_profile = { bio = "Original" } } }
assert(not intercept.response({ path = "/api/v9/users/20/profile" }, response))
local rewritten = intercept.response(request, response).body.user_profile
assert(rewritten.bio == "Local bio" and rewritten.pronouns == "they/them")

open_editor()
handle("bio", " ")
handle("pronouns", "")
account = "20"
handle("save")
assert(not storage["profile:20"] and storage["profile:10"].bio == "Local bio")
assert(not rename({ user_id = "10" }))

account = "10"
open_editor()
assert(editor.items[5].value == "Local bio")
handle("bio", "")
handle("pronouns", "")
handle("save")
assert(not intercept.response(request, response))

account = nil
open_editor()
assert(alerted == "SIGN_IN")
