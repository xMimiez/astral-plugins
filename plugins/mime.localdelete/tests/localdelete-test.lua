local action, can_hide, patch_row, intercept
local deleted, refreshes = {}, 0
local array = {}
local target = { channel_id = "10", message_id = "20", author_id = "30" }
local neighbor = { channel_id = "10", message_id = "21" }
local other_channel = { channel_id = "11", message_id = "20" }
local target_message = { id = "20", channel_id = "10", author = { id = "30" } }
local neighbor_message = { id = "21", channel_id = "10", content = "Keep this message" }
local pages = {
	mixed = { target_message, neighbor_message },
	only_hidden = { target_message },
	only_visible = { neighbor_message },
}

astral = {
	log = function() end,
	i18n = {
		t = function(key)
			return key
		end,
	},
	settings = { notice = function() end },
	discord = { permission = {} },
	ui = {
		message_action = function(label, callback, options)
			assert(label == "ACTION" and options.danger and options.place == "before_delete")
			action, can_hide = callback, options.when
		end,
		patch = function(selector, kind, callback)
			assert(selector == "message-row" and kind == nil)
			patch_row = callback
		end,
		refresh = function()
			refreshes = refreshes + 1
		end,
		relabel = function() end,
	},
	messages = {
		delete_local = function(channel_id, message_id)
			deleted[#deleted + 1] = { channel_id, message_id }
			return true
		end,
	},
	net = {
		intercept = function(hook)
			assert(hook.method == "GET" and hook.request == nil)
			intercept = hook
		end,
	},
	json = {
		decode = function(body)
			return pages[body]
		end,
		array = function()
			return setmetatable({}, array)
		end,
		encode = function(list)
			assert(getmetatable(list) == array, "empty history must stay a JSON array")
			return list
		end,
	},
}

dofile(arg[2])
dofile(arg[1])

local history = { path = "/api/v9/channels/10/messages" }
local other_history = { path = "/api/v9/channels/11/messages" }

assert(can_hide(target) and not can_hide({}), "any valid message is eligible")
action({ channel_id = "10" })
assert(#deleted == 0 and refreshes == 0, "ignore menu actions without both IDs")
assert(patch_row(target) == nil)
assert(intercept.response(history, { status = 200, body = "mixed" }) == nil)

action(target)
assert(#deleted == 1 and deleted[1][1] == "10" and deleted[1][2] == "20")
assert(refreshes == 1 and not can_hide(target))
assert(patch_row(target).hidden and patch_row(neighbor) == nil and patch_row(other_channel) == nil)
assert(patch_row({}) == nil)

local visible = intercept.response(history, { status = 200, body = "mixed" }).body
assert(#visible == 1 and visible[1] == neighbor_message)
assert(#intercept.response(history, { status = 200, body = "only_hidden" }).body == 0)
assert(intercept.response(history, { status = 200, body = "only_visible" }) == nil)
assert(intercept.response(history, { status = 200, body = "malformed" }) == nil)
assert(intercept.response(history, { status = 200 }) == nil)
assert(intercept.response(history, { status = 403, body = "mixed" }) == nil)
assert(intercept.response(other_history, { status = 200, body = "mixed" }) == nil)

dofile(arg[1])
assert(can_hide(target) and patch_row(target) == nil, "new plugin state shows the message again")
assert(intercept.response(history, { status = 200, body = "mixed" }) == nil)

print("localdelete ok")
