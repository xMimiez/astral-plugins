local t = astral.i18n.t

astral.settings.switch("enabled", t("ENABLED"), true, t("ENABLED_SUBTITLE"))

local function with_silent_param(path)
	if path:find("silent=", 1, true) then
		return path
	end
	local sep = path:find("?", 1, true) and "&" or "?"
	return path .. sep .. "silent=true"
end

astral.net.intercept({
	method = "DELETE",
	path = "^/api/v%d+/channels/%d+",
	request = function(req)
		if not astral.settings.get("enabled", true) or type(req) ~= "table" or type(req.path) ~= "string" then
			return nil
		end
		if req.path:find("/messages", 1, true) or req.path:find("/pins", 1, true) or req.path:find("/recipients", 1, true) then
			return nil
		end
		return { path = with_silent_param(req.path) }
	end,
})

astral.commands.register({
	name = "silentleave",
	description = t("CMD_DESC"),
	execute = function(_args, context)
		local channel_id = type(context) == "table" and context.channel_id or nil
		local guild_id = type(context) == "table" and context.guild_id or nil
		if type(channel_id) ~= "string" or channel_id == "" or (type(guild_id) == "string" and guild_id ~= "") then
			return t("ONLY_GROUP_DM")
		end
		astral.ui.confirm({
			title = t("CONFIRM_TITLE"),
			message = t("CONFIRM_BODY"),
			confirm = t("LEAVE_BTN"),
			cancel = t("CANCEL_BTN"),
			destructive = true,
		}, function(accepted)
			if not accepted then return end
			astral.discord.request({
				method = "DELETE",
				path = "/channels/" .. channel_id .. "?silent=true",
			}, function(res)
				if type(res) == "table" and res.ok then
					astral.ui.toast(t("LEFT_OK"))
				else
					astral.ui.toast(t("LEFT_FAIL"))
				end
			end)
		end)
	end,
})
