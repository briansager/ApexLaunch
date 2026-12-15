--!strict
--[=[
	FlightController.client.luau
	3D Character Flight Controller for "LIPAD NA!":
	- Drives the player's actual 3D Character (HumanoidRootPart) along the 3D launch ramp and sky corridor
	- Attaches a procedural 3D Kwitis Booster + Saranggola Glider rig with a glowing Trail
	- Tracks the flying avatar with a smooth 3D camera + speed-scaled FieldOfView
	- Handles 3D Upgrade Pads and Launch Pad in the fiesta plaza, plus Barya economy & target/barrier visuals
]=]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

-- Single-execution guard
local localPlayer = Players.LocalPlayer
if not localPlayer then
	return
end

-- Shared modules (direct ReplicatedStorage lookup)
local UpgradeConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("UpgradeConfig"))
local FlightSim = require(ReplicatedStorage:WaitForChild("Physics"):WaitForChild("FlightSim"))

-- Client UI module
local FlightHUD = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("FlightHUD"))

type GamePhase = FlightHUD.GamePhase
type AimStage = FlightHUD.AimStage
type UpgradeCategory = UpgradeConfig.UpgradeCategory
type LoadoutLevels = UpgradeConfig.LoadoutLevels
type FlightState = FlightSim.FlightState
type FlightInput = FlightSim.FlightInput

-- Fixed physics & gauge constants
local FIXED_DT = 1 / 120
local MAX_FRAME_DT = 0.05
local ANGLE_OSC_SPEED = 2.4
local POWER_OSC_SPEED = 3.5
local MIN_LAUNCH_POWER = 0.25
local MAX_LAUNCH_POWER = 1.00
local PAD_COOLDOWN = 0.9

local playerGui = localPlayer:WaitForChild("PlayerGui")
local existingHud = playerGui:FindFirstChild("ApexLaunchHUD")
if existingHud then
	existingHud:Destroy()
end
local hud = FlightHUD.new(playerGui)

-- Economy & loadout state
local barya = UpgradeConfig.StarterStats.startingBarya
local loadout: LoadoutLevels = {
	Ramp = UpgradeConfig.DefaultLoadout.Ramp,
	Booster = UpgradeConfig.DefaultLoadout.Booster,
	Glider = UpgradeConfig.DefaultLoadout.Glider,
	Payload = UpgradeConfig.DefaultLoadout.Payload,
}
local craftStats = UpgradeConfig.buildCraftStats(loadout)

-- Flight state machine
local phase: GamePhase = "Lobby"
local aimStage: AimStage = "Angle"
local aimClock = 0
local lockedAngleDeg = (craftStats.minLaunchAngleDeg + craftStats.maxLaunchAngleDeg) * 0.5
local currentAngleDeg = lockedAngleDeg
local currentPower01 = 1.0

local flightState: FlightState? = nil
local simAccumulator = 0
local hudThrusterHeld = false
local drawerOpen = false

-- 3D Rig references
type RigHandles = {
	model: Model,
	trail: Trail,
	flameLeft: Part,
	flameRight: Part,
	thrustLight: PointLight,
}
local activeRig: RigHandles? = nil
local padCooldowns: { [string]: number } = {}

local function getCharacterParts(): (Model?, Humanoid?, BasePart?)
	local character = localPlayer.Character
	if not character then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if humanoid and hrp and hrp:IsA("BasePart") then
		return character, humanoid, hrp
	end
	return character, humanoid, nil
end

local function weldPart(part0: BasePart, part1: BasePart, offset: CFrame)
	part1.CFrame = part0.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = part0
	weld.Part1 = part1
	weld.Parent = part1
end

