--!strict
-- NPC driver (CLAUDE.md §10.3 "IA"): keeps within a preferred range of the player, circles while in it,
-- backs out when stuck, tracks with the turret and shoots whenever the shot lines up.
-- Uses exactly the same BattleVehicle rules as the player (cooldown, turret speed, cover).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(ReplicatedStorage.Shared.Config.BattleConfig)
local BattleVehicle = require(script.Parent.BattleVehicle)

export type Brain = { circle: number, nextSwitch: number, stuckUntil: number, lastPos: Vector3, stillFor: number }

local BattleAI = {}

function BattleAI.new(): Brain
	return { circle = 1, nextSwitch = os.clock() + 4, stuckUntil = 0, lastPos = Vector3.zero, stillFor = 0 }
end

-- Advances the NPC one tick. Returns the damage it dealt this tick (nil if it did not fire).
function BattleAI.step(brain: Brain, me: BattleVehicle.BattleVehicle, enemy: BattleVehicle.BattleVehicle, dt: number): number?
	local now = os.clock()
	local target = enemy:position()
	local offset = target - me:position()
	local dist = Vector3.new(offset.X, 0, offset.Z).Magnitude
	local near, far = BattleConfig.EnemyPreferredRange[1], BattleConfig.EnemyPreferredRange[2]

	if now > brain.nextSwitch then
		brain.circle = -brain.circle
		brain.nextSwitch = now + 3 + math.random() * 3
	end
	-- heading to steer toward: at the target when far, away when close, sideways (circling) in between
	local toTarget = math.atan2(-offset.X, -offset.Z)
	local look = me.root.CFrame.LookVector
	local heading = math.atan2(-look.X, -look.Z)
	local throttle, want
	if dist > far then
		throttle, want = 1, toTarget
	elseif dist < near then
		throttle, want = -0.7, toTarget
	else
		throttle, want = 0.6, toTarget + brain.circle * math.pi / 2
	end
	if now < brain.stuckUntil then
		throttle = -0.8
	end
	local steer = math.clamp(-BattleVehicle.angleDiff(heading, want) / math.rad(35), -1, 1)
	if throttle < 0 then
		steer = -steer
	end
	me:drive(dt, throttle, steer)

	-- stuck on cover: reverse for a moment
	local moved = (me:position() - brain.lastPos).Magnitude
	brain.lastPos = me:position()
	brain.stillFor = if moved < 0.02 and throttle > 0 then brain.stillFor + dt else 0
	if brain.stillFor > 0.6 then
		brain.stuckUntil = now + 1.2
		brain.circle = -brain.circle
		brain.stillFor = 0
	end

	me:aim(dt, target)
	if me:aimedAt(target) and me:ready() then
		return me:fire(enemy)
	end
	return nil
end

return BattleAI
