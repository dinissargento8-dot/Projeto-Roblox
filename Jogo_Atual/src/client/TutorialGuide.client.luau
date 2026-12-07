--!strict
-- ============================================================================
-- TutorialGuide.client.luau (StarterPlayerScripts.Client)
-- Guia Interativo Passo-a-Passo do Turno 0 (2 Visitantes) com PT / EN / ES
-- ============================================================================

local Players = game:GetService("Players") local ReplicatedStorage = game:GetService("ReplicatedStorage") local TweenService = game:GetService("TweenService") local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

local Shared = ReplicatedStorage:WaitForChild("Shared", 15) local RemoteConfig = require(Shared:WaitForChild("RemoteConfig")) :: any local Remotes = ReplicatedStorage:WaitForChild(RemoteConfig.REMOTES_FOLDER or "Remotes", 15) local evtSkipTutorial = Remotes:WaitForChild(RemoteConfig.Events.SKIP_TUTORIAL or "SkipTutorial", 15) :: RemoteEvent

local oldGui = playerGui:FindFirstChild("TutorialGuideGui") if oldGui then oldGui:Destroy() end

local gui = Instance.new("ScreenGui") gui.Name = "TutorialGuideGui" gui.ResetOnSpawn = false gui.IgnoreGuiInset = true gui.DisplayOrder = 48 gui.Parent = playerGui

local uiScale = Instance.new("UIScale") uiScale.Parent = gui

local viewportConn: RBXScriptConnection? = nil local function updateScale() local cam = Workspace.CurrentCamera if not cam then return end local vp = cam.ViewportSize if vp.X < 820 or vp.Y < 700 then uiScale.Scale = math.clamp(math.min(vp.X / 800, vp.Y / 700), 0.50, 1.0) else uiScale.Scale = 1.0 end end

local function bindCamScale() if viewportConn then viewportConn:Disconnect() viewportConn = nil end local cam = Workspace.CurrentCamera if cam then updateScale() viewportConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale) end end bindCamScale() Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamScale)

local card = Instance.new("Frame") card.Name = "TutorialCard" card.AnchorPoint = Vector2.new(0.5, 0) card.Size = UDim2.new(0, 520, 0, 96) card.Position = UDim2.new(0.5, 0, 0, 64) card.BackgroundColor3 = Color3.fromRGB(14, 22, 34) card.BackgroundTransparency = 0.06 card.Visible = false card.ZIndex = 20 card.Parent = gui

local cardCorner = Instance.new("UICorner") cardCorner.CornerRadius = UDim.new(0, 12) cardCorner.Parent = card

local cardStroke = Instance.new("UIStroke") cardStroke.Color = Color3.fromRGB(75, 200, 235) cardStroke.Thickness = 2 cardStroke.Parent = card

local lblBadge = Instance.new("TextLabel") lblBadge.Size = UDim2.new(1, -135, 0, 22) lblBadge.Position = UDim2.new(0, 14, 0, 8) lblBadge.BackgroundTransparency = 1 lblBadge.TextColor3 = Color3.fromRGB(95, 225, 250) lblBadge.Font = Enum.Font.GothamBlack lblBadge.TextSize = 12 lblBadge.TextXAlignment = Enum.TextXAlignment.Left lblBadge.ZIndex = 21 lblBadge.Parent = card

local btnSkip = Instance.new("TextButton") btnSkip.Size = UDim2.new(0, 114, 0, 24) btnSkip.Position = UDim2.new(1, -124, 0, 7) btnSkip.BackgroundColor3 = Color3.fromRGB(44, 54, 72) btnSkip.TextColor3 = Color3.fromRGB(225, 235, 248) btnSkip.Font = Enum.Font.GothamBold btnSkip.TextSize = 11 btnSkip.ZIndex = 22 btnSkip.Parent = card

local skipCorner = Instance.new("UICorner") skipCorner.CornerRadius = UDim.new(0, 6) skipCorner.Parent = btnSkip

