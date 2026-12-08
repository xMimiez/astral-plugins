local t = astral.i18n.t
local ui = astral.ui
local build = ui.build
local MAX_FILE_BYTES = 256 * 1024
local MAX_PREVIEW_BYTES = 16 * 1024
local MAX_LINES = 100

local HOSTS = {
	["cdn.discordapp.com"] = true,
	["media.discordapp.net"] = true,
	["cdn.discord.com"] = true,
	["media.discord.com"] = true,
}
local EXTENSIONS = {}
for extension in ("txt md json js jsx ts tsx py css html xml yml yaml csv log ini sh c cpp h java rs go"):gmatch("%w+") do
	EXTENSIONS[extension] = true
end

local function attachment_url(attachment)
	if type(attachment) ~= "table" then
		return nil
	end
	local url = attachment.url or attachment.proxy_url
	local filename = attachment.filename
	local size = tonumber(attachment.size)
	if type(url) ~= "string" or type(filename) ~= "string" or not size or size < 0 or size > MAX_FILE_BYTES then
		return nil
	end
	local host = url:match("^https://([^/]+)/attachments/")
	if not host or not HOSTS[host:lower()] then
		return nil
	end
	local extension = filename:lower():match("%.([%w]+)$")
	local mime = type(attachment.content_type) == "string" and attachment.content_type:lower():match("^[^;]+") or ""
	if EXTENSIONS[extension] or mime == "application/json" or mime:sub(1, 5) == "text/" then
		return url
	end
end

local function find_file(node)
	if not node.channel_id or not node.message_id then
		return nil
	end
	local message = astral.discord.raw_message(node.channel_id, node.message_id)
	for _, attachment in ipairs(message and message.attachments or {}) do
		local url = attachment_url(attachment)
		if url then
			return attachment, url
		end
	end
end

local function preview_text(body)
	local _without_newlines, newlines = body:gsub("\n", "")
	local position = 1
	for _ = 1, MAX_LINES do
		local newline = body:find("\n", position, true)
		if not newline then
			position = #body + 2
			break
		end
		position = newline + 1
	end
	local preview = body:sub(1, position - 2)
	local truncated = #preview > MAX_PREVIEW_BYTES
	if truncated then
		preview = preview:sub(1, utf8.offset(preview, 0, MAX_PREVIEW_BYTES + 1) - 1)
	end
	local _without_shown_newlines, shown_newlines = preview:gsub("\n", "")
	return preview, shown_newlines + 1, newlines + 1, truncated
end

local function open_file(attachment, url)
	local function spec(items)
		return { title = attachment.filename, items = items, expanded = true }
	end

	local preview
	local closed = false
	local sheet = ui.sheet(spec({ build.text(t("LOADING")) }), function(action)
		if action == "closed" then
			closed = true
		elseif action == "copy" and preview then
			ui.copy(preview)
		end
	end)
	astral.net.request({
		url = url,
		headers = { Range = string.format("bytes=0-%d", MAX_FILE_BYTES - 1) },
		timeout_ms = 15000,
	}, function(response)
		if closed then
			return
		end
		local body = response.body
		local failure
		if response.status ~= 200 and response.status ~= 206 then
			failure = "LOAD_FAILED"
		elseif type(body) ~= "string" or body:find("\0", 1, true) or not utf8.len(body) then
			failure = "NOT_TEXT"
		elseif #body > MAX_FILE_BYTES then
			failure = "LOAD_FAILED"
		elseif body == "" then
			failure = "EMPTY"
		end
		if failure then
			sheet:update(spec({ build.text(t(failure)) }))
			return
		end
		local shown, total, truncated
		preview, shown, total, truncated = preview_text(body)
		local items = {
			build.text(t("LINE_COUNT", { shown = shown, total = total })),
			build.code(preview, { fill = true }),
			build.button(t("COPY"), "copy"),
		}
		if truncated then
			table.insert(items, 2, build.text(t("TRUNCATED")))
		end
		sheet:update(spec(items))
	end)
end

ui.message_action(t("VIEW_FILE"), function(node)
	local attachment, url = find_file(node)
	if attachment and url then
		open_file(attachment, url)
	end
end, {
	icon = "res://ic_mana_folder",
	when = function(node)
		return find_file(node) ~= nil
	end,
})
