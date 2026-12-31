local run = function(func)
	func()
end
local cloneref = cloneref or function(obj)
	return obj
end

local playersService = cloneref(game:GetService('Players'))
local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))
local runService = cloneref(game:GetService('RunService'))

local lplr = playersService.LocalPlayer
local vape = shared.vape

local roble = {}
roble.rows = {}
roble.seats = {}
roble.snap = nil
roble.own = nil
roble.ownId = nil
roble.ownCamp = 1
roble.seq = 0
roble.studs = 4
roble.matchRemotes = nil
roble.heroNames = {}
roble.itemNames = {}

local function tryRequire(func)
	local success, result = pcall(func)
	if success then
		return result
	end
	return nil
end

local gameFolder = replicatedStorage:WaitForChild('Game', 30)
local config
local worldCodec
local netpack
local heroPresentation
local skillAimRows
local inputCommands
local shopData

if gameFolder then
	config = tryRequire(function()
		return require(gameFolder:WaitForChild('Config'))
	end)
	worldCodec = tryRequire(function()
		return require(gameFolder:WaitForChild('WorldCodec'))
	end)
	netpack = tryRequire(function()
		return require(gameFolder:WaitForChild('NetPack'))
	end)
	heroPresentation = tryRequire(function()
		return require(gameFolder:WaitForChild('HeroPresentation'))
	end)
	skillAimRows = tryRequire(function()
		return require(gameFolder:WaitForChild('SkillAimRows'))
	end)
	inputCommands = tryRequire(function()
		return require(lplr.PlayerScripts.Game.battle.InputCommands)
	end)
	shopData = tryRequire(function()
		return require(lplr.PlayerScripts.Game.battle.ShopData)
	end)
end

if config and type(config.StudsPerMapUnit) == 'number' then
	roble.studs = config.StudsPerMapUnit
end

local w = worldCodec

if heroPresentation then
	for id, hero in heroPresentation do
		if type(id) == 'number' and type(hero) == 'table' and type(hero.hero) == 'string' then
			roble.heroNames[id] = hero.hero
		end
	end
end

if shopData and shopData.Items then
	for id, item in shopData.Items do
		if type(id) == 'number' and type(item) == 'table' and type(item.name) == 'string' then
			roble.itemNames[id] = item.name
		end
	end
end

roble.w = w

function roble.pos(row)
	return Vector3.new(row[w.X] * roble.studs, 0, -row[w.Z] * roble.studs)
end

function roble.isEnemy(row)
	local camp = row[w.CAMP]
	return camp ~= nil and camp ~= roble.ownCamp
end

function roble.kind(row)
	return row[w.KIND]
end

function roble.distanceFromOwn(row)
	local own = roble.ownId and roble.rows[roble.ownId] or nil
	if not own then
		return nil
	end
	local dx = row[w.X] - own[w.X]
	local dz = row[w.Z] - own[w.Z]
	return math.sqrt(dx * dx + dz * dz)
end

function roble.teamColor(row)
	local camp = row[w.CAMP]
	if config and config.TeamColors and config.TeamColors[camp] then
		local teamColor = config.TeamColors[camp]
		return Color3.fromRGB(teamColor[1] * 255, teamColor[2] * 255, teamColor[3] * 255)
	end
	if camp == 1 then
		return Color3.fromRGB(80, 150, 255)
	end
	return Color3.fromRGB(255, 90, 90)
end

function roble.nameOf(row)
	local kind = row[w.KIND]
	if kind == 'hero' then
		local typeId = row[w.TYPE]
		local camp = row[w.CAMP]
		for _, seat in roble.seats do
			if seat.heroId == typeId and seat.camp == camp and type(seat.userId) == 'number' and seat.userId > 0 then
				local player = playersService:GetPlayerByUserId(seat.userId)
				if player then
					return player.Name
				end
			end
		end
		local heroName = roble.heroNames[typeId]
		if heroName then
			return heroName:gsub('^%l', string.upper)
		end
		return 'Hero ' .. tostring(typeId)
	end
	if kind == 'tower' or kind == 'main_tower' then
		return 'Tower'
	end
	if kind == 'minion' then
		return 'Minion'
	end
	if kind == 'monster' then
		return 'Monster'
	end
	if kind == 'summon' then
		return 'Summon'
	end
	return kind or 'Unit'
end