local lblBody = Instance.new("TextLabel") lblBody.Size = UDim2.new(1, -28, 0, 58) lblBody.Position = UDim2.new(0, 14, 0, 32) lblBody.BackgroundTransparency = 1 lblBody.TextColor3 = Color3.fromRGB(240, 245, 252) lblBody.Font = Enum.Font.Gotham lblBody.TextSize = 12 lblBody.TextWrapped = true lblBody.TextXAlignment = Enum.TextXAlignment.Left lblBody.TextYAlignment = Enum.TextYAlignment.Top lblBody.ZIndex = 21 lblBody.Parent = card

btnSkip.MouseButton1Click:Connect(function() if type(_G.SkipTutorial) == "function" then pcall(_G.SkipTutorial) else evtSkipTutorial:FireServer() end card.Visible = false end)

type StepText = { badge: string, body: string, accent: Color3 }

local TEXTS: { [string]: { skip: string, steps: { [string]: StepText } } } = { PT = { skip = "⏭ Saltar Tutorial", steps = { WAIT_ARRIVAL = { badge = "🎓 TUTORIAL • PREPARAÇÃO", body = "Bem-vindo ao Turno de Treino! Aguarda um instante enquanto o primeiro visitante estaciona e se aproxima da Porta Principal.", accent = Color3.fromRGB(75, 200, 235), }, GOTO_DOOR = { badge = "🎓 TUTORIAL • PASSO 1/6", body = "Um visitante chegou à entrada! Aproxima-te da Porta Principal e carrega em [E] (ou toca no botão) para espreitar pelo Olho Mágico.", accent = Color3.fromRGB(75, 200, 235), }, INTERCOM = { badge = "🎓 TUTORIAL • PASSO 2/6", body = "Carrega em «🎙 Interfone» para interrogar o visitante e ouvir a sua declaração (nome e número da casa).", accent = Color3.fromRGB(85, 215, 165), }, REGISTRY = { badge = "🎓 TUTORIAL • PASSO 3/6", body = "Agora carrega em «📋 Registo Oficial» para comparar o rosto, cor dos olhos, crachá no peito e número da casa com a ficha oficial.", accent = Color3.fromRGB(235, 195, 85), }, ALLOW = { badge = "🎓 TUTORIAL • PASSO 4/6", body = "Tudo coincide com o Registo Oficial e o crachá está visível! Fecha a ficha se quiseres e carrega em «✅ PERMITIR».", accent = Color3.fromRGB(75, 225, 120), }, GATE = { badge = "🎓 TUTORIAL • PASSO 5/6", body = "Boa! Agora carrega na tecla [G] (ou usa o botão verde na secretária) para levantar a cancela e deixar o morador entrar.", accent = Color3.fromRGB(85, 240, 145), }, MIMIC_DOOR = { badge = "🎓 TUTORIAL • PASSO 6/6", body = "Atenção! Chegou um segundo visitante à porta. Aproxima-te e carrega em [E] para inspecionar pelo Olho Mágico.", accent = Color3.fromRGB(255, 165, 65), }, MIMIC_SQUAD = { badge = "⚠️ ALERTA DE ANOMALIA • PASSO 6/6", body = "Repara na cabeça gigante deste visitante! Segundo o Manual [R], anomalias físicas exigem contenção armada: carrega em «🚨 ESQUADRÃO»!", accent = Color3.fromRGB(255, 85, 80), }, }, }, EN = { skip = "⏭ Skip Tutorial", steps = { WAIT_ARRIVAL = { badge = "🎓 TUTORIAL • STANDBY", body = "Welcome to Training Shift! Wait a moment while the first visitor parks and walks up to the Main Entrance.", accent = Color3.fromRGB(75, 200, 235), }, GOTO_DOOR = { badge = "🎓 TUTORIAL • STEP 1/6", body = "A visitor is at the door! Walk up to the Main Entrance and press [E] (or tap the prompt) to look through the Peephole.", accent = Color3.fromRGB(75, 200, 235), }, INTERCOM = { badge = "🎓 TUTORIAL • STEP 2/6", body = "Click «🎙 Intercom» to question the visitor and hear their claimed name and house number.", accent = Color3.fromRGB(85, 215, 165), }, REGISTRY = { badge = "🎓 TUTORIAL • STEP 3/6", body = "Now click «📋 Official Registry» to compare their face, eye color, chest badge, and house number against the database.", accent = Color3.fromRGB(235, 195, 85), }, ALLOW = { badge = "🎓 TUTORIAL • STEP 4/6", body = "Everything matches the Official Registry and their badge is visible! Click «✅ ALLOW» to authorize entry.", accent = Color3.fromRGB(75, 225, 120), }, GATE = { badge = "🎓 TUTORIAL • STEP 5/6", body = "Great job! Now press [G] (or use the green desk console button) to raise the barrier and let the resident drive in.", accent = Color3.fromRGB(85, 240, 145), }, MIMIC_DOOR = { badge = "🎓 TUTORIAL • STEP 6/6", body = "Heads up! A second visitor has arrived at the door. Walk up and press [E] to inspect them through the Peephole.", accent = Color3.fromRGB(255, 165, 65), }, MIMIC_SQUAD = { badge = "⚠️ ANOMALY ALERT • STEP 6/6", body = "Look at that oversized head! Per Manual [R], physical anomalies require armed containment: click «🚨 SQUAD»!", accent = Color3.fromRGB(255, 85, 80), }, }, }, ES = { skip = "⏭ Saltar Tutorial", steps = { WAIT_ARRIVAL = { badge = "🎓 TUTORIAL • PREPARACIÓN", body = "¡Bienvenido al Turno de Entrenamiento! Espera un momento mientras el primer visitante aparca y se acerca a la Puerta Principal.", accent = Color3.fromRGB(75, 200, 235), }, GOTO_DOOR = { badge = "🎓 TUTORIAL • PASO 1/6", body = "¡Ha llegado un visitante! Acércate a la Puerta Principal y pulsa [E] (o toca el botón) para mirar por la Mirilla.", accent = Color3.fromRGB(75, 200, 235), }, INTERCOM = { badge = "🎓 TUTORIAL • PASO 2/6", body = "Pulsa «🎙 Interfono» para interrogar al visitante y escuchar su nombre y número de casa.", accent = Color3.fromRGB(85, 215, 165), }, REGISTRY = { badge = "🎓 TUTORIAL • PASO 3/6", body = "Ahora pulsa «📋 Registro Oficial» para comparar su rostro, ojos, credencial en el pecho y casa con la base de datos.", accent = Color3.fromRGB(235, 195, 85), }, ALLOW = { badge = "🎓 TUTORIAL • PASO 4/6", body = "¡Todo coincide con el Registro Oficial y lleva credencial! Pulsa «✅ PERMITIR» para autorizar el paso.", accent = Color3.fromRGB(75, 225, 120), }, GATE = { badge = "🎓 TUTORIAL • PASO 5/6", body = "¡Bien hecho! Ahora pulsa [G] (o el botón verde del escritorio) para levantar la barrera y dejar pasar el coche.", accent = Color3.fromRGB(85, 240, 145), }, MIMIC_DOOR = { badge = "🎓 TUTORIAL • PASO 6/6", body = "¡Atención! Ha llegado un segundo visitante. Acércate a la puerta y pulsa [E] para inspeccionarlo por la Mirilla.", accent = Color3.fromRGB(255, 165, 65), }, MIMIC_SQUAD = { badge = "⚠️ ALERTA DE ANOMALÍA • PASO 6/6", body = "¡Fíjate en su cabeza gigante! Según el Manual [R], las anomalías físicas requieren contención: pulsa «🚨 ESCUADRÓN»!", accent = Color3.fromRGB(255, 85, 80), }, }, }, }

