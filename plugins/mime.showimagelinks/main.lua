local t = astral.i18n.t
local HISTORY = "^/api/v%d+/channels/%d+/messages$"

astral.settings.switch("enabled", t("ENABLED"), true, t("ENABLED_SUBTITLE"))

local function image_urls(message)
	if type(message) ~= "table" or type(message.embeds) ~= "table" or #message.embeds == 0 then
		return nil
	end
	local urls = {}
	for _, embed in ipairs(message.embeds) do
		if type(embed) == "table" and (embed.type == "image" or embed.type == "gifv") and type(embed.url) == "string" and embed.url ~= "" then
			urls[#urls + 1] = embed.url
		end
	end
	if #urls == 0 then
		return nil
	end
	local content = type(message.content) == "string" and message.content:match("^%s*(.-)%s*$") or ""
	if content == "" or (#urls == 1 and content == urls[1]) then
		return table.concat(urls, "\n")
	end
	return nil
end

local function apply(message)
	if not astral.settings.get("enabled", true) then
		return
	end
	if type(message) ~= "table" or type(message.id) ~= "string" or type(message.channel_id) ~= "string" then
		return
	end
	local text = image_urls(message)
	if text then
		astral.messages.set_text(message.channel_id, message.id, text)
	end
end

astral.net.intercept({
	method = "GET",
	path = HISTORY,
	response = function(_req, res)
		if type(res) ~= "table" or res.status ~= 200 or type(res.body) ~= "string" then
			return nil
		end
		local messages = astral.json.decode(res.body)
		if type(messages) == "table" then
			for _, message in ipairs(messages) do
				apply(message)
			end
		end
		return nil
	end,
})

astral.events.on(astral.Event.Gateway, function(event)
	if type(event) == "table" and type(event.data) == "table" then
		apply(event.data)
	end
end, { "MESSAGE_CREATE", "MESSAGE_UPDATE" })
