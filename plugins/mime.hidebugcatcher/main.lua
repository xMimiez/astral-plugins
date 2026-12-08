local t = astral.i18n.t

astral.settings.switch("enabled", t("ENABLED"), true, t("ENABLED_SUBTITLE"))

local SCREENSHOT_WINDOW_MS = 3000
local last_screenshot_ms = 0

local function is_enabled()
	return astral.settings.get("enabled", true) ~= false
end

local function is_bug_catcher_text(value)
	if type(value) ~= "string" then
		return false
	end
	local lower = value:lower()
	return lower:find("bug catcher clyde", 1, true) ~= nil
		or lower:find("found a bug? tap to submit", 1, true) ~= nil
end

local function within_screenshot_window()
	if last_screenshot_ms <= 0 then
		return false
	end
	local now = astral.time.now_ms()
	return now >= last_screenshot_ms and (now - last_screenshot_ms) <= SCREENSHOT_WINDOW_MS
end

astral.events.on("app.screenshot", function()
	if is_enabled() then
		last_screenshot_ms = astral.time.now_ms()
	end
end)

astral.ui.patch({ id = "in-app-notification" }, function(target)
	if not is_enabled() then
		return nil
	end
	if type(target) == "table" and (is_bug_catcher_text(target.text) or is_bug_catcher_text(target.label)) then
		return { hidden = true }
	end
	if within_screenshot_window() then
		return { hidden = true }
	end
	return nil
end)

astral.ui.patch({ label = "Bug Catcher Clyde" }, function()
	if is_enabled() then
		return { hidden = true }
	end
	return nil
end)

astral.ui.patch({ id = "bug-reporter" }, function()
	if is_enabled() then
		return { hidden = true }
	end
	return nil
end)
