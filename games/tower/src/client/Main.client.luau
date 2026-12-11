-- Blox Tower's client: moving parts, the HUD and the shop.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Motion = require(ReplicatedStorage.KitClient.Motion)
local Hud = require(script.Parent.Hud)

Motion.start()
Hud.start()
