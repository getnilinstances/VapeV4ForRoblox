local run = function(func)
	func()
end
local cloneref = cloneref or function(obj)
	return obj
end

local vapeEvents = setmetatable({}, {
	__index = function(self, index)
		self[index] = Instance.new('BindableEvent')
		return self[index]
	end
})

local playersService = cloneref(game:GetService('Players'))
local inputService = cloneref(game:GetService('UserInputService'))
local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))
local replicatedFirst = cloneref(game:GetService('ReplicatedFirst'))
local collectionService = cloneref(game:GetService('CollectionService'))
local textChatService = cloneref(game:GetService('TextChatService'))
local runService = cloneref(game:GetService('RunService'))
local guiService = cloneref(game:GetService('GuiService'))
local coreGui = cloneref(game:GetService('CoreGui'))
local contextActionService = cloneref(game:GetService('ContextActionService'))

local gameCamera = workspace.CurrentCamera
local lplr = playersService.LocalPlayer
local vape = shared.vape
local entitylib = vape.Libraries.entity
local whitelist = vape.Libraries.whitelist
local prediction = vape.Libraries.prediction
local targetinfo = vape.Libraries.targetinfo
local sessioninfo = vape.Libraries.sessioninfo
local getfontbounds = vape.Libraries.getfontbounds

local sg = {}
local AimHook = {Hooks = {}}
local VelocityTracker = {Entries = setmetatable({}, {__mode = 'k'})}
local clickQueue = {}
local clickThread = nil
local didEnd = false
local oldaim

local function canClickButton(target)
	if (not target.Visible) and (not guiService.MenuIsOpen) then
		return false
	end

	local pos = target.AbsolutePosition + target.AbsoluteSize / 2
	if gethui and gethui():IsA('BasePlayerGui') then
		for _, obj in gethui():GetGuiObjectsAtPosition(pos.X, pos.Y) do
			if obj:IsA('GuiButton') then
				return obj == target
			end
		end
	end

	for _, obj in coreGui:GetGuiObjectsAtPosition(pos.X, pos.Y) do
		if obj:IsA('GuiButton') then
			return obj == target
		end
	end

	for _, obj in lplr.PlayerGui:GetGuiObjectsAtPosition(pos.X, pos.Y) do
		if obj:IsA('GuiButton') then
			return obj == target
		end
	end

	return false
end

local function clickButton(obj)
	if not (obj and obj:IsA('TextButton')) then
		return
	end

	if not table.find(clickQueue, obj) then
		table.insert(clickQueue, obj)

		if not clickThread then
			task.spawn(function()
				clickThread = coroutine.running()

				repeat
					local i, button = next(clickQueue)
					if i then
						table.remove(clickQueue, i)

						if canClickButton(button) then
							local cPos = (button.AbsolutePosition + button.AbsoluteSize / 2) + guiService:GetGuiInset()

							if inputService.TouchEnabled then
								vim:SendTouchEvent(0, 0, cPos.X, cPos.Y)
								vim:SendTouchEvent(0, 2, cPos.X, cPos.Y)
							else
								vim:SendMouseButtonEvent(cPos.X, cPos.Y, 0, true, gui, 0)
								vim:SendMouseButtonEvent(cPos.X, cPos.Y, 0, false, gui, 0)
							end

							task.wait(0.016)
						end
					else
						clickThread = nil
						break
					end
				until false
			end)
		end
	end
end

local function getCaller()
	for i = 1, 7 do
		if debug.validlevel(i) and not isexecutorclosure(debug.info(i, 'f')) then
			return debug.info(i, 'ns')
		end
	end
end

local function hideStack()
	if setstackhidden then
		local ffunctions = {debug.info(1, 'f'), debug.info(2, 'f'), debug.info(3, 'f'), debug.info(4, 'f'), debug.info(5, 'f')}
		for _, func in ffunctions do
			if isexecutorclosure(func) then
				setstackhidden(func, true)
			end
		end

		table.clear(ffunctions)
	end
end

local function isFriend(plr, recolor)
	if vape.Categories.Friends.Options['Use friends'].Enabled then
		local friend = table.find(vape.Categories.Friends.ListEnabled, plr.Name) and true
		if recolor then
			friend = friend and vape.Categories.Friends.Options['Recolor visuals'].Enabled
		end
		return friend
	end
	return nil
end

local function isTarget(plr)
	return table.find(vape.Categories.Targets.ListEnabled, plr.Name) and true
end

