local run = function(func)
	func()
end
local cloneref = cloneref or function(obj)
	return obj
end

local playersService = cloneref(game:GetService('Players'))
local inputService = cloneref(game:GetService('UserInputService'))
local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))
local replicatedFirst = cloneref(game:GetService('ReplicatedFirst'))
local collectionService = cloneref(game:GetService('CollectionService'))
local httpService = cloneref(game:GetService('HttpService'))
local coreGui = cloneref(game:GetService('CoreGui'))
local gameCamera = workspace.CurrentCamera
local lplr = playersService.LocalPlayer

local vape = shared.vape
local sessioninfo = vape.Libraries.sessioninfo

local sg = {}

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
		OpeningController = require(replicatedStorage.Client.Controllers.OpeningController)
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
end)

for _, v in {'AimAssist', 'Reach', 'SilentAim', 'TriggerBot', 'MurderMystery', 'AutoRejoin'} do
	vape:Remove(v)
end