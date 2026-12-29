local Criticals
local old

local function Hook(...)
	local a, b, args = ...
	local margs = table.clone(args)

	for _, entity in entitylib.List do
		for _, part in entity.Character:QueryDescendants('BasePart') do
			if part.Name ~= 'Head' then
				table.insert(margs, part)
			end
		end
	end

	local res = table.pack(old(a, b, margs))
	table.clear(margs)
	if res[1] and res[1].instance.Name == 'Head' then
		return unpack(res, 1, res.n)
	else
		return old(...)
	end
end

Criticals = vape.Categories.Blatant:CreateModule({
	Name = 'Criticals',
	Function = function(callback)
		if callback then
			old = hookfunction(sg.Melee.strike, function(...)
				return Hook(...)
			end)
		else
			if old then
				restorefunction(sg.Melee.strike)
				old = nil
			end
		end
	end,
	Tooltip = 'Ignore body parts infront of head on melee raycasts.'
})