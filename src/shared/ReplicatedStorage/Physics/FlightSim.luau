--!strict
--[=[
	FlightSim.luau
	Pure, deterministic 2D kinematics module for "LIPAD NA!".
	Coordinates: x = horizontal distance (studs/meters along +X), y = altitude (studs/meters along +Y).
	Handles gravity, angle-of-attack lift, altitude-thinning quadratic drag, thruster fuel burn,
	Thermal updraft columns, breakable Palayok/Crystal targets with Barya + combo,
	and kinetic-energy Zone Barrier walls at 1500m, 4000m, and 10000m.
]=]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UpgradeConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("UpgradeConfig"))

export type CraftStats = UpgradeConfig.CraftStats
export type ZoneThreshold = UpgradeConfig.ZoneThreshold
export type ThermalDef = UpgradeConfig.ThermalDef
export type TargetDef = UpgradeConfig.TargetDef
export type BarrierDef = UpgradeConfig.BarrierDef

export type SimConfig = {
	stats: CraftStats,
	launchPower: number, -- Normalized [0.1 .. 1.0]
	launchAngleDeg: number, -- Degrees above horizontal
	startX: number?, -- Defaults to ramp lip X (0)
	startAltitude: number?, -- Defaults to ramp lip Y (28)
}

export type FlightInput = {
	pitchInput: number, -- [-1 .. 1], positive pitches nose up
	thrusterActive: boolean,
}

export type FlightEvent = {
	kind: "TargetHit" | "BarrierBroken" | "BarrierBlocked",
	id: string,
	label: string,
	baryaDelta: number,
}

export type FlightState = {
	x: number,
	y: number,
	vx: number,
	vy: number,
	speed: number,
	kineticEnergy: number,
	pitchRad: number,
	flightPathRad: number,
	aoaRad: number,
	airDensity: number,
	fuel: number,
	maxFuel: number,
	elapsedTime: number,
	maxAltitude: number,
	maxSpeed: number,
	distance: number,
	isAirborne: boolean,
	hasLanded: boolean,
	thrusterFiring: boolean,
	inThermal: boolean,
	combo: number,
	maxCombo: number,
	comboTimer: number,
	collectedBarya: number,
	targetsHitCount: number,
	currentZoneIndex: number,
	currentZoneName: string,
	currentZoneColor: Color3,
	zoneMultiplier: number,
	bestZoneIndex: number,
	bestZoneName: string,
	bestZoneMultiplier: number,
	estimatedBarya: number,
	hitTargets: { [string]: boolean },
	brokenBarriers: { [string]: boolean },
	pendingEvents: { FlightEvent },
	config: SimConfig,
}

local FlightSim = {}

local MIN_SPEED_FOR_AERO = 0.5
local COMBO_DECAY_SECONDS = 4.5

local function wrapAngleRad(angle: number): number
	return (angle + math.pi) % (2 * math.pi) - math.pi
end

function FlightSim.computeAirDensity(altitude: number, stats: CraftStats): number
	local tuning = stats.tuning
	local clampedAlt = math.max(altitude, 0)
	return tuning.seaLevelAirDensity * math.exp(-clampedAlt / tuning.atmosphereScaleHeight)
end

local function computeAoALiftFactor(aoaRad: number, stats: CraftStats): number
	local tuning = stats.tuning
	local optRad = math.rad(tuning.optimalAoADeg)
	local stallRad = math.rad(tuning.stallAoADeg)

	local absAoA = math.abs(aoaRad)
	local sign = if aoaRad >= 0 then 1 else -1

	if absAoA <= optRad then
		return sign * (absAoA / math.max(optRad, 0.01))
	elseif absAoA <= stallRad then
		local t = (absAoA - optRad) / math.max(stallRad - optRad, 0.01)
		return sign * (1.0 - 0.35 * t * t)
	else
		local postStall = 0.65 * math.exp(-(absAoA - stallRad) * 2.4)
		return sign * math.max(postStall, 0.05)
	end