local registrySeenForVisitor1 = false local lastStepKey = ""

local function getLang(): string local l = tostring(localPlayer:GetAttribute("Lang") or "PT") if TEXTS[l] then return l end return "PT" end

local function refreshTutorialUI() local day = tonumber(localPlayer:GetAttribute("CurrentDay")) if day == nil then day = tonumber(Workspace:GetAttribute("CurrentDay")) or 0 end local shiftStarted = localPlayer:GetAttribute("ShiftStarted") == true local menuVisible = localPlayer:GetAttribute("MenuVisible") == true local summaryOpen = localPlayer:GetAttribute("SummaryOpen") == true local powerDown = Workspace:GetAttribute("PowerDown") == true

if day ~= 0 or not shiftStarted or menuVisible or summaryOpen or powerDown then
	card.Visible = false
	lastStepKey = ""
	return
end

local peepOpen = localPlayer:GetAttribute("PeepholeOpen") == true
local regOpen = localPlayer:GetAttribute("RegistryOpen") == true
local hasVisitor = localPlayer:GetAttribute("HasVisitor") == true
local visNum = tonumber(localPlayer:GetAttribute("TutorialVisitorNum")) or 0
local intercomUsed = localPlayer:GetAttribute("IntercomUsed") == true
local gateReady = localPlayer:GetAttribute("GateReady") == true

