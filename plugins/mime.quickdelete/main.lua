local t = astral.i18n.t

astral.ui.message_action(t("ACTION"), function(target)
	if type(target) ~= "table" or type(target.channel_id) ~= "string" or type(target.message_id) ~= "string" then
		return
	end
	astral.discord.request({
		method = "DELETE",
		path = "/channels/" .. target.channel_id .. "/messages/" .. target.message_id,
	}, function(res)
		if type(res) ~= "table" or not res.ok then
			astral.ui.toast(t("FAILED"))
		end
	end)
end, { icon = "TrashIcon", destructive = true })
