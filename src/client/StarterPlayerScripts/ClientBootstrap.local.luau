--!strict
--[=[
	ClientBootstrap.local.luau
	True LocalScript entrypoint in StarterPlayerScripts for the Barangay Fiesta Hub.
	Guards with script:IsDescendantOf(Players.LocalPlayer) and starts FiestaController once cleanly.
]=]

local Players = game:GetService("Players")

local localPlayer = Players.LocalPlayer
if not localPlayer or not script:IsDescendantOf(localPlayer) then
	return
end

local FiestaController = require(script.Parent:WaitForChild("Controllers"):WaitForChild("FiestaController"))
FiestaController.start()
