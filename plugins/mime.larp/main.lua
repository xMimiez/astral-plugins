local t = astral.i18n.t
local ui = astral.ui
local build = ui.build
local PROFILE_PATH = "^/api/v%d+/users/(%d+)/profile$"
local FIELDS = {
	{ key = "display_name", label = "DISPLAY_NAME", limit = 32 },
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
	local draft = astral.storage.get(profile_key(account), {})
	local items = { build.text(t("ABOUT")) }
	for _, field in ipairs(FIELDS) do
		items[#items + 1] = build.text(t(field.label))
		items[#items + 1] = build.input(nil, {
			key = field.key,
			value = draft[field.key] or "",
			placeholder = t(field.label),
			change_action = field.key,
		})
	end
	items[#items + 1] = build.button(t("SAVE"), "save")
	local sheet
	sheet = ui.sheet({ title = t("TITLE"), items = items, expanded = true }, function(action, value)
		if action == "save" then
			if astral.discord.me() == account then
				astral.storage.set(profile_key(account), draft)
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

ui.relabel(astral.Target.ProfileName, function(node)
	local account = astral.discord.me()
	if account and node.user_id == account then
		return astral.storage.get(profile_key(account), {}).display_name
	end
end)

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
