local transform
local settings = { enabled = true, size = "48", hyperlink = false }

astral = {
	i18n = { t = function(k) return k end },
	settings = {
		section = function() return { switch = function() end, choice = function() end } end,
		option = function(v, title) return { value = v, title = title } end,
		get = function(k, fb) if settings[k] ~= nil then return settings[k] end return fb end,
	},
	messages = { transform = function(cb) transform = cb end },
}

dofile(arg[1])
assert(transform("plain text") == "plain text")

local static_out = transform("hi <:wave:123456789012345678>")
assert(static_out == "hi https://cdn.discordapp.com/emojis/123456789012345678.webp?size=48&quality=lossless")

settings.hyperlink = true
settings.size = "64"
local anim_out = transform("<a:dance:123456789012345678>")
assert(anim_out == "[dance](https://cdn.discordapp.com/emojis/123456789012345678.gif?size=64&quality=lossless)")

settings.enabled = false
assert(transform("<:wave:123456789012345678>") == "<:wave:123456789012345678>")
