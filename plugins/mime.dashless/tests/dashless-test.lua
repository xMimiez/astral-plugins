local enabled = true
local patch_fn = nil
local relabels = {}

astral = {
	Target = {
		ChannelName = "channel.name",
		ComposerPlaceholder = "composer.placeholder",
	},
	i18n = { t = function(k) return k end },
	settings = {
		switch = function() end,
		get = function(k, def) if k == "enabled" then return enabled end return def end,
	},
	discord = {
		channel_guild = function(cid)
			if cid == "100" then return "50" end
			return nil
		end,
		stored = function(table_name, key)
			if table_name == "channels" and key == "50:100" then
				return { id = "100", name = "local-delete-demo" }
			end
			return nil
		end,
	},
	ui = {
		relabel = function(target, fn)
			relabels[target] = fn
		end,
		patch = function(sel, fn)
			assert(sel.id == "navigation.channel:")
			patch_fn = fn
		end,
	},
}

dofile(arg[1])

assert(relabels["channel.name"]({ text = "miyu-bot-chat" }) == "miyu bot chat")
assert(relabels["channel.name"]({ text = "general" }) == nil)
assert(relabels["composer.placeholder"]({ text = "Message #miyu-bot-chat" }) == "Message #miyu bot chat")
assert(relabels["composer.placeholder"]({ text = "Message @some-user" }) == nil)

local p = patch_fn({ id = "navigation.channel:", key = "100" })
assert(p and p.label and p.label.text == "local delete demo")
assert(patch_fn({ id = "navigation.channel:1", text = "my-cool-channel" }).label.text == "my cool channel")
assert(patch_fn({ id = "navigation.channel:2", text = "general" }) == nil)

enabled = false
assert(relabels["channel.name"]({ text = "miyu-bot-chat" }) == nil)
assert(relabels["composer.placeholder"]({ text = "Message #miyu-bot-chat" }) == nil)
assert(patch_fn({ id = "navigation.channel:", key = "100" }) == nil)
