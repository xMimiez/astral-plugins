local command, intercept, gateway_handler
local callbacks = {}
local dispatches = {}
local users = {}
local sent = nil
local auto_resolve = true

local id1 = "957164619061932045"
local id2 = "123456789012345678"
local id3 = "223456789012345678"
local context = { channel_id = "10" }

astral = {
	OptionType = { String = 3 },
	Event = { Gateway = "gateway" },
	i18n = { t = function(key, data) return data and data.name .. " @" .. data.username or key end },
	settings = {
		switch = function() end,
		get = function(key, fallback)
			if key == "autoResolve" then return auto_resolve end
			return fallback
		end,
	},
	commands = {
		register = function(spec) command = spec end,
	},
	net = {
		intercept = function(spec) intercept = spec end,
	},
	events = {
		on = function(_ev, fn) gateway_handler = fn end,
	},
	gateway = {
		dispatch = function(kind, data)
			dispatches[#dispatches + 1] = { kind = kind, data = data }
			return true
		end,
	},
	discord = {
		user = function(requested) return users[requested] end,
		request = function(options, done)
			callbacks[#callbacks + 1] = { path = options.path, done = done }
		end,
	},
	json = {
		decode = function(body) return body end,
		encode = function(value) return value end,
	},
	messages = {
		send_local = function(channel, message)
			assert(channel == "10")
			sent = message
		end,
	},
}

dofile(arg[1])

-- 1. Slash command validation & cached lookup
assert(command.name == "resolveuser" and command.options[1].type == 3)
assert(command.execute({ id = "12/34" }, context) == "INVALID" and #callbacks == 0)

users[id1] = { id = id1, username = "sample", global_name = "Display" }
assert(command.execute({ id = " " .. id1 }, context) == "Display @sample" and #callbacks == 0)

-- 2. Gateway MESSAGE_CREATE with 1 cached mention + 1 uncached mention
dispatches = {}
gateway_handler({
	type = "MESSAGE_CREATE",
	data = {
		id = "500",
		channel_id = "10",
		content = "hello <@" .. id1 .. "> and <@!" .. id2 .. ">!",
		mentions = {},
	},
})
-- Immediately dispatches MESSAGE_UPDATE with cached id1, preserves exact content, and requests id2
assert(#dispatches == 1 and dispatches[1].kind == "MESSAGE_UPDATE")
assert(dispatches[1].data.content == "hello <@" .. id1 .. "> and <@!" .. id2 .. ">!")
assert(#dispatches[1].data.mentions == 1 and dispatches[1].data.mentions[1].username == "sample")
assert(dispatches[1].data.astral_validuser == true)
assert(#callbacks == 1 and callbacks[1].path == "/users/" .. id2)

-- Loop guard: our own redrawn MESSAGE_UPDATE must be ignored
gateway_handler({ type = "MESSAGE_UPDATE", data = dispatches[1].data })
assert(#dispatches == 1 and #callbacks == 1)

-- Resolve id2 via API -> dispatches USER_UPDATE + MESSAGE_UPDATE with both mentions
callbacks[1].done({ ok = true, body = { id = id2, username = "second", global_name = "Second" } })
assert(#dispatches == 3)
assert(dispatches[2].kind == "USER_UPDATE" and dispatches[2].data.id == id2)
assert(dispatches[3].kind == "MESSAGE_UPDATE" and dispatches[3].data.id == "500")
assert(#dispatches[3].data.mentions == 2 and dispatches[3].data.mentions[2].username == "second")
assert(dispatches[3].data.content == "hello <@" .. id1 .. "> and <@!" .. id2 .. ">!")

-- 3. History intercept mutates response in place for already-resolved user
local hist_body = {
	{ id = "501", channel_id = "10", content = "hi <@" .. id2 .. ">", mentions = {} },
}
local patched = intercept.response({}, { status = 200, body = hist_body })
assert(patched == nil) -- string check requires string body; verify string-backed decode next
astral.json.decode = function() return hist_body end
patched = intercept.response({}, { status = 200, body = "[]" })
assert(patched and #patched.body[1].mentions == 1 and patched.body[1].mentions[1].username == "second")
astral.json.decode = function(body) return body end

-- 4. Unresolved 404 & 429 rate-limit behavior
command.execute({ id = id3 }, context)
assert(#callbacks == 2 and callbacks[2].path == "/users/" .. id3)
callbacks[2].done({ status = 404 })
assert(sent == "FAILED")

command.execute({ id = id3 }, context)
assert(#callbacks == 3)
callbacks[3].done({ status = 429, body = { retry_after = 30 } })
assert(sent == "COOLDOWN" and command.execute({ id = id3 }, context) == "COOLDOWN")
