local t = astral.i18n.t
local TYPING = "^/api/v%d+/channels/%d+/typing$"

astral.settings.switch("enabled", t("ENABLED"), true, t("ENABLED_SUBTITLE"))

astral.net.intercept({
	method = "POST",
	path = TYPING,
	request = function()
		if astral.settings.get("enabled", true) then
			return { status = 204, body = "" }
		end
		return nil
	end,
})

astral.commands.register({
	name = "silenttyping",
	description = t("CMD_DESC"),
	execute = function()
		local next_state = not astral.settings.get("enabled", true)
		astral.settings.set("enabled", next_state)
		return t(next_state and "NOW_ON" or "NOW_OFF")
	end,
})
