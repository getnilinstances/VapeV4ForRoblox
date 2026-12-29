local AutoCrate

AutoCrate = vape.Categories.Inventory:CreateModule({
	Name = 'AutoCrate',
	Function = function(callback)
		if callback then
			local opening, nextCrate = {skip = function() end}, function() end
			for _, upval in debug.getupvalues(sg.OpeningController.start) do
				if type(upval) == 'table' and rawget(upval, 'skip') then
					opening = upval
				elseif type(upval) == 'function' and debug.info(upval, 'n') == 'openNext' then
					nextCrate = upval
				end
			end

			repeat
				local match = replicatedStorage:FindFirstChild('Match')
				if match and match:GetAttribute('Phase') == 'ended' or sg.DeathScreen.showing() then
					nextCrate()
					opening.skip()
				end

				task.wait(0.1)
			until not AutoCrate.Enabled
		end
	end,
	Tooltip = 'Automatically open all crates.'
})