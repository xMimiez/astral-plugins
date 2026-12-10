-- NitroSniper for Astral — Lua port of the Snow plugin (MIT, original by neoarz).
-- Queue gift codes from new messages, redeem them through the Discord API,
-- and report each attempt to an optional webhook with a claim-time field.
-- Astral is headless: hCaptcha challenges are reported as failures.

-- Lua patterns have no alternation; cover both host shapes separately.
local GIFT_LINK = "discord%.gift/(%w+)"
local GIFT_HOST = "discordapp%.com/gifts/(%w+)"
local GIFT_HOST2 = "discord%.com/gifts/(%w+)"
local SUCCESS_COLOR, FAILURE_COLOR = 4437377, 15746887

local started_at = os.time()
local seen, queue = {}, {}
local claiming = false
local stats = { queued = 0, claimed = 0, failed = 0, last_result = "Waiting for new gift links" }

astral.settings.switch("enabled", "Enabled", true, "Snipe gift links from new messages")
astral.settings.switch("ignoreOwnGiftLinks", "Ignore my gift links", false, "Do not redeem links you send")
astral.settings.text("webhookUrl", "Result webhook", "", { placeholder = "https://discord.com/api/webhooks/..." })

local function valid_code(code)
	return type(code) == "string" and #code >= 16 and #code <= 24 and code:match("^%w+$")
end

local function gift_codes(content)
	local found = {}
	local function add(code)
		if valid_code(code) and not found[code] then
			found[#found + 1] = code
		end
	end
	for code in content:gmatch(GIFT_LINK) do add(code) end
	for code in content:gmatch(GIFT_HOST) do add(code) end
	for code in content:gmatch(GIFT_HOST2) do add(code) end
	return found
end

local function message_timestamp(data)
	local ts = data.timestamp
	if type(ts) == "string" then
		local y, mo, d, h, mi, s = ts:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)T(%d%d):(%d%d):(%d%d)")
		if y then
			return os.time({ year = y, month = mo, day = d, hour = h, min = mi, sec = s, isdst = false })
		end
		return 0
	end
	return 0
end

local function message_link(guild_id, channel_id, message_id)
	local guild = (guild_id and guild_id ~= "") and guild_id or "@me"
	return string.format("https://discord.com/channels/%s/%s/%s", guild, channel_id or "", message_id or "")
end

