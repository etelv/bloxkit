-- Robux purchases of developer products, granted exactly once. Register what each product gives:
--   Receipts.handle(productId, function(player, receipt) ... return true end)
-- then Receipts.start() once. Roblox calls ProcessReceipt until it hears PurchaseGranted, possibly more than once
-- for the same purchase, even on another server. So a purchase is granted only when the player is here and their
-- data is loaded; its PurchaseId is recorded in their data (the last 100, under `receipts`) and saved before
-- PurchaseGranted is returned. Anything uncertain returns NotProcessedYet, and Roblox asks again later. In Studio
-- without DataStore access (Data.offline()) there's nothing to save to, so a test purchase is granted unsaved.
--
-- Checks: in Studio, Receipts.start() also puts ServerStorage.KitHooks.ProcessReceipt there, a BindableFunction
-- that hands a receipt to the live Receipts.process and returns the decision's name ("PurchaseGranted").
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Receipts = {}

local KEEP = 100
local handlers: { [number]: (Player, { [string]: any }) -> boolean } = {}
local config = {
	data = require(ServerScriptService.KitServer.Data) :: any,
	findPlayer = function(userId: number): Player?
		return Players:GetPlayerByUserId(userId)
	end,
}

-- Receipts.configure({ data = <a Data module>, findPlayer = fn }): for tests.
function Receipts.configure(options: { [string]: any })
	for k, v in options do
		config[k] = v
	end
end

-- What a product gives. `grant` returns true once it has given it (false or an error: not given, ask again).
function Receipts.handle(productId: number, grant: (Player, { [string]: any }) -> boolean)
	handlers[productId] = grant
end

-- The ProcessReceipt callback (Receipts.start installs it).
function Receipts.process(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local Data = config.data
	local player = config.findPlayer(receipt.PlayerId)
	local data = player and Data.get(player)
	if not player or not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if table.find(data.receipts or {}, receipt.PurchaseId) then
		-- Granted before (maybe the save or the reply didn't get through): make sure it's saved, then confirm.
		return if Data.save(player) or Data.offline()
			then Enum.ProductPurchaseDecision.PurchaseGranted
			else Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local grant = handlers[receipt.ProductId]
	if not grant then
		warn(("[Receipts] no handler for product %s"):format(tostring(receipt.ProductId)))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, granted = pcall(grant, player, receipt)
	if not ok then
		warn(
			("[Receipts] product %s failed for %s: %s"):format(
				tostring(receipt.ProductId),
				player.Name,
				tostring(granted)
			)
		)
	end
	if not ok or granted ~= true then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Data.update(player, function(d)
		d.receipts = d.receipts or {}
		table.insert(d.receipts, receipt.PurchaseId)
		while #d.receipts > KEEP do
			table.remove(d.receipts, 1)
		end
	end)
	if not Data.save(player) and not Data.offline() then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Receipts.start()
	MarketplaceService.ProcessReceipt = Receipts.process
	if RunService:IsStudio() then
		local hooks = ServerStorage:FindFirstChild("KitHooks") or Instance.new("Folder")
		hooks.Name = "KitHooks"
		hooks.Parent = ServerStorage
		local hook = hooks:FindFirstChild("ProcessReceipt") or Instance.new("BindableFunction")
		hook.Name = "ProcessReceipt"
		(hook :: BindableFunction).OnInvoke = function(receipt)
			return Receipts.process(receipt).Name
		end
		hook.Parent = hooks
	end
end

return Receipts