local function makeRigPart(props: {
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?,
	parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.name
	p.Size = props.size
	p.Color = props.color
	p.Material = props.material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.Massless = true
	p.Anchored = false
	if props.shape then
		p.Shape = props.shape
	end
	p.Parent = props.parent
	return p
end

local function attachFlightRig(character: Model)
	local existing = character:FindFirstChild("LipadFlightRig")
	if existing then
		existing:Destroy()
	end

	local torsoInst = character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("HumanoidRootPart")
	if not torsoInst or not torsoInst:IsA("BasePart") then
		return
	end
	local torso: BasePart = torsoInst

	local rigModel = Instance.new("Model")
	rigModel.Name = "LipadFlightRig"
	rigModel.Parent = character

	-- Central backpack housing
	local pack = makeRigPart({
		name = "BoosterPack",
		size = Vector3.new(1.8, 2.0, 0.9),
		color = Color3.fromRGB(22, 28, 40),
		material = Enum.Material.Metal,
		parent = rigModel,
	})
	weldPart(torso, pack, CFrame.new(0, 0.1, 0.9))

	-- Twin Kwitis booster cylinders
	local leftTube = makeRigPart({
		name = "KwitisLeft",
		size = Vector3.new(2.2, 0.65, 0.65),
		color = Color3.fromRGB(225, 29, 72),
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		parent = rigModel,
	})
	weldPart(pack, leftTube, CFrame.new(-0.55, 0, 0.35) * CFrame.Angles(0, 0, math.pi / 2))

	local rightTube = makeRigPart({
		name = "KwitisRight",
		size = Vector3.new(2.2, 0.65, 0.65),
		color = Color3.fromRGB(225, 29, 72),
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
		parent = rigModel,
	})
	weldPart(pack, rightTube, CFrame.new(0.55, 0, 0.35) * CFrame.Angles(0, 0, math.pi / 2))

	-- Twin Saranggola / Anahaw glider wings
	local leftWing = makeRigPart({
		name = "SaranggolaLeft",
		size = Vector3.new(5.2, 0.18, 2.4),
		color = Color3.fromRGB(56, 189, 248),
		material = Enum.Material.Neon,
		parent = rigModel,
	})
	weldPart(pack, leftWing, CFrame.new(-3.1, 0.35, 0.2) * CFrame.Angles(0, 0.18, 0.12))

	local rightWing = makeRigPart({
		name = "SaranggolaRight",
		size = Vector3.new(5.2, 0.18, 2.4),
		color = Color3.fromRGB(56, 189, 248),
		material = Enum.Material.Neon,
		parent = rigModel,
	})
	weldPart(pack, rightWing, CFrame.new(3.1, 0.35, 0.2) * CFrame.Angles(0, -0.18, -0.12))

	-- Thruster neon flames (toggled during boost)
	local flameLeft = makeRigPart({
		name = "FlameLeft",
		size = Vector3.new(0.55, 2.2, 0.55),
		color = Color3.fromRGB(250, 204, 21),
		material = Enum.Material.Neon,
		parent = rigModel,
	})
	flameLeft.Transparency = 1
	weldPart(pack, flameLeft, CFrame.new(-0.55, -2.0, 0.35))

	local flameRight = makeRigPart({
		name = "FlameRight",
		size = Vector3.new(0.55, 2.2, 0.55),
		color = Color3.fromRGB(250, 204, 21),
		material = Enum.Material.Neon,
		parent = rigModel,
	})
	flameRight.Transparency = 1
	weldPart(pack, flameRight, CFrame.new(0.55, -2.0, 0.35))

	local thrustLight = Instance.new("PointLight")
	thrustLight.Color = Color3.fromRGB(255, 110, 40)
	thrustLight.Range = 22
	thrustLight.Brightness = 3.5
	thrustLight.Enabled = false
	thrustLight.Parent = pack

	-- Glowing flight Trail attached to booster nozzles
	local att0 = Instance.new("Attachment")
	att0.Position = Vector3.new(-0.65, -1.1, 0.35)
	att0.Parent = pack

	local att1 = Instance.new("Attachment")
	att1.Position = Vector3.new(0.65, -1.1, 0.35)
	att1.Parent = pack

	local trail = Instance.new("Trail")
	trail.Name = "KwitisTrail"
	trail.Attachment0 = att0
	trail.Attachment1 = att1
	trail.Lifetime = 0.65
	trail.MinLength = 0.1
	trail.LightEmission = 1
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 46, 92)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(250, 204, 21)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(56, 189, 248)),
	})
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Enabled = false
	trail.Parent = pack

	activeRig = {
		model = rigModel,
		trail = trail,
		flameLeft = flameLeft,
		flameRight = flameRight,
		thrustLight = thrustLight,
	}