local function notif(...)
	return vape:CreateNotification(...)
end

local function removeTags(str)
	str = str:gsub('<br%s*/>', '\n')
	return (str:gsub('<[^<>]->', ''))
end

local function safeget(...)
	local args = {...}
	local obj = table.remove(args, 1)

	for index, dir in args do
		obj = rawget(obj, dir)

		if not obj then
			return nil
		end
	end

	return obj
end

local function getTableSize(tab)
	local ind = 0
	for _ in tab do ind += 1 end
	return ind
end

local SpeedMethods
local SpeedMethodList = {'Velocity'}
SpeedMethods = {
	Velocity = function(options, moveDirection)
		local root = entitylib.character.RootPart
		root.AssemblyLinearVelocity = (moveDirection * options.Value.Value) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
	end,
	Impulse = function(options, moveDirection)
		local root = entitylib.character.RootPart
		local diff = ((moveDirection * options.Value.Value) - root.AssemblyLinearVelocity) * Vector3.new(1, 0, 1)
		if diff.Magnitude > (moveDirection == Vector3.zero and 10 or 2) then
			root:ApplyImpulse(diff * root.AssemblyMass)
		end
	end,
	CFrame = function(options, moveDirection, dt)
		local root = entitylib.character.RootPart
		local dest = (moveDirection * math.max(options.Value.Value - entitylib.character.Humanoid.WalkSpeed, 0) * dt)
		if options.WallCheck.Enabled then
			options.rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera}
			options.rayCheck.CollisionGroup = root.CollisionGroup
			local ray = workspace:Raycast(root.Position, dest, options.rayCheck)
			if ray then
				dest = ((ray.Position + ray.Normal) - root.Position)
			end
		end
		root.CFrame += dest
	end,
	TP = function(options, moveDirection)
		if options.TPTiming < os.clock() then
			options.TPTiming = os.clock() + options.TPFrequency.Value
			SpeedMethods.CFrame(options, moveDirection, 1)
		end
	end,
	WalkSpeed = function(options)
		if not options.WalkSpeed then options.WalkSpeed = entitylib.character.Humanoid.WalkSpeed end
		entitylib.character.Humanoid.WalkSpeed = options.Value.Value
	end,
	Pulse = function(options, moveDirection)
		local root = entitylib.character.RootPart
		local dt = math.max(options.Value.Value - entitylib.character.Humanoid.WalkSpeed, 0)
		dt = dt * (1 - math.min((os.clock() % (options.PulseLength.Value + options.PulseDelay.Value)) / options.PulseLength.Value, 1))
		root.AssemblyLinearVelocity = (moveDirection * (entitylib.character.Humanoid.WalkSpeed + dt)) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
	end
}

for name in SpeedMethods do
	if not table.find(SpeedMethodList, name) then
		table.insert(SpeedMethodList, name)
	end
end

local frictionTable, oldfrict = {}, {}
local function updateVelocity()
	if getTableSize(frictionTable) > 0 then
		if entitylib.isAlive then
			for _, part in entitylib.character.Character:GetChildren() do
				if part:IsA('BasePart') and part.Name ~= 'HumanoidRootPart' and not oldfrict[part] then
					oldfrict[part] = part.CustomPhysicalProperties or 'none'
					part.CustomPhysicalProperties = PhysicalProperties.new(0.0001, 0.2, 0.5, 1, 1)
				end
			end
		end
	else
		for part, data in oldfrict do
			part.CustomPhysicalProperties = data ~= 'none' and data or nil
		end

		table.clear(oldfrict)
	end
end

local function argCheck(expected, ...)
	if select('#', ...) > #expected then
		return false
	end

	for index, value in {...} do
		if not table.find(expected[index], typeof(value)) then
			return false
		end
	end

	return true
end

