-- Blox Miner's client: client-side motion, the HUD (with the upgrades panel and the world prompts), mining and
-- the first-minute guide.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Motion = require(ReplicatedStorage.KitClient.Motion)
local Hud = require(script.Parent.Hud)
local Mining = require(script.Parent.Mining)
local Onboarding = require(script.Parent.Onboarding)

Motion.start()
Hud.start()
Mining.start()
Onboarding.start()