end

local function setRigThrustVisuals(isThrusting: boolean, isAirborne: boolean)
	local rig = activeRig
	if not rig or not rig.model.Parent then
		return
	end
	rig.trail.Enabled = isThrusting or isAirborne
	rig.thrustLight.Enabled = isThrusting
	local flameTrans = if isThrusting then 0.05 else 1
	rig.flameLeft.Transparency = flameTrans
	rig.flameRight.Transparency = flameTrans
end

local function setWorldTargetVisible(targetId: string, visible: boolean)
	local world = Workspace:FindFirstChild("ApexLaunchWorld")
	if not world then
		return
	end
	local targetsFolder = world:FindFirstChild("Targets")
	if not targetsFolder then
		return
	end
	local part = targetsFolder:FindFirstChild(targetId)
	if part and part:IsA("BasePart") then
		part.Transparency = if visible then 0 else 1
		local halo = part:FindFirstChild("Halo")
		if halo and halo:IsA("BasePart") then
			halo.Transparency = if visible then 0.45 else 1
		end
	end
end

local function setWorldBarrierIntact(barrierId: string, intact: boolean)
	local world = Workspace:FindFirstChild("ApexLaunchWorld")
	if not world then
		return
	end
	local barriersFolder = world:FindFirstChild("Barriers")
	if not barriersFolder then
		return
	end
	local wall = barriersFolder:FindFirstChild(barrierId)
	if wall and wall:IsA("BasePart") then
		wall.Transparency = if intact then 0.42 else 0.94
	end
end

local function resetWorldVisuals()
	local entities = UpgradeConfig.getWorldEntities()
	for _, target in ipairs(entities.targets) do
		setWorldTargetVisible(target.id, true)
	end
	for _, barrier in ipairs(entities.barriers) do
		setWorldBarrierIntact(barrier.id, true)
	end
end

local function tryPurchaseUpgrade(category: UpgradeCategory)
	local currentLvl = loadout[category]
	local nextCost, nextName = UpgradeConfig.getNextUpgradeCost(category, currentLvl)
	if not nextCost or not nextName then
		hud:showToast(UpgradeConfig.CategoryMeta[category].shortName .. " ALREADY MAXED!", Color3.fromRGB(56, 189, 248))
		return
	end

	if barya < nextCost then
		hud:showToast(
			string.format("NEED ₱%d MORE BARYA FOR %s", nextCost - barya, string.upper(nextName)),
			Color3.fromRGB(225, 29, 72)
		)
		return
	end

	barya -= nextCost
	loadout[category] = currentLvl + 1
	craftStats = UpgradeConfig.buildCraftStats(loadout)
	hud:updateEconomy(barya, loadout)
	hud:showToast(
		string.format("UPGRADED %s -> %s!", UpgradeConfig.CategoryMeta[category].shortName, string.upper(nextName)),
		Color3.fromRGB(250, 204, 21)
	)
end

local function computeOscillating01(t: number, speed: number): number
	return 0.5 - 0.5 * math.cos(t * speed)
end

local function computeFlightCFrame(x: number, y: number, pitchRad: number): CFrame
	-- Face +X, pitch upward by pitchRad around world Z, then lean forward into gliding pose
	return CFrame.new(x, y + 3.2, UpgradeConfig.WorldLayout.flightZ)
		* CFrame.Angles(0, 0, pitchRad)
		* CFrame.Angles(0, -math.pi / 2, 0)
		* CFrame.Angles(-math.pi / 3, 0, 0)
