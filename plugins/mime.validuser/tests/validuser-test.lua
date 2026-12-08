local command, callback, user, sent
local requests = 0
local id = "957164619061932045"
local context = { channel_id = "10" }
astral = {
	OptionType = { String = 3 },
	i18n = { t = function(key, data) return data and data.name .. " @" .. data.username or key end },
	commands = {
		register = function(spec) command = spec end,
	},
	discord = {
		user = function(requested)
			assert(requested == id)
			return user
		end,
		request = function(options, done)
			assert(options.method == "GET" and options.path == "/users/" .. id)
			requests = requests + 1
			callback = done
		end,
	},
	json = { decode = function(body) return body end },
	messages = {
		send_local = function(channel, message)
			assert(channel == "10")
			sent = message
		end,
	},
}

dofile(arg[1])
assert(command.name == "resolveuser" and command.options[1].type == 3)
assert(command.execute({ id = "12/34" }, context) == "INVALID" and requests == 0)

user = { id = id, username = "sample", global_name = "Display" }
assert(command.execute({ id = " " .. id }, context) == "Display @sample" and requests == 0)
user = nil
command.execute({ id = id }, context)
assert(requests == 1 and command.execute({ id = id }, context) == "BUSY")
callback({ ok = true, body = { id = id, username = "sample" } })
assert(sent == "sample @sample")

command.execute({ id = id }, context)
callback({ status = 404 })
assert(sent == "FAILED")

command.execute({ id = id }, context)
callback({ status = 429, body = { retry_after = 30 } })
assert(sent == "COOLDOWN" and command.execute({ id = id }, context) == "COOLDOWN")
assert(requests == 3)
