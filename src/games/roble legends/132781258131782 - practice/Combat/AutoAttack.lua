local AutoAttack
local Range
local HeroesOnly
local Minions
local OldAttack

AutoAttack = vape.Categories.Combat:CreateModule({
	Name = 'AutoAttack',
	Function = function(callback)
		if callback then
			if not inputCommands or not w then
				return
			end
			OldAttack = hookfunction(rawget(inputCommands, '_sendAttack'), function(self, targetId, coup)
				if AutoAttack.Enabled and roble.own and roble.ownId then
					local row = roble.nearestEnemy(Range.Value, HeroesOnly.Enabled, Minions.Enabled)
					if row then
						targetId = row[w.ID]
					end
				end
				return OldAttack(self, targetId, coup)
			end)
		else
			if OldAttack then
				hookfunction(rawget(inputCommands, '_sendAttack'), OldAttack)
				OldAttack = nil
			end
		end
	end,
	Tooltip = 'Redirects basic attacks to the nearest enemy in range.'
})

Range = AutoAttack:CreateSlider({
	Name = 'Range',
	Default = 2.5,
	Min = 1,
	Max = 8,
	Decimal = 10,
	Suffix = 'units',
	Function = function() end
})
HeroesOnly = AutoAttack:CreateToggle({
	Name = 'Heroes Only',
	Default = true,
	Function = function() end
})
Minions = AutoAttack:CreateToggle({
	Name = 'Target Minions',
	Default = false,
	Function = function() end,
	Tooltip = 'Also redirects to minions, monsters and summons.'
})
