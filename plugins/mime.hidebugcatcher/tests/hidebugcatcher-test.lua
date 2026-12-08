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
			local key = (sel.label or sel.id) .. (sel.path or "")
			patches[key] = fn
		end,
	},
}

dofile(arg[1])

assert(patches["Bug Catcher Clyde, Bzzz! Found a bug? Tap to submit."]().hidden == true)
assert(patches["Bug Catcher Clyde, Bzzz! Found a bug? Tap to submit.^"]().hidden == true)
assert(patches["label:Bug Catcher Clyde"]().hidden == true)
assert(patches["label:Bug Catcher Clyde^"]().hidden == true)

enabled = false
assert(patches["Bug Catcher Clyde, Bzzz! Found a bug? Tap to submit."]() == nil)
assert(patches["Bug Catcher Clyde, Bzzz! Found a bug? Tap to submit.^"]() == nil)
assert(patches["label:Bug Catcher Clyde"]() == nil)
assert(patches["label:Bug Catcher Clyde^"]() == nil)
