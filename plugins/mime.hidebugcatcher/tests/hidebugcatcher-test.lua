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

for _, key in ipairs({
	"Bug Catcher Clyde, Bzzz! Found a bug? Tap to submit.",
	"Bug Catcher Clyde, Bzzz! Found a bug? Tap to submit.^",
	"Bug Catcher Clyde, Bzzz! Found a bug? Tap to submit.^^",
	"label:Bug Catcher Clyde",
	"label:Bug Catcher Clyde^",
	"label:Bug Catcher Clyde^^",
}) do
	local p = patches[key]()
	assert(p and p.hidden == true and p.opacity == 0 and p.border_width == 0)
end

enabled = false
assert(patches["Bug Catcher Clyde, Bzzz! Found a bug? Tap to submit.^^"]() == nil)
assert(patches["label:Bug Catcher Clyde^^"]() == nil)
