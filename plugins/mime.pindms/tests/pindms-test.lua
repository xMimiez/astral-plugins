local settings = { pin_order = "recent", native_list = true }
local storage = {}
local account = "100"
local inserts = {}
local patcher, gateway_handler, manage_button, menu_action
local opened_channel, last_alert, current_sheet, current_handler
local refresh_count = 0

local stored_channels = {
	{
		key = "00000000000000000000:10",
		value = { id = "10", type = 1, last_message_id = "200", recipients = {}, recipient_ids = { "1" } },
	},
	{
		key = "00000000000000000000:20",
		value = { id = "20", type = 3, name = "Squad", icon = "grp1", last_message_id = "300" },
	},
}

local build = {
	text = function(text) return { kind = "text", text = text } end,
	input = function(_, fields) return { kind = "input", fields = fields } end,
	button = function(label, action) return { kind = "button", label = label, action = action } end,
	buttons = function(entries) return { kind = "buttons", entries = entries } end,
}

astral = {
	InsertNodeType = { View = "view", Text = "text", Image = "image" },
	InsertPosition = { Start = "start", End = "end" },
	Align = { Center = "center" },
	Justify = { Start = "start", Center = "center", End = "end" },
	Event = { Gateway = "gateway" },
	i18n = {
		t = function(key, values)
			if not values then
				return key
			end
			local parts = { key }
			for k, v in pairs(values) do
				parts[#parts + 1] = tostring(k) .. "=" .. tostring(v)
			end
			table.sort(parts)
			return table.concat(parts, ":")
		end,
	},
	settings = {
		option = function(value, label) return { value = value, label = label } end,
		choice = function() end,
		switch = function() end,
		button = function(_, _, fn) manage_button = fn end,
		get = function(key, fallback)
			if settings[key] == nil then
				return fallback
			end
			return settings[key]
		end,
	},
	storage = {
		get = function(key, fallback)
			if storage[key] == nil then
				return fallback
			end
			return storage[key]
		end,
		set = function(key, value) storage[key] = value end,
	},
	discord = {
		me = function() return account end,
		user = function(id) if id == "1" then return { id = "1", global_name = "Alice", avatar = "av1" } end return nil end,
		stored_scan = function(table_name)
			assert(table_name == "channels")
			return stored_channels
		end,
	},
	events = {
		on = function(event, fn)
			assert(event == "gateway")
			gateway_handler = fn
		end,
	},
	ui = {
		build = build,
		alert = function(_, message) last_alert = message end,
		refresh = function() refresh_count = refresh_count + 1 end,
		open_channel = function(id) opened_channel = id end,
		sheet = function(spec, handler)
			current_sheet = spec
			current_handler = handler
			return {
				update = function(_, next_spec) current_sheet = next_spec end,
				close = function() current_sheet = nil end,
			}
		end,
		menu_action = function(label, callback, options)
			menu_action = { label = label, callback = callback, options = options }
		end,
		insert = function(selector, render, on_press)
			local key = selector.id .. (selector.path or "")
			inserts[key] = { selector = selector, render = render, on_press = on_press }
		end,
		patch = function(selector, fn)
			assert(selector.id == "dm.row:" and selector.path == "^")
			patcher = fn
		end,
	},
}

dofile(arg[1])

assert(inserts["dm.row:^^>"].selector.path == "^^>" and inserts["dm.row:^^>"].selector.position == "end")
assert(not inserts["dm.row:^^>"].render())
assert(not patcher({ key = "10" }))

assert(not inserts["dm.row:"])
assert(menu_action and menu_action.options.when({ channel_id = "10" }) == true)
assert(menu_action.options.when({ channel_id = "10", guild_id = "55" }) == false)
menu_action.callback({ channel_id = "10" })
assert(current_sheet.title == "Alice")
current_handler("new_cat")
current_handler("name", "  Close Friends  ")
current_handler("color", "#3498db")
current_handler("save")
assert(not current_sheet)

local cats = storage["categories:100"]
assert(#cats == 1 and cats[1].name == "Close Friends" and cats[1].color == 0x3498db and cats[1].channels[1] == "10")

menu_action.callback({ channel_id = "20" })
current_handler("pin:" .. cats[1].id)
cats = storage["categories:100"]
assert(#cats[1].channels == 2)

local tree = inserts["dm.row:^^>"].render()
assert(tree and #tree.children == 4)
assert(tree.children[2].children[1].action == "open_20")
assert(tree.children[3].children[1].action == "open_10")

inserts["dm.row:^^>"].on_press({}, "open_20")
assert(opened_channel == "20")

assert(patcher({ key = "10" }).hidden == true)
assert(patcher({ key = "20" }).hidden == true)
assert(not patcher({ key = "99" }))

inserts["dm.row:^^>"].on_press({}, "toggle_dm")
assert(patcher({ key = "99" }).hidden == true)
inserts["dm.row:^^>"].on_press({}, "toggle_dm")
assert(not patcher({ key = "99" }))

settings.pin_order = "custom"
tree = inserts["dm.row:^^>"].render()
assert(tree.children[2].children[1].action == "open_10")
assert(tree.children[3].children[1].action == "open_20")
inserts["dm.row:^^>"].on_press({}, "ch_20")
current_handler("up")
tree = inserts["dm.row:^^>"].render()
assert(tree.children[2].children[1].action == "open_20")

inserts["dm.row:^^>"].on_press({}, "toggle_" .. cats[1].id)
tree = inserts["dm.row:^^>"].render()
assert(#tree.children == 2)

account = "200"
assert(not inserts["dm.row:^^>"].render())
assert(not patcher({ key = "10" }))

account = "100"
settings.pin_order = "recent"
inserts["dm.row:^^>"].on_press({}, "toggle_" .. cats[1].id)
gateway_handler({ type = "MESSAGE_CREATE", data = { channel_id = "10", id = "400" } })
tree = inserts["dm.row:^^>"].render()
assert(tree.children[2].children[1].action == "open_10")

manage_button()
assert(current_sheet.title == "MANAGE")
current_handler("new")
current_handler("name", "   ")
current_handler("save")
assert(last_alert == "INVALID_NAME")

print("pindms ok")
