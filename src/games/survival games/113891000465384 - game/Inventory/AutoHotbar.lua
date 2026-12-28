local AutoHotbar
local priority = {}

AutoHotbar = vape.Categories.Inventory:CreateModule({
	Name = 'AutoHotbar',
	Function = function(callback)
		if callback then
			repeat
				local invState = debug.getupvalue(sg.InventoryController.drop, 1)
				if invState then
					local clone = table.clone(invState.hotbar)
					table.sort(clone, function(a, b)
						local itemDef = a and sg.Items.byId[a.item] or {}
						local itemDefB = b and sg.Items.byId[b.item] or {}
						return (itemDef.rank or 0) > (itemDefB.rank or 0)
					end)

					for _, item in clone do
						if item then
							local itemDef = sg.Items.byId[item.item]
							local index = table.find(invState.hotbar, item)

							if index and itemDef.weapon and priority[itemDef.weapon.class] and index ~= priority[itemDef.weapon.class].Value then
								sg.InventoryController.swap(priority[itemDef.weapon.class].Value, index)
								break
							end
						end
					end

					table.clear(clone)
				end

				task.wait(0.2)
			until not AutoHotbar.Enabled
		end
	end,
	Tooltip = 'Automatically sort hotbar based on item rarity.'
})

for index, item in {'sword', 'dagger', 'spear', 'bow'} do
	priority[item] = AutoHotbar:CreateSlider({
		Name = item:sub(1, 1):upper()..item:sub(2)..' Slot',
		Min = 1,
		Max = 6,
		Default = index
	})
end
