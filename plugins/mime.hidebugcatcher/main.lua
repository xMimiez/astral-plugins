local t = astral.i18n.t

astral.settings.switch("enabled", t("ENABLED"), true, t("ENABLED_SUBTITLE"))

local function hide_when_enabled()
	if astral.settings.get("enabled", true) ~= false then
		return { hidden = true, opacity = 0 }
	end
	return nil
end

astral.ui.patch({ label = "Bug Catcher Clyde, Bzzz! Found a bug? Tap to submit." }, hide_when_enabled)
astral.ui.patch({ label = "Bug Catcher Clyde, Bzzz! Found a bug? Tap to submit.", path = "^" }, hide_when_enabled)
astral.ui.patch({ id = "label:Bug Catcher Clyde" }, hide_when_enabled)
astral.ui.patch({ id = "label:Bug Catcher Clyde", path = "^" }, hide_when_enabled)
