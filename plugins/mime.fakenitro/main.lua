local t = astral.i18n.t

local section = astral.settings.section(t("SECTION"))
section:switch("enabled", t("ENABLED"), true, t("ENABLED_SUBTITLE"))
section:choice("size", t("SIZE"), {
	astral.settings.option("32", t("S32")),
	astral.settings.option("48", t("S48")),
	astral.settings.option("64", t("S64")),
	astral.settings.option("128", t("S128")),
}, "48")
section:switch("hyperlink", t("HYPERLINK"), false, t("HYPERLINK_SUBTITLE"))

local function emoji_link(animated, name, id)
	local ext = animated == "a" and "gif" or "webp"
	local size = astral.settings.get("size", "48")
	local url = string.format("https://cdn.discordapp.com/emojis/%s.%s?size=%s&quality=lossless", id, ext, size)
	if astral.settings.get("hyperlink", false) then
		return string.format("[%s](%s)", name, url)
	end
	return url
end

astral.messages.transform(function(content)
	if not astral.settings.get("enabled", true) or type(content) ~= "string" then
		return content
	end
	if not content:find("<", 1, true) then
		return content
	end
	local updated = content:gsub("<(a?):([%w_]+):(%d+)>", function(anim, name, id)
		if #id < 16 or #id > 22 then
			return nil
		end
		return emoji_link(anim, name, id)
	end)
	return updated
end)
