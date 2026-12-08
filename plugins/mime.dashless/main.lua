local t = astral.i18n.t

astral.settings.switch("enabled", t("ENABLED"), true, t("ENABLED_SUBTITLE"))

local function channel_name(target)
	if type(target.text) == "string" and target.text ~= "" then
		return target.text
	end
	local cid = (type(target.key) == "string" and target.key ~= "" and target.key)
		or (type(target.id) == "string" and target.id:match("navigation%.channel:(%d+)"))
		or nil
	if not cid then
		return nil
	end
	local gid = astral.discord.channel_guild(cid)
	if type(gid) == "string" and gid ~= "" then
		local ch = astral.discord.stored("channels", gid .. ":" .. cid)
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