end

local function computeTotalBarya(
	distance: number,
	maxAltitude: number,
	collectedBarya: number,
	bestZoneMultiplier: number,
	stats: CraftStats
): number
	local basePerMeter = UpgradeConfig.StarterStats.baseBaryaPerMeter
	local flightBarya = (distance + maxAltitude * 0.35) * basePerMeter * bestZoneMultiplier * stats.payoutMultiplier
	return math.floor(flightBarya + collectedBarya + 0.5)
end

function FlightSim.newState(config: SimConfig): FlightState
	local stats = config.stats
	local tuning = stats.tuning

	local clampedPower = math.clamp(config.launchPower, 0.1, 1.0)
	local clampedAngleDeg = math.clamp(config.launchAngleDeg, tuning.pitchMinDeg, tuning.pitchMaxDeg)
	local pitchRad = math.rad(clampedAngleDeg)

	local initialSpeed = stats.launchSpeed * clampedPower
	local vx = math.cos(pitchRad) * initialSpeed
	local vy = math.sin(pitchRad) * initialSpeed
	local startX = config.startX or UpgradeConfig.WorldLayout.rampLipPos.X
	local startY = config.startAltitude or UpgradeConfig.WorldLayout.rampLipPos.Y
	local initialDensity = FlightSim.computeAirDensity(startY, stats)
	local initialZone = UpgradeConfig.getZoneForDistance(math.max(startX, 0))
	local initialKE = 0.5 * stats.totalMass * initialSpeed * initialSpeed

	local state: FlightState = {
		x = startX,
		y = startY,
		vx = vx,
		vy = vy,
		speed = initialSpeed,
		kineticEnergy = initialKE,
		pitchRad = pitchRad,
		flightPathRad = pitchRad,
		aoaRad = 0,
		airDensity = initialDensity,
		fuel = stats.maxFuel,
		maxFuel = stats.maxFuel,
		elapsedTime = 0,
		maxAltitude = startY,
		maxSpeed = initialSpeed,
		distance = math.max(startX, 0),
		isAirborne = true,
		hasLanded = false,
		thrusterFiring = false,
		inThermal = false,
		combo = 0,
		maxCombo = 0,
		comboTimer = 0,
		collectedBarya = 0,
		targetsHitCount = 0,
		currentZoneIndex = initialZone.index,
		currentZoneName = initialZone.name,
		currentZoneColor = initialZone.accentColor,
		zoneMultiplier = initialZone.multiplier,
		bestZoneIndex = initialZone.index,
		bestZoneName = initialZone.name,
		bestZoneMultiplier = initialZone.multiplier,
		estimatedBarya = 0,
		hitTargets = {},
		brokenBarriers = {},
		pendingEvents = {},
		config = config,
	}

	return state
end

function FlightSim.drainEvents(state: FlightState): { FlightEvent }
	if #state.pendingEvents == 0 then
		return {}
	end
	local drained = table.clone(state.pendingEvents)
	table.clear(state.pendingEvents)
	return drained
end

