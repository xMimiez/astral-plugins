local t = astral.i18n.t
local BATCH_SIZE = 100

local function collect_targets()
	local rows = astral.discord.stored_scan("channels", "", 200)
	local targets = {}
	for _, row in ipairs(type(rows) == "table" and rows or {}) do
		local ch = type(row) == "table" and row.value or nil
		if type(ch) == "table"
			and type(ch.guild_id) == "string" and ch.guild_id ~= ""
			and type(ch.id) == "string" and ch.id ~= ""
			and type(ch.last_message_id) == "string" and ch.last_message_id ~= ""
		then
			targets[#targets + 1] = {
				channel_id = ch.id,
				message_id = ch.last_message_id,
				read_state_type = 0,
			}
		end
	end
	return targets
end

local function ack_batches(targets, offset, had_error)
	if offset > #targets then
		astral.ui.toast(had_error and t("FAILED") or t("DONE", { count = #targets }))
		return
	end
	local batch = {}
	local stop = math.min(offset + BATCH_SIZE - 1, #targets)
	for i = offset, stop do
		batch[#batch + 1] = targets[i]
	end
	astral.discord.request({
		method = "POST",
		path = "/read-states/ack-bulk",
		body = { read_states = batch },
	}, function(res)
		local failed = had_error or type(res) ~= "table" or not res.ok
		ack_batches(targets, stop + 1, failed)
	end)
end

astral.commands.register({
	name = "readall",
	description = t("CMD_DESC"),
	execute = function()
		local targets = collect_targets()
		if #targets == 0 then
			return t("NOTHING")
		end
		astral.ui.sheet({
			title = t("TITLE"),
			items = {
				{ type = astral.SheetItemType.Text, text = t("CONFIRM", { count = #targets }) },
				{
					type = astral.SheetItemType.Buttons,
					buttons = {
						{ label = t("CONFIRM_BTN"), role = astral.ButtonRole.Destructive, action = "confirm" },
						{ label = t("CANCEL_BTN"), action = "cancel" },
					},
				},
			},
		}, function(event)
			if type(event) == "table" and event.action == "confirm" then
				ack_batches(targets, 1, false)
			end
			return true
		end)
	end,
})
