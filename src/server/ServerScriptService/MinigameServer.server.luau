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
local RangeHit = Remotes:WaitForChild("RangeHit") :: RemoteEvent

type TrophyEntry = {
	level: number,
	bestVariant: string,
	count: number,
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
	baryaValue: IntValue,
	throwPower: number,
	owned: { [string]: boolean },
	equipped: { [string]: boolean },
	trophies: { [string]: TrophyEntry },
	equippedTrophy: string?,
	lastPayout: { [string]: number },
	lastTrainAuto: number,
	lastTrainBonus: number,
	lastRangeHit: number,
	rangeStreak: number,
	lastGachaRoll: number,
	lastAnnouncement: number,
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

local function computeLotPhpPerMin(profile: PlayerProfile): number
	local stageDef = GameConfig.getBahayStage(profile.houseStage)
	local baseRate = if stageDef then stageDef.basePhpPerMin else 0
	local trophyRate = 0
	for _, entry in pairs(profile.lotTrophies) do
		trophyRate += entry.ratePerMin
	end
	local setBonus = GameConfig.computeSetBonus(profile.trophies)
	return math.min(math.floor((baseRate + trophyRate) * (1 + setBonus) + 0.5), 600)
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
		maxRange = GameConfig.getMaxRangeStuds(profile.throwPower),
		owned = profile.owned,
		equipped = profile.equipped,
		trophies = profile.trophies,
		equippedTrophy = profile.equippedTrophy,
		lotId = profile.lotId,
		houseStage = profile.houseStage,
		lotStoredPhp = math.floor(profile.lotStoredPhp),
		lotPhpPerMin = computeLotPhpPerMin(profile),
	})
end

