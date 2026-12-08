local t = astral.i18n.t

astral.settings.switch("enabled", t("ENABLED"), true, t("ENABLED_SUBTITLE"))

astral.ui.patch({ id = "navigation.channel:" }, function(target)
	if not astral.settings.get("enabled", true) or type(target) ~= "table" then
		return nil
	end
	local name = type(target.text) == "string" and target.text ~= "" and target.text or nil
	if not name or not name:find("-", 1, true) then
		return nil
	end
	local clean = name:gsub("-", " ")
	return { label = { text = clean } }
end)
