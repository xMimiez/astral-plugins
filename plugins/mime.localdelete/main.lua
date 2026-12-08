local t = astral.i18n.t
local HISTORY_PATH = "^/api/v%d+/channels/(%d+)/messages$"

local hidden = {}

local function is_hidden(channel_id, message_id)
	local messages = hidden[channel_id]
	return messages ~= nil and messages[message_id] == true
end

astral.settings.notice("about", t("ACTION"), { subtitle = t("ABOUT") })

astral.ui.message_action(t("ACTION"), function(node)
	local channel_id, message_id = node.channel_id, node.message_id
	if not channel_id or not message_id then
		return
	end
	local messages = hidden[channel_id] or {}
	hidden[channel_id] = messages
	messages[message_id] = true
	astral.messages.delete_local(channel_id, message_id)
	astral.ui.refresh()
end, {
	icon = "res://ic_mana_clock",
	danger = true,
	place = "before_delete",
	when = function(node)
		return node.channel_id ~= nil and node.message_id ~= nil and not is_hidden(node.channel_id, node.message_id)
	end,
})

-- Rows can be rebuilt from Discord's cache without a network fetch.
astral.ui.patch("message-row", function(node)
	if is_hidden(node.channel_id, node.message_id) then
		return { hidden = true }
	end
end)

astral.net.intercept({
	method = "GET",
	path = HISTORY_PATH,
	response = function(request, response)
		local messages = hidden[request.path:match(HISTORY_PATH)]
		if not messages or response.status ~= 200 or type(response.body) ~= "string" then
			return nil
		end
		local history = astral.json.decode(response.body)
		if type(history) ~= "table" then
			return nil
		end
		local visible = astral.json.array()
		for _, message in ipairs(history) do
			if type(message) ~= "table" or not messages[message.id] then
				visible[#visible + 1] = message
			end
		end
		if #visible < #history then
			return { body = astral.json.encode(visible) }
		end
	end,
})
