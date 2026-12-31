local SkillAim
local Range
local HeroesOnly
local Minions
local OldCast

SkillAim = vape.Categories.Combat:CreateModule({
	Name = 'SkillAim',
	Function = function(callback)
		if callback then
			if not inputCommands or not w then
				return
			end
			OldCast = hookfunction(rawget(inputCommands, 'cast'), function(self, slot, aimDir, aimPos, targetId)
				if SkillAim.Enabled and roble.own and roble.ownId then
					local range = roble.skillRange(roble.skillIdForSlot(slot), Range.Value)
					local row = roble.nearestEnemy(range, HeroesOnly.Enabled, Minions.Enabled)
					if row then
						targetId = row[w.ID]
						local own = roble.rows[roble.ownId]
						local dx = row[w.X] - own[w.X]
						local dz = row[w.Z] - own[w.Z]
						local length = math.sqrt(dx * dx + dz * dz)
						if length > 0.001 then
							aimDir = {
								x = dx / length,
								z = dz / length,
							}
						end
						aimPos = {
							x = row[w.X],
							z = row[w.Z],
						}
					end
				end
				return OldCast(self, slot, aimDir, aimPos, targetId)
			end)
		else
			if OldCast then
				hookfunction(rawget(inputCommands, 'cast'), OldCast)
				OldCast = nil
			end
		end
	end,
	Tooltip = 'Redirects skill casts to the nearest enemy in range.'
})

Range = SkillAim:CreateSlider({
	Name = 'Range',
	Default = 6,
	Min = 2,
	Max = 15,
	Decimal = 10,
	Suffix = 'units',
	Function = function() end,
	Tooltip = 'Fallback range when the skill range is unknown.'
})
HeroesOnly = SkillAim:CreateToggle({
	Name = 'Heroes Only',
	Default = true,
	Function = function() end
})
Minions = SkillAim:CreateToggle({
	Name = 'Target Minions',
	Default = false,
	Function = function() end,
	Tooltip = 'Also redirects to minions, monsters and summons.'
})
