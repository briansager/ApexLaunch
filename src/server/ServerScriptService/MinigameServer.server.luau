--!strict
--[=[
	MinigameServer.server.luau
	Server-authoritative economy, leaderstats (Barya), payout validation,
	and Sari-Sari Store cosmetic/trail equipment for the Barangay Fiesta Hub.
]=]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

-- Explicitly enable native Shift Lock and comfortable third-person zoom defaults
StarterPlayer.EnableMouseLockOption = true
StarterPlayer.CameraMaxZoomDistance = 48
StarterPlayer.CameraMinZoomDistance = 4
StarterPlayer.DevComputerCameraMovementMode = Enum.DevComputerCameraMovementMode.UserChoice

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local AwardBarya = Remotes:WaitForChild("AwardBarya") :: RemoteEvent
local BuyItem = Remotes:WaitForChild("BuyItem") :: RemoteFunction
local SyncData = Remotes:WaitForChild("SyncData") :: RemoteEvent
local TrainPower = Remotes:WaitForChild("TrainPower") :: RemoteEvent
local OpenPalayok = Remotes:WaitForChild("OpenPalayok") :: RemoteEvent
local EquipTrophy = Remotes:WaitForChild("EquipTrophy") :: RemoteEvent
local PlaceTrophy = Remotes:WaitForChild("PlaceTrophy") :: RemoteEvent
local MythicAnnouncement = Remotes:WaitForChild("MythicAnnouncement") :: RemoteEvent
local UpgradeBahay = Remotes:WaitForChild("UpgradeBahay") :: RemoteEvent
local CollectLotIncome = Remotes:WaitForChild("CollectLotIncome") :: RemoteEvent
local PlaceLotTrophy = Remotes:WaitForChild("PlaceLotTrophy") :: RemoteEvent
local EquipBestTrophies = Remotes:WaitForChild("EquipBestTrophies") :: RemoteEvent
local RangeHit = Remotes:WaitForChild("RangeHit") :: RemoteEvent
local UnlockGame = Remotes:WaitForChild("UnlockGame") :: RemoteEvent
-- [TEMP QA TEST HELPER - REMOVE BEFORE RELEASE]
local AddInfiniteMoney = Remotes:WaitForChild("AddInfiniteMoney") :: RemoteEvent

-- Shoot-an-Animal / Fiesta Range progression & pen remotes (grouped to keep top-level locals lean)
local SimRemotes = {
	BuyGear = Remotes:WaitForChild("BuyGear") :: RemoteEvent,
	EquipGear = Remotes:WaitForChild("EquipGear") :: RemoteEvent,
	UpgradeDummy = Remotes:WaitForChild("UpgradeDummy") :: RemoteEvent,
	UpgradePenSlots = Remotes:WaitForChild("UpgradePenSlots") :: RemoteEvent,
	SellTrophy = Remotes:WaitForChild("SellTrophy") :: RemoteEvent,
	PickUpTrophy = Remotes:WaitForChild("PickUpTrophy") :: RemoteEvent,
	EquipTrail = Remotes:WaitForChild("EquipTrail") :: RemoteEvent,
}

type TrophyEntry = {
	level: number,
	bestVariant: string,
	count: number,
}

type TumbangPresoStats = {
	level: number,
	bestStreak: number,
	hits: number,
	statValue: number,
}

type HampasPalayokStats = {
	level: number,
	smashes: number,
	bestCombo: number,
	statValue: number,
}

type LuksongTinikStats = {
	level: number,
	maxStack: number,
	clears: number,
	statValue: number,
}

type PaloSeboStats = {
	level: number,
	maxHeight: number,
	summits: number,
	statValue: number,
}

type OpenRangeStats = {
	level: number,
	rangePower: number,
	farHits: number,
	statValue: number,
}

type GameStatsMap = {
	TumbangPreso: TumbangPresoStats,
	HampasPalayok: HampasPalayokStats,
	LuksongTinik: LuksongTinikStats,
	PaloSebo: PaloSeboStats,
	OpenRange: OpenRangeStats,
}

type PlacedPedestalEntry = {
	owner: Player,
	trophyId: string,
	variantId: string,
	level: number,
	ratePerMin: number,
}

type TrophyInstance = {
	uid: string,
	trophyId: string,
	variantId: string,
	sizeTier: string,
	phpPerSec: number,
	equippedSlot: number?,
}

type UnlockAlert = {
	kind: string,
	targetId: string,
	title: string,
	cost: number,
}

type WingPartEntry = {
	part: BasePart,
	restLocalCF: CFrame,
	sideSign: number,
}

type AnimatedPenTrophy = {
	lotId: number,
	model: Model,
	lotCF: CFrame,
	groundY: number,
	pivotHeightOffset: number,
	minX: number,
	maxX: number,
	minZ: number,
	maxZ: number,
	posX: number,
	posZ: number,
	targetX: number,
	targetZ: number,
	headingYaw: number,
	moveBlend: number,
	pauseUntil: number,
	turnUntil: number,
	currentCF: CFrame,
	moveStyle: string,
	speed: number,
	hoverHeight: number,
	bounceAmp: number,
	phaseOffset: number,
	startTime: number,
	celebrateStart: number,
	celebrateUntil: number,
	celebrateSpinDir: number,
	wingParts: { WingPartEntry },
}

type PlayerProfile = {
	baryaValue: NumberValue,
	throwPower: number,
	owned: { [string]: boolean },
	equipped: { [string]: boolean },
	ownedGear: { [string]: boolean },
	equippedGearId: string,
	dummyStage: number,
	penSlotTier: number,
	unlockedTrails: { [string]: boolean },
	equippedTrailId: string?,
	trophyInstances: { TrophyInstance },
	discoveredTrophies: { [string]: boolean },
	trophies: { [string]: TrophyEntry },
	equippedTrophy: string?,
	unlockedGames: { [string]: boolean },
	gameStats: GameStatsMap,
	minigameStreaks: { [string]: number },
	lastPayout: { [string]: number },
	lastTrainAuto: number,
	lastTrainBonus: number,
	lastRangeHit: number,
	rangeStreak: number,
	lastGachaRoll: number,
	lastAnnouncement: number,
	lastEquipBest: number,
	lotId: number?,
	houseStage: number,
	lotStoredPhp: number,
	lotTrophies: { [number]: PlacedPedestalEntry },
}

local profiles: { [Player]: PlayerProfile } = {}
local placedPedestals: { [number]: PlacedPedestalEntry } = {}
local lotOwners: { [number]: Player } = {}
local animatedPenTrophies: { [string]: AnimatedPenTrophy } = {}
local trophyUidCounter = 0
local assignLotToPlayer: (player: Player) -> ()
local refreshLotVisuals: (lotId: number) -> ()
local spawnPenTrophy: (profile: PlayerProfile, slotIdx: number, inst: TrophyInstance) -> boolean
local clearPenSlot: (lotId: number, slotIdx: number) -> ()
local rebuildLotDummyModel: (lotId: number, dummyStage: number) -> ()
local rebuildLotVisuals: (
	lotIndex: number,
	stage: number,
	ownerName: string?,
	ratePerSec: number?,
	playPopTween: boolean?
) -> ()

local function getStageBonusRange(profile: PlayerProfile): number
	local stageDef = GameConfig.getBahayStage(profile.houseStage)
	return if stageDef then stageDef.bonusRange else 0
end

local function getEquippedGear(profile: PlayerProfile): GameConfig.GearDef?
	return GameConfig.getGear(profile.equippedGearId) or GameConfig.getGear("KawayanTirador")
end

local function getEffectiveBonusRange(profile: PlayerProfile): number
	local gear = getEquippedGear(profile)
	local gearBonus = if gear then gear.rangeBonus else 0
	return getStageBonusRange(profile) + gearBonus
end

local function getMaxPenSlots(profile: PlayerProfile): number
	local tierDef = GameConfig.getPenSlotTier(profile.penSlotTier)
	return if tierDef then tierDef.slots else 4
end

local function findBiomeByIdOrTrail(idOrTrail: string): GameConfig.BiomeDef?
	local byId = GameConfig.getBiome(idOrTrail)
	if byId then
		return byId
	end
	for _, biomeId in ipairs(GameConfig.BiomeOrder) do
		local b = GameConfig.getBiome(biomeId)
		if b and b.trailId == idOrTrail then
			return b
		end
	end
	return nil
end

local function getEquippedTrailBonus(profile: PlayerProfile): number
	if not profile.equippedTrailId then
		return 0
	end
	local biome = findBiomeByIdOrTrail(profile.equippedTrailId)
	return if biome then biome.trailBonus else 0
end

local function computeLotPhpPerSec(profile: PlayerProfile): number
	local stageDef = GameConfig.getBahayStage(profile.houseStage)
	local incomeMult = if stageDef then stageDef.incomeMult else 1
	local trophyRate = 0
	for _, inst in ipairs(profile.trophyInstances) do
		if inst.equippedSlot ~= nil then
			trophyRate += inst.phpPerSec
		end
	end
	if trophyRate <= 0 then
		return 0
	end
	local setBonus = GameConfig.computeSetBonus(profile.trophies)
	local trailBonus = getEquippedTrailBonus(profile)
	return math.max(1, math.floor(trophyRate * incomeMult * (1 + setBonus + trailBonus) + 0.5))
end

local function computeLotPhpPerMin(profile: PlayerProfile): number
	return computeLotPhpPerSec(profile) * 60
end

local function countEquippedPenTrophies(profile: PlayerProfile): number
	local count = 0
	for _, inst in ipairs(profile.trophyInstances) do
		if inst.equippedSlot ~= nil then
			count += 1
		end
	end
	return count
end

local function findFreePenSlot(profile: PlayerProfile): number?
	local maxSlots = getMaxPenSlots(profile)
	local used: { [number]: boolean } = {}
	for _, inst in ipairs(profile.trophyInstances) do
		if inst.equippedSlot ~= nil then
			used[inst.equippedSlot] = true
		end
	end
	for slot = 1, maxSlots do
		if not used[slot] then
			return slot
		end
	end
	return nil
end

local function computeUnlockAlerts(profile: PlayerProfile): { UnlockAlert }
	local alerts: { UnlockAlert } = {}
	local barya = profile.baryaValue.Value

	local nextDummy = GameConfig.getDummyStage(profile.dummyStage + 1)
	if nextDummy and barya >= nextDummy.cost then
		table.insert(alerts, {
			kind = "Dummy",
			targetId = tostring(nextDummy.stage),
			title = "NEW DUMMY UNLOCKED!",
			cost = nextDummy.cost,
		})
	end

	local nextPen = GameConfig.getPenSlotTier(profile.penSlotTier + 1)
	if nextPen and barya >= nextPen.cost then
		table.insert(alerts, {
			kind = "PenSlots",
			targetId = tostring(nextPen.tier),
			title = "NEW PEN SIZE UNLOCKED!",
			cost = nextPen.cost,
		})
	end

	local bestAffordableGear: GameConfig.GearDef? = nil
	for _, gearId in ipairs(GameConfig.GearOrder) do
		if not profile.ownedGear[gearId] then
			local gear = GameConfig.getGear(gearId)
			if gear and barya >= gear.cost then
				bestAffordableGear = gear
			end
		end
	end
	if bestAffordableGear then
		table.insert(alerts, {
			kind = "Gear",
			targetId = bestAffordableGear.id,
			title = "NEW GEAR UNLOCKED!",
			cost = bestAffordableGear.cost,
		})
	end

	return alerts
end

type DisplayedTrophySyncEntry = {
	slot: number,
	slotIdx: number,
	trophyId: string,
	variant: string,
	variantId: string,
	level: number,
	rate: number,
	ratePerMin: number,
}

local function buildDisplayedTrophiesPayload(profile: PlayerProfile): { DisplayedTrophySyncEntry }
	local list: { DisplayedTrophySyncEntry } = {}
	for _, inst in ipairs(profile.trophyInstances) do
		if inst.equippedSlot ~= nil then
			local ratePerMin = inst.phpPerSec * 60
			table.insert(list, {
				slot = inst.equippedSlot,
				slotIdx = inst.equippedSlot,
				trophyId = inst.trophyId,
				variant = inst.variantId,
				variantId = inst.variantId,
				level = 1,
				rate = ratePerMin,
				ratePerMin = ratePerMin,
			})
		end
	end
	table.sort(list, function(a: DisplayedTrophySyncEntry, b: DisplayedTrophySyncEntry): boolean
		if a.ratePerMin ~= b.ratePerMin then
			return a.ratePerMin > b.ratePerMin
		end
		return a.slotIdx < b.slotIdx
	end)
	return list
end

local function pushSync(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	if profile.lotId and refreshLotVisuals then
		refreshLotVisuals(profile.lotId)
	end
	local lotPerSec = computeLotPhpPerSec(profile)
	SyncData:FireClient(player, {
		barya = profile.baryaValue.Value,
		throwPower = profile.throwPower,
		maxRange = GameConfig.getMaxRangeStuds(profile.throwPower, getEffectiveBonusRange(profile)),
		owned = profile.owned,
		equipped = profile.equipped,
		ownedGear = profile.ownedGear,
		equippedGearId = profile.equippedGearId,
		dummyStage = profile.dummyStage,
		penSlotTier = profile.penSlotTier,
		maxPenSlots = getMaxPenSlots(profile),
		unlockedTrails = profile.unlockedTrails,
		equippedTrailId = profile.equippedTrailId,
		trophyInstances = profile.trophyInstances,
		discoveredTrophies = profile.discoveredTrophies,
		unlockAlerts = computeUnlockAlerts(profile),
		trophies = profile.trophies,
		equippedTrophy = profile.equippedTrophy,
		lotId = profile.lotId,
		houseStage = profile.houseStage,
		lotStoredPhp = math.floor(profile.lotStoredPhp),
		lotPhpPerSec = lotPerSec,
		lotPhpPerMin = lotPerSec * 60,
		lotPlacedCount = countEquippedPenTrophies(profile),
		displayedTrophies = buildDisplayedTrophiesPayload(profile),
		unlockedGames = profile.unlockedGames,
		gameStats = profile.gameStats,
	})
end

-- ============================================================================
-- 3D FILIPINO FIESTA TROPHY BUILDER (CARRY & PEDESTAL STATUES)
-- ============================================================================
local function createTrophyVisualModel(
	trophyId: string,
	variant: string?,
	scale: number?,
	anchored: boolean?,
	parent: Instance?
): (Model, BasePart)
	local variantId = variant or "Normal"
	local scaleMult = scale or 1
	local isAnchored = if anchored == nil then true else anchored

	local model = GameConfig.buildTrophyModel(trophyId, variantId, scaleMult)
	if parent then
		model.Parent = parent
	end

	local root: BasePart? = model.PrimaryPart
	if not root then
		local firstPart = model:FindFirstChildWhichIsA("BasePart", true)
		if firstPart then
			root = firstPart
			model.PrimaryPart = firstPart
		else
			local fallback = Instance.new("Part")
			fallback.Name = "Root"
			fallback.Size = Vector3.new(0.4, 0.4, 0.4)
			fallback.Transparency = 1
			fallback.Anchored = isAnchored
			fallback.CanCollide = false
			fallback.Massless = true
			fallback.CFrame = CFrame.identity
			fallback.Parent = model
			model.PrimaryPart = fallback
			root = fallback
		end
	end
	local resolvedRoot = root :: BasePart

	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = isAnchored
			desc.CanCollide = false
			desc.Massless = true
			if not isAnchored and desc ~= resolvedRoot then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = resolvedRoot
				weld.Part1 = desc
				weld.Parent = resolvedRoot
			end
		end
	end

	-- Preserve variant & rarity sparkles/glow for Golden, Crystal, Bathala, Giant, Legendary, Mythic, and Celestial folklore
	local trophyDef = GameConfig.getTrophy(trophyId)
	local variantDef = GameConfig.getTrophyVariant(variantId)
	local rarityDef = if trophyDef then GameConfig.Rarities[trophyDef.rarity] else nil
	local rarityColor = if rarityDef then rarityDef.color else GameConfig.Colors.SunYellow
	local isSpecialVariant = (
		variantDef.id == "Golden"
		or variantDef.id == "Crystal"
		or variantDef.id == "Bathala"
		or variantDef.id == "Giant"
	)
	local isHighRarity = trophyDef ~= nil
		and (trophyDef.rarity == "Legendary" or trophyDef.rarity == "Mythic" or trophyDef.rarity == "Celestial")

	if isSpecialVariant or isHighRarity then
		local auraColor = if variantDef.id == "Bathala" or variantDef.id == "Crystal"
			then variantDef.color
			elseif trophyDef and (trophyDef.rarity == "Mythic" or trophyDef.rarity == "Celestial") then rarityColor
			elseif variantDef.id == "Golden" then GameConfig.Colors.SunYellow
			elseif variantDef.id == "Giant" then variantDef.color
			else rarityColor

		if resolvedRoot:FindFirstChildOfClass("Sparkles") == nil then
			local sp = Instance.new("Sparkles")
			sp.SparkleColor = auraColor
			sp.Parent = resolvedRoot
		end
		if resolvedRoot:FindFirstChildOfClass("PointLight") == nil then
			local light = Instance.new("PointLight")
			light.Color = auraColor
			light.Brightness = if variantDef.id == "Bathala"
					or (trophyDef and (trophyDef.rarity == "Mythic" or trophyDef.rarity == "Celestial"))
				then 2.0
				elseif isSpecialVariant then 1.7
				else 1.5
			light.Range = 12 * math.max(scaleMult * variantDef.scale, 0.75)
			light.Parent = resolvedRoot
		end
	end

	return model, resolvedRoot
end

local function computePedestalPivotCFrame(model: Model, surfaceCF: CFrame, clearanceY: number?): (CFrame, Vector3)
	model:PivotTo(surfaceCF)
	local bboxCF, bboxSize = model:GetBoundingBox()
	local bboxBottomY = bboxCF.Position.Y - (bboxSize.Y * 0.5)
	local targetBottomY = surfaceCF.Position.Y + (clearanceY or 0)
	local deltaY = targetBottomY - bboxBottomY
	return surfaceCF * CFrame.new(0, deltaY, 0), bboxSize
end

local function applyCarriedTrophyToCharacter(player: Player, character: Model)
	local old = character:FindFirstChild("FiestaCarriedTrophy")
	if old then
		old:Destroy()
	end
	local profile = profiles[player]
	if not profile or not profile.equippedTrophy then
		return
	end
	local trophyDef = GameConfig.getTrophy(profile.equippedTrophy)
	local entry = profile.trophies[profile.equippedTrophy]
	if not trophyDef or not entry then
		return
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return
	end

	local variantDef = GameConfig.getTrophyVariant(entry.bestVariant)
	local holder = Instance.new("Folder")
	holder.Name = "FiestaCarriedTrophy"
	holder.Parent = character

	local model, root = createTrophyVisualModel(trophyDef.id, variantDef.id, 0.42, false, holder)
	model:PivotTo(hrp.CFrame * CFrame.new(0, 0.5, -1.85))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hrp
	weld.Part1 = root
	weld.Parent = root
end

local function applyCosmeticsToCharacter(player: Player, character: Model)
	local profile = profiles[player]
	if not profile then
		return
	end

	local hrpInst = character:WaitForChild("HumanoidRootPart", 5)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not hrpInst or not hrpInst:IsA("BasePart") then
		return
	end
	local hrp: BasePart = hrpInst

	-- Clean up previous fiesta cosmetics before re-applying
	local oldFolder = character:FindFirstChild("FiestaCosmetics")
	if oldFolder then
		oldFolder:Destroy()
	end

	local cosmetics = Instance.new("Folder")
	cosmetics.Name = "FiestaCosmetics"
	cosmetics.Parent = character

	-- 1. Fiesta Rainbow Trail
	if profile.equipped["RainbowTrail"] then
		local attTop = Instance.new("Attachment")
		attTop.Position = Vector3.new(0, 1.2, 0.6)
		attTop.Parent = hrp

		local attBot = Instance.new("Attachment")
		attBot.Position = Vector3.new(0, -1.2, 0.6)
		attBot.Parent = hrp

		local trail = Instance.new("Trail")
		trail.Name = "FiestaRainbowTrail"
		trail.Attachment0 = attTop
		trail.Attachment1 = attBot
		trail.Lifetime = 0.75
		trail.LightEmission = 0.8
		trail.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, GameConfig.Colors.FiestaRed),
			ColorSequenceKeypoint.new(0.33, GameConfig.Colors.SunYellow),
			ColorSequenceKeypoint.new(0.66, GameConfig.Colors.LeafGreen),
			ColorSequenceKeypoint.new(1, GameConfig.Colors.SkyBlue),
		})
		trail.Transparency = NumberSequence.new(0.1, 1)
		trail.Parent = cosmetics

		-- Keep attachments inside cosmetics cleanup via Destroying hook
		cosmetics.Destroying:Connect(function()
			attTop:Destroy()
			attBot:Destroy()
		end)
	end

	-- 2. Fiesta Salakot Hat + golden sparkle aura
	if profile.equipped["FiestaSalakot"] then
		local head = character:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local brim = Instance.new("Part")
			brim.Name = "SalakotBrim"
			brim.Shape = Enum.PartType.Cylinder
			brim.Size = Vector3.new(0.45, 3.8, 3.8)
			brim.Color = GameConfig.Colors.SunYellow
			brim.Material = Enum.Material.WoodPlanks
			brim.CanCollide = false
			brim.Massless = true
			brim.CFrame = head.CFrame * CFrame.new(0, 0.75, 0) * CFrame.Angles(0, 0, math.pi / 2)
			brim.Parent = cosmetics

			local brimWeld = Instance.new("WeldConstraint")
			brimWeld.Part0 = head
			brimWeld.Part1 = brim
			brimWeld.Parent = brim

			local crown = Instance.new("Part")
			crown.Name = "SalakotCrown"
			crown.Shape = Enum.PartType.Ball
			crown.Size = Vector3.new(1.5, 1.1, 1.5)
			crown.Color = GameConfig.Colors.FiestaRed
			crown.Material = Enum.Material.Neon
			crown.CanCollide = false
			crown.Massless = true
			crown.CFrame = head.CFrame * CFrame.new(0, 1.15, 0)
			crown.Parent = cosmetics

			local crownWeld = Instance.new("WeldConstraint")
			crownWeld.Part0 = head
			crownWeld.Part1 = crown
			crownWeld.Parent = crown

			local sparkles = Instance.new("Sparkles")
			sparkles.SparkleColor = GameConfig.Colors.SunYellow
			sparkles.Parent = crown
		end
	end

	-- 3. Golden Tsinelas aura
	if profile.equipped["GoldenTsinelas"] then
		local light = Instance.new("PointLight")
		light.Color = GameConfig.Colors.SunYellow
		light.Brightness = 1.6
		light.Range = 12
		light.Parent = hrp

		cosmetics.Destroying:Connect(function()
			light:Destroy()
		end)
	end

	-- 4. Turbo Fiesta Boots walkspeed boost
	if humanoid then
		humanoid.WalkSpeed = if profile.equipped["TurboBoots"] then 24 else 16
	end

	-- 5. Mythic Fiesta Aura (blazing crimson-gold glow, sparkles & trail)
	if profile.equipped["MythicFiestaAura"] then
		local mythicColor = GameConfig.Rarities.Mythic.color
		local mythicLight = Instance.new("PointLight")
		mythicLight.Color = mythicColor
		mythicLight.Brightness = 2.4
		mythicLight.Range = 18
		mythicLight.Parent = hrp

		local mythicSparkles = Instance.new("Sparkles")
		mythicSparkles.SparkleColor = mythicColor
		mythicSparkles.Parent = hrp

		local attTop = Instance.new("Attachment")
		attTop.Position = Vector3.new(0, 1.8, 0.7)
		attTop.Parent = hrp

		local attBot = Instance.new("Attachment")
		attBot.Position = Vector3.new(0, -1.8, 0.7)
		attBot.Parent = hrp

		local mythicTrail = Instance.new("Trail")
		mythicTrail.Name = "MythicFiestaTrail"
		mythicTrail.Attachment0 = attTop
		mythicTrail.Attachment1 = attBot
		mythicTrail.Lifetime = 0.9
		mythicTrail.LightEmission = 1
		mythicTrail.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, mythicColor),
			ColorSequenceKeypoint.new(0.5, GameConfig.Colors.SunYellow),
			ColorSequenceKeypoint.new(1, GameConfig.Colors.FiestaRed),
		})
		mythicTrail.Transparency = NumberSequence.new(0.05, 1)
		mythicTrail.Parent = cosmetics

		cosmetics.Destroying:Connect(function()
			mythicLight:Destroy()
			mythicSparkles:Destroy()
			attTop:Destroy()
			attBot:Destroy()
		end)
	end

	-- 6. Celestial Bituin Halo (radiant starlight halo + celestial ribbon trail)
	if profile.equipped["CelestialBituinCrown"] then
		local celestialColor = GameConfig.Rarities.Celestial.color
		local head = character:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local halo = Instance.new("Part")
			halo.Name = "CelestialHalo"
			halo.Shape = Enum.PartType.Cylinder
			halo.Size = Vector3.new(0.28, 3.2, 3.2)
			halo.Color = celestialColor
			halo.Material = Enum.Material.Neon
			halo.CanCollide = false
			halo.Massless = true
			halo.CFrame = head.CFrame * CFrame.new(0, 1.55, 0) * CFrame.Angles(0, 0, math.pi / 2)
			halo.Parent = cosmetics

			local haloWeld = Instance.new("WeldConstraint")
			haloWeld.Part0 = head
			haloWeld.Part1 = halo
			haloWeld.Parent = halo

			local starSparkles = Instance.new("Sparkles")
			starSparkles.SparkleColor = celestialColor
			starSparkles.Parent = halo
		end

		local celLight = Instance.new("PointLight")
		celLight.Color = celestialColor
		celLight.Brightness = 2.6
		celLight.Range = 22
		celLight.Parent = hrp

		local attTop = Instance.new("Attachment")
		attTop.Position = Vector3.new(0, 2.2, 0.8)
		attTop.Parent = hrp

		local attBot = Instance.new("Attachment")
		attBot.Position = Vector3.new(0, -1.8, 0.8)
		attBot.Parent = hrp

		local celTrail = Instance.new("Trail")
		celTrail.Name = "CelestialStarlightTrail"
		celTrail.Attachment0 = attTop
		celTrail.Attachment1 = attBot
		celTrail.Lifetime = 1.05
		celTrail.LightEmission = 1
		celTrail.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, celestialColor),
			ColorSequenceKeypoint.new(0.5, GameConfig.Colors.White),
			ColorSequenceKeypoint.new(1, GameConfig.Colors.SkyBlue),
		})
		celTrail.Transparency = NumberSequence.new(0.0, 1)
		celTrail.Parent = cosmetics

		cosmetics.Destroying:Connect(function()
			celLight:Destroy()
			attTop:Destroy()
			attBot:Destroy()
		end)
	end

	-- 7. Biome Index Completion Trail (equippedTrailId)
	if profile.equippedTrailId then
		local biome = findBiomeByIdOrTrail(profile.equippedTrailId)
		local trailColor = if biome then biome.trailColor else GameConfig.Colors.SunYellow
		local attTop = Instance.new("Attachment")
		attTop.Position = Vector3.new(0, 1.4, 0.65)
		attTop.Parent = hrp

		local attBot = Instance.new("Attachment")
		attBot.Position = Vector3.new(0, -1.4, 0.65)
		attBot.Parent = hrp

		local biomeTrail = Instance.new("Trail")
		biomeTrail.Name = "BiomeIndexTrail"
		biomeTrail.Attachment0 = attTop
		biomeTrail.Attachment1 = attBot
		biomeTrail.Lifetime = 0.85
		biomeTrail.LightEmission = 0.9
		biomeTrail.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, trailColor),
			ColorSequenceKeypoint.new(0.5, GameConfig.Colors.White),
			ColorSequenceKeypoint.new(1, trailColor),
		})
		biomeTrail.Transparency = NumberSequence.new(0.08, 1)
		biomeTrail.Parent = cosmetics

		cosmetics.Destroying:Connect(function()
			attTop:Destroy()
			attBot:Destroy()
		end)
	end
