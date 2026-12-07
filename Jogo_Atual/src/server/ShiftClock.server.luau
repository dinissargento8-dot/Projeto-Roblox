--!strict
-- ============================================================================
-- ShiftClock.server.luau (ServerScriptService.Server)
-- Relógio digital da guarita (00:00 — 06:00) reactivo a ShiftProgress
-- Corrigido: SV-N11 (substitui polling contínuo 10Hz por evento reactivo)
-- ============================================================================

local Workspace = game:GetService("Workspace")

local room = Workspace:WaitForChild("SalaSegurança", 30)
local board = room and room:WaitForChild("RelogioParede", 15)
local gui = board and board:WaitForChild("SurfaceGui", 15)
local label = gui and gui:FindFirstChildOfClass("TextLabel")
if not label then return end

local SHIFT_MINUTES = 360
local shown = 0
local animating = false

local function render(mins: number, done: boolean)
	local total = math.floor(mins + 0.5)
	label.Text = string.format("%02d:%02d", math.floor(total / 60), total % 60)
	label.TextColor3 = done and Color3.fromRGB(255, 205, 90) or Color3.fromRGB(255, 95, 75)
end

local function updateClockToTarget()
	if animating or not label.Parent then return end
	animating = true

	task.spawn(function()
		while label.Parent do
			local progress = math.clamp((Workspace:GetAttribute("ShiftProgress") :: number?) or 0, 0, 1)
			local target = progress * SHIFT_MINUTES

			if target <= shown then
				shown = target
				render(shown, progress >= 1)
				break
			else
				shown += math.min(target - shown, math.max(0.6, (target - shown) * 0.08))
				render(shown, progress >= 1 and shown >= SHIFT_MINUTES - 0.5)
				if math.abs(target - shown) < 0.05 then
					shown = target
					render(shown, progress >= 1)
					break
				end
			end
			task.wait(0.1)
		end
		animating = false
	end)
end

render(0, false)
updateClockToTarget()

local attrConn: RBXScriptConnection? = nil
attrConn = Workspace:GetAttributeChangedSignal("ShiftProgress"):Connect(updateClockToTarget)

label.AncestryChanged:Connect(function(_, parent)
	if parent == nil and attrConn then
		attrConn:Disconnect()
		attrConn = nil
	end
end)
