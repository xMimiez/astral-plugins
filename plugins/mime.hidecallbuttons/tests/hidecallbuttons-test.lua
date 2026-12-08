local patches = {}
local state = { hideVoice = true, hideVideo = false, hideProfile = true }

astral = {
	i18n = { t = function(k) return k end },
	settings = {
		section = function() return { switch = function() end } end,
		get = function(k) return state[k] end,
	},
	ui = {
		patch = function(sel, fn) patches[#patches + 1] = { sel = sel, fn = fn } end,
	},
}

dofile(arg[1])
assert(#patches == 8)
local voice_patch, video_patch, profile_patch
for _, p in ipairs(patches) do
	if p.sel.id == "dm.call" then voice_patch = p.fn end
	if p.sel.id == "dm.video" then video_patch = p.fn end
	if p.sel.label == "Voice Call" then profile_patch = p.fn end
end
assert(voice_patch().hidden == true)
assert(video_patch() == nil)
assert(profile_patch().hidden == true)
