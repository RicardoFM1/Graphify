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

	-- Quick-travel buttons (TravelService): where each one drops the player, facing the place.
	-- Order = button order on the right edge of the HUD.
	Travel = table.freeze({
		table.freeze({ Key = "Lake", Label = "Lake", Icon = "rbxassetid://102439220634014", At = Vector3.new(0, 11, 58), Face = Vector3.new(0, 11, 0) }),
		table.freeze({ Key = "Shop", Label = "Shop", Icon = "rbxassetid://100471367204785", At = Vector3.new(-166, 11, -8), Face = Vector3.new(-190, 11, -8) }),
		table.freeze({ Key = "Garage", Label = "Garage", Icon = "rbxassetid://139080854052955", At = Vector3.new(172, 11, -8), Face = Vector3.new(196, 11, -8) }),
		table.freeze({ Key = "Arena", Label = "Battle", Icon = "rbxassetid://100746080720392", At = Vector3.new(258, 11, -200), Face = Vector3.new(298, 11, -274) }),
	}),

	-- First unfinished step is shown. Done(state) reads the replicated profile only, so the
	-- tutorial needs no saving of its own and resumes on rejoin. Hint is the "how" line under
	-- the big text; {Click} becomes "Tap" and {hold} "hold the screen" on touch screens. The upgrade step comes last, once
	-- catches and a battle win have paid for it (starting cash is below the cheapest upgrade).
	Tutorial = table.freeze({
		table.freeze({
			Text = "Catch a vehicle!",
			Hint = "At the oil lake, {hold} and release to cast. {Click} when it bites, then {hold} to reel!",
			Landmark = "Lake",
			Done = function(s: any): boolean
				return s.Stats.TotalCatches > 0
			end,
		}),
		table.freeze({
			Text = "Equip it in the Garage!",
			Hint = "At the Garage press Open Garage, pick your vehicle and press Equip.",
			Landmark = "Garage",
			Done = function(s: any): boolean
				return s.EquippedVehicle ~= nil
			end,
		}),
		table.freeze({
			Text = "Win a battle!",
			Hint = "At the Arena gate press Battle! Drive and fire at the enemy vehicle.",
			Landmark = "Arena",
			Done = function(s: any): boolean
				return s.Stats.BattlesWon > 0
			end,
		}),
		table.freeze({
			Text = "Buy a rod upgrade!",
			Hint = "Talk to the Rod Seller, open Upgrades and buy one. Sell extra vehicles in your Inventory for coins.",
			Landmark = "Shop",
			Done = function(s: any): boolean
				return next(s.Upgrades) ~= nil
			end,
		}),
	}),
})
