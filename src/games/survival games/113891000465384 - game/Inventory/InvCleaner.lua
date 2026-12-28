local InvCleaner
local List
local DropWeapons
local DropFood

InvCleaner = vape.Categories.Inventory:CreateModule({
	Name = 'InvCleaner',
	Function = function(callback)
		if callback then
			repeat
				local invState = debug.getupvalue(sg.InventoryController.drop, 1)
				if invState then
					local best = {}
					for index, item in invState.hotbar do
						if item then
							local doDrop = table.find(List.ListEnabled, item.item)
							if DropWeapons.Enabled then
								local itemDef = sg.Items.byId[item.item]
								if itemDef.weapon then
									if itemDef.rank <= (best[itemDef.weapon.class] or 0) then
										doDrop = true
									else
										best[itemDef.weapon.class] = itemDef.rank
									end
								end
							end

							if doDrop then
								sg.InventoryController.drop(index)
							end
						end
					end

					if DropFood.Enabled then
						local clone = table.clone(invState.hotbar)
						local found = {}
						table.sort(clone, function(a, b)
							return (a and a.count or 0) > (b and b.count or 0)
						end)

						for _, item in clone do
							if item then
								local itemDef = sg.Items.byId[item.item]
								if itemDef.food and not itemDef.food.instant then
									if table.find(found, item.item) then
										local index = table.find(invState.hotbar, item)
										if index then
											sg.InventoryController.drop(index)
										end
									else
										table.insert(found, item.item)
									end
								end
							end
						end

						table.clear(clone)
						table.clear(found)
					end
				end

				task.wait(0.05)
			until not InvCleaner.Enabled
		end
	end,
	Tooltip = 'Clean out unwanted items from your inventory.'
})
List = InvCleaner:CreateTextList({
	Name = 'Blacklist',
	Default = {'blowgun', 'snowball', 'mine', 'hide_bush', 'bear_trap'}
})
DropWeapons = InvCleaner:CreateToggle({
	Name = 'Drop Weapons',
	Default = true,
	Tooltip = 'Drop duplicate weapons.'
})
DropFood = InvCleaner:CreateToggle({
	Name = 'Drop Food',
	Default = true,
	Tooltip = 'Drop duplicate food.'
})