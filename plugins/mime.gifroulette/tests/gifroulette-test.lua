local function english_strings()
	local strings = {}
	local folder = arg[1]:match("(.*/)") or "./"
	local file = io.open(folder .. "i18n/en-US.toml")
	if file then
		for line in file:lines() do
			local key, value = line:match('^([%w_]+) = "(.*)"$')
			if key then
				strings[key] = value
			end
		end
		file:close()
	end
	return strings
end

local english = english_strings()
local command, settings_bytes
local requests, replies = {}, {}
astral = {
	settings = {},
	ui = {},
	log = function() end,
	discord = {
		permission = {},
		request = function(options, callback)
			requests[#requests + 1] = { options = options, callback = callback }
		end,
	},
	messages = {
		send_local = function(channel_id, text)
			assert(channel_id == "1")
			replies[#replies + 1] = text
		end,
	},
	json = {
		decode = function(text)
			if text == "settings" then
				return { settings = "encoded" }
			end
		end,
		array = function()
			return {}
		end,
	},
	base64 = {
		decode = function(text)
			assert(text == "encoded")
			return settings_bytes
		end,
	},
	i18n = {
		t = function(key)
			return english[key] or key
		end,
	},
	commands = {
		register = function(value)
			command = value
		end,
	},
}
dofile(arg[2])
dofile(arg[1])

assert(command and command.name == "gifroulette" and command.description == english.DESCRIPTION)

local function field(number, bytes)
	assert(#bytes < 128)
	return string.char((number << 3) | 2, #bytes) .. bytes
end

local function entry(url)
	return field(1, field(1, url) .. field(2, string.char(8, 1)))
end

local function run(bytes, response)
	requests, replies = {}, {}
	settings_bytes = bytes
	assert(command.execute({}, { channel_id = "1" }) == nil)
	assert(#requests == 1 and requests[1].options.path == "/users/@me/settings-proto/2")
	requests[1].callback(response or { ok = true, body = "settings" })
end

local direct = "https://example.com/test.gif"
local weak = "https://example.com/test?format=webp"
local proxied = "https://images-ext-1.discordapp.net/external/sig/https/example.com%2Ftest.gif?width=100"
run(field(2, entry(weak)) .. field(2, entry(proxied)))
assert(#requests == 2 and #replies == 0, "sends one favorite")
local post = requests[2].options
assert(post.method == "POST" and post.path == "/channels/1/messages")
assert(post.body.content == direct and #post.body.allowed_mentions.parse == 0, "prefers the unwrapped URL")
requests[2].callback({ ok = false })
assert(replies[1] == english.SEND_FAILED)

run(field(2, entry(weak)))
assert(#requests == 2 and requests[2].options.body.content == weak, "falls back to a weaker URL")
run(field(3, "unrelated") .. field(2, entry("javascript:alert(1)")))
assert(#requests == 1 and replies[1] == english.EMPTY)
run(string.char(18, 4, 10))
assert(#requests == 1 and replies[1] == english.READ_FAILED, "rejects truncated settings")
run(nil, { ok = false })
assert(#requests == 1 and replies[1] == english.READ_FAILED)
print("gifroulette ok")
