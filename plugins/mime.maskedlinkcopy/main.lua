local t = astral.i18n.t

local function extract_links(text)
	local links = {}
	if type(text) ~= "string" then
		return links
	end
	for label, url in text:gmatch("%[([^%]]+)%]%(<?(https?://[^%s%)>]+)>?%)") do
		links[#links + 1] = { label = label, url = url }
	end
	return links
end

astral.ui.message_action(t("ACTION"), function(target)
	if type(target) ~= "table" or type(target.channel_id) ~= "string" or type(target.message_id) ~= "string" then
		return
	end
	local msg = astral.discord.raw_message(target.channel_id, target.message_id)
	local links = extract_links(type(msg) == "table" and msg.content or nil)
	if #links == 0 then
		astral.ui.toast(t("NONE"))
		return
	end
	if #links == 1 then
		astral.clipboard.set(links[1].url)
		astral.ui.toast(t("COPIED"))
		return
	end
	local items = {}
	for i, link in ipairs(links) do
		items[#items + 1] = { type = astral.SheetItemType.Heading, text = link.label }
		items[#items + 1] = { type = astral.SheetItemType.Text, text = link.url }
		items[#items + 1] = {
			type = astral.SheetItemType.Buttons,
			buttons = {
				{ label = t("COPY"), action = "copy:" .. i },
				{ label = t("OPEN"), action = "open:" .. i },
			},
		}
	end
	astral.ui.sheet({ title = t("TITLE"), items = items }, function(ev)
		local action = type(ev) == "table" and type(ev.action) == "string" and ev.action or ""
		local kind, raw_idx = action:match("^(%a+):(%d+)$")
		local link = raw_idx and links[tonumber(raw_idx)] or nil
		if not link then return end
		if kind == "copy" then
			astral.clipboard.set(link.url)
			astral.ui.toast(t("COPIED"))
		elseif kind == "open" then
			astral.ui.open(link.url)
		end
	end)
end, { icon = "LinkIcon" })