end

local function enterLobby()
	phase = "Lobby"
	aimStage = "Angle"
	aimClock = 0
	flightState = nil
	simAccumulator = 0
	hudThrusterHeld = false
	craftStats = UpgradeConfig.buildCraftStats(loadout)

	resetWorldVisuals()
	setRigThrustVisuals(false, false)

	local _, humanoid, hrp = getCharacterParts()
	if humanoid and hrp then
		hrp.Anchored = false
		humanoid.PlatformStand = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(UpgradeConfig.WorldLayout.plazaSpawnPos) * CFrame.Angles(0, -math.pi / 2, 0)
	end

	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
	end

	hud:setPhase("Lobby")
	hud:updateEconomy(barya, loadout)
end

local function enterAiming()
	phase = "Aiming"
	aimStage = "Angle"
	aimClock = 0
	flightState = nil
	simAccumulator = 0
	hudThrusterHeld = false
	drawerOpen = false

	craftStats = UpgradeConfig.buildCraftStats(loadout)
	currentAngleDeg = craftStats.minLaunchAngleDeg
	currentPower01 = MIN_LAUNCH_POWER
	resetWorldVisuals()

	local character, humanoid, hrp = getCharacterParts()
	if character and not character:FindFirstChild("LipadFlightRig") then
		attachFlightRig(character)
	end
	if humanoid and hrp then
		humanoid.PlatformStand = true
		hrp.Anchored = true
		local lip = UpgradeConfig.WorldLayout.rampLipPos
		hrp.CFrame = computeFlightCFrame(lip.X, lip.Y, math.rad(currentAngleDeg))
	end
	setRigThrustVisuals(false, false)

	hud:setPhase("Aiming")
	hud:updateAim(currentAngleDeg, craftStats.minLaunchAngleDeg, craftStats.maxLaunchAngleDeg, currentPower01, "Angle")
end

local function launchCraft()
	phase = "Flying"
	simAccumulator = 0

	local lip = UpgradeConfig.WorldLayout.rampLipPos
	local simConfig: FlightSim.SimConfig = {
		stats = craftStats,
		launchPower = currentPower01,
		launchAngleDeg = lockedAngleDeg,
		startX = lip.X,
		startAltitude = lip.Y,
	}

	local initialState = FlightSim.newState(simConfig)
	flightState = initialState

	hud:setPhase("Flying")
	hud:updateFlight(initialState)
	hud:showToast("LIPAD NA!", Color3.fromRGB(250, 204, 21))
end

local function enterResults(finalState: FlightState)
	phase = "Results"
	hudThrusterHeld = false
	setRigThrustVisuals(false, false)

	barya += finalState.estimatedBarya
	hud:setPhase("Results")
	hud:updateEconomy(barya, loadout)
	hud:showResults(finalState, barya)
end

local function handlePrimaryAction()
	if phase == "Lobby" then
		enterAiming()
	elseif phase == "Aiming" then
		if aimStage == "Angle" then
			lockedAngleDeg = currentAngleDeg
			aimStage = "Power"
			aimClock = 0
			hud:updateAim(
				lockedAngleDeg,
				craftStats.minLaunchAngleDeg,
				craftStats.maxLaunchAngleDeg,
				currentPower01,
				"Power"
			)
		else
			launchCraft()
		end
	elseif phase == "Results" then
		enterLobby()
	end
end

local function sampleFlightInput(): FlightInput
	local pitchUp = UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up)
	local pitchDown = UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down)

	local pitchInput = 0
	if pitchUp then
		pitchInput += 1
	end
	if pitchDown then
		pitchInput -= 1
	end

	local thrusterActive = hudThrusterHeld or UserInputService:IsKeyDown(Enum.KeyCode.Space)
	return {
		pitchInput = pitchInput,
		thrusterActive = thrusterActive,
	}
