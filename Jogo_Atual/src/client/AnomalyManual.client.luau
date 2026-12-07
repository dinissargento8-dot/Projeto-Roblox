--!strict
-- ============================================================================
-- AnomalyManual.client.luau (StarterPlayerScripts.Client)
-- Manual Oficial de Deteção de Anomalias [R] com cache de UI e atalho global
-- ============================================================================

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared", 15)
local Localization = require(Shared:WaitForChild("Localization")) :: any
local AnomalyConfig = require(Shared:WaitForChild("AnomalyConfig")) :: any

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

local function getLang(): string
	return (localPlayer:GetAttribute("Lang") :: string?) or "PT"
end

local function tr(key: string, ...: any): string
	return Localization.get(getLang(), key, ...)
end

type GuideItemDef = {
	cat: string,
	icon: string,
	badgeKey: string,
	badgeCol: Color3,
	titleKey: string,
	normKey: string,
	anomKey: string,
	anomArgs: { any }?,
}

type CardRef = {
	frame: Frame,
	def: GuideItemDef,
	titleLbl: TextLabel,
	badgeLbl: TextLabel,
	normLbl: TextLabel,
	anomLbl: TextLabel,
}

local V = (type(AnomalyConfig) == "table" and AnomalyConfig.VALUES) or {
	BIG_HEAD_SCALE = 1.62,
	SMALL_HEAD_SCALE = 0.54,
	NECK_EXTRA_HEIGHT = 1.15,
	HEAD_TILT_Z_DEG = 40,
	ARM_LENGTH_MULT = 1.75,
}

local ANOMALY_GUIDE_DEFS: { GuideItemDef } = {
	{
		cat = "DOCUMENTOS", icon = "🪪", titleKey = "MAN_1_T",
		badgeKey = "MAN_BADGE_DENY", badgeCol = Color3.fromRGB(225, 65, 65),
		normKey = "MAN_1_N", anomKey = "MAN_1_A",
	},
	{
		cat = "DOCUMENTOS", icon = "🏠", titleKey = "MAN_2_T",
		badgeKey = "MAN_BADGE_DENY", badgeCol = Color3.fromRGB(225, 65, 65),
		normKey = "MAN_2_N", anomKey = "MAN_2_A",
	},
	{
		cat = "DOCUMENTOS", icon = "📛", titleKey = "MAN_3_T",
		badgeKey = "MAN_BADGE_DENY", badgeCol = Color3.fromRGB(225, 65, 65),
		normKey = "MAN_3_N", anomKey = "MAN_3_A",
	},
	{
		cat = "ROSTO", icon = "👁️", titleKey = "MAN_4_T",
		badgeKey = "MAN_BADGE_SQUAD", badgeCol = Color3.fromRGB(235, 130, 35),
		normKey = "MAN_4_N", anomKey = "MAN_4_A",
	},
	{
		cat = "ROSTO", icon = "🕳️", titleKey = "MAN_5_T",
		badgeKey = "MAN_BADGE_SQUAD", badgeCol = Color3.fromRGB(235, 130, 35),
		normKey = "MAN_5_N", anomKey = "MAN_5_A",
	},
	{
		cat = "ROSTO", icon = "🧟", titleKey = "MAN_6_T",
		badgeKey = "MAN_BADGE_SQUAD", badgeCol = Color3.fromRGB(235, 130, 35),
		normKey = "MAN_6_N", anomKey = "MAN_6_A",
	},
	{
		cat = "ROSTO", icon = "😁", titleKey = "MAN_7_T",
		badgeKey = "MAN_BADGE_SQUAD", badgeCol = Color3.fromRGB(235, 130, 35),
		normKey = "MAN_7_N", anomKey = "MAN_7_A",
	},
	{
		cat = "CORPO", icon = "🗿", titleKey = "MAN_8_T",
		badgeKey = "MAN_BADGE_SQUAD", badgeCol = Color3.fromRGB(235, 130, 35),
		normKey = "MAN_8_N", anomKey = "MAN_8_A",
		anomArgs = { V.BIG_HEAD_SCALE, V.SMALL_HEAD_SCALE },
	},
	{
		cat = "CORPO", icon = "🦒", titleKey = "MAN_9_T",
		badgeKey = "MAN_BADGE_SQUAD", badgeCol = Color3.fromRGB(235, 130, 35),
		normKey = "MAN_9_N", anomKey = "MAN_9_A",
		anomArgs = { V.NECK_EXTRA_HEIGHT, V.HEAD_TILT_Z_DEG },
	},
	{
		cat = "CORPO", icon = "🦾", titleKey = "MAN_10_T",
		badgeKey = "MAN_BADGE_SQUAD", badgeCol = Color3.fromRGB(235, 130, 35),
		normKey = "MAN_10_N", anomKey = "MAN_10_A",
		anomArgs = { V.ARM_LENGTH_MULT },
	},
	{
		cat = "PROTOCOLO", icon = "✅", titleKey = "MAN_11_T",
		badgeKey = "MAN_BADGE_ALLOW", badgeCol = Color3.fromRGB(45, 185, 95),
		normKey = "MAN_11_N", anomKey = "MAN_11_A",
	},
	{
		cat = "PROTOCOLO", icon = "🚨", titleKey = "MAN_12_T",
		badgeKey = "MAN_BADGE_TACTIC", badgeCol = Color3.fromRGB(70, 155, 245),
		normKey = "MAN_12_N", anomKey = "MAN_12_A",
	},
}

