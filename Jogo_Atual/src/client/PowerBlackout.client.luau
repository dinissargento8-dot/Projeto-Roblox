--!strict
-- ============================================================================
-- PowerBlackout.client.luau (StarterPlayerScripts.Client)
-- Overlay e Temporizador de Apagão otimizado por segundo inteiro e dt
-- ============================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared", 15)
local Localization = require(Shared:WaitForChild("Localization")) :: any

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local oldGui = playerGui:FindFirstChild("PowerBlackoutGui")
if oldGui then
	oldGui:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "PowerBlackoutGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 80
gui.Parent = playerGui

local dim = Instance.new("Frame")
dim.Size = UDim2.fromScale(1, 1)
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 1
dim.BorderSizePixel = 0
dim.Interactable = false
dim.Parent = gui

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0.14, 0)
panel.Size = UDim2.new(0.86, 0, 0, 82)
panel.BackgroundColor3 = Color3.fromRGB(34, 8, 10)
panel.BackgroundTransparency = 0.1
panel.Visible = false
panel.Interactable = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(235, 60, 60)
stroke.Thickness = 2
stroke.Parent = panel

local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(460, 82)
limit.Parent = panel

local function newLabel(y: number, h: number, size: number, font: Enum.Font, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.new(0, 10, 0, y)
	l.Size = UDim2.new(1, -20, 0, h)
	l.Font = font
	l.TextSize = size
	l.TextColor3 = color
	l.TextWrapped = true
	l.Parent = panel
	return l
end

local title = newLabel(6, 24, 20, Enum.Font.GothamBlack, Color3.fromRGB(255, 110, 100))
local hint = newLabel(30, 30, 12, Enum.Font.Gotham, Color3.fromRGB(235, 225, 225))
local timer = newLabel(60, 18, 13, Enum.Font.GothamBold, Color3.fromRGB(255, 205, 90))

local function getLang(): string
	return (player:GetAttribute("Lang") :: string?) or "PT"
end

local function tr(key: string, ...: any): string
	return Localization.get(getLang(), key, ...)
end

local lastShownSecond = -1
local lastShownLang = ""
local flickerAcc = 0

local function refresh()
	local down = Workspace:GetAttribute("PowerDown") == true
	panel.Visible = down
	lastShownSecond = -1
	flickerAcc = 0
	if not down then
		stroke.Transparency = 0
	end
	TweenService:Create(dim, TweenInfo.new(0.6), { BackgroundTransparency = down and 0.5 or 1 }):Play()
end

Workspace:GetAttributeChangedSignal("PowerDown"):Connect(refresh)
refresh()

RunService.Heartbeat:Connect(function(dt: number)
	if Workspace:GetAttribute("PowerDown") ~= true then
		return
	end

	local remaining = math.max(0, math.ceil(((Workspace:GetAttribute("PowerBreachAt") :: number?) or 0) - Workspace:GetServerTimeNow()))
	local lang = getLang()

	if remaining ~= lastShownSecond or lang ~= lastShownLang then
		lastShownSecond = remaining
		lastShownLang = lang
		title.Text = tr("BLACKOUT_TITLE")
		hint.Text = tr("BLACKOUT_HINT")
		timer.Text = tr("BLACKOUT_TIMER", remaining)
	end

	flickerAcc += dt
	if flickerAcc >= 0.12 then
		flickerAcc = 0
		stroke.Transparency = (remaining <= 10 and math.floor(os.clock() * 4) % 2 == 0) and 0.7 or 0
		if math.random() < 0.25 then
			dim.BackgroundTransparency = 0.5 + math.random() * 0.15
		end
	end
end)
