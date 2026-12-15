-- Generated (python, see CHANGELOG) from blender/fav_lib.py PALETTE + exports/vehicle_pivots.json.
-- Run in Studio Edit (command bar or MCP) after inserting the FAV_Vehicles asset into ServerStorage as
-- FAV_Vehicles_Import. Builds ServerStorage.VehicleModels.<Name>:
--   Root (invisible hit box, PrimaryPart; model pivot = ground centre, faces -Z)
--   TurretPivot (Motor6D "TurretMotor" from Root; spin around Y) -> CannonPivot (Motor6D "CannonMotor"; pitch around X)
--   CannonPivot.Muzzle attachment. All meshes are welded, massless and non-colliding.
local PALETTE = {
	WoodLight = Color3.fromRGB(178, 120, 72),
	WoodMid = Color3.fromRGB(146, 94, 56),
	WoodDark = Color3.fromRGB(98, 64, 42),
	Plank = Color3.fromRGB(160, 104, 62),
	Stone = Color3.fromRGB(150, 144, 160),
	Concrete = Color3.fromRGB(172, 168, 162),
	ConcreteDark = Color3.fromRGB(118, 116, 118),
	RoofRust = Color3.fromRGB(164, 72, 54),
	RoofRib = Color3.fromRGB(132, 56, 44),
	RoofTeal = Color3.fromRGB(64, 110, 122),
	MetalGrey = Color3.fromRGB(128, 130, 142),
	MetalDark = Color3.fromRGB(58, 58, 68),
	MetalPurple = Color3.fromRGB(104, 98, 128),
	Orange = Color3.fromRGB(240, 150, 40),
	Yellow = Color3.fromRGB(246, 198, 52),
	Red = Color3.fromRGB(214, 58, 42),
	White = Color3.fromRGB(236, 234, 226),
	AwningBlue = Color3.fromRGB(58, 124, 206),
	Glass = Color3.fromRGB(84, 134, 160),
	Lamp = Color3.fromRGB(255, 214, 140),
	SignNeon = Color3.fromRGB(255, 196, 90),
	Black = Color3.fromRGB(32, 32, 38),
	Green = Color3.fromRGB(96, 140, 72),
	Rope = Color3.fromRGB(196, 166, 116),
	Rubber = Color3.fromRGB(44, 44, 48),
	Fish = Color3.fromRGB(92, 162, 204),
	Flame = Color3.fromRGB(255, 140, 40),
	PineDark = Color3.fromRGB(52, 112, 66),
	PineLight = Color3.fromRGB(80, 142, 72),
	Leaf = Color3.fromRGB(98, 156, 64),
	LeafLight = Color3.fromRGB(132, 180, 76),
	GrassBlade = Color3.fromRGB(120, 176, 70),
	RockTerrain = Color3.fromRGB(132, 126, 146),
	Dirt = Color3.fromRGB(128, 98, 70),
	Sand = Color3.fromRGB(198, 176, 128),
	ContainerRed = Color3.fromRGB(176, 64, 48),
	ContainerBlue = Color3.fromRGB(58, 112, 150),
	ContainerGreen = Color3.fromRGB(80, 128, 80),
	Amber = Color3.fromRGB(255, 170, 40),
	GrassTop = Color3.fromRGB(96, 198, 72),
	GrassSide = Color3.fromRGB(74, 160, 60),
	Cliff = Color3.fromRGB(146, 128, 120),
	CliffDark = Color3.fromRGB(112, 98, 96),
	PathStone = Color3.fromRGB(96, 90, 96),
	PathStoneB = Color3.fromRGB(82, 76, 84),
	PathStoneC = Color3.fromRGB(110, 102, 106),
	PathBorder = Color3.fromRGB(56, 50, 56),
	LakeBed = Color3.fromRGB(36, 30, 42),
	ArenaDirt = Color3.fromRGB(138, 104, 72),
	SignYellow = Color3.fromRGB(255, 208, 64),
	SignOutline = Color3.fromRGB(62, 36, 24),
	Mushroom = Color3.fromRGB(226, 62, 58),
	SignWhite = Color3.fromRGB(250, 248, 244),
	SignOrange = Color3.fromRGB(255, 150, 30),
	SignRed = Color3.fromRGB(232, 52, 44),
	Gold = Color3.fromRGB(255, 190, 40),
	Carbon = Color3.fromRGB(38, 40, 48),
	RodBlue = Color3.fromRGB(36, 104, 214),
	RodRed = Color3.fromRGB(214, 28, 84),
	Chrome = Color3.fromRGB(214, 218, 228),
	FishLine = Color3.fromRGB(245, 245, 240),
	FishBlue = Color3.fromRGB(36, 118, 232),
	FishDark = Color3.fromRGB(22, 78, 186),
	Steel = Color3.fromRGB(196, 202, 214),
	SignCharcoal = Color3.fromRGB(54, 54, 62),
	ShieldRed = Color3.fromRGB(206, 40, 40),
	Tan = Color3.fromRGB(204, 176, 120),
	TanDark = Color3.fromRGB(156, 130, 86),
	Olive = Color3.fromRGB(112, 128, 66),
	OliveDark = Color3.fromRGB(80, 94, 50),
	Canvas = Color3.fromRGB(156, 146, 100),
	SteelBlue = Color3.fromRGB(104, 126, 142),
	SteelBlueDark = Color3.fromRGB(72, 90, 104),
	TankGreen = Color3.fromRGB(88, 132, 72),
	TankGreenDark = Color3.fromRGB(62, 96, 54),
	Gunmetal = Color3.fromRGB(76, 80, 92),
	GunmetalDark = Color3.fromRGB(50, 52, 62),
	Headlight = Color3.fromRGB(255, 236, 170),
}
local PIVOTS = {
	Humvee = { Origin = Vector3.new(-2600.0, 0.0, 0.0), Turret = Vector3.new(0.000, 4.500, -1.400), Cannon = Vector3.new(0.000, 5.050, -1.000), Muzzle = Vector3.new(0.000, 5.050, 1.000) },
	MilitaryTruck = { Origin = Vector3.new(-2622.0, 0.0, 0.0), Turret = Vector3.new(0.000, 5.450, 2.400), Cannon = Vector3.new(0.000, 6.000, 2.800), Muzzle = Vector3.new(0.000, 6.000, 5.200) },
	APC = { Origin = Vector3.new(-2644.0, 0.0, 0.0), Turret = Vector3.new(0.000, 3.950, 0.600), Cannon = Vector3.new(0.000, 4.450, 1.900), Muzzle = Vector3.new(0.000, 4.450, 5.200) },
	IFV = { Origin = Vector3.new(-2666.0, 0.0, 0.0), Turret = Vector3.new(0.000, 3.600, -0.600), Cannon = Vector3.new(0.000, 4.200, 0.900), Muzzle = Vector3.new(0.000, 4.200, 4.800) },
	LightTank = { Origin = Vector3.new(-2688.0, 0.0, 0.0), Turret = Vector3.new(0.000, 3.000, 0.000), Cannon = Vector3.new(0.000, 3.600, 2.200), Muzzle = Vector3.new(0.000, 3.600, 7.200) },
	HeavyTank = { Origin = Vector3.new(-2710.0, 0.0, 0.0), Turret = Vector3.new(0.000, 3.400, -0.600), Cannon = Vector3.new(0.000, 4.250, 2.400), Muzzle = Vector3.new(0.000, 4.250, 9.200) },
}
local NEON = { Headlight = true }

