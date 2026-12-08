local t = astral.i18n.t

astral.settings.switch("enabled", t("ENABLED"), true, t("ENABLED_SUBTITLE"))

local function channel_name(target)
	if type(target.text) == "string" and target.text ~= "" then
		return target.text
	end
	local cid = type(target.channel_id) == "string" and target.channel_id ~= "" and target.channel_id or nil
	if not cid and type(target.id) == "string" then
		cid = target.id:match("navigation%.channel:(%d+)")
	end
	if cid then
		local ch = astral.discord.stored("channels", cid)
		if type(ch) == "table" and type(ch.name) == "string" and ch.name ~= "" then
			return ch.name
		end
	end
	return nil
end

astral.ui.patch({ id = "navigation.channel:" }, function(target)
	if not astral.settings.get("enabled", true) or type(target) ~= "table" then
		return nil
	end
	local name = channel_name(target)
	if not name or not name:find("-", 1, true) then
		return nil
	end
	return { label = { text = name:gsub("-", " ") } }
end)
