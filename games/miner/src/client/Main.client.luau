-- Blox Miner's client: client-side motion, the HUD (with the upgrades panel and the world prompts) and mining.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Motion = require(ReplicatedStorage.KitClient.Motion)
local Hud = require(script.Parent.Hud)
local Mining = require(script.Parent.Mining)

Motion.start()
Hud.start()
Mining.start()