-- ============================================================================
-- 3D FILIPINO FIESTA TROPHY SILHOUETTE BUILDER (CARRY & PEDESTAL STATUES)
-- ============================================================================
local function buildTrophyModel(
	trophyDef: GameConfig.TrophyDef,
	variantDef: GameConfig.TrophyVariantDef,
	scaleMult: number,
	anchored: boolean,
	parent: Instance
): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = "Trophy_" .. trophyDef.id
	model.Parent = parent

	local s = scaleMult * variantDef.scale
	local isGolden = (variantDef.id == "Golden")
	local mainColor = if isGolden then GameConfig.Colors.SunYellow else trophyDef.primaryColor
	local subColor = if isGolden then GameConfig.Colors.White else trophyDef.accentColor
	local rarityDef = GameConfig.Rarities[trophyDef.rarity]
	local rarityColor = if rarityDef then rarityDef.color else mainColor
	local mainMat = if isGolden or trophyDef.rarity == "Mythic" or trophyDef.rarity == "Celestial"
		then Enum.Material.Neon
		else Enum.Material.SmoothPlastic

	local function addPiece(name: string, size: Vector3, offset: CFrame, color: Color3, shape: Enum.PartType?, mat: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size * s
		p.Color = color
		p.Material = mat or mainMat
		p.Anchored = anchored
		p.CanCollide = false
		p.Massless = true
		if shape then
			p.Shape = shape
		end
		p.CFrame = offset
		p.Parent = model
		return p
	end

	local root = addPiece("TrophyRoot", Vector3.new(1.5, 0.35, 1.5), CFrame.identity, rarityColor, Enum.PartType.Cylinder, Enum.Material.SmoothPlastic)
	root.CFrame = CFrame.Angles(0, 0, math.pi / 2)

	local sil = trophyDef.silhouette
	if sil == "Sipa" then
		addPiece("Washer", Vector3.new(0.25, 1.1, 1.1), CFrame.new(0, 0.4 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), subColor, Enum.PartType.Cylinder)
		addPiece("PlumeA", Vector3.new(0.2, 1.6, 0.65), CFrame.new(0, 1.25 * s, 0) * CFrame.Angles(0, 0, math.rad(15)), mainColor)
		addPiece("PlumeB", Vector3.new(0.2, 1.6, 0.65), CFrame.new(0, 1.25 * s, 0) * CFrame.Angles(0, math.pi / 2, math.rad(-15)), subColor)
	elseif sil == "Banga" then
		addPiece("JarBody", Vector3.new(1.5, 1.5, 1.5), CFrame.new(0, 1.0 * s, 0), mainColor, Enum.PartType.Ball)
		addPiece("JarNeck", Vector3.new(0.6, 0.9, 0.9), CFrame.new(0, 1.8 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), subColor, Enum.PartType.Cylinder)
	elseif sil == "Tsinelas" then
		addPiece("Sole", Vector3.new(2.0, 0.3, 0.95), CFrame.new(0, 0.85 * s, 0) * CFrame.Angles(0, 0, math.rad(28)), mainColor)
		addPiece("Strap", Vector3.new(0.9, 0.25, 0.75), CFrame.new(0.1 * s, 1.1 * s, 0) * CFrame.Angles(0, 0, math.rad(28)), subColor)
	elseif sil == "Jeepney" then
		addPiece("Cab", Vector3.new(1.3, 1.1, 2.2), CFrame.new(0, 0.95 * s, 0), mainColor)
		addPiece("Roof", Vector3.new(1.4, 0.22, 2.3), CFrame.new(0, 1.6 * s, 0), subColor)
		addPiece("Hood", Vector3.new(1.1, 0.7, 0.8), CFrame.new(0, 0.75 * s, -1.35 * s), subColor)
	elseif sil == "Salakot" then
		addPiece("Brim", Vector3.new(0.25, 2.2, 2.2), CFrame.new(0, 0.9 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), mainColor, Enum.PartType.Cylinder)
		addPiece("Crown", Vector3.new(1.1, 0.9, 1.1), CFrame.new(0, 1.3 * s, 0), subColor, Enum.PartType.Ball)
	elseif sil == "Parol" then
		addPiece("StarA", Vector3.new(1.7, 1.7, 0.45), CFrame.new(0, 1.4 * s, 0) * CFrame.Angles(0, 0, math.rad(45)), mainColor, nil, Enum.Material.Neon)
		addPiece("StarB", Vector3.new(1.7, 1.7, 0.45), CFrame.new(0, 1.4 * s, 0), subColor, nil, Enum.Material.Neon)
	elseif sil == "Carabao" then
		addPiece("Body", Vector3.new(1.2, 1.0, 2.0), CFrame.new(0, 0.95 * s, 0), mainColor)
		addPiece("Head", Vector3.new(0.9, 0.85, 0.9), CFrame.new(0, 1.35 * s, -1.2 * s), mainColor)
		addPiece("Horns", Vector3.new(2.2, 0.25, 0.25), CFrame.new(0, 1.75 * s, -1.3 * s), subColor)
	elseif sil == "Sarimanok" then
		addPiece("BirdBody", Vector3.new(1.1, 1.1, 1.8), CFrame.new(0, 1.1 * s, 0), mainColor, Enum.PartType.Ball)
		addPiece("Crest", Vector3.new(0.3, 1.1, 1.1), CFrame.new(0, 2.0 * s, -0.45 * s), subColor, nil, Enum.Material.Neon)
		addPiece("TailPlume", Vector3.new(0.35, 1.6, 1.3), CFrame.new(0, 1.5 * s, 1.1 * s) * CFrame.Angles(math.rad(-25), 0, 0), subColor, nil, Enum.Material.Neon)
	else -- Bakunawa (Celestial Moon Dragon)
		addPiece("DragonCore", Vector3.new(1.3, 1.3, 2.2), CFrame.new(0, 1.35 * s, 0), mainColor, Enum.PartType.Ball, Enum.Material.Neon)
		addPiece("MoonHalo", Vector3.new(0.24, 2.6, 2.6), CFrame.new(0, 1.5 * s, 0) * CFrame.Angles(0, 0, math.pi / 2), subColor, Enum.PartType.Cylinder, Enum.Material.Neon)
		addPiece("DragonCrest", Vector3.new(0.4, 1.3, 1.2), CFrame.new(0, 2.25 * s, -0.6 * s), rarityColor, nil, Enum.Material.Neon)
	end

	-- Weld all pieces to root if unanchored (carried in hands)
	if not anchored then
		for _, child in ipairs(model:GetChildren()) do
			if child:IsA("BasePart") and child ~= root then
				local w = Instance.new("WeldConstraint")
				w.Part0 = root
				w.Part1 = child
				w.Parent = root
			end
		end
	end

	-- Rarity aura for Legendary / Mythic / Celestial trophies
	if trophyDef.rarity == "Legendary" or trophyDef.rarity == "Mythic" or trophyDef.rarity == "Celestial" then
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = rarityColor
		sp.Parent = root
		local light = Instance.new("PointLight")
		light.Color = rarityColor
		light.Brightness = 1.6
		light.Range = 12 * s
		light.Parent = root
	end

	model.PrimaryPart = root
	return model, root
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

	local model, root = buildTrophyModel(trophyDef, variantDef, 0.42, false, holder)
	model:PivotTo(hrp.CFrame * CFrame.new(0, 0.85, -1.75))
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

	local baryaValue = Instance.new("IntValue")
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
		lastPayout = {},
		lastTrainAuto = 0,
		lastTrainBonus = 0,
		lastRangeHit = 0,
		rangeStreak = 0,
		lastGachaRoll = 0,
		lastAnnouncement = 0,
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

-- Server-validated Throw Power handler (works seamlessly for both Personal PlotTrainer_1..6 & Plaza TrainingCorner)
TrainPower.OnServerEvent:Connect(function(player: Player, isBonusTap: unknown)
	local profile = profiles[player]
	if not profile then
		return
	end
	local now = os.clock()
	local cfg = GameConfig.ZoneGeometry.TrainingCorner
	if isBonusTap == true then
		if now - profile.lastTrainBonus < 0.75 then
			return
		end
		profile.lastTrainBonus = now
		profile.throwPower = math.min(profile.throwPower + cfg.BonusTapGain, 9999)
	else
		if now - profile.lastTrainAuto < 0.85 then
			return
		end
		profile.lastTrainAuto = now
		profile.throwPower = math.min(profile.throwPower + cfg.AutoGainPerThrow, 9999)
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
	local maxRange = GameConfig.getMaxRangeStuds(profile.throwPower)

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

	local bonusRarity = GameConfig.rollBonusRarity(profile.rangeStreak)
	local bonusRarityLabel: string? = nil
	if bonusRarity then
		rawPhp = rawPhp * bonusRarity.multiplier
		bonusRarityLabel = bonusRarity.label
	end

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

	local now = os.clock()
	local prevTime = profile.lastPayout[def.id] or 0
	if now - prevTime < def.cooldownSeconds then
		return
	end
	profile.lastPayout[def.id] = now

	local clampedAmount = math.clamp(math.floor(rawAmount + 0.5), 1, def.maxRewardPerCall)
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
				message = string.format("Need Php %d more!", item.price - profile.baryaValue.Value),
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
local function rollRarityFromCrate(crate: GameConfig.GachaCrateDef): GameConfig.RarityTier
	local totalWeight = 0
	for _, tier in ipairs(GameConfig.RarityOrder) do
		totalWeight += (crate.odds[tier] or 0)
	end
	local roll = math.random() * totalWeight
	local acc = 0
	for _, tier in ipairs(GameConfig.RarityOrder) do
		acc += (crate.odds[tier] or 0)
		if roll <= acc then
			return tier
		end
	end
	return "Common"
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
			message = string.format("Need Php %d more to smash %s!", crate.price - profile.baryaValue.Value, crate.name),
		})
		return
	end

	profile.lastGachaRoll = now
	profile.baryaValue.Value -= crate.price

	local rolledRarity = rollRarityFromCrate(crate)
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
		rateLbl.Text = string.format("+Php %d/min • ★%d", entry.ratePerMin, entry.level)
	end

	local holder = Instance.new("Folder")
	holder.Name = "MountedTrophy"
	holder.Parent = pedFolder

	local model, root = buildTrophyModel(trophyDef, variantDef, 1.05, true, holder)
	local targetCF = pedBase.CFrame * CFrame.new(0, 1.25, 0)
	-- 0.25s settling bounce when placed onto the public pedestal!
	model:PivotTo(targetCF * CFrame.new(0, 2.2, 0))
	local bounceInfo = TweenInfo.new(0.25, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("BasePart") then
			local rel = root.CFrame:ToObjectSpace(child.CFrame)
			TweenService:Create(child, bounceInfo, { CFrame = targetCF * rel }):Play()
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

	-- Upward construction pop/tween on upgrades!
	if playPopTween then
		local popInfo = TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		for _, child in ipairs(houseModel:GetChildren()) do
			if child:IsA("BasePart") then
				local targetCF = child.CFrame
				child.CFrame = targetCF * CFrame.new(0, -4.5, 0)
				TweenService:Create(child, popInfo, { CFrame = targetCF }):Play()
			end
		end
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
	for _, desc in ipairs(houseModel:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = true
			desc.Transparency = 0
		end
	end

	lotFolder:SetAttribute("OwnerUserId", if hasOwner and owner then owner.UserId else 0)
	lotFolder:SetAttribute("OwnerName", resolvedOwnerName or "")
	lotFolder:SetAttribute("HouseStage", effectiveStage)
	lotFolder:SetAttribute("StoredPhp", storedPhp)
	lotFolder:SetAttribute("PhpPerMin", phpPerMin)

	-- 1. Street-facing Owner Nameplate
	local signBoard = lotFolder:FindFirstChild("OwnerNameplate")
	local signGui = if signBoard then signBoard:FindFirstChild("OwnerSignGui") else nil
	local signFrame = if signGui then signGui:FindFirstChildOfClass("Frame") else nil
	if signFrame then
		local nameLbl = signFrame:FindFirstChild("NameLabel")
		local subLbl = signFrame:FindFirstChild("SubLabel")
		if nameLbl and nameLbl:IsA("TextLabel") then
			if resolvedOwnerName then
				nameLbl.Text = string.format("%s · %s's Bahay", lotDef.label, resolvedOwnerName)
			else
				nameLbl.Text = lotDef.label .. " · Unclaimed"
			end
		end
		if subLbl and subLbl:IsA("TextLabel") then
			if resolvedOwnerName and stageDef then
				subLbl.Text = string.format("%s · Php %d/min", stageDef.name, phpPerMin)
			else
				subLbl.Text = "Stage 1 Bahay Kubo · Auto-claimed on join"
			end
		end
	end

	-- 2. Yard Trophy Pedestals (LotPedestal_1..8)
	for slotIdx = 1, 8 do
		local ped = lotFolder:FindFirstChild("LotPedestal_" .. tostring(slotIdx))
		if ped then
			local isUnlocked = slotIdx <= unlockedSlots
			ped:SetAttribute("Unlocked", isUnlocked)
			local pedBase = ped:FindFirstChild("PedestalBase")
			local pedRim = ped:FindFirstChild("PedestalRim")
			local plate = ped:FindFirstChild("PedestalNameplate")
			if pedBase and pedBase:IsA("BasePart") then
				pedBase.Transparency = if isUnlocked then 0 else 0.78
				pedBase.CanCollide = isUnlocked
			end
			if pedRim and pedRim:IsA("BasePart") then
				pedRim.Transparency = if isUnlocked then 0 else 0.82
			end
			if plate and plate:IsA("BasePart") then
				plate.Transparency = if isUnlocked then 0 else 0.78
				local pGui = plate:FindFirstChild("PedestalGui")
				if pGui and pGui:IsA("SurfaceGui") then
					pGui.Enabled = isUnlocked
					local pFrame = pGui:FindFirstChildOfClass("Frame")
					if pFrame then
						local oLbl = pFrame:FindFirstChild("OwnerLabel")
						local rLbl = pFrame:FindFirstChild("RateLabel")
						local entry = if hasOwner and profile then profile.lotTrophies[slotIdx] else nil
						if oLbl and oLbl:IsA("TextLabel") then
							if entry then
								local tDef = GameConfig.getTrophy(entry.trophyId)
								oLbl.Text = if tDef then tDef.name else entry.trophyId
							else
								oLbl.Text = "YARD #" .. tostring(slotIdx)
							end
						end
						if rLbl and rLbl:IsA("TextLabel") then
							if entry then
								rLbl.Text = string.format("+Php %d/min", entry.ratePerMin)
							else
								rLbl.Text = "Empty [E]"
							end
						end
					end
				end
			end
		end
	end

	-- 3. UpgradePad (amber when unaffordable, neon green when affordable, sky blue at max stage)
	local upgradePad = lotFolder:FindFirstChild("UpgradePad")
	if upgradePad and upgradePad:IsA("BasePart") then
		local upGui = upgradePad:FindFirstChild("UpgradePadGui")
		local upFrame = if upGui then upGui:FindFirstChildOfClass("Frame") else nil
		local titleLbl = if upFrame then upFrame:FindFirstChild("TitleLabel") else nil
		local barBg = if upFrame then upFrame:FindFirstChild("BarBg") else nil
		local barFill = if barBg then barBg:FindFirstChild("BarFill") else nil

		if nextStage and hasOwner and profile then
			local barya = profile.baryaValue.Value
			local affordable = barya >= nextStage.cost
			upgradePad.Color = if affordable then GameConfig.Colors.LeafGreen else Color3.fromRGB(245, 158, 11)
			if titleLbl and titleLbl:IsA("TextLabel") then
				titleLbl.Text = string.format("UPGRADE: %s — Php %d", nextStage.name, nextStage.cost)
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
			if barFill and barFill:IsA("Frame") then
				barFill.Size = UDim2.fromScale(1, 1)
				barFill.BackgroundColor3 = GameConfig.Colors.SkyBlue
			end
		else
			upgradePad.Color = Color3.fromRGB(245, 158, 11)
			if titleLbl and titleLbl:IsA("TextLabel") then
				titleLbl.Text = "UPGRADE BAHAY — Php 400"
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
			titleLbl.Text = string.format("COLLECT Php %d", storedPhp)
		end
		if subLbl and subLbl:IsA("TextLabel") then
			local maxCap = phpPerMin * GameConfig.LotStorageMaxMinutes
			subLbl.Text = string.format("GATE CHEST · MAX Php %d", maxCap)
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
			message = string.format("Need Php %d more to build %s!", nextStage.cost - profile.baryaValue.Value, nextStage.name),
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
		lotId = profile.lotId,
	})
