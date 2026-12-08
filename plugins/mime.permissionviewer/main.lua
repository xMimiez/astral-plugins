local t = astral.i18n.t

local PERM_FLAGS = {
	{ bit = 0x8, name = "Administrator" },
	{ bit = 0x20, name = "Manage Server" },
	{ bit = 0x10, name = "Manage Channels" },
	{ bit = 0x10000000, name = "Manage Roles" },
	{ bit = 0x2000, name = "Manage Messages" },
	{ bit = 0x2, name = "Kick Members" },
	{ bit = 0x4, name = "Ban Members" },
	{ bit = 0x10000000000, name = "Moderate Members" },
	{ bit = 0x400, name = "View Channels" },
	{ bit = 0x800, name = "Send Messages" },
	{ bit = 0x8000, name = "Attach Files" },
	{ bit = 0x4000, name = "Embed Links" },
	{ bit = 0x20000, name = "Mention Everyone" },
	{ bit = 0x100000, name = "Connect Voice" },
	{ bit = 0x200000, name = "Speak Voice" },
	{ bit = 0x400000, name = "Mute Members" },
	{ bit = 0x800000, name = "Deafen Members" },
	{ bit = 0x1000000, name = "Move Members" },
	{ bit = 0x20000000, name = "Manage Webhooks" },
	{ bit = 0x80, name = "View Audit Log" },
}

local function format_permissions(bits)
	local mask = math.tointeger(tonumber(bits)) or 0
	if (mask & 0x8) ~= 0 then
		return { t("ADMIN_NOTE") }
	end
	local names = {}
	for _, flag in ipairs(PERM_FLAGS) do
		if (mask & flag.bit) ~= 0 then
			names[#names + 1] = flag.name
		end
	end
	return #names > 0 and names or { t("NONE") }
end

local function guild_roles_sorted(guild)
	local roles = {}
	for id, role in pairs(type(guild.roles) == "table" and guild.roles or {}) do
		if type(role) == "table" then
			roles[#roles + 1] = {
				id = id,
				name = type(role.name) == "string" and role.name or id,
				position = tonumber(role.position) or 0,
				permissions = tonumber(role.permissions) or 0,
			}
		end
	end
	table.sort(roles, function(a, b) return a.position > b.position end)
	return roles
end

local function show_roles_sheet(guild)
	local items = {}
	for _, role in ipairs(guild_roles_sorted(guild)) do
		local perms = table.concat(format_permissions(role.permissions), ", ")
		items[#items + 1] = { type = astral.SheetItemType.Heading, text = role.name }
		items[#items + 1] = { type = astral.SheetItemType.Text, text = perms }
		if #items >= 60 then
			break
		end
	end
	astral.ui.sheet({ title = (guild.name or t("ROLES_TITLE")) .. " — " .. t("ROLES_TITLE"), items = items })
end

local function show_member_sheet(guild, user_id)
	local member = astral.discord.member(guild.id, user_id)
	if type(member) ~= "table" then
		return t("NO_MEMBER")
	end
	local combined = 0
	local everyone = type(guild.roles) == "table" and guild.roles[guild.id] or nil
	if type(everyone) == "table" then
		combined = combined | (math.tointeger(tonumber(everyone.permissions)) or 0)
	end
	for _, role_id in ipairs(type(member.roles) == "table" and member.roles or {}) do
		local role = type(guild.roles) == "table" and guild.roles[role_id] or nil
		if type(role) == "table" then
			combined = combined | (math.tointeger(tonumber(role.permissions)) or 0)
		end
	end
	local user = astral.discord.user(user_id)
	local label = type(user) == "table" and (user.global_name or user.username) or user_id
	local items = {
		{ type = astral.SheetItemType.Heading, text = label },
		{ type = astral.SheetItemType.Text, text = table.concat(format_permissions(combined), "\n") },
	}
	astral.ui.sheet({ title = t("PERMS_TITLE"), items = items })
	return nil
end

local function open_for(guild_id, channel_id, user_id)
	local gid = (type(guild_id) == "string" and guild_id ~= "") and guild_id
		or (type(channel_id) == "string" and astral.discord.channel_guild(channel_id))
		or nil
	if not gid then
		return t("NO_GUILD")
	end
	local guild = astral.discord.guild(gid)
	if type(guild) ~= "table" then
		return t("NO_GUILD")
	end
	if type(user_id) == "string" and user_id:match("^%d+$") then
		return show_member_sheet(guild, user_id)
	end
	show_roles_sheet(guild)
	return nil
end

astral.commands.register({
	name = "permissions",
	description = t("CMD_DESC"),
	options = {
		{ name = "user_id", description = t("USER_OPT"), type = astral.OptionType.String, required = false },
	},
	execute = function(args, context)
		local uid = type(args) == "table" and type(args.user_id) == "string" and args.user_id:match("^%s*(%d+)%s*$") or nil
		return open_for(context and context.guild_id, context and context.channel_id, uid)
	end,
})

astral.ui.menu_action(t("MENU_LABEL"), function(target)
	if type(target) == "table" then
		open_for(target.guild_id, target.channel_id, nil)
	end
end, { icon = "ShieldIcon" })
