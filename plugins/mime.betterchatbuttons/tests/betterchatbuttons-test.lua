local patches = {}
local state = { hideGift = true, hideVoice = false, hideApps = true, hideEmoji = false }

astral = {
	i18n = { t = function(k) return k end },
	settings = {
		section = function() return { switch = function() end } end,
		get = function(k, fb) if state[k] ~= nil then return state[k] end return fb end,
	},
	ui = { patch = function(sel, fn) patches[#patches + 1] = { sel = sel, fn = fn } end },
}

dofile(arg[1])
assert(#patches == 6)
local gift_fn, voice_fn
for _, p in ipairs(patches) do
	if p.sel.id == "composer.gift" then gift_fn = p.fn end
	if p.sel.id == "Record Voice Message" then voice_fn = p.fn end
end
assert(gift_fn().hidden == true)
assert(voice_fn() == nil)
