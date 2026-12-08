local t = astral.i18n.t
local ui = astral.ui
local build = ui.build
local PROFILE_PATH = "^/api/v%d+/users/(%d+)/profile$"
local FIELDS = {
	{ key = "bio", label = "BIO", limit = 190 },
	{ key = "pronouns", label = "PRONOUNS", limit = 40 },
}

local function profile_key(account)
	return "profile:" .. account
end

local function edit()
	local account = astral.discord.me()
	if not account then
		ui.alert(t("TITLE"), t("SIGN_IN"))
		return
	end
	local saved_profile = astral.storage.get(profile_key(account), {})
	local draft = { bio = saved_profile.bio, pronouns = saved_profile.pronouns }
	local items = { build.text(t("ABOUT")) }
	for _, field in ipairs(FIELDS) do
		local label = t(field.label)
		local saved = draft[field.key]
		items[#items + 1] = build.text(saved and t("SAVED_VALUE", { field = label, value = saved }) or label)
		items[#items + 1] = build.input(nil, {
			key = field.key,
			value = saved or "",
			placeholder = label,
			change_action = field.key,
		})
	end
	items[#items + 1] = build.buttons({
		{ label = t("SAVE"), action = "save" },
		{ label = t("CLEAR"), action = "clear" },
	})
	local sheet
	sheet = ui.sheet({ title = t("TITLE"), items = items, expanded = true }, function(action, value)
		if action == "save" or action == "clear" then
			if astral.discord.me() == account then
				astral.storage.set(profile_key(account), action == "clear" and {} or draft)
				ui.refresh()
			end
			sheet:close()
			return
		end
		for _, field in ipairs(FIELDS) do
			if action == field.key then
				local trimmed = value:match("^%s*(.-)%s*$")
				draft[action] = trimmed ~= "" and astral.text.truncate(trimmed, field.limit, "") or nil
				return
			end
		end
	end)
end

astral.settings.button("edit", t("TITLE"), edit)

astral.net.intercept({
	method = "GET",
	path = PROFILE_PATH,
	response = function(request, response)
		local account = astral.discord.me()
		if not account or request.path:match(PROFILE_PATH) ~= account or response.status ~= 200 then
			return nil
		end
		local settings = astral.storage.get(profile_key(account), {})
		if not settings.bio and not settings.pronouns then
			return nil
		end
		local profile = astral.json.decode(response.body or "")
		if type(profile) ~= "table" or type(profile.user_profile) ~= "table" then
			return nil
		end
		profile.user_profile.bio = settings.bio or profile.user_profile.bio
		profile.user_profile.pronouns = settings.pronouns or profile.user_profile.pronouns
		return { body = astral.json.encode(profile) }
	end,
})
