local enabled = true
local now_ms = 10000
local screenshot_cb = nil
local patches = {}

astral = {
	i18n = { t = function(k) return k end },
	settings = {
		switch = function() end,
		get = function(k, def) if k == "enabled" then return enabled end return def end,
	},
	time = {
		now_ms = function() return now_ms end,
	},
	events = {
		on = function(name, fn)
			if name == "app.screenshot" then
				screenshot_cb = fn
			end
		end,
	},
	ui = {
		patch = function(sel, fn)
			patches[sel.id or sel.label] = fn
		end,
	},
}

dofile(arg[1])

assert(screenshot_cb ~= nil)
assert(patches["in-app-notification"]({ text = "Normal message" }) == nil)
assert(patches["in-app-notification"]({ text = "Bug Catcher Clyde" }).hidden == true)
assert(patches["in-app-notification"]({ label = "Bzzz! Found a bug? Tap to submit." }).hidden == true)
assert(patches["Bug Catcher Clyde"]().hidden == true)
assert(patches["bug-reporter"]().hidden == true)

screenshot_cb()
now_ms = 11500
assert(patches["in-app-notification"]({}) .hidden == true)

now_ms = 15000
assert(patches["in-app-notification"]({}) == nil)

enabled = false
now_ms = 10500
assert(patches["in-app-notification"]({ text = "Bug Catcher Clyde" }) == nil)
assert(patches["Bug Catcher Clyde"]() == nil)
assert(patches["bug-reporter"]() == nil)
