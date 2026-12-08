local patch_fn
local enabled = true

astral = {
	i18n = { t = function(k) return k end },
	settings = { switch = function() end, get = function() return enabled end },
	discord = {
		stored = function(_t, id)
			return id == "55" and { name = "local-delete-demo" } or nil
		end,
	},
	ui = {
		patch = function(sel, fn)
			assert(sel.id == "navigation.channel:")
			patch_fn = fn
		end,
	},
}

dofile(arg[1])
assert(patch_fn({ text = "general" }) == nil)
local out = patch_fn({ id = "navigation.channel:55" })
assert(out and out.label and out.label.text == "local delete demo")

enabled = false
assert(patch_fn({ id = "navigation.channel:55" }) == nil)