run(function()
	local function waitForChildOfType(obj, name, timeout, prop, namecheck)
		local expireTime = os.clock() + timeout

		repeat
			local result = prop and obj[name] or obj:FindFirstChildWhichIsA(name)
			if result and namecheck then
				if result.Name ~= namecheck then
					result = nil
				end
			end

			if result then
				return cloneref(result)
			end

			task.wait()
		until expireTime < os.clock()
	end

	entitylib.getUpdateConnections = function(entity)
		local hum = entity.Humanoid
		return {
			hum:GetPropertyChangedSignal('Health'),
			hum:GetPropertyChangedSignal('MaxHealth'),
			entity.Character:GetAttributeChangedSignal('Armor'),
			{
				Connect = function()
					entity.Friend = entity.Player and isFriend(entity.Player) or nil
					entity.Target = entity.Player and isTarget(entity.Player) or nil
					return {
						Disconnect = function() end
					}
				end
			}
		}
	end

	entitylib.targetCheck = function(entity)
		if entity.NPC then return true end
		if isFriend(entity.Player) then return false end
		if not select(2, whitelist:get(entity.Player)) then return false end
		return true
	end

	entitylib.isVulnerable = function(entity)
		return entity.Health > 0 and not entity.Character.FindFirstChildWhichIsA(entity.Character, 'ForceField')
	end

	entitylib.addEntity = function(char, plr, teamfunc, spawntime)
		if not char then
			return
		end

		entitylib.EntityThreads[char] = task.spawn(function()
			local hum = waitForChildOfType(char, 'Humanoid', 10)
			local humrootpart = hum and waitForChildOfType(hum, 'RootPart', workspace.StreamingEnabled and math.huge or 10, true, 'HumanoidRootPart')
			local head = cloneref(char:WaitForChild('Head', 10) or humrootpart or workspace)

			if hum and humrootpart then
				local entity = {
					Connections = {},
					Character = char,
					Health = hum.Health + (char:GetAttribute('Armor') or 0),
					Head = head,
					Humanoid = hum,
					HumanoidRootPart = humrootpart,
					HipHeight = hum.HipHeight + (humrootpart.Size.Y / 2) + (hum.RigType == Enum.HumanoidRigType.R6 and 2 or 0),
					MaxHealth = hum.MaxHealth,
					NPC = plr == nil,
					Player = plr,
					RootPart = humrootpart,
					SpawnTime = spawntime or 0,
					TeamCheck = teamfunc
				}

				if plr == lplr then
					entitylib.character = entity
					entitylib.isAlive = true
					entitylib.Events.LocalAdded:Fire(entity)
				else
					entity.Targetable = entitylib.targetCheck(entity)

					for _, connection in entitylib.getUpdateConnections(entity) do
						table.insert(entity.Connections, connection:Connect(function()
							entity.Health = hum.Health + (char:GetAttribute('Armor') or 0)
							entity.MaxHealth = hum.MaxHealth
							entitylib.Events.EntityUpdated:Fire(entity)
						end))
					end

					table.insert(entitylib.List, entity)
					entitylib.Events.EntityAdded:Fire(entity)
				end
			end

			entitylib.EntityThreads[char] = nil
		end)
	end

	local oldstart = entitylib.start
	local function customEntity(entity)
		local plr = playersService:GetPlayerByUserId(entity:GetAttribute('UserId'))
		if plr == nil then
			entitylib.addEntity(entity, plr)
		end
	end

	entitylib.start = function()
		oldstart()
		if entitylib.Running then
			for _, entity in collectionService:GetTagged('Contestant') do
				customEntity(entity)
			end

			table.insert(entitylib.Connections, collectionService:GetInstanceAddedSignal('Contestant'):Connect(customEntity))
			table.insert(entitylib.Connections, collectionService:GetInstanceRemovedSignal('Contestant'):Connect(function(entity)
				local plr = playersService:GetPlayerByUserId(entity:GetAttribute('UserId'))
				if plr == nil then
					entitylib.removeEntity(entity)
				end
			end))
		end
	end
end)
entitylib.start()