end

local function positionCharacterAtClaimedLot(player: Player, character: Model)
	local profile = profiles[player]
	if not profile or not profile.lotId then
		return
	end
	local lotDef = GameConfig.getResidentialLot(profile.lotId)
	if not lotDef then
		return
	end
	if character.Parent == nil then
		character.AncestryChanged:Wait()
	end
	if player.Parent ~= Players or player.Character ~= character or character.Parent == nil then
		return
	end
	local hrpInst = character:WaitForChild("HumanoidRootPart", 5)
	if not hrpInst or not hrpInst:IsA("BasePart") or character.Parent == nil then
		return
	end
	-- Yield one Heartbeat so Roblox's default SpawnLocation placement cannot overwrite lotDef.spawnCFrame
	task.wait()
	if player.Parent ~= Players or player.Character ~= character or character.Parent == nil then
		return
	end
	hrpInst.AssemblyLinearVelocity = Vector3.zero
	hrpInst.AssemblyAngularVelocity = Vector3.zero
	character:PivotTo(lotDef.spawnCFrame)
	hrpInst.CFrame = lotDef.spawnCFrame
end

local function setupPlayer(player: Player)
	if profiles[player] then
		return
	end

	-- Ensure connected players also receive third-person zoom & Shift Lock defaults immediately
	player.DevEnableMouseLock = true
	player.CameraMaxZoomDistance = 48
	player.CameraMinZoomDistance = 4
	player.DevComputerCameraMode = Enum.DevComputerCameraMovementMode.UserChoice

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local baryaValue = Instance.new("NumberValue")
	baryaValue.Name = GameConfig.CurrencyName
	baryaValue.Value = GameConfig.StarterBarya
	baryaValue.Parent = leaderstats

	profiles[player] = {
		baryaValue = baryaValue,
		throwPower = 0,
		owned = {},
		equipped = {},
		ownedGear = {
			KawayanTirador = true,
		},
		equippedGearId = "KawayanTirador",
		dummyStage = 1,
		penSlotTier = 1,
		unlockedTrails = {},
		equippedTrailId = nil,
		trophyInstances = {},
		discoveredTrophies = {},
		trophies = {},
		equippedTrophy = nil,
		unlockedGames = {
			TumbangPreso = true,
			OpenRange = true,
		},
		gameStats = {
			TumbangPreso = { level = 1, bestStreak = 0, hits = 0, statValue = 0 },
			HampasPalayok = { level = 1, smashes = 0, bestCombo = 0, statValue = 0 },
			LuksongTinik = { level = 1, maxStack = 0, clears = 0, statValue = 0 },
			PaloSebo = { level = 1, maxHeight = 0, summits = 0, statValue = 0 },
			OpenRange = { level = 1, rangePower = 0, farHits = 0, statValue = 0 },
		},
		minigameStreaks = {},
		lastPayout = {},
		lastTrainAuto = 0,
		lastTrainBonus = 0,
		lastRangeHit = 0,
		rangeStreak = 0,
		lastGachaRoll = 0,
		lastAnnouncement = 0,
		lastEquipBest = 0,
		lotId = nil,
		houseStage = 1,
		lotStoredPhp = 0,
		lotTrophies = {},
	}

	-- Claim residential lot immediately so ClaimedLot attribute & spawnCFrame are ready on frame 1
	assignLotToPlayer(player)

	player.CharacterAdded:Connect(function(character: Model)
		task.defer(function()
			positionCharacterAtClaimedLot(player, character)
			applyCosmeticsToCharacter(player, character)
			applyCarriedTrophyToCharacter(player, character)
		end)
	end)

	if player.Character then
		local existingCharacter = player.Character
		task.defer(function()
			positionCharacterAtClaimedLot(player, existingCharacter)
			applyCosmeticsToCharacter(player, existingCharacter)
			applyCarriedTrophyToCharacter(player, existingCharacter)
		end)
	end

	pushSync(player)
end

-- ============================================================================
-- SEQUENTIAL GAME PROGRESSION, PER-GAME STATS & AUTO-UNLOCK HELPERS
-- ============================================================================
local function getMilestoneCountForGame(profile: PlayerProfile, gameId: string): number
	if gameId == "TumbangPreso" then
		return profile.gameStats.TumbangPreso.hits
	elseif gameId == "HampasPalayok" then
		return profile.gameStats.HampasPalayok.smashes
	elseif gameId == "LuksongTinik" then
		return profile.gameStats.LuksongTinik.clears
	elseif gameId == "PaloSebo" then
		return profile.gameStats.PaloSebo.summits
	elseif gameId == "OpenRange" then
		return profile.gameStats.OpenRange.farHits
	end
	return 0
end

local function recomputeGameTier(gameId: string, statValue: number): (number, number)
	local currentTier = GameConfig.getGameStatTier(gameId, statValue)
	if currentTier then
		return currentTier.level, currentTier.mult
	end
	return 1, 1.0
end

local function checkSequentialAutoUnlocks(player: Player, profile: PlayerProfile)
	for _, gameId in ipairs(GameConfig.GameProgressionOrder) do
		if not profile.unlockedGames[gameId] then
			local prog = GameConfig.getGameProgression(gameId)
			if prog then
				if prog.prevGameId == nil then
					profile.unlockedGames[gameId] = true
				elseif
					profile.unlockedGames[prog.prevGameId]
					and prog.prevMilestoneTarget ~= nil
					and getMilestoneCountForGame(profile, prog.prevGameId) >= prog.prevMilestoneTarget
				then
					profile.unlockedGames[gameId] = true
					UnlockGame:FireClient(player, {
						ok = true,
						gameId = gameId,
						autoUnlocked = true,
						message = string.format("UNLOCKED %s!", prog.title),
					})
				end
			end
		end
	end
end

local function recordGameProgress(
	player: Player,
	profile: PlayerProfile,
	gameId: string,
	now: number,
	prevTime: number,
	extraMetric: number?
): number
	local streak = if now - prevTime <= 12 then ((profile.minigameStreaks[gameId] or 0) + 1) else 1
	profile.minigameStreaks[gameId] = streak

	local tierMult = 1.0
	if gameId == "TumbangPreso" then
		local s = profile.gameStats.TumbangPreso
		s.hits += 1
		s.bestStreak = math.max(s.bestStreak, streak)
		s.statValue = math.max(s.statValue + 10, profile.throwPower)
		s.level, tierMult = recomputeGameTier("TumbangPreso", s.statValue)
	elseif gameId == "HampasPalayok" then
		local s = profile.gameStats.HampasPalayok
		s.smashes += 1
		s.bestCombo = math.max(s.bestCombo, streak)
		s.statValue += 12
		s.level, tierMult = recomputeGameTier("HampasPalayok", s.statValue)
	elseif gameId == "LuksongTinik" then
		local s = profile.gameStats.LuksongTinik
		s.clears += 1
		s.maxStack = math.max(s.maxStack, streak)
		s.statValue += 12
		s.level, tierMult = recomputeGameTier("LuksongTinik", s.statValue)
	elseif gameId == "PaloSebo" then
		local s = profile.gameStats.PaloSebo
		s.summits += 1
		local poleHeight = GameConfig.ZoneGeometry.PaloSebo.PoleHeight
		s.maxHeight = math.max(s.maxHeight, if extraMetric then math.floor(extraMetric + 0.5) else poleHeight)
		s.statValue += 18
		s.level, tierMult = recomputeGameTier("PaloSebo", s.statValue)
	elseif gameId == "OpenRange" then
		local s = profile.gameStats.OpenRange
		s.farHits += 1
		s.rangePower = math.max(s.rangePower, profile.throwPower)
		local distGain = if extraMetric then math.max(5, math.floor(extraMetric / 10)) else 10
		s.statValue = math.max(s.statValue + distGain, profile.throwPower)
		s.level, tierMult = recomputeGameTier("OpenRange", s.statValue)
	end

	checkSequentialAutoUnlocks(player, profile)
	return tierMult
end

UnlockGame.OnServerEvent:Connect(function(player: Player, rawGameId: unknown)
	local profile = profiles[player]
	if not profile or typeof(rawGameId) ~= "string" then
		return
	end
	local prog = GameConfig.getGameProgression(rawGameId)
	if not prog then
		UnlockGame:FireClient(player, {
			ok = false,
			gameId = rawGameId,
			message = "Unknown game!",
		})
		return
	end
	if profile.unlockedGames[rawGameId] then
		UnlockGame:FireClient(player, {
			ok = true,
			gameId = rawGameId,
			alreadyUnlocked = true,
			message = prog.title .. " is already unlocked!",
		})
		return
	end

	-- Validate strict sequential order: prior game in ladder must be unlocked first
	if prog.prevGameId ~= nil and not profile.unlockedGames[prog.prevGameId] then
		local prevProg = GameConfig.getGameProgression(prog.prevGameId)
		local prevName = if prevProg then prevProg.title else prog.prevGameId
		UnlockGame:FireClient(player, {
			ok = false,
			locked = true,
			gameId = rawGameId,
			message = string.format("Unlock %s first!", prevName),
		})
		return
	end

	-- Allow free unlock if prior game's milestone is met, otherwise pay unlockCost Php
	local milestoneMet = (prog.prevGameId == nil)
		or (
			prog.prevMilestoneTarget ~= nil
			and getMilestoneCountForGame(profile, prog.prevGameId) >= prog.prevMilestoneTarget
		)

	if milestoneMet then
		profile.unlockedGames[rawGameId] = true
		pushSync(player)
		UnlockGame:FireClient(player, {
			ok = true,
			gameId = rawGameId,
			freeMilestone = true,
			message = string.format("Unlocked %s!", prog.title),
		})
		return
	end

	if profile.baryaValue.Value < prog.unlockCost then
		local missing = prog.unlockCost - profile.baryaValue.Value
		local hint = if prog.prevMilestoneLabel then (" or " .. prog.prevMilestoneLabel) else ""
		UnlockGame:FireClient(player, {
			ok = false,
			locked = true,
			gameId = rawGameId,
			message = string.format("Need %s more%s!", GameConfig.formatPhp(missing), hint),
		})
		return
	end

	profile.baryaValue.Value -= prog.unlockCost
	profile.unlockedGames[rawGameId] = true
	pushSync(player)
	UnlockGame:FireClient(player, {
		ok = true,
		gameId = rawGameId,
		paidCost = prog.unlockCost,
		message = string.format("Unlocked %s!", prog.title),
	})
end)

