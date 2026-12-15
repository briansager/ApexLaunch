--!strict
--[=[
	UpgradeConfig.luau
	"LIPAD NA!" — Filipino Fiesta & Folklore 3D Physics Launcher Configuration.
	Defines Barya currency, themed upgrade tiers (Bamboo/Tsinelas Ramp, Kwitis/Super Lolo Booster,
	Saranggola/Anahaw Glider, Jeepney-Chrome Payload), Mass vs. Lift tuning multipliers,
	Zone thresholds, and deterministic 3D world entity definitions shared by WorldBuilder & FlightSim.
]=]

export type UpgradeCategory = "Ramp" | "Booster" | "Glider" | "Payload"

export type LoadoutLevels = {
	Ramp: number,
	Booster: number,
	Glider: number,
	Payload: number,
}

export type RampTier = {
	level: number,
	name: string,
	cost: number,
	launchSpeedBonus: number, -- studs/s added to base launch velocity
	minAngleDeg: number,
	maxAngleDeg: number,
}

export type BoosterTier = {
	level: number,
	name: string,
	cost: number,
	thrustForce: number, -- Newtons
	fuelCapacity: number, -- Seconds-equivalent fuel units
	fuelBurnRate: number, -- Units per second while firing
	massDelta: number, -- kg added to craft
}

export type GliderTier = {
	level: number,
	name: string,
	cost: number,
	liftCoefficient: number, -- Dimensionless Cl multiplier
	dragCoefficient: number, -- Parasitic drag Cd0
	pitchRateDeg: number, -- deg/s pitch control authority
	massDelta: number, -- kg added to craft
}

export type PayloadTier = {
	level: number,
	name: string,
	cost: number,
	massDelta: number, -- kg added to craft
	payoutMultiplier: number, -- Barya multiplier
}

export type MassLiftTuning = {
	gravity: number, -- studs/s^2
	seaLevelAirDensity: number, -- kg/m^3
	atmosphereScaleHeight: number, -- studs (air thins exponentially with altitude)
	referenceWingArea: number,
	optimalAoADeg: number,
	stallAoADeg: number,
	inducedDragFactor: number,
	massLiftPenaltyExponent: number,
	referenceMass: number,
	minMassLiftScale: number,
	maxMassLiftScale: number,
	pitchMinDeg: number,
	pitchMaxDeg: number,
}

export type ZoneThreshold = {
	index: number,
	name: string,
	minDistance: number, -- studs/meters
	multiplier: number,
	accentColor: Color3,
}

export type ThermalDef = {
	id: string,
	x: number,
	yMin: number,
	yMax: number,
	radius: number,
	liftBoostVy: number, -- upward velocity boost per second while inside
}

export type TargetDef = {
	id: string,
	kind: "Palayok" | "Crystal",
	x: number,
	y: number,
	radius: number,
	baryaReward: number,
}

export type BarrierDef = {
	id: string,
	x: number,
	zoneName: string,
	requiredEnergy: number, -- 0.5 * mass * speed^2 needed to shatter
	breakBonusBarya: number,
	accentColor: Color3,
}

export type SkyRingDef = {
	id: string,
	x: number,
	y: number,
	radius: number,
	accentColor: Color3,
}

export type WorldEntities = {
	thermals: { ThermalDef },
	targets: { TargetDef },
	barriers: { BarrierDef },
	skyRings: { SkyRingDef },
}

export type CraftStats = {
	baseMass: number,
	totalMass: number,
	launchSpeed: number,
	minLaunchAngleDeg: number,
	maxLaunchAngleDeg: number,
	thrustForce: number,
	maxFuel: number,
	fuelBurnRate: number,
	liftCoefficient: number,
	dragCoefficient: number,
	pitchRateDeg: number,
	payoutMultiplier: number,
	massLiftScale: number,
	tuning: MassLiftTuning,
}

local UpgradeConfig = {}

UpgradeConfig.GameTitle = "LIPAD NA!"
UpgradeConfig.CurrencyName = "Barya"

