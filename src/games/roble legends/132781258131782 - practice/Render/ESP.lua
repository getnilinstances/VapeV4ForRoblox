local ESP
local Heroes
local Minions
local Monsters
local Towers
local Summons
local Teammates
local Names
local Health
local Distance
local Bush
local MaxDistance
local Scale
local Color
local Folder
local Pool = {}
local Active = {}

local function acquire()
	local obj = table.remove(Pool)
	if obj then
		return obj
	end

	local part = Instance.new('Part')
	part.Name = 'ESP'
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(0.5, 0.5, 0.5)
	part.Parent = Folder

	local gui = Instance.new('BillboardGui')
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Size = UDim2.fromOffset(150, 50)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
	gui.Parent = part

	local name = Instance.new('TextLabel')
	name.BackgroundTransparency = 1
	name.BorderSizePixel = 0
	name.Size = UDim2.new(1, 0, 0, 18)
	name.Font = Enum.Font.SourceSansBold
	name.TextSize = 14
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.4
	name.TextXAlignment = Enum.TextXAlignment.Center
	name.Parent = gui

	local bar = Instance.new('Frame')
	bar.BackgroundColor3 = Color3.new(0, 0, 0)
	bar.BackgroundTransparency = 0.4
	bar.BorderSizePixel = 0
	bar.Position = UDim2.new(0.5, -25, 0, 22)
	bar.Size = UDim2.fromOffset(50, 4)
	bar.Parent = gui

	local fill = Instance.new('Frame')
	fill.BackgroundColor3 = Color3.new(0.3, 1, 0.3)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.Parent = bar

	obj = {
		Part = part,
		Gui = gui,
		Name = name,
		Bar = bar,
		Fill = fill,
	}
	return obj
end

ESP = vape.Categories.Render:CreateModule({
	Name = 'ESP',
	Function = function(callback)
		if callback then
			if not w then
				return
			end

			Folder = Instance.new('Folder')
			Folder.Name = 'ESP'
			Folder.Parent = workspace

			ESP:Clean(runService.RenderStepped:Connect(function()
				local count = 0
				local own = roble.ownId and roble.rows[roble.ownId] or nil
				local ox = own and own[w.X] or nil
				local oz = own and own[w.Z] or nil
				for id, row in roble.rows do
					local x = row[w.X]
					local z = row[w.Z]
					if not x or not z or x < -900 or z < -900 then
						continue
					end
					if row[w.ALIVE] ~= 1 then
						continue
					end
					local kind = row[w.KIND]
					local show = kind == 'hero' and Heroes.Enabled or kind == 'minion' and Minions.Enabled or kind == 'monster' and Monsters.Enabled or (kind == 'tower' or kind == 'main_tower') and Towers.Enabled or kind == 'summon' and Summons.Enabled
					if not show then
						continue
					end
					local enemy = roble.isEnemy(row)
					if not enemy and not Teammates.Enabled then
						continue
					end
					local bushId = row[w.BUSH]
					if enemy and not Bush.Enabled and bushId and bushId >= 0 then
						continue
					end
					local dist
					if ox then
						dist = math.sqrt((x - ox) * (x - ox) + (z - oz) * (z - oz)) * roble.studs
					end
					if dist and MaxDistance.Value > 0 and dist > MaxDistance.Value then
						continue
					end

					count = count + 1
					local obj = Active[count]
					if not obj then
						obj = acquire()
						Active[count] = obj
					end
					obj.Gui.Visible = true
					obj.Part.Position = roble.pos(row)
					local offset = kind == 'hero' and 2.6 or kind == 'minion' and 1.7 or kind == 'monster' and 1.7 or kind == 'summon' and 1.7 or kind == 'main_tower' and 7 or 5.5
					obj.Gui.StudsOffsetWorldSpace = Vector3.new(0, offset * Scale.Value, 0)
					obj.Name.TextColor3 = enemy and Color3.fromHSV(Color.Hue, Color.Sat, Color.Value) or roble.teamColor(row)
					local text = Names.Enabled and roble.nameOf(row) or ''
					if text ~= '' and Distance.Enabled and dist then
						text = text .. ' [' .. math.round(dist) .. ']'
					end
					obj.Name.Text = text
					local maxHp = row[w.MAXHP] or 0
					local hp = row[w.HP] or 0
					if Health.Enabled and maxHp > 0 then
						obj.Bar.Visible = true
						local fraction = math.clamp(hp / maxHp, 0, 1)
						obj.Fill.Size = UDim2.new(fraction, 0, 1, 0)
						obj.Fill.BackgroundColor3 = enemy and Color3.fromHSV(Color.Hue, Color.Sat, Color.Value) or Color3.fromRGB(80, 255, 90)
					else
						obj.Bar.Visible = false
					end
				end
				for i = count + 1, #Active do
					Active[i].Gui.Visible = false
					Active[i] = nil
				end
			end))

			ESP:Clean(function()
				for _, obj in Active do
					obj.Gui.Visible = false
				end
				table.clear(Active)
				table.clear(Pool)
				if Folder then
					Folder:Destroy()
					Folder = nil
				end
			end)
		end
	end,
	Tooltip = 'Renders enemies through walls.'
})

Heroes = ESP:CreateToggle({
	Name = 'Heroes',
	Default = true,
	Function = function() end
})
Minions = ESP:CreateToggle({
	Name = 'Minions',
	Default = true,
	Function = function() end
})
Monsters = ESP:CreateToggle({
	Name = 'Monsters',
	Default = true,
	Function = function() end
})
Towers = ESP:CreateToggle({
	Name = 'Towers',
	Default = true,
	Function = function() end
})
Summons = ESP:CreateToggle({
	Name = 'Summons',
	Default = false,
	Function = function() end
})
Teammates = ESP:CreateToggle({
	Name = 'Teammates',
	Default = false,
	Function = function() end,
	Tooltip = 'Also renders players on your team.'
})
Names = ESP:CreateToggle({
	Name = 'Names',
	Default = true,
	Function = function() end
})
Health = ESP:CreateToggle({
	Name = 'Health',
	Default = true,
	Function = function() end
})
Distance = ESP:CreateToggle({
	Name = 'Distance',
	Default = true,
	Function = function() end
})
Bush = ESP:CreateToggle({
	Name = 'Reveal Bush',
	Default = true,
	Function = function() end,
	Tooltip = 'Shows enemies hidden inside bushes.'
})
MaxDistance = ESP:CreateSlider({
	Name = 'Max Distance',
	Default = 0,
	Min = 0,
	Max = 400,
	Decimal = 0,
	Suffix = 'studs',
	Function = function() end,
	Tooltip = '0 disables the limit.'
})
Scale = ESP:CreateSlider({
	Name = 'Scale',
	Default = 1,
	Min = 0.5,
	Max = 2,
	Decimal = 10,
	Function = function() end
})
Color = ESP:CreateColorSlider({
	Name = 'Enemy Color',
	Function = function() end
})
