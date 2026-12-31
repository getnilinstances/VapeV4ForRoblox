local AutoQueue
local Mode
local State = 'idle'
local LastSend = 0

AutoQueue = vape.Categories.Utility:CreateModule({
	Name = 'AutoQueue',
	Function = function(callback)
		if callback then
			if not roble.remotes then
				return
			end
			AutoQueue:Clean(roble.remotes.QueueStatus.OnClientEvent:Connect(function(data)
				if type(data) == 'table' and data.t == 'queue_status' then
					State = data.status or 'idle'
				end
			end))
			AutoQueue:Clean(task.spawn(function()
				while AutoQueue.Enabled do
					local now = os.clock()
					if State ~= 'queued' and now - LastSend >= 3 then
						roble.sendRemote(roble.remotes.QueueJoin, envelope('queue_join', {
							mode = Mode.Value,
						}))
						LastSend = now
						State = 'requesting'
					end
					task.wait(1)
				end
			end))
		else
			State = 'idle'
		end
	end,
	Tooltip = 'Joins the queue automatically.'
})

Mode = AutoQueue:CreateDropdown({
	Name = 'Mode',
	List = {'chaos_clash', 'classic'},
	Default = 'chaos_clash',
	Function = function() end
})
