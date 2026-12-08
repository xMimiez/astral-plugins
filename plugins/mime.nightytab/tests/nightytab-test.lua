local open, configured_url, alert, sheet
astral = {
	i18n = { t = function(key) return key end },
	settings = {
		text = function(key, _, default) assert(key == "url" and default == "") end,
		get = function(key, default)
			assert(key == "url")
			return configured_url or default
		end,
		button = function(_, _, callback) open = callback end,
	},
	ui = {
		alert = function(_, message) alert = message end,
		build = { web = function(url) return { type = "web", url = url } end },
		sheet = function(spec) sheet = spec end,
	},
}

dofile(arg[1])
for _, bad in ipairs({ "", "http://example.com", "<h1>Panel</h1>", "https:///panel", "https://user@example.com", "https://example.com/panel name" }) do
	configured_url, alert = bad, nil
	open()
	assert(alert == "INVALID_URL" and not sheet)
end

configured_url, alert = " https://example.com:8443/panel ", nil
open()
assert(not alert and sheet.expanded)
assert(sheet.items[1].type == "web" and sheet.items[1].url == "https://example.com:8443/panel")