end

local function checkPlazaPads()
	if phase ~= "Lobby" then
		return
	end
	local _, _, hrp = getCharacterParts()
	if not hrp then
		return
	end

	local pos = hrp.Position
	local now = os.clock()

	-- Check 4 glowing Upgrade Pads
	local categories: { UpgradeCategory } = { "Ramp", "Booster", "Glider", "Payload" }
	for _, category in ipairs(categories) do
		local padPos = UpgradeConfig.WorldLayout.upgradePadPositions[category]
		local dx = pos.X - padPos.X
		local dz = pos.Z - padPos.Z
		if (dx * dx + dz * dz) <= 25 and math.abs(pos.Y - padPos.Y) < 6 then
			local lastTrigger = padCooldowns[category] or 0
			if now - lastTrigger >= PAD_COOLDOWN then
				padCooldowns[category] = now
				tryPurchaseUpgrade(category)
			end
		end
	end

	-- Check Launch Pad
	local launchPos = UpgradeConfig.WorldLayout.launchPadPos
	local ldx = pos.X - launchPos.X
	local ldz = pos.Z - launchPos.Z
	if (ldx * ldx + ldz * ldz) <= 30 and math.abs(pos.Y - launchPos.Y) < 6 then
		local lastLaunch = padCooldowns["LaunchPad"] or 0
		if now - lastLaunch >= 1.5 then
			padCooldowns["LaunchPad"] = now
			enterAiming()
		end
	end
end

-- Character lifecycle: attach 3D booster/glider rig on spawn
local function onCharacterAdded(character: Model)
	character:WaitForChild("HumanoidRootPart")
	task.defer(function()
		attachFlightRig(character)
		if phase == "Lobby" then
			local _, _, hrp = getCharacterParts()
			if hrp then
				hrp.CFrame = CFrame.new(UpgradeConfig.WorldLayout.plazaSpawnPos) * CFrame.Angles(0, -math.pi / 2, 0)
			end
		end
	end)
end

if localPlayer.Character then
	onCharacterAdded(localPlayer.Character)
end
localPlayer.CharacterAdded:Connect(onCharacterAdded)

-- Wire HUD callbacks
hud:onPrimaryAction(handlePrimaryAction)
hud:onRetry(enterLobby)
hud:onThrusterHoldChanged(function(isHeld: boolean)
	hudThrusterHeld = isHeld
end)
hud:onUpgradeRequested(tryPurchaseUpgrade)

-- Wire keyboard shortcuts
UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end

	if input.KeyCode == Enum.KeyCode.E and phase == "Lobby" then
		enterAiming()
	elseif input.KeyCode == Enum.KeyCode.U and phase == "Lobby" then
		drawerOpen = not drawerOpen
		hud:setDrawerOpen(drawerOpen)
	elseif input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return then
		if phase == "Aiming" or phase == "Results" then
			handlePrimaryAction()
		end
	elseif input.KeyCode == Enum.KeyCode.R then
		if phase == "Flying" or phase == "Results" or phase == "Aiming" then
			enterLobby()
		end
	end
end)

