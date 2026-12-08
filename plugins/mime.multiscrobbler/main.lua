local t = astral.i18n.t
local POLL_MS = 15000
local current_track = nil

local section = astral.settings.section(t("SECTION"))
section:switch("enabled", t("ENABLED"), true)
section:text("username", t("USERNAME"), "", t("USERNAME_PLACEHOLDER"))
section:text("apiKey", t("API_KEY"), "", t("API_KEY_PLACEHOLDER"))
section:text("appName", t("APP_NAME"), "Last.fm", "Last.fm")

local function url_encode(str)
	return (str:gsub("([^%w%-_%.~])", function(c)
		return string.format("%%%02X", c:byte())
	end))
end

local function parse_now_playing(body)
	local ok, data = pcall(astral.json.decode, body)
	if not ok or type(data) ~= "table" then return nil end
	local tracks = type(data.recenttracks) == "table" and data.recenttracks.track or nil
	if type(tracks) ~= "table" then return nil end
	local first = tracks[1] or tracks
	if type(first) ~= "table" then return nil end
	local attr = type(first["@attr"]) == "table" and first["@attr"] or nil
	if not (attr and (attr.nowplaying == "true" or attr.nowplaying == true)) then
		return nil
	end
	local name = type(first.name) == "string" and first.name or nil
	local artist = type(first.artist) == "table" and first.artist["#text"] or first.artist
	if not name or name == "" then return nil end
	return {
		name = name,
		artist = type(artist) == "string" and artist or "",
	}
end

local function poll()
	if not astral.settings.get("enabled", true) then
		if current_track ~= nil then
			current_track = nil
			astral.gateway.resend_presence()
		end
		return
	end
	local user = astral.settings.get("username", "")
	local key = astral.settings.get("apiKey", "")
	if type(user) ~= "string" or user == "" or type(key) ~= "string" or key == "" then
		return
	end
	local url = string.format(
		"https://ws.audioscrobbler.com/2.0/?method=user.getrecenttracks&user=%s&api_key=%s&format=json&limit=1",
		url_encode(user),
		url_encode(key)
	)
	astral.net.request({ url = url, timeout_ms = 8000 }, function(res)
		if type(res) ~= "table" or not res.ok or type(res.body) ~= "string" then
			return
		end
		local track = parse_now_playing(res.body)
		local changed = (track == nil) ~= (current_track == nil)
			or (track and current_track and (track.name ~= current_track.name or track.artist ~= current_track.artist))
		current_track = track
		if changed then
			astral.gateway.resend_presence()
		end
	end)
end

astral.events.on(astral.Event.GatewaySend, function(frame)
	if not current_track or not astral.settings.get("enabled", true) then
		return nil
	end
	local data = type(frame) == "table" and frame.data or nil
	if type(data) ~= "table" then return nil end
	local updated = {}
	for k, v in pairs(data) do updated[k] = v end
	local activities = {}
	for _, act in ipairs(type(data.activities) == "table" and data.activities or {}) do
		activities[#activities + 1] = act
	end
	activities[#activities + 1] = {
		name = astral.settings.get("appName", "Last.fm"),
		type = 2,
		details = current_track.name,
		state = current_track.artist ~= "" and ("by " .. current_track.artist) or nil,
	}
	updated.activities = activities
	return updated
end, { "3" })

astral.time.every(POLL_MS, poll)
poll()