function roble.nearestEnemy(rangeMap, heroesOnly, includeMinions)
	local best = nil
	local bestDist = nil
	for id, row in roble.rows do
		if row[w.ALIVE] ~= 1 then
			continue
		end
		if not roble.isEnemy(row) then
			continue
		end
		local kind = row[w.KIND]
		if kind ~= 'hero' then
			if heroesOnly then
				continue
			end
			if not includeMinions then
				continue
			end
			if kind ~= 'minion' and kind ~= 'monster' and kind ~= 'summon' then
				continue
			end
		end
		local dist = roble.distanceFromOwn(row)
		if dist == nil or dist > rangeMap then
			continue
		end
		if best == nil or dist < bestDist then
			best = row
			bestDist = dist
		end
	end
	if best then
		return best, bestDist
	end
	return nil
end

function roble.skillIdForSlot(slot)
	local own = roble.own
	if not own or type(own.skills) ~= 'table' then
		return nil
	end
	for _, skill in own.skills do
		if skill.slot == slot then
			return skill.skillId
		end
	end
	return nil
end

function roble.skillRange(skillId, fallback)
	if skillId and skillAimRows then
		local row = skillAimRows[skillId]
		if row and type(row.range) == 'number' and row.range > 0 then
			return row.range
		end
	end
	return fallback
end

function roble.ownedCount(itemId)
	local own = roble.own
	if not own or type(own.items) ~= 'table' then
		return 0
	end
	local count = 0
	for _, item in own.items do
		if item.id == itemId then
			count = count + 1
		end
	end
	return count
end

function roble.canBuy(itemId)
	if not shopData or not shopData.Items then
		return false
	end
	local item = shopData.Items[itemId]
	if not item then
		return false
	end
	local own = roble.own
	if not own or type(own.gold) ~= 'number' then
		return false
	end
	if item.limit and roble.ownedCount(itemId) >= 1 then
		return false
	end
	local price = item.price or 0
	if price <= 0 then
		return false
	end
	return own.gold >= price
end

function roble.send(cmd)
	roble.seq = roble.seq + 1
	local envelope = {
		v = 2,
		t = 'cmd',
		seq = roble.seq,
		cmd = cmd,
	}
	pcall(function()
		roble.matchRemotes.Cmd:FireServer(envelope)
	end)
end

run(function()
	if not netpack then
		return
	end

	local receiver = netpack.newReceiver()
	local matchRemotes
	repeat
		matchRemotes = replicatedStorage:FindFirstChild('MatchRemotes')
		if not matchRemotes then
			task.wait(1)
		end
	until matchRemotes or vape.Loaded == nil
	if not matchRemotes then
		return
	end
	roble.matchRemotes = matchRemotes

	local function onMessage(msg)
		if type(msg) ~= 'table' then
			return
		end

		local unpacked = receiver.unpack(msg)
		if unpacked then
			msg = unpacked
		end

		if msg.t == 'reset' then
			table.clear(roble.rows)
			table.clear(roble.seats)
			roble.snap = nil
			roble.own = nil
			roble.ownId = nil
			roble.ownCamp = 1
			return
		end

		if msg.t == 'snap' and msg.snap then
			roble.snap = msg.snap
			roble.seats = msg.snap.seats or {}
			local seatId = msg.snap.seatId
			if seatId then
				for _, seat in roble.seats do
					if seat.seatId == seatId and type(seat.camp) == 'number' then
						roble.ownCamp = seat.camp
						break
					end
				end
			end
			if msg.snap.seat and type(msg.snap.seat.unitId) == 'number' then
				roble.ownId = msg.snap.seat.unitId
			end
			return
		end

		if msg.t ~= 'ws' then
			return
		end

		if msg.full then
			local seen = {}
			for _, row in msg.rows or {} do
				seen[row[1]] = true
				roble.rows[row[1]] = row
			end
			for id in roble.rows do
				if not seen[id] then
					roble.rows[id] = nil
				end
			end
		else
			for _, id in msg.gone or {} do
				roble.rows[id] = nil
			end
			for _, row in msg.rows or {} do
				roble.rows[row[1]] = row
			end
		end

		if msg.own then
			roble.own = msg.own
			if type(msg.own.unitId) == 'number' then
				roble.ownId = msg.own.unitId
			end
		end
	end

	vape:Clean(matchRemotes.Snap.OnClientEvent:Connect(onMessage))
	vape:Clean(matchRemotes.Evt.OnClientEvent:Connect(onMessage))
end)

for _, v in {'AimAssist', 'Reach', 'SilentAim', 'TriggerBot', 'AutoClicker', 'Killaura', 'Speed', 'Fly', 'Jesus', 'LongJump', 'HighJump', 'Spider', 'Swim', 'SpinBot', 'TargetStrafe', 'Timer', 'Phase', 'MouseTP', 'Invisible', 'HitBoxes', 'AntiFall', 'Blink', 'Desync', 'Disabler', 'Freecam', 'Parkour', 'SafeWalk', 'AntiRagdoll', 'MurderMystery', 'ESP'} do
	vape:Remove(v)
end
