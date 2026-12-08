local t = astral.i18n.t

local section = astral.settings.section(t("SECTION"))
section:switch("hideVoice", t("VOICE"), true)
section:switch("hideVideo", t("VIDEO"), true)
section:switch("hideProfile", t("PROFILE"), true)

local function hide_if(key)
	return function()
		return astral.settings.get(key, true) and { hidden = true } or nil
	end
end

for _, id in ipairs({ "dm.call", "dm-call-button" }) do
	astral.ui.patch({ id = id }, hide_if("hideVoice"))
end

for _, id in ipairs({ "dm.video" }) do
	astral.ui.patch({ id = id }, hide_if("hideVideo"))
end

for _, label in ipairs({ "Start Voice Call", "Start Video Call", "Voice Call", "Video Call", "Call" }) do
	astral.ui.patch({ label = label }, hide_if("hideProfile"))
end