function FlightSim.step(state: FlightState, input: FlightInput, dt: number): FlightState
	if state.hasLanded or not state.isAirborne or dt <= 0 then
		state.thrusterFiring = false
		state.inThermal = false
		return state
	end

	local stats = state.config.stats
	local tuning = stats.tuning
	local mass = math.max(stats.totalMass, 1)
	local entities = UpgradeConfig.getWorldEntities()

	-- Combo timer decay
	if state.combo > 0 then
		state.comboTimer -= dt
		if state.comboTimer <= 0 then
			state.combo = 0
			state.comboTimer = 0
		end
	end

	-- 1. Update craft pitch from player input
	local pitchInput = math.clamp(input.pitchInput, -1, 1)
	local pitchRateRad = math.rad(stats.pitchRateDeg)
	local minPitchRad = math.rad(tuning.pitchMinDeg)
	local maxPitchRad = math.rad(tuning.pitchMaxDeg)
	state.pitchRad = math.clamp(state.pitchRad + pitchInput * pitchRateRad * dt, minPitchRad, maxPitchRad)

	-- 2. Atmospheric density & velocity kinematics
	local rho = FlightSim.computeAirDensity(state.y, stats)
	state.airDensity = rho

	local vx = state.vx
	local vy = state.vy
	local speedSq = vx * vx + vy * vy
	local speed = math.sqrt(speedSq)

	local flightPathRad = state.flightPathRad
	local aoaRad = 0
	if speed > MIN_SPEED_FOR_AERO then
		flightPathRad = math.atan2(vy, vx)
		aoaRad = wrapAngleRad(state.pitchRad - flightPathRad)
	end
	state.flightPathRad = flightPathRad
	state.aoaRad = aoaRad

	-- 3. Aerodynamic forces: Angle-of-Attack lift & altitude-thinning quadratic drag
	local dynamicPressure = 0.5 * rho * speedSq * tuning.referenceWingArea

	local fx = 0
	local fy = -mass * tuning.gravity

	if speed > MIN_SPEED_FOR_AERO then
		local velDirX = vx / speed
		local velDirY = vy / speed
		local liftDirX = -velDirY
		local liftDirY = velDirX

		local aoaFactor = computeAoALiftFactor(aoaRad, stats)
		local effectiveCl = stats.liftCoefficient * stats.massLiftScale * aoaFactor
		local liftMag = dynamicPressure * effectiveCl

		local sinAoA = math.sin(aoaRad)
		local inducedDrag = tuning.inducedDragFactor * (sinAoA * sinAoA) * 14.0
		local totalCd = stats.dragCoefficient + inducedDrag
		local dragMag = dynamicPressure * totalCd

		fx += liftDirX * liftMag - velDirX * dragMag
		fy += liftDirY * liftMag - velDirY * dragMag
	end

	-- 4. Thruster force & fuel burn along nose direction
	if input.thrusterActive and state.fuel > 0 then
		local fuelNeeded = stats.fuelBurnRate * dt
		local burnFraction = 1.0
		if state.fuel < fuelNeeded then
			burnFraction = state.fuel / math.max(fuelNeeded, 1e-6)
			state.fuel = 0
		else
			state.fuel -= fuelNeeded
		end

		local thrustMag = stats.thrustForce * burnFraction
		fx += math.cos(state.pitchRad) * thrustMag
		fy += math.sin(state.pitchRad) * thrustMag
		state.thrusterFiring = true
	else
		state.thrusterFiring = false
	end

	-- 5. Thermal updraft columns
	local insideThermal = false
	for _, thermal in ipairs(entities.thermals) do
		if math.abs(state.x - thermal.x) <= thermal.radius and state.y >= thermal.yMin and state.y <= thermal.yMax then
			vy += thermal.liftBoostVy * dt
			insideThermal = true
			break
		end
	end
	state.inThermal = insideThermal

	-- 6. Semi-implicit Euler integration
	local prevX = state.x
	local ax = fx / mass
	local ay = fy / mass

	vx += ax * dt
	vy += ay * dt

	local nextX = state.x + vx * dt
	local nextY = state.y + vy * dt
	local nextSpeed = math.sqrt(vx * vx + vy * vy)
	local currentKE = 0.5 * mass * nextSpeed * nextSpeed

	-- 7. Zone Barrier wall checks (1500m, 4000m, 10000m)
	for _, barrier in ipairs(entities.barriers) do
		if not state.brokenBarriers[barrier.id] then
			if prevX < barrier.x and nextX >= barrier.x then
				if currentKE >= barrier.requiredEnergy then
					-- Shatter barrier!
					state.brokenBarriers[barrier.id] = true
					vx *= 0.90
					vy *= 0.92
					local bonus = math.floor(barrier.breakBonusBarya * stats.payoutMultiplier + 0.5)
					state.collectedBarya += bonus
					table.insert(state.pendingEvents, {
						kind = "BarrierBroken",
						id = barrier.id,
						label = barrier.zoneName .. " BREACHED!",
						baryaDelta = bonus,
					})
				else
					-- Insufficient kinetic energy: bounce & slow down
					nextX = barrier.x - 4
					vx = -math.clamp(math.abs(vx) * 0.35, 14, 42)
					vy = math.min(vy * 0.4, 8)
					table.insert(state.pendingEvents, {
						kind = "BarrierBlocked",
						id = barrier.id,
						label = "BARRIER TOO STRONG! UPGRADE SPEED",
						baryaDelta = 0,
					})
				end
			end
		end
	end

	-- 8. Breakable Palayok & Crystal target collisions
	for _, target in ipairs(entities.targets) do
		if not state.hitTargets[target.id] then
			local dx = nextX - target.x
			local dy = nextY - target.y
			local hitRadius = target.radius + 5 -- generous craft hitbox
			if (dx * dx + dy * dy) <= (hitRadius * hitRadius) then
				state.hitTargets[target.id] = true
				state.targetsHitCount += 1
				state.combo += 1
				if state.combo > state.maxCombo then
					state.maxCombo = state.combo
				end
				state.comboTimer = COMBO_DECAY_SECONDS

				local comboMult = 1.0 + (state.combo - 1) * 0.2
				local reward = math.floor(target.baryaReward * state.zoneMultiplier * comboMult * stats.payoutMultiplier + 0.5)
				state.collectedBarya += reward

				-- Small celebratory momentum/fuel kick
				vx += 6
				vy += 5
				state.fuel = math.min(state.maxFuel, state.fuel + 0.25)

				table.insert(state.pendingEvents, {
					kind = "TargetHit",
					id = target.id,
					label = string.upper(target.kind) .. " x" .. tostring(state.combo),
					baryaDelta = reward,
				})
			end
		end
	end

	state.elapsedTime += dt

	-- 9. Ground impact check (y <= 0)
	local groundY = UpgradeConfig.WorldLayout.groundY
	if nextY <= groundY and state.elapsedTime > 0.08 then
		if state.y > groundY and vy < 0 then
			local impactFrac = math.clamp((state.y - groundY) / math.max(state.y - nextY, 1e-4), 0, 1)
			state.x += vx * dt * impactFrac
		else
			state.x = nextX
		end
		state.y = groundY
		state.vx = 0
		state.vy = 0
		state.speed = 0
		state.kineticEnergy = 0
		state.isAirborne = false
		state.hasLanded = true
		state.thrusterFiring = false
		state.inThermal = false
	else
		state.x = nextX
		state.y = math.max(nextY, groundY)
		state.vx = vx
		state.vy = vy
		state.speed = math.sqrt(vx * vx + vy * vy)
		state.kineticEnergy = 0.5 * mass * state.speed * state.speed
	end

	-- 10. Update records, zone multipliers & Barya tally
	if state.x > state.distance then
		state.distance = state.x
	end
	if state.y > state.maxAltitude then
		state.maxAltitude = state.y
	end
	if state.speed > state.maxSpeed then
		state.maxSpeed = state.speed
	end

	local zone = UpgradeConfig.getZoneForDistance(state.distance)
	state.currentZoneIndex = zone.index
	state.currentZoneName = zone.name
	state.currentZoneColor = zone.accentColor
	state.zoneMultiplier = zone.multiplier

	if zone.multiplier > state.bestZoneMultiplier then
		state.bestZoneIndex = zone.index
		state.bestZoneName = zone.name
		state.bestZoneMultiplier = zone.multiplier
	end

	state.estimatedBarya = computeTotalBarya(
		state.distance,
		state.maxAltitude,
		state.collectedBarya,
		state.bestZoneMultiplier,
		stats
	)

	return state
end

return FlightSim
