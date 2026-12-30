local SilentAim
local Target
local Mode
local Range
local HitChance
local HeadshotChance
local Prediction
local PredictionTime
local CircleColor
local CircleTransparency
local CircleFilled
local CircleObject
local rand = Random.new()
local ProjectileRaycast = RaycastParams.new()
ProjectileRaycast.RespectCanCollide = true

local function getMousePosition()
	if inputService.TouchEnabled then
		return gameCamera.ViewportSize / 2
	end

	return inputService:GetMouseLocation()
end

local function getTarget(origin, limit)
	if rand.NextNumber(rand, 0, 100) > HitChance.Value then
		return
	end

	local targetPart = (rand.NextNumber(rand, 0, 100) < HeadshotChance.Value) and 'Head' or 'RootPart'
	local entity = entitylib['Entity'..Mode.Value]({
		Range = Mode.Value == 'Position' and math.min(Range.Value, limit) or Range.Value,
		RangePosition = limit,
		Wallcheck = Target.Walls.Enabled and sg.Hand.exclusions() or nil,
		Part = targetPart,
		Origin = origin,
		Players = Target.Players.Enabled,
		NPCs = Target.NPCs.Enabled
	})

	if entity then
		targetinfo.Targets[entity] = os.clock() + 1
	end

	return entity, entity and entity[targetPart], origin
end

local function Hook(...)
	if debug.info(5, 'n') == 'launch' then
		local res = table.pack(oldaim(...))
		local proj = debug.getstack(5, 6)
		local entity, targetPart = getTarget(res[1], ...)

		if entity then
			ProjectileRaycast.FilterDescendantsInstances = {gameCamera, entity.Character}
			ProjectileRaycast.CollisionGroup = targetPart.CollisionGroup

			local calc = prediction.SolveTrajectory(res[1], proj.speed, math.abs(proj.gravity), targetPart.Position, Prediction.Enabled and VelocityTracker:Get(entity.RootPart, PredictionTime.Value) or targetPart.AssemblyLinearVelocity, workspace.Gravity, entity.HipHeight, nil, ProjectileRaycast)
			if calc then
				res[2] = CFrame.lookAt(res[1], calc).LookVector * res[2].Magnitude
			end
		end

		return unpack(res, 1, res.n)
	end
end

SilentAim = vape.Categories.Combat:CreateModule({
	Name = 'SilentAim',
	Function = function(callback)
		if CircleObject then
			CircleObject.Visible = callback and Mode.Value == 'Mouse'
		end

		if callback then
			AimHook:Add('SilentAim', Hook, 2)

			repeat
				if CircleObject then
					CircleObject.Position = getMousePosition()
				end

				task.wait()
			until not SilentAim.Enabled
		else
			AimHook:Remove('SilentAim')
		end
	end,
	Tooltip = 'Silently adjusts your projectile aim towards the enemy'
})
Target = SilentAim:CreateTargets({
	Players = true,
	NPCs = true
})
Mode = SilentAim:CreateDropdown({
	Name = 'Mode',
	List = {'Mouse', 'Position'},
	Function = function(val)
		if CircleObject then
			CircleObject.Visible = SilentAim.Enabled and val == 'Mouse'
		end
	end,
	Tooltip = 'Mouse - Checks for entities near the mouses position\nPosition - Checks for entities near the local character'
})
Range = SilentAim:CreateSlider({
	Name = 'Range',
	Min = 1,
	Max = 1500,
	Default = 150,
	Function = function(val)
		if CircleObject then
			CircleObject.Radius = val
		end
	end,
	Suffix = function(val)
		return val == 1 and 'stud' or 'studs'
	end
})
HitChance = SilentAim:CreateSlider({
	Name = 'Hit Chance',
	Min = 0,
	Max = 100,
	Default = 85,
	Suffix = '%'
})
HeadshotChance = SilentAim:CreateSlider({
	Name = 'Headshot Chance',
	Min = 0,
	Max = 100,
	Default = 65,
	Suffix = '%'
})
Prediction = SilentAim:CreateToggle({
	Name = 'Velocity prediction',
	Function = function(callback)
		PredictionTime.Object.Visible = callback
	end
})
PredictionTime = SilentAim:CreateSlider({
	Name = 'Prediction time',
	Min = 0,
	Max = 0.5,
	Default = 0.15,
	Decimal = 100,
	Visible = false,
	Darker = true
})
SilentAim:CreateToggle({
	Name = 'Range Circle',
	Function = function(callback)
		if callback then
			CircleObject = Drawing.new('Circle')
			CircleObject.Filled = CircleFilled.Enabled
			CircleObject.Color = Color3.fromHSV(CircleColor.Hue, CircleColor.Sat, CircleColor.Value)
			CircleObject.Position = vape.gui.AbsoluteSize / 2
			CircleObject.Radius = Range.Value
			CircleObject.NumSides = 100
			CircleObject.Transparency = 1 - CircleTransparency.Value
			CircleObject.Visible = SilentAim.Enabled and Mode.Value == 'Mouse'
		else
			pcall(function()
				CircleObject.Visible = false
				CircleObject:Remove()
			end)
		end
		CircleColor.Object.Visible = callback
		CircleTransparency.Object.Visible = callback
		CircleFilled.Object.Visible = callback
	end
})
CircleColor = SilentAim:CreateColorSlider({
	Name = 'Circle Color',
	Function = function(hue, sat, val)
		if CircleObject then
			CircleObject.Color = Color3.fromHSV(hue, sat, val)
		end
	end,
	Darker = true,
	Visible = false
})
CircleTransparency = SilentAim:CreateSlider({
	Name = 'Transparency',
	Min = 0,
	Max = 1,
	Decimal = 10,
	Default = 0.5,
	Function = function(val)
		if CircleObject then
			CircleObject.Transparency = 1 - val
		end
	end,
	Darker = true,
	Visible = false
})
CircleFilled = SilentAim:CreateToggle({
	Name = 'Circle Filled',
	Function = function(callback)
		if CircleObject then
			CircleObject.Filled = callback
		end
	end,
	Darker = true,
	Visible = false
})