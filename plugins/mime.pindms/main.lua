local t = astral.i18n.t
local ui = astral.ui
local build = ui.build
local node_type = astral.InsertNodeType

local DIRECT_MESSAGES_PREFIX = "00000000000000000000:"
local SCAN_LIMIT = 200
local DEFAULT_COLOR = 0x99aab5
local SWATCHES = {
	0x1abc9c, 0x2ecc71, 0x3498db, 0x9b59b6, 0xe91e63,
	0xf1c40f, 0xe67e22, 0xe74c3c, 0x95a5a6, 0x607d8b,
	0x11806a, 0x1f8b4c, 0x206694, 0x71368a, 0xad1457,
	0xc27c0e, 0xa84300, 0x992d22, 0x979c9f, 0x546e7a,
}
local SWATCH_ROW_SIZE = 5
local MAX_NAME_LENGTH = 64
local ICON_PIN = "res://ic_mana_pin"
local ICON_MORE = "res://ic_mana_more_horizontal"
local ICON_DOWN = "res://ic_mana_chevron_small_down"
local ICON_RIGHT = "res://ic_mana_chevron_small_right"

local dm_channels = {}
local observed_labels = {}
local serial = 0

astral.settings.choice("pin_order", t("ORDER"), {
	astral.settings.option("recent", t("ORDER_RECENT")),
	astral.settings.option("custom", t("ORDER_CUSTOM")),
}, "recent")
astral.settings.switch("native_list", t("NATIVE_LIST"), true, { subtitle = t("NATIVE_LIST_SUBTITLE") })

local function storage_key(account)
	return "categories:" .. account
end

local function collapsed_key(account)
	return "dm_collapsed:" .. account
end

local function is_custom_order()
	return astral.settings.get("pin_order", "recent") == "custom"
end

local function native_list_enabled()
	return astral.settings.get("native_list", true) ~= false
end

