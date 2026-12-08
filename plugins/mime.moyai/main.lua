local t = astral.i18n.t
local THUD_URL = "https://raw.githubusercontent.com/Metastruct/garrysmod-chatsounds/master/sound/chatsounds/autoadd/memes/overused%20thud.ogg"
local MOYAI = "\xF0\x9F\x97\xBF"

astral.settings.switch("enabled", t("ENABLED"), true, t("ENABLED_SUBTITLE"))
astral.settings.switch("reactions", t("REACTIONS"), true, t("REACTIONS_SUBTITLE"))

local function trigger_thud()
	astral.audio.stop()
	astral.audio.stream(THUD_URL)
end

astral.events.on(astral.Event.Gateway, function(event)
	if not astral.settings.get("enabled", true) then
		return
	end
	if type(event) ~= "table" or type(event.data) ~= "table" then
		return
	end
	if event.type == "MESSAGE_CREATE" then
		local content = event.data.content
		if type(content) == "string" and (content:find(MOYAI, 1, true) or content:lower():find(":moyai:", 1, true)) then
			trigger_thud()
		end
	elseif event.type == "MESSAGE_REACTION_ADD" and astral.settings.get("reactions", true) then
		local emoji = type(event.data.emoji) == "table" and event.data.emoji.name or nil
		if emoji == MOYAI or (type(emoji) == "string" and emoji:lower() == "moyai") then
			trigger_thud()
		end
	end
end, { "MESSAGE_CREATE", "MESSAGE_REACTION_ADD" })
