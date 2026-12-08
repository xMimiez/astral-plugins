local t = astral.i18n.t

local section = astral.settings.section(t("SECTION"))
section:switch("hideGift", t("GIFT"), true)
section:switch("hideVoice", t("VOICE"), false)
section:switch("hideApps", t("APPS"), false)
section:switch("hideEmoji", t("EMOJI"), false)

local RULES = {
	{ key = "hideGift", default = true, ids = { "composer.gift" } },
	{ key = "hideVoice", default = false, ids = { "Record Voice Message" } },
	{ key = "hideApps", default = false, ids = { "composer.apps" }, labels = { "Apps" } },
	{ key = "hideEmoji", default = false, ids = { "composer.emoji" }, labels = { "Open emoji picker" } },
}

for _r, rule in ipairs(RULES) do
	local fn = function()
		return astral.settings.get(rule.key, rule.default) and { hidden = true } or nil
	end
	for _, id in ipairs(rule.ids or {}) do
		astral.ui.patch({ id = id }, fn)
	end
	for _, label in ipairs(rule.labels or {}) do
		astral.ui.patch({ label = label }, fn)
	end
end