-- Main 3D render & fixed-substep simulation loop
RunService.RenderStepped:Connect(function(dt: number)
	local clampedDt = math.min(dt, MAX_FRAME_DT)
	local camera = Workspace.CurrentCamera

	if phase == "Lobby" then
		checkPlazaPads()
	elseif phase == "Aiming" then
		aimClock += clampedDt
		local displayAngleDeg = lockedAngleDeg
		if aimStage == "Angle" then
			local t = computeOscillating01(aimClock, ANGLE_OSC_SPEED)
			currentAngleDeg = craftStats.minLaunchAngleDeg
				+ (craftStats.maxLaunchAngleDeg - craftStats.minLaunchAngleDeg) * t
			displayAngleDeg = currentAngleDeg
			hud:updateAim(
				currentAngleDeg,
				craftStats.minLaunchAngleDeg,
				craftStats.maxLaunchAngleDeg,
				currentPower01,
				"Angle"
			)
		else
			local t = computeOscillating01(aimClock, POWER_OSC_SPEED)
			currentPower01 = MIN_LAUNCH_POWER + (MAX_LAUNCH_POWER - MIN_LAUNCH_POWER) * t
			hud:updateAim(
				lockedAngleDeg,
				craftStats.minLaunchAngleDeg,
				craftStats.maxLaunchAngleDeg,
				currentPower01,
				"Power"
			)
		end

		local _, _, hrp = getCharacterParts()
		local lip = UpgradeConfig.WorldLayout.rampLipPos
		if hrp then
			hrp.CFrame = computeFlightCFrame(lip.X, lip.Y, math.rad(displayAngleDeg))
		end

		if camera then
			camera.CameraType = Enum.CameraType.Scriptable
			local targetCamCF = CFrame.lookAt(lip + Vector3.new(-28, 12, 34), lip + Vector3.new(12, 4, 0))
			camera.CFrame = camera.CFrame:Lerp(targetCamCF, math.clamp(clampedDt * 8, 0, 1))
			camera.FieldOfView = 72
		end
	elseif phase == "Flying" then
		local state = flightState
		if not state then
			return
		end

		local input = sampleFlightInput()
		simAccumulator += clampedDt
		while simAccumulator >= FIXED_DT and not state.hasLanded do
			state = FlightSim.step(state, input, FIXED_DT)
			simAccumulator -= FIXED_DT
		end
		flightState = state

		-- Process 3D target/barrier events
		local events = FlightSim.drainEvents(state)
		for _, ev in ipairs(events) do
			if ev.kind == "TargetHit" then
				setWorldTargetVisible(ev.id, false)
				hud:showToast(string.format("%s  +₱%d", ev.label, ev.baryaDelta), Color3.fromRGB(250, 204, 21))
			elseif ev.kind == "BarrierBroken" then
				setWorldBarrierIntact(ev.id, false)
				hud:showToast(string.format("%s  +₱%d", ev.label, ev.baryaDelta), Color3.fromRGB(56, 189, 248))
			elseif ev.kind == "BarrierBlocked" then
				hud:showToast(ev.label, Color3.fromRGB(225, 29, 72))
			end
		end

		-- Drive 3D Character HumanoidRootPart
		local _, _, hrp = getCharacterParts()
		if hrp then
			hrp.CFrame = computeFlightCFrame(state.x, state.y, state.pitchRad)
		end
		setRigThrustVisuals(state.thrusterFiring, state.isAirborne)

		-- Smooth 3D side/chase camera with dynamic speed-based FOV
		if camera then
			camera.CameraType = Enum.CameraType.Scriptable
			local craftPos = Vector3.new(state.x, state.y + 3.2, UpgradeConfig.WorldLayout.flightZ)
			local distPullback = math.clamp(state.speed * 0.09, 0, 22)
			local camPos = craftPos + Vector3.new(-26 - distPullback, 9 + distPullback * 0.15, 36 + distPullback * 0.6)
			local lookAtPos = craftPos + Vector3.new(18 + state.vx * 0.06, 2 + state.vy * 0.04, 0)
			camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camPos, lookAtPos), math.clamp(clampedDt * 9, 0, 1))

			local targetFov = math.clamp(70 + (state.speed * 0.14) + (if state.thrusterFiring then 6 else 0), 70, 104)
			camera.FieldOfView += (targetFov - camera.FieldOfView) * math.clamp(clampedDt * 6, 0, 1)
		end

		hud:updateFlight(state)

		if state.hasLanded then
			enterResults(state)
		end
	end
end)

-- Initialize in Lobby
enterLobby()