local function pad_snowflake(id)
	local text = tostring(id or "")
	if #text >= 20 then
		return text
	end
	return string.rep("0", 20 - #text) .. text
end

local function format_hex(color)
	return string.format("#%06x", color)
end

local function parse_hex(value)
	if type(value) ~= "string" then
		return nil
	end
	local digits = value:match("^%s*#?([0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F])%s*$")
	return digits and tonumber(digits, 16) or nil
end

local function clone_category(category)
	local channels = {}
	for index, id in ipairs(category.channels or {}) do
		channels[index] = tostring(id)
	end
	return {
		id = tostring(category.id),
		name = tostring(category.name or ""),
		color = tonumber(category.color) or DEFAULT_COLOR,
		collapsed = category.collapsed == true,
		channels = channels,
	}
end

local function get_categories(account)
	if not account then
		return {}
	end
	local stored = astral.storage.get(storage_key(account), {})
	local list = {}
	if type(stored) == "table" then
		for _, category in ipairs(stored) do
			if type(category) == "table" and category.id then
				list[#list + 1] = clone_category(category)
			end
		end
	end
	return list
end

local function set_categories(account, list)
	astral.storage.set(storage_key(account), list)
	ui.refresh()
end

local function is_dm_section_collapsed(account)
	return account ~= nil and astral.storage.get(collapsed_key(account), false) == true
end

local function toggle_dm_section(account)
	if not account then
		return
	end
	astral.storage.set(collapsed_key(account), not is_dm_section_collapsed(account))
	ui.refresh()
end

local function move_item(items, index, direction)
	local target = index + direction
	if (direction ~= -1 and direction ~= 1) or index < 1 or target < 1 or target > #items then
		return items
	end
	local copy = {}
	for i, item in ipairs(items) do
		copy[i] = item
	end
	copy[index], copy[target] = copy[target], copy[index]
	return copy
end

local function find_category(list, category_id)
	for index, category in ipairs(list) do
		if category.id == category_id then
			return index, category
		end
	end
	return nil, nil
end

local function find_channel_category(list, channel_id)
	for _, category in ipairs(list) do
		for index, id in ipairs(category.channels) do
			if id == channel_id then
				return category, index
			end
		end
	end
	return nil, nil
end

local function remove_channel_from(channels, channel_id)
	local kept = {}
	for _, id in ipairs(channels) do
		if id ~= channel_id then
			kept[#kept + 1] = id
		end
	end
	return kept
end

local function save_category(account, category_id, name, color, initial_channel_id)
	local trimmed = type(name) == "string" and name:match("^%s*(.-)%s*$") or ""
	if trimmed == "" then
		return nil, t("INVALID_NAME")
	end
	if #trimmed > MAX_NAME_LENGTH then
		trimmed = trimmed:sub(1, MAX_NAME_LENGTH)
	end
	if type(color) ~= "number" or color < 0 or color > 0xffffff or color % 1 ~= 0 then
		return nil, t("INVALID_COLOR")
	end
	local list = get_categories(account)
	if category_id then
		local index = find_category(list, category_id)
		if not index then
			return nil, t("MISSING_CATEGORY")
		end
		list[index].name = trimmed
		list[index].color = color
		set_categories(account, list)
		return category_id, nil
	end
	serial = serial + 1
	local id = "pin-" .. tostring(serial) .. "-" .. tostring(#list + 1)
	for _, category in ipairs(list) do
		category.channels = remove_channel_from(category.channels, initial_channel_id)
	end
	list[#list + 1] = {
		id = id,
		name = trimmed,
		color = color,
		collapsed = false,
		channels = initial_channel_id and { initial_channel_id } or {},
	}
	set_categories(account, list)
	return id, nil
end

local function remove_category(account, category_id)
	local list = get_categories(account)
	local kept = {}
	for _, category in ipairs(list) do
		if category.id ~= category_id then
			kept[#kept + 1] = category
		end
	end
	set_categories(account, kept)
end

local function toggle_category(account, category_id)
	local list = get_categories(account)
	local _, category = find_category(list, category_id)
	if category then
		category.collapsed = not category.collapsed
		set_categories(account, list)
	end
end

local function pin_channel(account, channel_id, category_id)
	local list = get_categories(account)
	if not find_category(list, category_id) then
		return
	end
	for _, category in ipairs(list) do
		category.channels = remove_channel_from(category.channels, channel_id)
		if category.id == category_id then
			category.channels[#category.channels + 1] = channel_id
		end
	end
	set_categories(account, list)
end

local function unpin_channel(account, channel_id)
	local list = get_categories(account)
	for _, category in ipairs(list) do
		category.channels = remove_channel_from(category.channels, channel_id)
	end
	set_categories(account, list)
end

local function move_category(account, category_id, direction)
	local list = get_categories(account)
	local index = find_category(list, category_id)
	if index then
		set_categories(account, move_item(list, index, direction))
	end
end

local function move_channel(account, channel_id, direction)
	local list = get_categories(account)
	local category, index = find_channel_category(list, channel_id)
	if category and index then
		category.channels = move_item(category.channels, index, direction)
		set_categories(account, list)
	end
end

local function track_channel(channel)
	if type(channel) ~= "table" or not channel.id then
		return
	end
	local channel_type = tonumber(channel.type)
	if channel_type ~= 1 and channel_type ~= 3 then
		return
	end
	local id = tostring(channel.id)
	local recipients, seen_recipients = {}, {}
	local function add_recipient(entry)
		if type(entry) == "table" and entry.id then
			local uid = tostring(entry.id)
			if not seen_recipients[uid] then
				seen_recipients[uid] = true
				recipients[#recipients + 1] = {
					id = uid,
					username = entry.username,
					global_name = entry.global_name or entry.globalName,
					avatar = entry.avatar,
				}
			end
		elseif type(entry) == "string" or type(entry) == "number" then
			local uid = tostring(entry)
			if not seen_recipients[uid] then
				seen_recipients[uid] = true
				recipients[#recipients + 1] = { id = uid }
			end
		end
	end
	for _, entry in ipairs(channel.recipients or {}) do
		add_recipient(entry)
	end
	for _, entry in ipairs(channel.rawRecipients or {}) do
		add_recipient(entry)
	end
	for _, entry in ipairs(channel.recipient_ids or {}) do
		add_recipient(entry)
	end
	local existing = dm_channels[id]
	dm_channels[id] = {
		id = id,
		type = channel_type,
		name = channel.name and channel.name ~= "" and tostring(channel.name) or (existing and existing.name) or nil,
		icon = channel.icon or (existing and existing.icon) or nil,
		recipients = #recipients > 0 and recipients or (existing and existing.recipients) or {},
		last_message_id = channel.last_message_id or (existing and existing.last_message_id) or id,
	}
end

local function seed_channels()
	local rows = astral.discord.stored_scan("channels", DIRECT_MESSAGES_PREFIX, SCAN_LIMIT)
	if type(rows) ~= "table" then
		return
	end
	for _, row in ipairs(rows) do
		if type(row) == "table" then
			track_channel(row.value)
		end
	end
end

local function clean_row_label(label)
	if type(label) ~= "string" or label == "" then
		return nil
	end
	local stripped = label:gsub("%s*%([^()]*message%)%s*$", "")
	stripped = stripped:match("^%s*(.-)%s*$")
	return stripped ~= "" and stripped or label
end

local function channel_title(channel_id)
	local channel = dm_channels[channel_id]
	if channel then
		if channel.name and channel.name ~= "" then
			return channel.name
		end
		if #channel.recipients > 0 then
			local names = {}
			for _, recipient in ipairs(channel.recipients) do
				local user = astral.discord.user and astral.discord.user(recipient.id)
				local name = (user and (user.global_name or user.username))
					or recipient.global_name
					or recipient.username
					or t("UNKNOWN_USER")
				names[#names + 1] = name
			end
			return table.concat(names, ", ")
		end
	end
	return observed_labels[channel_id] or t("DIRECT_MESSAGE")
end

local function channel_avatar(channel_id)
	local channel = dm_channels[channel_id]
	if not channel then
		return nil
	end
	if channel.type == 3 and channel.icon then
		return "https://cdn.discordapp.com/channel-icons/" .. channel_id .. "/" .. channel.icon .. ".png?size=64"
	end
	local first = channel.recipients[1]
	if first then
		local user = astral.discord.user and astral.discord.user(first.id)
		local avatar = (user and user.avatar) or first.avatar
		if avatar then
			return "https://cdn.discordapp.com/avatars/" .. first.id .. "/" .. avatar .. ".png?size=64"
		end
	end
	return nil
end

local function sort_key(channel_id)
	local channel = dm_channels[channel_id]
	return pad_snowflake((channel and channel.last_message_id) or channel_id)
end

local function ordered_channels(category)
	local list = {}
	for index, id in ipairs(category.channels) do
		list[index] = id
	end
	if is_custom_order() then
		return list
	end
	table.sort(list, function(left, right)
		local left_key = sort_key(left)
		local right_key = sort_key(right)
		if left_key ~= right_key then
			return left_key > right_key
		end
		return left > right
	end)
	return list
end

local function recent_channel_ids()
	local ids, seen = {}, {}
	for id in pairs(dm_channels) do
		ids[#ids + 1] = id
		seen[id] = true
	end
	for id in pairs(observed_labels) do
		if not seen[id] then
			ids[#ids + 1] = id
		end
	end
	table.sort(ids, function(left, right)
		local left_key = sort_key(left)
		local right_key = sort_key(right)
		if left_key ~= right_key then
			return left_key > right_key
		end
		return left > right
	end)
	return ids
end

local function require_account(owner)
	local current = astral.discord.me()
	if not current then
		ui.alert(t("TITLE"), t("SIGN_IN"))
		return nil
	end
	if owner and current ~= owner then
		ui.alert(t("TITLE"), t("ACCOUNT_CHANGED"))
		return nil
	end
	return current
end

local open_editor, open_category_actions, open_channel_actions, open_dm_picker, open_manager

open_editor = function(category_id, initial_channel_id)
	local owner = require_account()
	if not owner then
		return
	end
	local categories = get_categories(owner)
	local existing
	if category_id then
		local _, found = find_category(categories, category_id)
		existing = found
	end
	if category_id and not existing then
		ui.alert(t("TITLE"), t("MISSING_CATEGORY"))
		return
	end
	local draft_name = existing and existing.name or t("DEFAULT_CATEGORY", { index = #categories + 1 })
	local draft_color = format_hex(existing and existing.color or DEFAULT_COLOR)
	local swatch_revision = 0

	local function spec()
		local items = {
			build.text(t("SAVED_VALUE", { field = t("NAME"), value = draft_name })),
			build.input(nil, {
				key = "name",
				value = draft_name,
				placeholder = t("NAME"),
				change_action = "name",
			}),
			build.text(t("SAVED_VALUE", { field = t("COLOR"), value = draft_color })),
			build.input(nil, {
				key = "color:" .. tostring(swatch_revision),
				value = draft_color,
				placeholder = draft_color,
				change_action = "color",
			}),
			build.text(t("SWATCHES")),
		}
		for start_index = 1, #SWATCHES, SWATCH_ROW_SIZE do
			local row = {}
			for offset = 0, SWATCH_ROW_SIZE - 1 do
				local swatch = SWATCHES[start_index + offset]
				if swatch then
					local hex = format_hex(swatch)
					row[#row + 1] = { label = hex, action = "swatch:" .. hex }
				end
			end
			items[#items + 1] = build.buttons(row)
		end
		local footer = { { label = t("SAVE"), action = "save" } }
		if category_id then
			footer[#footer + 1] = { label = t("DELETE_CATEGORY"), action = "delete" }
		end
		items[#items + 1] = build.buttons(footer)
		return {
			title = category_id and t("EDIT_CATEGORY") or t("NEW_CATEGORY"),
			items = items,
			expanded = true,
		}
	end

	local sheet
	sheet = ui.sheet(spec(), function(action, value)
		if action == "name" then
			draft_name = tostring(value or "")
			return
		end
		if action == "color" then
			draft_color = tostring(value or "")
			return
		end
		local swatch = type(action) == "string" and action:match("^swatch:(#[0-9a-fA-F]+)$")
		if swatch then
			draft_color = swatch
			swatch_revision = swatch_revision + 1
			sheet:update(spec())
			return
		end
		if action == "save" then
			if not require_account(owner) then
				return
			end
			local parsed = parse_hex(draft_color)
			if not parsed then
				ui.alert(t("TITLE"), t("INVALID_COLOR"))
				return
			end
			local _, err = save_category(owner, category_id, draft_name, parsed, initial_channel_id)
			if err then
				ui.alert(t("TITLE"), err)
				return
			end
			sheet:close()
			return
		end
		if action == "delete" and category_id then
			if not require_account(owner) then
				return
			end
			remove_category(owner, category_id)
			sheet:close()
		end
	end)
end

open_category_actions = function(category_id)
	local owner = require_account()
	if not owner then
		return
	end
	local function spec()
		local list = get_categories(owner)
		local index, category = find_category(list, category_id)
		if not category then
			return { title = t("MISSING_CATEGORY"), items = { build.text(t("MISSING_CATEGORY")) } }
		end
		local items = {
			build.button(t("EDIT_CATEGORY"), "edit"),
			build.button(category.collapsed and t("EXPAND_CATEGORY") or t("COLLAPSE_CATEGORY"), "collapse"),
			build.buttons({
				{ label = t("MOVE_UP"), action = "up", disabled = index == 1 },
				{ label = t("MOVE_DOWN"), action = "down", disabled = index == #list },
			}),
			build.button(t("DELETE_CATEGORY"), "delete"),
		}
		return { title = category.name, items = items, expanded = true }
	end

	local sheet
	sheet = ui.sheet(spec(), function(action)
		if not require_account(owner) then
			return
		end
		if action == "edit" then
			sheet:close()
			open_editor(category_id)
		elseif action == "collapse" then
			toggle_category(owner, category_id)
			sheet:update(spec())
		elseif action == "up" then
			move_category(owner, category_id, -1)
			sheet:update(spec())
		elseif action == "down" then
			move_category(owner, category_id, 1)
			sheet:update(spec())
		elseif action == "delete" then
			remove_category(owner, category_id)
			sheet:close()
		end
	end)
end

open_channel_actions = function(channel_id)
	local owner = require_account()
	if not owner then
		return
	end
	local function spec()
		local list = get_categories(owner)
		local current_cat, index = find_channel_category(list, channel_id)
		local items = {}
		if current_cat then
			items[#items + 1] = build.button(t("UNPIN_DM"), "unpin")
			items[#items + 1] = build.button(t("EDIT_NAMED", { name = current_cat.name }), "edit_cat")
			if is_custom_order() then
				items[#items + 1] = build.buttons({
					{ label = t("MOVE_UP"), action = "up", disabled = index <= 1 },
					{ label = t("MOVE_DOWN"), action = "down", disabled = index >= #current_cat.channels },
				})
			end
		end
		for _, category in ipairs(list) do
			if not current_cat or category.id ~= current_cat.id then
				items[#items + 1] = build.button(t("PIN_IN", { name = category.name }), "pin:" .. category.id)
			end
		end
		items[#items + 1] = build.button(t("NEW_CATEGORY"), "new_cat")
		return { title = channel_title(channel_id), items = items, expanded = true }
	end

	local sheet
	sheet = ui.sheet(spec(), function(action)
		if not require_account(owner) then
			return
		end
		local list = get_categories(owner)
		local current_cat = find_channel_category(list, channel_id)
		if action == "unpin" then
			unpin_channel(owner, channel_id)
			sheet:close()
		elseif action == "edit_cat" and current_cat then
			sheet:close()
			open_editor(current_cat.id)
		elseif action == "up" then
			move_channel(owner, channel_id, -1)
			sheet:update(spec())
		elseif action == "down" then
			move_channel(owner, channel_id, 1)
			sheet:update(spec())
		elseif action == "new_cat" then
			sheet:close()
			open_editor(nil, channel_id)
		else
			local target = type(action) == "string" and action:match("^pin:(.+)$")
			if target then
				pin_channel(owner, channel_id, target)
				sheet:close()
			end
		end
	end)
end

open_dm_picker = function()
	local owner = require_account()
	if not owner then
		return
	end
	seed_channels()
	local ids = recent_channel_ids()
	local items = {}
	if #ids == 0 then
		items[1] = build.text(t("NO_DMS"))
	else
		local limit = math.min(#ids, 30)
		for i = 1, limit do
			local id = ids[i]
			items[#items + 1] = build.button(channel_title(id), "pick:" .. id)
		end
	end
	local sheet
	sheet = ui.sheet({ title = t("PIN_A_DM"), items = items, expanded = true }, function(action)
		local id = type(action) == "string" and action:match("^pick:(.+)$")
		if id then
			sheet:close()
			open_channel_actions(id)
		end
	end)
end

open_manager = function()
	local owner = require_account()
	if not owner then
		return
	end
	local list = get_categories(owner)
	local items = {}
	if #list == 0 then
		items[#items + 1] = build.text(t("NO_CATEGORIES"))
	else
		for _, category in ipairs(list) do
			local label = category.name .. " (" .. tostring(#category.channels) .. ")"
			items[#items + 1] = build.button(label, "cat:" .. category.id)
		end
	end
	items[#items + 1] = build.buttons({
		{ label = t("NEW_CATEGORY"), action = "new" },
		{ label = t("PIN_A_DM"), action = "pin_dm" },
	})
	local sheet
	sheet = ui.sheet({ title = t("MANAGE"), items = items, expanded = true }, function(action)
		if action == "new" then
			sheet:close()
			open_editor()
		elseif action == "pin_dm" then
			sheet:close()
			open_dm_picker()
		else
			local id = type(action) == "string" and action:match("^cat:(.+)$")
			if id then
				sheet:close()
				open_category_actions(id)
			end
		end
	end)
end

astral.settings.button("manage", t("MANAGE"), open_manager)

local function build_inbox()
	if not native_list_enabled() then
		return nil
	end
	local account = astral.discord.me()
	if not account then
		return nil
	end
	local categories = get_categories(account)
	if #categories == 0 then
		return nil
	end
	if next(dm_channels) == nil then
		seed_channels()
	end
	local children = {}
	for _, category in ipairs(categories) do
		local hex = format_hex(category.color)
		children[#children + 1] = {
			type = node_type.View,
			row = true,
			align = astral.Align.Center,
			justify = astral.Justify.Start,
			fill = true,
			padding = { 6, 12, 4, 12 },
			children = {
				{
					type = node_type.View,
					row = true,
					align = astral.Align.Center,
					fill = true,
					action = "toggle_" .. category.id,
					label = category.name,
					children = {
						{
							type = node_type.Image,
							icon = category.collapsed and ICON_RIGHT or ICON_DOWN,
							width = 14,
							height = 14,
							color = hex,
							margin = { 0, 6, 0, 0 },
						},
						{
							type = node_type.Text,
							text = category.name,
							color = hex,
							size = 12,
							bold = true,
						},
					},
				},
				{
					type = node_type.Image,
					icon = ICON_MORE,
					width = 18,
					height = 18,
					color = hex,
					action = "cat_" .. category.id,
					label = t("EDIT_NAMED", { name = category.name }),
				},
			},
		}
		if not category.collapsed then
			for _channel_index, channel_id in ipairs(ordered_channels(category)) do
				local avatar = channel_avatar(channel_id)
				local title = channel_title(channel_id)
				local left_children = {}
				if avatar then
					left_children[#left_children + 1] = {
						type = node_type.Image,
						icon = avatar,
						width = 34,
						height = 34,
						radius = 17,
						cover = true,
						margin = { 0, 12, 0, 0 },
					}
				end
				left_children[#left_children + 1] = {
					type = node_type.Text,
					text = title,
					color = "text",
					size = 15,
				}
				children[#children + 1] = {
					type = node_type.View,
					row = true,
					align = astral.Align.Center,
					justify = astral.Justify.Start,
					fill = true,
					padding = { 6, 12, 6, 16 },
					children = {
						{
							type = node_type.View,
							row = true,
							align = astral.Align.Center,
							fill = true,
							action = "open_" .. channel_id,
							label = title,
							children = left_children,
						},
						{
							type = node_type.Image,
							icon = ICON_MORE,
							width = 16,
							height = 16,
							color = "text",
							action = "ch_" .. channel_id,
							label = t("TITLE"),
						},
					},
				}
			end
		end
	end
	local dm_collapsed = is_dm_section_collapsed(account)
	children[#children + 1] = {
		type = node_type.View,
		row = true,
		align = astral.Align.Center,
		justify = astral.Justify.Start,
		fill = true,
		padding = { 8, 12, 4, 12 },
		children = {
			{
				type = node_type.View,
				row = true,
				align = astral.Align.Center,
				fill = true,
				action = "toggle_dm",
				label = t("DIRECT_MESSAGES"),
				children = {
					{
						type = node_type.Image,
						icon = dm_collapsed and ICON_RIGHT or ICON_DOWN,
						width = 14,
						height = 14,
						color = "text",
						margin = { 0, 6, 0, 0 },
					},
					{
						type = node_type.Text,
						text = t("DIRECT_MESSAGES"),
						color = "text",
						size = 12,
						bold = true,
					},
				},
			},
		},
	}
	return {
		type = node_type.View,
		fill = true,
		children = children,
	}
end

local function on_inbox_press(_, action)
	local account = astral.discord.me()
	if not account or type(action) ~= "string" then
		return
	end
	if action == "toggle_dm" then
		toggle_dm_section(account)
		return
	end
	local toggle_id = action:match("^toggle_(.+)$")
	if toggle_id then
		toggle_category(account, toggle_id)
		return
	end
	local cat_id = action:match("^cat_(.+)$")
	if cat_id then
		open_category_actions(cat_id)
		return
	end
	local open_id = action:match("^open_(.+)$")
	if open_id then
		ui.open_channel(open_id)
		return
	end
	local ch_id = action:match("^ch_(.+)$")
	if ch_id then
		open_channel_actions(ch_id)
	end
end

ui.insert({ id = "dm.row:", path = "^^>", position = astral.InsertPosition.End }, build_inbox, on_inbox_press)

ui.menu_action(t("TITLE"), function(menu)
	if menu and menu.channel_id then
		open_channel_actions(tostring(menu.channel_id))
	end
end, {
	icon = ICON_PIN,
	when = function(menu)
		return menu ~= nil and menu.channel_id ~= nil and menu.guild_id == nil
	end,
})

ui.patch({ id = "dm.row:", path = "^" }, function(node)
	local channel_id = node.key
	if channel_id and channel_id ~= "" then
		local label = clean_row_label(node.label)
		if label then
			observed_labels[channel_id] = label
		end
	end
	if not native_list_enabled() then
		return nil
	end
	local account = astral.discord.me()
	if not account or not channel_id or channel_id == "" then
		return nil
	end
	local categories = get_categories(account)
	if #categories == 0 then
		return nil
	end
	if find_channel_category(categories, channel_id) or is_dm_section_collapsed(account) then
		return { hidden = true }
	end
	return nil
end)

astral.events.on(astral.Event.Gateway, function(event)
	local data = event and event.data
	if type(data) ~= "table" then
		return
	end
	if event.type == "READY" then
		dm_channels = {}
		for _, channel in ipairs(data.private_channels or {}) do
			track_channel(channel)
		end
		ui.refresh()
	elseif event.type == "CHANNEL_CREATE" or event.type == "CHANNEL_UPDATE" then
		track_channel(data)
		ui.refresh()
	elseif event.type == "CHANNEL_DELETE" and data.id then
		dm_channels[tostring(data.id)] = nil
		ui.refresh()
	elseif event.type == "MESSAGE_CREATE" and data.channel_id and data.id then
		local channel = dm_channels[tostring(data.channel_id)]
		if channel then
			channel.last_message_id = tostring(data.id)
			if not is_custom_order() then
				ui.refresh()
			end
		end
	end
end)

seed_channels()
