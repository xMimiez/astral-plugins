local t = astral.i18n.t

local function read_fact(body)
	return type(body) == "table" and type(body.fact) == "string" and body.fact ~= "" and body.fact or nil
end

local function read_dog_fact(body)
	local first = type(body) == "table" and type(body.data) == "table" and body.data[1] or nil
	local attrs = type(first) == "table" and type(first.attributes) == "table" and first.attributes or nil
	return attrs and type(attrs.body) == "string" and attrs.body ~= "" and attrs.body or nil
end

local SOURCES = {
	{ animal = "cat", url = "https://catfact.ninja/fact", read = read_fact },
	{ animal = "dog", url = "https://dogapi.dog/api/v2/facts?limit=1", read = read_dog_fact },
	{ animal = "duck", url = "https://03vpefsitf.execute-api.eu-west-1.amazonaws.com/prod/", read = read_fact },
}

for _, animal in ipairs({ "fox", "panda", "racoon", "koala", "whale", "kangaroo", "bird" }) do
	SOURCES[#SOURCES + 1] = {
		animal = animal,
		url = "https://api.some-random-api.com/animal/" .. animal,
		read = read_fact,
	}
end

local function extract(response, reader)
	if type(response) ~= "table" or response.status ~= 200 then
		return nil
	end
	local body = type(response.json) == "table" and response.json or astral.json.decode(response.body or "")
	return reader(body)
end

for _, spec in ipairs(SOURCES) do
	astral.commands.register({
		name = spec.animal .. "fact",
		description = t("DESCRIPTION", { animal = spec.animal }),
		execute = function(_args, context)
			local channel_id = type(context) == "table" and context.channel_id or nil
			if type(channel_id) ~= "string" or channel_id == "" then
				return t("SEND_FAILED", { animal = spec.animal })
			end
			astral.net.request({ url = spec.url, timeout_ms = 10000 }, function(response)
				local fact = extract(response, spec.read)
				if not fact then
					astral.ui.toast(t("FAILED", { animal = spec.animal }))
					return
				end
				astral.discord.request({
					method = "POST",
					path = "/channels/" .. channel_id .. "/messages",
					body = { content = fact },
				}, function(sent)
					if type(sent) ~= "table" or not sent.ok then
						astral.ui.toast(t("SEND_FAILED", { animal = spec.animal }))
					end
				end)
			end)
		end,
	})
end
