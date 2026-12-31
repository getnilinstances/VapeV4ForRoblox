local AutoBuy
local Item
local Delay
local ItemIds = {}

local Items = {}
if shopData and shopData.Items then
	for id, item in shopData.Items do
		if type(id) == 'number' and type(item) == 'table' and type(item.name) == 'string' and (item.price or 0) > 0 then
			table.insert(Items, {
				id = id,
				name = item.name,
				price = item.price,
			})
		end
	end
	table.sort(Items, function(a, b)
		if a.price == b.price then
			return a.name < b.name
		end
		return a.price < b.price
	end)
end
local Names = {}
for i, v in ipairs(Items) do
	Names[i] = v.name
	ItemIds[v.name] = v.id
end

AutoBuy = vape.Categories.Utility:CreateModule({
	Name = 'AutoBuy',
	Function = function(callback)
		if callback then
			AutoBuy:Clean(task.spawn(function()
				while AutoBuy.Enabled do
					local itemId = ItemIds[Item.Value] or nil
					if itemId and roble.canBuy(itemId) then
						roble.send({
							type = 'buy',
							item = itemId,
						})
					end
					task.wait(Delay.Value)
				end
			end))
		end
	end,
	Tooltip = 'Buys the selected item whenever you can afford it.'
})

Item = AutoBuy:CreateDropdown({
	Name = 'Item',
	List = Names,
	Default = Names[1],
	Function = function() end
})
Delay = AutoBuy:CreateSlider({
	Name = 'Delay',
	Default = 0.5,
	Min = 0.1,
	Max = 2,
	Decimal = 10,
	Suffix = 's',
	Function = function() end
})
