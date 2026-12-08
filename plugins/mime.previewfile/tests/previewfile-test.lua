local action, eligible, pending, handler, latest, copied
local request_count, updates = 0, 0
local node = { channel_id = "10", message_id = "20" }
local attachments = {}

astral = {
	i18n = {
		t = function(key, values)
			if key == "LINE_COUNT" then
				return string.format("%d/%d", values.shown, values.total)
			end
			return key
		end,
	},
	discord = {
		raw_message = function(channel, message)
			assert(channel == "10" and message == "20")
			return { attachments = attachments }
		end,
	},
	net = {
		request = function(options, callback)
			assert(options.url == "https://cdn.discordapp.com/attachments/10/30/sample.txt?ex=test")
			assert(options.headers.Range == "bytes=0-262143")
			request_count = request_count + 1
			pending = callback
		end,
	},
	ui = {
		build = {
			text = function(text) return { text = text } end,
			code = function(text) return { code = text } end,
			button = function(label, id)
				return { type = "buttons", buttons = { { label = label, action = id } } }
			end,
		},
		message_action = function(label, callback, options)
			assert(label == "VIEW_FILE")
			action, eligible = callback, options.when
		end,
		sheet = function(spec, callback)
			assert(spec.title == "sample.txt" and spec.items[1].text == "LOADING")
			handler = callback
			return {
				update = function(_, next_spec)
					updates = updates + 1
					latest = next_spec.items
				end,
			}
		end,
		copy = function(text) copied = text end,
	},
}

dofile(arg[1])
assert(not eligible({}) and not eligible(node) and request_count == 0)
attachments = {
	{ filename = "sample.txt", size = 8, url = "http://cdn.discordapp.com/attachments/10/30/sample.txt" },
	{ filename = "sample.txt", size = 8, url = "https://cdn.discordapp.com.evil.test/attachments/10/30/sample.txt" },
	{ filename = "sample.txt", size = 8, url = "https://cdn.discordapp.com@evil.test/attachments/10/30/sample.txt" },
	{ filename = "sample.txt", size = 262145, url = "https://cdn.discordapp.com/attachments/10/30/sample.txt" },
	{ filename = "example.zip", size = 8, url = "https://cdn.discordapp.com/attachments/10/30/example.zip" },
}
assert(not eligible(node))
action(node)
assert(request_count == 0)
attachments[#attachments + 1] = {
	filename = "sample.txt", size = 8, url = "https://cdn.discordapp.com/attachments/10/30/sample.txt?ex=test",
}
assert(eligible(node))
action(node)
pending({ status = 206, body = "one\ntwo" })
assert(latest[1].text == "2/2" and latest[2].code == "one\ntwo")
assert(latest[3].type == "buttons" and latest[3].buttons[1].label == "COPY")
handler(latest[3].buttons[1].action)
assert(copied == "one\ntwo")

action(node)
pending({ status = 200, body = ("line\n"):rep(101) })
assert(latest[1].text == "100/102" and latest[2].code == ("line\n"):rep(99) .. "line")

action(node)
local safe_utf8 = ("a"):rep(16383)
pending({ status = 200, body = safe_utf8 .. "é" .. "b" })
assert(latest[2].text == "TRUNCATED" and latest[3].code == safe_utf8)
handler("copy")
assert(copied == safe_utf8)

action(node)
pending({ status = 200, body = "text\0bad" })
assert(latest[1].text == "NOT_TEXT")

action(node)
pending({ status = 410 })
assert(latest[1].text == "LOAD_FAILED")

action(node)
local before_close = updates
handler("closed")
pending({ status = 200, body = "late response" })
assert(updates == before_close)
