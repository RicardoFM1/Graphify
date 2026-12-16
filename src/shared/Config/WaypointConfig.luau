--!strict
-- Map landmarks (big floating names with an arrow) and the tutorial steps that point at them.
-- Positions are world points; landmark signs float above them, the tutorial guide aims at Target.
-- shortcut: positions are copied from the map by hand; move them if the buildings move.

return table.freeze({
	Arrow = "rbxassetid://119993812927697", -- tools/draw_ui_icons.py Arrow_down
	GuideTexture = "rbxassetid://101904924637422", -- Guide_chevrons, beam texture pointing +U

	Landmarks = table.freeze({
		Lake = table.freeze({ Name = "Fishing Lake", Position = Vector3.new(0, 38, 20), Target = Vector3.new(0, 11, 44) }),
		Shop = table.freeze({ Name = "Fishing Shop", Position = Vector3.new(-170, 42, -8), Target = Vector3.new(-172, 12, -8) }),
		Garage = table.freeze({ Name = "Garage", Position = Vector3.new(182, 48, 0), Target = Vector3.new(190, 12, -8) }),
		Arena = table.freeze({ Name = "Battle Arena", Position = Vector3.new(298, 62, -274), Target = Vector3.new(298, 12, -274) }),
	}),

	-- First unfinished step is shown. Done(state) reads the replicated profile only, so the
	-- tutorial needs no saving of its own and resumes on rejoin.
	Tutorial = table.freeze({
		table.freeze({
			Text = "Catch a vehicle!",
			Landmark = "Lake",
			Done = function(s: any): boolean
				return s.Stats.TotalCatches > 0
			end,
		}),
		table.freeze({
			Text = "Equip it in the Garage!",
			Landmark = "Garage",
			Done = function(s: any): boolean
				return s.EquippedVehicle ~= nil
			end,
		}),
		table.freeze({
			Text = "Win a battle!",
			Landmark = "Arena",
			Done = function(s: any): boolean
				return s.Stats.BattlesWon > 0
			end,
		}),
	}),
})