-- [TEMP QA TEST HELPER - REMOVE BEFORE RELEASE]
local QA_INFINITE_MONEY_GRANT = 100_000_000_000_000 -- +100T Php
AddInfiniteMoney.OnServerEvent:Connect(function(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	profile.baryaValue.Value += QA_INFINITE_MONEY_GRANT
	pushSync(player)
end)

-- Optional StartMinigame / CompleteMinigame validation hooks (if created in Remotes)
local startMinigameInst = Remotes:FindFirstChild("StartMinigame")
if startMinigameInst and startMinigameInst:IsA("RemoteEvent") then
	startMinigameInst.OnServerEvent:Connect(function(player: Player, rawGameId: unknown)
		local profile = profiles[player]
		if not profile or typeof(rawGameId) ~= "string" then
			return
		end
		if not profile.unlockedGames[rawGameId] then
			local prog = GameConfig.getGameProgression(rawGameId)
			local title = if prog then prog.title else rawGameId
			UnlockGame:FireClient(player, {
				ok = false,
				locked = true,
				gameId = rawGameId,
				message = string.format("Unlock %s in GAMES first!", title),
			})
		end
	end)
end

local completeMinigameInst = Remotes:FindFirstChild("CompleteMinigame")
if completeMinigameInst and completeMinigameInst:IsA("RemoteEvent") then
	completeMinigameInst.OnServerEvent:Connect(function(player: Player, rawGameId: unknown, rawMetric: unknown)
		local profile = profiles[player]
		if not profile or typeof(rawGameId) ~= "string" then
			return
		end
		if not profile.unlockedGames[rawGameId] then
			local prog = GameConfig.getGameProgression(rawGameId)
			local title = if prog then prog.title else rawGameId
			UnlockGame:FireClient(player, {
				ok = false,
				locked = true,
				gameId = rawGameId,
				message = string.format("Unlock %s in GAMES first!", title),
			})
			return
		end
		local now = os.clock()
		local prevTime = profile.lastPayout[rawGameId] or 0
		if now - prevTime < 0.5 then
			return
		end
		profile.lastPayout[rawGameId] = now
		local metric = if typeof(rawMetric) == "number" and rawMetric == rawMetric then rawMetric else nil
		recordGameProgress(player, profile, rawGameId, now, prevTime, metric)
		pushSync(player)
	end)
end

-- Server-validated Throw Power handler (uses DummyStages[profile.dummyStage].gainPerShot + Bahay trainMult)
TrainPower.OnServerEvent:Connect(function(player: Player, isBonusTap: unknown)
	local profile = profiles[player]
	if not profile then
		return
	end
	local now = os.clock()
	local dummyDef = GameConfig.getDummyStage(profile.dummyStage)
	local baseGain = if dummyDef then dummyDef.gainPerShot else GameConfig.ZoneGeometry.TrainingCorner.AutoGainPerThrow
	local stageDef = GameConfig.getBahayStage(profile.houseStage)
	local trainMult = if stageDef then stageDef.trainMult else 1
	if isBonusTap == true then
		if now - profile.lastTrainBonus < 0.55 then
			return
		end
		profile.lastTrainBonus = now
		local gain = math.max(1, math.floor(baseGain * 2 * trainMult + 0.5))
		profile.throwPower = math.min(profile.throwPower + gain, 999999)
	else
		if now - profile.lastTrainAuto < 0.65 then
			return
		end
		profile.lastTrainAuto = now
		local gain = math.max(1, math.floor(baseGain * trainMult + 0.5))
		profile.throwPower = math.min(profile.throwPower + gain, 999999)
	end

	-- Sync training progress into TumbangPreso & OpenRange stat trackers
	local tpStats = profile.gameStats.TumbangPreso
	if profile.throwPower > tpStats.statValue then
		tpStats.statValue = profile.throwPower
		tpStats.level = (recomputeGameTier("TumbangPreso", tpStats.statValue))
	end
	local orStats = profile.gameStats.OpenRange
	orStats.rangePower = math.max(orStats.rangePower, profile.throwPower)
	if profile.throwPower > orStats.statValue then
		orStats.statValue = profile.throwPower
		orStats.level = (recomputeGameTier("OpenRange", orStats.statValue))
	end

	pushSync(player)
end)

local function recordDiscoveredAndCheckTrail(profile: PlayerProfile, trophyId: string, fallbackBiome: GameConfig.BiomeDef?): (GameConfig.BiomeDef?, string?)
	profile.discoveredTrophies[trophyId] = true
	local trophyDef = GameConfig.getTrophy(trophyId)
	local biome: GameConfig.BiomeDef? = if trophyDef and trophyDef.biomeId then GameConfig.getBiome(trophyDef.biomeId) else nil
	if not biome then
		biome = fallbackBiome
	end
	local newlyUnlockedTrail: string? = nil
	if biome and biome.trailId and not profile.unlockedTrails[biome.trailId] then
		local allFound = true
		for _, tid in ipairs(biome.trophyIds) do
			if not profile.discoveredTrophies[tid] then
				allFound = false
				break
			end
		end
		if allFound then
			profile.unlockedTrails[biome.trailId] = true
			newlyUnlockedTrail = biome.trailId
		end
	end
	return biome, newlyUnlockedTrail
end

local function grantTrophyInstance(
	profile: PlayerProfile,
	trophyId: string,
	sizeTierId: string,
	variantId: string?
): TrophyInstance
	local vId = variantId or "Normal"
	local phpPerSec = GameConfig.computeTrophyRatePerSec(trophyId, sizeTierId, vId, 1)
	trophyUidCounter += 1
	local uid = "tr_" .. tostring(trophyUidCounter)
	local inst: TrophyInstance = {
		uid = uid,
		trophyId = trophyId,
		variantId = vId,
		sizeTier = sizeTierId,
		phpPerSec = phpPerSec,
		equippedSlot = nil,
	}
	table.insert(profile.trophyInstances, inst)

	-- Keep legacy profile.trophies map in sync for set bonuses & compatibility
	local existing = profile.trophies[trophyId]
	if existing then
		existing.count += 1
		existing.level = math.min(existing.level + 1, 10)
	else
		profile.trophies[trophyId] = {
			level = 1,
			bestVariant = vId,
			count = 1,
		}
	end

	-- Auto-equip into an open pen slot if available
	local freeSlot = findFreePenSlot(profile)
	if freeSlot then
		inst.equippedSlot = freeSlot
		spawnPenTrophy(profile, freeSlot, inst)
	end

	return inst
end

local function rollSizeTierWithLuck(totalLuck: number, stageLuckBonus: number): GameConfig.SizeTierDef
	local luckMult = math.max(1, totalLuck) * (1 + math.max(0, stageLuckBonus))
	local checkOrder = { "Colossal", "Gigantic", "Massive", "Huge", "Large", "Big" }
	for _, tierId in ipairs(checkOrder) do
		local tierDef = GameConfig.getSizeTier(tierId)
		if tierDef and tierDef.id == tierId and tierDef.oddsDenom > 0 then
			local cap = if tierId == "Big" or tierId == "Large" then 0.58 else 0.45
			local chance = math.min(cap, luckMult / tierDef.oddsDenom)
			if math.random() < chance then
				return tierDef
			end
		end
	end
	return GameConfig.getSizeTier("Normal")
end

local function rollVariantWithLuck(totalLuck: number, stageLuckBonus: number): GameConfig.TrophyVariantDef
	local luckBoost = math.sqrt(math.max(1, totalLuck)) * (1 + math.max(0, stageLuckBonus))
	local variantChecks: { { id: string, baseDenom: number, cap: number } } = {
		{ id = "Bathala", baseDenom = 1200, cap = 0.25 },
		{ id = "Crystal", baseDenom = 260, cap = 0.35 },
		{ id = "Golden", baseDenom = 48, cap = 0.45 },
		{ id = "Silver", baseDenom = 14, cap = 0.55 },
	}
	for _, entry in ipairs(variantChecks) do
		local vDef = GameConfig.getTrophyVariant(entry.id)
		if vDef and vDef.id == entry.id then
			local chance = math.min(entry.cap, luckBoost / entry.baseDenom)
			if math.random() < chance then
				return vDef
			end
		end
	end
	return GameConfig.getTrophyVariant("Normal")
end

local RARITY_BASE_WEIGHTS: { [string]: number } = {
	Common = 100,
	Uncommon = 70,
	Rare = 45,
	Epic = 24,
	Legendary = 12,
	Mythic = 5,
	Celestial = 2,
}

local function pickBiomeTrophyWithLuck(biome: GameConfig.BiomeDef, totalLuck: number): string
	local ids = biome.trophyIds
	if #ids == 0 then
		return "BambooSipa"
	end
	local luckLog = math.log10(math.max(1, totalLuck) + 1)
	local totalW = 0
	local weights: { number } = {}
	for i, tid in ipairs(ids) do
		local tDef = GameConfig.getTrophy(tid)
		local rarity = if tDef then tDef.rarity else "Common"
		local w = RARITY_BASE_WEIGHTS[rarity] or 50
		if rarity == "Rare" then
			w *= (1 + luckLog * 0.4)
		elseif rarity == "Epic" then
			w *= (1 + luckLog * 0.9)
		elseif rarity == "Legendary" then
			w *= (1 + luckLog * 1.6)
		elseif rarity == "Mythic" then
			w *= (1 + luckLog * 2.5)
		elseif rarity == "Celestial" then
			w *= (1 + luckLog * 3.5)
		end
		weights[i] = w
		totalW += w
	end
	if totalW <= 0 then
		return ids[math.random(1, #ids)]
	end
	local roll = math.random() * totalW
	local acc = 0
	for i, tid in ipairs(ids) do
		acc += weights[i]
		if roll <= acc then
			return tid
		end
	end
	return ids[#ids]
end

-- Simultaneous Multi-Player Fiesta Range Shot + 5-Die Multiplicative Luck + 7-Tier Size & Variant Roll
local RANGE_HIT_COOLDOWN = 0.28
RangeHit.OnServerEvent:Connect(function(player: Player, rawDistOrPart: unknown, rawTargetTrophyId: unknown)
	local profile = profiles[player]
	if not profile then
		return
	end

	local now = os.clock()
	local prevHitTime = profile.lastRangeHit
	if now - prevHitTime < RANGE_HIT_COOLDOWN then
		return
	end

	local distStuds: number
	local targetTrophyId: string? = if typeof(rawTargetTrophyId) == "string" and rawTargetTrophyId ~= "" then rawTargetTrophyId else nil
	local targetPos: Vector3? = nil

	if typeof(rawDistOrPart) == "number" then
		if rawDistOrPart ~= rawDistOrPart or rawDistOrPart < 0 or rawDistOrPart == math.huge then
			return
		end
		distStuds = rawDistOrPart
	elseif typeof(rawDistOrPart) == "Instance" and rawDistOrPart:IsA("BasePart") then
		distStuds = math.abs(rawDistOrPart.Position.Z - GameConfig.OpenRange.FiringLineZ)
		targetPos = rawDistOrPart.Position
		local attrTid = rawDistOrPart:GetAttribute("TrophyId")
		if typeof(attrTid) == "string" and attrTid ~= "" then
			targetTrophyId = attrTid
		end
	else
		return
	end

	local maxRangeStuds = GameConfig.getMaxRangeStuds(profile.throwPower, getEffectiveBonusRange(profile))
	if distStuds > maxRangeStuds + 6 then
		profile.rangeStreak = 0
		RangeHit:FireClient(player, {
			ok = false,
			outOfRange = true,
			targetPos = targetPos,
			maxRange = maxRangeStuds,
			targetDist = math.floor(distStuds + 0.5),
			message = "OUT OF RANGE! TRAIN MORE POWER",
		})
		return
	end

	profile.lastRangeHit = now
	if now - prevHitTime <= 5 then
		profile.rangeStreak = math.min(profile.rangeStreak + 1, 10)
	else
		profile.rangeStreak = 1
	end

	-- 1. Roll up to 5 Luck Dice from equipped gear and MULTIPLY them together (d1 * d2 * ...)
	local gear = getEquippedGear(profile)
	local diceResults: { { tier: string, mult: number } } = {}
	local totalLuck = 1
	if gear and #gear.diceSlots > 0 then
		local dieCount = math.min(5, #gear.diceSlots)
		for i = 1, dieCount do
			local dieTier = gear.diceSlots[i]
			local dieDef = (GameConfig.DiceMults :: { [string]: { minMult: number, maxMult: number } })[dieTier]
			local minM = if dieDef then math.max(1, dieDef.minMult) else 1
			local maxM = if dieDef then math.max(minM, dieDef.maxMult) else 2
			local rolled = math.random(minM, maxM)
			table.insert(diceResults, { tier = dieTier, mult = rolled })
			totalLuck *= rolled
		end
	else
		local rolled = math.random(1, 2)
		table.insert(diceResults, { tier = "Wood", mult = rolled })
		totalLuck = rolled
	end
	totalLuck = math.max(1, totalLuck)

	-- 2. Roll 7-tier SizeTier + 5-tier Variant boosted by multiplicative totalLuck + Bahay stage luck bonus
	local stageDef = GameConfig.getBahayStage(profile.houseStage)
	local stageLuckBonus = if stageDef then stageDef.luckBonus else 0
	local sizeTier = rollSizeTierWithLuck(totalLuck, stageLuckBonus)
	local variantDef = rollVariantWithLuck(totalLuck, stageLuckBonus)

	-- 3. Resolve biome & folklore trophyId (prefer valid targetTrophyId in biome or reachable biomes; otherwise luck-weighted roll)
	local biome = GameConfig.getBiomeForDist(distStuds)
	local chosenTrophyId: string? = nil
	if targetTrophyId then
		local candidateDef = GameConfig.getTrophy(targetTrophyId)
		if candidateDef then
			local candidateBiome = if candidateDef.biomeId then GameConfig.getBiome(candidateDef.biomeId) else nil
			if candidateBiome and (candidateBiome.id == biome.id or candidateBiome.minDist <= maxRangeStuds + 6) then
				chosenTrophyId = targetTrophyId
			end
		end
	end
	if not chosenTrophyId then
		chosenTrophyId = pickBiomeTrophyWithLuck(biome, totalLuck)
	end

	local finalTrophyId = chosenTrophyId :: string
	local trophyDef = GameConfig.getTrophy(finalTrophyId) or GameConfig.Trophies.BambooSipa
	local inst = grantTrophyInstance(profile, trophyDef.id, sizeTier.id, variantDef.id)
	local resolvedBiome, unlockedTrailId = recordDiscoveredAndCheckTrail(profile, trophyDef.id, biome)
	local finalBiome = resolvedBiome or biome

	recordGameProgress(player, profile, "OpenRange", now, prevHitTime, distStuds)
	pushSync(player)

	RangeHit:FireClient(player, {
		ok = true,
		outOfRange = false,
		targetPos = targetPos,
		targetDist = math.floor(distStuds + 0.5),
		diceResults = diceResults,
		totalLuck = totalLuck,
		sizeTier = sizeTier.id,
		sizeLabel = sizeTier.label,
		oddsText = sizeTier.oddsText,
		variantId = variantDef.id,
		variantLabel = variantDef.label,
		trophyId = trophyDef.id,
		trophyName = trophyDef.name,
		rarity = trophyDef.rarity,
		phpPerSec = inst.phpPerSec,
		uid = inst.uid,
		equippedSlot = inst.equippedSlot,
		biomeId = finalBiome.id,
		biomeName = finalBiome.name,
		unlockedTrailId = unlockedTrailId,
	})

	if
		(
			trophyDef.rarity == "Mythic"
			or trophyDef.rarity == "Celestial"
			or sizeTier.id == "Massive"
			or sizeTier.id == "Gigantic"
			or sizeTier.id == "Colossal"
			or variantDef.id == "Bathala"
		) and (now - profile.lastAnnouncement >= 6)
	then
		profile.lastAnnouncement = now
		MythicAnnouncement:FireAllClients({
			playerName = player.DisplayName,
			trophyName = trophyDef.name,
			rarity = trophyDef.rarity,
			variantLabel = sizeTier.label,
		})
	end
end)

-- Server-validated Barya payout handler
AwardBarya.OnServerEvent:Connect(function(player: Player, minigameId: unknown, rawAmount: unknown)
	local profile = profiles[player]
	if not profile then
		return
	end

	if typeof(minigameId) ~= "string" or typeof(rawAmount) ~= "number" then
		return
	end

	-- Guard against NaN / Infinity
	if rawAmount ~= rawAmount or rawAmount <= 0 then
		return
	end

	local def = GameConfig.getMinigame(minigameId)
	if not def then
		return
	end

	if not profile.unlockedGames[def.id] then
		UnlockGame:FireClient(player, {
			ok = false,
			locked = true,
			gameId = def.id,
			message = string.format("Unlock %s in GAMES first!", def.title),
		})
		return
	end

	local now = os.clock()
	local prevTime = profile.lastPayout[def.id] or 0
	if now - prevTime < def.cooldownSeconds then
		return
	end
	profile.lastPayout[def.id] = now

	local tierMult = recordGameProgress(player, profile, def.id, now, prevTime, nil)
	local clampedAmount = math.clamp(math.floor(rawAmount + 0.5), 1, def.maxRewardPerCall)
	clampedAmount = math.max(1, math.floor(clampedAmount * tierMult + 0.5))
	if profile.owned["GoldenTsinelas"] then
		clampedAmount = math.floor(clampedAmount * 1.15 + 0.5)
	end

	profile.baryaValue.Value += clampedAmount
	pushSync(player)
end)

-- Sari-Sari Store Buy / Equip handler
BuyItem.OnServerInvoke = function(player: Player, itemId: unknown)
	local profile = profiles[player]
	if not profile or typeof(itemId) ~= "string" then
		return {
			ok = false,
			message = "Invalid request!",
			barya = if profile then profile.baryaValue.Value else 0,
			owned = if profile then profile.owned else {},
			equipped = if profile then profile.equipped else {},
		}
	end

	local item = GameConfig.getShopItem(itemId)
	if not item then
		return {
			ok = false,
			message = "Item not found!",
			barya = profile.baryaValue.Value,
			owned = profile.owned,
			equipped = profile.equipped,
		}
	end

	local message: string
	if profile.owned[item.id] then
		-- Toggle equip
		local nextEquipped = not profile.equipped[item.id]
		profile.equipped[item.id] = nextEquipped
		message = if nextEquipped then ("Equipped " .. item.name .. "!") else ("Unequipped " .. item.name)
	else
		-- Validate Php balance and purchase
		if profile.baryaValue.Value < item.price then
			return {
				ok = false,
				message = string.format("Need %s more!", GameConfig.formatPhp(item.price - profile.baryaValue.Value)),
				barya = profile.baryaValue.Value,
				owned = profile.owned,
				equipped = profile.equipped,
			}
		end
		profile.baryaValue.Value -= item.price
		profile.owned[item.id] = true
		profile.equipped[item.id] = true
		message = "Bought & Equipped " .. item.name .. "!"
	end

	if player.Character then
		applyCosmeticsToCharacter(player, player.Character)
	end
	pushSync(player)

	return {
		ok = true,
		message = message,
		barya = profile.baryaValue.Value,
		owned = profile.owned,
		equipped = profile.equipped,
	}
end

-- ============================================================================
-- MILESTONE 5: GACHA PALAYOK, CARRY EQUIP, SHOWCASE PEDESTALS & PASSIVE INCOME
-- ============================================================================
local function rollRarityFromCrate(crate: GameConfig.GachaCrateDef, luckBonus: number?): GameConfig.RarityTier
	local luck = math.max(luckBonus or 0, 0)
	local weights: { [GameConfig.RarityTier]: number } = {}
	local totalWeight = 0
	local lastPositiveTier: GameConfig.RarityTier = "Common"
	for _, tier in ipairs(GameConfig.RarityOrder) do
		local w = crate.odds[tier] or 0
		if luck > 0 and w > 0 then
			if tier == "Epic" then
				w = w * (1 + luck * 1.5)
			elseif tier == "Legendary" then
				w = w * (1 + luck * 2.5)
			elseif tier == "Mythic" then
				w = w * (1 + luck * 3.5)
			elseif tier == "Celestial" then
				w = w * (1 + luck * 4.5)
			end
		end
		if w > 0 then
			lastPositiveTier = tier
		end
		weights[tier] = w
		totalWeight += w
	end
	if totalWeight <= 0 then
		return lastPositiveTier
	end
	local roll = math.random() * totalWeight
	local acc = 0
	for _, tier in ipairs(GameConfig.RarityOrder) do
		acc += (weights[tier] or 0)
		if roll <= acc then
			return tier
		end
	end
	return lastPositiveTier
end

local function pickTrophyOfRarity(rarity: GameConfig.RarityTier): GameConfig.TrophyDef
	local candidates: { GameConfig.TrophyDef } = {}
	for _, tid in ipairs(GameConfig.TrophyOrder) do
		local t = GameConfig.Trophies[tid]
		if t.rarity == rarity then
			table.insert(candidates, t)
		end
	end
	if #candidates == 0 then
		return GameConfig.Trophies.BambooSipa
	end
	return candidates[math.random(1, #candidates)]
end

local function rollTrophyVariant(): GameConfig.TrophyVariantDef
	local total = 0
	for _, vid in ipairs(GameConfig.TrophyVariantOrder) do
		total += GameConfig.TrophyVariants[vid].weight
	end
	local r = math.random() * total
	local acc = 0
	for _, vid in ipairs(GameConfig.TrophyVariantOrder) do
		local v = GameConfig.TrophyVariants[vid]
		acc += v.weight
		if r <= acc then
			return v
		end
	end
	return GameConfig.TrophyVariants.Normal
end

local VARIANT_RANK: { [string]: number } = {
	Normal = 1,
	Silver = 2,
	Golden = 3,
	Crystal = 4,
	Giant = 4,
	Bathala = 5,
}

OpenPalayok.OnServerEvent:Connect(function(player: Player, rawCrateId: unknown)
	local profile = profiles[player]
	if not profile or typeof(rawCrateId) ~= "string" then
		return
	end
	local now = os.clock()
	if now - profile.lastGachaRoll < 0.8 then
		return
	end
	local crate = GameConfig.getGachaCrate(rawCrateId)
	if not crate then
		return
	end
	if profile.baryaValue.Value < crate.price then
		OpenPalayok:FireClient(player, {
			ok = false,
			message = string.format(
				"Need %s more to smash %s!",
				GameConfig.formatPhp(crate.price - profile.baryaValue.Value),
				crate.name
			),
		})
		return
	end

	profile.lastGachaRoll = now
	profile.baryaValue.Value -= crate.price

	local stageDef = GameConfig.getBahayStage(profile.houseStage)
	local luckBonus = if stageDef then stageDef.luckBonus else 0
	local rolledRarity = rollRarityFromCrate(crate, luckBonus)
	local trophyDef = pickTrophyOfRarity(rolledRarity)
	local variantDef = rollTrophyVariant()

	local existing = profile.trophies[trophyDef.id]
	local isDuplicate = (existing ~= nil)
	local bonusPhp = 0
	local newLevel = 1

	if existing then
		existing.count += 1
		existing.level = math.min(existing.level + 1, 10)
		if (VARIANT_RANK[variantDef.id] or 1) > (VARIANT_RANK[existing.bestVariant] or 1) then
			existing.bestVariant = variantDef.id
		end
		newLevel = existing.level
		-- Reward duplicates with star upgrade + 25% Php fragment bonus!
		bonusPhp = math.floor(crate.price * 0.25)
		profile.baryaValue.Value += bonusPhp
	else
		profile.trophies[trophyDef.id] = {
			level = 1,
			bestVariant = variantDef.id,
			count = 1,
		}
	end

	local gachaSizeTier = if variantDef.id == "Giant" then "Large" elseif variantDef.id == "Golden" then "Big" else "Normal"
	local inst = grantTrophyInstance(profile, trophyDef.id, gachaSizeTier, variantDef.id)
	recordDiscoveredAndCheckTrail(profile, trophyDef.id, nil)
	local ratePerMin = inst.phpPerSec * 60
	pushSync(player)

	OpenPalayok:FireClient(player, {
		ok = true,
		crateId = crate.id,
		trophyId = trophyDef.id,
		trophyName = trophyDef.name,
		rarity = trophyDef.rarity,
		variantId = variantDef.id,
		variantLabel = variantDef.label,
		variantMultiplier = variantDef.multiplier,
		phpPerSec = inst.phpPerSec,
		phpPerMin = ratePerMin,
		uid = inst.uid,
		isDuplicate = isDuplicate,
		newLevel = newLevel,
		bonusPhp = bonusPhp,
	})

	-- Server-wide announcement on Mythic or Celestial pulls (rate-limited per player)
	if (trophyDef.rarity == "Mythic" or trophyDef.rarity == "Celestial") and (now - profile.lastAnnouncement >= 6) then
		profile.lastAnnouncement = now
		MythicAnnouncement:FireAllClients({
			playerName = player.DisplayName,
			trophyName = trophyDef.name,
			rarity = trophyDef.rarity,
			variantLabel = variantDef.label,
		})
	end
end)

EquipTrophy.OnServerEvent:Connect(function(player: Player, rawTrophyId: unknown)
	local profile = profiles[player]
	if not profile then
		return
	end
	if rawTrophyId == nil or rawTrophyId == "" then
		profile.equippedTrophy = nil
	elseif typeof(rawTrophyId) == "string" and profile.trophies[rawTrophyId] then
		profile.equippedTrophy = if profile.equippedTrophy == rawTrophyId then nil else rawTrophyId
	else
		return
	end
	if player.Character then
		applyCarriedTrophyToCharacter(player, player.Character)
	end
	pushSync(player)
end)

local function updatePedestalVisual(pedestalIndex: number, entry: PlacedPedestalEntry?)
	local world = Workspace:FindFirstChild("BarangayWorld")
	local showcase = if world then world:FindFirstChild("FiestaShowcase") else nil
	local pedFolder = if showcase then showcase:FindFirstChild("Pedestal_" .. tostring(pedestalIndex)) else nil
	if not pedFolder then
		return
	end

	local oldStatue = pedFolder:FindFirstChild("MountedTrophy")
	if oldStatue then
		oldStatue:Destroy()
	end

	local pedBase = pedFolder:FindFirstChild("PedestalBase")
	local pedRim = pedFolder:FindFirstChild("PedestalRim")
	local plate = pedFolder:FindFirstChild("PedestalNameplate")
	local sgui = if plate then plate:FindFirstChild("PedestalGui") else nil
	local bg = if sgui then sgui:FindFirstChildOfClass("Frame") else nil
	local ownerLbl = if bg then bg:FindFirstChild("OwnerLabel") else nil
	local rateLbl = if bg then bg:FindFirstChild("RateLabel") else nil

	if not entry then
		if pedRim and pedRim:IsA("BasePart") then
			pedRim.Color = GameConfig.Colors.SunYellow
		end
		if ownerLbl and ownerLbl:IsA("TextLabel") then
			ownerLbl.Text = "PEDESTAL #" .. tostring(pedestalIndex)
		end
		if rateLbl and rateLbl:IsA("TextLabel") then
			rateLbl.Text = "EMPTY • [E] PLACE"
		end
		return
	end

	local trophyDef = GameConfig.getTrophy(entry.trophyId)
	if not trophyDef or not pedBase or not pedBase:IsA("BasePart") then
		return
	end
	local variantDef = GameConfig.getTrophyVariant(entry.variantId)
	local rarityDef = GameConfig.Rarities[trophyDef.rarity]

	if pedRim and pedRim:IsA("BasePart") and rarityDef then
		pedRim.Color = rarityDef.color
	end
	if ownerLbl and ownerLbl:IsA("TextLabel") then
		ownerLbl.Text = string.format("%s's %s", entry.owner.DisplayName, trophyDef.name)
	end
	if rateLbl and rateLbl:IsA("TextLabel") then
		rateLbl.Text = string.format("+%s/min • ★%d", GameConfig.formatPhp(entry.ratePerMin), entry.level)
	end

	local holder = Instance.new("Folder")
	holder.Name = "MountedTrophy"
	holder.Parent = pedFolder

	local model = createTrophyVisualModel(trophyDef.id, variantDef.id, 1.05, true, holder)
	local surfaceTopY = pedBase.Position.Y + (pedBase.Size.Y * 0.5)
	if pedRim and pedRim:IsA("BasePart") then
		surfaceTopY = math.max(surfaceTopY, pedRim.Position.Y + (pedRim.Size.Y * 0.5))
	end
	local surfaceCF = CFrame.new(pedBase.Position.X, surfaceTopY, pedBase.Position.Z) * pedBase.CFrame.Rotation
	local targetCF = computePedestalPivotCFrame(model, surfaceCF, 0.04)

	-- 0.25s settling bounce when placed onto the public pedestal!
	model:PivotTo(targetCF * CFrame.new(0, 2.2, 0))
	local startPivot = model:GetPivot()
	local bounceInfo = TweenInfo.new(0.25, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") then
			local rel = startPivot:ToObjectSpace(desc.CFrame)
			TweenService:Create(desc, bounceInfo, { CFrame = targetCF * rel }):Play()
		end
	end
end

PlaceTrophy.OnServerEvent:Connect(function(player: Player, rawIndex: unknown, rawTrophyId: unknown)
	local profile = profiles[player]
	if not profile or typeof(rawIndex) ~= "number" or typeof(rawTrophyId) ~= "string" then
		return
	end
	local idx = math.floor(rawIndex)
	if idx < 1 or idx > GameConfig.ZoneGeometry.GachaStation.PedestalCount then
		return
	end
	local trophyEntry = profile.trophies[rawTrophyId]
	if not trophyEntry then
		return
	end

	local rate = GameConfig.computeTrophyRate(rawTrophyId, trophyEntry.bestVariant, trophyEntry.level)
	local placed: PlacedPedestalEntry = {
		owner = player,
		trophyId = rawTrophyId,
		variantId = trophyEntry.bestVariant,
		level = trophyEntry.level,
		ratePerMin = rate,
	}
	placedPedestals[idx] = placed
	updatePedestalVisual(idx, placed)
end)

-- ============================================================================
-- MILESTONE 6: RESIDENTIAL BAHAY LOTS, 4-STAGE HOUSE CONSTRUCTION & GATE CHEST
-- ============================================================================
local function makeHousePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?,
	canCollide: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	if shape then
		p.Shape = shape
	end
	p.Anchored = true
	p.Transparency = 0
	p.CanCollide = if canCollide == nil then true else canCollide
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local houseBuildAnimToken = 0

local function classifyHousePartWave(part: BasePart): number
	local name = string.lower(part.Name)
	-- Wave 4: Lanterns, parols, banderitas, planters, finials & decorative neon accents
	if
		string.find(name, "lantern", 1, true)
		or string.find(name, "sconce", 1, true)
		or string.find(name, "parol", 1, true)
		or string.find(name, "banderita", 1, true)
		or string.find(name, "flower", 1, true)
		or string.find(name, "planter", 1, true)
		or string.find(name, "finial", 1, true)
		or string.find(name, "crown", 1, true)
	then
		return 4
	end
	-- Wave 1: Foundation, stilts, plinths, decks, steps & ladders
	if
		string.find(name, "stilt", 1, true)
		or string.find(name, "plinth", 1, true)
		or string.find(name, "porchfloor", 1, true)
		or string.find(name, "porchstep", 1, true)
		or string.find(name, "porchtile", 1, true)
		or string.find(name, "kubodeck", 1, true)
		or string.find(name, "step_", 1, true)
		or string.find(name, "ladder", 1, true)
		or string.find(name, "baseband", 1, true)
		or string.find(name, "basetrim", 1, true)
	then
		return 1
	end
	-- Wave 3: Roofs, ridges, gables, awnings, balconies, railings & cornices
	if
		string.find(name, "roof", 1, true)
		or string.find(name, "ridge", 1, true)
		or string.find(name, "gable", 1, true)
		or string.find(name, "awning", 1, true)
		or string.find(name, "fascia", 1, true)
		or string.find(name, "balcony", 1, true)
		or string.find(name, "rail", 1, true)
		or string.find(name, "cornice", 1, true)
		or string.find(name, "veranda", 1, true)
		or string.find(name, "goldtrim", 1, true)
		or string.find(name, "topband", 1, true)
	then
		return 3
	end
	-- Wave 2: Walls, columns, pilasters, doors, windows & upper stories
	return 2
end

type WaveAnimConfig = {
	delay: number,
	duration: number,
	dropY: number,
}

local HOUSE_WAVE_CONFIGS: { [number]: WaveAnimConfig } = {
	[1] = { delay = 0.00, duration = 0.30, dropY = 3.6 },
	[2] = { delay = 0.20, duration = 0.32, dropY = 4.4 },
	[3] = { delay = 0.42, duration = 0.32, dropY = 5.2 },
	[4] = { delay = 0.62, duration = 0.28, dropY = 5.8 },
}

local function buildBahayStageGeometry(houseModel: Model, lotCF: CFrame, stage: number, playPopTween: boolean)
	houseModel:ClearAllChildren()
	local effectiveStage = math.clamp(math.floor(stage), 1, #GameConfig.BahayStages)
	houseModel:SetAttribute("BuiltStage", effectiveStage)

	local C = GameConfig.Colors
	-- House sits in the rear half of the 76x84 lot (+Z is toward back fence at +42, -Z faces Fiesta Boulevard at -42)
	-- Leaves a wide-open front grass pen (Z = -34..+4) for roaming folklore companions, UpgradePad, and PlotTrainer
	local baseCF = lotCF * CFrame.new(0, 0.25, 22)

	if effectiveStage == 1 then
		-- Stage 1: Classic Bahay Kubo (raised bamboo stilts, woven bamboo walls, steep nipa thatch roof, wooden front ladder, warm porch lantern)
		local bambooWall = Color3.fromRGB(204, 178, 114)
		local bambooTrim = Color3.fromRGB(168, 134, 72)
		local nipaColor = Color3.fromRGB(148, 112, 62)
		local nipaDark = Color3.fromRGB(122, 90, 48)
		local windowDark = Color3.fromRGB(68, 52, 38)

		-- 6 raised bamboo stilts + 2 under-deck cross-beams
		for _, sx in ipairs({ -8.2, 0, 8.2 }) do
			for _, sz in ipairs({ -5.8, 5.8 }) do
				makeHousePart(houseModel, "Stilt", Vector3.new(1.05, 4.4, 1.05), baseCF * CFrame.new(sx, 2.2, sz), C.WarmWood, Enum.Material.Wood)
			end
		end
		makeHousePart(houseModel, "StiltBeamFront", Vector3.new(17.6, 0.65, 0.65), baseCF * CFrame.new(0, 3.1, -5.8), C.WarmWood, Enum.Material.Wood)
		makeHousePart(houseModel, "StiltBeamBack", Vector3.new(17.6, 0.65, 0.65), baseCF * CFrame.new(0, 3.1, 5.8), C.WarmWood, Enum.Material.Wood)

		-- Raised bamboo deck & front veranda railings
		makeHousePart(houseModel, "KuboDeck", Vector3.new(19.2, 0.7, 15.2), baseCF * CFrame.new(0, 4.55, -0.5), C.Bamboo, Enum.Material.WoodPlanks)
		for _, px in ipairs({ -8.6, 8.6 }) do
			makeHousePart(houseModel, "VerandaPost", Vector3.new(0.65, 5.4, 0.65), baseCF * CFrame.new(px, 7.5, -7.6), C.WarmWood, Enum.Material.Wood)
			makeHousePart(houseModel, "VerandaRail", Vector3.new(5.8, 0.4, 0.4), baseCF * CFrame.new(if px < 0 then -5.7 else 5.7, 6.5, -7.6), bambooTrim, Enum.Material.Wood)
		end

		-- Woven sawali bamboo walls + corner posts + trim bands
		makeHousePart(houseModel, "KuboWalls", Vector3.new(16.8, 7.4, 11.4), baseCF * CFrame.new(0, 8.5, 1.0), bambooWall, Enum.Material.WoodPlanks)
		makeHousePart(houseModel, "KuboBaseBand", Vector3.new(17.2, 0.65, 11.8), baseCF * CFrame.new(0, 5.2, 1.0), bambooTrim, Enum.Material.Wood)
		makeHousePart(houseModel, "KuboTopBand", Vector3.new(17.2, 0.65, 11.8), baseCF * CFrame.new(0, 12.0, 1.0), bambooTrim, Enum.Material.Wood)
		for _, cx in ipairs({ -8.4, 8.4 }) do
			for _, cz in ipairs({ -4.7, 6.7 }) do
				makeHousePart(houseModel, "CornerPost", Vector3.new(0.75, 7.6, 0.75), baseCF * CFrame.new(cx, 8.5, cz), C.WarmWood, Enum.Material.Wood)
			end
		end

		-- Front door & tukod-style windows with propped-open nipa shutters
		makeHousePart(houseModel, "KuboDoor", Vector3.new(3.4, 5.6, 0.45), baseCF * CFrame.new(0, 7.65, -4.75), C.WarmWood, Enum.Material.Wood)
		for _, wx in ipairs({ -5.1, 5.1 }) do
			makeHousePart(houseModel, "KuboWindow", Vector3.new(3.2, 2.6, 0.4), baseCF * CFrame.new(wx, 8.8, -4.75), windowDark, Enum.Material.Wood)
			makeHousePart(
				houseModel,
				"KuboShutter",
				Vector3.new(3.5, 0.3, 2.5),
				baseCF * CFrame.new(wx, 10.2, -5.85) * CFrame.Angles(math.rad(-26), 0, 0),
				nipaColor,
				Enum.Material.WoodPlanks
			)
		end

		-- Steep pitched nipa thatch roof + gable walls + bamboo ridge finials
		makeHousePart(houseModel, "NipaRoofFront", Vector3.new(21.2, 0.85, 10.8), baseCF * CFrame.new(0, 14.4, -2.7) * CFrame.Angles(math.rad(-35), 0, 0), nipaColor, Enum.Material.WoodPlanks)
		makeHousePart(houseModel, "NipaRoofBack", Vector3.new(21.2, 0.85, 10.8), baseCF * CFrame.new(0, 14.4, 4.7) * CFrame.Angles(math.rad(35), 0, 0), nipaDark, Enum.Material.WoodPlanks)
		makeHousePart(houseModel, "NipaRidge", Vector3.new(21.8, 1.0, 1.15), baseCF * CFrame.new(0, 17.5, 1.0), C.WarmWood, Enum.Material.Wood)
		for _, gx in ipairs({ -8.3, 8.3 }) do
			makeHousePart(houseModel, "GableInfill", Vector3.new(0.55, 3.8, 7.6), baseCF * CFrame.new(gx, 13.9, 1.0), bambooWall, Enum.Material.WoodPlanks)
			makeHousePart(houseModel, "RidgeFinial", Vector3.new(0.55, 2.1, 0.55), baseCF * CFrame.new(gx * 1.24, 18.2, 1.0) * CFrame.Angles(math.rad(22), 0, 0), C.WarmWood, Enum.Material.Wood)
		end

		-- Wooden front ladder/steps (2 stringers + 5 steps)
		for _, sx in ipairs({ -2.25, 2.25 }) do
			makeHousePart(
				houseModel,
				"LadderStringer",
				Vector3.new(0.4, 0.5, 6.2),
				baseCF * CFrame.new(sx, 2.35, -9.6) * CFrame.Angles(math.rad(42), 0, 0),
				C.WarmWood,
				Enum.Material.Wood
			)
		end
		for step = 1, 5 do
			makeHousePart(
				houseModel,
				"Step_" .. tostring(step),
				Vector3.new(4.4, 0.42, 1.05),
				baseCF * CFrame.new(0, step * 0.82, -7.6 - (6 - step) * 0.82),
				C.WarmWood,
				Enum.Material.WoodPlanks
			)
		end

		-- Warm glowing porch lantern
		makeHousePart(houseModel, "PorchLanternCord", Vector3.new(0.18, 1.6, 0.18), baseCF * CFrame.new(4.4, 11.1, -6.7), C.WarmWood, Enum.Material.Wood, nil, false)
		local lantern = makeHousePart(houseModel, "PorchLantern", Vector3.new(1.35, 1.55, 1.35), baseCF * CFrame.new(4.4, 9.8, -6.7), C.SunYellow, Enum.Material.Neon, nil, false)
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(255, 224, 140)
		pl.Brightness = 1.7
		pl.Range = 24
		pl.Parent = lantern
	elseif effectiveStage == 2 then
		-- Stage 2: Painted Concrete House (pastel turquoise/cream concrete walls, red/blue metal pitched roof, tiled front porch, flower planter boxes)
		local pastelTurquoise = Color3.fromRGB(134, 218, 226)
		local porchConcrete = Color3.fromRGB(228, 218, 200)
		local terracottaTile = Color3.fromRGB(196, 108, 72)

		-- Tiled front porch & entry step
		makeHousePart(houseModel, "PorchFloor", Vector3.new(24.0, 1.0, 18.0), baseCF * CFrame.new(0, 0.5, -0.5), porchConcrete, Enum.Material.Concrete)
		makeHousePart(houseModel, "PorchStep", Vector3.new(7.8, 0.5, 1.9), baseCF * CFrame.new(0, 0.25, -10.3), porchConcrete, Enum.Material.Concrete)
		for _, tx in ipairs({ -7.2, 0, 7.2 }) do
			makeHousePart(houseModel, "PorchTileBand", Vector3.new(5.6, 0.14, 3.8), baseCF * CFrame.new(tx, 1.06, -7.1), terracottaTile, Enum.Material.SmoothPlastic)
		end

		-- Pastel turquoise & cream concrete walls + corner pilasters
		makeHousePart(houseModel, "MainWalls", Vector3.new(21.6, 9.6, 13.4), baseCF * CFrame.new(0, 5.8, 1.4), pastelTurquoise, Enum.Material.SmoothPlastic)
		makeHousePart(houseModel, "BaseTrim", Vector3.new(22.1, 2.0, 13.9), baseCF * CFrame.new(0, 2.0, 1.4), C.Cream, Enum.Material.Concrete)
		makeHousePart(houseModel, "RoofFascia", Vector3.new(22.6, 0.8, 14.4), baseCF * CFrame.new(0, 10.8, 1.4), C.Cream, Enum.Material.Concrete)
		for _, cx in ipairs({ -10.8, 10.8 }) do
			for _, cz in ipairs({ -5.3, 8.1 }) do
				makeHousePart(houseModel, "CornerPilaster", Vector3.new(1.1, 9.8, 1.1), baseCF * CFrame.new(cx, 5.8, cz), C.Cream, Enum.Material.Concrete)
			end
		end

		-- Front door + frame
		makeHousePart(houseModel, "FrontDoorFrame", Vector3.new(4.6, 7.0, 0.4), baseCF * CFrame.new(0, 4.5, -5.32), C.Cream, Enum.Material.Concrete)
		makeHousePart(houseModel, "FrontDoor", Vector3.new(3.8, 6.4, 0.48), baseCF * CFrame.new(0, 4.2, -5.38), C.WarmWood, Enum.Material.Wood)

		-- Porch columns & low side walls
		for _, px in ipairs({ -10.8, -4.0, 4.0, 10.8 }) do
			makeHousePart(houseModel, "PorchColumn", Vector3.new(1.05, 9.4, 1.05), baseCF * CFrame.new(px, 5.7, -8.6), C.Cream, Enum.Material.Concrete)
		end
		for _, rx in ipairs({ -7.4, 7.4 }) do
			makeHousePart(houseModel, "PorchRailWall", Vector3.new(5.8, 2.1, 0.65), baseCF * CFrame.new(rx, 2.05, -8.6), C.Cream, Enum.Material.Concrete)
		end

		-- Windows + flower planter boxes with greenery & blooms
		for _, wx in ipairs({ -6.8, 6.8 }) do
			makeHousePart(houseModel, "WindowFrame", Vector3.new(4.4, 3.4, 0.35), baseCF * CFrame.new(wx, 6.4, -5.32), C.White, Enum.Material.SmoothPlastic)
			makeHousePart(houseModel, "WindowGlass", Vector3.new(3.6, 2.7, 0.42), baseCF * CFrame.new(wx, 6.4, -5.38), Color3.fromRGB(218, 242, 255), Enum.Material.Glass)
			makeHousePart(houseModel, "FlowerBox", Vector3.new(4.6, 1.1, 1.25), baseCF * CFrame.new(wx, 4.05, -5.95), C.WarmWood, Enum.Material.Wood)
			makeHousePart(houseModel, "PlanterFoliage", Vector3.new(4.1, 0.65, 0.95), baseCF * CFrame.new(wx, 4.8, -5.95), C.LeafGreen, Enum.Material.Grass)
			makeHousePart(houseModel, "FlowersRed", Vector3.new(1.35, 0.6, 0.65), baseCF * CFrame.new(wx - 0.95, 5.25, -5.95), C.FiestaRed, Enum.Material.Plastic)
			makeHousePart(houseModel, "FlowersGold", Vector3.new(1.35, 0.6, 0.65), baseCF * CFrame.new(wx + 0.95, 5.25, -5.95), C.SunYellow, Enum.Material.Plastic)
		end

		-- Red & blue metal pitched roof + blue porch overhang
		makeHousePart(houseModel, "MetalRoofFront", Vector3.new(25.6, 0.7, 12.2), baseCF * CFrame.new(0, 13.5, -3.1) * CFrame.Angles(math.rad(-25), 0, 0), C.FiestaRed, Enum.Material.Metal)
		makeHousePart(houseModel, "MetalRoofBack", Vector3.new(25.6, 0.7, 12.2), baseCF * CFrame.new(0, 13.5, 5.9) * CFrame.Angles(math.rad(25), 0, 0), C.FiestaRed, Enum.Material.Metal)
		makeHousePart(houseModel, "MetalRoofRidge", Vector3.new(25.8, 0.85, 1.3), baseCF * CFrame.new(0, 16.1, 1.4), C.CourtBlue, Enum.Material.Metal)
		makeHousePart(houseModel, "PorchAwning", Vector3.new(25.2, 0.55, 4.4), baseCF * CFrame.new(0, 10.5, -7.2) * CFrame.Angles(math.rad(-14), 0, 0), C.CourtBlue, Enum.Material.Metal)

		-- Warm porch sconce lanterns
		for _, lx in ipairs({ -3.0, 3.0 }) do
			local sconce = makeHousePart(houseModel, "PorchSconce", Vector3.new(0.85, 1.2, 0.75), baseCF * CFrame.new(lx, 6.8, -5.6), C.SunYellow, Enum.Material.Neon, nil, false)
			local pl = Instance.new("PointLight")
			pl.Color = Color3.fromRGB(255, 228, 150)
			pl.Brightness = 1.4
			pl.Range = 20
			pl.Parent = sconce
		end
	elseif effectiveStage == 3 then
		-- Stage 3: 2-Story Bahay na Bato (heavy cobblestone ground floor, warm hardwood second story, grid capiz-style glowing windows, wrap-around wooden balcony)
		local stoneColor = Color3.fromRGB(184, 176, 162)
		local stoneDark = Color3.fromRGB(156, 148, 136)
		local hardwood = Color3.fromRGB(142, 92, 52)
		local darkTimber = Color3.fromRGB(92, 56, 30)
		local capizGlow = Color3.fromRGB(255, 242, 198)
		local colonialRoof = Color3.fromRGB(154, 54, 44)

		-- Heavy cobblestone ground floor + buttresses + grand arched door
		makeHousePart(houseModel, "StonePlinth", Vector3.new(28.8, 1.0, 18.6), baseCF * CFrame.new(0, 0.5, 1.0), stoneDark, Enum.Material.Cobblestone)
		makeHousePart(houseModel, "StoneBase", Vector3.new(26.4, 9.0, 15.6), baseCF * CFrame.new(0, 5.5, 1.3), stoneColor, Enum.Material.Cobblestone)
		for _, bx in ipairs({ -12.4, -4.8, 4.8, 12.4 }) do
			makeHousePart(houseModel, "StonePilaster", Vector3.new(1.35, 9.0, 1.05), baseCF * CFrame.new(bx, 5.5, -6.6), stoneDark, Enum.Material.Cobblestone)
		end
		makeHousePart(houseModel, "ArchDoor", Vector3.new(5.2, 6.8, 0.55), baseCF * CFrame.new(0, 4.4, -6.55), C.WarmWood, Enum.Material.Wood)
		makeHousePart(houseModel, "ArchLintel", Vector3.new(6.8, 1.25, 0.9), baseCF * CFrame.new(0, 8.2, -6.68), stoneDark, Enum.Material.Cobblestone)
		for _, vx in ipairs({ -8.6, 8.6 }) do
			makeHousePart(houseModel, "GroundVent", Vector3.new(3.2, 2.6, 0.45), baseCF * CFrame.new(vx, 5.6, -6.58), darkTimber, Enum.Material.Metal)
		end

		-- Overhanging warm hardwood 2nd story
		makeHousePart(houseModel, "CorbelBelt", Vector3.new(29.4, 1.05, 18.8), baseCF * CFrame.new(0, 10.35, 0.5), C.WarmWood, Enum.Material.Wood)
		makeHousePart(houseModel, "TimberUpper", Vector3.new(28.6, 9.6, 17.6), baseCF * CFrame.new(0, 15.6, 0.5), hardwood, Enum.Material.WoodPlanks)

		-- Wrap-around wooden balcony (front + left & right side decks, railings, arcade posts)
		makeHousePart(houseModel, "BalconyDeckFront", Vector3.new(34.4, 0.7, 4.6), baseCF * CFrame.new(0, 10.3, -9.8), C.WarmWood, Enum.Material.WoodPlanks)
		makeHousePart(houseModel, "BalconyDeckLeft", Vector3.new(3.2, 0.7, 17.6), baseCF * CFrame.new(-15.7, 10.3, 0.5), C.WarmWood, Enum.Material.WoodPlanks)
		makeHousePart(houseModel, "BalconyDeckRight", Vector3.new(3.2, 0.7, 17.6), baseCF * CFrame.new(15.7, 10.3, 0.5), C.WarmWood, Enum.Material.WoodPlanks)
		makeHousePart(houseModel, "BalconyRailFront", Vector3.new(34.2, 2.1, 0.48), baseCF * CFrame.new(0, 11.7, -11.9), C.Cream, Enum.Material.Wood)
		makeHousePart(houseModel, "BalconyRailLeft", Vector3.new(0.48, 2.1, 21.0), baseCF * CFrame.new(-17.1, 11.7, -1.6), C.Cream, Enum.Material.Wood)
		makeHousePart(houseModel, "BalconyRailRight", Vector3.new(0.48, 2.1, 21.0), baseCF * CFrame.new(17.1, 11.7, -1.6), C.Cream, Enum.Material.Wood)

		for _, px in ipairs({ -15.8, -6.2, 6.2, 15.8 }) do
			makeHousePart(houseModel, "ArcadeStonePost", Vector3.new(1.15, 9.9, 1.15), baseCF * CFrame.new(px, 5.05, -11.5), stoneColor, Enum.Material.Cobblestone)
			makeHousePart(houseModel, "UpperBalconyPost", Vector3.new(0.8, 9.8, 0.8), baseCF * CFrame.new(px, 15.5, -11.5), C.WarmWood, Enum.Material.Wood)
		end

		-- Grid Capiz-style glowing windows across upper facade (frame + glowing pane + lattice muntins)
		for _, wx in ipairs({ -8.6, 0, 8.6 }) do
			makeHousePart(houseModel, "CapizFrame", Vector3.new(5.8, 4.4, 0.38), baseCF * CFrame.new(wx, 15.7, -8.35), C.Cream, Enum.Material.Wood)
			makeHousePart(houseModel, "CapizPane", Vector3.new(5.0, 3.7, 0.44), baseCF * CFrame.new(wx, 15.7, -8.4), capizGlow, Enum.Material.Neon, nil, false)
			makeHousePart(houseModel, "CapizGridH", Vector3.new(5.2, 0.22, 0.5), baseCF * CFrame.new(wx, 15.7, -8.45), darkTimber, Enum.Material.Wood, nil, false)
			makeHousePart(houseModel, "CapizGridV", Vector3.new(0.22, 3.85, 0.5), baseCF * CFrame.new(wx, 15.7, -8.45), darkTimber, Enum.Material.Wood, nil, false)
		end

		-- Grand pitched colonial roof + heritage balcony lanterns
		makeHousePart(houseModel, "BatoRoofFront", Vector3.new(35.8, 0.8, 14.8), baseCF * CFrame.new(0, 22.8, -4.5) * CFrame.Angles(math.rad(-25), 0, 0), colonialRoof, Enum.Material.Metal)
		makeHousePart(houseModel, "BatoRoofBack", Vector3.new(35.8, 0.8, 14.8), baseCF * CFrame.new(0, 22.8, 6.5) * CFrame.Angles(math.rad(25), 0, 0), colonialRoof, Enum.Material.Metal)
		makeHousePart(houseModel, "BatoRoofRidge", Vector3.new(36.0, 1.0, 1.4), baseCF * CFrame.new(0, 25.9, 1.0), C.WarmWood, Enum.Material.Wood)
		for _, lx in ipairs({ -10.0, 10.0 }) do
			local lamp = makeHousePart(houseModel, "HeritageLantern", Vector3.new(1.3, 1.55, 1.3), baseCF * CFrame.new(lx, 18.6, -11.0), C.SunYellow, Enum.Material.Neon, nil, false)
			local pl = Instance.new("PointLight")
			pl.Color = Color3.fromRGB(255, 232, 160)
			pl.Brightness = 1.7
			pl.Range = 26
			pl.Parent = lamp
		end
	else
		-- Stage 4: Fiesta Mansion (grand 2-story mansion with twin balcony wings, golden trim, glowing parol star lanterns, colorful banderitas across the courtyard)
		local mansionCream = Color3.fromRGB(255, 244, 218)
		local mansionGoldWall = Color3.fromRGB(255, 232, 188)
		local windowGlow = Color3.fromRGB(255, 246, 200)

		-- Grand plinth + entry steps (46 wide x 21 deep, plenty of lush yard on all sides of the 76x84 estate)
		makeHousePart(houseModel, "MansionPlinth", Vector3.new(46.0, 1.4, 21.0), baseCF * CFrame.new(0, 0.7, 0.5), C.Cream, Enum.Material.Concrete)
		for step = 1, 3 do
			makeHousePart(
				houseModel,
				"GrandStep_" .. tostring(step),
				Vector3.new(12.2 + (3 - step) * 1.6, 0.48, 1.35),
				baseCF * CFrame.new(0, step * 0.42, -10.2 - (3 - step) * 1.15),
				C.Cream,
				Enum.Material.Concrete
			)
		end

		-- Central 2-story mansion hall
		makeHousePart(houseModel, "LowerHall", Vector3.new(25.2, 10.2, 16.0), baseCF * CFrame.new(0, 6.5, 1.2), mansionCream, Enum.Material.SmoothPlastic)
		makeHousePart(houseModel, "UpperHall", Vector3.new(24.4, 9.8, 15.2), baseCF * CFrame.new(0, 16.6, 1.2), mansionGoldWall, Enum.Material.SmoothPlastic)
		makeHousePart(houseModel, "GoldMidCornice", Vector3.new(26.4, 0.95, 17.0), baseCF * CFrame.new(0, 11.75, 1.1), C.SunYellow, Enum.Material.SmoothPlastic)
		makeHousePart(houseModel, "GoldTopCornice", Vector3.new(26.8, 0.95, 17.2), baseCF * CFrame.new(0, 21.75, 1.1), C.SunYellow, Enum.Material.SmoothPlastic)

		-- Twin balcony wings (left & right pavilions)
		for _, side in ipairs({ -1, 1 }) do
			local wx = side * 17.6
			local tag = if side < 0 then "Left" else "Right"
			makeHousePart(houseModel, "WingLower_" .. tag, Vector3.new(9.8, 9.6, 13.8), baseCF * CFrame.new(wx, 6.2, 0.3), mansionCream, Enum.Material.SmoothPlastic)
			makeHousePart(houseModel, "WingUpper_" .. tag, Vector3.new(9.2, 9.0, 13.0), baseCF * CFrame.new(wx, 15.7, 0.3), mansionGoldWall, Enum.Material.SmoothPlastic)
			makeHousePart(houseModel, "WingGoldTrim_" .. tag, Vector3.new(10.4, 0.85, 14.4), baseCF * CFrame.new(wx, 11.2, 0.3), C.SunYellow, Enum.Material.SmoothPlastic)
			makeHousePart(houseModel, "WingBalcony_" .. tag, Vector3.new(9.8, 0.75, 4.8), baseCF * CFrame.new(wx, 10.95, -8.6), C.Cream, Enum.Material.Concrete)
			makeHousePart(houseModel, "WingRail_" .. tag, Vector3.new(9.6, 2.0, 0.5), baseCF * CFrame.new(wx, 12.25, -10.8), C.SunYellow, Enum.Material.SmoothPlastic)
			makeHousePart(houseModel, "WingWindow_" .. tag, Vector3.new(4.8, 4.4, 0.42), baseCF * CFrame.new(wx, 16.0, -6.25), windowGlow, Enum.Material.Neon, nil, false)
			makeHousePart(houseModel, "WingRoof_" .. tag, Vector3.new(11.8, 0.9, 14.8), baseCF * CFrame.new(wx, 20.6, 0.3), C.FiestaRed, Enum.Material.Metal)
			makeHousePart(houseModel, "WingFinial_" .. tag, Vector3.new(1.9, 1.9, 1.9), baseCF * CFrame.new(wx, 22.0, 0.3), C.SunYellow, Enum.Material.Neon, Enum.PartType.Ball, false)
		end

		-- Grand entrance door + golden arch frame
		makeHousePart(houseModel, "GrandDoorFrame", Vector3.new(7.2, 8.8, 0.48), baseCF * CFrame.new(0, 5.8, -6.82), C.SunYellow, Enum.Material.SmoothPlastic)
		makeHousePart(houseModel, "GrandDoor", Vector3.new(6.0, 7.8, 0.56), baseCF * CFrame.new(0, 5.3, -6.88), C.WarmWood, Enum.Material.Wood)

		-- Central grand balcony + 6 classical colonnade columns
		makeHousePart(houseModel, "GrandBalcony", Vector3.new(25.2, 0.8, 5.4), baseCF * CFrame.new(0, 11.5, -9.0), C.Cream, Enum.Material.Concrete)
		makeHousePart(houseModel, "GrandRail", Vector3.new(25.0, 2.15, 0.52), baseCF * CFrame.new(0, 12.9, -11.5), C.SunYellow, Enum.Material.SmoothPlastic)
		for _, cx in ipairs({ -20.8, -11.4, -4.6, 4.6, 11.4, 20.8 }) do
			makeHousePart(houseModel, "Colonnade", Vector3.new(1.4, 10.4, 1.4), baseCF * CFrame.new(cx, 6.5, -10.8), C.White, Enum.Material.SmoothPlastic)
		end

		-- Illuminated central upper windows
		for _, wx in ipairs({ -7.4, 0, 7.4 }) do
			makeHousePart(houseModel, "UpperWindow", Vector3.new(4.8, 4.6, 0.42), baseCF * CFrame.new(wx, 16.6, -6.45), windowGlow, Enum.Material.Neon, nil, false)
		end

		-- Glowing Fiesta Parol star lanterns (twin wings + grand center gable)
		for _, pData in ipairs({
			{ x = -17.6, y = 15.2, z = -10.8 },
			{ x = 0, y = 20.6, z = -11.2 },
			{ x = 17.6, y = 15.2, z = -10.8 },
		}) do
			local parolStar = makeHousePart(
				houseModel,
				"ParolLantern",
				Vector3.new(3.2, 3.2, 0.65),
				baseCF * CFrame.new(pData.x, pData.y, pData.z) * CFrame.Angles(0, 0, math.rad(45)),
				C.SunYellow,
				Enum.Material.Neon,
				nil,
				false
			)
			makeHousePart(
				houseModel,
				"ParolCore",
				Vector3.new(1.95, 1.95, 0.78),
				baseCF * CFrame.new(pData.x, pData.y, pData.z),
				C.FiestaRed,
				Enum.Material.Neon,
				nil,
				false
			)
			local pl = Instance.new("PointLight")
			pl.Color = C.SunYellow
			pl.Brightness = 2.0
			pl.Range = 32
			pl.Parent = parolStar
		end

		-- Colorful fiesta banderitas strung across the grand balcony and high over the front courtyard edges
		local bandColors = { C.FiestaRed, C.SunYellow, C.SkyBlue, C.LeafGreen }
		for b = 1, 13 do
			local frac = (b - 1) / 12
			local bx = -17.4 + frac * 34.8
			local sag = math.sin(frac * math.pi) * 1.9
			makeHousePart(
				houseModel,
				"MansionBanderita_" .. tostring(b),
				Vector3.new(1.45, 1.8, 0.18),
				baseCF * CFrame.new(bx, 18.8 - sag, -11.0),
				bandColors[((b - 1) % #bandColors) + 1],
				Enum.Material.Neon,
				nil,
				false
			)
		end
		for _, side in ipairs({ -1, 1 }) do
			for cIdx = 1, 6 do
				local frac = cIdx / 7
				local bx = side * (18.6 + frac * 4.2)
				local bz = -11.5 - frac * 20.0
				local sag = math.sin(frac * math.pi) * 1.6
				makeHousePart(
					houseModel,
					"CourtyardBanderita_" .. tostring(side) .. "_" .. tostring(cIdx),
					Vector3.new(0.2, 1.65, 1.45),
					baseCF * CFrame.new(bx, 16.0 - sag, bz),
					bandColors[((cIdx + (if side > 0 then 1 else 0)) % #bandColors) + 1],
					Enum.Material.Neon,
					nil,
					false
				)
			end
		end

		-- Royal pitched mansion roof + golden ridge + crown spire
		makeHousePart(houseModel, "MansionRoofFront", Vector3.new(28.6, 0.85, 13.4), baseCF * CFrame.new(0, 24.4, -3.6) * CFrame.Angles(math.rad(-24), 0, 0), C.FiestaRed, Enum.Material.Metal)
		makeHousePart(houseModel, "MansionRoofBack", Vector3.new(28.6, 0.85, 13.4), baseCF * CFrame.new(0, 24.4, 6.0) * CFrame.Angles(math.rad(24), 0, 0), C.FiestaRed, Enum.Material.Metal)
		makeHousePart(houseModel, "MansionRoofRidge", Vector3.new(28.8, 1.05, 1.5), baseCF * CFrame.new(0, 27.2, 1.2), C.SunYellow, Enum.Material.SmoothPlastic)
		makeHousePart(houseModel, "MansionCrown", Vector3.new(3.2, 3.2, 3.2), baseCF * CFrame.new(0, 29.2, 1.2), C.SunYellow, Enum.Material.Neon, Enum.PartType.Ball, false)
	end

	-- Step-by-step 4-wave construction reveal (~0.9s): foundation -> walls -> roof/balcony -> lanterns/decor
	if playPopTween then
		houseBuildAnimToken += 1
		local animToken = houseBuildAnimToken
		houseModel:SetAttribute("BuildAnimToken", animToken)
		houseModel:SetAttribute("BuildAnimUntil", os.clock() + 1.05)

		local waveParts: { [number]: { { part: BasePart, targetCF: CFrame, targetTransparency: number, lights: { PointLight } } } } = {
			[1] = {},
			[2] = {},
			[3] = {},
			[4] = {},
		}

		for _, child in ipairs(houseModel:GetChildren()) do
			if child:IsA("BasePart") then
				local wave = classifyHousePartWave(child)
				local cfg = HOUSE_WAVE_CONFIGS[wave] or HOUSE_WAVE_CONFIGS[2]
				local targetCF = child.CFrame
				local targetTransparency = child.Transparency
				local lights: { PointLight } = {}
				for _, light in ipairs(child:GetChildren()) do
					if light:IsA("PointLight") then
						light.Enabled = false
						table.insert(lights, light)
					end
				end

				-- Offset strictly along world Y so angled roofs/shutters rise smoothly into place
				child.CFrame = targetCF + Vector3.new(0, -cfg.dropY, 0)
				child.Transparency = 1

				table.insert(waveParts[wave], {
					part = child,
					targetCF = targetCF,
					targetTransparency = targetTransparency,
					lights = lights,
				})
			end
		end

		for waveIdx = 1, 4 do
			local cfg = HOUSE_WAVE_CONFIGS[waveIdx]
			local entries = waveParts[waveIdx]
			if #entries > 0 then
				local tweenInfo = TweenInfo.new(cfg.duration, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				local runWave = function()
					if houseModel.Parent == nil or houseModel:GetAttribute("BuildAnimToken") ~= animToken then
						return
					end
					for _, item in ipairs(entries) do
						if item.part.Parent ~= nil then
							for _, light in ipairs(item.lights) do
								if light.Parent ~= nil then
									light.Enabled = true
								end
							end
							TweenService:Create(item.part, tweenInfo, {
								CFrame = item.targetCF,
								Transparency = item.targetTransparency,
							}):Play()
						end
					end
				end
				if cfg.delay <= 0 then
					runWave()
				else
					task.delay(cfg.delay, runWave)
				end
			end
		end
	else
		houseModel:SetAttribute("BuildAnimUntil", 0)
	end
end

local function getLotFolder(lotId: number): Folder?
	local world = Workspace:FindFirstChild("BarangayWorld")
	local lotsRoot = if world then world:FindFirstChild("ResidentialLots") else nil
	local lotFolder = if lotsRoot then lotsRoot:FindFirstChild("Lot_" .. tostring(lotId)) else nil
	return if lotFolder and lotFolder:IsA("Folder") then lotFolder else nil
end

local function ensureHouseModel(lotFolder: Folder): Model
	local existing = lotFolder:FindFirstChild("HouseModel")
	if existing and existing:IsA("Model") then
		return existing
	end
	if existing then
		existing:Destroy()
	end
	local houseModel = Instance.new("Model")
	houseModel.Name = "HouseModel"
	houseModel.Parent = lotFolder
	return houseModel
end

local function updateLotSign(lotFolder: Folder, lotDef: GameConfig.ResidentialLotDef, owner: Player?)
	local bustStand = lotFolder:FindFirstChild("AvatarBustStand")
	if not bustStand then
		return
	end

	local ownerUserId = if owner then owner.UserId else 0
	bustStand:SetAttribute("OwnerUserId", ownerUserId)

	local portraitScreen = bustStand:FindFirstChild("PortraitScreen")
		or bustStand:FindFirstChild("PortraitScreen", true)
	local avatarGui = if portraitScreen then portraitScreen:FindFirstChild("AvatarSurfaceGui") else nil
	if not avatarGui then
		return
	end

	local avatarImage = avatarGui:FindFirstChild("AvatarImage", true)
	local lotBadgeLabel = avatarGui:FindFirstChild("LotBadgeLabel", true)

	if owner then
		if avatarImage and avatarImage:IsA("ImageLabel") then
			avatarImage.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", owner.UserId)
			avatarImage.Visible = true
		end
		if lotBadgeLabel and lotBadgeLabel:IsA("TextLabel") then
			lotBadgeLabel.Visible = false
		end
	else
		if avatarImage and avatarImage:IsA("ImageLabel") then
			avatarImage.Image = ""
			avatarImage.Visible = false
		end
		if lotBadgeLabel and lotBadgeLabel:IsA("TextLabel") then
			if lotBadgeLabel.Text == "" then
				lotBadgeLabel.Text = lotDef.label
			end
			lotBadgeLabel.Visible = true
		end
	end
end

local function applyLotVisualState(
	lotIndex: number,
	stage: number,
	ownerName: string?,
	ratePerSec: number?,
	forceRebuildHouse: boolean,
	playPopTween: boolean
)
	local lotDef = GameConfig.getResidentialLot(lotIndex)
	local lotFolder = getLotFolder(lotIndex)
	if not lotDef or not lotFolder then
		return
	end

	local owner = lotOwners[lotIndex]
	local profile = if owner then profiles[owner] else nil
	local effectiveStage = math.clamp(math.floor(stage), 1, #GameConfig.BahayStages)
	local resolvedOwnerName = if ownerName and ownerName ~= "" then ownerName else nil
	local hasOwner = resolvedOwnerName ~= nil
	local storedPhp = if hasOwner and profile then math.floor(profile.lotStoredPhp) else 0
	local phpPerSec = if ratePerSec ~= nil
		then math.max(0, math.floor(ratePerSec + 0.5))
		elseif hasOwner and profile then computeLotPhpPerSec(profile)
		else 0
	local phpPerMin = phpPerSec * 60

	local stageDef = GameConfig.getBahayStage(effectiveStage)
	local nextStage = GameConfig.getBahayStage(effectiveStage + 1)

	-- Guarantee HouseModel is parented directly inside Lot_<lotIndex> and always populated
	local houseModel = ensureHouseModel(lotFolder)
	local builtStage = houseModel:GetAttribute("BuiltStage")
	if forceRebuildHouse or builtStage ~= effectiveStage or #houseModel:GetChildren() < 12 then
		local lotCF = CFrame.lookAt(lotDef.originPos, lotDef.lookAtPos)
		buildBahayStageGeometry(houseModel, lotCF, effectiveStage, playPopTween)
	end
	local buildAnimUntilAttr = houseModel:GetAttribute("BuildAnimUntil")
	local isAnimatingBuild = typeof(buildAnimUntilAttr) == "number" and os.clock() < buildAnimUntilAttr
	for _, desc in ipairs(houseModel:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = true
			if not isAnimatingBuild then
				desc.Transparency = 0
			end
		end
	end

	lotFolder:SetAttribute("OwnerUserId", if hasOwner and owner then owner.UserId else 0)
	lotFolder:SetAttribute("OwnerName", resolvedOwnerName or "")
	lotFolder:SetAttribute("HouseStage", effectiveStage)
	lotFolder:SetAttribute("StoredPhp", storedPhp)
	lotFolder:SetAttribute("PhpPerSec", phpPerSec)
	lotFolder:SetAttribute("PhpPerMin", phpPerMin)

	-- 1. Floating Avatar Portrait Pillar (AvatarBustStand) + Circular GateOverheadSign Medallion
	updateLotSign(lotFolder, lotDef, if hasOwner then owner else nil)
	local gateSign = lotFolder:FindFirstChild("GateOverheadSign")
	if gateSign then
		local gateAvatar = gateSign:FindFirstChild("AvatarImage", true)
		local gateOwnerLbl = gateSign:FindFirstChild("OwnerLabel", true)
		local gateRateLbl = gateSign:FindFirstChild("RateLabel", true)
		if hasOwner and owner then
			if gateAvatar and gateAvatar:IsA("ImageLabel") then
				gateAvatar.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", owner.UserId)
				gateAvatar.Visible = true
			end
			if gateOwnerLbl and gateOwnerLbl:IsA("TextLabel") then
				gateOwnerLbl.Text = owner.DisplayName
				gateOwnerLbl.Visible = false
			end
			if gateRateLbl and gateRateLbl:IsA("TextLabel") then
				gateRateLbl.Text = GameConfig.formatPhpPerSec(phpPerSec)
			end
		else
			if gateAvatar and gateAvatar:IsA("ImageLabel") then
				gateAvatar.Image = ""
				gateAvatar.Visible = false
			end
			if gateOwnerLbl and gateOwnerLbl:IsA("TextLabel") then
				gateOwnerLbl.Text = lotDef.label
				gateOwnerLbl.Visible = true
			end
			if gateRateLbl and gateRateLbl:IsA("TextLabel") then
				gateRateLbl.Text = "Php 0/s"
			end
		end
	end

	-- 1B. Twin Wooden Front Boards (DummyUpgradeBoard & PenSlotsBoard)
	local dummyBoard = lotFolder:FindFirstChild("DummyUpgradeBoard")
	if dummyBoard then
		local titleLbl = dummyBoard:FindFirstChild("TitleLabel", true)
		local costLbl = dummyBoard:FindFirstChild("CostLabel", true)
		local curDummyStage = if hasOwner and profile then profile.dummyStage else 1
		local nextDummy = GameConfig.getDummyStage(curDummyStage + 1)
		if nextDummy then
			if titleLbl and titleLbl:IsA("TextLabel") then
				titleLbl.Text = string.format("DUMMY UPGRADE > %s", string.upper(nextDummy.name))
			end
			if costLbl and costLbl:IsA("TextLabel") then
				costLbl.Text = GameConfig.formatPhp(nextDummy.cost)
			end
		else
			if titleLbl and titleLbl:IsA("TextLabel") then
				titleLbl.Text = "MAX DUMMY TIER!"
			end
			if costLbl and costLbl:IsA("TextLabel") then
				costLbl.Text = "MAXED"
			end
		end
	end

	local penBoard = lotFolder:FindFirstChild("PenSlotsBoard")
	if penBoard then
		local titleLbl = penBoard:FindFirstChild("TitleLabel", true)
		local costLbl = penBoard:FindFirstChild("CostLabel", true)
		local curPenTier = if hasOwner and profile then profile.penSlotTier else 1
		local curTierDef = GameConfig.getPenSlotTier(curPenTier)
		local nextPenTier = GameConfig.getPenSlotTier(curPenTier + 1)
		local curSlots = if curTierDef then curTierDef.slots else 4
		if nextPenTier then
			if titleLbl and titleLbl:IsA("TextLabel") then
				titleLbl.Text = string.format("%d > %d SLOTS", curSlots, nextPenTier.slots)
			end
			if costLbl and costLbl:IsA("TextLabel") then
				costLbl.Text = GameConfig.formatPhp(nextPenTier.cost)
			end
		else
			if titleLbl and titleLbl:IsA("TextLabel") then
				titleLbl.Text = string.format("%d SLOTS (MAX)", curSlots)
			end
			if costLbl and costLbl:IsA("TextLabel") then
				costLbl.Text = "MAXED"
			end
		end
	end

	-- 2. UpgradePad (amber when unaffordable, neon green when affordable, sky blue at max stage)
	local upgradePad = lotFolder:FindFirstChild("UpgradePad")
	if upgradePad and upgradePad:IsA("BasePart") then
		local upGui = upgradePad:FindFirstChild("UpgradePadGui")
		local upFrame = if upGui then upGui:FindFirstChildOfClass("Frame") else nil
		local titleLbl = if upFrame then upFrame:FindFirstChild("TitleLabel") else nil
		local perkLblInst = if upFrame then (upFrame:FindFirstChild("PerkLabel") or upFrame:FindFirstChild("SubLabel")) else nil
		local barBg = if upFrame then upFrame:FindFirstChild("BarBg") else nil
		local barFill = if barBg then barBg:FindFirstChild("BarFill") else nil

		-- Ensure PerkLabel exists on UpgradePadGui so nextStage.perkLabel is always clearly displayed
		if upFrame and not perkLblInst then
			local createdPerk = Instance.new("TextLabel")
			createdPerk.Name = "PerkLabel"
			createdPerk.BackgroundTransparency = 1
			createdPerk.Size = UDim2.new(1, -12, 0.24, 0)
			createdPerk.Position = UDim2.new(0, 6, 0.44, 0)
			createdPerk.Font = Enum.Font.SourceSansBold
			createdPerk.TextScaled = true
			createdPerk.TextColor3 = GameConfig.Colors.SunYellow
			createdPerk.Text = ""
			createdPerk.Parent = upFrame
			if titleLbl and titleLbl:IsA("TextLabel") then
				titleLbl.Size = UDim2.new(1, -12, 0.40, 0)
				titleLbl.Position = UDim2.fromOffset(6, 2)
			end
			if barBg and barBg:IsA("Frame") then
				barBg.Size = UDim2.new(0.88, 0, 0.22, 0)
				barBg.Position = UDim2.new(0.06, 0, 0.72, 0)
			end
			perkLblInst = createdPerk
		end

		if nextStage and hasOwner and profile then
			local barya = profile.baryaValue.Value
			local affordable = barya >= nextStage.cost
			upgradePad.Color = if affordable then GameConfig.Colors.LeafGreen else Color3.fromRGB(245, 158, 11)
			if titleLbl and titleLbl:IsA("TextLabel") then
				titleLbl.Text = string.format("UPGRADE: %s — %s", nextStage.name, GameConfig.formatPhp(nextStage.cost))
			end
			if perkLblInst and perkLblInst:IsA("TextLabel") then
				perkLblInst.Text = nextStage.perkLabel
			end
			if barFill and barFill:IsA("Frame") then
				local ratio = if nextStage.cost > 0 then math.clamp(barya / nextStage.cost, 0, 1) else 1
				barFill.Size = UDim2.fromScale(ratio, 1)
				barFill.BackgroundColor3 = if affordable then GameConfig.Colors.LeafGreen else GameConfig.Colors.SunYellow
			end
		elseif hasOwner then
			upgradePad.Color = GameConfig.Colors.SkyBlue
			if titleLbl and titleLbl:IsA("TextLabel") then
				titleLbl.Text = "MAX STAGE: FIESTA MANSION!"
			end
			if perkLblInst and perkLblInst:IsA("TextLabel") then
				perkLblInst.Text = if stageDef then stageDef.perkLabel else "+65% Php & +10% Luck"
			end
			if barFill and barFill:IsA("Frame") then
				barFill.Size = UDim2.fromScale(1, 1)
				barFill.BackgroundColor3 = GameConfig.Colors.SkyBlue
			end
		else
			local stage2 = GameConfig.getBahayStage(2)
			upgradePad.Color = Color3.fromRGB(245, 158, 11)
			if titleLbl and titleLbl:IsA("TextLabel") then
				titleLbl.Text = if stage2
					then string.format("UPGRADE BAHAY — %s", GameConfig.formatPhp(stage2.cost))
					else "UPGRADE BAHAY — Php 400"
			end
			if perkLblInst and perkLblInst:IsA("TextLabel") then
				perkLblInst.Text = if stage2 then stage2.perkLabel else "+15% Passive Php & Train"
			end
			if barFill and barFill:IsA("Frame") then
				barFill.Size = UDim2.fromScale(0, 1)
			end
		end
	end
end

-- ============================================================================
-- FENCED PEN SIZE-SCALED TROPHY SPAWNING & DUMMY VISUAL UPGRADES
-- ============================================================================
local DUMMY_VISUAL_STYLES: { [number]: { color: Color3, accent: Color3, material: Enum.Material, scale: number } } = {
	[1] = { color = GameConfig.Colors.Bamboo, accent = GameConfig.Colors.WarmWood, material = Enum.Material.Wood, scale = 1.0 },
	[2] = { color = Color3.fromRGB(194, 96, 46), accent = GameConfig.Colors.SunYellow, material = Enum.Material.Sandstone, scale = 1.06 },
	[3] = { color = Color3.fromRGB(116, 76, 42), accent = GameConfig.Colors.LeafGreen, material = Enum.Material.WoodPlanks, scale = 1.12 },
	[4] = { color = Color3.fromRGB(168, 162, 152), accent = GameConfig.Colors.SkyBlue, material = Enum.Material.Cobblestone, scale = 1.18 },
	[5] = { color = GameConfig.Colors.SunYellow, accent = GameConfig.Colors.FiestaRed, material = Enum.Material.Metal, scale = 1.25 },
	[6] = { color = GameConfig.Rarities.Mythic.color, accent = GameConfig.Rarities.Celestial.color, material = Enum.Material.Neon, scale = 1.32 },
}

rebuildLotDummyModel = function(lotId: number, dummyStage: number)
	local lotFolder = getLotFolder(lotId)
	if not lotFolder then
		return
	end
	local dummyModel = lotFolder:FindFirstChild("LotDummyModel")
	if not dummyModel then
		return
	end
	local clampedStage = math.clamp(math.floor(dummyStage), 1, 6)
	local style = DUMMY_VISUAL_STYLES[clampedStage] or DUMMY_VISUAL_STYLES[1]
	dummyModel:SetAttribute("DummyStage", clampedStage)

	for _, desc in ipairs(dummyModel:GetDescendants()) do
		if desc:IsA("BasePart") then
			local baseSizeAttr = desc:GetAttribute("BaseSize")
			if typeof(baseSizeAttr) ~= "Vector3" then
				desc:SetAttribute("BaseSize", desc.Size)
				baseSizeAttr = desc.Size
			end
			local baseSize = baseSizeAttr :: Vector3
			desc.Size = baseSize * style.scale

			local lowerName = string.lower(desc.Name)
			if string.find(lowerName, "bull", 1, true) or string.find(lowerName, "ring", 1, true) or string.find(lowerName, "accent", 1, true) then
				desc.Color = style.accent
				desc.Material = Enum.Material.Neon
			else
				desc.Color = style.color
				desc.Material = style.material
			end
		end
	end
end

clearPenSlot = function(lotId: number, slotIdx: number)
	animatedPenTrophies[tostring(lotId) .. "_" .. tostring(slotIdx)] = nil
	local lotFolder = getLotFolder(lotId)
	if not lotFolder then
		return
	end
	local penTrophies = lotFolder:FindFirstChild("PenTrophies")
	if not penTrophies then
		return
	end
	local oldSlot = penTrophies:FindFirstChild("PenSlot_" .. tostring(slotIdx))
	if oldSlot then
		oldSlot:Destroy()
	end
end

local function resolvePenBounds(
	lotFolder: Folder,
	lotDef: GameConfig.ResidentialLotDef
): (CFrame, number, number, number, number, number)
	local lotCF = CFrame.lookAt(lotDef.originPos, lotDef.lookAtPos)
	local penAreaInst = lotFolder:FindFirstChild("PenArea")
	local penArea = if penAreaInst and penAreaInst:IsA("BasePart") then penAreaInst else nil

	local function readNumAttr(name: string): number?
		if penArea then
			local v = penArea:GetAttribute(name)
			if typeof(v) == "number" and v == v then
				return v
			end
		end
		local lv = lotFolder:GetAttribute(name)
		if typeof(lv) == "number" and lv == lv then
			return lv
		end
		return nil
	end

	local minX = readNumAttr("PenMinLocalX")
	local maxX = readNumAttr("PenMaxLocalX")
	local minZ = readNumAttr("PenMinLocalZ")
	local maxZ = readNumAttr("PenMaxLocalZ")
	local groundY = if penArea then (penArea.Position.Y + (penArea.Size.Y * 0.5)) else (lotDef.originPos.Y + 0.4)

	if minX and maxX and minZ and maxZ and maxX > minX and maxZ > minZ then
		-- Support both lotCF-local bounds (Z centered ~ -15) and PenArea-local bounds (Z centered ~ 0)
		local midZ = (minZ + maxZ) * 0.5
		if penArea and math.abs(midZ) <= 5 then
			return penArea.CFrame, groundY, minX, maxX, minZ, maxZ
		end
		return lotCF, groundY, minX, maxX, minZ, maxZ
	end

	if penArea then
		local halfX = math.max(4, (penArea.Size.X * 0.5) - 3.5)
		local halfZ = math.max(4, (penArea.Size.Z * 0.5) - 3.5)
		return penArea.CFrame, groundY, -halfX, halfX, -halfZ, halfZ
	end

	return lotCF, groundY, -23, 23, -30, 0
end

spawnPenTrophy = function(profile: PlayerProfile, slotIdx: number, inst: TrophyInstance): boolean
	if not profile.lotId then
		return false
	end
	local lotId = profile.lotId
	local lotFolder = getLotFolder(lotId)
	local lotDef = GameConfig.getResidentialLot(lotId)
	if not lotFolder or not lotDef then
		return false
	end

	local trophyDef = GameConfig.getTrophy(inst.trophyId)
	if not trophyDef then
		return false
	end
	local sizeTierDef = GameConfig.getSizeTier(inst.sizeTier)
	local scale = if sizeTierDef then sizeTierDef.scale else 1.0
	local variantId = inst.variantId or "Normal"
	local rarityDef = GameConfig.Rarities[trophyDef.rarity]
	local rarityColor = if rarityDef then rarityDef.color else GameConfig.Colors.SunYellow
	local rawMoveStyle = (trophyDef :: any).moveStyle
	local moveStyle: string = if typeof(rawMoveStyle) == "string" and rawMoveStyle ~= "" then rawMoveStyle else "stride"
	local owner = lotOwners[lotId]
	local ownerUserId = if owner then owner.UserId else 0

	clearPenSlot(lotId, slotIdx)

	local penTrophies = lotFolder:FindFirstChild("PenTrophies")
	if not penTrophies then
		local created = Instance.new("Folder")
		created.Name = "PenTrophies"
		created.Parent = lotFolder
		penTrophies = created
	end

	local penCF, groundY, minX, maxX, minZ, maxZ = resolvePenBounds(lotFolder, lotDef)
	-- Spread initial positions nicely across the open grass pen with slight jitter
	local margin = math.clamp(scale * 1.1, 1.5, 5.0)
	local effMinX = math.min(minX + margin, (minX + maxX) * 0.5 - 1)
	local effMaxX = math.max(maxX - margin, (minX + maxX) * 0.5 + 1)
	local effMinZ = math.min(minZ + margin, (minZ + maxZ) * 0.5 - 1)
	local effMaxZ = math.max(maxZ - margin, (minZ + maxZ) * 0.5 + 1)
	local colFrac = (((slotIdx - 1) % 4) + 0.5) / 4
	local rowFrac = (math.floor((slotIdx - 1) / 4) + 0.5) / 4
	local startX = math.clamp(
		effMinX + (effMaxX - effMinX) * colFrac + (math.random() - 0.5) * 3.0,
		effMinX,
		effMaxX
	)
	local startZ = math.clamp(
		effMinZ + (effMaxZ - effMinZ) * rowFrac + (math.random() - 0.5) * 2.5,
		effMinZ,
		effMaxZ
	)
	local targetX = effMinX + math.random() * (effMaxX - effMinX)
	local targetZ = effMinZ + math.random() * (effMaxZ - effMinZ)

	local model, root = createTrophyVisualModel(trophyDef.id, variantId, scale, true, penTrophies)
	model.Name = "PenSlot_" .. tostring(slotIdx)
	model:SetAttribute("OwnerUserId", ownerUserId)
	model:SetAttribute("TrophyUid", inst.uid)
	model:SetAttribute("TrophyId", inst.trophyId)
	model:SetAttribute("VariantId", variantId)
	model:SetAttribute("PhpPerSec", inst.phpPerSec)
	model:SetAttribute("SizeTier", inst.sizeTier)
	model:SetAttribute("MoveStyle", moveStyle)

	local spawnWorldXZ = (penCF * CFrame.new(startX, 0, startZ)).Position
	local surfaceCF = CFrame.new(spawnWorldXZ.X, groundY, spawnWorldXZ.Z) * penCF.Rotation
	local uprightBaseCF, bboxSize = computePedestalPivotCFrame(model, surfaceCF, 0.06)
	local pivotHeightOffset = uprightBaseCF.Position.Y - groundY

	local isAerial = (moveStyle == "fly" or moveStyle == "float")
	local hoverHeight = if moveStyle == "fly"
		then (6.2 + (slotIdx % 5) * 0.85)
		elseif moveStyle == "float" then (4.2 + (slotIdx % 4) * 0.9)
		else 0
	local initialYaw = math.atan2(-(targetX - startX), -(targetZ - startZ))
	local initialCF = CFrame.new(spawnWorldXZ.X, groundY + pivotHeightOffset + hoverHeight, spawnWorldXZ.Z)
		* penCF.Rotation
		* CFrame.Angles(0, initialYaw, 0)
	model:PivotTo(initialCF)

	-- Cache any child Wing* parts for rhythmic flap oscillation
	local wingParts: { WingPartEntry } = {}
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") then
			if string.find(desc.Name, "Wing", 1, true) ~= nil and string.find(desc.Name, "Helm", 1, true) == nil then
				local restLocalCF = initialCF:ToObjectSpace(desc.CFrame)
				local sideSign = if restLocalCF.Position.X < 0 then 1 else -1
				table.insert(wingParts, {
					part = desc,
					restLocalCF = restLocalCF,
					sideSign = sideSign,
				})
			end
		end
	end

	-- Compact overhead BillboardGui (MaxDistance = 42) showing Name + SizeTag + +Php/s
	local bb = Instance.new("BillboardGui")
	bb.Name = "PenTrophyLabel"
	bb.Adornee = root
	bb.AlwaysOnTop = false
	bb.MaxDistance = 42
	bb.Size = UDim2.fromOffset(168, 52)
	bb.StudsOffsetWorldSpace = Vector3.new(0, math.max(bboxSize.Y * 0.58, 1.4) + 1.35, 0)
	bb.Parent = root

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Name = "NameLabel"
	nameLbl.BackgroundTransparency = 1
	nameLbl.Size = UDim2.fromScale(1, 0.52)
	nameLbl.Position = UDim2.fromScale(0, 0)
	nameLbl.Font = Enum.Font.FredokaOne
	nameLbl.TextScaled = true
	nameLbl.TextColor3 = GameConfig.Colors.White
	local varPrefix = if variantId ~= "Normal" then (variantId .. " ") else ""
	nameLbl.Text = varPrefix .. trophyDef.name
	nameLbl.Parent = bb

	local nameStroke = Instance.new("UIStroke")
	nameStroke.Thickness = 2.4
	nameStroke.Color = GameConfig.Colors.DarkOutline
	nameStroke.Parent = nameLbl

	local rateLbl = Instance.new("TextLabel")
	rateLbl.Name = "RateLabel"
	rateLbl.BackgroundTransparency = 1
	rateLbl.Size = UDim2.fromScale(1, 0.46)
	rateLbl.Position = UDim2.fromScale(0, 0.52)
	rateLbl.Font = Enum.Font.SourceSansBold
	rateLbl.TextScaled = true
	rateLbl.TextColor3 = if inst.sizeTier ~= "Normal" and sizeTierDef then sizeTierDef.color else GameConfig.Colors.LeafGreen
	local sizePrefix = if inst.sizeTier ~= "Normal" and sizeTierDef then (sizeTierDef.label .. " · ") else ""
	rateLbl.Text = string.format("%s+%s", sizePrefix, GameConfig.formatPhpPerSec(inst.phpPerSec))
	rateLbl.Parent = bb

	local rateStroke = Instance.new("UIStroke")
	rateStroke.Thickness = 2
	rateStroke.Color = GameConfig.Colors.DarkOutline
	rateStroke.Parent = rateLbl

	if rarityDef and (trophyDef.rarity == "Epic" or trophyDef.rarity == "Legendary" or trophyDef.rarity == "Mythic" or trophyDef.rarity == "Celestial" or scale >= 1.75) then
		if root:FindFirstChildOfClass("PointLight") == nil then
			local light = Instance.new("PointLight")
			light.Color = rarityColor
			light.Brightness = 1.5
			light.Range = 10 * math.max(scale * 0.7, 1)
			light.Parent = root
		end
	end

	local baseSpeed = if moveStyle == "fly"
		then (7.2 + (slotIdx % 4) * 0.8)
		elseif moveStyle == "float" then (4.6 + (slotIdx % 4) * 0.5)
		elseif moveStyle == "hop" then (5.2 + (slotIdx % 4) * 0.5)
		else (4.4 + (slotIdx % 4) * 0.45)
	local sizeSpeedScale = math.clamp(1.15 / math.pow(math.max(scale, 0.8), 0.25), 0.65, 1.15)
	local bounceAmp = if moveStyle == "hop"
		then math.clamp(1.15 * math.sqrt(math.max(scale, 0.6)), 0.95, 2.1)
		elseif isAerial then (if moveStyle == "fly" then 1.15 else 0.85)
		else math.clamp(0.45 * math.sqrt(math.max(scale, 0.6)), 0.38, 1.05)

	animatedPenTrophies[tostring(lotId) .. "_" .. tostring(slotIdx)] = {
		lotId = lotId,
		model = model,
		lotCF = penCF,
		groundY = groundY,
		pivotHeightOffset = pivotHeightOffset,
		minX = effMinX,
		maxX = effMaxX,
		minZ = effMinZ,
		maxZ = effMaxZ,
		posX = startX,
		posZ = startZ,
		targetX = targetX,
		targetZ = targetZ,
		headingYaw = initialYaw,
		moveBlend = if isAerial then 1 else 0,
		pauseUntil = 0,
		turnUntil = 0,
		currentCF = initialCF,
		moveStyle = moveStyle,
		speed = baseSpeed * sizeSpeedScale,
		hoverHeight = hoverHeight,
		bounceAmp = bounceAmp,
		phaseOffset = slotIdx * 1.17,
		startTime = os.clock(),
		celebrateStart = 0,
		celebrateUntil = 0,
		celebrateSpinDir = if (slotIdx % 2 == 0) then 1 else -1,
		wingParts = wingParts,
	}

	return true
end

rebuildLotVisuals = function(
	lotIndex: number,
	stage: number,
	ownerName: string?,
	ratePerSec: number?,
	playPopTween: boolean?
)
	applyLotVisualState(lotIndex, stage, ownerName, ratePerSec, true, playPopTween == true)
end

refreshLotVisuals = function(lotId: number)
	local owner = lotOwners[lotId]
	local profile = if owner then profiles[owner] else nil
	local stage = if profile then profile.houseStage else 1
	local ownerName = if owner then owner.DisplayName else nil
	local ratePerSec = if profile then computeLotPhpPerSec(profile) else 0
	applyLotVisualState(lotId, stage, ownerName, ratePerSec, false, false)
end

assignLotToPlayer = function(player: Player)
	local profile = profiles[player]
	if not profile or profile.lotId ~= nil then
		return
	end
	if player.Parent ~= Players then
		return
	end

	local claimedLotId: number? = nil
	for _, lotDef in ipairs(GameConfig.ResidentialLots) do
		if lotOwners[lotDef.id] == nil then
			lotOwners[lotDef.id] = player
			profile.lotId = lotDef.id
			profile.houseStage = 1
			profile.lotStoredPhp = 0
			player:SetAttribute("ClaimedLot", lotDef.id)
			claimedLotId = lotDef.id
			break
		end
	end

	if not claimedLotId then
		return
	end

	local world = Workspace:FindFirstChild("BarangayWorld")
	local lotsRoot = if world then world:FindFirstChild("ResidentialLots") else nil
	if lotsRoot then
		rebuildLotVisuals(claimedLotId, 1, player.DisplayName, computeLotPhpPerSec(profile), false)
		rebuildLotDummyModel(claimedLotId, profile.dummyStage)
		pushSync(player)
		return
	end

	task.spawn(function()
		local waitedWorld = Workspace:WaitForChild("BarangayWorld", 10)
		if not waitedWorld then
			return
		end
		local waitedLots = waitedWorld:WaitForChild("ResidentialLots", 10)
		if not waitedLots then
			return
		end
		if profiles[player] ~= profile or player.Parent ~= Players or lotOwners[claimedLotId] ~= player then
			return
		end
		rebuildLotVisuals(claimedLotId, profile.houseStage, player.DisplayName, computeLotPhpPerSec(profile), false)
		rebuildLotDummyModel(claimedLotId, profile.dummyStage)
		pushSync(player)
	end)
end

local function releasePlayerLot(player: Player)
	player:SetAttribute("ClaimedLot", nil)
	local profile = profiles[player]
	if profile then
		profile.lotId = nil
	end

	local lotId: number? = nil
	for id, owner in pairs(lotOwners) do
		if owner == player then
			lotId = id
			lotOwners[id] = nil
			break
		end
	end
	if not lotId then
		return
	end
	local lotFolder = getLotFolder(lotId)
	if lotFolder then
		for slotIdx = 1, 16 do
			clearPenSlot(lotId, slotIdx)
		end
	end
	rebuildLotDummyModel(lotId, 1)
	rebuildLotVisuals(lotId, 1, nil, 0, false)
end

UpgradeBahay.OnServerEvent:Connect(function(player: Player)
	local profile = profiles[player]
	if not profile or not profile.lotId or lotOwners[profile.lotId] ~= player then
		return
	end
	local nextStage = GameConfig.getBahayStage(profile.houseStage + 1)
	if not nextStage then
		UpgradeBahay:FireClient(player, { ok = false, message = "Your Bahay is already at Max Stage!" })
		return
	end
	if profile.baryaValue.Value < nextStage.cost then
		UpgradeBahay:FireClient(player, {
			ok = false,
			message = string.format(
				"Need %s more to build %s!",
				GameConfig.formatPhp(nextStage.cost - profile.baryaValue.Value),
				nextStage.name
			),
		})
		return
	end

	profile.baryaValue.Value -= nextStage.cost
	profile.houseStage = nextStage.stage

	rebuildLotVisuals(profile.lotId, profile.houseStage, player.DisplayName, computeLotPhpPerSec(profile), true)
	pushSync(player)
	UpgradeBahay:FireClient(player, {
		ok = true,
		stage = nextStage.stage,
		stageName = nextStage.name,
		perkLabel = nextStage.perkLabel,
		incomeMult = nextStage.incomeMult,
		bonusRange = nextStage.bonusRange,
		trainMult = nextStage.trainMult,
		luckBonus = nextStage.luckBonus,
		lotId = profile.lotId,
	})
end)

-- Legacy pedestal placement remote retained as a safe no-op (companions roam freely in open fenced pens)
PlaceLotTrophy.OnServerEvent:Connect(function(_player: Player, _rawSlotIndex: unknown, _rawTrophyId: unknown)
	return
end)

EquipBestTrophies.OnServerEvent:Connect(function(player: Player)
	local profile = profiles[player]
	if not profile or not profile.lotId or lotOwners[profile.lotId] ~= player then
		return
	end
	local now = os.clock()
	if now - profile.lastEquipBest < 0.4 then
		return
	end
	profile.lastEquipBest = now

	local lotId = profile.lotId
	local maxPenSlots = getMaxPenSlots(profile)

	-- Sort trophyInstances by phpPerSec descending (tie-break by uid ascending)
	table.sort(profile.trophyInstances, function(a: TrophyInstance, b: TrophyInstance): boolean
		if a.phpPerSec ~= b.phpPerSec then
			return a.phpPerSec > b.phpPerSec
		end
		return a.uid < b.uid
	end)

	-- Clear all pen slots and re-equip top maxPenSlots
	for slotIdx = 1, 16 do
		clearPenSlot(lotId, slotIdx)
	end
	for _, inst in ipairs(profile.trophyInstances) do
		inst.equippedSlot = nil
	end

	local placedCount = 0
	for i, inst in ipairs(profile.trophyInstances) do
		if i > maxPenSlots then
			break
		end
		inst.equippedSlot = i
		if spawnPenTrophy(profile, i, inst) then
			placedCount += 1
		end
	end

	local lotPerSec = computeLotPhpPerSec(profile)
	pushSync(player)
	EquipBestTrophies:FireClient(player, {
		ok = placedCount > 0,
		placedCount = placedCount,
		maxSlots = maxPenSlots,
		lotPhpPerSec = lotPerSec,
		lotPhpPerMin = lotPerSec * 60,
	})
end)

-- ============================================================================
-- GEAR, DUMMY, PEN SLOTS, SELL, PICKUP & TRAIL REMOTE HANDLERS
-- ============================================================================
do
	local function handleUpgradeDummy(player: Player)
		local profile = profiles[player]
		if not profile then
			return
		end
		local nextDummy = GameConfig.getDummyStage(profile.dummyStage + 1)
		if not nextDummy then
			SimRemotes.UpgradeDummy:FireClient(player, { ok = false, message = "Training Dummy is already at Max Tier!" })
			return
		end
		if profile.baryaValue.Value < nextDummy.cost then
			SimRemotes.UpgradeDummy:FireClient(player, {
				ok = false,
				message = string.format(
					"Need %s more for %s!",
					GameConfig.formatPhp(nextDummy.cost - profile.baryaValue.Value),
					nextDummy.name
				),
			})
			return
		end
		profile.baryaValue.Value -= nextDummy.cost
		profile.dummyStage = nextDummy.stage
		if profile.lotId then
			rebuildLotDummyModel(profile.lotId, profile.dummyStage)
		end
		pushSync(player)
		SimRemotes.UpgradeDummy:FireClient(player, {
			ok = true,
			dummyStage = nextDummy.stage,
			name = nextDummy.name,
			gainPerShot = nextDummy.gainPerShot,
			message = string.format("Upgraded to %s (+%d Power/shot)!", nextDummy.name, nextDummy.gainPerShot),
		})
	end

	local function handleUpgradePenSlots(player: Player)
		local profile = profiles[player]
		if not profile then
			return
		end
		local nextTier = GameConfig.getPenSlotTier(profile.penSlotTier + 1)
		if not nextTier then
			SimRemotes.UpgradePenSlots:FireClient(player, { ok = false, message = "Pen Capacity is already at Max Slots!" })
			return
		end
		if profile.baryaValue.Value < nextTier.cost then
			SimRemotes.UpgradePenSlots:FireClient(player, {
				ok = false,
				message = string.format(
					"Need %s more for %d Pen Slots!",
					GameConfig.formatPhp(nextTier.cost - profile.baryaValue.Value),
					nextTier.slots
				),
			})
			return
		end
		profile.baryaValue.Value -= nextTier.cost
		profile.penSlotTier = nextTier.tier
		pushSync(player)
		SimRemotes.UpgradePenSlots:FireClient(player, {
			ok = true,
			penSlotTier = nextTier.tier,
			maxPenSlots = nextTier.slots,
			message = string.format("Expanded Pen to %d Slots!", nextTier.slots),
		})
	end

	SimRemotes.BuyGear.OnServerEvent:Connect(function(player: Player, rawGearId: unknown)
		local profile = profiles[player]
		if not profile or typeof(rawGearId) ~= "string" then
			return
		end
		local gear = GameConfig.getGear(rawGearId)
		if not gear then
			SimRemotes.BuyGear:FireClient(player, { ok = false, message = "Unknown gear!" })
			return
		end
		if profile.ownedGear[gear.id] then
			profile.equippedGearId = gear.id
			pushSync(player)
			SimRemotes.BuyGear:FireClient(player, {
				ok = true,
				gearId = gear.id,
				equipped = true,
				message = "Equipped " .. gear.name .. "!",
			})
			return
		end
		if profile.baryaValue.Value < gear.cost then
			SimRemotes.BuyGear:FireClient(player, {
				ok = false,
				gearId = gear.id,
				message = string.format("Need %s more for %s!", GameConfig.formatPhp(gear.cost - profile.baryaValue.Value), gear.name),
			})
			return
		end
		profile.baryaValue.Value -= gear.cost
		profile.ownedGear[gear.id] = true
		profile.equippedGearId = gear.id
		pushSync(player)
		SimRemotes.BuyGear:FireClient(player, {
			ok = true,
			gearId = gear.id,
			bought = true,
			message = "Bought & Equipped " .. gear.name .. "!",
		})
	end)

	SimRemotes.EquipGear.OnServerEvent:Connect(function(player: Player, rawGearId: unknown)
		local profile = profiles[player]
		if not profile or typeof(rawGearId) ~= "string" then
			return
		end
		local gear = GameConfig.getGear(rawGearId)
		if not gear or not profile.ownedGear[gear.id] then
			SimRemotes.EquipGear:FireClient(player, { ok = false, message = "You do not own that gear yet!" })
			return
		end
		profile.equippedGearId = gear.id
		pushSync(player)
		SimRemotes.EquipGear:FireClient(player, {
			ok = true,
			gearId = gear.id,
			message = "Equipped " .. gear.name .. "!",
		})
	end)

	SimRemotes.UpgradeDummy.OnServerEvent:Connect(handleUpgradeDummy)
	SimRemotes.UpgradePenSlots.OnServerEvent:Connect(handleUpgradePenSlots)

	SimRemotes.SellTrophy.OnServerEvent:Connect(function(player: Player, rawUid: unknown)
		local profile = profiles[player]
		if not profile or typeof(rawUid) ~= "string" then
			return
		end
		local foundIdx: number? = nil
		local foundInst: TrophyInstance? = nil
		for i, inst in ipairs(profile.trophyInstances) do
			if inst.uid == rawUid then
				foundIdx = i
				foundInst = inst
				break
			end
		end
		if not foundIdx or not foundInst then
			SimRemotes.SellTrophy:FireClient(player, { ok = false, message = "Trophy not found!" })
			return
		end
		if foundInst.equippedSlot ~= nil and profile.lotId then
			clearPenSlot(profile.lotId, foundInst.equippedSlot)
		end
		local sellValue = math.max(25, math.floor(foundInst.phpPerSec * 15))
		table.remove(profile.trophyInstances, foundIdx)
		profile.baryaValue.Value += sellValue
		pushSync(player)
		SimRemotes.SellTrophy:FireClient(player, {
			ok = true,
			uid = rawUid,
			amount = sellValue,
			message = string.format("Sold for +%s!", GameConfig.formatPhp(sellValue)),
		})
	end)

	SimRemotes.PickUpTrophy.OnServerEvent:Connect(function(player: Player, rawUid: unknown)
		local profile = profiles[player]
		if not profile or typeof(rawUid) ~= "string" then
			return
		end
		local foundInst: TrophyInstance? = nil
		for _, inst in ipairs(profile.trophyInstances) do
			if inst.uid == rawUid then
				foundInst = inst
				break
			end
		end
		if not foundInst then
			SimRemotes.PickUpTrophy:FireClient(player, { ok = false, message = "Trophy not found!" })
			return
		end
		if foundInst.equippedSlot ~= nil then
			-- Pick up from pen -> carried/unequipped in hotbar
			if profile.lotId then
				clearPenSlot(profile.lotId, foundInst.equippedSlot)
			end
			foundInst.equippedSlot = nil
			pushSync(player)
			SimRemotes.PickUpTrophy:FireClient(player, {
				ok = true,
				uid = rawUid,
				placed = false,
				message = "Picked up trophy!",
			})
		else
			-- Place into first open pen slot
			local freeSlot = findFreePenSlot(profile)
			if not freeSlot then
				SimRemotes.PickUpTrophy:FireClient(player, {
					ok = false,
					uid = rawUid,
					message = "Pen is full! Upgrade Pen Slots or Pick Up a trophy first.",
				})
				return
			end
			foundInst.equippedSlot = freeSlot
			spawnPenTrophy(profile, freeSlot, foundInst)
			pushSync(player)
			SimRemotes.PickUpTrophy:FireClient(player, {
				ok = true,
				uid = rawUid,
				placed = true,
				slot = freeSlot,
				message = string.format("Placed in Pen Slot #%d!", freeSlot),
			})
		end
	end)

	SimRemotes.EquipTrail.OnServerEvent:Connect(function(player: Player, rawBiomeId: unknown)
		local profile = profiles[player]
		if not profile or typeof(rawBiomeId) ~= "string" then
			return
		end
		if rawBiomeId == "" then
			profile.equippedTrailId = nil
			if player.Character then
				applyCosmeticsToCharacter(player, player.Character)
			end
			pushSync(player)
			SimRemotes.EquipTrail:FireClient(player, { ok = true, equippedTrailId = nil, message = "Trail unequipped." })
			return
		end
		local biome = findBiomeByIdOrTrail(rawBiomeId)
		if not biome then
			SimRemotes.EquipTrail:FireClient(player, { ok = false, message = "Unknown biome trail!" })
			return
		end
		if not profile.unlockedTrails[biome.trailId] then
			SimRemotes.EquipTrail:FireClient(player, {
				ok = false,
				biomeId = biome.id,
				message = string.format("Discover all 8 items in %s to unlock %s!", biome.name, biome.trailName),
			})
			return
		end
		if profile.equippedTrailId == biome.trailId then
			profile.equippedTrailId = nil
		else
			profile.equippedTrailId = biome.trailId
		end
		if player.Character then
			applyCosmeticsToCharacter(player, player.Character)
		end
		pushSync(player)
		SimRemotes.EquipTrail:FireClient(player, {
			ok = true,
			biomeId = biome.id,
			equippedTrailId = profile.equippedTrailId,
			message = if profile.equippedTrailId then ("Equipped " .. biome.trailName .. "!") else "Trail unequipped.",
		})
	end)

	-- Wire world ProximityPrompts on DummyUpgradeBoard & PenSlotsBoard for all 6 lots
	task.spawn(function()
		local world = Workspace:WaitForChild("BarangayWorld", 15)
		local lotsRoot = if world then world:WaitForChild("ResidentialLots", 15) else nil
		if not lotsRoot then
			return
		end
		for lotIdx = 1, #GameConfig.ResidentialLots do
			local lotFolder = lotsRoot:FindFirstChild("Lot_" .. tostring(lotIdx))
			if lotFolder then
				local dummyPrompt = lotFolder:FindFirstChild("DummyUpgradePrompt", true)
				if dummyPrompt and dummyPrompt:IsA("ProximityPrompt") then
					dummyPrompt.Triggered:Connect(function(player: Player)
						if lotOwners[lotIdx] == player then
							handleUpgradeDummy(player)
						end
					end)
				end
				local penPrompt = lotFolder:FindFirstChild("PenSlotsPrompt", true)
				if penPrompt and penPrompt:IsA("ProximityPrompt") then
					penPrompt.Triggered:Connect(function(player: Player)
						if lotOwners[lotIdx] == player then
							handleUpgradePenSlots(player)
						end
					end)
				end
			end
		end
	end)
end

-- Safe no-op/fallback: Php/s auto-collects directly into each player's wallet every 1.0s
CollectLotIncome.OnServerEvent:Connect(function(player: Player)
	local profile = profiles[player]
	if not profile or not profile.lotId or lotOwners[profile.lotId] ~= player then
		return
	end
	local collected = math.floor(profile.lotStoredPhp)
	profile.lotStoredPhp = 0
	if collected > 0 then
		profile.baryaValue.Value += collected
		pushSync(player)
	end
	CollectLotIncome:FireClient(player, {
		ok = true,
		amount = collected,
		autoCollect = true,
		lotId = profile.lotId,
	})
end)

-- Trigger a staggered celebration bounce pulse on 1-3 roaming yard creatures for a lot
local function triggerLotCelebrationPulse(lotId: number)
	local lotEntries: { AnimatedPenTrophy } = {}
	for _, penEntry in pairs(animatedPenTrophies) do
		if penEntry.lotId == lotId and penEntry.model.Parent ~= nil then
			table.insert(lotEntries, penEntry)
		end
	end
	local total = #lotEntries
	if total == 0 then
		return
	end

	local pulseCount = math.min(total, math.random(1, 3))
	local now = os.clock()
	for i = 1, pulseCount do
		local pickIdx = math.random(i, total)
		local chosen = lotEntries[pickIdx]
		lotEntries[pickIdx] = lotEntries[i]
		lotEntries[i] = chosen

		local stagger = (i - 1) * 0.08
		chosen.celebrateStart = now + stagger
		chosen.celebrateUntil = now + stagger + 0.38
		chosen.celebrateSpinDir = if (i % 2 == 0) then -1 else 1
	end
end

local function stepPenTrophyAnimation(penEntry: AnimatedPenTrophy, now: number, stepDt: number)
	local t = (now - penEntry.startTime) + penEntry.phaseOffset
	local isFly = (penEntry.moveStyle == "fly")
	local isFloat = (penEntry.moveStyle == "float")
	local isAerial = (isFly or isFloat)
	local isHop = (penEntry.moveStyle == "hop")

	local dx = penEntry.targetX - penEntry.posX
	local dz = penEntry.targetZ - penEntry.posZ
	local dist = math.sqrt(dx * dx + dz * dz)
	local arrivalRadius = if isFly then 2.4 elseif isFloat then 1.8 else 1.25

	if dist < arrivalRadius then
		if not isAerial and penEntry.pauseUntil == 0 then
			penEntry.pauseUntil = now + 0.55 + math.random() * 1.25
		elseif now >= penEntry.pauseUntil then
			penEntry.pauseUntil = 0
			local spanX = math.max(1, penEntry.maxX - penEntry.minX)
			local spanZ = math.max(1, penEntry.maxZ - penEntry.minZ)
			local nextX = penEntry.minX + math.random() * spanX
			local nextZ = penEntry.minZ + math.random() * spanZ
			-- Retry once if the random waypoint is very close to current spot
			if (nextX - penEntry.posX) ^ 2 + (nextZ - penEntry.posZ) ^ 2 < 20 then
				nextX = penEntry.minX + math.random() * spanX
				nextZ = penEntry.minZ + math.random() * spanZ
			end
			penEntry.targetX = nextX
			penEntry.targetZ = nextZ
			if not isAerial then
				penEntry.turnUntil = now + 0.32
			end
			dx = nextX - penEntry.posX
			dz = nextZ - penEntry.posZ
			dist = math.sqrt(dx * dx + dz * dz)
		end
	end

	local targetYaw = if dist > 0.15 then math.atan2(-dx, -dz) else penEntry.headingYaw
	local yawDiff = (targetYaw - penEntry.headingYaw + math.pi) % (math.pi * 2) - math.pi
	local maxTurnRate = if isFly then 2.6 elseif isFloat then 3.2 else 7.5
	local maxYawStep = maxTurnRate * stepDt
	local appliedYawDelta = math.clamp(yawDiff, -maxYawStep, maxYawStep)

	local isTurnAnticipation = (not isAerial) and (now < penEntry.turnUntil) and (now >= penEntry.pauseUntil)
	local isMoving = false
	local turnRate = 0

	if isFly then
		penEntry.headingYaw += appliedYawDelta
		turnRate = appliedYawDelta / math.max(stepDt, 0.02)
		local fwdX = -math.sin(penEntry.headingYaw)
		local fwdZ = -math.cos(penEntry.headingYaw)
		local step = penEntry.speed * stepDt
		penEntry.posX = math.clamp(penEntry.posX + fwdX * step, penEntry.minX, penEntry.maxX)
		penEntry.posZ = math.clamp(penEntry.posZ + fwdZ * step, penEntry.minZ, penEntry.maxZ)
		penEntry.moveBlend = 1
		isMoving = true
	elseif isFloat then
		penEntry.headingYaw += appliedYawDelta
		turnRate = appliedYawDelta / math.max(stepDt, 0.02)
		local step = math.min(dist, penEntry.speed * stepDt)
		if dist > 0.05 then
			penEntry.posX = math.clamp(penEntry.posX + (dx / dist) * step, penEntry.minX, penEntry.maxX)
			penEntry.posZ = math.clamp(penEntry.posZ + (dz / dist) * step, penEntry.minZ, penEntry.maxZ)
		end
		penEntry.moveBlend = 1
		isMoving = true
	elseif isTurnAnticipation then
		penEntry.headingYaw += appliedYawDelta
		turnRate = appliedYawDelta / math.max(stepDt, 0.02)
		penEntry.moveBlend = math.max(0, penEntry.moveBlend - stepDt * 3.0)
	elseif now >= penEntry.pauseUntil and dist >= arrivalRadius then
		penEntry.headingYaw += appliedYawDelta
		turnRate = appliedYawDelta / math.max(stepDt, 0.02)
		local step = math.min(dist, penEntry.speed * stepDt)
		penEntry.posX = math.clamp(penEntry.posX + (dx / dist) * step, penEntry.minX, penEntry.maxX)
		penEntry.posZ = math.clamp(penEntry.posZ + (dz / dist) * step, penEntry.minZ, penEntry.maxZ)
		isMoving = true
	end

	local prevBlend = penEntry.moveBlend
	if not isAerial then
		if isMoving then
			penEntry.moveBlend = math.min(1, penEntry.moveBlend + stepDt * 4.0)
		else
			penEntry.moveBlend = math.max(0, penEntry.moveBlend - stepDt * 5.0)
		end
	end
	local accel = math.max(0, (penEntry.moveBlend - prevBlend) / math.max(stepDt, 0.02))

	local renderX = penEntry.posX
	local renderZ = penEntry.posZ
	local yOffset = 0
	local pitch = 0
	local bankRoll = 0
	local extraYaw = 0

	if isFly then
		local swoopWave = math.sin(t * 1.15) * 1.65
		local flapPulse = math.sin(t * 7.2) * 0.34
		yOffset = math.clamp(penEntry.hoverHeight + swoopWave + flapPulse, 4.5, 11.0)
		bankRoll = math.clamp(turnRate * 0.42 + math.sin(t * 1.35) * math.rad(5), -math.rad(34), math.rad(34))
		pitch = math.cos(t * 1.15) * math.rad(13) - math.rad(6)
	elseif isFloat then
		-- Graceful sinusoidal S-curve weave (lateral slither + undulating pitch/roll)
		local slitherWave = math.sin(t * 2.4)
		local rightX = math.cos(penEntry.headingYaw)
		local rightZ = -math.sin(penEntry.headingYaw)
		renderX = math.clamp(penEntry.posX + rightX * slitherWave * 1.35, penEntry.minX, penEntry.maxX)
		renderZ = math.clamp(penEntry.posZ + rightZ * slitherWave * 1.35, penEntry.minZ, penEntry.maxZ)
		yOffset = penEntry.hoverHeight + math.sin(t * 1.9) * penEntry.bounceAmp + math.cos(t * 2.4) * 0.25
		pitch = math.sin(t * 2.4 - 0.7) * math.rad(10)
		bankRoll = math.cos(t * 2.4) * math.rad(14) + math.clamp(turnRate * 0.22, -math.rad(14), math.rad(14))
		extraYaw = math.cos(t * 2.4) * math.rad(14)
	elseif isTurnAnticipation then
		local anticFrac = 1 - math.clamp((penEntry.turnUntil - now) / 0.32, 0, 1)
		yOffset = math.sin(anticFrac * math.pi) * 0.36
		pitch = -math.sin(anticFrac * math.pi) * math.rad(8)
		bankRoll = math.clamp(turnRate * 0.14, -math.rad(12), math.rad(12))
	elseif isHop then
		local blend = penEntry.moveBlend
		if blend > 0.05 then
			local hopPhase = t * 5.6
			yOffset = math.abs(math.sin(hopPhase)) * penEntry.bounceAmp * blend
			pitch = math.cos(hopPhase) * math.rad(11) * blend
				- math.rad(6) * blend
				- math.clamp(accel * math.rad(3.5), 0, math.rad(10))
			bankRoll = math.sin(hopPhase * 0.5) * math.rad(7) * blend
		else
			yOffset = math.abs(math.sin(t * 2.4)) * (penEntry.bounceAmp * 0.22)
		end
	else
		-- Ground "stride": energetic directional stride with hop arcs, acceleration lean & side-to-side waddle
		local blend = penEntry.moveBlend
		if blend > 0.05 then
			local stridePhase = t * 5.2
			local strideArc = math.abs(math.sin(stridePhase))
			yOffset = strideArc * penEntry.bounceAmp * blend
			pitch = -math.rad(7) * blend
				- math.clamp(accel * math.rad(4.2), 0, math.rad(11))
				+ strideArc * math.rad(4) * blend
			bankRoll = math.sin(stridePhase) * math.rad(9) * blend
		else
			yOffset = math.sin(t * 2.2) * 0.08 + 0.08
			bankRoll = math.sin(t * 1.4) * math.rad(2.5)
		end
	end

	local worldXZ = (penEntry.lotCF * CFrame.new(renderX, 0, renderZ)).Position
	local desiredPos = Vector3.new(worldXZ.X, penEntry.groundY + penEntry.pivotHeightOffset + yOffset, worldXZ.Z)
	local desiredCF = CFrame.new(desiredPos)
		* penEntry.lotCF.Rotation
		* CFrame.Angles(0, penEntry.headingYaw + extraYaw, 0)
		* CFrame.Angles(pitch, 0, bankRoll)

	local lerpAlpha = math.clamp(stepDt * (if isFly then 7.0 elseif isFloat then 6.5 else 9.0), 0.16, 0.62)
	penEntry.currentCF = penEntry.currentCF:Lerp(desiredCF, lerpAlpha)

	-- Auto-collect celebration bounce pulse (extra upward pop + quick spin/squash feel)
	local pivotCF = penEntry.currentCF
	local isCelebrating = (now >= penEntry.celebrateStart and now < penEntry.celebrateUntil)
	if isCelebrating then
		local dur = math.max(0.01, penEntry.celebrateUntil - penEntry.celebrateStart)
		local u = math.clamp((now - penEntry.celebrateStart) / dur, 0, 1)
		local popArc = math.sin(u * math.pi)
		local smoothU = u * u * (3 - 2 * u)
		local celebrateY = popArc * (if isFly then 1.65 else 1.85)
		local celebrateYaw = penEntry.celebrateSpinDir * smoothU * (math.pi * 2)
		local celebratePitch = math.sin(u * math.pi * 2) * math.rad(14)
		pivotCF = (CFrame.new(0, celebrateY, 0) * penEntry.currentCF) * CFrame.Angles(celebratePitch, celebrateYaw, 0)
	end

	penEntry.model:PivotTo(pivotCF)

	-- Gentle rhythmic oscillation of any child Wing* parts
	if #penEntry.wingParts > 0 then
		local flapAmp = if isCelebrating
			then math.rad(32)
			elseif isFly then math.rad(22)
			else math.rad(12)
		local flapAngle = math.sin(t * 7.2) * flapAmp
		for _, wing in ipairs(penEntry.wingParts) do
			if wing.part.Parent ~= nil then
				wing.part.CFrame = pivotCF * wing.restLocalCF * CFrame.Angles(0, 0, wing.sideSign * flapAngle)
			end
		end
	end
end

-- Lightweight ~20Hz server-side roaming folklore AI inside each fenced grass pen
local penAnimAccum = 0
RunService.Heartbeat:Connect(function(dt: number)
	penAnimAccum += dt
	if penAnimAccum < (1 / 20) then
		return
	end
	local stepDt = math.min(penAnimAccum, 0.15)
	penAnimAccum = 0
	local now = os.clock()

	for key, penEntry in pairs(animatedPenTrophies) do
		if penEntry.model.Parent == nil then
			animatedPenTrophies[key] = nil
		else
			stepPenTrophyAnimation(penEntry, now, stepDt)
		end
	end
end)

-- Auto-Collect Php/s every 1.0 second directly into each lot owner's wallet (+ 10s public Showcase pedestals)
task.spawn(function()
	local tickCount = 0
	while true do
		task.wait(1)
		tickCount += 1

		-- Automatically deposit lotPhpPerSec directly into profile.baryaValue.Value every 1.0s
		for _, owner in pairs(lotOwners) do
			local profile = profiles[owner]
			if profile and owner.Parent == Players then
				local lotPerSec = computeLotPhpPerSec(profile)
				profile.lotStoredPhp = 0
				if lotPerSec > 0 then
					profile.baryaValue.Value += lotPerSec
					if profile.lotId ~= nil then
						triggerLotCelebrationPulse(profile.lotId)
					end
					pushSync(owner)
				end
			end
		end

		if tickCount % 10 == 0 then
			local playerRates: { [Player]: number } = {}
			for _, placed in pairs(placedPedestals) do
				if placed.owner.Parent == Players then
					playerRates[placed.owner] = (playerRates[placed.owner] or 0) + placed.ratePerMin
				end
			end
			for player, rawPerMin in pairs(playerRates) do
				local profile = profiles[player]
				if profile then
					local setBonus = GameConfig.computeSetBonus(profile.trophies)
					local boostedPerMin = rawPerMin * (1 + setBonus)
					local tickPhp = math.max(1, math.floor(boostedPerMin / 6 + 0.5))
					profile.baryaValue.Value += tickPhp
					pushSync(player)
				end
			end
		end
	end
end)

-- Build 5 distinct Palayok crate visual displays around the Gacha Station deck
local function populateGachaCrateDisplays()
	local world = Workspace:WaitForChild("BarangayWorld", 15)
	if not world then
		return
	end
	local gachaStation = world:WaitForChild("GachaStation", 15)
	if not gachaStation then
		return
	end

	local oldDisplays = gachaStation:FindFirstChild("PalayokCrateDisplays")
	if oldDisplays then
		oldDisplays:Destroy()
	end

	local displays = Instance.new("Folder")
	displays.Name = "PalayokCrateDisplays"
	displays.Parent = gachaStation

	local geo = GameConfig.ZoneGeometry.GachaStation
	local pos = geo.StationPos
	local stationCF = CFrame.lookAt(pos, Vector3.new(geo.PadPos.X, pos.Y, geo.PadPos.Z))
	local crateOrder = GameConfig.GachaCrateOrder
	local count = #crateOrder

	for i, crateId in ipairs(crateOrder) do
		local crate = GameConfig.getGachaCrate(crateId)
		if crate then
			local t = if count > 1 then ((i - 1) / (count - 1) - 0.5) else 0
			local angleRad = t * math.rad(110)
			local arcRadius = 7.4
			local localX = math.sin(angleRad) * arcRadius
			local localZ = math.cos(angleRad) * arcRadius * 0.45 + 3.2
			local plinthCF = stationCF * CFrame.new(localX, 1.0, localZ) * CFrame.Angles(0, -angleRad, 0)

			local plinth = Instance.new("Part")
			plinth.Name = "CratePlinth_" .. crate.id
			plinth.Size = Vector3.new(2.8, 1.5, 2.8)
			plinth.CFrame = plinthCF
			plinth.Color = Color3.fromRGB(36, 40, 56)
			plinth.Material = Enum.Material.SmoothPlastic
			plinth.Anchored = true
			plinth.CanCollide = true
			plinth.TopSurface = Enum.SurfaceType.Smooth
			plinth.BottomSurface = Enum.SurfaceType.Smooth
			plinth.Parent = displays

			local rim = Instance.new("Part")
			rim.Name = "CrateRim_" .. crate.id
			rim.Size = Vector3.new(3.0, 0.22, 3.0)
			rim.CFrame = plinthCF * CFrame.new(0, 0.82, 0)
			rim.Color = crate.accentColor
			rim.Material = Enum.Material.Neon
			rim.Anchored = true
			rim.CanCollide = false
			rim.Parent = displays

			local sgui = Instance.new("SurfaceGui")
			sgui.Name = "CratePlaqueGui"
			sgui.Face = Enum.NormalId.Front
			sgui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sgui.PixelsPerStud = 44
			sgui.LightInfluence = 0
			sgui.Parent = plinth

			local bg = Instance.new("Frame")
			bg.Size = UDim2.fromScale(1, 1)
			bg.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
			bg.BorderSizePixel = 0
			bg.Parent = sgui

			local stroke = Instance.new("UIStroke")
			stroke.Color = crate.accentColor
			stroke.Thickness = 3
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			stroke.Parent = bg

			local nameLbl = Instance.new("TextLabel")
			nameLbl.BackgroundTransparency = 1
			nameLbl.Size = UDim2.new(1, -8, 0.52, 0)
			nameLbl.Position = UDim2.new(0, 4, 0.04, 0)
			nameLbl.Font = Enum.Font.FredokaOne
			nameLbl.TextScaled = true
			nameLbl.TextColor3 = GameConfig.Colors.White
			nameLbl.Text = crate.name
			nameLbl.Parent = bg

			local priceLbl = Instance.new("TextLabel")
			priceLbl.BackgroundTransparency = 1
			priceLbl.Size = UDim2.new(1, -8, 0.40, 0)
			priceLbl.Position = UDim2.new(0, 4, 0.56, 0)
			priceLbl.Font = Enum.Font.SourceSansBold
			priceLbl.TextScaled = true
			priceLbl.TextColor3 = GameConfig.Colors.SunYellow
			priceLbl.Text = GameConfig.formatPhp(crate.price)
			priceLbl.Parent = bg

			local crateModel = GameConfig.buildPalayokCrateModel(crate.id, 0.85)
			for _, desc in ipairs(crateModel:GetDescendants()) do
				if desc:IsA("BasePart") then
					desc.Anchored = true
					desc.CanCollide = false
				end
			end
			crateModel.Parent = displays

			local surfaceTopY = rim.Position.Y + (rim.Size.Y * 0.5)
			local surfaceCF = CFrame.new(plinth.Position.X, surfaceTopY, plinth.Position.Z) * plinth.CFrame.Rotation
			local targetCF = computePedestalPivotCFrame(crateModel, surfaceCF, 0.06)
			crateModel:PivotTo(targetCF)
		end
	end
end

task.spawn(populateGachaCrateDisplays)

Players.PlayerAdded:Connect(setupPlayer)
Players.PlayerRemoving:Connect(function(player: Player)
	releasePlayerLot(player)
	profiles[player] = nil
	for idx, placed in pairs(placedPedestals) do
		if placed.owner == player then
			placedPedestals[idx] = nil
			updatePedestalVisual(idx, nil)
		end
	end
end)

for _, player in ipairs(Players:GetPlayers()) do
	setupPlayer(player)
end
