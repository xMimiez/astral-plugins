local t = astral.i18n.t

astral.settings.text("url", t("URL"), "")
astral.settings.button("open", t("OPEN"), function()
	local url = astral.settings.get("url", ""):match("^%s*(.-)%s*$")
	local authority = url:match("^https://([^/?#]+)")
	if not authority or #url > 2048 or url:find("[%s%c\\]") or authority:find("@", 1, true) then
		astral.ui.alert(t("TITLE"), t("INVALID_URL"))
		return
	end
	astral.ui.sheet({
		title = t("TITLE"),
		expanded = true,
		items = { astral.ui.build.web(url, { height = 520 }) },
	}, function() end)
end)
