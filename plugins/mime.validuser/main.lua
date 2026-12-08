local t = astral.i18n.t
local pending = false
local retry_at = 0

local function user_label(user, id)
	if type(user) ~= "table" or user.id ~= id or type(user.username) ~= "string" or user.username == "" then
		return nil
	end
	local name = type(user.global_name) == "string" and user.global_name or user.username
	return t("RESULT", { name = name, username = user.username })
end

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
		local cached = user_label(astral.discord.user(id), id)
		if cached then
			return cached
		elseif pending then
			return t("BUSY")
		elseif os.time() < retry_at then
			return t("COOLDOWN")
		end
		pending = true
		astral.discord.request({ method = "GET", path = "/users/" .. id }, function(response)
			pending = false
			local body = astral.json.decode(response.body or "")
			local message = response.ok and user_label(body, id) or t("FAILED")
			if response.status == 429 then
				local wait = type(body) == "table" and tonumber(body.retry_after) or 60
				retry_at = os.time() + math.ceil(math.max(wait or 60, 1))
				message = t("COOLDOWN")
			end
			astral.messages.send_local(context.channel_id, message)
		end)
	end,
})
