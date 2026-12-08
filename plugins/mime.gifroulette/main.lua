local t = astral.i18n.t

local SETTINGS_PATH = "/users/@me/settings-proto/2"
local FAVORITE_GIFS_FIELD, GIF_ENTRY_FIELD, GIF_URL_FIELD = 2, 1, 1
local FIELDS_PER_BATCH = 128

local function read_varint(bytes, at)
	local value = 0
	for shift = 0, 63, 7 do
		local byte = bytes:byte(at)
		if not byte or (shift == 63 and byte > 1) then
			return nil, at
		end
		at = at + 1
		value = value | ((byte & 0x7F) << shift)
		if byte < 0x80 then
			return value, at
		end
	end
	return nil, at
end

local function bytes_fields(bytes, number, checkpoint)
	local fields = {}
	local at = 1
	while at <= #bytes do
		checkpoint()
		local key
		key, at = read_varint(bytes, at)
		if not key or key < 8 or key > 0xFFFFFFFF then
			return nil
		end
		local wire = key & 7
		if wire == 2 then
			local size
			size, at = read_varint(bytes, at)
			if not size or size < 0 or size > #bytes - at + 1 then
				return nil
			end
			if key >> 3 == number then
				fields[#fields + 1] = bytes:sub(at, at + size - 1)
			end
			at = at + size
		elseif wire == 0 then
			local value
			value, at = read_varint(bytes, at)
			if not value then
				return nil
			end
		elseif wire == 1 or wire == 5 then
			at = at + (wire == 1 and 8 or 4)
			if at > #bytes + 1 then
				return nil
			end
		else
			return nil
		end
	end
	return fields
end

local function valid_url(url)
	return url and #url <= 2000 and url:match("^https?://[^/%?#<>]+") and not url:find("[%s%c<>]")
end

local function normalize_url(url)
	if not valid_url(url) then
		return nil
	end
	local protocol, target = url:match("^https?://images%-ext%-%d+%.discordapp%.net/external/[^/]+/(https?)/([^?]+)")
	if protocol then
		local decoded = protocol
			.. "://"
			.. target:gsub("%%(%x%x)", function(hex)
				return string.char(tonumber(hex, 16))
			end)
		if valid_url(decoded) then
			return decoded
		end
	end
	return url
end

local function favorite_urls(bytes)
	local remaining = FIELDS_PER_BATCH
	local function checkpoint()
		remaining = remaining - 1
		if remaining == 0 then
			-- Yield so large settings blobs stay within astral's per-callback instruction budget.
			astral.sleep(1)
			remaining = FIELDS_PER_BATCH
		end
	end

	local groups = bytes_fields(bytes, FAVORITE_GIFS_FIELD, checkpoint)
	if not groups then
		return nil
	end
	local strong, weak, seen = {}, {}, {}
	for group_index = 1, #groups do
		local entries = bytes_fields(groups[group_index], GIF_ENTRY_FIELD, checkpoint)
		if not entries then
			return nil
		end
		for _, entry in ipairs(entries) do
			local keys = bytes_fields(entry, GIF_URL_FIELD, checkpoint)
			if not keys then
				return nil
			end
			local url = normalize_url(keys[#keys])
			if url and not seen[url] then
				seen[url] = true
				local pool = (url:find("images-ext-", 1, true) or url:find("format=webp", 1, true)) and weak or strong
				pool[#pool + 1] = url
			end
		end
	end
	return #strong > 0 and strong or weak
end

astral.commands.register({
	name = "gifroulette",
	description = t("DESCRIPTION"),
	execute = function(_, context)
		local channel_id = context.channel_id
		astral.async(function()
			local response = astral.await(astral.discord.request, { path = SETTINGS_PATH })
			local settings = response and response.ok and astral.json.decode(response.body or "")
			local encoded = type(settings) == "table" and settings.settings
			local bytes = type(encoded) == "string" and astral.base64.decode(encoded)
			local urls = bytes and favorite_urls(bytes)
			if not urls then
				astral.messages.send_local(channel_id, t("READ_FAILED"))
			elseif #urls == 0 then
				astral.messages.send_local(channel_id, t("EMPTY"))
			else
				astral.discord.request({
					method = "POST",
					path = "/channels/" .. channel_id .. "/messages",
					body = {
						content = urls[math.random(#urls)],
						allowed_mentions = { parse = astral.json.array() },
					},
				}, function(sent)
					if not (sent and sent.ok) then
						astral.messages.send_local(channel_id, t("SEND_FAILED"))
					end
				end)
			end
		end)
	end,
})
