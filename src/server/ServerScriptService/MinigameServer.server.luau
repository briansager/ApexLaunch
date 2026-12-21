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

type AnimatedLotStatue = {
	holder: Folder,
	model: Model,
	baseCF: CFrame,
	phaseOffset: number,
	startTime: number,
}

type PlayerProfile = {
	baryaValue: NumberValue,
	throwPower: number,
	owned: { [string]: boolean },
	equipped: { [string]: boolean },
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
local animatedLotStatues: { [string]: AnimatedLotStatue } = {}
local assignLotToPlayer: (player: Player) -> ()
local refreshLotVisuals: (lotId: number) -> ()
local rebuildLotVisuals: (
	lotIndex: number,
	stage: number,
	ownerName: string?,
	ratePerMin: number?,
	playPopTween: boolean?
) -> ()

local function getStageBonusRange(profile: PlayerProfile): number
	local stageDef = GameConfig.getBahayStage(profile.houseStage)
	return if stageDef then stageDef.bonusRange else 0
end

local function computeLotPhpPerMin(profile: PlayerProfile): number
	local stageDef = GameConfig.getBahayStage(profile.houseStage)
	local baseRate = if stageDef then stageDef.basePhpPerMin else 0
	local incomeMult = if stageDef then stageDef.incomeMult else 1
	local trophyRate = 0
	for _, entry in pairs(profile.lotTrophies) do
		trophyRate += entry.ratePerMin
	end
	local setBonus = GameConfig.computeSetBonus(profile.trophies)
	return math.floor((baseRate + trophyRate) * incomeMult * (1 + setBonus) + 0.5)
end

local function countPlacedLotTrophies(profile: PlayerProfile): number
	local count = 0
	for _ in pairs(profile.lotTrophies) do
		count += 1
	end
	return count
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
	for slotIdx = 1, 8 do
		local placed = profile.lotTrophies[slotIdx]
		if placed then
			local rate = GameConfig.computeTrophyRate(placed.trophyId, placed.variantId, placed.level)
			table.insert(list, {
				slot = slotIdx,
				slotIdx = slotIdx,
				trophyId = placed.trophyId,
				variant = placed.variantId,
				variantId = placed.variantId,
				level = placed.level,
				rate = rate,
				ratePerMin = rate,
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
	SyncData:FireClient(player, {
		barya = profile.baryaValue.Value,
		throwPower = profile.throwPower,
		maxRange = GameConfig.getMaxRangeStuds(profile.throwPower, getStageBonusRange(profile)),
		owned = profile.owned,
		equipped = profile.equipped,
		trophies = profile.trophies,
		equippedTrophy = profile.equippedTrophy,
		lotId = profile.lotId,
		houseStage = profile.houseStage,
		lotStoredPhp = math.floor(profile.lotStoredPhp),
		lotPhpPerMin = computeLotPhpPerMin(profile),
		lotPlacedCount = countPlacedLotTrophies(profile),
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

	-- Preserve variant & rarity sparkles/glow for Golden, Giant, Legendary, Mythic, and Celestial trophies
	local trophyDef = GameConfig.getTrophy(trophyId)
	local variantDef = GameConfig.getTrophyVariant(variantId)
	local rarityDef = if trophyDef then GameConfig.Rarities[trophyDef.rarity] else nil
	local rarityColor = if rarityDef then rarityDef.color else GameConfig.Colors.SunYellow
	local isGolden = (variantDef.id == "Golden")
	local isGiant = (variantDef.id == "Giant")
	local isHighRarity = trophyDef ~= nil
		and (trophyDef.rarity == "Legendary" or trophyDef.rarity == "Mythic" or trophyDef.rarity == "Celestial")

	if isGolden or isGiant or isHighRarity then
		local auraColor = if trophyDef and (trophyDef.rarity == "Mythic" or trophyDef.rarity == "Celestial")
			then rarityColor
			elseif isGolden then GameConfig.Colors.SunYellow
			elseif isGiant then variantDef.color
			else rarityColor

		if resolvedRoot:FindFirstChildOfClass("Sparkles") == nil then
			local sp = Instance.new("Sparkles")
			sp.SparkleColor = auraColor
			sp.Parent = resolvedRoot
		end
		if resolvedRoot:FindFirstChildOfClass("PointLight") == nil then
			local light = Instance.new("PointLight")
			light.Color = auraColor
			light.Brightness = if trophyDef and (trophyDef.rarity == "Mythic" or trophyDef.rarity == "Celestial")
				then 2.0
				elseif isGolden or isGiant then 1.7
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
		trophies = {},
		equippedTrophy = nil,
		unlockedGames = {
			TumbangPreso = true,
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

-- Server-validated Throw Power handler (works seamlessly for both Personal PlotTrainer_1..6 & Plaza TrainingCorner)
TrainPower.OnServerEvent:Connect(function(player: Player, isBonusTap: unknown)
	local profile = profiles[player]
	if not profile then
		return
	end
	local now = os.clock()
	local cfg = GameConfig.ZoneGeometry.TrainingCorner
	local stageDef = GameConfig.getBahayStage(profile.houseStage)
	local trainMult = if stageDef then stageDef.trainMult else 1
	if isBonusTap == true then
		if now - profile.lastTrainBonus < 0.75 then
			return
		end
		profile.lastTrainBonus = now
		local gain = math.max(1, math.floor(cfg.BonusTapGain * trainMult + 0.5))
		profile.throwPower = math.min(profile.throwPower + gain, 9999)
	else
		if now - profile.lastTrainAuto < 0.85 then
			return
		end
		profile.lastTrainAuto = now
		local gain = math.max(1, math.floor(cfg.AutoGainPerThrow * trainMult + 0.5))
		profile.throwPower = math.min(profile.throwPower + gain, 9999)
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

-- Simultaneous Multi-Player Open Fiesta Range server validation (per-player 0.28s cooldown, zero lockouts)
local RANGE_HIT_COOLDOWN = 0.28
RangeHit.OnServerEvent:Connect(function(player: Player, targetPart: unknown, _reportedDist: unknown)
	local profile = profiles[player]
	if not profile then
		return
	end

	if not profile.unlockedGames["OpenRange"] then
		UnlockGame:FireClient(player, {
			ok = false,
			locked = true,
			gameId = "OpenRange",
			message = "Unlock OPEN FIESTA RANGE in GAMES first!",
		})
		RangeHit:FireClient(player, {
			ok = false,
			locked = true,
			message = "OPEN RANGE LOCKED! UNLOCK IN GAMES",
		})
		return
	end

	local now = os.clock()
	local prevHitTime = profile.lastRangeHit
	if now - prevHitTime < RANGE_HIT_COOLDOWN then
		return
	end

	if typeof(targetPart) ~= "Instance" or not targetPart:IsA("BasePart") then
		return
	end

	local world = Workspace:FindFirstChild("BarangayWorld")
	local openRange = if world then world:FindFirstChild("OpenFiestaRange") else nil
	if not openRange or not targetPart:IsDescendantOf(openRange) then
		return
	end
	if targetPart:GetAttribute("RangeTarget") ~= true then
		return
	end

	profile.lastRangeHit = now

	local targetDist = math.abs(targetPart.Position.Z - GameConfig.OpenRange.FiringLineZ)
	local stageDef = GameConfig.getBahayStage(profile.houseStage)
	local bonusRange = if stageDef then stageDef.bonusRange else 0
	local maxRange = GameConfig.getMaxRangeStuds(profile.throwPower, bonusRange)

	if targetDist > maxRange then
		profile.rangeStreak = 0
		RangeHit:FireClient(player, {
			ok = false,
			outOfRange = true,
			targetPos = targetPart.Position,
			maxRange = maxRange,
			targetDist = math.floor(targetDist),
			message = "OUT OF RANGE! TRAIN MORE POWER",
		})
		return
	end

	if now - prevHitTime <= 5 then
		profile.rangeStreak = math.min(profile.rangeStreak + 1, 10)
	else
		profile.rangeStreak = 1
	end

	local zone = GameConfig.getRangeZone(targetDist)
	local rawPhp: number = zone.phpReward

	local luckBonus = if stageDef then stageDef.luckBonus else 0
	local effectiveStreak = profile.rangeStreak + math.floor(luckBonus * 20 + 0.5)
	local bonusRarity = GameConfig.rollBonusRarity(effectiveStreak)
	if not bonusRarity and luckBonus > 0 and math.random() < luckBonus then
		bonusRarity = GameConfig.Rarities.Rare
	end
	local bonusRarityLabel: string? = nil
	if bonusRarity then
		rawPhp = rawPhp * bonusRarity.multiplier
		bonusRarityLabel = bonusRarity.label
	end

	local tierMult = recordGameProgress(player, profile, "OpenRange", now, prevHitTime, targetDist)
	rawPhp = rawPhp * tierMult

	if profile.owned["GoldenTsinelas"] then
		rawPhp = rawPhp * 1.15
	end

	local finalPhp = math.max(1, math.floor(rawPhp + 0.5))
	profile.baryaValue.Value += finalPhp
	pushSync(player)

	RangeHit:FireClient(player, {
		ok = true,
		outOfRange = false,
		targetPos = targetPart.Position,
		amount = finalPhp,
		zoneName = zone.name,
		rarity = bonusRarityLabel,
	})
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
	Golden = 2,
	Giant = 3,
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

	local ratePerMin = GameConfig.computeTrophyRate(trophyDef.id, variantDef.id, newLevel)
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
		phpPerMin = ratePerMin,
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
	-- Leaves a wide-open front courtyard (Z = -42..+8) for LotPedestal_1..8, UpgradePad, CollectPad, and PlotTrainer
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

local function formatPedestalTrophyLine(trophyId: string, variantId: string, level: number): string
	local trophyDef = GameConfig.getTrophy(trophyId)
	local baseName = if trophyDef then trophyDef.name else trophyId
	local prefix = if variantId == "Golden" then "Golden " elseif variantId == "Giant" then "Giant " else ""
	if prefix ~= "" and string.sub(baseName, 1, #prefix) == prefix then
		prefix = ""
	end
	return string.format("%s%s ★%d", prefix, baseName, level)
end

local function updateLotPedestalPlaque(
	ped: Instance,
	slotIdx: number,
	isUnlocked: boolean,
	entry: PlacedPedestalEntry?
)
	local pedBase = ped:FindFirstChild("PedestalBase")
	if not pedBase or not pedBase:IsA("BasePart") then
		return
	end

	-- Hide legacy protruding PedestalNameplate so the PedestalBase front SurfaceGui plaque is completely unobstructed
	local legacyPlate = ped:FindFirstChild("PedestalNameplate")
	if legacyPlate and legacyPlate:IsA("BasePart") then
		legacyPlate.Transparency = 1
		legacyPlate.CanCollide = false
		local oldGui = legacyPlate:FindFirstChild("PedestalGui")
		if oldGui and oldGui:IsA("SurfaceGui") then
			oldGui.Enabled = false
		end
	end

	local plaqueGuiInst = pedBase:FindFirstChild("PedestalPlaqueGui")
	local plaqueGui: SurfaceGui
	if plaqueGuiInst and plaqueGuiInst:IsA("SurfaceGui") then
		plaqueGui = plaqueGuiInst
	else
		if plaqueGuiInst then
			plaqueGuiInst:Destroy()
		end
		plaqueGui = Instance.new("SurfaceGui")
		plaqueGui.Name = "PedestalPlaqueGui"
		plaqueGui.Face = Enum.NormalId.Front
		plaqueGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		plaqueGui.PixelsPerStud = 48
		plaqueGui.LightInfluence = 0
		plaqueGui.Parent = pedBase
	end
	plaqueGui.Face = Enum.NormalId.Front
	plaqueGui.Enabled = true

	local frameInst = plaqueGui:FindFirstChild("PlaqueFrame")
	local frame: Frame
	if frameInst and frameInst:IsA("Frame") then
		frame = frameInst
	else
		plaqueGui:ClearAllChildren()
		frame = Instance.new("Frame")
		frame.Name = "PlaqueFrame"
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
		frame.BorderSizePixel = 0
		frame.Parent = plaqueGui

		local stroke = Instance.new("UIStroke")
		stroke.Name = "PlaqueStroke"
		stroke.Thickness = 3
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = GameConfig.Colors.SunYellow
		stroke.Parent = frame

		local line1 = Instance.new("TextLabel")
		line1.Name = "Line1"
		line1.BackgroundTransparency = 1
		line1.Size = UDim2.new(1, -12, 0.52, 0)
		line1.Position = UDim2.new(0, 6, 0.04, 0)
		line1.Font = Enum.Font.FredokaOne
		line1.TextScaled = true
		line1.TextColor3 = GameConfig.Colors.White
		line1.Text = ""
		line1.Parent = frame

		local line2 = Instance.new("TextLabel")
		line2.Name = "Line2"
		line2.BackgroundTransparency = 1
		line2.Size = UDim2.new(1, -12, 0.40, 0)
		line2.Position = UDim2.new(0, 6, 0.56, 0)
		line2.Font = Enum.Font.SourceSansBold
		line2.TextScaled = true
		line2.TextColor3 = GameConfig.Colors.SunYellow
		line2.Text = ""
		line2.Parent = frame
	end

	local stroke = frame:FindFirstChild("PlaqueStroke")
	local line1 = frame:FindFirstChild("Line1")
	local line2 = frame:FindFirstChild("Line2")

	if not isUnlocked then
		frame.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
		frame.BackgroundTransparency = 0.22
		if stroke and stroke:IsA("UIStroke") then
			stroke.Color = Color3.fromRGB(130, 138, 156)
		end
		if line1 and line1:IsA("TextLabel") then
			line1.Text = "LOCKED"
			line1.TextColor3 = Color3.fromRGB(190, 198, 214)
		end
		if line2 and line2:IsA("TextLabel") then
			line2.Text = "Upgrade Bahay"
			line2.TextColor3 = Color3.fromRGB(245, 158, 11)
		end
	elseif entry then
		local trophyDef = GameConfig.getTrophy(entry.trophyId)
		local rarityDef = if trophyDef then GameConfig.Rarities[trophyDef.rarity] else nil
		local accentColor = if rarityDef then rarityDef.color else GameConfig.Colors.SunYellow
		frame.BackgroundColor3 = Color3.fromRGB(20, 24, 36)
		frame.BackgroundTransparency = 0.06
		if stroke and stroke:IsA("UIStroke") then
			stroke.Color = accentColor
		end
		if line1 and line1:IsA("TextLabel") then
			line1.Text = formatPedestalTrophyLine(entry.trophyId, entry.variantId, entry.level)
			line1.TextColor3 = GameConfig.Colors.White
		end
		if line2 and line2:IsA("TextLabel") then
			line2.Text = "+" .. GameConfig.formatPhp(entry.ratePerMin) .. "/min"
			line2.TextColor3 = GameConfig.Colors.SunYellow
		end
	else
		frame.BackgroundColor3 = Color3.fromRGB(26, 34, 54)
		frame.BackgroundTransparency = 0.10
		if stroke and stroke:IsA("UIStroke") then
			stroke.Color = GameConfig.Colors.SunYellow
		end
		if line1 and line1:IsA("TextLabel") then
			line1.Text = string.format("SLOT %d", slotIdx)
			line1.TextColor3 = GameConfig.Colors.SunYellow
		end
		if line2 and line2:IsA("TextLabel") then
			line2.Text = "Place Trophy"
			line2.TextColor3 = GameConfig.Colors.White
		end
	end
end

local function applyLotVisualState(
	lotIndex: number,
	stage: number,
	ownerName: string?,
	ratePerMin: number?,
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
	local phpPerMin = if ratePerMin ~= nil
		then math.max(0, math.floor(ratePerMin + 0.5))
		elseif hasOwner and profile then computeLotPhpPerMin(profile)
		else 0

	local stageDef = GameConfig.getBahayStage(effectiveStage)
	local nextStage = GameConfig.getBahayStage(effectiveStage + 1)
	local unlockedSlots = if stageDef then stageDef.pedestalSlots else 2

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
	lotFolder:SetAttribute("PhpPerMin", phpPerMin)

	-- 1. Floating Avatar Portrait Pillar (AvatarBustStand)
	updateLotSign(lotFolder, lotDef, if hasOwner then owner else nil)

	-- 2. Yard Trophy Pedestals (LotPedestal_1..8) with clean front SurfaceGui plaque (no floating BillboardGui)
	for slotIdx = 1, 8 do
		local ped = lotFolder:FindFirstChild("LotPedestal_" .. tostring(slotIdx))
		if ped then
			local isUnlocked = slotIdx <= unlockedSlots
			ped:SetAttribute("Unlocked", isUnlocked)
			local pedBase = ped:FindFirstChild("PedestalBase")
			local pedRim = ped:FindFirstChild("PedestalRim")
			if pedBase and pedBase:IsA("BasePart") then
				pedBase.Transparency = if isUnlocked then 0 else 0.72
				pedBase.CanCollide = isUnlocked
			end
			if pedRim and pedRim:IsA("BasePart") then
				pedRim.Transparency = if isUnlocked then 0 else 0.80
			end
			local entry = if hasOwner and profile then profile.lotTrophies[slotIdx] else nil
			updateLotPedestalPlaque(ped, slotIdx, isUnlocked, entry)
		end
	end

	-- 3. UpgradePad (amber when unaffordable, neon green when affordable, sky blue at max stage)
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
				perkLblInst.Text = if stageDef then stageDef.perkLabel else "8 Pedestals · +65% Php & +10% Luck"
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
				perkLblInst.Text = if stage2 then stage2.perkLabel else "4 Pedestals · +15% AFK Php & Train"
			end
			if barFill and barFill:IsA("Frame") then
				barFill.Size = UDim2.fromScale(0, 1)
			end
		end
	end

	-- 4. CollectPad readout
	local collectPad = lotFolder:FindFirstChild("CollectPad")
	if collectPad and collectPad:IsA("BasePart") then
		local colGui = collectPad:FindFirstChild("CollectPadGui")
		local colFrame = if colGui then colGui:FindFirstChildOfClass("Frame") else nil
		local titleLbl = if colFrame then colFrame:FindFirstChild("TitleLabel") else nil
		local subLbl = if colFrame then colFrame:FindFirstChild("SubLabel") else nil
		if titleLbl and titleLbl:IsA("TextLabel") then
			titleLbl.Text = "COLLECT " .. GameConfig.formatPhp(storedPhp)
		end
		if subLbl and subLbl:IsA("TextLabel") then
			local maxCap = phpPerMin * GameConfig.LotStorageMaxMinutes
			subLbl.Text = "GATE CHEST · MAX " .. GameConfig.formatPhp(maxCap)
		end
		collectPad.Color = if storedPhp > 0 then GameConfig.Colors.LeafGreen else GameConfig.Colors.SunYellow
	end
end

rebuildLotVisuals = function(
	lotIndex: number,
	stage: number,
	ownerName: string?,
	ratePerMin: number?,
	playPopTween: boolean?
)
	applyLotVisualState(lotIndex, stage, ownerName, ratePerMin, true, playPopTween == true)
end

refreshLotVisuals = function(lotId: number)
	local owner = lotOwners[lotId]
	local profile = if owner then profiles[owner] else nil
	local stage = if profile then profile.houseStage else 1
	local ownerName = if owner then owner.DisplayName else nil
	local ratePerMin = if profile then computeLotPhpPerMin(profile) else 0
	applyLotVisualState(lotId, stage, ownerName, ratePerMin, false, false)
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
		rebuildLotVisuals(claimedLotId, 1, player.DisplayName, computeLotPhpPerMin(profile), false)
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
		rebuildLotVisuals(claimedLotId, profile.houseStage, player.DisplayName, computeLotPhpPerMin(profile), false)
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
		for slotIdx = 1, 8 do
			animatedLotStatues[tostring(lotId) .. "_" .. tostring(slotIdx)] = nil
			local ped = lotFolder:FindFirstChild("LotPedestal_" .. tostring(slotIdx))
			if ped then
				local mounted = ped:FindFirstChild("MountedTrophy")
				if mounted then
					mounted:Destroy()
				end
				local pedRim = ped:FindFirstChild("PedestalRim")
				if pedRim and pedRim:IsA("BasePart") then
					pedRim.Color = GameConfig.Colors.SunYellow
				end
			end
		end
	end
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

	rebuildLotVisuals(profile.lotId, profile.houseStage, player.DisplayName, computeLotPhpPerMin(profile), true)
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

local function clearLotPedestalSlot(profile: PlayerProfile, lotId: number, slotIdx: number, isUnlocked: boolean)
	profile.lotTrophies[slotIdx] = nil
	animatedLotStatues[tostring(lotId) .. "_" .. tostring(slotIdx)] = nil

	local lotFolder = getLotFolder(lotId)
	local ped = if lotFolder then lotFolder:FindFirstChild("LotPedestal_" .. tostring(slotIdx)) else nil
	if not ped then
		return
	end
	local oldMounted = ped:FindFirstChild("MountedTrophy")
	if oldMounted then
		oldMounted:Destroy()
	end
	local pedRim = ped:FindFirstChild("PedestalRim")
	if pedRim and pedRim:IsA("BasePart") then
		pedRim.Color = GameConfig.Colors.SunYellow
	end
	updateLotPedestalPlaque(ped, slotIdx, isUnlocked, nil)
end

local function mountLotPedestalTrophy(
	player: Player,
	profile: PlayerProfile,
	slotIdx: number,
	trophyId: string,
	variantId: string,
	level: number
): boolean
	if not profile.lotId then
		return false
	end
	local trophyDef = GameConfig.getTrophy(trophyId)
	local variantDef = GameConfig.getTrophyVariant(variantId)
	if not trophyDef or not variantDef then
		return false
	end

	local rate = GameConfig.computeTrophyRate(trophyId, variantId, level)
	local placedEntry: PlacedPedestalEntry = {
		owner = player,
		trophyId = trophyId,
		variantId = variantId,
		level = level,
		ratePerMin = rate,
	}
	profile.lotTrophies[slotIdx] = placedEntry

	local lotFolder = getLotFolder(profile.lotId)
	local ped = if lotFolder then lotFolder:FindFirstChild("LotPedestal_" .. tostring(slotIdx)) else nil
	local pedBase = if ped then ped:FindFirstChild("PedestalBase") else nil
	local pedRim = if ped then ped:FindFirstChild("PedestalRim") else nil
	local rarityDef = GameConfig.Rarities[trophyDef.rarity]
	if pedRim and pedRim:IsA("BasePart") and rarityDef then
		pedRim.Color = rarityDef.color
	end

	if ped and pedBase and pedBase:IsA("BasePart") then
		local animKey = tostring(profile.lotId) .. "_" .. tostring(slotIdx)
		animatedLotStatues[animKey] = nil

		local oldMounted = ped:FindFirstChild("MountedTrophy")
		if oldMounted then
			oldMounted:Destroy()
		end
		local holder = Instance.new("Folder")
		holder.Name = "MountedTrophy"
		holder.Parent = ped

		local rarityColor = if rarityDef then rarityDef.color else GameConfig.Colors.SunYellow

		-- Glowing neon rarity ring at the statue base
		local rarityRing = Instance.new("Part")
		rarityRing.Name = "RarityRing"
		rarityRing.Shape = Enum.PartType.Cylinder
		rarityRing.Size = Vector3.new(0.24, 4.5, 4.5)
		rarityRing.Color = rarityColor
		rarityRing.Material = Enum.Material.Neon
		rarityRing.Anchored = true
		rarityRing.CanCollide = false
		rarityRing.Transparency = 0
		rarityRing.CFrame = pedBase.CFrame * CFrame.new(0, 1.06, 0) * CFrame.Angles(0, 0, math.pi / 2)
		rarityRing.Parent = holder

		-- Large 1.25x scale 3D display statue (no floating BillboardGui — readout lives on PedestalPlaqueGui)
		local model, root = createTrophyVisualModel(trophyDef.id, variantDef.id, 1.25, true, holder)
		if rarityDef then
			if root:FindFirstChildOfClass("PointLight") == nil then
				local auraLight = Instance.new("PointLight")
				auraLight.Color = rarityColor
				auraLight.Brightness = 1.4
				auraLight.Range = 14
				auraLight.Parent = root
			end
			if trophyDef.rarity == "Epic" and root:FindFirstChildOfClass("Sparkles") == nil then
				local auraSparkles = Instance.new("Sparkles")
				auraSparkles.SparkleColor = rarityColor
				auraSparkles.Parent = root
			end
		end

		-- Compute exact bounding-box resting CFrame atop the pedestal & rarity ring (0.32 clearance absorbs ±0.28 bob)
		local surfaceTopY = pedBase.Position.Y + (pedBase.Size.Y * 0.5)
		if pedRim and pedRim:IsA("BasePart") then
			surfaceTopY = math.max(surfaceTopY, pedRim.Position.Y + (pedRim.Size.Y * 0.5))
		end
		surfaceTopY = math.max(surfaceTopY, rarityRing.Position.Y + (rarityRing.Size.X * 0.5))
		local surfaceCF = CFrame.new(pedBase.Position.X, surfaceTopY, pedBase.Position.Z) * pedBase.CFrame.Rotation
		local uprightBaseCF = computePedestalPivotCFrame(model, surfaceCF, 0.32)

		-- Upright base CFrame above pedestal + 0.25s bounce drop tween
		model:PivotTo(uprightBaseCF * CFrame.new(0, 2.2, 0))
		local startPivot = model:GetPivot()
		local bounceInfo = TweenInfo.new(0.25, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
		for _, desc in ipairs(model:GetDescendants()) do
			if desc:IsA("BasePart") then
				local rel = startPivot:ToObjectSpace(desc.CFrame)
				TweenService:Create(desc, bounceInfo, { CFrame = uprightBaseCF * rel }):Play()
			end
		end

		-- Update front SurfaceGui plaque cleanly
		updateLotPedestalPlaque(ped, slotIdx, true, placedEntry)

		-- Register for lightweight ~15Hz gentle rotate & bob loop right after drop settles
		animatedLotStatues[animKey] = {
			holder = holder,
			model = model,
			baseCF = uprightBaseCF,
			phaseOffset = slotIdx * 0.85,
			startTime = os.clock() + 0.28,
		}
	end

	return true
end

PlaceLotTrophy.OnServerEvent:Connect(function(player: Player, rawSlotIndex: unknown, rawTrophyId: unknown)
	local profile = profiles[player]
	if not profile or not profile.lotId or lotOwners[profile.lotId] ~= player then
		return
	end
	if typeof(rawSlotIndex) ~= "number" or rawSlotIndex ~= rawSlotIndex or typeof(rawTrophyId) ~= "string" then
		return
	end
	local slotIdx = math.floor(rawSlotIndex)
	local stageDef = GameConfig.getBahayStage(profile.houseStage)
	local maxSlots = if stageDef then stageDef.pedestalSlots else 0
	if slotIdx < 1 or slotIdx > maxSlots then
		return
	end
	local trophyEntry = profile.trophies[rawTrophyId]
	if not trophyEntry then
		return
	end

	if mountLotPedestalTrophy(player, profile, slotIdx, rawTrophyId, trophyEntry.bestVariant, trophyEntry.level) then
		pushSync(player)
	end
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
	local stageDef = GameConfig.getBahayStage(profile.houseStage)
	local maxSlots = if stageDef then stageDef.pedestalSlots else 2

	type CandidateTrophy = {
		trophyId: string,
		variantId: string,
		level: number,
		ratePerMin: number,
	}

	local candidates: { CandidateTrophy } = {}
	for trophyId, entry in pairs(profile.trophies) do
		local rate = GameConfig.computeTrophyRate(trophyId, entry.bestVariant, entry.level)
		if rate > 0 then
			local copies = math.clamp(math.floor(entry.count), 1, maxSlots)
			for _ = 1, copies do
				table.insert(candidates, {
					trophyId = trophyId,
					variantId = entry.bestVariant,
					level = entry.level,
					ratePerMin = rate,
				})
			end
		end
	end

	table.sort(candidates, function(a: CandidateTrophy, b: CandidateTrophy): boolean
		if a.ratePerMin ~= b.ratePerMin then
			return a.ratePerMin > b.ratePerMin
		end
		if a.level ~= b.level then
			return a.level > b.level
		end
		return a.trophyId < b.trophyId
	end)

	local placedCount = 0
	for slotIdx = 1, 8 do
		local isUnlocked = slotIdx <= maxSlots
		local pick = if isUnlocked then candidates[slotIdx] else nil
		if pick then
			if mountLotPedestalTrophy(player, profile, slotIdx, pick.trophyId, pick.variantId, pick.level) then
				placedCount += 1
			end
		else
			clearLotPedestalSlot(profile, lotId, slotIdx, isUnlocked)
		end
	end

	pushSync(player)
	EquipBestTrophies:FireClient(player, {
		ok = placedCount > 0,
		placedCount = placedCount,
		maxSlots = maxSlots,
		lotPhpPerMin = computeLotPhpPerMin(profile),
	})
end)

CollectLotIncome.OnServerEvent:Connect(function(player: Player)
	local profile = profiles[player]
	if not profile or not profile.lotId or lotOwners[profile.lotId] ~= player then
		return
	end
	local collected = math.floor(profile.lotStoredPhp)
	if collected <= 0 then
		CollectLotIncome:FireClient(player, { ok = false, amount = 0, lotId = profile.lotId })
		return
	end
	profile.lotStoredPhp = 0
	profile.baryaValue.Value += collected
	pushSync(player)
	CollectLotIncome:FireClient(player, { ok = true, amount = collected, lotId = profile.lotId })
end)

-- Lightweight ~15Hz server-side animation loop that gently rotates & bobs all mounted yard trophy statues
local statueAnimAccum = 0
RunService.Heartbeat:Connect(function(dt: number)
	statueAnimAccum += dt
	if statueAnimAccum < (1 / 15) then
		return
	end
	statueAnimAccum = 0
	local now = os.clock()
	for key, entry in pairs(animatedLotStatues) do
		if entry.holder.Parent == nil or entry.model.Parent == nil then
			animatedLotStatues[key] = nil
		elseif now >= entry.startTime then
			local bobY = math.sin(now * 2.2 + entry.phaseOffset) * 0.28
			local yaw = (now - entry.startTime) * 0.85 + entry.phaseOffset
			entry.model:PivotTo(entry.baseCF * CFrame.new(0, bobY, 0) * CFrame.Angles(0, yaw, 0))
		end
	end
end)

-- Capped passive Php/min income tick every 10 seconds for placed Showcase trophies & Residential Lot Gate Chests
task.spawn(function()
	while true do
		task.wait(10)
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

		-- Tick Residential Lot gate chest storage (capped at 15 minutes of production)
		for _, owner in pairs(lotOwners) do
			local profile = profiles[owner]
			if profile and owner.Parent == Players then
				local lotPerMin = computeLotPhpPerMin(profile)
				local maxStorage = lotPerMin * GameConfig.LotStorageMaxMinutes
				if lotPerMin > 0 and profile.lotStoredPhp < maxStorage then
					profile.lotStoredPhp = math.min(profile.lotStoredPhp + (lotPerMin / 6), maxStorage)
				end
				pushSync(owner)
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