run(function()
	if not replicatedFirst:GetAttribute('BootDone') then
		repeat
			task.wait()
		until replicatedFirst:GetAttribute('BootDone') or vape.Loaded == nil

		if vape.Loaded == nil then
			return
		end
	end

	sg = setmetatable({
		OpeningController = require(replicatedStorage.Client.Controllers.OpeningController),
		Hand = require(lplr.PlayerScripts.Client.Combat.Hand),
		Sprint = require(lplr.PlayerScripts.Client.Combat.Sprint),
		Slide = require(lplr.PlayerScripts.Client.Combat.Slide),
		Melee = require(lplr.PlayerScripts.Client.Combat.Melee),
		Feedback = require(lplr.PlayerScripts.Client.Combat.Feedback),
		Flight = require(lplr.PlayerScripts.Client.Combat.Flight),
		Input = require(lplr.PlayerScripts.Client.Combat.Input),
		Hand = require(lplr.PlayerScripts.Client.Combat.Hand),
		Playback = require(lplr.PlayerScripts.Client.Chest.Playback),
		Again = require(lplr.PlayerScripts.Client.Match.Again),
		DeathScreen = require(lplr.PlayerScripts.Client.Match.DeathScreen),
		Reveal = require(replicatedStorage.Shared.Logic.Reveal),
		Projectile = require(replicatedStorage.Shared.Logic.Projectile),
		Strike = require(replicatedStorage.Shared.Logic.Strike),
		Items = require(replicatedStorage.Shared.Config.Items)
	}, {
		__index = function(self, index)
			local controller = lplr.PlayerScripts.Client.Controllers:FindFirstChild(index)
			if controller then
				rawset(self, index, require(controller))
				return rawget(self, index)
			end
		end
	})

	local kills = sessioninfo:AddItem('Kills')
	local deaths = sessioninfo:AddItem('Deaths')
	local games = sessioninfo:AddItem('Games')
	local wins = sessioninfo:AddItem('Wins')
	local robux = sessioninfo:AddItem('Robux Donated')

	vape:Clean(task.delay(1, function()
		games:Increment()
	end))

	vape:Clean(replicatedStorage.Remotes.MatchKill.OnClientEvent:Connect(function(data)
		kills:Increment()
	end))

	vape:Clean(replicatedStorage.Remotes.MatchResult.OnClientEvent:Connect(function(data)
		if didEnd then
			return
		end

		didEnd = true
		if data.won then
			wins:Increment()
			vapeEvents.MatchEnded:Fire(true)
		else
			deaths:Increment()
		end
	end))

	vape:Clean(replicatedStorage.Remotes.RevengeStrike.OnClientEvent:Connect(function(data)
		robux:Increment(9)

		if data.killer == lplr.UserId then
			vapeEvents.Lightning:Fire(playersService:GetPlayerByUserId(data.by))
		end
	end))

	vape:Clean(task.spawn(function()
		repeat
			for _, entity in entitylib.List do
				if not VelocityTracker.Entries[entity.RootPart] then
					VelocityTracker.Entries[entity.RootPart] = {}
				end

				local entry = VelocityTracker.Entries[entity.RootPart]
				repeat
					local _, obj = next(entry)
					if obj and (os.clock() - obj[2]) > 0.5 then
						table.remove(entry, 1)
					else
						break
					end
				until false

				table.insert(entry, {entity.RootPart.AssemblyLinearVelocity, os.clock()})
			end

			task.wait()
		until false
	end))

	vape:Clean(entitylib.Events.LocalAdded:Connect(updateVelocity))
	vape:Clean(function()
		table.clear(clickQueue)

		if clickThread then
			task.cancel(clickThread)
			clickThread = nil
		end
	end)
end)

run(function()
	function VelocityTracker:Get(root, diff)
		local entry = self.Entries[root]

		if entry and diff then
			local final, count = Vector3.zero, 0
			local ctime = os.clock()

			for _, velo in entry do
				if (ctime - velo[2]) <= diff then
					final += velo[1]
					count += 1
				end
			end

			if count > 0 then
				final /= count
				return Vector3.new(final.X, root.AssemblyLinearVelocity.Y, final.Z)
			end
		end

		return root.AssemblyLinearVelocity
	end
end)

run(function()
	local function Hook(...)
		for _, v in AimHook.Hooks do
			local res = table.pack(v[2](...))
			if res.n > 0 then
				return unpack(res, 1, res.n)
			end
		end

		return oldaim(...)
	end

	function AimHook:Add(key, val, priority)
		table.insert(self.Hooks, {key, val, priority or 0})
		table.sort(self.Hooks, function(a, b)
			return a[3] < b[3]
		end)

		if not oldaim then
			oldaim = hookfunction(sg.CameraController.aim, function(...)
				return Hook(...)
			end)
		end
	end

	function AimHook:Remove(key)
		for i, v in self.Hooks do
			if v[1] == key then
				table.remove(self.Hooks, i)
				break
			end
		end

		if oldaim and not next(self.Hooks) then
			if restorefunction then
				restorefunction(sg.CameraController.aim)
			else
				hookfunction(sg.CameraController.aim, oldaim)
			end

			oldaim = nil
		end
	end
end)

for _, v in {'AutoClicker', 'Reach', 'TriggerBot', 'HitBoxes', 'Killaura', 'AutoRejoin', 'Disabler', 'MurderMystery', 'Parkour', 'Wallhop', 'AutoRejoin', 'ServerHop', 'Rejoin'} do
	vape:Remove(v)
end