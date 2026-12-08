local command, last_sheet

astral = {
	OptionType = { String = 3 },
	SheetItemType = { Heading = "heading", Text = "text" },
	i18n = { t = function(k) return k end },
	commands = { register = function(spec) command = spec end },
	ui = {
		sheet = function(spec) last_sheet = spec end,
		menu_action = function() end,
	},
	discord = {
		channel_guild = function(ch) return ch == "10" and "99" or nil end,
		guild = function(gid)
			if gid ~= "99" then return nil end
			return {
				id = "99",
				name = "Test",
				roles = {
					["99"] = { name = "@everyone", position = 0, permissions = 0xC00 },
					r1 = { name = "Mod", position = 5, permissions = 0x2000 },
				},
			}
		end,
		member = function(_gid, uid)
			return uid == "123" and { roles = { "r1" } } or nil
		end,
		user = function(uid) return { id = uid, username = "alice" } end,
	},
}

dofile(arg[1])
assert(command.execute({}, {}) == "NO_GUILD")
assert(command.execute({}, { channel_id = "10" }) == nil)
assert(last_sheet and #last_sheet.items >= 4 and last_sheet.items[1].text == "Mod")

assert(command.execute({ user_id = "999" }, { channel_id = "10" }) == "NO_MEMBER")
assert(command.execute({ user_id = "123" }, { channel_id = "10" }) == nil)
assert(last_sheet.items[1].text == "alice" and last_sheet.items[2].text:find("Manage Messages", 1, true))
