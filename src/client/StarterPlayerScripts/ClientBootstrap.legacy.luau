--!strict
--[=[
	ClientBootstrap.client.luau
	Lightweight single-execution client entrypoint for the Barangay Fiesta Hub.
	Guards against duplicate Client RunContext execution inside StarterPlayerScripts
	by only starting when running inside Players.LocalPlayer.
]=]

local Players = game:GetService("Players")

local localPlayer = Players.LocalPlayer
if not localPlayer or not script:IsDescendantOf(localPlayer) then
	return
end

local FiestaController = require(script.Parent:WaitForChild("Controllers"):WaitForChild("FiestaController"))
FiestaController.start()
