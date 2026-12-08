local enabled = true
local patches = {}

astral = {
	i18n = { t = function(k) return k end },
	settings = {
		switch = function() end,
		get = function(k, def) if k == "enabled" then return enabled end return def end,
	},
	ui = {
		patch = function(sel, fn)
			patches[sel.label or sel.id] = fn
		end,
	},
}

dofile(arg[1])

assert(patches["Bug Catcher Clyde, Bzzz! Found a bug? Tap to submit."]().hidden == true)
assert(patches["label:Bug Catcher Clyde"]().hidden == true)

enabled = false
assert(patches["Bug Catcher Clyde, Bzzz! Found a bug? Tap to submit."]() == nil)
assert(patches["label:Bug Catcher Clyde"]() == nil)
