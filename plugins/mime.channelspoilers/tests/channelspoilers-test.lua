local intercept, decoded, saved
local writes = 0
astral = {
	i18n = { t = function(key) return key end },
	settings = {
		text = function(key, _, default) assert(key == "channels" and default == "") end,
		get = function() return "123\n456" end,
	},
	storage = {
		get = function(_, fallback) return saved or fallback end,
		set = function(_, value)
			saved = value
			writes = writes + 1
		end,
	},
	json = {
		decode = function() return decoded end,
		encode = function(value) return value end,
	},
	net = { intercept = function(hook) intercept = hook end },
}

dofile(arg[1])
assert(intercept.method == "GET")

local function response(channel, status, query)
	local path = "/api/v9/channels/" .. channel .. "/messages"
	return intercept.response({ path = path, url = "https://discord.com" .. path .. (query or "") }, { status = status })
end

local function history()
	local messages = {}
	for index = 1, 51 do
		messages[index] = {
			id = tostring(102 - index),
			attachments = { { filename = "photo.png", content_type = "image/png", flags = 4 } },
		}
	end
	messages[1].attachments[2] = { filename = "readme.txt", content_type = "text/plain" }
	messages[1].content = "||https://cdn.example/spoiled|| and https://cdn.example/gif."
	messages[1].embeds = {
		{ url = "https://cdn.example/spoiled", image = {} },
		{ url = "https://cdn.example/gif", video = {} },
	}
	return messages
end

decoded = history()
assert(not response("789", 200))
assert(not response("123", 403))
assert(not response("123", 200, "?limit=50&before=102"))
assert(writes == 0 and decoded[1].attachments[1].filename == "photo.png")

local result = response("123", 200, "?limit=50").body
assert(result[1].attachments[1].filename == "SPOILER_photo.png" and result[1].attachments[1].flags == 12)
assert(result[1].attachments[2].filename == "readme.txt")
assert(result[1].content == "||https://cdn.example/spoiled|| and ||https://cdn.example/gif||.")
assert(result[50].attachments[1].flags == 12 and result[51].attachments[1].flags == 4)
assert(writes == 1 and saved["123"] == "101")

dofile(arg[1])
decoded = history()
assert(not response("123", 200) and writes == 1)
assert(response("456", 200) and writes == 2)

decoded = history()
decoded[1].id = "102"
assert(response("123", 200) and saved["123"] == "102")
assert(decoded[2].attachments[1].filename == "photo.png")
