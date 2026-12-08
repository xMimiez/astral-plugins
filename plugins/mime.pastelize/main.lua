local t = astral.i18n.t

astral.settings.switch("enabled", t("ENABLED"), true, t("ENABLED_SUBTITLE"))
astral.settings.switch("overrideRoles", t("OVERRIDE_ROLES"), false, t("OVERRIDE_ROLES_SUBTITLE"))

local function hash_hue(id)
	local h = 2166136261
	for i = 1, #id do
		h = (h ~ id:byte(i)) * 16777619
		h = h & 0xFFFFFFFF
	end
	return h % 360
end

local function hsl_to_argb(h, s, l)
	local c = (1 - math.abs(2 * l - 1)) * s
	local x = c * (1 - math.abs((h / 60) % 2 - 1))
	local m = l - c / 2
	local r, g, b = 0, 0, 0
	if h < 60 then
		r, g, b = c, x, 0
	elseif h < 120 then
		r, g, b = x, c, 0
	elseif h < 180 then
		r, g, b = 0, c, x
	elseif h < 240 then
		r, g, b = 0, x, c
	elseif h < 300 then
		r, g, b = x, 0, c
	else
		r, g, b = c, 0, x
	end
	local ri = math.floor((r + m) * 255 + 0.5)
	local gi = math.floor((g + m) * 255 + 0.5)
	local bi = math.floor((b + m) * 255 + 0.5)
	return (0xFF << 24) | (ri << 16) | (gi << 8) | bi
end

local function has_role_color(node)
	local guild = type(node.guild) == "function" and node:guild() or nil
	local member = type(node.member) == "function" and node:member() or nil
	if type(guild) ~= "table" or type(guild.roles) ~= "table" or type(member) ~= "table" or type(member.roles) ~= "table" then
		return false
	end
	for _, role_id in ipairs(member.roles) do
		local role = guild.roles[role_id]
		if type(role) == "table" and tonumber(role.color) and tonumber(role.color) > 0 then
			return true
		end
	end
	return false
end

astral.ui.style_text(function(node)
	if not astral.settings.get("enabled", true) then
		return nil
	end
	if type(node) ~= "table" or node.kind ~= astral.TextKind.Header then
		return nil
	end
	local user_id = node.user_id or node.author_id
	if type(user_id) ~= "string" or user_id == "" then
		return nil
	end
	if not astral.settings.get("overrideRoles", false) and has_role_color(node) then
		return nil
	end
	return hsl_to_argb(hash_hue(user_id), 0.75, 0.72)
end)
