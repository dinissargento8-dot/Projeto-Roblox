--!strict
-- ============================================================================
-- ShiftCelebration.client.luau (StarterPlayerScripts.Client)
-- Celebração de Fim de Turno (Fanfarra respeitando Mute + Confetti)
-- ============================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared", 15)
local Localization = require(Shared:WaitForChild("Localization")) :: any

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
local evtShiftSummary = Remotes:WaitForChild("ShiftSummary", 15) :: RemoteEvent

local COLORS = {
	Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 205, 70), Color3.fromRGB(90, 220, 130),
	Color3.fromRGB(90, 170, 255), Color3.fromRGB(220, 120, 255), Color3.fromRGB(255, 150, 60),
}

local function isMuted(): boolean
	return player:GetAttribute("Muted") == true
end

local function play(id: string, speed: number, volume: number, delay: number)
	if isMuted() then
		return
	end
	task.delay(delay, function()
		if isMuted() then
			return
		end
		local s = Instance.new("Sound")
		s.SoundId = id
		s.PlaybackSpeed = speed
		s.Volume = volume
		s.Parent = SoundService
		pcall(function()
			s:Play()
		end)
		Debris:AddItem(s, 4)
	end)
end

local function fanfare()
	if isMuted() then
		return
	end
	play("rbxasset://sounds/victory.wav", 1, 0.55, 0)
	local arpeggio = { 1.0, 1.26, 1.5, 2.0, 1.5, 2.0, 2.52 }
	local times = { 0.0, 0.12, 0.24, 0.36, 0.62, 0.74, 0.86 }
	for i, speed in arpeggio do
		play("rbxasset://sounds/electronicpingshort.wav", speed, 0.32, times[i])
	end
	for _, t in { 0.0, 0.35, 0.95, 1.3 } do
		play("rbxasset://sounds/snap.mp3", 1.2, 0.5, t)
	end
end

local function confetti()
	local gui = Instance.new("ScreenGui")
	gui.Name = "ConfettiGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 90
	gui.Parent = playerGui

	local banner = Instance.new("TextLabel")
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.2)
	banner.Size = UDim2.new(0.9, 0, 0, 56)
	banner.BackgroundTransparency = 1
	banner.Font = Enum.Font.GothamBlack
	banner.TextScaled = true
	banner.TextColor3 = Color3.fromRGB(255, 232, 140)
	banner.TextStrokeTransparency = 0.2
	banner.Text = Localization.get((player:GetAttribute("Lang") :: string?) or "PT", "celebration")
	banner.TextTransparency = 1
	banner.Parent = gui

	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(760, 56)
	cap.Parent = banner

	TweenService:Create(banner, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
	task.delay(3.2, function()
		TweenService:Create(banner, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)

	for _ = 1, 70 do
		local piece = Instance.new("Frame")
		piece.Size = UDim2.fromOffset(math.random(6, 10), math.random(10, 16))
		piece.BackgroundColor3 = COLORS[math.random(1, #COLORS)]
		piece.BorderSizePixel = 0
		piece.Rotation = math.random(0, 360)
		local x = math.random()
		piece.Position = UDim2.new(x, 0, -0.08, 0)
		piece.Parent = gui
		local fall = 2.4 + math.random() * 1.8
		TweenService:Create(piece, TweenInfo.new(fall, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(math.clamp(x + (math.random() - 0.5) * 0.25, 0, 1), 0, 1.1, 0),
			Rotation = piece.Rotation + math.random(-540, 540),
		}):Play()
	end
	Debris:AddItem(gui, 6)
end

local lastDay = -1

evtShiftSummary.OnClientEvent:Connect(function(summary: any)
	if type(summary) ~= "table" then
		return
	end
	if summary.passed ~= true or summary.gameOver == true then
		lastDay = -1
		return
	end
	local day = tonumber(summary.day) or 0
	if day == lastDay then
		return
	end
	lastDay = day
	fanfare()
	confetti()
end)
