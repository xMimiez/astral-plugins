local t = astral.i18n.t

local function jump_to_top(guild_id, channel_id)
	if type(channel_id) ~= "string" or channel_id == "" then
		return
	end
	local scope = (type(guild_id) == "string" and guild_id ~= "") and guild_id or "@me"
	astral.discord.request({
		method = "GET",
		path = "/channels/" .. channel_id .. "/messages?after=0&limit=1",
	}, function(res)
		local target_id = "0"
		if type(res) == "table" and res.ok and type(res.body) == "string" then
			local ok, list = pcall(astral.json.decode, res.body)
			if ok and type(list) == "table" and type(list[1]) == "table" and type(list[1].id) == "string" then
				target_id = list[1].id
			end
		end
		astral.ui.open("discord://-/channels/" .. scope .. "/" .. channel_id .. "/" .. target_id)
	end)
end

astral.commands.register({
	name = "jumptotop",
	description = t("CMD_DESC"),
	execute = function(_args, context)
		if type(context) ~= "table" or type(context.channel_id) ~= "string" or context.channel_id == "" then
			return t("NO_CHANNEL")
		end
		jump_to_top(context.guild_id, context.channel_id)
	end,
})

astral.ui.menu_action(t("MENU_LABEL"), function(target)
	if type(target) == "table" then
		jump_to_top(target.guild_id, target.channel_id)
	end
end, { icon = "ArrowSmallUpIcon" })
