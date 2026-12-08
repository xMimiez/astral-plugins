local t = astral.i18n.t
local FACT_URL = "https://uselessfacts.jsph.pl/api/v2/facts/random"

local function extract_fact(response)
	if type(response) ~= "table" or response.status ~= 200 then
		return nil
	end
	local body = type(response.json) == "table" and response.json or astral.json.decode(response.body or "")
	if type(body) == "table" and type(body.text) == "string" and body.text ~= "" then
		return body.text
	end
	return nil
end

astral.commands.register({
	name = "randomfact",
	description = t("DESCRIPTION"),
	execute = function(_args, context)
		local channel_id = type(context) == "table" and context.channel_id or nil
		if type(channel_id) ~= "string" or channel_id == "" then
			return t("SEND_FAILED")
		end
		astral.net.request({ url = FACT_URL, timeout_ms = 10000 }, function(response)
			local fact = extract_fact(response)
			if not fact then
				astral.ui.toast(t("FAILED"))
				return
			end
			astral.discord.request({
				method = "POST",
				path = "/channels/" .. channel_id .. "/messages",
				body = { content = fact },
			}, function(sent)
				if type(sent) ~= "table" or not sent.ok then
					astral.ui.toast(t("SEND_FAILED"))
				end
			end)
		end)
	end,
})
