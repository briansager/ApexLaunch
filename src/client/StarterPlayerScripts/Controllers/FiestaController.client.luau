--!strict
--[=[
	FiestaController.client.luau
	Client hub & minigame controller for the Barangay Fiesta Hub ("Laro ng Lahi"):
	- Free plaza exploration with glowing Entry Pads & Sari-Sari Store pad
	- 4 playable 3D traditional Filipino minigames:
	  1. Palo Sebo (greased bamboo pole climb)
	  2. Tumbang Preso (aim & launch 3D Tsinelas at the silver tin can)
	  3. Luksong Tinik (timed running jump over rising hurdle bar)
	  4. Hampas Palayok (pendulum clay pot swing & smash)
]=]

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
if not localPlayer then
	return
end

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local FiestaHUD = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("FiestaHUD"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local AwardBarya = Remotes:WaitForChild("AwardBarya") :: RemoteEvent
local BuyItem = Remotes:WaitForChild("BuyItem") :: RemoteFunction
local SyncData = Remotes:WaitForChild("SyncData") :: RemoteEvent

type MinigameId = GameConfig.MinigameId
type ShopItemId = GameConfig.ShopItemId

local playerGui = localPlayer:WaitForChild("PlayerGui")
for _, oldName in ipairs({ "BarangayFiestaHUD", "ApexLaunchHUD" }) do
	local old = playerGui:FindFirstChild(oldName)
	if old then
		old:Destroy()
	end
end
local hud = FiestaHUD.new(playerGui)

-- Synced player economy & cosmetics state
local shopState: FiestaHUD.ShopState = {
	barya = GameConfig.StarterBarya,
	owned = {},
	equipped = {},
}
hud:updateShopState(shopState)

-- Hub & active minigame state
local activeGame: MinigameId? = nil
local nearbyGame: MinigameId? = nil
local padLockUntil = 0
local shopPadCooldown = 0

-- Temporary client VFX folder for flying tsinelas, confetti, shards, sticks
local vfxFolder = Instance.new("Folder")
vfxFolder.Name = "FiestaClientVFX"
vfxFolder.Parent = Workspace

-- Per-minigame runtime state
local paloHeight = 0
local paloVel = 0
local paloWins = 0
local paloCelebrating = false

local tumbangStage: "Aim" | "Power" | "Flying" | "Resetting" = "Aim"
local tumbangClock = 0
local tumbangAim01 = 0.5
local tumbangPower01 = 0.5
local tumbangStreak = 0
local tumbangArrow: Part? = nil
local tumbangSlipper: Part? = nil
local tumbangFlightT = 0
local tumbangStartPos = Vector3.zero
local tumbangEndPos = Vector3.zero
local tumbangCanTumbling = false
local tumbangCanVel = Vector3.zero
local tumbangCanPos = Vector3.zero
local tumbangCanRot = Vector3.zero

local luksongRound = 1
local luksongX = GameConfig.ZoneGeometry.LuksongTinik.LaneStartX
local luksongY = 0
local luksongVy = 0
local luksongJumped = false
local luksongClearedThisRun = false
local luksongPaused = false

local palayokClock = 0
local palayokStreak = 0
local palayokAngle = 0
local palayokCooldown = 0
local palayokSwingAnim = 0
local palayokStick: Part? = nil

local function getCharParts(): (Model?, Humanoid?, BasePart?)
	local char = localPlayer.Character
	if not char then
		return nil, nil, nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hum and hrp and hrp:IsA("BasePart") then
		return char, hum, hrp
	end
	return char, hum, nil
end

local function spawnBurst(origin: Vector3, count: number, colors: { Color3 }, speed: number)
	for i = 1, count do
		local piece = Instance.new("Part")
		piece.Name = "FiestaBurst"
		piece.Size = Vector3.new(0.85, 0.85, 0.85)
		piece.Color = colors[((i - 1) % #colors) + 1]
		piece.Material = Enum.Material.Neon
		piece.CanCollide = false
		piece.Anchored = false
		piece.CFrame = CFrame.new(origin)
		local angle = (i / count) * math.pi * 2
		local vx = math.cos(angle) * speed * (0.6 + (i % 3) * 0.25)
		local vz = math.sin(angle) * speed * (0.6 + (i % 3) * 0.25)
		local vy = speed * (0.8 + (i % 4) * 0.25)
		piece.AssemblyLinearVelocity = Vector3.new(vx, vy, vz)
		piece.AssemblyAngularVelocity = Vector3.new(8, 10, 6)
		piece.Parent = vfxFolder
		Debris:AddItem(piece, 1.4)
	end
end

local function getWorldBoothPart(boothName: string, partName: string): BasePart?
	local world = Workspace:FindFirstChild("BarangayWorld")
	if not world then
		return nil
	end
	local booth = world:FindFirstChild(boothName)
	if not booth then
		return nil
	end
	local part = booth:FindFirstChild(partName)
	if part and part:IsA("BasePart") then
		return part
	end
	return nil
end

local function clearClientVFX()
	vfxFolder:ClearAllChildren()
	tumbangArrow = nil
	tumbangSlipper = nil
	palayokStick = nil
end

local function resetTinCanTransform()
	local can = getWorldBoothPart("TumbangPreso", "TinCan")
	if can then
		local geo = GameConfig.ZoneGeometry.TumbangPreso
		can.CFrame = CFrame.new(geo.CanBasePos + Vector3.new(0, geo.CanHeight * 0.5 + 0.3, 0))
			* CFrame.Angles(0, 0, math.pi / 2)
	end
	tumbangCanTumbling = false
end

local function updateLuksongBarHeight()
	local bar = getWorldBoothPart("LuksongTinik", "JumpBar")
	if bar then
		local geo = GameConfig.ZoneGeometry.LuksongTinik
		local h = geo.BaseBarHeight + (luksongRound - 1) * geo.BarRisePerRound
		bar.CFrame = CFrame.new(geo.BarX, GameConfig.Plaza.FloorTopY + h, geo.LaneZ)
		bar.Color = GameConfig.Colors.LeafGreen
	end
end

local function updatePalayokVisual(angleRad: number, potVisible: boolean)
	local pot = getWorldBoothPart("HampasPalayok", "PalayokPot")
	local rope = getWorldBoothPart("HampasPalayok", "PalayokRope")
	local geo = GameConfig.ZoneGeometry.HampasPalayok
	local pivot = geo.ArchCenterPos + Vector3.new(0, geo.ArchHeight, 0)
	local offsetX = math.sin(angleRad) * geo.RopeLength
	local offsetY = -math.cos(angleRad) * geo.RopeLength
	local potPos = pivot + Vector3.new(offsetX, offsetY, 0)

	if rope then
		rope.CFrame = CFrame.lookAt((pivot + potPos) * 0.5, potPos) * CFrame.Angles(math.pi / 2, 0, 0)
		rope.Transparency = if potVisible then 0 else 1
	end
	if pot then
		pot.CFrame = CFrame.new(potPos)
		pot.Transparency = if potVisible then 0 else 1
	end
end

local function awardPlayerBarya(minigameId: MinigameId, amount: number, toastPrefix: string?)
	AwardBarya:FireServer(minigameId, amount)
	local displayAmount = if shopState.owned["GoldenTsinelas"] then math.floor(amount * 1.15 + 0.5) else amount
	local text = if toastPrefix
		then string.format("%s  +₱%d BARYA!", toastPrefix, displayAmount)
		else string.format("+₱%d BARYA!", displayAmount)
	hud:showToast(text, GameConfig.Colors.SunYellow)
end

-- ============================================================================
-- ENTER / EXIT MINIGAMES
-- ============================================================================
local function exitMinigame()
	if not activeGame then
		return
	end

	local exitingId = activeGame
	activeGame = nil
	padLockUntil = os.clock() + 1.8

	clearClientVFX()
	resetTinCanTransform()
	luksongRound = 1
	updateLuksongBarHeight()
	updatePalayokVisual(0, true)

	local _, hum, hrp = getCharParts()
	if hum and hrp then
		hrp.Anchored = false
		hum.PlatformStand = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero

		-- Step player slightly back toward the plaza center so they aren't still on the entry pad
		local def = GameConfig.Minigames[exitingId]
		local toCenter = (GameConfig.Plaza.SpawnPos - def.entryPadPos)
		local flatDir = Vector3.new(toCenter.X, 0, toCenter.Z)
		local exitPos = def.entryPadPos + (if flatDir.Magnitude > 0.1 then flatDir.Unit * 10 else Vector3.zero)
		hrp.CFrame = CFrame.new(exitPos.X, GameConfig.Plaza.FloorTopY + 3.5, exitPos.Z)
	end

	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
	end

	hud:exitMinigameUI()
end

local function enterMinigame(id: MinigameId)
	if activeGame then
		return
	end
	local _, hum, hrp = getCharParts()
	if not hum or not hrp then
		return
	end

	local def = GameConfig.Minigames[id]
	activeGame = id
	clearClientVFX()

	hum.PlatformStand = true
	hrp.Anchored = true
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero

	hud:enterMinigameUI(def)

	if id == "PaloSebo" then
		paloHeight = 0
		paloVel = 0
		paloWins = 0
		paloCelebrating = false
		local base = GameConfig.ZoneGeometry.PaloSebo.PoleBasePos
		hrp.CFrame = CFrame.new(base + Vector3.new(0, 3.2, 1.5))
	elseif id == "TumbangPreso" then
		tumbangStage = "Aim"
		tumbangClock = 0
		tumbangAim01 = 0.5
		tumbangPower01 = 0.5
		tumbangStreak = 0
		resetTinCanTransform()

		local geo = GameConfig.ZoneGeometry.TumbangPreso
		hrp.CFrame = CFrame.lookAt(Vector3.new(geo.ThrowLineX - 2, 5, 0), geo.CanBasePos + Vector3.new(0, 3, 0))

		local arrow = Instance.new("Part")
		arrow.Name = "AimArrow"
		arrow.Size = Vector3.new(0.8, 0.4, 5.5)
		arrow.Color = GameConfig.Colors.SunYellow
		arrow.Material = Enum.Material.Neon
		arrow.Anchored = true
		arrow.CanCollide = false
		arrow.Parent = vfxFolder
		tumbangArrow = arrow
	elseif id == "LuksongTinik" then
		luksongRound = 1
		luksongX = GameConfig.ZoneGeometry.LuksongTinik.LaneStartX
		luksongY = 0
		luksongVy = 0
		luksongJumped = false
		luksongClearedThisRun = false
		luksongPaused = false
		updateLuksongBarHeight()
		hrp.CFrame = CFrame.lookAt(
			Vector3.new(luksongX, GameConfig.Plaza.FloorTopY + 3, 0),
			Vector3.new(GameConfig.ZoneGeometry.LuksongTinik.LaneEndX, GameConfig.Plaza.FloorTopY + 3, 0)
		)
	elseif id == "HampasPalayok" then
		palayokClock = 0
		palayokStreak = 0
		palayokAngle = 0
		palayokCooldown = 0
		palayokSwingAnim = 0
		updatePalayokVisual(0, true)

		local geo = GameConfig.ZoneGeometry.HampasPalayok
		hrp.CFrame = CFrame.lookAt(geo.PlayerPos, geo.ArchCenterPos + Vector3.new(0, 5, 0))

		local stick = Instance.new("Part")
		stick.Name = "PatpatStick"
		stick.Size = Vector3.new(0.45, 0.45, 7.2)
		stick.Color = GameConfig.Colors.WarmWood
		stick.Material = Enum.Material.Wood
		stick.Anchored = true
		stick.CanCollide = false
		stick.Parent = vfxFolder
		palayokStick = stick
	end
end

-- ============================================================================
-- MINIGAME ACTION TRIGGER (SPACE / CHUNKY BUTTON)
-- ============================================================================
local function handleMinigameAction()
	if not activeGame then
		return
	end

	if activeGame == "PaloSebo" then
		if paloCelebrating then
			return
		end
		paloVel = math.min(paloVel + 10.5, 18)
		paloHeight += 1.45
	elseif activeGame == "TumbangPreso" then
		if tumbangStage == "Aim" then
			tumbangStage = "Power"
			tumbangClock = 0
		elseif tumbangStage == "Power" then
			tumbangStage = "Flying"
			tumbangFlightT = 0
			if tumbangArrow then
				tumbangArrow.Transparency = 1
			end

			local geo = GameConfig.ZoneGeometry.TumbangPreso
			local lateralZ = (tumbangAim01 - 0.5) * 16 -- [-8 .. +8] studs
			local distX = 14 + tumbangPower01 * 18 -- [14 .. 32] studs (can is 24 studs away)
			tumbangStartPos = Vector3.new(geo.ThrowLineX, 5.2, 0)
			tumbangEndPos = Vector3.new(geo.ThrowLineX + distX, 2.5, lateralZ)

			local slipper = Instance.new("Part")
			slipper.Name = "FlyingTsinelas"
			slipper.Size = Vector3.new(2.4, 0.45, 1.1)
			slipper.Color = if shopState.owned["GoldenTsinelas"]
				then GameConfig.Colors.SunYellow
				else GameConfig.Colors.SkyBlue
			slipper.Material = if shopState.owned["GoldenTsinelas"]
				then Enum.Material.Neon
				else Enum.Material.SmoothPlastic
			slipper.Anchored = true
			slipper.CanCollide = false
			slipper.CFrame = CFrame.new(tumbangStartPos)
			slipper.Parent = vfxFolder
			tumbangSlipper = slipper
		end
	elseif activeGame == "LuksongTinik" then
		if luksongPaused or luksongJumped then
			return
		end
		luksongJumped = true
		local geo = GameConfig.ZoneGeometry.LuksongTinik
		local distToBar = luksongX - geo.BarX -- positive when approaching bar
		-- Sweet spot is ~3 to 9 studs before the bar
		local accuracy = 1.0 - math.clamp(math.abs(distToBar - 5.5) / 8.0, 0, 0.55)
		local neededHeight = geo.BaseBarHeight + (luksongRound - 1) * geo.BarRisePerRound + 3.4
		local targetPeak = neededHeight * (0.72 + accuracy * 0.46)
		-- v = sqrt(2 * g * h)
		luksongVy = math.sqrt(2 * 52 * targetPeak)
	elseif activeGame == "HampasPalayok" then
		if palayokCooldown > 0 then
			return
		end
		palayokCooldown = 0.95
		palayokSwingAnim = 1.0

		local geo = GameConfig.ZoneGeometry.HampasPalayok
		local pivot = geo.ArchCenterPos + Vector3.new(0, geo.ArchHeight, 0)
		local potPos = pivot + Vector3.new(math.sin(palayokAngle) * geo.RopeLength, -math.cos(palayokAngle) * geo.RopeLength, 0)

		if math.abs(palayokAngle) <= 0.20 then
			palayokStreak += 1
			updatePalayokVisual(palayokAngle, false)
			spawnBurst(potPos, 14, {
				Color3.fromRGB(194, 96, 46),
				GameConfig.Colors.SunYellow,
				GameConfig.Colors.FiestaRed,
				GameConfig.Colors.SkyBlue,
			}, 26)

			local reward = GameConfig.Minigames.HampasPalayok.baseReward + (palayokStreak - 1) * 10
			awardPlayerBarya("HampasPalayok", reward, "SMASH! x" .. tostring(palayokStreak))
		else
			palayokStreak = 0
			hud:showToast("WHOOSH! WAIT FOR THE STAR!", GameConfig.Colors.FiestaRed)
		end
	end
end

-- ============================================================================
-- PER-FRAME MINIGAME UPDATES
-- ============================================================================
local function stepPaloSebo(dt: number, hrp: BasePart, camera: Camera?)
	local geo = GameConfig.ZoneGeometry.PaloSebo
	local topHeight = geo.PoleHeight - 3.0

	if not paloCelebrating then
		local greaseSlide = 3.0 + (paloHeight / topHeight) * 4.4
		paloVel = math.max(paloVel - 24 * dt, -greaseSlide)
		paloHeight = math.clamp(paloHeight + paloVel * dt, 0, topHeight)

		if paloHeight >= topHeight then
			paloCelebrating = true
			paloWins += 1
			spawnBurst(geo.PoleBasePos + Vector3.new(0, geo.PoleHeight, 0), 18, {
				GameConfig.Colors.FiestaRed,
				GameConfig.Colors.SunYellow,
				GameConfig.Colors.SkyBlue,
				GameConfig.Colors.LeafGreen,
			}, 24)
			awardPlayerBarya("PaloSebo", GameConfig.Minigames.PaloSebo.baseReward, "SUMMIT REACHED!")

			task.delay(1.2, function()
				if activeGame == "PaloSebo" then
					paloHeight = 0
					paloVel = 0
					paloCelebrating = false
				end
			end)
		end
	end

	local charPos = geo.PoleBasePos + Vector3.new(0, 3.0 + paloHeight, 1.55)
	hrp.CFrame = CFrame.lookAt(charPos, geo.PoleBasePos + Vector3.new(0, 3.0 + paloHeight, 0))

	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		local camPos = geo.PoleBasePos + Vector3.new(12, 8 + paloHeight * 0.9, 16)
		local lookTarget = geo.PoleBasePos + Vector3.new(0, 6 + paloHeight * 0.95, 0)
		camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camPos, lookTarget), math.clamp(dt * 8, 0, 1))
	end

	hud:updateMinigameMeter({
		label = "POLE HEIGHT",
		value01 = paloHeight / topHeight,
		showNeedle = false,
		scoreText = "Summits: " .. tostring(paloWins),
		actionText = if paloCelebrating then "FIESTA WIN!" else "CLIMB! [SPACE]",
	})
end

local function stepTumbangPreso(dt: number, camera: Camera?)
	local geo = GameConfig.ZoneGeometry.TumbangPreso
	tumbangClock += dt

	if tumbangCanTumbling then
		local can = getWorldBoothPart("TumbangPreso", "TinCan")
		if can then
			tumbangCanVel += Vector3.new(0, -45 * dt, 0)
			tumbangCanPos += tumbangCanVel * dt
			if tumbangCanPos.Y < 3.0 then
				tumbangCanPos = Vector3.new(tumbangCanPos.X, 3.0, tumbangCanPos.Z)
				tumbangCanVel = Vector3.new(tumbangCanVel.X * 0.7, math.abs(tumbangCanVel.Y) * 0.35, tumbangCanVel.Z * 0.7)
			end
			tumbangCanRot += Vector3.new(9, 6, 11) * dt
			can.CFrame = CFrame.new(tumbangCanPos) * CFrame.Angles(tumbangCanRot.X, tumbangCanRot.Y, tumbangCanRot.Z)
		end
	end

	if tumbangStage == "Aim" then
		tumbangAim01 = 0.5 + 0.5 * math.sin(tumbangClock * 2.8)
		if tumbangArrow then
			tumbangArrow.Transparency = 0
			local lateralZ = (tumbangAim01 - 0.5) * 16
			local origin = Vector3.new(geo.ThrowLineX + 2.5, 4.2, 0)
			local target = Vector3.new(geo.CanBasePos.X, 4.2, lateralZ)
			tumbangArrow.CFrame = CFrame.lookAt(origin, target)
		end
		hud:updateMinigameMeter({
			label = "AIM LEFT / RIGHT",
			value01 = tumbangAim01,
			showNeedle = true,
			sweetSpotStart = 0.42,
			sweetSpotEnd = 0.58,
			scoreText = "Streak: " .. tostring(tumbangStreak),
			actionText = "LOCK AIM! [SPACE]",
		})
	elseif tumbangStage == "Power" then
		tumbangPower01 = 0.5 - 0.5 * math.cos(tumbangClock * 3.8)
		hud:updateMinigameMeter({
			label = "THROW POWER",
			value01 = tumbangPower01,
			showNeedle = true,
			sweetSpotStart = 0.44,
			sweetSpotEnd = 0.72,
			scoreText = "Streak: " .. tostring(tumbangStreak),
			actionText = "THROW TSINELAS! [SPACE]",
		})
	elseif tumbangStage == "Flying" then
		tumbangFlightT += dt * 1.9
		local t = math.clamp(tumbangFlightT, 0, 1)
		local arcY = math.sin(t * math.pi) * 6.5
		local pos = tumbangStartPos:Lerp(tumbangEndPos, t) + Vector3.new(0, arcY, 0)
		if tumbangSlipper then
			tumbangSlipper.CFrame = CFrame.new(pos) * CFrame.Angles(0, tumbangFlightT * 14, 0)
		end

		if tumbangFlightT >= 1 then
			tumbangStage = "Resetting"
			local canCenter = geo.CanBasePos + Vector3.new(0, 1.5, 0)
			local dx = tumbangEndPos.X - canCenter.X
			local dz = tumbangEndPos.Z - canCenter.Z
			local hitDist = math.sqrt(dx * dx + dz * dz)

			if hitDist <= 4.4 then
				tumbangStreak += 1
				tumbangCanTumbling = true
				tumbangCanPos = canCenter
				tumbangCanVel = Vector3.new(22, 16, (tumbangAim01 - 0.5) * 14)
				tumbangCanRot = Vector3.zero
				spawnBurst(canCenter, 12, { GameConfig.Colors.SunYellow, GameConfig.Colors.SkyBlue, GameConfig.Colors.FiestaRed }, 18)

				local reward = GameConfig.Minigames.TumbangPreso.baseReward + (tumbangStreak - 1) * 5
				awardPlayerBarya("TumbangPreso", reward, "CAN HIT! x" .. tostring(tumbangStreak))
			else
				tumbangStreak = 0
				hud:showToast("MISSED THE CAN! TRY AGAIN!", GameConfig.Colors.FiestaRed)
			end

			task.delay(1.0, function()
				if activeGame == "TumbangPreso" then
					if tumbangSlipper then
						tumbangSlipper:Destroy()
						tumbangSlipper = nil
					end
					resetTinCanTransform()
					tumbangStage = "Aim"
					tumbangClock = 0
				end
			end)
		end
	end

	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		local camCF = CFrame.lookAt(Vector3.new(geo.ThrowLineX - 11, 11, 10), geo.CanBasePos + Vector3.new(-3, 3.5, 0))
		camera.CFrame = camera.CFrame:Lerp(camCF, math.clamp(dt * 8, 0, 1))
	end
end

local function stepLuksongTinik(dt: number, hrp: BasePart, camera: Camera?)
	local geo = GameConfig.ZoneGeometry.LuksongTinik
	local barHeight = geo.BaseBarHeight + (luksongRound - 1) * geo.BarRisePerRound

	if not luksongPaused then
		local runSpeed = 16 + math.min(luksongRound * 1.4, 10)
		local prevX = luksongX
		luksongX -= runSpeed * dt

		if luksongJumped then
			luksongVy -= 52 * dt
			luksongY += luksongVy * dt
			if luksongY <= 0 then
				luksongY = 0
				luksongVy = 0
			end
		end

		-- Check crossing the hurdle bar at geo.BarX
		if prevX > geo.BarX and luksongX <= geo.BarX then
			if luksongY >= barHeight - 0.65 then
				luksongClearedThisRun = true
				local bar = getWorldBoothPart("LuksongTinik", "JumpBar")
				if bar then
					bar.Color = GameConfig.Colors.SunYellow
				end
				spawnBurst(Vector3.new(geo.BarX, GameConfig.Plaza.FloorTopY + barHeight, 0), 10, {
					GameConfig.Colors.LeafGreen,
					GameConfig.Colors.SunYellow,
				}, 16)
				local reward = GameConfig.Minigames.LuksongTinik.baseReward + luksongRound * 10
				awardPlayerBarya("LuksongTinik", reward, "ROUND " .. tostring(luksongRound) .. " CLEARED!")
			else
				luksongPaused = true
				luksongRound = 1
				hud:showToast("CLIPPED THE BAR! TRY AGAIN!", GameConfig.Colors.FiestaRed)
				task.delay(1.0, function()
					if activeGame == "LuksongTinik" then
						luksongX = geo.LaneStartX
						luksongY = 0
						luksongVy = 0
						luksongJumped = false
						luksongClearedThisRun = false
						luksongPaused = false
						updateLuksongBarHeight()
					end
				end)
			end
		end

		-- End of lane -> advance to next taller round!
		if luksongX <= geo.LaneEndX and not luksongPaused then
			luksongPaused = true
			if luksongClearedThisRun then
				luksongRound += 1
			end
			task.delay(0.45, function()
				if activeGame == "LuksongTinik" then
					luksongX = geo.LaneStartX
					luksongY = 0
					luksongVy = 0
					luksongJumped = false
					luksongClearedThisRun = false
					luksongPaused = false
					updateLuksongBarHeight()
				end
			end)
		end
	end

	local pos = Vector3.new(luksongX, GameConfig.Plaza.FloorTopY + 3.0 + luksongY, geo.LaneZ)
	hrp.CFrame = CFrame.lookAt(pos, Vector3.new(geo.LaneEndX - 10, pos.Y, geo.LaneZ))

	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		local camCF = CFrame.lookAt(Vector3.new(geo.BarX + 4, 11 + barHeight * 0.4, 24), Vector3.new(geo.BarX, 5 + barHeight * 0.4, 0))
		camera.CFrame = camera.CFrame:Lerp(camCF, math.clamp(dt * 8, 0, 1))
	end

	local progress = math.clamp((geo.LaneStartX - luksongX) / (geo.LaneStartX - geo.LaneEndX), 0, 1)
	hud:updateMinigameMeter({
		label = string.format("ROUND %d  •  BAR %.1fm", luksongRound, barHeight),
		value01 = progress,
		showNeedle = true,
		sweetSpotStart = 0.25,
		sweetSpotEnd = 0.46,
		scoreText = "Round: " .. tostring(luksongRound),
		actionText = if luksongJumped then "AIRBORNE!" else "JUMP! [SPACE]",
	})
end

local function stepHampasPalayok(dt: number, camera: Camera?)
	local geo = GameConfig.ZoneGeometry.HampasPalayok
	palayokClock += dt
	if palayokCooldown > 0 then
		palayokCooldown = math.max(0, palayokCooldown - dt)
	end
	if palayokSwingAnim > 0 then
		palayokSwingAnim = math.max(0, palayokSwingAnim - dt * 3.5)
	end

	local swingSpeed = 2.4 + math.min(palayokStreak * 0.35, 2.2)
	palayokAngle = math.sin(palayokClock * swingSpeed) * 0.72
	local potVisible = palayokCooldown <= 0.05
	updatePalayokVisual(palayokAngle, potVisible)

	if palayokStick then
		local swingYaw = -0.9 + (1 - palayokSwingAnim) * 1.8
		local base = geo.PlayerPos + Vector3.new(0, 1.5, 1.2)
		palayokStick.CFrame = CFrame.new(base) * CFrame.Angles(0, swingYaw, 0) * CFrame.new(0, 0, 3.6)
	end

	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		local camCF = CFrame.lookAt(geo.ArchCenterPos + Vector3.new(0, 12, -22), geo.ArchCenterPos + Vector3.new(0, 8, 0))
		camera.CFrame = camera.CFrame:Lerp(camCF, math.clamp(dt * 8, 0, 1))
	end

	local needle01 = 0.5 + (palayokAngle / 0.72) * 0.5
	hud:updateMinigameMeter({
		label = "SWING ON THE STAR!",
		value01 = needle01,
		showNeedle = true,
		sweetSpotStart = 0.36,
		sweetSpotEnd = 0.64,
		scoreText = "Streak: " .. tostring(palayokStreak),
		actionText = if palayokCooldown > 0 then "NEW POT..." else "SWING! [SPACE]",
	})
end

-- ============================================================================
-- PLAZA PAD DETECTION
-- ============================================================================
local function checkPlazaPads()
	if activeGame then
		return
	end
	local _, _, hrp = getCharParts()
	if not hrp then
		return
	end

	local now = os.clock()
	local pos = hrp.Position

	-- Check Sari-Sari Store Pad
	local shopPos = GameConfig.Plaza.ShopPadPos
	local sdx = pos.X - shopPos.X
	local sdz = pos.Z - shopPos.Z
	if (sdx * sdx + sdz * sdz) <= 22 and math.abs(pos.Y - shopPos.Y) < 6 then
		if now > shopPadCooldown then
			shopPadCooldown = now + 2.5
			hud:setShopOpen(true)
		end
	end

	-- Check 4 Minigame Entry Pads
	local closestNearby: MinigameId? = nil
	for _, id in ipairs(GameConfig.MinigameOrder) do
		local def = GameConfig.Minigames[id]
		local dx = pos.X - def.entryPadPos.X
		local dz = pos.Z - def.entryPadPos.Z
		local distSq = dx * dx + dz * dz

		if distSq <= 24 and math.abs(pos.Y - def.entryPadPos.Y) < 6 and now >= padLockUntil then
			enterMinigame(id)
			return
		elseif distSq <= 140 then
			closestNearby = id
		end
	end

	nearbyGame = closestNearby
	if closestNearby then
		local def = GameConfig.Minigames[closestNearby]
		hud:setPlazaPrompt(nil, "PLAY " .. def.title .. "!")
	else
		hud:setPlazaPrompt("Walk onto a glowing Fiesta Pad to play!", nil)
	end
end

-- ============================================================================
-- WIRING: REMOTES, HUD, INPUT, RENDER LOOP
-- ============================================================================
SyncData.OnClientEvent:Connect(function(data: unknown)
	if typeof(data) ~= "table" then
		return
	end
	local payload = data :: { barya: number?, owned: { [string]: boolean }?, equipped: { [string]: boolean }? }
	if typeof(payload.barya) == "number" then
		shopState.barya = payload.barya
	end
	if typeof(payload.owned) == "table" then
		shopState.owned = payload.owned
	end
	if typeof(payload.equipped) == "table" then
		shopState.equipped = payload.equipped
	end
	hud:updateShopState(shopState)
end)

hud:onActionPressed(handleMinigameAction)
hud:onExitPressed(exitMinigame)
hud:onQuickPlayPressed(function()
	if nearbyGame and not activeGame then
		enterMinigame(nearbyGame)
	end
end)

hud:onShopItemClicked(function(itemId: ShopItemId)
	local result = BuyItem:InvokeServer(itemId)
	if typeof(result) == "table" then
		local res = result :: {
			ok: boolean?,
			message: string?,
			barya: number?,
			owned: { [string]: boolean }?,
			equipped: { [string]: boolean }?,
		}
		if typeof(res.barya) == "number" then
			shopState.barya = res.barya
		end
		if typeof(res.owned) == "table" then
			shopState.owned = res.owned
		end
		if typeof(res.equipped) == "table" then
			shopState.equipped = res.equipped
		end
		hud:updateShopState(shopState)
		if typeof(res.message) == "string" then
			hud:showToast(
				res.message,
				if res.ok then GameConfig.Colors.LeafGreen else GameConfig.Colors.FiestaRed
			)
		end
	end
end)

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end

	if activeGame then
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return then
			handleMinigameAction()
		elseif input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
			exitMinigame()
		end
	else
		if input.KeyCode == Enum.KeyCode.E and nearbyGame then
			enterMinigame(nearbyGame)
		elseif input.KeyCode == Enum.KeyCode.B then
			hud:setShopOpen(not hud:isShopOpen())
		end
	end
end)

RunService.RenderStepped:Connect(function(dt: number)
	local clampedDt = math.min(dt, 0.05)
	if not activeGame then
		checkPlazaPads()
		return
	end

	local _, _, hrp = getCharParts()
	if not hrp then
		exitMinigame()
		return
	end

	local camera = Workspace.CurrentCamera
	if activeGame == "PaloSebo" then
		stepPaloSebo(clampedDt, hrp, camera)
	elseif activeGame == "TumbangPreso" then
		stepTumbangPreso(clampedDt, camera)
	elseif activeGame == "LuksongTinik" then
		stepLuksongTinik(clampedDt, hrp, camera)
	elseif activeGame == "HampasPalayok" then
		stepHampasPalayok(clampedDt, camera)
	end
end)
