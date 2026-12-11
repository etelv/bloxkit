-- Device check helper: puts the shop in its open state (its panel and backdrop shown, touch controls hidden, as
-- Ui.modal does), so tools/checks/ui.client.luau measures it on each device. A check gets its own copy of the
-- game's modules, so it sets the state directly rather than calling Shop.toggle.
--   npm run device -- iPhone iPad --client games/tower/tests/ui/shop-open.client.luau
local playerGui = game:GetService("Players").LocalPlayer.PlayerGui
playerGui:WaitForChild("Shop").Enabled = true
playerGui:WaitForChild("ShopBackdrop").Enabled = true
game:GetService("GuiService").TouchControlsEnabled = false
task.wait(0.5)
return "PASS shop open"
