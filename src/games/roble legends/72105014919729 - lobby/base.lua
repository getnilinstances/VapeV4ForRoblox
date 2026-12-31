local run = function(func)
	func()
end
local cloneref = cloneref or function(obj)
	return obj
end

local playersService = cloneref(game:GetService('Players'))
local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))

local lplr = playersService.LocalPlayer
local vape = shared.vape

local roble = {}
roble.remotes = nil

local function envelope(t, payload)
	local env = {
		v = 2,
		t = t,
	}
	if payload then
		for key, value in payload do
			env[key] = value
		end
	end
	return env
end

function roble.sendRemote(remote, payload)
	pcall(function()
		remote:FireServer(payload)
	end)
end

run(function()
	local remotes
	repeat
		remotes = replicatedStorage:FindFirstChild('LobbyRemotes')
		if not remotes then
			task.wait(1)
		end
	until remotes or vape.Loaded == nil
	if not remotes then
		return
	end
	roble.remotes = remotes
end)

for _, v in {'AimAssist', 'Reach', 'SilentAim', 'TriggerBot', 'AutoClicker', 'Killaura', 'Speed', 'Fly', 'Jesus', 'LongJump', 'HighJump', 'Spider', 'Swim', 'SpinBot', 'TargetStrafe', 'Timer', 'Phase', 'MouseTP', 'Invisible', 'HitBoxes', 'AntiFall', 'Blink', 'Desync', 'Disabler', 'Freecam', 'Parkour', 'SafeWalk', 'AntiRagdoll', 'MurderMystery', 'ESP'} do
	vape:Remove(v)
end