local function webhook_embed(result, item, gift_type, elapsed_ms)
	local ok = result == "claimed"
	local fields = {
		{ name = "Claim time", value = string.format("%dms", elapsed_ms) },
	}
	if gift_type and gift_type ~= "" then
		fields[#fields + 1] = { name = "Gift type", value = gift_type }
	end
	if item.author_id then
		fields[#fields + 1] = {
			name = "Sent by",
			value = string.format("[%s](https://discord.com/users/%s)", item.author_name or item.author_id, item.author_id),
		}
	end
	if item.channel_id and item.message_id then
		fields[#fields + 1] = {
			name = "Message",
			value = message_link(item.guild_id, item.channel_id, item.message_id),
		}
	end
	return {
		username = "NitroSniper",
		allowed_mentions = { parse = astral.json.array() },
		embeds = {
			{
				title = ok and "Yay! Claimed a Nitro!" or "Failed to claim nitro",
				color = ok and SUCCESS_COLOR or FAILURE_COLOR,
				fields = fields,
				timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
				footer = { name = "NitroSniper" },
			},
		},
	}
end

local function send_webhook(result, item, gift_type, elapsed_ms)
	local url = astral.settings.get("webhookUrl", "")
	if type(url) ~= "string" or url == "" then
		return
	end
	local payload = astral.json.encode(webhook_embed(result, item, gift_type, elapsed_ms))
	astral.net.request({ url = url, method = "POST", headers = { ["Content-Type"] = "application/json" }, body = payload, timeout_ms = 10000 }, function(response)
		if not (response and response.ok) then
			stats.last_result = "Webhook delivery failed"
		end
	end)
end

local function redeem_sync(code, channel_id, attempt)
	local response = astral.await(astral.discord.request, {
		method = "POST",
		path = "/entitlements/gift-codes/" .. code .. "/redeem",
		body = channel_id and { channel_id = channel_id } or {},
	})
	if type(response) ~= "table" then
		return false, "no response"
	end
	if response.ok then
		return true, nil
	end
	local status = response.status or 0
	local body = type(response.body) == "string" and astral.json.decode(response.body) or {}
	if type(body) ~= "table" then
		body = {}
	end
	if body.captcha_required or body.captcha_sitekey then
		return false, "captcha required"
	end
	if status == 429 then
		local retry_after = tonumber(body.retry_after) or 5
		return "retry", math.min(retry_after, 120)
	end
	local err_code = body.code
	local reason = (type(err_code) == "number" and ("error " .. err_code))
		or (type(err_code) == "table" and type(err_code[1]) == "string" and err_code[1])
		or ("HTTP " .. status)
	return false, reason
end

local function resolve_gift_type_sync(code)
	local response = astral.await(astral.discord.request, {
		path = "/entitlements/gift-codes/" .. code .. "?with_application=false&with_subscription_plan=true",
	})
	if not (response and response.ok and type(response.body) == "string") then
		return nil
	end
	local body = astral.json.decode(response.body)
	if type(body) ~= "table" then
		return nil
	end
	local plan, listing = body.subscription_plan, body.store_listing
	return (plan and plan.name) or (listing and listing.sku and listing.sku.name) or nil
end

local function drain()
	if claiming then
		return
	end
	claiming = true
	astral.async(function()
		while #queue > 0 do
			local item = table.remove(queue, 1)
			local claim_start = os.clock()
			local ok, outcome = false, nil
			for attempt = 1, 3 do
				local result, detail = redeem_sync(item.code, item.channel_id, attempt)
				if result == true then
					ok = true
					break
				end
				if result == "retry" then
					outcome = "rate limited"
					astral.sleep(math.min(detail or 5, 120))
				else
					outcome = detail or "unknown error"
					break
				end
			end
			local elapsed_ms = math.floor((os.clock() - claim_start) * 1000)
			if ok then
				stats.claimed = stats.claimed + 1
				stats.last_result = "Claimed " .. item.code
			else
				stats.failed = stats.failed + 1
				stats.last_result = "Failed " .. item.code .. ": " .. (outcome or "unknown")
			end
			local gift_type
			if ok and astral.settings.get("webhookUrl", "") ~= "" then
				gift_type = resolve_gift_type_sync(item.code)
			end
			send_webhook(ok and "claimed" or "failed", item, gift_type, elapsed_ms)
		end
		claiming = false
	end)
end

astral.events.on(astral.Event.Gateway, function(event)
	if not astral.settings.get("enabled", true) then
		return
	end
	if type(event) ~= "table" or event.type ~= "MESSAGE_CREATE" or type(event.data) ~= "table" then
		return
	end
	local data = event.data
	if type(data.content) ~= "string" or data.content == "" then
		return
	end
	if message_timestamp(data) < started_at then
		return
	end
	if astral.settings.get("ignoreOwnGiftLinks", false) then
		local me = astral.discord.me()
		local me_id = type(me) == "table" and me.id or nil
		if me_id and data.author and data.author.id == me_id then
			return
		end
	end
	local author = data.author or {}
	for _, code in ipairs(gift_codes(data.content)) do
		if not seen[code] then
			seen[code] = true
			if #queue >= 100 then
				stats.last_result = "Queue full; skipped gift"
			else
				queue[#queue + 1] = {
					code = code,
					channel_id = data.channel_id,
					guild_id = data.guild_id,
					message_id = data.id,
					author_id = author.id,
					author_name = author.global_name or author.username,
				}
				stats.queued = stats.queued + 1
			end
		end
	end
	if #queue > 0 then
		drain()
	end
end, { "MESSAGE_CREATE" })

astral.commands.register({
	name = "nitrosniper",
	description = "Show NitroSniper stats and the last result",
	execute = function()
		return string.format(
			"Queued %d · Claimed %d · Failed %d\n%s",
			stats.queued, stats.claimed, stats.failed, stats.last_result
		)
	end,
})