-- Canonical 3D world layout shared between WorldBuilder.server.luau and FlightController
UpgradeConfig.WorldLayout = {
	flightZ = 0,
	groundY = 0,
	plazaTopY = 4,
	plazaSpawnPos = Vector3.new(-68, 8, 0),
	rampStartPos = Vector3.new(-42, 4, 0),
	rampLipPos = Vector3.new(0, 28, 0),
	rampWidth = 18,
	corridorMaxX = 13000,
	upgradePadPositions = {
		Ramp = Vector3.new(-52, 4.5, -24),
		Booster = Vector3.new(-52, 4.5, -8),
		Glider = Vector3.new(-52, 4.5, 8),
		Payload = Vector3.new(-52, 4.5, 24),
	},
	launchPadPos = Vector3.new(-32, 4.5, 0),
}

UpgradeConfig.StarterStats = {
	startingBarya = 150,
	baseMass = 115, -- kg
	baseLaunchSpeed = 78, -- studs/s
	basePitchRateDeg = 72,
	baseBaryaPerMeter = 0.45,
}

UpgradeConfig.MassLiftTuning = {
	gravity = 24.0, -- Tuned for lively 3D Roblox stud scale
	seaLevelAirDensity = 1.225,
	atmosphereScaleHeight = 1600,
	referenceWingArea = 1.65,
	optimalAoADeg = 15,
	stallAoADeg = 34,
	inducedDragFactor = 0.036,
	massLiftPenaltyExponent = 0.6,
	referenceMass = 145,
	minMassLiftScale = 0.5,
	maxMassLiftScale = 1.45,
	pitchMinDeg = -68,
	pitchMaxDeg = 82,
} :: MassLiftTuning

UpgradeConfig.Zones = {
	{
		index = 1,
		name = "Barangay Skies",
		minDistance = 0,
		multiplier = 1.0,
		accentColor = Color3.fromRGB(56, 189, 248), -- Sky cobalt
	},
	{
		index = 2,
		name = "Mayon Stratosphere",
		minDistance = 1500,
		multiplier = 2.5,
		accentColor = Color3.fromRGB(249, 115, 22), -- Volcanic fiesta orange
	},
	{
		index = 3,
		name = "Bakunawa Orbit",
		minDistance = 4000,
		multiplier = 6.0,
		accentColor = Color3.fromRGB(225, 29, 72), -- Crimson eclipse
	},
	{
		index = 4,
		name = "Bathala Space",
		minDistance = 10000,
		multiplier = 15.0,
		accentColor = Color3.fromRGB(250, 204, 21), -- Golden sun
	},
} :: { ZoneThreshold }

-- Bamboo / Tsinelas Ramp
UpgradeConfig.RampTiers = {
	{
		level = 1,
		name = "Kawayan Plank",
		cost = 0,
		launchSpeedBonus = 0,
		minAngleDeg = 18,
		maxAngleDeg = 68,
	},
	{
		level = 2,
		name = "Tsinelas Slingshot",
		cost = 200,
		launchSpeedBonus = 24,
		minAngleDeg = 15,
		maxAngleDeg = 72,
	},
	{
		level = 3,
		name = "Bamboo Catapult",
		cost = 750,
		launchSpeedBonus = 52,
		minAngleDeg = 12,
		maxAngleDeg = 76,
	},
	{
		level = 4,
		name = "Fiesta Mag-Kawayan",
		cost = 2400,
		launchSpeedBonus = 90,
		minAngleDeg = 10,
		maxAngleDeg = 80,
	},
	{
		level = 5,
		name = "Bathala Sky-Ramp",
		cost = 7500,
		launchSpeedBonus = 145,
		minAngleDeg = 8,
		maxAngleDeg = 82,
	},
} :: { RampTier }

