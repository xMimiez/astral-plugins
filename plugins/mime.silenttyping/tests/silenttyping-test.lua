local intercept, command
local enabled = true

astral = {
	i18n = { t = function(k) return k end },
	settings = {
		switch = function() end,
		get = function(_k, _fb) return enabled end,
		set = function(_k, v) enabled = v end,
	},
	net = { intercept = function(spec) intercept = spec end },
	commands = { register = function(spec) command = spec end },
}

dofile(arg[1])
assert(intercept.method == "POST")
local blocked = intercept.request({})
assert(blocked and blocked.status == 204)

assert(command.execute() == "NOW_OFF" and enabled == false)
assert(intercept.request({}) == nil)

assert(command.execute() == "NOW_ON" and enabled == true)
assert(intercept.request({}).status == 204)