end)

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
	local trophyDef = GameConfig.getTrophy(rawTrophyId)
	local variantDef = GameConfig.getTrophyVariant(trophyEntry.bestVariant)
	if not trophyDef or not variantDef then
		return
	end

	local rate = GameConfig.computeTrophyRate(rawTrophyId, trophyEntry.bestVariant, trophyEntry.level)
	profile.lotTrophies[slotIdx] = {
		owner = player,
		trophyId = rawTrophyId,
		variantId = trophyEntry.bestVariant,
		level = trophyEntry.level,
		ratePerMin = rate,
	}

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

		-- Large 1.25x scale 3D display statue
		local model, root = buildTrophyModel(trophyDef, variantDef, 1.25, true, holder)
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

		-- Compact BillboardGui (MaxDistance = 65) above statue with name, star level, and live +Php/min rate
		local bbg = Instance.new("BillboardGui")
		bbg.Name = "TrophyDisplayBillboard"
		bbg.Adornee = rarityRing
		bbg.Size = UDim2.fromOffset(184, 54)
		bbg.StudsOffsetWorldSpace = Vector3.new(0, 4.4 + 0.65 * variantDef.scale, 0)
		bbg.MaxDistance = 65
		bbg.AlwaysOnTop = false
		bbg.LightInfluence = 0
		bbg.Parent = rarityRing

		local card = Instance.new("Frame")
		card.Name = "BadgeCard"
		card.Size = UDim2.fromScale(1, 1)
		card.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
		card.BackgroundTransparency = 0.14
		card.BorderSizePixel = 0
		card.Parent = bbg

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = card

		local stroke = Instance.new("UIStroke")
		stroke.Color = rarityColor
		stroke.Thickness = 2.4
		stroke.Parent = card

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Name = "TrophyNameLabel"
		nameLabel.Size = UDim2.new(1, -10, 0.54, 0)
		nameLabel.Position = UDim2.fromOffset(5, 2)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Font = Enum.Font.FredokaOne
		nameLabel.TextScaled = true
		nameLabel.TextColor3 = GameConfig.Colors.White
		nameLabel.Text = string.format("%s ★%d", trophyDef.name, trophyEntry.level)
		nameLabel.Parent = card

		local rateLabel = Instance.new("TextLabel")
		rateLabel.Name = "TrophyRateLabel"
		rateLabel.Size = UDim2.new(1, -10, 0.44, 0)
		rateLabel.Position = UDim2.new(0, 5, 0.52, 0)
		rateLabel.BackgroundTransparency = 1
		rateLabel.Font = Enum.Font.SourceSansBold
		rateLabel.TextScaled = true
		rateLabel.TextColor3 = GameConfig.Colors.SunYellow
		rateLabel.Text = string.format("+Php %d/min", rate)
		rateLabel.Parent = card

		-- Upright base CFrame above pedestal + 0.25s bounce drop tween
		local uprightBaseCF = pedBase.CFrame * CFrame.new(0, 1.4, 0)
		local targetPivotCF = uprightBaseCF * CFrame.Angles(0, 0, math.pi / 2)
		model:PivotTo(uprightBaseCF * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.pi / 2))
		local bounceInfo = TweenInfo.new(0.25, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
		for _, child in ipairs(model:GetChildren()) do
			if child:IsA("BasePart") then
				local rel = root.CFrame:ToObjectSpace(child.CFrame)
				TweenService:Create(child, bounceInfo, { CFrame = targetPivotCF * rel }):Play()
			end
		end

		-- Register for lightweight ~15Hz gentle rotate & bob loop right after drop settles
		animatedLotStatues[animKey] = {
			holder = holder,
			model = model,
			baseCF = uprightBaseCF,
			phaseOffset = slotIdx * 0.85,
			startTime = os.clock() + 0.28,
		}
	end

	pushSync(player)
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
			entry.model:PivotTo(entry.baseCF * CFrame.new(0, bobY, 0) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, math.pi / 2))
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
				local boostedPerMin = math.min(rawPerMin * (1 + setBonus), 600) -- Capped cleanly at 600 Php/min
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
