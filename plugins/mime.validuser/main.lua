local t = astral.i18n.t
local HISTORY = "^/api/v%d+/channels/%d+/messages$"
local REDRAWN = "astral_validuser"
local MAX_TRACKED = 200
local FAIL_COOLDOWN = 60

astral.settings.switch("autoResolve", t("AUTO_RESOLVE"), true, t("AUTO_RESOLVE_SUBTITLE"))

local resolved = {}
local pending = {}
local failed_until = {}
local tracked = {}
local tracked_order = {}
local global_retry_at = 0
local in_flight = false
local queue = {}
local queued = {}

local function is_known_user(user, id)
	if type(user) ~= "table" or user.id ~= id then
		return false
	end
	local username = user.username
	return type(username) == "string"
		and username ~= ""
		and username ~= "Unknown User"
		and username ~= "unknownuser"
		and not user.isUnknown
end

local function user_label(user, id)
	if not is_known_user(user, id) then
		return nil
	end
	local name = type(user.global_name) == "string" and user.global_name ~= "" and user.global_name or user.username
	return t("RESULT", { name = name, username = user.username })
end

local function clone_user(user)
	local out = {
		id = user.id,
		username = user.username,
		discriminator = type(user.discriminator) == "string" and user.discriminator or "0",
	}
	if type(user.global_name) == "string" and user.global_name ~= "" then
		out.global_name = user.global_name
	end
	if type(user.avatar) == "string" and user.avatar ~= "" then
		out.avatar = user.avatar
	end
	if type(user.bot) == "boolean" then
		out.bot = user.bot
	end
	return out
end

