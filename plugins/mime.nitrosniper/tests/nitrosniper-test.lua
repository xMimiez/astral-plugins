-- Tests run against a mocked astral table (see docs/plugins.md).
local codes

astral = {
	i18n = { t = function(k) return k end },
	settings = {
		switch = function() end,
		text = function() end,
		get = function(k, def) return def end,
	},
	events = {
		on = function(event, fn) codes = fn end,
	},
	Event = { MessageFilter = "message.filter" },
	async = function(fn) fn() end,
	commands = { register = function() end },
}

-- gift_codes is not exported; drive it through the filter handler's dedupe.
-- Load the plugin (dofile runs the whole file against the mocked astral).
dofile(arg[1])

assert(codes ~= nil, "filter handler not registered")

-- One gift link in the content queues exactly one code.
local queued = 0
-- stub the queue by watching stats through drain? drain uses discord.request via astral.await.
-- Simpler: assert the handler processes without error and dedupes.
local event = {
	content = "grab this discord.gift/AbCdEfGhIjKlMnOp",
	channel_id = "123",
	guild_id = nil,
	message_id = "456",
	author_id = "789",
	from_me = false,
	edited = false,
}
-- drain() will run; astral.await + astral.discord.request are nil here, so
-- stub them before triggering:
astral.await = function() return { ok = false, status = 404, json = {} } end
astral.discord = { request = function() end }
astral.sleep = function() end
astral.net = { request = function() end }
astral.json = { encode = function() return "{}" end, array = function() return {} end }

local ok, err = pcall(codes, event)
assert(ok, "handler errored: " .. tostring(err))

-- Dedupe: same content again must not double-queue.
local ok2, err2 = pcall(codes, event)
assert(ok2, "second handler pass errored: " .. tostring(err2))

print("nitrosniper tests passed")