-- ============================================================================
-- CONSTRUÇÃO ÚNICA DA UI DO MANUAL (EVITA RECRIAR ~90 INSTÂNCIAS A CADA CLIQUE)
-- ============================================================================
local oldGui = playerGui:FindFirstChild("AnomalyManualGui")
if oldGui then
	oldGui:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "AnomalyManualGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 45
gui.Enabled = false
gui.Parent = playerGui

local backdrop = Instance.new("TextButton")
backdrop.Size = UDim2.new(1, 0, 1, 0)
backdrop.BackgroundColor3 = Color3.fromRGB(5, 7, 11)
backdrop.BackgroundTransparency = 0.32
backdrop.Text = ""
backdrop.AutoButtonColor = false
backdrop.Parent = gui
backdrop.MouseButton1Click:Connect(function()
	gui.Enabled = false
end)

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 780, 0, 540)
panel.Position = UDim2.new(0.5, -390, 0.5, -270)
panel.BackgroundColor3 = Color3.fromRGB(16, 19, 26)
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)

local pStroke = Instance.new("UIStroke")
pStroke.Color = Color3.fromRGB(75, 88, 115)
pStroke.Thickness = 2
pStroke.Parent = panel

local headerBar = Instance.new("Frame")
headerBar.Size = UDim2.new(1, 0, 0, 62)
headerBar.BackgroundColor3 = Color3.fromRGB(22, 27, 37)
headerBar.BorderSizePixel = 0
headerBar.Parent = panel
Instance.new("UICorner", headerBar).CornerRadius = UDim.new(0, 14)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -140, 0, 28)
title.Position = UDim2.new(0, 20, 0, 8)
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(248, 224, 150)
title.Font = Enum.Font.GothamBlack
title.TextSize = 19
title.Text = tr("MAN_TITLE")
title.Parent = headerBar

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(1, -140, 0, 18)
subtitle.Position = UDim2.new(0, 20, 0, 36)
subtitle.BackgroundTransparency = 1
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.TextColor3 = Color3.fromRGB(160, 174, 198)
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 12
subtitle.Text = tr("MAN_SUB")
subtitle.Parent = headerBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 96, 0, 36)
closeBtn.Position = UDim2.new(1, -114, 0, 13)
closeBtn.BackgroundColor3 = Color3.fromRGB(190, 48, 54)
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.Text = tr("MAN_CLOSE")
closeBtn.Parent = headerBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)
closeBtn.MouseButton1Click:Connect(function()
	gui.Enabled = false
end)

