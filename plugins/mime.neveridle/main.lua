local t = astral.i18n.t

astral.settings.switch("enabled", t("ENABLED"), true, t("ENABLED_SUBTITLE"))

astral.events.on(astral.Event.GatewaySend, function(frame)
	if not astral.settings.get("enabled", true) then
		return nil
	end
	local data = type(frame) == "table" and frame.data or nil
	if type(data) ~= "table" then
		return nil
	end
	if data.status ~= "idle" and data.afk ~= true then
		return nil
	end
	local updated = {}
	for k, v in pairs(data) do
		updated[k] = v
	end
	if updated.status == "idle" then
		updated.status = "online"
	end
	updated.afk = false
	updated.since = 0
	return updated
end, { "3" })

astral.settings.on_change("enabled", function()
	astral.gateway.resend_presence()
end)
