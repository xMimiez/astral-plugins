local t = astral.i18n.t
local build = astral.ui.build
local PRESETS = "https://decor.fieryflames.dev/api/decorations/presets"
local CDN = "https://ugc.decor.fieryflames.dev/"
local PAGE_SIZE = 12

local function browse()
	local page = 1
	local entries = {}
	local closed = false
	local sheet
	local function update(items)
		sheet:update({ title = t("TITLE"), items = items, expanded = true })
	end
	local function render_page()
		local pages = math.ceil(#entries / PAGE_SIZE)
		local items = { build.text(t("PAGE", { page = page, pages = pages })) }
		for index = (page - 1) * PAGE_SIZE + 1, math.min(page * PAGE_SIZE, #entries) do
			local entry = entries[index]
			items[#items + 1] = build.row({ spacing = 12 }, {
				build.image(entry.url, { width = 48, height = 48 }),
				build.column({ grow = true }, { build.text(entry.name), build.text(entry.preset) }),
			})
		end
		items[#items + 1] = build.buttons({
			{ label = t("PREVIOUS"), action = "previous", disabled = page == 1 },
			{ label = t("NEXT"), action = "next", disabled = page == pages },
		})
		update(items)
	end
	sheet = astral.ui.sheet({
		title = t("TITLE"), items = { build.text(t("LOADING")) }, expanded = true,
	}, function(action)
		if action == "closed" then
			closed = true
		elseif action == "previous" and page > 1 then
			page = page - 1
			render_page()
		elseif action == "next" and page * PAGE_SIZE < #entries then
			page = page + 1
			render_page()
		end
	end)
	astral.net.request({ url = PRESETS, timeout_ms = 10000 }, function(response)
		if closed then
			return
		end
		local presets = response.status == 200 and astral.json.decode(response.body or "")
		if type(presets) ~= "table" then
			update({ build.text(t("FAILED")) })
			return
		end
		for _, preset in ipairs(presets) do
			if type(preset) == "table" and type(preset.name) == "string" and type(preset.decorations) == "table" then
				for _position, decoration in ipairs(preset.decorations) do
					local hash = type(decoration) == "table" and decoration.hash
					local name = type(decoration) == "table" and decoration.alt
					if type(hash) == "string" and #hash == 32 and hash:match("^%x+$") and type(name) == "string" then
						entries[#entries + 1] = { name = name, preset = preset.name, url = CDN .. hash .. ".png" }
					end
				end
			end
		end
		if #entries == 0 then
			update({ build.text(t("EMPTY")) })
		else
			render_page()
		end
	end)
end

astral.settings.button("browse", t("BROWSE"), browse)