local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -36, 0, 38)
tabBar.Position = UDim2.new(0, 18, 0, 72)
tabBar.BackgroundTransparency = 1
tabBar.Parent = panel

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 8)
tabLayout.Parent = tabBar

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -36, 1, -128)
scroll.Position = UDim2.new(0, 18, 0, 118)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 6
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.Parent = panel

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 10)
listLayout.Parent = scroll

local tabs = {
	{ id = "TODAS", labelKey = "MAN_TAB_ALL" },
	{ id = "DOCUMENTOS", labelKey = "MAN_TAB_DOCS" },
	{ id = "ROSTO", labelKey = "MAN_TAB_FACE" },
	{ id = "CORPO", labelKey = "MAN_TAB_BODY" },
	{ id = "PROTOCOLO", labelKey = "MAN_TAB_PROTO" },
}
local tabButtons: { [string]: TextButton } = {}
local cardRefs: { CardRef } = {}
local currentCat = "TODAS"

for idx, item in ANOMALY_GUIDE_DEFS do
	local card = Instance.new("Frame")
	card.LayoutOrder = idx
	card.Size = UDim2.new(1, -10, 0, 92)
	card.BackgroundColor3 = Color3.fromRGB(24, 29, 39)
	card.BorderSizePixel = 0
	card.Parent = scroll
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

	local iconBox = Instance.new("TextLabel")
	iconBox.Size = UDim2.new(0, 52, 0, 52)
	iconBox.Position = UDim2.new(0, 12, 0.5, -26)
	iconBox.BackgroundColor3 = Color3.fromRGB(34, 41, 55)
	iconBox.Text = item.icon
	iconBox.TextSize = 26
	iconBox.Font = Enum.Font.GothamBold
	iconBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	iconBox.Parent = card
	Instance.new("UICorner", iconBox).CornerRadius = UDim.new(0, 10)

	local itemTitle = Instance.new("TextLabel")
	itemTitle.Size = UDim2.new(1, -260, 0, 24)
	itemTitle.Position = UDim2.new(0, 76, 0, 8)
	itemTitle.BackgroundTransparency = 1
	itemTitle.TextXAlignment = Enum.TextXAlignment.Left
	itemTitle.TextColor3 = Color3.fromRGB(245, 248, 255)
	itemTitle.Font = Enum.Font.GothamBold
	itemTitle.TextSize = 15
	itemTitle.Parent = card

	local badge = Instance.new("TextLabel")
	badge.Size = UDim2.new(0, 165, 0, 22)
	badge.Position = UDim2.new(1, -177, 0, 9)
	badge.BackgroundColor3 = item.badgeCol
	badge.TextColor3 = Color3.fromRGB(255, 255, 255)
	badge.Font = Enum.Font.GothamBold
	badge.TextSize = 11
	badge.Parent = card
	Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 6)

	local normLbl = Instance.new("TextLabel")
	normLbl.Size = UDim2.new(1, -90, 0, 22)
	normLbl.Position = UDim2.new(0, 76, 0, 35)
	normLbl.BackgroundTransparency = 1
	normLbl.TextXAlignment = Enum.TextXAlignment.Left
	normLbl.TextColor3 = Color3.fromRGB(130, 230, 160)
	normLbl.Font = Enum.Font.Gotham
	normLbl.TextSize = 12
	normLbl.Parent = card

	local anomLbl = Instance.new("TextLabel")
	anomLbl.Size = UDim2.new(1, -90, 0, 24)
	anomLbl.Position = UDim2.new(0, 76, 0, 58)
	anomLbl.BackgroundTransparency = 1
	anomLbl.TextXAlignment = Enum.TextXAlignment.Left
	anomLbl.TextColor3 = Color3.fromRGB(255, 165, 155)
	anomLbl.Font = Enum.Font.GothamMedium
	anomLbl.TextSize = 12
	anomLbl.Parent = card

	table.insert(cardRefs, {
		frame = card,
		def = item,
		titleLbl = itemTitle,
		badgeLbl = badge,
		normLbl = normLbl,
		anomLbl = anomLbl,
	})
