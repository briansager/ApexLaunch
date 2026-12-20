--!strict
--[=[
	FiestaClientInit.client.luau
	Single unambiguous client entrypoint under StarterPlayerScripts.
	Guards against duplicate execution using both ancestry and a LocalPlayer attribute
	before invoking FiestaController.start().
]=]

local Players = game:GetService("Players")

local localPlayer = Players.LocalPlayer
if not localPlayer or not script:IsDescendantOf(localPlayer) then
	return
end

if localPlayer:GetAttribute("FiestaClientBootInitialized") then
	return
end
localPlayer:SetAttribute("FiestaClientBootInitialized", true)

local FiestaController = require(script.Parent:WaitForChild("Controllers"):WaitForChild("FiestaController"))
FiestaController.start()
