local t = astral.i18n.t
local CDN = "https://cdn.discordapp.com"

local function avatar_url(user)
	if type(user.avatar) == "string" and user.avatar ~= "" then
		local ext = user.avatar:sub(1, 2) == "a_" and "gif" or "png"
		return string.format("%s/avatars/%s/%s.%s?size=1024", CDN, user.id, user.avatar, ext)
	end
	local num = math.tointeger(tonumber(user.id)) or 0
	return string.format("%s/embed/avatars/%d.png", CDN, (num >> 22) % 6)
end

local function banner_url(user)
	if type(user.banner) == "string" and user.banner ~= "" then
		local ext = user.banner:sub(1, 2) == "a_" and "gif" or "png"
		return string.format("%s/banners/%s/%s.%s?size=1024", CDN, user.id, user.banner, ext)
	end
	return nil
end

local function show_media_sheet(user)
	local av = avatar_url(user)
	local bn = banner_url(user)
	local title = type(user.global_name) == "string" and user.global_name ~= "" and user.global_name or user.username or user.id
	local items = {
		{ type = astral.SheetItemType.Image, url = av, width = 200, height = 200, radius = 16 },
		{
			type = astral.SheetItemType.Buttons,
			buttons = {
				{ label = t("OPEN_AVATAR"), action = "open_avatar" },
				{ label = t("COPY_AVATAR"), action = "copy_avatar" },
			},
		},
	}
	if bn then
		items[#items + 1] = { type = astral.SheetItemType.Image, url = bn, height = 140, radius = 12 }
		items[#items + 1] = {
			type = astral.SheetItemType.Buttons,
			buttons = {
				{ label = t("OPEN_BANNER"), action = "open_banner" },
				{ label = t("COPY_BANNER"), action = "copy_banner" },
			},
		}
	end
	astral.ui.sheet({ title = title, items = items }, function(ev)
		local action = type(ev) == "table" and ev.action or nil
		if action == "open_avatar" then
			astral.ui.open(av)
		elseif action == "copy_avatar" then
			astral.ui.copy(av)
			astral.ui.toast(t("COPIED"))
		elseif action == "open_banner" and bn then
			astral.ui.open(bn)
		elseif action == "copy_banner" and bn then
			astral.ui.copy(bn)
			astral.ui.toast(t("COPIED"))
		end
	end)
end

local function open_for_user(id)
	astral.discord.request({ method = "GET", path = "/users/" .. id }, function(res)
		local body = type(res) == "table" and res.ok and astral.json.decode(res.body or "") or nil
		if type(body) == "table" and body.id == id then
			show_media_sheet(body)
			return
		end
		local cached = astral.discord.user(id)
		if type(cached) == "table" and cached.id == id then
			show_media_sheet(cached)
		else
			astral.ui.toast(t("FAILED"))
		end
	end)
end

astral.commands.register({
	name = "avatar",
	description = t("CMD_DESC"),
	options = {
		{ name = "id", description = t("USER_OPT"), type = astral.OptionType.String, required = true },
	},
	execute = function(args)
		local id = type(args) == "table" and type(args.id) == "string" and args.id:match("^%s*(%d+)%s*$") or nil
		if not id or #id < 16 or #id > 22 then
			return t("INVALID")
		end
		open_for_user(id)
	end,
})

astral.ui.message_action(t("ACTION"), function(target)
	if type(target) ~= "table" then return end
	local uid = type(target.author_id) == "string" and target.author_id ~= "" and target.author_id or nil
	if not uid and type(target.channel_id) == "string" and type(target.message_id) == "string" then
		local msg = astral.discord.raw_message(target.channel_id, target.message_id)
		if type(msg) == "table" and type(msg.author) == "table" and type(msg.author.id) == "string" then
			uid = msg.author.id
		end
	end
	if uid then
		open_for_user(uid)
	else
		astral.ui.toast(t("FAILED"))
	end
end, { icon = "ImageIcon" })