-- Kwitis / Super Lolo Booster
UpgradeConfig.BoosterTiers = {
	{
		level = 1,
		name = "Kwitis Whistle",
		cost = 0,
		thrustForce = 4200,
		fuelCapacity = 3.6,
		fuelBurnRate = 1.0,
		massDelta = 16,
	},
	{
		level = 2,
		name = "Bawang Twin-Jet",
		cost = 240,
		thrustForce = 6400,
		fuelCapacity = 5.4,
		fuelBurnRate = 1.0,
		massDelta = 24,
	},
	{
		level = 3,
		name = "Super Lolo Rocket",
		cost = 900,
		thrustForce = 9600,
		fuelCapacity = 7.6,
		fuelBurnRate = 1.05,
		massDelta = 32,
	},
	{
		level = 4,
		name = "Judas Belt Afterburner",
		cost = 2800,
		thrustForce = 14200,
		fuelCapacity = 10.5,
		fuelBurnRate = 1.1,
		massDelta = 40,
	},
	{
		level = 5,
		name = "Mayon Magma Drive",
		cost = 8800,
		thrustForce = 21000,
		fuelCapacity = 14.5,
		fuelBurnRate = 1.15,
		massDelta = 48,
	},
} :: { BoosterTier }

-- Saranggola / Anahaw Glider
UpgradeConfig.GliderTiers = {
	{
		level = 1,
		name = "Anahaw Leaf Wings",
		cost = 0,
		liftCoefficient = 0.72,
		dragCoefficient = 0.032,
		pitchRateDeg = 72,
		massDelta = 10,
	},
	{
		level = 2,
		name = "Papel de Hapon Kite",
		cost = 220,
		liftCoefficient = 0.98,
		dragCoefficient = 0.026,
		pitchRateDeg = 86,
		massDelta = 13,
	},
	{
		level = 3,
		name = "Saranggola Delta",
		cost = 820,
		liftCoefficient = 1.30,
		dragCoefficient = 0.021,
		pitchRateDeg = 100,
		massDelta = 15,
	},
	{
		level = 4,
		name = "Guryon Carbon Rig",
		cost = 2600,
		liftCoefficient = 1.68,
		dragCoefficient = 0.016,
		pitchRateDeg = 116,
		massDelta = 17,
	},
	{
		level = 5,
		name = "Ibong Adarna Wings",
		cost = 8200,
		liftCoefficient = 2.15,
		dragCoefficient = 0.012,
		pitchRateDeg = 132,
		massDelta = 19,
	},
} :: { GliderTier }

-- Jeepney-Chrome Payload
UpgradeConfig.PayloadTiers = {
	{
		level = 1,
		name = "Tanso Bell",
		cost = 0,
		massDelta = 8,
		payoutMultiplier = 1.0,
	},
	{
		level = 2,
		name = "Jeepney Horse Crest",
		cost = 300,
		massDelta = 20,
		payoutMultiplier = 1.6,
	},
	{
		level = 3,
		name = "Jeepney-Chrome Grill",
		cost = 1050,
		massDelta = 36,
		payoutMultiplier = 2.6,
	},
	{
		level = 4,
		name = "Fiesta Lechon Vault",
		cost = 3400,
		massDelta = 56,
		payoutMultiplier = 4.2,
	},
	{
		level = 5,
		name = "Golden Sarimanok",
		cost = 9800,
		massDelta = 80,
		payoutMultiplier = 7.0,
	},
} :: { PayloadTier }

UpgradeConfig.DefaultLoadout = {
	Ramp = 1,
	Booster = 1,
	Glider = 1,
	Payload = 1,
} :: LoadoutLevels

UpgradeConfig.CategoryMeta = {
	Ramp = {
		displayName = "Bamboo / Tsinelas Ramp",
		shortName = "RAMP",
		accentColor = Color3.fromRGB(250, 204, 21),
	},
	Booster = {
		displayName = "Kwitis / Super Lolo Booster",
		shortName = "BOOSTER",
		accentColor = Color3.fromRGB(225, 29, 72),
	},
	Glider = {
		displayName = "Saranggola / Anahaw Glider",
		shortName = "GLIDER",
		accentColor = Color3.fromRGB(56, 189, 248),
	},
	Payload = {
		displayName = "Jeepney-Chrome Payload",
		shortName = "PAYLOAD",
		accentColor = Color3.fromRGB(244, 246, 250),
	},
}

local function clampTierIndex(level: number, maxCount: number): number
	return math.clamp(math.floor(level), 1, maxCount)
