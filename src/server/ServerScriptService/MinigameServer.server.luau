--!strict
--[=[
	MinigameServer.server.luau
	Server-authoritative economy, leaderstats (Barya), payout validation,
	and Sari-Sari Store cosmetic/trail equipment for the Barangay Fiesta Hub.
]=]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
local assignLotToPlayer: (player: Player) -> ()
local refreshLotVisuals: (lotId: number) -> ()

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
		lastGachaRoll = 0,
		lastAnnouncement = 0,
		lotId = nil,
		houseStage = 1,
		lotStoredPhp = 0,
		lotTrophies = {},
	}

	task.spawn(function()
		assignLotToPlayer(player)
	end)

	player.CharacterAdded:Connect(function(character: Model)
		task.defer(function()
			applyCosmeticsToCharacter(player, character)
			applyCarriedTrophyToCharacter(player, character)
		end)
	end)

	if player.Character then
		task.defer(function()
			applyCosmeticsToCharacter(player, player.Character :: Model)
			applyCarriedTrophyToCharacter(player, player.Character :: Model)
		end)
	end

	pushSync(player)
end

-- Server-validated Fiesta Training Corner Throw Power handler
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
	p.CanCollide = if canCollide == nil then true else canCollide
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function buildBahayStageGeometry(houseModel: Model, lotCF: CFrame, stage: number, playPopTween: boolean)
	houseModel:ClearAllChildren()
	if stage < 1 then
		return
	end

	local C = GameConfig.Colors
	-- House center sits in the rear half of the lot (+Z is toward back fence, -Z faces street)
	local baseCF = lotCF * CFrame.new(0, 0.25, 4.5)

	if stage == 1 then
		-- Stage 1: Classic Bahay Kubo (stilts, bamboo walls, nipa-style pitched roof, wooden steps)
		for _, sx in ipairs({ -5.2, 5.2 }) do
			for _, sz in ipairs({ -3.8, 3.8 }) do
				makeHousePart(houseModel, "Stilt", Vector3.new(0.85, 3.0, 0.85), baseCF * CFrame.new(sx, 1.5, sz), C.WarmWood, Enum.Material.Wood)
			end
		end
		makeHousePart(houseModel, "KuboDeck", Vector3.new(12.2, 0.55, 9.6), baseCF * CFrame.new(0, 3.1, 0), C.Bamboo, Enum.Material.WoodPlanks)
		makeHousePart(houseModel, "KuboWalls", Vector3.new(10.8, 5.6, 8.2), baseCF * CFrame.new(0, 6.1, 0), Color3.fromRGB(196, 172, 108), Enum.Material.WoodPlanks)
		makeHousePart(houseModel, "KuboDoor", Vector3.new(2.6, 4.4, 0.35), baseCF * CFrame.new(0, 5.5, -4.15), C.WarmWood, Enum.Material.Wood)
		for _, wx in ipairs({ -3.4, 3.4 }) do
			makeHousePart(houseModel, "KuboWindow", Vector3.new(2.2, 2.0, 0.35), baseCF * CFrame.new(wx, 6.4, -4.15), Color3.fromRGB(72, 56, 42), Enum.Material.Wood)
		end
		-- Pitched nipa-style roof slopes
		local nipaColor = Color3.fromRGB(146, 110, 62)
		makeHousePart(houseModel, "NipaRoofL", Vector3.new(13.2, 0.65, 6.6), baseCF * CFrame.new(0, 10.6, -2.5) * CFrame.Angles(math.rad(-28), 0, 0), nipaColor, Enum.Material.WoodPlanks)
		makeHousePart(houseModel, "NipaRoofR", Vector3.new(13.2, 0.65, 6.6), baseCF * CFrame.new(0, 10.6, 2.5) * CFrame.Angles(math.rad(28), 0, 0), nipaColor, Enum.Material.WoodPlanks)
		makeHousePart(houseModel, "NipaRidge", Vector3.new(13.4, 0.8, 0.9), baseCF * CFrame.new(0, 12.1, 0), C.WarmWood, Enum.Material.Wood)
		-- Wooden front steps
		for step = 1, 3 do
			makeHousePart(houseModel, "Step_" .. tostring(step), Vector3.new(3.4, 0.45, 1.1), baseCF * CFrame.new(0, step * 0.85, -4.5 - (4 - step) * 0.95), C.WarmWood, Enum.Material.WoodPlanks)
		end
	elseif stage == 2 then
		-- Stage 2: Painted Concrete House (pastel walls, metal roof, tiled porch, flower boxes)
		makeHousePart(houseModel, "PorchFloor", Vector3.new(15.2, 0.7, 11.8), baseCF * CFrame.new(0, 0.35, -0.5), Color3.fromRGB(224, 212, 194), Enum.Material.Concrete)
		makeHousePart(houseModel, "MainWalls", Vector3.new(13.8, 7.6, 9.4), baseCF * CFrame.new(0, 4.5, 0.6), Color3.fromRGB(168, 224, 246), Enum.Material.SmoothPlastic)
		makeHousePart(houseModel, "BaseTrim", Vector3.new(14.1, 1.1, 9.7), baseCF * CFrame.new(0, 1.15, 0.6), C.White, Enum.Material.SmoothPlastic)
		makeHousePart(houseModel, "FrontDoor", Vector3.new(2.8, 5.2, 0.35), baseCF * CFrame.new(0, 3.3, -4.15), C.WarmWood, Enum.Material.Wood)
		for _, wx in ipairs({ -4.2, 4.2 }) do
			makeHousePart(houseModel, "Window_" .. tostring(wx), Vector3.new(2.8, 2.4, 0.3), baseCF * CFrame.new(wx, 4.7, -4.15), C.White, Enum.Material.Glass)
			makeHousePart(houseModel, "FlowerBox", Vector3.new(3.0, 0.85, 0.9), baseCF * CFrame.new(wx, 3.0, -4.45), C.WarmWood, Enum.Material.Wood)
			makeHousePart(houseModel, "Flowers", Vector3.new(2.6, 0.65, 0.65), baseCF * CFrame.new(wx, 3.65, -4.45), C.FiestaRed, Enum.Material.Plastic)
		end
		-- Porch posts & overhang
		for _, px in ipairs({ -6.8, 6.8 }) do
			makeHousePart(houseModel, "PorchPost", Vector3.new(0.7, 7.2, 0.7), baseCF * CFrame.new(px, 4.2, -5.8), C.White, Enum.Material.Concrete)
		end
		-- Pitched metal roof
		makeHousePart(houseModel, "MetalRoofL", Vector3.new(16.6, 0.55, 7.6), baseCF * CFrame.new(0, 10.1, -2.6) * CFrame.Angles(math.rad(-24), 0, 0), C.FiestaRed, Enum.Material.Metal)
		makeHousePart(houseModel, "MetalRoofR", Vector3.new(16.6, 0.55, 7.6), baseCF * CFrame.new(0, 10.1, 3.2) * CFrame.Angles(math.rad(24), 0, 0), C.FiestaRed, Enum.Material.Metal)
	elseif stage == 3 then
		-- Stage 3: 2-Story Bahay na Bato (stone lower level, timber upper floor, capiz grid windows, balcony)
		makeHousePart(houseModel, "StoneBase", Vector3.new(16.2, 7.2, 10.6), baseCF * CFrame.new(0, 3.6, 0.6), Color3.fromRGB(186, 178, 164), Enum.Material.Cobblestone)
		makeHousePart(houseModel, "ArchDoor", Vector3.new(3.4, 5.4, 0.4), baseCF * CFrame.new(0, 2.9, -4.75), C.WarmWood, Enum.Material.Wood)
		-- Overhanging timber 2nd story
		makeHousePart(houseModel, "TimberUpper", Vector3.new(17.6, 7.4, 11.8), baseCF * CFrame.new(0, 10.9, 0.2), Color3.fromRGB(142, 92, 52), Enum.Material.WoodPlanks)
		-- Front balcony & railings
		makeHousePart(houseModel, "BalconyDeck", Vector3.new(17.8, 0.55, 3.4), baseCF * CFrame.new(0, 7.2, -6.2), C.WarmWood, Enum.Material.WoodPlanks)
		makeHousePart(houseModel, "BalconyRail", Vector3.new(17.6, 1.8, 0.35), baseCF * CFrame.new(0, 8.4, -7.7), C.Cream, Enum.Material.Wood)
		for _, bx in ipairs({ -8.4, -4.2, 4.2, 8.4 }) do
			makeHousePart(houseModel, "BalconyPost", Vector3.new(0.65, 7.2, 0.65), baseCF * CFrame.new(bx, 3.6, -7.5), Color3.fromRGB(186, 178, 164), Enum.Material.Cobblestone)
		end
		-- Capiz-style glowing grid windows across upper facade
		for _, wx in ipairs({ -5.2, 0, 5.2 }) do
			makeHousePart(houseModel, "CapizFrame", Vector3.new(3.8, 3.2, 0.32), baseCF * CFrame.new(wx, 11.0, -5.78), C.Cream, Enum.Material.Wood)
			makeHousePart(houseModel, "CapizPane", Vector3.new(3.3, 2.7, 0.36), baseCF * CFrame.new(wx, 11.0, -5.80), Color3.fromRGB(255, 244, 212), Enum.Material.Glass)
		end
		-- Grand pitched roof
		makeHousePart(houseModel, "BatoRoofL", Vector3.new(19.6, 0.6, 8.6), baseCF * CFrame.new(0, 16.5, -2.8) * CFrame.Angles(math.rad(-25), 0, 0), Color3.fromRGB(154, 54, 44), Enum.Material.Metal)
		makeHousePart(houseModel, "BatoRoofR", Vector3.new(19.6, 0.6, 8.6), baseCF * CFrame.new(0, 16.5, 3.4) * CFrame.Angles(math.rad(25), 0, 0), Color3.fromRGB(154, 54, 44), Enum.Material.Metal)
	else
		-- Stage 4: Fiesta Mansion (decorated courtyard, grand balcony, glowing parol lanterns, banderitas)
		makeHousePart(houseModel, "MansionPlinth", Vector3.new(21.0, 1.0, 13.4), baseCF * CFrame.new(0, 0.5, 0.2), C.Cream, Enum.Material.Concrete)
		makeHousePart(houseModel, "LowerWing", Vector3.new(19.8, 8.0, 11.4), baseCF * CFrame.new(0, 5.0, 0.6), Color3.fromRGB(255, 244, 214), Enum.Material.SmoothPlastic)
		makeHousePart(houseModel, "UpperWing", Vector3.new(18.8, 8.0, 11.0), baseCF * CFrame.new(0, 13.0, 0.6), Color3.fromRGB(255, 232, 186), Enum.Material.SmoothPlastic)
		makeHousePart(houseModel, "GoldCornice", Vector3.new(20.4, 0.7, 12.2), baseCF * CFrame.new(0, 9.1, 0.5), C.SunYellow, Enum.Material.SmoothPlastic)
		makeHousePart(houseModel, "GrandDoor", Vector3.new(4.2, 6.2, 0.45), baseCF * CFrame.new(0, 4.1, -5.15), C.WarmWood, Enum.Material.Wood)
		-- Grand balcony & 4 columns
		makeHousePart(houseModel, "GrandBalcony", Vector3.new(20.2, 0.65, 4.2), baseCF * CFrame.new(0, 9.0, -6.5), C.Cream, Enum.Material.Concrete)
		makeHousePart(houseModel, "GrandRail", Vector3.new(20.0, 1.8, 0.4), baseCF * CFrame.new(0, 10.2, -8.4), C.SunYellow, Enum.Material.SmoothPlastic)
		for _, cx in ipairs({ -8.8, -3.4, 3.4, 8.8 }) do
			makeHousePart(houseModel, "Colonnade", Vector3.new(1.1, 8.4, 1.1), baseCF * CFrame.new(cx, 5.0, -7.8), C.White, Enum.Material.SmoothPlastic)
		end
		-- Illuminated mansion windows
		for _, wx in ipairs({ -6.2, 0, 6.2 }) do
			makeHousePart(houseModel, "UpperWindow", Vector3.new(3.6, 3.6, 0.35), baseCF * CFrame.new(wx, 13.2, -4.95), Color3.fromRGB(255, 246, 200), Enum.Material.Neon, nil, false)
		end
		-- Glowing Fiesta Parol lanterns flanking the grand balcony
		for _, px in ipairs({ -9.4, 9.4 }) do
			local parol = makeHousePart(houseModel, "ParolLantern", Vector3.new(2.4, 2.4, 0.55), baseCF * CFrame.new(px, 12.6, -8.2) * CFrame.Angles(0, 0, math.rad(45)), C.SunYellow, Enum.Material.Neon, nil, false)
			makeHousePart(houseModel, "ParolCore", Vector3.new(1.5, 1.5, 0.65), baseCF * CFrame.new(px, 12.6, -8.2), C.FiestaRed, Enum.Material.Neon, nil, false)
			local pl = Instance.new("PointLight")
			pl.Color = C.SunYellow
			pl.Brightness = 1.6
			pl.Range = 24
			pl.Parent = parol
		end
		-- Festive banderitas strung across the grand balcony
		local bandColors = { C.FiestaRed, C.SunYellow, C.SkyBlue, C.LeafGreen }
		for b = 1, 11 do
			local frac = (b - 1) / 10
			local bx = -9.0 + frac * 18.0
			local sag = math.sin(frac * math.pi) * 1.4
			makeHousePart(
				houseModel,
				"MansionBanderita_" .. tostring(b),
				Vector3.new(1.2, 1.5, 0.16),
				baseCF * CFrame.new(bx, 15.8 - sag, -8.2),
				bandColors[((b - 1) % #bandColors) + 1],
				Enum.Material.Neon,
				nil,
				false
			)
		end
		-- Royal pitched mansion roof + crown spire
		makeHousePart(houseModel, "MansionRoofL", Vector3.new(21.8, 0.65, 9.4), baseCF * CFrame.new(0, 19.2, -2.6) * CFrame.Angles(math.rad(-24), 0, 0), C.FiestaRed, Enum.Material.Metal)
		makeHousePart(houseModel, "MansionRoofR", Vector3.new(21.8, 0.65, 9.4), baseCF * CFrame.new(0, 19.2, 3.8) * CFrame.Angles(math.rad(24), 0, 0), C.FiestaRed, Enum.Material.Metal)
		makeHousePart(houseModel, "MansionCrown", Vector3.new(2.2, 2.2, 2.2), baseCF * CFrame.new(0, 21.8, 0.6), C.SunYellow, Enum.Material.Neon, Enum.PartType.Ball, false)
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

refreshLotVisuals = function(lotId: number)
	local lotDef = GameConfig.getResidentialLot(lotId)
	local lotFolder = getLotFolder(lotId)
	if not lotDef or not lotFolder then
		return
	end

	local owner = lotOwners[lotId]
	local profile = if owner then profiles[owner] else nil
	local houseStage = if profile then profile.houseStage else 0
	local storedPhp = if profile then math.floor(profile.lotStoredPhp) else 0
	local phpPerMin = if profile then computeLotPhpPerMin(profile) else 0
	local stageDef = if houseStage >= 1 then GameConfig.getBahayStage(houseStage) else nil
	local nextStage = GameConfig.getBahayStage(houseStage + 1)
	local unlockedSlots = if stageDef then stageDef.pedestalSlots else 0

	lotFolder:SetAttribute("OwnerUserId", if owner then owner.UserId else 0)
	lotFolder:SetAttribute("OwnerName", if owner then owner.Name else "")
	lotFolder:SetAttribute("HouseStage", houseStage)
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
			if owner then
				nameLbl.Text = string.format("%s · %s's Bahay", lotDef.label, owner.DisplayName)
			else
				nameLbl.Text = lotDef.label .. " · Unclaimed"
			end
		end
		if subLbl and subLbl:IsA("TextLabel") then
			if owner and stageDef then
				subLbl.Text = string.format("%s · Php %d/min", stageDef.name, phpPerMin)
			else
				subLbl.Text = "Auto-claimed on join · Php 0/min"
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
						local entry = if profile then profile.lotTrophies[slotIdx] else nil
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

		if nextStage and profile then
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
		elseif owner then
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

assignLotToPlayer = function(player: Player)
	local profile = profiles[player]
	if not profile or profile.lotId ~= nil then
		return
	end
	local world = Workspace:WaitForChild("BarangayWorld", 10)
	if not world then
		return
	end
	local lotsRoot = world:WaitForChild("ResidentialLots", 10)
	if not lotsRoot then
		return
	end
	if not profiles[player] or player.Parent ~= Players then
		return
	end

	for _, lotDef in ipairs(GameConfig.ResidentialLots) do
		if lotOwners[lotDef.id] == nil then
			lotOwners[lotDef.id] = player
			profile.lotId = lotDef.id
			profile.houseStage = 1
			profile.lotStoredPhp = 0

			local lotFolder = getLotFolder(lotDef.id)
			local houseModel = if lotFolder then lotFolder:FindFirstChild("HouseModel") else nil
			if houseModel and houseModel:IsA("Model") then
				local lotCF = CFrame.lookAt(lotDef.originPos, lotDef.lookAtPos)
				buildBahayStageGeometry(houseModel, lotCF, 1, false)
			end
			refreshLotVisuals(lotDef.id)
			pushSync(player)
			return
		end
	end
end

local function releasePlayerLot(player: Player)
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
		local houseModel = lotFolder:FindFirstChild("HouseModel")
		if houseModel and houseModel:IsA("Model") then
			houseModel:ClearAllChildren()
		end
		for slotIdx = 1, 8 do
			local ped = lotFolder:FindFirstChild("LotPedestal_" .. tostring(slotIdx))
			local mounted = if ped then ped:FindFirstChild("MountedTrophy") else nil
			if mounted then
				mounted:Destroy()
			end
		end
	end
	refreshLotVisuals(lotId)
end

UpgradeBahay.OnServerEvent:Connect(function(player: Player)
	local profile = profiles[player]
	if not profile or not profile.lotId then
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

	local lotDef = GameConfig.getResidentialLot(profile.lotId)
	local lotFolder = getLotFolder(profile.lotId)
	local houseModel = if lotFolder then lotFolder:FindFirstChild("HouseModel") else nil
	if lotDef and houseModel and houseModel:IsA("Model") then
		local lotCF = CFrame.lookAt(lotDef.originPos, lotDef.lookAtPos)
		buildBahayStageGeometry(houseModel, lotCF, profile.houseStage, true)
	end

	refreshLotVisuals(profile.lotId)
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
	if not profile or not profile.lotId or typeof(rawSlotIndex) ~= "number" or typeof(rawTrophyId) ~= "string" then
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
	if ped and pedBase and pedBase:IsA("BasePart") then
		local oldMounted = ped:FindFirstChild("MountedTrophy")
		if oldMounted then
			oldMounted:Destroy()
		end
		local holder = Instance.new("Folder")
		holder.Name = "MountedTrophy"
		holder.Parent = ped
		local model, root = buildTrophyModel(trophyDef, variantDef, 0.95, true, holder)
		local targetCF = pedBase.CFrame * CFrame.new(0, 1.15, 0)
		model:PivotTo(targetCF * CFrame.new(0, 2.0, 0))
		local bounceInfo = TweenInfo.new(0.25, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
		for _, child in ipairs(model:GetChildren()) do
			if child:IsA("BasePart") then
				local rel = root.CFrame:ToObjectSpace(child.CFrame)
				TweenService:Create(child, bounceInfo, { CFrame = targetCF * rel }):Play()
			end
		end
	end

	refreshLotVisuals(profile.lotId)
	pushSync(player)
end)

CollectLotIncome.OnServerEvent:Connect(function(player: Player)
	local profile = profiles[player]
	if not profile or not profile.lotId then
		return
	end
	local collected = math.floor(profile.lotStoredPhp)
	if collected <= 0 then
		CollectLotIncome:FireClient(player, { ok = false, amount = 0, lotId = profile.lotId })
		return
	end
	profile.lotStoredPhp = 0
	profile.baryaValue.Value += collected
	refreshLotVisuals(profile.lotId)
	pushSync(player)
	CollectLotIncome:FireClient(player, { ok = true, amount = collected, lotId = profile.lotId })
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
		for lotId, owner in pairs(lotOwners) do
			local profile = profiles[owner]
			if profile and owner.Parent == Players then
				local lotPerMin = computeLotPhpPerMin(profile)
				local maxStorage = lotPerMin * GameConfig.LotStorageMaxMinutes
				if lotPerMin > 0 and profile.lotStoredPhp < maxStorage then
					profile.lotStoredPhp = math.min(profile.lotStoredPhp + (lotPerMin / 6), maxStorage)
				end
				refreshLotVisuals(lotId)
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
