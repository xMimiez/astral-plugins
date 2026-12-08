local t = astral.i18n.t

local function valid_url(url)
	return type(url) == "string" and (url:match("^https://") or url:match("^http://")) and url or nil
end

local SOURCES = {
	{
		id = "dog",
		url = "https://dog.ceo/api/breeds/image/random",
		read = function(body) return type(body) == "table" and valid_url(body.message) or nil end,
	},
	{
		id = "cat",
		url = "https://api.thecatapi.com/v1/images/search?limit=1",
		read = function(body) return type(body) == "table" and type(body[1]) == "table" and valid_url(body[1].url) or nil end,
	},
	{
		id = "fox",
		url = "https://randomfox.ca/floof/",
		read = function(body) return type(body) == "table" and valid_url(body.image) or nil end,
	},
	{
		id = "duck",
		url = "https://random-d.uk/api/v2/random",
		read = function(body) return type(body) == "table" and valid_url(body.url) or nil end,
	},
	{
		id = "otter",
		url = "https://api.tinyfox.dev/img.json?animal=ott",
		read = function(body)
			if type(body) ~= "table" then return nil end
			local loc = body.loc or body.url or body.image
			if type(loc) == "string" and loc:sub(1, 1) == "/" then
				return "https://api.tinyfox.dev" .. loc
			end
			return valid_url(loc)
		end,
	},
}

local section = astral.settings.section(t("COMMANDS"))
for _, spec in ipairs(SOURCES) do
	section:switch("enable_" .. spec.id, t("ENABLE", { animal = spec.id }), true)
	astral.commands.register({
		name = spec.id,
		description = t("DESCRIPTION", { animal = spec.id }),
		execute = function(_args, context)
			if not astral.settings.get("enable_" .. spec.id, true) then
				return t("DISABLED", { animal = spec.id })
			end
			local channel_id = type(context) == "table" and context.channel_id or nil
			if type(channel_id) ~= "string" or channel_id == "" then
				return t("SEND_FAILED", { animal = spec.id })
			end
			astral.net.request({ url = spec.url, timeout_ms = 10000 }, function(response)
				local body = type(response) == "table" and response.status == 200
					and (type(response.json) == "table" and response.json or astral.json.decode(response.body or ""))
					or nil
				local image_url = spec.read(body)
				if not image_url then
					astral.ui.toast(t("FAILED", { animal = spec.id }))
					return
				end
				astral.discord.request({
					method = "POST",
					path = "/channels/" .. channel_id .. "/messages",
					body = { content = image_url },
				}, function(sent)
					if type(sent) ~= "table" or not sent.ok then
						astral.ui.toast(t("SEND_FAILED", { animal = spec.id }))
					end
				end)
			end)
		end,
	})
end