end

function UpgradeConfig.getRampTier(level: number): RampTier
	return UpgradeConfig.RampTiers[clampTierIndex(level, #UpgradeConfig.RampTiers)]
end

function UpgradeConfig.getBoosterTier(level: number): BoosterTier
	return UpgradeConfig.BoosterTiers[clampTierIndex(level, #UpgradeConfig.BoosterTiers)]
end

function UpgradeConfig.getGliderTier(level: number): GliderTier
	return UpgradeConfig.GliderTiers[clampTierIndex(level, #UpgradeConfig.GliderTiers)]
end

function UpgradeConfig.getPayloadTier(level: number): PayloadTier
	return UpgradeConfig.PayloadTiers[clampTierIndex(level, #UpgradeConfig.PayloadTiers)]
end

function UpgradeConfig.getMaxLevel(category: UpgradeCategory): number
	if category == "Ramp" then
		return #UpgradeConfig.RampTiers
	elseif category == "Booster" then
		return #UpgradeConfig.BoosterTiers
	elseif category == "Glider" then
		return #UpgradeConfig.GliderTiers
	else
		return #UpgradeConfig.PayloadTiers
	end
end

function UpgradeConfig.getTierInfo(category: UpgradeCategory, level: number): (string, number)
	if category == "Ramp" then
		local t = UpgradeConfig.getRampTier(level)
		return t.name, t.cost
	elseif category == "Booster" then
		local t = UpgradeConfig.getBoosterTier(level)
		return t.name, t.cost
	elseif category == "Glider" then
		local t = UpgradeConfig.getGliderTier(level)
		return t.name, t.cost
	else
		local t = UpgradeConfig.getPayloadTier(level)
		return t.name, t.cost
	end
end

function UpgradeConfig.getNextUpgradeCost(category: UpgradeCategory, currentLevel: number): (number?, string?)
	local maxLvl = UpgradeConfig.getMaxLevel(category)
	if currentLevel >= maxLvl then
		return nil, nil
	end
	local nextName, nextCost = UpgradeConfig.getTierInfo(category, currentLevel + 1)
	return nextCost, nextName
end

function UpgradeConfig.getZoneForDistance(distance: number): ZoneThreshold
	local selected = UpgradeConfig.Zones[1]
	for _, zone in ipairs(UpgradeConfig.Zones) do
		if distance >= zone.minDistance then
			selected = zone
		end
	end
	return selected
end

function UpgradeConfig.buildCraftStats(loadout: LoadoutLevels?): CraftStats
	local levels: LoadoutLevels = loadout or UpgradeConfig.DefaultLoadout
	local ramp = UpgradeConfig.getRampTier(levels.Ramp)
	local booster = UpgradeConfig.getBoosterTier(levels.Booster)
	local glider = UpgradeConfig.getGliderTier(levels.Glider)
	local payload = UpgradeConfig.getPayloadTier(levels.Payload)
	local tuning = UpgradeConfig.MassLiftTuning

	local totalMass = UpgradeConfig.StarterStats.baseMass
		+ booster.massDelta
		+ glider.massDelta
		+ payload.massDelta

	local rawMassScale = (tuning.referenceMass / math.max(totalMass, 1)) ^ tuning.massLiftPenaltyExponent
	local massLiftScale = math.clamp(rawMassScale, tuning.minMassLiftScale, tuning.maxMassLiftScale)

	return {
		baseMass = UpgradeConfig.StarterStats.baseMass,
		totalMass = totalMass,
		launchSpeed = UpgradeConfig.StarterStats.baseLaunchSpeed + ramp.launchSpeedBonus,
		minLaunchAngleDeg = ramp.minAngleDeg,
		maxLaunchAngleDeg = ramp.maxAngleDeg,
		thrustForce = booster.thrustForce,
		maxFuel = booster.fuelCapacity,
		fuelBurnRate = booster.fuelBurnRate,
		liftCoefficient = glider.liftCoefficient,
		dragCoefficient = glider.dragCoefficient,
		pitchRateDeg = glider.pitchRateDeg,
		payoutMultiplier = payload.payoutMultiplier,
		massLiftScale = massLiftScale,
		tuning = tuning,
	}
end

-- Deterministic generator for 3D thermals, Palayok/Crystal targets, Sky Rings, and Zone Barriers
local cachedEntities: WorldEntities? = nil

function UpgradeConfig.getWorldEntities(): WorldEntities
	if cachedEntities then
		return cachedEntities
	end

	local barriers: { BarrierDef } = {
		{
			id = "Barrier_Mayon",
			x = 1500,
			zoneName = "MAYON STRATOSPHERE",
			requiredEnergy = 720000, -- ~98 studs/s at 150kg
			breakBonusBarya = 350,
			accentColor = Color3.fromRGB(249, 115, 22),
		},
		{
			id = "Barrier_Bakunawa",
			x = 4000,
			zoneName = "BAKUNAWA ORBIT",
			requiredEnergy = 2400000, -- ~165 studs/s at 175kg
			breakBonusBarya = 1200,
			accentColor = Color3.fromRGB(225, 29, 72),
		},
		{
			id = "Barrier_Bathala",
			x = 10000,
			zoneName = "BATHALA SPACE",
			requiredEnergy = 6200000, -- ~245 studs/s at 205kg
			breakBonusBarya = 4500,
			accentColor = Color3.fromRGB(250, 204, 21),
		},
	}

	local thermals: { ThermalDef } = {}
	local thermalXs = {
		260, 580, 940, 1280,
		1850, 2320, 2860, 3450,
		4450, 5200, 6100, 7100, 8250, 9350,
		10650, 11550,
	}
	for i, tx in ipairs(thermalXs) do
		local heightTop = 260 + ((i * 73) % 240)
		if tx > 4000 then
			heightTop += 180
		end
		table.insert(thermals, {
			id = "Thermal_" .. tostring(i),
			x = tx,
			yMin = 0,
			yMax = heightTop,
			radius = 34,
			liftBoostVy = 46 + (i % 3) * 10,
		})
	end

	local targets: { TargetDef } = {}
	local targetIndex = 0
	local clusterXs = {
		160, 340, 520, 740, 1020, 1340,
		1720, 2100, 2560, 3050, 3620,
		4300, 4950, 5700, 6550, 7500, 8600, 9600,
		10450, 11250, 11950,
	}
	for cIdx, cx in ipairs(clusterXs) do
		local baseAlt = 70 + ((cIdx * 59) % 190)
		if cx > 1500 then
			baseAlt += 60
		end
		if cx > 4000 then
			baseAlt += 90
		end

		-- 3 targets in a sweeping fiesta arc per cluster
		for j = -1, 1 do
			targetIndex += 1
			local isCrystal = (targetIndex % 3 == 0) or (cx >= 4000)
			local kind: "Palayok" | "Crystal" = if isCrystal then "Crystal" else "Palayok"
			local reward = if isCrystal then 45 else 25
			if cx >= 1500 then
				reward *= 2
			end
			if cx >= 4000 then
				reward *= 2
			end

			table.insert(targets, {
				id = "Target_" .. tostring(targetIndex),
				kind = kind,
				x = cx + j * 38,
				y = baseAlt + (1 - math.abs(j)) * 22,
				radius = 15,
				baryaReward = reward,
			})
		end
	end

	local skyRings: { SkyRingDef } = {}
	local ringXs = { 420, 1120, 2000, 3250, 4800, 6800, 8900, 10900, 12100 }
	for i, rx in ipairs(ringXs) do
		local zone = UpgradeConfig.getZoneForDistance(rx)
		table.insert(skyRings, {
			id = "SkyRing_" .. tostring(i),
			x = rx,
			y = 110 + ((i * 67) % 180) + (if rx > 4000 then 80 else 0),
			radius = 30,
			accentColor = zone.accentColor,
		})
	end

	local entities: WorldEntities = {
		thermals = thermals,
		targets = targets,
		barriers = barriers,
		skyRings = skyRings,
	}
	cachedEntities = entities
	return entities
end

return UpgradeConfig
