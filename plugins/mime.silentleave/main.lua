local t = astral.i18n.t
local LEAVE_PATH = "^/api/v%d+/channels/%d+$"

astral.settings.switch("alwaysSilent", t("ALWAYS_SILENT"), false, t("ALWAYS_SILENT_SUBTITLE"))

astral.net.intercept({
	method = "DELETE",
	path = LEAVE_PATH,
	request = function(req)
		if not astral.settings.get("alwaysSilent", false) then
			return nil
		end
		if type(req) ~= "table" or type(req.url) ~= "string" then
			return nil
		end
		if req.url:find("silent=", 1, true) then
			return nil
		end
		local sep = req.url:find("?", 1, true) and "&" or "?"
		return { url = req.url .. sep .. "silent=true" }
	end,
})

local function leave_group_silently(channel_id)
	astral.discord.request({
		method = "DELETE",
		path = "/channels/" .. channel_id .. "?silent=true",
	}, function(res)
		if type(res) == "table" and res.ok then
			astral.ui.toast(t("LEFT"))
		else
			astral.ui.toast(t("FAILED"))
		end
	end)
end

astral.commands.register({
	name = "silentleave",
	description = t("CMD_DESC"),
	execute = function(_args, context)
		local channel_id = type(context) == "table" and context.channel_id or nil
		local guild_id = type(context) == "table" and context.guild_id or nil
		if type(channel_id) ~= "string" or channel_id == "" or (type(guild_id) == "string" and guild_id ~= "") then
			return t("NOT_GROUP")
		end
		astral.ui.sheet({
			title = t("TITLE"),
			items = {
				{ type = astral.SheetItemType.Text, text = t("CONFIRM_BODY") },
				{
					type = astral.SheetItemType.Buttons,
					buttons = {
						{ label = t("CONFIRM_BTN"), role = astral.ButtonRole.Destructive, action = "confirm" },
						{ label = t("CANCEL_BTN"), action = "cancel" },
					},
				},
			},
		}, function(event)
			if type(event) == "table" and event.action == "confirm" then
				leave_group_silently(channel_id)
			end
			return true
		end)
	end,
})