local function clone_mentions(mentions)
	local out = {}
	if type(mentions) ~= "table" then
		return out
	end
	for _, entry in ipairs(mentions) do
		if type(entry) == "table" and type(entry.id) == "string" then
			out[#out + 1] = entry
		end
	end
	return out
end

local function mention_ids(content)
	local ids = {}
	local seen = {}
	if type(content) ~= "string" or not content:find("<@", 1, true) then
		return ids
	end
	for id in content:gmatch("<@!?(%d+)>") do
		if #id >= 16 and #id <= 22 and not seen[id] then
			seen[id] = true
			ids[#ids + 1] = id
		end
	end
	return ids
end

local function has_known_mention(mentions, id)
	if type(mentions) ~= "table" then
		return false
	end
	for _, entry in ipairs(mentions) do
		if is_known_user(entry, id) then
			return true
		end
	end
	return false
end

local function upsert_mention(mentions, user)
	for i, entry in ipairs(mentions) do
		if type(entry) == "table" and entry.id == user.id then
			if is_known_user(entry, user.id) then
				return false
			end
			mentions[i] = clone_user(user)
			return true
		end
	end
	mentions[#mentions + 1] = clone_user(user)
	return true
end

local function cached_user(id)
	if is_known_user(resolved[id], id) then
		return resolved[id]
	end
	local discord_user = astral.discord.user(id)
	if is_known_user(discord_user, id) then
		resolved[id] = clone_user(discord_user)
		return resolved[id]
	end
	return nil
end

local function remember_message(message, missing_ids)
	if type(message) ~= "table" or type(message.id) ~= "string" or type(message.channel_id) ~= "string" then
		return
	end
	if not tracked[message.id] then
		tracked_order[#tracked_order + 1] = message.id
		if #tracked_order > MAX_TRACKED then
			local oldest = table.remove(tracked_order, 1)
			if oldest then
				tracked[oldest] = nil
			end
		end
	end
	local waiting = {}
	for _, id in ipairs(missing_ids) do
		waiting[id] = true
	end
	tracked[message.id] = {
		channel_id = message.channel_id,
		content = message.content,
		mentions = clone_mentions(message.mentions),
		waiting = waiting,
	}
end

local function redraw_messages_for(user)
	for message_id, entry in pairs(tracked) do
		if entry.waiting[user.id] then
			entry.waiting[user.id] = nil
			if upsert_mention(entry.mentions, user) then
				astral.gateway.dispatch("MESSAGE_UPDATE", {
					id = message_id,
					channel_id = entry.channel_id,
					content = entry.content,
					mentions = clone_mentions(entry.mentions),
					[REDRAWN] = true,
				})
			end
			if next(entry.waiting) == nil then
				tracked[message_id] = nil
			end
		end
	end
end

local function pump_queue()
	if in_flight then
		return
	end
	local now = os.time()
	if now < global_retry_at then
		return
	end
	local id = table.remove(queue, 1)
	if not id then
		return
	end
	queued[id] = nil
	local known = cached_user(id)
	if known then
		local callbacks = pending[id]
		pending[id] = nil
		astral.gateway.dispatch("USER_UPDATE", known)
		redraw_messages_for(known)
		if callbacks then
			for _, cb in ipairs(callbacks) do
				cb(known, nil)
			end
		end
		pump_queue()
		return
	end
	in_flight = true
	astral.discord.request({ method = "GET", path = "/users/" .. id }, function(response)
		in_flight = false
		local body = type(response) == "table" and astral.json.decode(response.body or "") or nil
		local user = nil
		local err = "FAILED"
		if type(response) == "table" and response.status == 429 then
			local wait = type(body) == "table" and tonumber(body.retry_after) or 60
			global_retry_at = os.time() + math.ceil(math.max(wait or 60, 1))
			err = "COOLDOWN"
		elseif type(response) == "table" and response.ok and is_known_user(body, id) then
			user = clone_user(body)
			resolved[id] = user
			failed_until[id] = nil
			err = nil
			astral.gateway.dispatch("USER_UPDATE", user)
			redraw_messages_for(user)
		else
			failed_until[id] = os.time() + FAIL_COOLDOWN
		end
		local callbacks = pending[id]
		pending[id] = nil
		if callbacks then
			for _, cb in ipairs(callbacks) do
				cb(user, err)
			end
		end
		pump_queue()
	end)
end

local function enqueue_resolve(id, on_done)
	local known = cached_user(id)
	if known then
		if on_done then
			on_done(known, nil)
		end
		return true
	end
	local now = os.time()
	if now < global_retry_at then
		if on_done then
			on_done(nil, "COOLDOWN")
		end
		return false
	end
	if not on_done and now < (failed_until[id] or 0) then
		return false
	end
	if on_done then
		pending[id] = pending[id] or {}
		pending[id][#pending[id] + 1] = on_done
	end
	if not queued[id] then
		queued[id] = true
		queue[#queue + 1] = id
	end
	pump_queue()
	return true
end

local function process_message(message, mutate_in_place)
	if not astral.settings.get("autoResolve", true) then
		return false
	end
	if type(message) ~= "table" or message[REDRAWN] then
		return false
	end
	local ids = mention_ids(message.content)
	if #ids == 0 then
		return false
	end
	local mentions = clone_mentions(message.mentions)
	local changed = false
	local missing = {}
	for _, id in ipairs(ids) do
		if not has_known_mention(mentions, id) then
			local known = cached_user(id)
			if known then
				changed = upsert_mention(mentions, known) or changed
			else
				missing[#missing + 1] = id
			end
		end
	end
	if changed and mutate_in_place then
		message.mentions = mentions
	elseif changed and type(message.id) == "string" and type(message.channel_id) == "string" then
		astral.gateway.dispatch("MESSAGE_UPDATE", {
			id = message.id,
			channel_id = message.channel_id,
			content = message.content,
			mentions = mentions,
			[REDRAWN] = true,
		})
	end
	if #missing > 0 then
		message.mentions = mentions
		remember_message(message, missing)
		for _, id in ipairs(missing) do
			enqueue_resolve(id)
		end
	end
	return changed
end

astral.net.intercept({
	method = "GET",
	path = HISTORY,
	response = function(_request, response)
		if type(response) ~= "table" or response.status ~= 200 or type(response.body) ~= "string" then
			return nil
		end
		local messages = astral.json.decode(response.body)
		if type(messages) ~= "table" then
			return nil
		end
		local changed = false
		for _, message in ipairs(messages) do
			changed = process_message(message, true) or changed
		end
		if changed then
			return { body = astral.json.encode(messages) }
		end
		return nil
	end,
})

astral.events.on(astral.Event.Gateway, function(event)
	if type(event) ~= "table" or type(event.data) ~= "table" then
		return
	end
	process_message(event.data, false)
end, { "MESSAGE_CREATE", "MESSAGE_UPDATE" })

astral.commands.register({
	name = "resolveuser",
	description = t("DESCRIPTION"),
	options = {
		{ name = "id", description = t("OPTION"), type = astral.OptionType.String, required = true },
	},
	execute = function(args, context)
		local id = type(args.id) == "string" and args.id:match("^%s*(%d+)%s*$")
		if not id or #id < 16 or #id > 22 then
			return t("INVALID")
		end
		local known = cached_user(id)
		if known then
			astral.gateway.dispatch("USER_UPDATE", known)
			redraw_messages_for(known)
			return user_label(known, id)
		elseif os.time() < global_retry_at then
			return t("COOLDOWN")
		elseif pending[id] then
			return t("BUSY")
		end
		enqueue_resolve(id, function(user, err)
			local text = user and user_label(user, id) or t(err or "FAILED")
			astral.messages.send_local(context.channel_id, text)
		end)
	end,
})
