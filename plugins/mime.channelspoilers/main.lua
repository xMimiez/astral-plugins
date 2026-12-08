local t = astral.i18n.t
local HISTORY = "^/api/v%d+/channels/(%d+)/messages$"
local SEEN_KEY = "latest_history_by_channel"
local MAX_MESSAGES = 50

astral.settings.text("channels", t("CHANNELS"), "", { max_length = 4096, subtitle = t("CHANNELS_SUBTITLE") })

local function is_listed(channel)
	for id in astral.settings.get("channels", ""):gmatch("%S+") do
		if id == channel then
			return true
		end
	end
	return false
end

local function newer(id, baseline)
	return #id > #baseline or (#id == #baseline and id > baseline)
end

local function cover_attachment(attachment)
	if type(attachment) ~= "table" or type(attachment.filename) ~= "string" then
		return false
	end
	local mime = attachment.content_type
	if type(mime) ~= "string" or (not mime:match("^image/") and not mime:match("^video/")) then
		return false
	end
	local flags = math.tointeger(tonumber(attachment.flags)) or 0
	if flags & 8 ~= 0 or attachment.filename:sub(1, 8) == "SPOILER_" then
		return false
	end
	attachment.flags = flags | 8
	attachment.filename = "SPOILER_" .. attachment.filename
	return true
end

local function cover_message(message)
	local changed = false
	for _, attachment in ipairs(type(message.attachments) == "table" and message.attachments or {}) do
		changed = cover_attachment(attachment) or changed
	end
	local content = message.content
	if type(content) ~= "string" then
		return changed
	end
	for _, embed in ipairs(type(message.embeds) == "table" and message.embeds or {}) do
		if type(embed) == "table" and (embed.image or embed.thumbnail or embed.video) and type(embed.url) == "string" then
			local first, last = content:find(embed.url, 1, true)
			if first and last and not content:sub(last + 1, last + 1):match("[%w/?&=%%#_%-]") then
				local before = content:sub(1, first - 1)
				local _prefix, markers = before:gsub("||", "")
				if markers % 2 == 0 then
					content = before .. "||" .. embed.url .. "||" .. content:sub(last + 1)
					changed = true
				end
			end
		end
	end
	message.content = content
	return changed
end

astral.net.intercept({
	method = "GET",
	path = HISTORY,
	response = function(request, response)
		local channel = request.path:match(HISTORY)
		if response.status ~= 200 or not channel or not is_listed(channel) then
			return nil
		end
		local url = request.url or ""
		if url:match("[?&]before=") or url:match("[?&]after=") or url:match("[?&]around=") then
			return nil
		end
		local messages = astral.json.decode(response.body or "")
		if type(messages) ~= "table" then
			return nil
		end
		local seen = astral.storage.get(SEEN_KEY, {})
		local baseline = seen[channel] or ""
		local latest = baseline
		local changed = false
		for index = 1, math.min(MAX_MESSAGES, #messages) do
			local message = messages[index]
			local id = type(message) == "table" and message.id
			if type(id) == "string" and id:match("^%d+$") and newer(id, baseline) then
				if newer(id, latest) then
					latest = id
				end
				changed = cover_message(message) or changed
			end
		end
		if latest ~= baseline then
			seen[channel] = latest
			astral.storage.set(SEEN_KEY, seen)
		end
		return changed and { body = astral.json.encode(messages) } or nil
	end,
})