end

local function renderCategory(selectedCat: string)
	local catChanged = (currentCat ~= selectedCat)
	currentCat = selectedCat

	title.Text = tr("MAN_TITLE")
	subtitle.Text = tr("MAN_SUB")
	closeBtn.Text = tr("MAN_CLOSE")

	for _, t in tabs do
		local b = tabButtons[t.id]
		if b then
			local active = (t.id == selectedCat)
			b.Text = tr(t.labelKey)
			b.BackgroundColor3 = active and Color3.fromRGB(230, 178, 62) or Color3.fromRGB(30, 36, 48)
			b.TextColor3 = active and Color3.fromRGB(18, 20, 26) or Color3.fromRGB(215, 222, 235)
		end
	end

	for _, ref in cardRefs do
		local def = ref.def
		local visible = (selectedCat == "TODAS" or def.cat == selectedCat)
		ref.frame.Visible = visible
		if visible then
			ref.titleLbl.Text = tr(def.titleKey)
			ref.badgeLbl.Text = tr(def.badgeKey)
			ref.normLbl.Text = tr("MAN_NORM_PREFIX") .. tr(def.normKey)
			local anomText = def.anomArgs and tr(def.anomKey, table.unpack(def.anomArgs)) or tr(def.anomKey)
			ref.anomLbl.Text = tr("MAN_ANOM_PREFIX") .. anomText
		end
	end

	if catChanged then
		scroll.CanvasPosition = Vector2.zero
	end
end

for _, t in tabs do
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 140, 1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(30, 36, 48)
	btn.TextColor3 = Color3.fromRGB(215, 222, 235)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.Text = tr(t.labelKey)
	btn.Parent = tabBar
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	tabButtons[t.id] = btn
	btn.MouseButton1Click:Connect(function()
		renderCategory(t.id)
	end)
end

renderCategory("TODAS")

local function toggleAnomalyManual()
	gui.Enabled = not gui.Enabled
	if gui.Enabled then
		renderCategory(currentCat)
	end
end

localPlayer:GetAttributeChangedSignal("Lang"):Connect(function()
	if gui.Enabled then
		renderCategory(currentCat)
	end
end)

-- ============================================================================
-- ATALHO GLOBAL [R] PARA ABRIR/FECHAR O MANUAL EM QUALQUER LUGAR
-- ============================================================================
ContextActionService:BindAction("AbrirManualAnomalias_R", function(_name, state, _obj)
	if state ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	if UserInputService:GetFocusedTextBox() then
		return Enum.ContextActionResult.Pass
	end
	local mainUi = playerGui:FindFirstChild("VizinhoEstranhoUI")
	local startMenu = mainUi and mainUi:FindFirstChild("MenuInicial")
	if startMenu and startMenu:IsA("GuiObject") and startMenu.Visible then
		return Enum.ContextActionResult.Pass
	end
	toggleAnomalyManual()
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.R)

local function bindManualPrompt(prompt: ProximityPrompt)
	local fullName = string.lower(prompt.Name .. " " .. (prompt.Parent and prompt.Parent.Name or ""))
	if prompt.Name == "PromptManualAnomalias" or string.find(fullName, "manual") then
		prompt.RequiresLineOfSight = false
		prompt.Triggered:Connect(function()
			toggleAnomalyManual()
		end)
	end
end

task.spawn(function()
	local room = Workspace:WaitForChild("SalaSegurança", 20)
	if not room then
		return
	end

	for _, desc in room:GetDescendants() do
		if desc:IsA("ProximityPrompt") then
			bindManualPrompt(desc)
		end
	end

	room.DescendantAdded:Connect(function(desc)
		if desc:IsA("ProximityPrompt") then
			bindManualPrompt(desc)
		end
	end)
end)
