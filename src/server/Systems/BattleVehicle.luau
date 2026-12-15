--!strict
-- One vehicle in a battle: health, kinematic movement, turret tracking and shooting (CLAUDE.md §10.3).
-- The model is anchored and moved by the server, so clients can't move it or fake hits.
-- Who drives it (a player's VehicleSeat or BattleAI) is decided by BattleService.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BattleConfig = require(ReplicatedStorage.Shared.Config.BattleConfig)

export type Stats = { Name: string, Rarity: string, MaxHealth: number, Damage: number, Speed: number, Handling: number, AttackCooldown: number }

local BattleVehicle = {}
BattleVehicle.__index = BattleVehicle

export type BattleVehicle = typeof(setmetatable({} :: {
	model: Model,
	root: BasePart,
	stats: Stats,
	health: number,
	velocity: number,
	turretYaw: number,
	lastShot: number,
	motor: Motor6D,
	baseC0: CFrame,
	bar: Frame,
	moveParams: RaycastParams,
	bounds: { min: Vector3, max: Vector3 },
	y: number,
}, BattleVehicle))

local function runtime(): Instance
	return workspace:FindFirstChild("Runtime") or workspace
end

local function angleDiff(a: number, b: number): number
	return (b - a + math.pi) % math.tau - math.pi
end

local function healthBar(root: BasePart, stats: Stats, color: Color3): Frame
	local gui = Instance.new("BillboardGui")
	gui.Name = "HealthBar"
	gui.Size = UDim2.fromOffset(150, 34)
	gui.StudsOffset = Vector3.new(0, 7, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 220
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, 0, 0, 16)
	name.Font = Enum.Font.FredokaOne
	name.TextScaled = true
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.3
	name.Text = stats.Name
	name.Parent = gui
	local back = Instance.new("Frame")
	back.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
	back.BorderSizePixel = 0
	back.Position = UDim2.fromOffset(0, 20)
	back.Size = UDim2.new(1, 0, 0, 12)
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.Parent = back
	gui.Parent = root
	return fill
end

-- model: a fresh clone from VehicleService; spawn: ground CFrame facing the start direction.
-- obstacles: arena colliders the vehicle can't drive or shoot through.
function BattleVehicle.new(model: Model, stats: Stats, spawn: CFrame, obstacles: { Instance }, bounds: { min: Vector3, max: Vector3 }, barColor: Color3): BattleVehicle
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = p == model.PrimaryPart
		end
	end
	local root = model.PrimaryPart :: BasePart
	root.Anchored = true
	model:PivotTo(spawn)
	model.Parent = runtime()
	local motor = root:FindFirstChild("TurretMotor") :: Motor6D
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = obstacles
	local self = setmetatable({
		model = model,
		root = root,
		stats = stats,
		health = stats.MaxHealth,
		velocity = 0,
		turretYaw = 0,
		lastShot = -math.huge,
		motor = motor,
		baseC0 = motor.C0,
		bar = healthBar(root, stats, barColor),
		moveParams = params,
		bounds = bounds,
		y = root.Position.Y,
	}, BattleVehicle)
	return self
end

function BattleVehicle.alive(self: BattleVehicle): boolean
	return self.health > 0 and self.model.Parent ~= nil
end

function BattleVehicle.position(self: BattleVehicle): Vector3
	return self.root.Position
end

-- throttle/steer in [-1, 1], as a VehicleSeat gives them.
function BattleVehicle.drive(self: BattleVehicle, dt: number, throttle: number, steer: number)
	local s = self.stats
	throttle, steer = math.clamp(throttle, -1, 1), math.clamp(steer, -1, 1)
	local top = if throttle >= 0 then s.Speed * throttle else s.Speed * BattleConfig.ReverseFactor * throttle
	local accel = s.Speed * BattleConfig.Acceleration * dt
	self.velocity += math.clamp(top - self.velocity, -accel, accel)
	local turn = -steer * math.rad(s.Handling) * dt * (if self.velocity < -0.5 then -1 else 1)
	local cf = self.root.CFrame * CFrame.Angles(0, turn, 0)
	local move = cf.LookVector * self.velocity * dt
	if move.Magnitude > 1e-3 then
		-- shortcut: Blockcast ignores parts it starts inside, so a corner turned into cover can slip through; bounds still hold the arena walls
		local hit = workspace:Blockcast(cf, self.root.Size, move, self.moveParams)
		if hit then
			move = Vector3.zero
			self.velocity = 0
		end
	end
	local half = self.root.Size.Magnitude / 2
	local b = self.bounds
	local p = cf.Position + move
	p = Vector3.new(math.clamp(p.X, b.min.X + half, b.max.X - half), self.y, math.clamp(p.Z, b.min.Z + half, b.max.Z - half))
	self.root.CFrame = CFrame.new(p) * cf.Rotation
end

-- Turret yaw (relative to the hull) that points at worldPos.
function BattleVehicle.yawTo(self: BattleVehicle, worldPos: Vector3): number
	local l = self.root.CFrame:PointToObjectSpace(worldPos)
	return math.atan2(-l.X, -l.Z)
end

function BattleVehicle.aim(self: BattleVehicle, dt: number, worldPos: Vector3)
	local d = angleDiff(self.turretYaw, self:yawTo(worldPos))
	local step = math.rad(self.stats.Handling * BattleConfig.TurretTurnFactor) * dt
	self.turretYaw += math.clamp(d, -step, step)
	self.motor.C0 = self.baseC0 * CFrame.Angles(0, self.turretYaw, 0)
end

function BattleVehicle.aimedAt(self: BattleVehicle, worldPos: Vector3): boolean
	return math.abs(angleDiff(self.turretYaw, self:yawTo(worldPos))) <= math.rad(BattleConfig.AimTolerance)
end

function BattleVehicle.ready(self: BattleVehicle): boolean
	return os.clock() - self.lastShot >= self.stats.AttackCooldown
end

local function effect(at: Vector3, size: number, color: Color3, life: number)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size = Vector3.one * size * 0.4
	p.Position = at
	p.Parent = runtime()
	TweenService:Create(p, TweenInfo.new(life), { Size = Vector3.one * size, Transparency = 1 }):Play()
	Debris:AddItem(p, life)
end

local function tracer(a: Vector3, b: Vector3)
	local p = Instance.new("Part")
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(255, 214, 120)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size = Vector3.new(0.25, 0.25, (b - a).Magnitude)
	p.CFrame = CFrame.lookAt((a + b) / 2, b)
	p.Parent = runtime()
	Debris:AddItem(p, 0.12)
end

-- Shoots at target if the cooldown allows. Returns damage dealt (0 = miss, nil = not fired).
-- The turret must already point at the target; cover between them takes the shot.
function BattleVehicle.fire(self: BattleVehicle, target: BattleVehicle): number?
	if not self:alive() or not target:alive() or not self:ready() then
		return nil
	end
	self.lastShot = os.clock()
	local muzzle = (self.model:FindFirstChild("CannonPivot") :: BasePart):FindFirstChild("Muzzle") :: Attachment
	local from = muzzle.WorldPosition
	local to = target:position()
	local dir = to - from
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = table.clone(self.moveParams.FilterDescendantsInstances)
	params:AddToFilter(target.root)
	local hit = if dir.Magnitude <= BattleConfig.FireRange and self:aimedAt(to) then workspace:Raycast(from, dir.Unit * BattleConfig.FireRange, params) else nil
	effect(from, 2, Color3.fromRGB(255, 200, 80), 0.15)
	local endPos = if hit then hit.Position else from + (self.root.CFrame * CFrame.Angles(0, self.turretYaw, 0)).LookVector * 40
	tracer(from, endPos)
	if hit and hit.Instance == target.root then
		effect(endPos, 5, Color3.fromRGB(255, 120, 40), 0.35)
		return target:damage(self.stats.Damage)
	end
	if hit then
		effect(endPos, 2.5, Color3.fromRGB(200, 200, 200), 0.3)
	end
	return 0
end

function BattleVehicle.damage(self: BattleVehicle, amount: number): number
	local dealt = math.min(self.health, amount)
	self.health -= dealt
	self.bar.Size = UDim2.fromScale(self.health / self.stats.MaxHealth, 1)
	if self.health <= 0 then
		effect(self:position(), 14, Color3.fromRGB(255, 90, 30), 0.8)
	end
	return dealt
end

function BattleVehicle.destroy(self: BattleVehicle)
	self.model:Destroy()
end

BattleVehicle.angleDiff = angleDiff

return BattleVehicle
