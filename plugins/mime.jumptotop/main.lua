local t = astral.i18n.t

local function jump_to_top(channel_id, guild_id)
	if type(channel_id) ~= "string" or channel_id == "" then
		return false
	end
	local scope = (type(guild_id) == "string" and guild_id ~= "") and guild_id or astral.discord.channel_guild(channel_id) or "@me"
	astral.ui.open("discord://-/channels/" .. scope .. "/" .. channel_id .. "/0")
	return true
end

astral.commands.register({
	name = "jumptotop",
	description = t("CMD_DESC"),
	execute = function(_args, context)
		local channel_id = type(context) == "table" and context.channel_id or nil
		local guild_id = type(context) == "table" and context.guild_id or nil
		if not jump_to_top(channel_id, guild_id) then
			return t("NO_CHANNEL")
		end
	end,
})

astral.ui.menu_action(t("MENU_LABEL"), function(target)
	if type(target) == "table" then
		jump_to_top(target.channel_id, target.guild_id)
	end
end, { icon = "ArrowLargeUpIcon" })
