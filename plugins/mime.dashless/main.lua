local t = astral.i18n.t

astral.settings.switch("enabled", t("ENABLED"), true, t("ENABLED_SUBTITLE"))

local function replace_dashes(text)
	if type(text) ~= "string" or not text:find("-", 1, true) then
		return nil
	end
	return (text:gsub("-", " "))
end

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

astral.ui.relabel(astral.Target.ChannelName, function(node)
	if not astral.settings.get("enabled", true) or type(node) ~= "table" then
		return nil
	end
	return replace_dashes(node.text)
end)

astral.ui.relabel(astral.Target.ComposerPlaceholder, function(node)
	if not astral.settings.get("enabled", true) or type(node) ~= "table" then
		return nil
	end
	local text = node.text
	if type(text) ~= "string" or not text:find("#", 1, true) then
		return nil
	end
	return replace_dashes(text)
end)

astral.ui.patch({ id = "navigation.channel:" }, function(target)
	if not astral.settings.get("enabled", true) or type(target) ~= "table" then
		return nil
	end
	local renamed = replace_dashes(channel_name(target))
	if not renamed then
		return nil
	end
	return { label = { text = renamed } }
end)
