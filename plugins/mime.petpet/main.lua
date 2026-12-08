local t = astral.i18n.t
local CDN = "https://cdn.discordapp.com"

local function url_encode(str)
	return (str:gsub("([^%w%-_%.~])", function(c)
		return string.format("%%%02X", c:byte())
	end))
end

local function static_avatar_url(user)
	if type(user.avatar) == "string" and user.avatar ~= "" then
		return string.format("%s/avatars/%s/%s.png?size=128", CDN, user.id, user.avatar)
	end
	local num = math.tointeger(tonumber(user.id)) or 0
	return string.format("%s/embed/avatars/%d.png", CDN, (num >> 22) % 6)
end

local function send_petpet(channel_id, user)
	local gif_url = "https://api.popcat.xyz/pet?image=" .. url_encode(static_avatar_url(user))
	astral.discord.request({
		method = "POST",
		path = "/channels/" .. channel_id .. "/messages",
		body = { content = gif_url },
	}, function(sent)
		if type(sent) ~= "table" or not sent.ok then
			astral.ui.toast(t("SEND_FAILED"))
		end
	end)
end

astral.commands.register({
	name = "petpet",
	description = t("CMD_DESC"),
	options = {
		{ name = "user_id", description = t("USER_OPT"), type = astral.OptionType.String, required = true },
	},
	execute = function(args, context)
		local channel_id = type(context) == "table" and context.channel_id or nil
		if type(channel_id) ~= "string" or channel_id == "" then
			return t("SEND_FAILED")
		end
		local id = type(args) == "table" and type(args.user_id) == "string" and args.user_id:match("^%s*<?@?!?(%d+)>?%s*$") or nil
		if not id or #id < 16 or #id > 22 then
			return t("INVALID")
		end
		local cached = astral.discord.user(id)
		if type(cached) == "table" and cached.id == id then
			send_petpet(channel_id, cached)
			return
		end
		astral.discord.request({ method = "GET", path = "/users/" .. id }, function(res)
			local body = type(res) == "table" and res.ok and astral.json.decode(res.body or "") or nil
			if type(body) == "table" and body.id == id then
				send_petpet(channel_id, body)
			else
				astral.ui.toast(t("NOT_FOUND"))
			end
		end)
	end,
})
