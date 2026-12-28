local AutoCrate

AutoCrate = vape.Categories.Inventory:CreateModule({
	Name = 'AutoCrate',
	Function = function(callback)
		if callback then
			local opening = debug.getupvalue(sg.OpeningController.start, 1)
			local nextCrate = debug.getupvalue(sg.OpeningController.start, 4)

			repeat
				nextCrate()
				opening.skip()
				task.wait(0.1)
			until not AutoCrate.Enabled
		end
	end,
	Tooltip = 'Automatically open all crates.'
})