local import = game.ServerStorage:FindFirstChild("FAV_Vehicles_Import")
assert(import, "insert the FAV_Vehicles asset into ServerStorage as FAV_Vehicles_Import first")
-- The Roblox GLB importer maps Blender (x, y, z) -> Studio (-x, z, y) + offset, so the Blender front (+Y)
-- lands on +Z; Root and pivots are turned 180 degrees so the model faces -Z (LookVector) as Roblox expects.
-- Humvee_Body__Tan bbox centre in Blender is (2600, 0.175, 2.675).
local tan = import:FindFirstChild("Humvee_Body__Tan", true) :: BasePart
-- insert_asset/Toolbox turns the import to face the camera: undo it so every part is axis-aligned
import:PivotTo(tan.CFrame.Rotation:Inverse() * import:GetPivot())
local offset = tan.Position - Vector3.new(-2600, 2.675, 0.175)
local FLIP = CFrame.Angles(0, math.pi, 0)

local out = game.ServerStorage:FindFirstChild("VehicleModels") or Instance.new("Folder")
out.Name = "VehicleModels"
out.Parent = game.ServerStorage

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = a, b
	w.Parent = b
end

local function pivotPart(name: string, cf: CFrame, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(0.4, 0.4, 0.4)
	p.Transparency = 1
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CFrame = cf
	p.Parent = parent
	return p
end

for name, piv in PIVOTS do
	local old = out:FindFirstChild(name)
	if old then old:Destroy() end
	local origin = offset + piv.Origin
	local model = Instance.new("Model")
	model.Name = name
	local meshes = {}
	for _, mp in import:GetDescendants() do
		if mp:IsA("MeshPart") and mp.Name:match("^" .. name .. "_") then
			table.insert(meshes, mp)
		end
	end
	-- Root collision box from the Body meshes' bounds
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, mp in meshes do
		if mp.Name:find("_Body__") or mp.Name:find("Track__") or mp.Name:find("_Wheels__") then
			local h = mp.Size / 2
			lo = lo:Min(mp.Position - h)
			hi = hi:Max(mp.Position + h)
		end
	end
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Transparency = 1
	root.Size = Vector3.new(hi.X - lo.X, (hi.Y - origin.Y) * 0.75, hi.Z - lo.Z)
	root.CFrame = CFrame.new(origin.X, origin.Y + root.Size.Y / 2 + 0.6, (lo.Z + hi.Z) / 2) * FLIP
	root.Parent = model
	model.PrimaryPart = root
	root.PivotOffset = CFrame.new(0, -(root.Size.Y / 2 + 0.6), 0) -- model pivot = ground centre
	local turret = pivotPart("TurretPivot", CFrame.new(origin + piv.Turret) * FLIP, model)
	local cannon = pivotPart("CannonPivot", CFrame.new(origin + piv.Cannon) * FLIP, model)
	local tm = Instance.new("Motor6D")
	tm.Name = "TurretMotor"
	tm.Part0, tm.Part1 = root, turret
	tm.C0 = root.CFrame:ToObjectSpace(turret.CFrame)
	tm.Parent = root
	local cm = Instance.new("Motor6D")
	cm.Name = "CannonMotor"
	cm.Part0, cm.Part1 = turret, cannon
	cm.C0 = turret.CFrame:ToObjectSpace(cannon.CFrame)
	cm.Parent = turret
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = FLIP:VectorToObjectSpace(piv.Muzzle - piv.Cannon)
	muzzle.Parent = cannon
	for _, mp in meshes do
		local part, key = mp.Name:match("^" .. name .. "_(%w+)__(%w+)$")
		local c = mp:Clone()
		c.Name = part .. "_" .. key
		c.Color = PALETTE[key] or c.Color
		c.Material = if NEON[key] then Enum.Material.Neon elseif key == "Glass" then Enum.Material.Glass else Enum.Material.SmoothPlastic
		c.Anchored, c.CanCollide, c.CanTouch, c.Massless = false, false, false, true
		c.CanQuery = true
		c.CastShadow = part ~= "Wheels"
		pcall(function() c.CollisionFidelity = Enum.CollisionFidelity.Box end)
		c.Parent = model
		weld(if part == "Turret" then turret elseif part == "Cannon" then cannon else root, c)
	end
	model:SetAttribute("TrackDrive", model:FindFirstChild("LeftTrack_Rubber") ~= nil)
	model.Parent = out
	model:PivotTo(CFrame.new())
end
import:Destroy()
print("[assemble_vehicles] built", #out:GetChildren(), "vehicles")
