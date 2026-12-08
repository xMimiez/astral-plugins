local t = astral.i18n.t

local BROWSERS = {
	desktop = "Discord Client",
	web = "Discord Web",
	android = "Discord Android",
	ios = "Discord iOS",
	console = "Discord Embedded",
	vr = "Discord VR",
}

local section = astral.settings.section(t("PLATFORM"))
section:choice("platform", t("PLATFORM"), {
	astral.settings.option("desktop", t("DESKTOP")),
	astral.settings.option("web", t("WEB")),
	astral.settings.option("android", t("ANDROID")),
	astral.settings.option("ios", t("IOS")),
	astral.settings.option("console", t("CONSOLE")),
	astral.settings.option("vr", t("VR")),
}, "desktop", t("PLATFORM_SUBTITLE"))

astral.events.on(astral.Event.GatewaySend, function(frame)
	local data = type(frame) == "table" and frame.data or nil
	if type(data) ~= "table" or type(data.properties) ~= "table" then
		return nil
	end
	local browser = BROWSERS[astral.settings.get("platform", "desktop")]
	if not browser or data.properties.browser == browser then
		return nil
	end
	local updated = {}
	for k, v in pairs(data) do
		updated[k] = v
	end
	local props = {}
	for k, v in pairs(data.properties) do
		props[k] = v
	end
	props.browser = browser
	updated.properties = props
	return updated
end, { "2" })