if regOpen and visNum == 1 then
	registrySeenForVisitor1 = true
end
if visNum ~= 1 then
	registrySeenForVisitor1 = false
end

local stepKey = "WAIT_ARRIVAL"
if gateReady then
	stepKey = "GATE"
elseif hasVisitor and visNum == 1 then
	if not peepOpen then
		stepKey = "GOTO_DOOR"
	elseif not intercomUsed then
		stepKey = "INTERCOM"
	elseif not regOpen and not registrySeenForVisitor1 then
		stepKey = "REGISTRY"
	else
		stepKey = "ALLOW"
	end
elseif hasVisitor and visNum >= 2 then
	if not peepOpen then
		stepKey = "MIMIC_DOOR"
	else
		stepKey = "MIMIC_SQUAD"
	end
end

local lang = getLang()
local pack = TEXTS[lang] or TEXTS.PT
local step = pack.steps[stepKey] or pack.steps.WAIT_ARRIVAL

btnSkip.Text = pack.skip
lblBadge.Text = step.badge
lblBadge.TextColor3 = step.accent
cardStroke.Color = step.accent
lblBody.Text = step.body

-- Posiciona no canto superior esquerdo quando o Olho Mágico está aberto para não tapar o Viewport
if peepOpen then
	card.AnchorPoint = Vector2.new(0, 0)
	card.Size = UDim2.new(0, 310, 0, 128)
	card.Position = UDim2.new(0, 16, 0, 68)
	lblBadge.Size = UDim2.new(1, -126, 0, 22)
	lblBody.Size = UDim2.new(1, -24, 0, 88)
else
	card.AnchorPoint = Vector2.new(0.5, 0)
	card.Size = UDim2.new(0, 520, 0, 96)
	card.Position = UDim2.new(0.5, 0, 0, 64)
	lblBadge.Size = UDim2.new(1, -135, 0, 22)
	lblBody.Size = UDim2.new(1, -28, 0, 58)
end

card.Visible = true
if stepKey ~= lastStepKey then
	lastStepKey = stepKey
	card.BackgroundTransparency = 0.25
	TweenService:Create(card, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
		BackgroundTransparency = 0.06,
	}):Play()
end

end

for _, attrName in { "CurrentDay", "ShiftStarted", "MenuVisible", "PeepholeOpen", "RegistryOpen", "HistoryOpen", "SummaryOpen", "HasVisitor", "TutorialVisitorNum", "IntercomUsed", "GateReady", "Lang", } do localPlayer:GetAttributeChangedSignal(attrName):Connect(refreshTutorialUI) end

Workspace:GetAttributeChangedSignal("CurrentDay"):Connect(refreshTutorialUI) Workspace:GetAttributeChangedSignal("PowerDown"):Connect(refreshTutorialUI)

refreshTutorialUI() print("[TutorialGuide] ✅ Guia interativo do Turno 0 carregado")
