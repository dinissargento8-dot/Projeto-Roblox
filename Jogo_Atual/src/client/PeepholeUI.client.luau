--!strict
-- ============================================================================
-- PeepholeUI.client.luau (StarterPlayerScripts.Client)
-- Olho Mágico (Câmara Livre + Corpo Inteiro + Lente Biométrica HD), HUD, Loja,
-- Controlos de Tutorial (Saltar/Repetir), Responsividade Mobile e Idiomas
-- Corrigido: CR-03, SV-N4, NM-04, N-4, N-5, L-8, L-10
-- ============================================================================

local ContextActionService = game:GetService("ContextActionService") local Lighting = game:GetService("Lighting") local Players = game:GetService("Players") local ReplicatedStorage = game:GetService("ReplicatedStorage") local SoundService = game:GetService("SoundService") local TweenService = game:GetService("TweenService") local UserInputService = game:GetService("UserInputService") local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

local Shared = ReplicatedStorage:WaitForChild("Shared", 15) local RemoteConfig = require(Shared:WaitForChild("RemoteConfig")) :: any local CharacterBuilder = require(Shared:WaitForChild("CharacterBuilder")) :: any local Localization = require(Shared:WaitForChild("Localization")) :: any

local Remotes = ReplicatedStorage:WaitForChild(RemoteConfig.REMOTES_FOLDER or "Remotes", 15) local evtVisitorArrived = Remotes:WaitForChild(RemoteConfig.Events.VISITOR_ARRIVED, 15) :: RemoteEvent local evtVisitorLeft = Remotes:WaitForChild(RemoteConfig.Events.VISITOR_LEFT, 15) :: RemoteEvent local evtPlayerDecision = Remotes:WaitForChild(RemoteConfig.Events.PLAYER_DECISION, 15) :: RemoteEvent local evtTurnResult = Remotes:WaitForChild(RemoteConfig.Events.TURN_RESULT, 15) :: RemoteEvent local evtTriggerAlarm = Remotes:WaitForChild(RemoteConfig.Events.TRIGGER_ALARM, 15) :: RemoteEvent local evtUpdateHUD = Remotes:WaitForChild(RemoteConfig.Events.UPDATE_HUD, 15) :: RemoteEvent

local evtStartShift = Remotes:WaitForChild(RemoteConfig.Events.START_SHIFT or "StartShift", 15) :: RemoteEvent local evtShiftSummary = Remotes:WaitForChild(RemoteConfig.Events.SHIFT_SUMMARY or "ShiftSummary", 15) :: RemoteEvent local evtBuyUpgrade = Remotes:WaitForChild(RemoteConfig.Events.BUY_UPGRADE or "BuyUpgrade", 15) :: RemoteEvent local evtPromptPass = Remotes:WaitForChild(RemoteConfig.Events.PROMPT_GAMEPASS or "PromptGamePass", 15) :: RemoteEvent local evtOpenGate = Remotes:WaitForChild(RemoteConfig.Events.OPEN_GATE or "OpenGate", 15) :: RemoteEvent local evtGateState = Remotes:WaitForChild(RemoteConfig.Events.GATE_STATE or "GateState", 15) :: RemoteEvent local evtSetLanguage = Remotes:WaitForChild(RemoteConfig.Events.SET_LANGUAGE or "SetLanguage", 15) :: RemoteEvent local evtSkipTutorial = Remotes:WaitForChild(RemoteConfig.Events.SKIP_TUTORIAL or "SkipTutorial", 15) :: RemoteEvent

-- ============================================================================
-- LIMITE DE ZOOM DA CÂMARA DO JOGADOR
-- ============================================================================
local MAX_ZOOM_OUT = 13.0 local MIN_ZOOM_IN = 0.5

local function enforceCameraZoomLimits() localPlayer.CameraMaxZoomDistance = MAX_ZOOM_OUT localPlayer.CameraMinZoomDistance = MIN_ZOOM_IN end

enforceCameraZoomLimits() localPlayer.CharacterAdded:Connect(function() task.defer(enforceCameraZoomLimits) end)

local function applyGraphicsPreset(level: string) if type(_G.ApplyGraphicsPreset) == "function" then pcall(_G.ApplyGraphicsPreset, level) return end if level == "LOW" then Lighting.GlobalShadows = false else Lighting.GlobalShadows = true end end

local currentLang: string = "PT" localPlayer:SetAttribute("Lang", "PT")

local function tr(key: string, ...: any): string return Localization.get(currentLang, key, ...) end

local function isMuted(): boolean return localPlayer:GetAttribute("Muted") == true end

-- ============================================================================
-- ESTADO DO CLIENTE (TODAS AS VARIÁVEIS DECLARADAS NO TOPO)
-- ============================================================================
local currentVisitorPayload: any = nil local currentPreviewNPC: Model? = nil local currentPreviewAnim: any = nil local currentBiometricMarkers: { Instance } = {} local decisionSent = false local intercomIndex = 0 local alarmActive = false local alarmToken = 0 local shiftStarted = false local isPeering = false local peepFullBody = true local gateReadyToOpen = false local buyingUpgrade = false local startingShift = false local promptingPass = false local currentDay: number = 0 local tutorialCompleted: boolean = false local currentMoney: number = 30 local playerUpgrades: { [string]: any } = {} local playerPasses: { [string]: boolean } = {} local currentShopCatalog: { any } = {} local currentMaxIntegrity: number = 3 local lastSummaryData: any = nil local lastHudPayload: any = nil local nextActionMode: string = "NEXT_DAY" local processedHistory: { any } = {}

local vpYaw = 0.0 local vpPitch = 0.06 local vpDistance = 7.8 local vpPanY = 0.0 local vpBaseCenter = Vector3.new(0, 0, 0) local vpDragging = false local vpPanning = false local vpLastMouse = Vector2.zero

-- Sons únicos em SoundService (evita duplicados ao reiniciar)
local function getOrCreateUiSound(name: string, soundId: string, volume: number, speed: number?): Sound local existing = SoundService:FindFirstChild(name) if existing and existing:IsA("Sound") then return existing end local snd = Instance.new("Sound") snd.Name = name snd.SoundId = soundId snd.Volume = isMuted() and 0 or volume snd:SetAttribute("OrigVol", volume) if speed then snd.PlaybackSpeed = speed end snd.Parent = SoundService return snd end

local sndClick = getOrCreateUiSound("PeepholeClickSound", "rbxasset://sounds/electronicpingshort.wav", 0.45) local sndPaper = getOrCreateUiSound("PeepholePaperSound", "rbxasset://sounds/button.wav", 0.35, 1.3)

local function playUiSound(snd: Sound) if isMuted() then return end pcall(function() snd:Play() end) end

local function tToColor3(tbl: any, fallback: Color3): Color3 if typeof(tbl) == "Color3" then return tbl end if type(tbl) == "table" and #tbl >= 3 then return Color3.fromRGB(tonumber(tbl[1]) or 200, tonumber(tbl[2]) or 200, tonumber(tbl[3]) or 200) end return fallback end

local function addCorner(parent: Instance, radius: number): UICorner local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, radius) c.Parent = parent return c end

local function addStroke(parent: Instance, color: Color3, thickness: number): UIStroke local s = Instance.new("UIStroke") s.Color = color s.Thickness = thickness s.Parent = parent return s end

local oldGui = playerGui:FindFirstChild("VizinhoEstranhoUI") if oldGui then oldGui:Destroy() end

local screenGui = Instance.new("ScreenGui") screenGui.Name = "VizinhoEstranhoUI" screenGui.ResetOnSpawn = false screenGui.IgnoreGuiInset = true screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
-- N-5: DisplayOrder 60 para não ficar abaixo de banners secundários antigos
screenGui.DisplayOrder = 60 screenGui.Parent = playerGui

local uiScale = Instance.new("UIScale") uiScale.Parent = screenGui

-- N-4: Escala responsiva calibrada para desktop e telemóvel (landscape/portrait)
local viewportSizeConn: RBXScriptConnection? = nil local function updateResponsiveScale() local cam = Workspace.CurrentCamera if not cam then return end local vp = cam.ViewportSize if vp.X < 820 or vp.Y < 700 then uiScale.Scale = math.clamp(math.min(vp.X / 800, vp.Y / 700), 0.48, 1.0) else uiScale.Scale = 1.0 end end

local function bindMainCameraScale() if viewportSizeConn then viewportSizeConn:Disconnect() viewportSizeConn = nil end local cam = Workspace.CurrentCamera if cam then updateResponsiveScale() viewportSizeConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveScale) end end

bindMainCameraScale() Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindMainCameraScale)

local function setMenuCamera(active: boolean) local cam = Workspace.CurrentCamera if not cam then return end if active then cam.CameraType = Enum.CameraType.Scriptable cam.CFrame = CFrame.lookAt(Vector3.new(-16, 8, -19), Vector3.new(2, 5, -42)) else cam.CameraType = Enum.CameraType.Custom local char = localPlayer.Character local hum = char and char:FindFirstChildOfClass("Humanoid") if hum then cam.CameraSubject = hum end end end task.defer(function() setMenuCamera(true) end)

local alarmOverlay = Instance.new("Frame") alarmOverlay.Size = UDim2.new(1, 0, 1, 0) alarmOverlay.BackgroundColor3 = Color3.fromRGB(200, 15, 15) alarmOverlay.BackgroundTransparency = 1 alarmOverlay.BorderSizePixel = 0 alarmOverlay.ZIndex = 20 alarmOverlay.Visible = false alarmOverlay.Parent = screenGui

-- ============================================================================
-- 1. MENU INICIAL OPACO (PT / EN / ES + BOTÃO SALTAR/REPETIR TUTORIAL)
-- ============================================================================
local startMenu = Instance.new("Frame") startMenu.Name = "MenuInicial" startMenu.Size = UDim2.new(1, 0, 1, 0) startMenu.BackgroundColor3 = Color3.fromRGB(7, 10, 15) startMenu.BackgroundTransparency = 0 startMenu.ZIndex = 50 startMenu.Parent = screenGui

for i = 0, 30 do local sl = Instance.new("Frame") sl.Size = UDim2.new(1, 0, 0, 1) sl.Position = UDim2.new(0, 0, i / 30, 0) sl.BackgroundColor3 = Color3.fromRGB(18, 28, 36) sl.BackgroundTransparency = 0.65 sl.BorderSizePixel = 0 sl.ZIndex = 50 sl.Parent = startMenu end

local menuCard = Instance.new("Frame") menuCard.Size = UDim2.new(0, 470, 0, 505) menuCard.Position = UDim2.new(0.5, -235, 0.5, -252) menuCard.BackgroundColor3 = Color3.fromRGB(14, 18, 25) menuCard.ZIndex = 51 menuCard.Parent = startMenu addCorner(menuCard, 16) addStroke(menuCard, Color3.fromRGB(75, 95, 120), 2)

local menuTitle = Instance.new("TextLabel") menuTitle.Size = UDim2.new(1, -24, 0, 36) menuTitle.Position = UDim2.new(0, 12, 0, 18) menuTitle.BackgroundTransparency = 1 menuTitle.TextColor3 = Color3.fromRGB(240, 244, 250) menuTitle.Text = tr("title") menuTitle.Font = Enum.Font.GothamBlack menuTitle.TextSize = 20 menuTitle.ZIndex = 52 menuTitle.Parent = menuCard

local menuSub = Instance.new("TextLabel") menuSub.Size = UDim2.new(1, -24, 0, 20) menuSub.Position = UDim2.new(0, 12, 0, 52) menuSub.BackgroundTransparency = 1 menuSub.TextColor3 = Color3.fromRGB(90, 220, 145) menuSub.Text = tr("subtitle") menuSub.Font = Enum.Font.Code menuSub.TextSize = 12 menuSub.ZIndex = 52 menuSub.Parent = menuCard

local langRow = Instance.new("Frame") langRow.Size = UDim2.new(1, -48, 0, 36) langRow.Position = UDim2.new(0, 24, 0, 80) langRow.BackgroundTransparency = 1 langRow.ZIndex = 52 langRow.Parent = menuCard

local langButtons: { [string]: TextButton } = {} local langs = { { code = "PT", label = "🇵🇹 Português", x = 0.0 }, { code = "EN", label = "🇬🇧 English", x = 0.345 }, { code = "ES", label = "🇪🇸 Español", x = 0.69 }, }

local menuObjective = Instance.new("TextLabel") menuObjective.Size = UDim2.new(1, -48, 0, 92) menuObjective.Position = UDim2.new(0, 24, 0, 126) menuObjective.BackgroundColor3 = Color3.fromRGB(20, 26, 36) menuObjective.TextColor3 = Color3.fromRGB(190, 210, 230) menuObjective.Text = tr("objBox") menuObjective.Font = Enum.Font.Code menuObjective.TextSize = 12 menuObjective.TextWrapped = true menuObjective.ZIndex = 52 menuObjective.Parent = menuCard addCorner(menuObjective, 8)

local btnStartGame = Instance.new("TextButton") btnStartGame.Size = UDim2.new(1, -48, 0, 52) btnStartGame.Position = UDim2.new(0, 24, 0, 232) btnStartGame.BackgroundColor3 = Color3.fromRGB(36, 142, 78) btnStartGame.TextColor3 = Color3.fromRGB(255, 255, 255) btnStartGame.Text = tr("startBtn") btnStartGame.Font = Enum.Font.GothamBold btnStartGame.TextSize = 16 btnStartGame.ZIndex = 52 btnStartGame.Parent = menuCard addCorner(btnStartGame, 10)

local btnGraphicsMenu = Instance.new("TextButton") btnGraphicsMenu.Size = UDim2.new(0.48, -24, 0, 44) btnGraphicsMenu.Position = UDim2.new(0, 24, 0, 294) btnGraphicsMenu.BackgroundColor3 = Color3.fromRGB(40, 50, 66) btnGraphicsMenu.TextColor3 = Color3.fromRGB(235, 240, 248) btnGraphicsMenu.Text = tr("gfxBtn") btnGraphicsMenu.Font = Enum.Font.GothamBold btnGraphicsMenu.TextSize = 13 btnGraphicsMenu.ZIndex = 52 btnGraphicsMenu.Parent = menuCard addCorner(btnGraphicsMenu, 10)

local function getMenuTutorialBtnLabel(): string if currentDay == 0 then if currentLang == "EN" then return "⏭ SKIP TUTORIAL" elseif currentLang == "ES" then return "⏭ SALTAR TUTORIAL" end return "⏭ SALTAR TUTORIAL" else if currentLang == "EN" then return "🎓 REPLAY TUTORIAL" elseif currentLang == "ES" then return "🎓 REPETIR TUTORIAL" end return "🎓 REPETIR TUTORIAL" end end

local btnTutorialMenu = Instance.new("TextButton") btnTutorialMenu.Size = UDim2.new(0.48, -24, 0, 44) btnTutorialMenu.Position = UDim2.new(0.52, 0, 0, 294) btnTutorialMenu.BackgroundColor3 = Color3.fromRGB(42, 74, 96) btnTutorialMenu.TextColor3 = Color3.fromRGB(230, 245, 255) btnTutorialMenu.Text = getMenuTutorialBtnLabel() btnTutorialMenu.Font = Enum.Font.GothamBold btnTutorialMenu.TextSize = 13 btnTutorialMenu.ZIndex = 52 btnTutorialMenu.Parent = menuCard addCorner(btnTutorialMenu, 10)

local graphicsPanel = Instance.new("Frame") graphicsPanel.Size = UDim2.new(1, -48, 0, 86) graphicsPanel.Position = UDim2.new(0, 24, 0, 348) graphicsPanel.BackgroundColor3 = Color3.fromRGB(10, 14, 20) graphicsPanel.Visible = false graphicsPanel.ZIndex = 52 graphicsPanel.Parent = menuCard addCorner(graphicsPanel, 8) addStroke(graphicsPanel, Color3.fromRGB(60, 72, 90), 1)

local btnGfxLow = Instance.new("TextButton") local btnGfxMed = Instance.new("TextButton") local btnGfxHigh = Instance.new("TextButton")

local function setupGfxButton(b: TextButton, xScale: number, level: string) b.Size = UDim2.new(0.30, 0, 0, 56) b.Position = UDim2.new(xScale, 0, 0.5, -28) b.BackgroundColor3 = Color3.fromRGB(32, 40, 52) b.TextColor3 = Color3.fromRGB(240, 245, 250) b.Font = Enum.Font.GothamBold b.TextSize = 12 b.ZIndex = 53 b.Parent = graphicsPanel addCorner(b, 7) b.MouseButton1Click:Connect(function() playUiSound(sndClick) applyGraphicsPreset(level) btnGfxLow.BackgroundColor3 = (level == "LOW") and Color3.fromRGB(36, 130, 76) or Color3.fromRGB(32, 40, 52) btnGfxMed.BackgroundColor3 = (level == "MEDIUM") and Color3.fromRGB(36, 130, 76) or Color3.fromRGB(32, 40, 52) btnGfxHigh.BackgroundColor3 = (level == "HIGH") and Color3.fromRGB(36, 130, 76) or Color3.fromRGB(32, 40, 52) end) end

setupGfxButton(btnGfxLow, 0.025, "LOW") setupGfxButton(btnGfxMed, 0.35, "MEDIUM") setupGfxButton(btnGfxHigh, 0.675, "HIGH") btnGfxMed.BackgroundColor3 = Color3.fromRGB(36, 130, 76)

btnGraphicsMenu.MouseButton1Click:Connect(function() playUiSound(sndClick) graphicsPanel.Visible = not graphicsPanel.Visible end)

-- ============================================================================
-- 2. HUD SUPERIOR & BARRA INFERIOR (COM ACESSO AO MANUAL [R] PARA MOBILE)
-- ============================================================================
local hudBar = Instance.new("Frame") hudBar.AnchorPoint = Vector2.new(0.5, 0) hudBar.Size = UDim2.new(0, 740, 0, 44) hudBar.Position = UDim2.new(0.5, 0, 0, 12) hudBar.BackgroundColor3 = Color3.fromRGB(16, 19, 25) hudBar.BackgroundTransparency = 0.14 hudBar.ZIndex = 10 hudBar.Parent = screenGui addCorner(hudBar, 10) addStroke(hudBar, Color3.fromRGB(65, 75, 90), 1.5)

local lblStats = Instance.new("TextLabel") lblStats.Size = UDim2.new(0.50, 0, 1, 0) lblStats.Position = UDim2.new(0, 14, 0, 0) lblStats.BackgroundTransparency = 1 lblStats.TextColor3 = Color3.fromRGB(235, 240, 245) lblStats.Text = tr("hudStats", 0, 0, 2, 30, 0, 3, 3) lblStats.Font = Enum.Font.GothamBold lblStats.TextSize = 12 lblStats.TextXAlignment = Enum.TextXAlignment.Left lblStats.ZIndex = 11 lblStats.Parent = hudBar

local lblDoorStatus = Instance.new("TextLabel") lblDoorStatus.Size = UDim2.new(0.36, 0, 1, 0) lblDoorStatus.Position = UDim2.new(0.51, 0, 0, 0) lblDoorStatus.BackgroundTransparency = 1 lblDoorStatus.TextColor3 = Color3.fromRGB(150, 165, 180) lblDoorStatus.Text = tr("emptyDoor") lblDoorStatus.Font = Enum.Font.Code lblDoorStatus.TextSize = 11 lblDoorStatus.TextXAlignment = Enum.TextXAlignment.Right lblDoorStatus.ZIndex = 11 lblDoorStatus.Parent = hudBar

local btnMuteMusic = Instance.new("TextButton") btnMuteMusic.Size = UDim2.new(0, 32, 0, 32) btnMuteMusic.Position = UDim2.new(1, -74, 0.5, -16) btnMuteMusic.BackgroundColor3 = Color3.fromRGB(35, 42, 54) btnMuteMusic.TextColor3 = Color3.fromRGB(235, 240, 245) btnMuteMusic.Text = isMuted() and "🔇" or "🔊" btnMuteMusic.Font = Enum.Font.GothamBold btnMuteMusic.TextSize = 14 btnMuteMusic.ZIndex = 12 btnMuteMusic.Parent = hudBar addCorner(btnMuteMusic, 7)

local function syncMuteButtonVisual() btnMuteMusic.Text = isMuted() and "🔇" or "🔊" end

localPlayer:GetAttributeChangedSignal("Muted"):Connect(syncMuteButtonVisual)

btnMuteMusic.MouseButton1Click:Connect(function() local newMuted = not isMuted() localPlayer:SetAttribute("Muted", newMuted) syncMuteButtonVisual() if type(_G.SetAmbientMuted) == "function" then pcall(_G.SetAmbientMuted, newMuted) end end)

local btnOpenSettings = Instance.new("TextButton") btnOpenSettings.Size = UDim2.new(0, 32, 0, 32) btnOpenSettings.Position = UDim2.new(1, -38, 0.5, -16) btnOpenSettings.BackgroundColor3 = Color3.fromRGB(35, 42, 54) btnOpenSettings.TextColor3 = Color3.fromRGB(235, 240, 245) btnOpenSettings.Text = "⚙" btnOpenSettings.Font = Enum.Font.GothamBold btnOpenSettings.TextSize = 15 btnOpenSettings.ZIndex = 12 btnOpenSettings.Parent = hudBar addCorner(btnOpenSettings, 7)

-- N-4: Barra inferior com Histórico [F], Manual [R] (toque/mobile) e Loja VIP
local quickBar = Instance.new("Frame") quickBar.AnchorPoint = Vector2.new(0.5, 1) quickBar.Size = UDim2.new(0, 468, 0, 48) quickBar.Position = UDim2.new(0.5, 0, 1, -12) quickBar.BackgroundColor3 = Color3.fromRGB(16, 19, 25) quickBar.BackgroundTransparency = 0.14 quickBar.ZIndex = 10 quickBar.Parent = screenGui addCorner(quickBar, 12) addStroke(quickBar, Color3.fromRGB(65, 75, 90), 1.5)

local btnToggleHistory = Instance.new("TextButton") btnToggleHistory.Size = UDim2.new(0.31, 0, 0, 36) btnToggleHistory.Position = UDim2.new(0.02, 0, 0.5, -18) btnToggleHistory.BackgroundColor3 = Color3.fromRGB(88, 72, 46) btnToggleHistory.TextColor3 = Color3.fromRGB(250, 245, 230) btnToggleHistory.Text = tr("historyBtn") btnToggleHistory.Font = Enum.Font.GothamBold btnToggleHistory.TextSize = 12 btnToggleHistory.ZIndex = 11 btnToggleHistory.Parent = quickBar addCorner(btnToggleHistory, 8)

local function getManualBtnLabel(): string return "📖 Manual [R]" end

local btnToggleManual = Instance.new("TextButton") btnToggleManual.Size = UDim2.new(0.31, 0, 0, 36) btnToggleManual.Position = UDim2.new(0.345, 0, 0.5, -18) btnToggleManual.BackgroundColor3 = Color3.fromRGB(48, 66, 92) btnToggleManual.TextColor3 = Color3.fromRGB(235, 245, 255) btnToggleManual.Text = getManualBtnLabel() btnToggleManual.Font = Enum.Font.GothamBold btnToggleManual.TextSize = 12 btnToggleManual.ZIndex = 11 btnToggleManual.Parent = quickBar addCorner(btnToggleManual, 8)

local btnTogglePassShop = Instance.new("TextButton") btnTogglePassShop.Size = UDim2.new(0.31, 0, 0, 36) btnTogglePassShop.Position = UDim2.new(0.67, 0, 0.5, -18) btnTogglePassShop.BackgroundColor3 = Color3.fromRGB(165, 115, 28) btnTogglePassShop.TextColor3 = Color3.fromRGB(255, 248, 225) btnTogglePassShop.Text = tr("shopBtn") btnTogglePassShop.Font = Enum.Font.GothamBold btnTogglePassShop.TextSize = 12 btnTogglePassShop.ZIndex = 11 btnTogglePassShop.Parent = quickBar addCorner(btnTogglePassShop, 8)

local resultBanner = Instance.new("Frame") resultBanner.AnchorPoint = Vector2.new(0.5, 0) resultBanner.Size = UDim2.new(0, 500, 0, 54) resultBanner.Position = UDim2.new(0.5, 0, 0, 66) resultBanner.BackgroundColor3 = Color3.fromRGB(20, 26, 32) resultBanner.Visible = false resultBanner.ZIndex = 15 resultBanner.Parent = screenGui addCorner(resultBanner, 10) local resultStroke = addStroke(resultBanner, Color3.fromRGB(90, 200, 120), 2)

local lblResultMain = Instance.new("TextLabel") lblResultMain.Size = UDim2.new(1, -16, 0, 26) lblResultMain.Position = UDim2.new(0, 8, 0, 4) lblResultMain.BackgroundTransparency = 1 lblResultMain.TextColor3 = Color3.fromRGB(245, 245, 245) lblResultMain.Text = "" lblResultMain.Font = Enum.Font.GothamBold lblResultMain.TextSize = 14 lblResultMain.ZIndex = 16 lblResultMain.Parent = resultBanner

local lblResultSub = Instance.new("TextLabel") lblResultSub.Size = UDim2.new(1, -16, 0, 20) lblResultSub.Position = UDim2.new(0, 8, 0, 30) lblResultSub.BackgroundTransparency = 1 lblResultSub.TextColor3 = Color3.fromRGB(185, 200, 215) lblResultSub.Text = "" lblResultSub.Font = Enum.Font.Code lblResultSub.TextSize = 11 lblResultSub.ZIndex = 16 lblResultSub.Parent = resultBanner

-- ============================================================================
-- 3. OLHO MÁGICO COM CÂMARA INTERATIVA & LENTE BIOMÉTRICA HD (SV-N4 / L-8)
-- ============================================================================
local peepholePanel = Instance.new("Frame") peepholePanel.Name = "PainelOlhoMagico" peepholePanel.AnchorPoint = Vector2.new(0.5, 0.5) peepholePanel.Size = UDim2.new(0, 490, 0, 660) peepholePanel.Position = UDim2.new(0.5, 0, 0.5, 0) peepholePanel.BackgroundColor3 = Color3.fromRGB(12, 14, 18) peepholePanel.BackgroundTransparency = 0.02 peepholePanel.Active = true peepholePanel.Visible = false peepholePanel.ZIndex = 12 peepholePanel.Parent = screenGui addCorner(peepholePanel, 16) addStroke(peepholePanel, Color3.fromRGB(70, 80, 95), 2)

local viewportNPC = Instance.new("ViewportFrame") viewportNPC.Name = "ViewportNPC" viewportNPC.Size = UDim2.new(0, 456, 0, 456) viewportNPC.Position = UDim2.new(0.5, -228, 0, 14) viewportNPC.BackgroundColor3 = Color3.fromRGB(16, 22, 24) viewportNPC.Ambient = Color3.fromRGB(190, 205, 220) viewportNPC.LightColor = Color3.fromRGB(255, 252, 245) viewportNPC.LightDirection = Vector3.new(-0.35, -0.75, 0.85) viewportNPC.Active = true viewportNPC.ZIndex = 13 viewportNPC.Parent = peepholePanel addCorner(viewportNPC, 24) local viewportStroke = addStroke(viewportNPC, Color3.fromRGB(130, 105, 50), 2.5)

-- SV-N4 / L-8: Camada HUD da Lente Biométrica HD no Olho Mágico
local biometricHudFrame = Instance.new("Frame") biometricHudFrame.Name = "BiometricLensOverlay" biometricHudFrame.Size = UDim2.new(1, 0, 1, 0) biometricHudFrame.BackgroundTransparency = 1 biometricHudFrame.Visible = false biometricHudFrame.ZIndex = 17 biometricHudFrame.Parent = viewportNPC

local lblBiometricBadge = Instance.new("TextLabel") lblBiometricBadge.Size = UDim2.new(0, 220, 0, 22) lblBiometricBadge.Position = UDim2.new(0.5, -110, 0, 12) lblBiometricBadge.BackgroundColor3 = Color3.fromRGB(14, 34, 42) lblBiometricBadge.BackgroundTransparency = 0.15 lblBiometricBadge.TextColor3 = Color3.fromRGB(95, 245, 210) lblBiometricBadge.Font = Enum.Font.Code lblBiometricBadge.TextSize = 10 lblBiometricBadge.Text = "👁 BIOMETRIC LENS HD" lblBiometricBadge.ZIndex = 18 lblBiometricBadge.Parent = biometricHudFrame addCorner(lblBiometricBadge, 6) local biometricBadgeStroke = addStroke(lblBiometricBadge, Color3.fromRGB(70, 210, 180), 1.2)

local biometricBrackets: { Frame } = {} local bracketConfigs = { { pos = UDim2.new(0, 18, 0, 46), size = UDim2.new(0, 22, 0, 3) }, { pos = UDim2.new(0, 18, 0, 46), size = UDim2.new(0, 3, 0, 22) }, { pos = UDim2.new(1, -40, 0, 46), size = UDim2.new(0, 22, 0, 3) }, { pos = UDim2.new(1, -21, 0, 46), size = UDim2.new(0, 3, 0, 22) }, { pos = UDim2.new(0, 18, 1, -34), size = UDim2.new(0, 22, 0, 3) }, { pos = UDim2.new(0, 18, 1, -53), size = UDim2.new(0, 3, 0, 22) }, { pos = UDim2.new(1, -40, 1, -34), size = UDim2.new(0, 22, 0, 3) }, { pos = UDim2.new(1, -21, 1, -53), size = UDim2.new(0, 3, 0, 22) }, } for _, bCfg in bracketConfigs do local bar = Instance.new("Frame") bar.Position = bCfg.pos bar.Size = bCfg.size bar.BackgroundColor3 = Color3.fromRGB(80, 230, 195) bar.BackgroundTransparency = 0.25 bar.BorderSizePixel = 0 bar.ZIndex = 17 bar.Parent = biometricHudFrame table.insert(biometricBrackets, bar) end

local function getBiometricHudStrings(hasAnomaly: boolean): (string, Color3) if hasAnomaly then if currentLang == "EN" then return "⚠ BIOMETRIC ANOMALY DETECTED", Color3.fromRGB(255, 85, 75) elseif currentLang == "ES" then return "⚠ ANOMALÍA BIOMÉTRICA DETECTADA", Color3.fromRGB(255, 85, 75) end return "⚠ ANOMALIA BIOMÉTRICA DETETADA", Color3.fromRGB(255, 85, 75) else if currentLang == "EN" then return "👁 BIOMETRIC LENS HD • NORMAL", Color3.fromRGB(85, 235, 195) elseif currentLang == "ES" then return "👁 LENTE BIOMÉTRICA HD • NORMAL", Color3.fromRGB(85, 235, 195) end return "👁 LENTE BIOMÉTRICA HD • NORMAL", Color3.fromRGB(85, 235, 195) end end

local viewportWorld = Instance.new("WorldModel") viewportWorld.Parent = viewportNPC

local floorDisc = Instance.new("Part") floorDisc.Name = "ChaoEntradaViewport" floorDisc.Shape = Enum.PartType.Cylinder floorDisc.Size = Vector3.new(0.15, 7.5, 7.5) floorDisc.CFrame = CFrame.new(0, -0.08, 0) * CFrame.Angles(0, 0, math.rad(90)) floorDisc.Color = Color3.fromRGB(30, 36, 42) floorDisc.Material = Enum.Material.Concrete floorDisc.Anchored = true floorDisc.CanCollide = false floorDisc.Parent = viewportWorld

local viewportCamera = Instance.new("Camera") viewportCamera.CameraType = Enum.CameraType.Scriptable viewportCamera.FieldOfView = 50 viewportCamera.Parent = viewportNPC viewportNPC.CurrentCamera = viewportCamera

local lblNoVisitor = Instance.new("TextLabel") lblNoVisitor.Size = UDim2.new(0.84, 0, 0, 40) lblNoVisitor.Position = UDim2.new(0.08, 0, 0.45, 0) lblNoVisitor.BackgroundTransparency = 1 lblNoVisitor.TextColor3 = Color3.fromRGB(90, 240, 130) lblNoVisitor.Text = tr("noVisitor") lblNoVisitor.Font = Enum.Font.Code lblNoVisitor.TextSize = 13 lblNoVisitor.ZIndex = 16 lblNoVisitor.Parent = viewportNPC

local lblCamHint = Instance.new("TextLabel") lblCamHint.Size = UDim2.new(1, -16, 0, 20) lblCamHint.Position = UDim2.new(0, 8, 1, -24) lblCamHint.BackgroundColor3 = Color3.fromRGB(10, 14, 18) lblCamHint.BackgroundTransparency = 0.35 lblCamHint.TextColor3 = Color3.fromRGB(170, 210, 195) lblCamHint.Text = tr("camHint") lblCamHint.Font = Enum.Font.Code lblCamHint.TextSize = 10 lblCamHint.ZIndex = 16 lblCamHint.Parent = viewportNPC addCorner(lblCamHint, 6)

local intercomBox = Instance.new("Frame") intercomBox.Size = UDim2.new(1, -28, 0, 46) intercomBox.Position = UDim2.new(0, 14, 1, -152) intercomBox.BackgroundColor3 = Color3.fromRGB(16, 24, 20) intercomBox.ZIndex = 14 intercomBox.Parent = peepholePanel addCorner(intercomBox, 8) local intercomStroke = addStroke(intercomBox, Color3.fromRGB(50, 95, 65), 1.5)

local lblIntercomSpeech = Instance.new("TextLabel") lblIntercomSpeech.Size = UDim2.new(1, -16, 1, -6) lblIntercomSpeech.Position = UDim2.new(0, 8, 0, 3) lblIntercomSpeech.BackgroundTransparency = 1 lblIntercomSpeech.TextColor3 = Color3.fromRGB(140, 250, 165) lblIntercomSpeech.Text = tr("intercomIdle") lblIntercomSpeech.Font = Enum.Font.Code lblIntercomSpeech.TextSize = 11 lblIntercomSpeech.TextWrapped = true lblIntercomSpeech.TextXAlignment = Enum.TextXAlignment.Left lblIntercomSpeech.ZIndex = 15 lblIntercomSpeech.Parent = intercomBox

local btnClosePeephole = Instance.new("TextButton") btnClosePeephole.Size = UDim2.new(0, 34, 0, 34) btnClosePeephole.Position = UDim2.new(1, -46, 0, 22) btnClosePeephole.BackgroundColor3 = Color3.fromRGB(45, 48, 56) btnClosePeephole.TextColor3 = Color3.fromRGB(240, 240, 240) btnClosePeephole.Text = "✖" btnClosePeephole.Font = Enum.Font.GothamBold btnClosePeephole.TextSize = 14 btnClosePeephole.ZIndex = 18 btnClosePeephole.Parent = peepholePanel addCorner(btnClosePeephole, 8)

local btnToggleZoom = Instance.new("TextButton") btnToggleZoom.Size = UDim2.new(0, 128, 0, 30) btnToggleZoom.Position = UDim2.new(0, 24, 0, 24) btnToggleZoom.BackgroundColor3 = Color3.fromRGB(36, 48, 62) btnToggleZoom.TextColor3 = Color3.fromRGB(220, 235, 250) btnToggleZoom.Text = tr("zoomFaceBtn") btnToggleZoom.Font = Enum.Font.GothamBold btnToggleZoom.TextSize = 11 btnToggleZoom.ZIndex = 18 btnToggleZoom.Parent = peepholePanel addCorner(btnToggleZoom, 7)

local btnIntercom = Instance.new("TextButton") btnIntercom.Size = UDim2.new(0.48, 0, 0, 38) btnIntercom.Position = UDim2.new(0, 14, 1, -98) btnIntercom.BackgroundColor3 = Color3.fromRGB(38, 62, 82) btnIntercom.TextColor3 = Color3.fromRGB(240, 245, 255) btnIntercom.Text = tr("intercomBtn") btnIntercom.Font = Enum.Font.GothamBold btnIntercom.TextSize = 12 btnIntercom.ZIndex = 14 btnIntercom.Parent = peepholePanel addCorner(btnIntercom, 8)

local btnInspectRegistry = Instance.new("TextButton") btnInspectRegistry.Size = UDim2.new(0.48, 0, 0, 38) btnInspectRegistry.Position = UDim2.new(0.52, -14, 1, -98) btnInspectRegistry.BackgroundColor3 = Color3.fromRGB(92, 76, 48) btnInspectRegistry.TextColor3 = Color3.fromRGB(250, 245, 230) btnInspectRegistry.Text = tr("registryBtn") btnInspectRegistry.Font = Enum.Font.GothamBold btnInspectRegistry.TextSize = 12 btnInspectRegistry.ZIndex = 14 btnInspectRegistry.Parent = peepholePanel addCorner(btnInspectRegistry, 8)

local btnAllow = Instance.new("TextButton") btnAllow.Size = UDim2.new(0.30, 0, 0, 42) btnAllow.Position = UDim2.new(0, 14, 1, -52) btnAllow.BackgroundColor3 = Color3.fromRGB(34, 130, 68) btnAllow.TextColor3 = Color3.fromRGB(255, 255, 255) btnAllow.Text = tr("allowBtn") btnAllow.Font = Enum.Font.GothamBold btnAllow.TextSize = 12 btnAllow.ZIndex = 14 btnAllow.Parent = peepholePanel addCorner(btnAllow, 8)

local btnDeny = Instance.new("TextButton") btnDeny.Size = UDim2.new(0.30, 0, 0, 42) btnDeny.Position = UDim2.new(0.35, 0, 1, -52) btnDeny.BackgroundColor3 = Color3.fromRGB(175, 110, 28) btnDeny.TextColor3 = Color3.fromRGB(255, 255, 255) btnDeny.Text = tr("denyBtn") btnDeny.Font = Enum.Font.GothamBold btnDeny.TextSize = 12 btnDeny.ZIndex = 14 btnDeny.Parent = peepholePanel addCorner(btnDeny, 8)

local btnSquad = Instance.new("TextButton") btnSquad.Size = UDim2.new(0.30, 0, 0, 42) btnSquad.Position = UDim2.new(0.70, -14, 1, -52) btnSquad.BackgroundColor3 = Color3.fromRGB(165, 32, 38) btnSquad.TextColor3 = Color3.fromRGB(255, 255, 255) btnSquad.Text = tr("squadBtn") btnSquad.Font = Enum.Font.GothamBold btnSquad.TextSize = 12 btnSquad.ZIndex = 14 btnSquad.Parent = peepholePanel addCorner(btnSquad, 8)

local registryModal = Instance.new("Frame") registryModal.AnchorPoint = Vector2.new(0.5, 0.5) registryModal.Size = UDim2.new(0, 410, 0, 285) registryModal.Position = UDim2.new(0.5, 0, 0.5, 0) registryModal.BackgroundColor3 = Color3.fromRGB(238, 226, 198) registryModal.Visible = false registryModal.ZIndex = 22 registryModal.Parent = screenGui addCorner(registryModal, 10) addStroke(registryModal, Color3.fromRGB(110, 85, 45), 2)

local swatchSkin = Instance.new("Frame") swatchSkin.Size = UDim2.new(0, 34, 0, 34) swatchSkin.Position = UDim2.new(0, 14, 1, -48) swatchSkin.ZIndex = 23 swatchSkin.Parent = registryModal addCorner(swatchSkin, 6) addStroke(swatchSkin, Color3.fromRGB(60, 50, 35), 1.5)

local swatchEye = Instance.new("Frame") swatchEye.Size = UDim2.new(0, 34, 0, 34) swatchEye.Position = UDim2.new(0, 145, 1, -48) swatchEye.ZIndex = 23 swatchEye.Parent = registryModal addCorner(swatchEye, 17) addStroke(swatchEye, Color3.fromRGB(60, 50, 35), 1.5)

local lblSwatchCaptions = Instance.new("TextLabel") lblSwatchCaptions.Size = UDim2.new(1, -60, 0, 34) lblSwatchCaptions.Position = UDim2.new(0, 54, 1, -48) lblSwatchCaptions.BackgroundTransparency = 1 lblSwatchCaptions.TextColor3 = Color3.fromRGB(45, 38, 28) lblSwatchCaptions.Text = tr("swatchCaption") lblSwatchCaptions.Font = Enum.Font.Code lblSwatchCaptions.TextSize = 11 lblSwatchCaptions.TextXAlignment = Enum.TextXAlignment.Left lblSwatchCaptions.ZIndex = 23 lblSwatchCaptions.Parent = registryModal

local lblRegistryText = Instance.new("TextLabel") lblRegistryText.Size = UDim2.new(1, -24, 1, -92) lblRegistryText.Position = UDim2.new(0, 12, 0, 36) lblRegistryText.BackgroundTransparency = 1 lblRegistryText.TextColor3 = Color3.fromRGB(35, 30, 22) lblRegistryText.Text = "" lblRegistryText.Font = Enum.Font.Code lblRegistryText.TextSize = 12 lblRegistryText.TextWrapped = true lblRegistryText.TextXAlignment = Enum.TextXAlignment.Left lblRegistryText.TextYAlignment = Enum.TextYAlignment.Top lblRegistryText.ZIndex = 23 lblRegistryText.Parent = registryModal

-- ============================================================================
-- 4. HISTÓRICO DE VISITANTES PROCESSADOS [F]
-- ============================================================================
local historyPanel = Instance.new("Frame") historyPanel.Name = "PainelHistorico" historyPanel.AnchorPoint = Vector2.new(0.5, 0.5) historyPanel.Size = UDim2.new(0, 560, 0, 410) historyPanel.Position = UDim2.new(0.5, 0, 0.5, 0) historyPanel.BackgroundColor3 = Color3.fromRGB(238, 226, 198) historyPanel.Visible = false historyPanel.ZIndex = 16 historyPanel.Parent = screenGui addCorner(historyPanel, 10) addStroke(historyPanel, Color3.fromRGB(110, 85, 45), 2.5)

local lblHistoryTitle = Instance.new("TextLabel") lblHistoryTitle.Size = UDim2.new(1, -54, 0, 32) lblHistoryTitle.Position = UDim2.new(0, 14, 0, 8) lblHistoryTitle.BackgroundTransparency = 1 lblHistoryTitle.TextColor3 = Color3.fromRGB(45, 35, 22) lblHistoryTitle.Text = tr("historyTitle") lblHistoryTitle.Font = Enum.Font.Code lblHistoryTitle.TextSize = 14 lblHistoryTitle.TextXAlignment = Enum.TextXAlignment.Left lblHistoryTitle.ZIndex = 17 lblHistoryTitle.Parent = historyPanel

local historyScroll = Instance.new("ScrollingFrame") historyScroll.Size = UDim2.new(1, -24, 1, -52) historyScroll.Position = UDim2.new(0, 12, 0, 44) historyScroll.BackgroundColor3 = Color3.fromRGB(224, 214, 188) historyScroll.BorderSizePixel = 0 historyScroll.CanvasSize = UDim2.new(0, 0, 0, 0) historyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y historyScroll.ScrollBarThickness = 6 historyScroll.ZIndex = 17 historyScroll.Parent = historyPanel addCorner(historyScroll, 6)

local historyLayout = Instance.new("UIListLayout") historyLayout.Padding = UDim.new(0, 8) historyLayout.Parent = historyScroll

local lblHistoryEmpty = Instance.new("TextLabel") lblHistoryEmpty.Size = UDim2.new(1, -20, 0, 100) lblHistoryEmpty.Position = UDim2.new(0, 10, 0, 20) lblHistoryEmpty.BackgroundTransparency = 1 lblHistoryEmpty.TextColor3 = Color3.fromRGB(85, 72, 52) lblHistoryEmpty.Text = tr("historyEmpty") lblHistoryEmpty.Font = Enum.Font.Code lblHistoryEmpty.TextSize = 12 lblHistoryEmpty.TextWrapped = true lblHistoryEmpty.ZIndex = 18 lblHistoryEmpty.Parent = historyScroll

local function rebuildHistoryUI() for _, ch in historyScroll:GetChildren() do if ch:IsA("Frame") then ch:Destroy() end end

lblHistoryEmpty.Visible = (#processedHistory == 0)

for idx = #processedHistory, 1, -1 do
	local rec = processedHistory[idx]
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -12, 0, 74)
	card.BackgroundColor3 = Color3.fromRGB(246, 240, 224)
	card.ZIndex = 18
	card.Parent = historyScroll
	addCorner(card, 6)
	addStroke(card, rec.correct and Color3.fromRGB(55, 145, 85) or Color3.fromRGB(185, 55, 55), 1.5)

	local decLabel = tr("decDeny")
	if rec.decision == "ALLOW" then
		decLabel = tr("decAllow")
	elseif rec.decision == "SQUAD" then
		decLabel = tr("decSquad")
	end

	local statusText: string
	if rec.isMimic then
		local descText = tostring(rec.anomalyDescription or "")
		if string.sub(descText, 1, 5) == "ANOM_" then
			descText = tr(descText, table.unpack(rec.anomalyArgs or {}))
		end
		statusText = tr("histMimic", descText)
	else
		statusText = tr("histHuman")
	end

	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.new(1, -16, 1, -8)
	txt.Position = UDim2.new(0, 8, 0, 4)
	txt.BackgroundTransparency = 1
	txt.TextColor3 = Color3.fromRGB(35, 30, 22)
	txt.Text = tr(
		"histLine",
		idx,
		tostring(rec.claimedName),
		tostring(rec.claimedHouseNumber),
		rec.hasBadge and tr("yes") or tr("no"),
		decLabel,
		statusText
	)
	txt.Font = Enum.Font.Code
	txt.TextSize = 11
	txt.TextWrapped = true
	txt.TextXAlignment = Enum.TextXAlignment.Left
	txt.ZIndex = 19
	txt.Parent = card
end

end

-- ============================================================================
-- 5. LOJA VIP DE GAME PASSES
-- ============================================================================
local passShopPanel = Instance.new("Frame") passShopPanel.Name = "PainelLojaGamePasses" passShopPanel.AnchorPoint = Vector2.new(0.5, 0.5) passShopPanel.Size = UDim2.new(0, 660, 0, 390) passShopPanel.Position = UDim2.new(0.5, 0, 0.5, 0) passShopPanel.BackgroundColor3 = Color3.fromRGB(13, 16, 24) passShopPanel.Visible = false passShopPanel.ZIndex = 24 passShopPanel.Parent = screenGui addCorner(passShopPanel, 16) addStroke(passShopPanel, Color3.fromRGB(235, 180, 55), 2)

local shopHeader = Instance.new("Frame") shopHeader.Size = UDim2.new(1, 0, 0, 68) shopHeader.BackgroundColor3 = Color3.fromRGB(22, 26, 38) shopHeader.ZIndex = 25 shopHeader.Parent = passShopPanel addCorner(shopHeader, 16)

local lblPassShopTitle = Instance.new("TextLabel") lblPassShopTitle.Size = UDim2.new(1, -60, 0, 28) lblPassShopTitle.Position = UDim2.new(0, 18, 0, 10) lblPassShopTitle.BackgroundTransparency = 1 lblPassShopTitle.TextColor3 = Color3.fromRGB(255, 215, 95) lblPassShopTitle.Text = tr("shopTitle") lblPassShopTitle.Font = Enum.Font.GothamBlack lblPassShopTitle.TextSize = 17 lblPassShopTitle.TextXAlignment = Enum.TextXAlignment.Left lblPassShopTitle.ZIndex = 26 lblPassShopTitle.Parent = shopHeader

local lblPassShopSub = Instance.new("TextLabel") lblPassShopSub.Size = UDim2.new(1, -60, 0, 20) lblPassShopSub.Position = UDim2.new(0, 18, 0, 38) lblPassShopSub.BackgroundTransparency = 1 lblPassShopSub.TextColor3 = Color3.fromRGB(175, 190, 215) lblPassShopSub.Text = tr("shopSub") lblPassShopSub.Font = Enum.Font.Gotham lblPassShopSub.TextSize = 12 lblPassShopSub.TextXAlignment = Enum.TextXAlignment.Left lblPassShopSub.ZIndex = 26 lblPassShopSub.Parent = shopHeader

local btnClosePassShop = Instance.new("TextButton") btnClosePassShop.Size = UDim2.new(0, 34, 0, 34) btnClosePassShop.Position = UDim2.new(1, -46, 0, 16) btnClosePassShop.BackgroundColor3 = Color3.fromRGB(150, 42, 46) btnClosePassShop.TextColor3 = Color3.fromRGB(255, 255, 255) btnClosePassShop.Text = "✖" btnClosePassShop.Font = Enum.Font.GothamBold btnClosePassShop.TextSize = 14 btnClosePassShop.ZIndex = 26 btnClosePassShop.Parent = shopHeader addCorner(btnClosePassShop, 8) btnClosePassShop.MouseButton1Click:Connect(function() passShopPanel.Visible = false end)

type PassCardRefs = { titleLbl: TextLabel, descLbl: TextLabel, buyBtn: TextButton, passKey: string, robuxText: string, } local storeCards: { PassCardRefs } = {}

local function triggerPassPrompt(passKey: string) if promptingPass or playerPasses[passKey] == true then return end promptingPass = true playUiSound(sndClick) evtPromptPass:FireServer(passKey) task.delay(0.8, function() promptingPass = false end) end

local function createShowcasePassCard( parent: Instance, xPos: number, yPos: number, w: number, h: number, icon: string, accent: Color3, titleKey: string, descKey: string, robuxText: string, passKey: string, zIdx: number ) local card = Instance.new("Frame") card.Size = UDim2.new(0, w, 0, h) card.Position = UDim2.new(0, xPos, 0, yPos) card.BackgroundColor3 = Color3.fromRGB(20, 25, 36) card.ZIndex = zIdx card.Parent = parent addCorner(card, 12) addStroke(card, accent, 1.8)

local badge = Instance.new("TextLabel")
badge.Size = UDim2.new(0, 52, 0, 52)
badge.Position = UDim2.new(0.5, -26, 0, 14)
badge.BackgroundColor3 = accent
badge.BackgroundTransparency = 0.80
badge.TextColor3 = accent
badge.Text = icon
badge.Font = Enum.Font.GothamBlack
badge.TextSize = 26
badge.ZIndex = zIdx + 1
badge.Parent = card
addCorner(badge, 26)
addStroke(badge, accent, 1.5)

local tLbl = Instance.new("TextLabel")
tLbl.Size = UDim2.new(1, -16, 0, 34)
tLbl.Position = UDim2.new(0, 8, 0, 72)
tLbl.BackgroundTransparency = 1
tLbl.TextColor3 = Color3.fromRGB(245, 248, 255)
tLbl.Text = tr(titleKey)
tLbl.Font = Enum.Font.GothamBlack
tLbl.TextSize = 13
tLbl.TextWrapped = true
tLbl.ZIndex = zIdx + 1
tLbl.Parent = card

local dLbl = Instance.new("TextLabel")
dLbl.Size = UDim2.new(1, -20, 0, 86)
dLbl.Position = UDim2.new(0, 10, 0, 110)
dLbl.BackgroundTransparency = 1
dLbl.TextColor3 = Color3.fromRGB(185, 200, 222)
dLbl.Text = tr(descKey)
dLbl.Font = Enum.Font.Gotham
dLbl.TextSize = 12
dLbl.TextWrapped = true
dLbl.TextYAlignment = Enum.TextYAlignment.Top
dLbl.ZIndex = zIdx + 1
dLbl.Parent = card

local pricePill = Instance.new("TextLabel")
pricePill.Size = UDim2.new(1, -24, 0, 24)
pricePill.Position = UDim2.new(0, 12, 1, -76)
pricePill.BackgroundColor3 = Color3.fromRGB(14, 18, 26)
pricePill.TextColor3 = Color3.fromRGB(115, 245, 155)
pricePill.Text = robuxText
pricePill.Font = Enum.Font.GothamBold
pricePill.TextSize = 13
pricePill.ZIndex = zIdx + 1
pricePill.Parent = card
addCorner(pricePill, 6)

local buyBtn = Instance.new("TextButton")
buyBtn.Size = UDim2.new(1, -24, 0, 38)
buyBtn.Position = UDim2.new(0, 12, 1, -46)
buyBtn.BackgroundColor3 = accent
buyBtn.TextColor3 = Color3.fromRGB(15, 18, 24)
buyBtn.Text = tr("buyPassBtn")
buyBtn.Font = Enum.Font.GothamBlack
buyBtn.TextSize = 13
buyBtn.ZIndex = zIdx + 1
buyBtn.Parent = card
addCorner(buyBtn, 8)

buyBtn.MouseButton1Click:Connect(function()
	triggerPassPrompt(passKey)
end)

table.insert(storeCards, {
	titleLbl = tLbl,
	descLbl = dLbl,
	buyBtn = buyBtn,
	passKey = passKey,
	robuxText = robuxText,
})

end

createShowcasePassCard(passShopPanel, 18, 82, 198, 290, "🔬", Color3.fromRGB(85, 205, 255), "pass1Title", "pass1Desc", "R$ 149", "VIP_SCANNER", 25) createShowcasePassCard(passShopPanel, 231, 82, 198, 290, "💰", Color3.fromRGB(255, 205, 65), "pass2Title", "pass2Desc", "R$ 199", "DOUBLE_CASH", 25) createShowcasePassCard(passShopPanel, 444, 82, 198, 290, "🚨", Color3.fromRGB(255, 105, 95), "pass3Title", "pass3Desc", "R$ 99", "SQUAD_RADIO", 25)

-- ============================================================================
-- 6. ECRÃ DE FIM DE TURNO (LOJA DINÂMICA + TUTORIAL CONCLUÍDO + TRANSIÇÃO)
-- Corrigido: NM-04, L-10
-- ============================================================================
local summaryPanel = Instance.new("Frame") summaryPanel.Name = "PainelFimTurno" summaryPanel.AnchorPoint = Vector2.new(0.5, 0.5) summaryPanel.Size = UDim2.new(0, 680, 0, 455) summaryPanel.Position = UDim2.new(0.5, 0, 0.5, 0) summaryPanel.BackgroundColor3 = Color3.fromRGB(15, 19, 27) summaryPanel.Visible = false summaryPanel.ZIndex = 35 summaryPanel.Parent = screenGui addCorner(summaryPanel, 14) addStroke(summaryPanel, Color3.fromRGB(90, 180, 120), 2)

local lblSummaryTitle = Instance.new("TextLabel") lblSummaryTitle.Size = UDim2.new(1, -24, 0, 34) lblSummaryTitle.Position = UDim2.new(0, 12, 0, 8) lblSummaryTitle.BackgroundTransparency = 1 lblSummaryTitle.TextColor3 = Color3.fromRGB(130, 250, 165) lblSummaryTitle.Text = tr("endWin") lblSummaryTitle.Font = Enum.Font.GothamBlack lblSummaryTitle.TextSize = 19 lblSummaryTitle.ZIndex = 36 lblSummaryTitle.Parent = summaryPanel

local lblSummaryBody = Instance.new("TextLabel") lblSummaryBody.Size = UDim2.new(1, -28, 0, 44) lblSummaryBody.Position = UDim2.new(0, 14, 0, 44) lblSummaryBody.BackgroundColor3 = Color3.fromRGB(22, 28, 38) lblSummaryBody.TextColor3 = Color3.fromRGB(225, 232, 240) lblSummaryBody.Text = "" lblSummaryBody.Font = Enum.Font.Code lblSummaryBody.TextSize = 12 lblSummaryBody.ZIndex = 36 lblSummaryBody.Parent = summaryPanel addCorner(lblSummaryBody, 8)

local lblRetryWarn = Instance.new("TextLabel") lblRetryWarn.Size = UDim2.new(1, -28, 0, 22) lblRetryWarn.Position = UDim2.new(0, 14, 0, 90) lblRetryWarn.BackgroundTransparency = 1 lblRetryWarn.TextColor3 = Color3.fromRGB(255, 185, 95) lblRetryWarn.Text = tr("retryWarn") lblRetryWarn.Font = Enum.Font.GothamBold lblRetryWarn.TextSize = 11 lblRetryWarn.Visible = false lblRetryWarn.ZIndex = 36 lblRetryWarn.Parent = summaryPanel

local cashCol = Instance.new("ScrollingFrame") cashCol.Size = UDim2.new(0.47, 0, 0, 235) cashCol.Position = UDim2.new(0.02, 0, 0, 114) cashCol.BackgroundColor3 = Color3.fromRGB(20, 25, 34) cashCol.BorderSizePixel = 0 cashCol.CanvasSize = UDim2.new(0, 0, 0, 0) cashCol.AutomaticCanvasSize = Enum.AutomaticSize.Y cashCol.ScrollBarThickness = 5 cashCol.ZIndex = 36 cashCol.Parent = summaryPanel addCorner(cashCol, 8)

local cashLayout = Instance.new("UIListLayout") cashLayout.Padding = UDim.new(0, 8) cashLayout.Parent = cashCol

local cashPad = Instance.new("UIPadding") cashPad.PaddingTop = UDim.new(0, 8) cashPad.PaddingBottom = UDim.new(0, 8) cashPad.PaddingLeft = UDim.new(0, 8) cashPad.PaddingRight = UDim.new(0, 8) cashPad.Parent = cashCol

local passCol = Instance.new("Frame") passCol.Size = UDim2.new(0.47, 0, 0, 235) passCol.Position = UDim2.new(0.51, 0, 0, 114) passCol.BackgroundColor3 = Color3.fromRGB(26, 23, 18) passCol.ZIndex = 36 passCol.Parent = summaryPanel addCorner(passCol, 8)

type EndPassCardRef = { btn: TextButton, icon: string, titleKey: string, descKey: string, robuxText: string, passKey: string, } local endPassCards: { EndPassCardRef } = {}

local function addEndGamePassBtn(yPos: number, icon: string, titleKey: string, descKey: string, robuxText: string, passKey: string) local b = Instance.new("TextButton") b.Size = UDim2.new(1, -16, 0, 68) b.Position = UDim2.new(0, 8, 0, yPos) b.BackgroundColor3 = Color3.fromRGB(48, 38, 22) b.TextColor3 = Color3.fromRGB(255, 235, 175) b.Text = string.format("%s %s (%s)\n%s", icon, tr(titleKey), robuxText, tr(descKey)) b.Font = Enum.Font.GothamBold b.TextSize = 11 b.TextWrapped = true b.ZIndex = 37 b.Parent = passCol addCorner(b, 6) addStroke(b, Color3.fromRGB(185, 145, 50), 1) b.MouseButton1Click:Connect(function() triggerPassPrompt(passKey) end)

table.insert(endPassCards, {
	btn = b,
	icon = icon,
	titleKey = titleKey,
	descKey = descKey,
	robuxText = robuxText,
	passKey = passKey,
})

end

addEndGamePassBtn(10, "⭐", "pass1Title", "pass1Desc", "R$ 149", "VIP_SCANNER") addEndGamePassBtn(86, "💰", "pass2Title", "pass2Desc", "R$ 199", "DOUBLE_CASH") addEndGamePassBtn(162, "🚨", "pass3Title", "pass3Desc", "R$ 99", "SQUAD_RADIO")

local function notifyInsufficientFunds() if type(_G.ShowShiftBanner) == "function" then pcall(_G.ShowShiftBanner, "ALERT_SHOP_NO_MONEY") end end

local function getMaxedStatusLabel(id: string): string if id == "SEGURO_PREDIO" then return tr("STATUS_FULL_HP") elseif id == "SCANNER_UV" or id == "DETETOR_VOZ" or id == "LENTE_BIOMETRICA" then return tr("STATUS_EQUIPPED") end return tr("STATUS_MAX") end

local function rebuildEndShopCatalog() for _, ch in cashCol:GetChildren() do if ch:IsA("TextButton") then ch:Destroy() end end

for _, item in currentShopCatalog do
	local id = tostring(item.id or "")
	local cost = tonumber(item.cost) or tonumber(item.price) or 0
	local lvl = tonumber(item.level) or 0
	local maxLvl = tonumber(item.maxLevel) or 1
	local isMax = (item.isMax == true) or (item.owned == true) or (lvl >= maxLvl)
	local canAfford = (not isMax) and (currentMoney >= cost)

	local nameKey = "UPG_" .. id .. "_NAME"
	local descKey = "UPG_" .. id .. "_DESC"
	local titleTxt = (id == "RADIO_ESQUADRAO" or id == "GRATIFICACAO_TURNO" or id == "REFORCO_BLINDAGEM")
		and tr(nameKey, lvl, maxLvl)
		or tr(nameKey)
	local descTxt = tr(descKey)

	-- L-10: Usa estado localizado específico (EQUIPADO, VIDA CHEIA, MÁXIMO ou $preço)
	local pricePart = isMax and getMaxedStatusLabel(id) or ("$" .. tostring(cost))
	local baseBgColor = if isMax
		then Color3.fromRGB(28, 34, 42)
		elseif canAfford then Color3.fromRGB(32, 48, 42)
		else Color3.fromRGB(42, 32, 34)
	local baseTxtColor = if isMax
		then Color3.fromRGB(145, 160, 175)
		elseif canAfford then Color3.fromRGB(220, 250, 230)
		else Color3.fromRGB(215, 165, 165)

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 68)
	btn.BackgroundColor3 = baseBgColor
	btn.TextColor3 = baseTxtColor
	btn.Active = not isMax
	btn.AutoButtonColor = not isMax
	btn.Text = string.format("%s [%s]\n%s", titleTxt, pricePart, descTxt)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.TextWrapped = true
	btn.ZIndex = 37
	btn.Parent = cashCol
	addCorner(btn, 6)

	-- NM-04: Validação prévia de saldo no cliente com aviso visual imediato (ALERT_SHOP_NO_MONEY)
	if not isMax then
		btn.MouseButton1Click:Connect(function()
			if currentMoney < cost then
				playUiSound(sndClick)
				notifyInsufficientFunds()
				btn.BackgroundColor3 = Color3.fromRGB(125, 38, 44)
				task.delay(0.35, function()
					if btn and btn.Parent then
						btn.BackgroundColor3 = baseBgColor
					end
				end)
				return
			end

			if buyingUpgrade then
				return
			end
			buyingUpgrade = true
			btn.Active = false
			playUiSound(sndClick)
			evtBuyUpgrade:FireServer(id)
			task.delay(2.5, function()
				buyingUpgrade = false
				if btn and btn.Parent then
					btn.Active = true
				end
			end)
		end)
	end
end

end

local function getTutorialDoneTexts(): (string, string) if currentLang == "EN" then return "🎓 TUTORIAL COMPLETE!", "▶ START DAY 1" elseif currentLang == "ES" then return "🎓 ¡TUTORIAL COMPLETADO!", "▶ INICIAR DÍA 1" end return "🎓 TUTORIAL CONCLUÍDO!", "▶ INICIAR DIA 1" end

local function refreshSummaryTexts() if not lastSummaryData then return end local summary = lastSummaryData local maxInt = tonumber(summary.maxIntegrity) or currentMaxIntegrity or 3 lblRetryWarn.Text = tr("retryWarn")

if summary.isTutorialSummary then
	local tutTitle, _ = getTutorialDoneTexts()
	lblSummaryTitle.Text = tutTitle
	lblSummaryTitle.TextColor3 = Color3.fromRGB(95, 235, 210)
	lblRetryWarn.Visible = false
elseif summary.gameOver then
	lblSummaryTitle.Text = tr("endLose")
	lblSummaryTitle.TextColor3 = Color3.fromRGB(255, 95, 95)
	lblRetryWarn.Visible = true
elseif summary.passed then
	lblSummaryTitle.Text = tr("endWin")
	lblSummaryTitle.TextColor3 = Color3.fromRGB(130, 250, 165)
	lblRetryWarn.Visible = false
else
	lblSummaryTitle.Text = tr("endQuota")
	lblSummaryTitle.TextColor3 = Color3.fromRGB(255, 200, 80)
	lblRetryWarn.Visible = true
end

lblSummaryBody.Text = tr(
	"summaryBody",
	tonumber(summary.shiftVisitors) or 0,
	tonumber(summary.shiftQuota) or 6,
	tonumber(summary.money) or 0,
	tonumber(summary.moneyQuota) or 150,
	tonumber(summary.integrity) or 0,
	maxInt,
	tonumber(summary.score) or 0
)
rebuildEndShopCatalog()

end

local btnNextDay = Instance.new("TextButton") btnNextDay.Size = UDim2.new(1, -48, 0, 48) btnNextDay.Position = UDim2.new(0, 24, 1, -60) btnNextDay.BackgroundColor3 = Color3.fromRGB(36, 138, 76) btnNextDay.TextColor3 = Color3.fromRGB(255, 255, 255) btnNextDay.Text = tr("nextDayBtn") btnNextDay.Font = Enum.Font.GothamBold btnNextDay.TextSize = 14 btnNextDay.ZIndex = 36 btnNextDay.Parent = summaryPanel addCorner(btnNextDay, 10)

-- ============================================================================
-- SINCRONIZAÇÃO DE ESTADO PARA O TUTORIAL GUIADO (TutorialGuide.client.luau)
-- ============================================================================
local function syncTutorialAttributes() localPlayer:SetAttribute("CurrentDay", currentDay) localPlayer:SetAttribute("ShiftStarted", shiftStarted) localPlayer:SetAttribute("MenuVisible", startMenu.Visible) localPlayer:SetAttribute("PeepholeOpen", peepholePanel.Visible) localPlayer:SetAttribute("RegistryOpen", registryModal.Visible) localPlayer:SetAttribute("HistoryOpen", historyPanel.Visible) localPlayer:SetAttribute("SummaryOpen", summaryPanel.Visible) localPlayer:SetAttribute("HasVisitor", currentVisitorPayload ~= nil) localPlayer:SetAttribute("TutorialVisitorNum", (currentVisitorPayload and tonumber(currentVisitorPayload.tutorialVisitorNumber)) or 0) localPlayer:SetAttribute("IntercomUsed", intercomIndex > 0) localPlayer:SetAttribute("GateReady", gateReadyToOpen) btnTutorialMenu.Text = getMenuTutorialBtnLabel() end

local function triggerSkipTutorial() playUiSound(sndClick) startMenu.Visible = false summaryPanel.Visible = false setMenuCamera(false) shiftStarted = true btnStartGame.Text = tr("resumeBtn") processedHistory = {} rebuildHistoryUI() if evtSkipTutorial then evtSkipTutorial:FireServer() end syncTutorialAttributes() end

local function triggerReplayTutorial() playUiSound(sndClick) startMenu.Visible = false summaryPanel.Visible = false setMenuCamera(false) shiftStarted = true btnStartGame.Text = tr("resumeBtn") processedHistory = {} rebuildHistoryUI() evtStartShift:FireServer("TUTORIAL") syncTutorialAttributes() end

_G.SkipTutorial = triggerSkipTutorial _G.ReplayTutorial = triggerReplayTutorial

btnTutorialMenu.MouseButton1Click:Connect(function() if currentDay == 0 then triggerSkipTutorial() else triggerReplayTutorial() end end)

btnOpenSettings.MouseButton1Click:Connect(function() startMenu.Visible = not startMenu.Visible if startMenu.Visible and type(_G.ToggleAnomalyManual) == "function" then pcall(_G.ToggleAnomalyManual, false) end syncTutorialAttributes() end)

local btnCloseReg = Instance.new("TextButton") btnCloseReg.Size = UDim2.new(0, 28, 0, 28) btnCloseReg.Position = UDim2.new(1, -34, 0, 6) btnCloseReg.BackgroundColor3 = Color3.fromRGB(120, 45, 45) btnCloseReg.TextColor3 = Color3.fromRGB(255, 255, 255) btnCloseReg.Text = "✖" btnCloseReg.Font = Enum.Font.GothamBold btnCloseReg.ZIndex = 23 btnCloseReg.Parent = registryModal addCorner(btnCloseReg, 6) btnCloseReg.MouseButton1Click:Connect(function() registryModal.Visible = false syncTutorialAttributes() end)

local btnCloseHistory = Instance.new("TextButton") btnCloseHistory.Size = UDim2.new(0, 30, 0, 30) btnCloseHistory.Position = UDim2.new(1, -38, 0, 8) btnCloseHistory.BackgroundColor3 = Color3.fromRGB(120, 45, 45) btnCloseHistory.TextColor3 = Color3.fromRGB(255, 255, 255) btnCloseHistory.Text = "✖" btnCloseHistory.Font = Enum.Font.GothamBold btnCloseHistory.ZIndex = 17 btnCloseHistory.Parent = historyPanel addCorner(btnCloseHistory, 6) btnCloseHistory.MouseButton1Click:Connect(function() historyPanel.Visible = false syncTutorialAttributes() end)

-- NM-04: Mantém summaryPanel visível até receber confirmação do servidor (clearHistory / VisitorArrived)
btnNextDay.MouseButton1Click:Connect(function() if startingShift then return end startingShift = true btnNextDay.Active = false playUiSound(sndClick) evtStartShift:FireServer(nextActionMode) task.delay(3.0, function() if startingShift then startingShift = false btnNextDay.Active = true end end) end)

-- ============================================================================
-- 7. IDIOMAS & ATUALIZAÇÃO DINÂMICA DO INTERFONE / REGISTO (CR-03)
-- ============================================================================
local function getLocalizedIntercomLines(payload: any): { any }? if type(payload) ~= "table" then return nil end if currentLang == "EN" and type(payload.intercomLinesEN) == "table" and #payload.intercomLinesEN > 0 then return payload.intercomLinesEN elseif currentLang == "ES" and type(payload.intercomLinesES) == "table" and #payload.intercomLinesES > 0 then return payload.intercomLinesES elseif currentLang == "PT" and type(payload.intercomLinesPT) == "table" and #payload.intercomLinesPT > 0 then return payload.intercomLinesPT end return payload.intercomLines end

local function renderIntercomSpeech() if Workspace:GetAttribute("PowerDown") == true and currentVisitorPayload ~= nil then lblIntercomSpeech.Text = tr("ALERT_POWER_NO_DECIDE") lblIntercomSpeech.TextColor3 = Color3.fromRGB(255, 115, 110) intercomStroke.Color = Color3.fromRGB(220, 65, 65) return end

lblIntercomSpeech.TextColor3 = Color3.fromRGB(140, 250, 165)
intercomStroke.Color = Color3.fromRGB(50, 95, 65)

if not currentVisitorPayload then
	lblIntercomSpeech.Text = tr("intercomEmpty")
	return
end

local lines = getLocalizedIntercomLines(currentVisitorPayload)
if intercomIndex <= 0 or type(lines) ~= "table" or #lines == 0 then
	lblIntercomSpeech.Text = tr("intercomIdle")
	return
end

if intercomIndex > #lines then
	intercomIndex = 1
end

local lineEntry = lines[intercomIndex]
local lineText: string
if type(lineEntry) == "table" and type(lineEntry.key) == "string" then
	lineText = tr(lineEntry.key, table.unpack(lineEntry.args or {}))
else
	lineText = tostring(lineEntry)
end
local tag = (currentVisitorPayload.voiceGlitch == true) and tr("voiceGlitch") or ""
lblIntercomSpeech.Text = string.format("🎙 [%d/%d] %s%s", intercomIndex, #lines, lineText, tag)

end

local function refreshRegistryModalContent() if not currentVisitorPayload then return end local app = currentVisitorPayload.appearance or currentVisitorPayload local off = currentVisitorPayload.officialRecord or {}

swatchSkin.BackgroundColor3 = tToColor3(off.skinColor, Color3.fromRGB(235, 200, 170))
swatchEye.BackgroundColor3 = tToColor3(off.eyeColor, Color3.fromRGB(60, 45, 25))

local scanNote = ""
if currentVisitorPayload.scanNote then
	local noteRaw = tostring(currentVisitorPayload.scanNote)
	if string.sub(noteRaw, 1, 5) == "ANOM_" then
		noteRaw = tr(noteRaw, table.unpack(currentVisitorPayload.scanNoteArgs or {}))
	end
	local scannerTag = (currentVisitorPayload.biometricLensActive == true and playerPasses.VIP_SCANNER ~= true)
		and "[BIOMETRIC LENS]"
		or "[VIP SCANNER]"
	scanNote = "\n\n" .. scannerTag .. ": " .. noteRaw
end

lblRegistryText.Text = tr(
	"regClaim",
	tostring(app.claimedName or "???"),
	tostring(app.claimedHouseNumber or "??"),
	app.hasBadge and tr("yes") or tr("no"),
	tostring(off.name or "???"),
	tostring(off.houseNumber or "??"),
	scanNote
)

end

local function refreshStoreCardsLanguage() local keys = { { "pass1Title", "pass1Desc" }, { "pass2Title", "pass2Desc" }, { "pass3Title", "pass3Desc" }, } for i, c in storeCards do local k = keys[i] if k then c.titleLbl.Text = tr(k[1]) c.descLbl.Text = tr(k[2]) end local owned = playerPasses[c.passKey] == true c.buyBtn.Text = owned and tr("ownedPassBtn") or tr("buyPassBtn") c.buyBtn.Active = not owned c.buyBtn.AutoButtonColor = not owned end

for _, ref in endPassCards do
	local owned = playerPasses[ref.passKey] == true
	ref.btn.Active = not owned
	ref.btn.AutoButtonColor = not owned
	if owned then
		ref.btn.BackgroundColor3 = Color3.fromRGB(28, 34, 42)
		ref.btn.TextColor3 = Color3.fromRGB(145, 160, 175)
		ref.btn.Text = string.format("%s %s — %s", ref.icon, tr(ref.titleKey), tr("ownedPassBtn"))
	else
		ref.btn.BackgroundColor3 = Color3.fromRGB(48, 38, 22)
		ref.btn.TextColor3 = Color3.fromRGB(255, 235, 175)
		ref.btn.Text = string.format("%s %s (%s)\n%s", ref.icon, tr(ref.titleKey), ref.robuxText, tr(ref.descKey))
	end
end

end

local function refreshHudStats() if not lastHudPayload then return end local data = lastHudPayload lblStats.Text = tr( "hudStats", tonumber(data.day) or 0, tonumber(data.shiftVisitors) or 0, tonumber(data.shiftQuota) or 6, tonumber(data.money) or 0, tonumber(data.moneyQuota) or 150, tonumber(data.integrity) or 3, tonumber(data.maxIntegrity) or currentMaxIntegrity or 3 ) end

local function applyLanguage(code: string) currentLang = (type(Localization.normalize) == "function") and Localization.normalize(code) or string.upper(code or "PT") localPlayer:SetAttribute("Lang", currentLang) if evtSetLanguage then pcall(function() evtSetLanguage:FireServer(currentLang) end) end for c, b in langButtons do b.BackgroundColor3 = (c == currentLang) and Color3.fromRGB(36, 130, 76) or Color3.fromRGB(28, 35, 46) end menuTitle.Text = tr("title") menuSub.Text = tr("subtitle") menuObjective.Text = tr("objBox") btnStartGame.Text = shiftStarted and tr("resumeBtn") or tr("startBtn") btnGraphicsMenu.Text = tr("gfxBtn") btnTutorialMenu.Text = getMenuTutorialBtnLabel() btnGfxLow.Text = tr("gfxLow") btnGfxMed.Text = tr("gfxMed") btnGfxHigh.Text = tr("gfxHigh") btnToggleHistory.Text = tr("historyBtn") btnToggleManual.Text = getManualBtnLabel() btnTogglePassShop.Text = tr("shopBtn") lblNoVisitor.Text = tr("noVisitor") lblCamHint.Text = tr("camHint") btnToggleZoom.Text = peepFullBody and tr("zoomFaceBtn") or tr("zoomBodyBtn") btnIntercom.Text = tr("intercomBtn") btnInspectRegistry.Text = tr("registryBtn") btnAllow.Text = tr("allowBtn") btnDeny.Text = tr("denyBtn") btnSquad.Text = tr("squadBtn") lblSwatchCaptions.Text = tr("swatchCaption") lblHistoryTitle.Text = tr("historyTitle") lblHistoryEmpty.Text = tr("historyEmpty") lblPassShopTitle.Text = tr("shopTitle") lblPassShopSub.Text = tr("shopSub")

if lastSummaryData and lastSummaryData.isTutorialSummary then
	local _, tutBtn = getTutorialDoneTexts()
	btnNextDay.Text = tutBtn
else
	btnNextDay.Text = (nextActionMode == "RETRY") and tr("retryBtn") or tr("nextDayBtn")
end

if gateReadyToOpen then
	lblDoorStatus.Text = tr("gateWait")
elseif currentVisitorPayload then
	lblDoorStatus.Text = tr("visitorDoor")
else
	lblDoorStatus.Text = tr("emptyDoor")
end

-- CR-03: Atualiza imediatamente a fala atual do interfone e a ficha oficial no novo idioma
renderIntercomSpeech()
if registryModal.Visible and currentVisitorPayload then
	refreshRegistryModalContent()
end
if biometricHudFrame.Visible and currentVisitorPayload then
	local hasAnom = (currentVisitorPayload.appearance and currentVisitorPayload.appearance.visualAnomaly ~= nil)
		or (currentVisitorPayload.scanNote ~= nil)
	local badgeTxt = getBiometricHudStrings(hasAnom)
	lblBiometricBadge.Text = badgeTxt
end

refreshHudStats()
refreshSummaryTexts()
refreshStoreCardsLanguage()
rebuildHistoryUI()

end

for _, lInfo in langs do local b = Instance.new("TextButton") b.Size = UDim2.new(0.31, 0, 1, 0) b.Position = UDim2.new(lInfo.x, 0, 0, 0) b.BackgroundColor3 = (lInfo.code == "PT") and Color3.fromRGB(36, 130, 76) or Color3.fromRGB(28, 35, 46) b.TextColor3 = Color3.fromRGB(245, 248, 252) b.Text = lInfo.label b.Font = Enum.Font.GothamBold b.TextSize = 12 b.ZIndex = 53 b.Parent = langRow addCorner(b, 7) langButtons[lInfo.code] = b b.MouseButton1Click:Connect(function() playUiSound(sndClick) applyLanguage(lInfo.code) end) end applyLanguage("PT")

btnStartGame.MouseButton1Click:Connect(function() playUiSound(sndClick) startMenu.Visible = false setMenuCamera(false) if not shiftStarted then shiftStarted = true btnStartGame.Text = tr("resumeBtn") processedHistory = {} rebuildHistoryUI() evtStartShift:FireServer("START") end syncTutorialAttributes() end)

-- ============================================================================
-- 8. OLHO MÁGICO COM CÂMARA INTERATIVA & DESTAQUE BIOMÉTRICO 3D (SV-N4 / L-8)
-- ============================================================================
local function clearBiometricMarkers() for _, marker in currentBiometricMarkers do if marker and marker.Parent then marker:Destroy() end end table.clear(currentBiometricMarkers) biometricHudFrame.Visible = false viewportStroke.Color = Color3.fromRGB(130, 105, 50) end

local function clearViewportPreview() clearBiometricMarkers() if currentPreviewAnim then pcall(function() currentPreviewAnim.Stop() end) currentPreviewAnim = nil end if currentPreviewNPC then currentPreviewNPC:Destroy() currentPreviewNPC = nil end end

local function applyBiometricLensEffects(npcModel: Model, payload: any) clearBiometricMarkers() if type(payload) ~= "table" or payload.biometricLensActive ~= true then return end

local app = payload.appearance or {}
local visAnomaly: string? = app.visualAnomaly
local scanNote: string? = payload.scanNote

local isPhysicalFlag = (visAnomaly ~= nil) or (
	scanNote == "ANOM_DESC_WRONG_EYE"
	or scanNote == "ANOM_DESC_WRONG_SKIN"
	or scanNote == "ANOM_DESC_VOID_EYES"
	or scanNote == "ANOM_DESC_STRETCHED_SMILE"
	or scanNote == "ANOM_DESC_BIG_HEAD"
	or scanNote == "ANOM_DESC_SMALL_HEAD"
	or scanNote == "ANOM_DESC_LONG_NECK"
	or scanNote == "ANOM_DESC_LONG_ARMS"
	or scanNote == "ANOM_DESC_HEAD_TILT"
	or scanNote == "ANOM_DESC_NO_BADGE"
)

biometricHudFrame.Visible = true
local badgeTxt, accentCol = getBiometricHudStrings(isPhysicalFlag)
lblBiometricBadge.Text = badgeTxt
lblBiometricBadge.TextColor3 = accentCol
biometricBadgeStroke.Color = accentCol
viewportStroke.Color = accentCol

for _, bar in biometricBrackets do
	bar.BackgroundColor3 = accentCol
end

if not isPhysicalFlag then
	return
end

-- Destaca a parte afetada ou o modelo completo com Highlight + SelectionBox
local targetParts: { BasePart } = {}
local anomalyKind = visAnomaly or scanNote or ""

if anomalyKind == "BIG_HEAD"
	or anomalyKind == "SMALL_HEAD"
	or anomalyKind == "CABECA_INCLINADA"
	or anomalyKind == "OLHOS_PRETOS"
	or anomalyKind == "SORRISO_ESTICADO"
	or anomalyKind == "WRONG_EYE_COLOR"
	or anomalyKind == "ANOM_DESC_WRONG_EYE"
	or anomalyKind == "ANOM_DESC_VOID_EYES"
	or anomalyKind == "ANOM_DESC_STRETCHED_SMILE"
	or anomalyKind == "ANOM_DESC_BIG_HEAD"
	or anomalyKind == "ANOM_DESC_SMALL_HEAD"
	or anomalyKind == "ANOM_DESC_HEAD_TILT"
then
	local head = npcModel:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		table.insert(targetParts, head)
	end
elseif anomalyKind == "PESCOCO_LONGO" or anomalyKind == "ANOM_DESC_LONG_NECK" then
	for _, partName in { "Neck", "Head", "UpperTorso", "Torso" } do
		local p = npcModel:FindFirstChild(partName)
		if p and p:IsA("BasePart") then
			table.insert(targetParts, p)
		end
	end
elseif anomalyKind == "BRACOS_LONGOS" or anomalyKind == "ANOM_DESC_LONG_ARMS" then
	for _, partName in { "Left Arm", "Right Arm", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm" } do
		local p = npcModel:FindFirstChild(partName)
		if p and p:IsA("BasePart") then
			table.insert(targetParts, p)
		end
	end
elseif anomalyKind == "NO_BADGE" or anomalyKind == "ANOM_DESC_NO_BADGE" then
	for _, partName in { "UpperTorso", "Torso" } do
		local p = npcModel:FindFirstChild(partName)
		if p and p:IsA("BasePart") then
			table.insert(targetParts, p)
		end
	end
end

local hl = Instance.new("Highlight")
hl.Name = "BiometricAnomalyHighlight"
hl.Adornee = (#targetParts == 1) and targetParts[1] or npcModel
hl.FillColor = Color3.fromRGB(255, 65, 65)
hl.OutlineColor = Color3.fromRGB(255, 225, 90)
hl.FillTransparency = 0.62
hl.OutlineTransparency = 0.05
hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
hl.Parent = viewportWorld
table.insert(currentBiometricMarkers, hl)

for _, part in targetParts do
	local box = Instance.new("SelectionBox")
	box.Name = "BiometricTargetBox"
	box.Adornee = part
	box.Color3 = Color3.fromRGB(255, 95, 75)
	box.SurfaceColor3 = Color3.fromRGB(255, 65, 65)
	box.SurfaceTransparency = 0.78
	box.LineThickness = 0.035
	box.Parent = viewportWorld
	table.insert(currentBiometricMarkers, box)
end

end

local function updatePeepholeViewportCamera() if not currentPreviewNPC then return end

local target = vpBaseCenter + Vector3.new(0, vpPanY, 0)
local offset = CFrame.Angles(0, vpYaw, 0) * CFrame.Angles(vpPitch, 0, 0) * Vector3.new(0, 0, -vpDistance)
viewportCamera.CFrame = CFrame.lookAt(target + offset, target)

peepFullBody = (vpDistance >= 5.5)
btnToggleZoom.Text = peepFullBody and tr("zoomFaceBtn") or tr("zoomBodyBtn")

end

viewportNPC.InputBegan:Connect(function(input: InputObject) if not peepholePanel.Visible then return end if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then vpDragging = true vpLastMouse = Vector2.new(input.Position.X, input.Position.Y) elseif input.UserInputType == Enum.UserInputType.MouseButton2 then vpPanning = true vpLastMouse = Vector2.new(input.Position.X, input.Position.Y) end end)

viewportNPC.InputChanged:Connect(function(input: InputObject) if not peepholePanel.Visible or not currentPreviewNPC then return end if input.UserInputType == Enum.UserInputType.MouseWheel then vpDistance = math.clamp(vpDistance - input.Position.Z * 0.75, 2.2, 11.5) updatePeepholeViewportCamera() end end)

UserInputService.InputChanged:Connect(function(input: InputObject) if not peepholePanel.Visible or not currentPreviewNPC then return end if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then local cur = Vector2.new(input.Position.X, input.Position.Y) local delta = cur - vpLastMouse vpLastMouse = cur

	if vpDragging then
		vpYaw = math.clamp(vpYaw - delta.X * 0.012, -math.rad(155), math.rad(155))
		vpPitch = math.clamp(vpPitch + delta.Y * 0.010, -math.rad(28), math.rad(36))
		updatePeepholeViewportCamera()
	elseif vpPanning then
		vpPanY = math.clamp(vpPanY + delta.Y * 0.012, -2.6, 2.6)
		updatePeepholeViewportCamera()
	end
end

end)

UserInputService.InputEnded:Connect(function(input: InputObject) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then vpDragging = false elseif input.UserInputType == Enum.UserInputType.MouseButton2 then vpPanning = false end end)

btnToggleZoom.MouseButton1Click:Connect(function() playUiSound(sndClick) if not currentPreviewNPC then return end

if peepFullBody then
	local head = currentPreviewNPC:FindFirstChild("Head") :: BasePart?
	if head then
		vpPanY = (head.Position.Y - vpBaseCenter.Y) - 0.35
	else
		vpPanY = 1.6
	end
	vpDistance = 3.4
	vpYaw = 0.0
	vpPitch = 0.04
else
	vpPanY = 0.0
	vpDistance = 7.8
	vpYaw = 0.0
	vpPitch = 0.06
end
updatePeepholeViewportCamera()

end)

local function buildViewportPreview(payload: any) clearViewportPreview() if not payload or not payload.appearance then lblNoVisitor.Visible = true return end lblNoVisitor.Visible = false local app = payload.appearance local off = payload.officialRecord or {}

local moradorData = {
	id = payload.residentId or 1,
	name = app.claimedName or "Visitor",
	houseNumber = app.claimedHouseNumber or "00",
	skinColor = tToColor3(app.skinColor, Color3.fromRGB(235, 200, 170)),
	eyeColor = tToColor3(app.eyeColor, Color3.fromRGB(60, 45, 25)),
	hairColor = tToColor3(app.hairColor, Color3.fromRGB(35, 25, 15)),
	headScale = tonumber(app.headScale) or tonumber(off.headScale) or 1.0,
	bodyScale = tonumber(app.bodyScale) or 1.0,
	hasBadge = app.hasBadge == true,
}

local visAnomaly = app.visualAnomaly
local ok, npcModel, animCtrl = pcall(function()
	return CharacterBuilder.CreateVisitor(
		moradorData,
		visAnomaly ~= nil,
		visAnomaly,
		{
			lookTarget = Vector3.new(0, 4.8, -8),
			shiverIntensity = visAnomaly and 0.015 or 0,
			enableTwitch = visAnomaly ~= nil,
		},
		currentLang
	)
end)

if ok and npcModel then
	currentPreviewNPC = npcModel
	currentPreviewAnim = animCtrl
	npcModel.Parent = viewportWorld

	local bbCF, bbSize = npcModel:GetBoundingBox()
	local bottomY = bbCF.Position.Y - (bbSize.Y * 0.5)
	npcModel:PivotTo(npcModel:GetPivot() + Vector3.new(0, -bottomY, 0))

	local finalCF, finalSize = npcModel:GetBoundingBox()
	vpBaseCenter = Vector3.new(0, finalCF.Position.Y, 0)
	vpYaw = 0.0
	vpPitch = 0.06
	vpPanY = 0.0
	vpDistance = math.clamp(finalSize.Y * 1.32, 7.2, 10.5)

	applyBiometricLensEffects(npcModel, payload)
	updatePeepholeViewportCamera()
end

end

local function setDecisionButtonsEnabled(enabled: boolean) for _, b in { btnAllow, btnDeny, btnSquad } do b.Active = enabled b.AutoButtonColor = enabled b.BackgroundTransparency = enabled and 0 or 0.45 end end

local function updateBlackoutPeepholeState() local powerDown = Workspace:GetAttribute("PowerDown") == true if powerDown then viewportNPC.ImageColor3 = Color3.fromRGB(45, 50, 58) viewportNPC.Ambient = Color3.fromRGB(30, 35, 42) setDecisionButtonsEnabled(false) if peepholePanel.Visible then lblIntercomSpeech.Text = tr("ALERT_POWER_NO_DECIDE") lblIntercomSpeech.TextColor3 = Color3.fromRGB(255, 115, 110) intercomStroke.Color = Color3.fromRGB(220, 65, 65) end else viewportNPC.ImageColor3 = Color3.fromRGB(255, 255, 255) viewportNPC.Ambient = Color3.fromRGB(190, 205, 220) local canDecide = (currentVisitorPayload ~= nil) and (not decisionSent) setDecisionButtonsEnabled(canDecide) if peepholePanel.Visible then renderIntercomSpeech() end end end

Workspace:GetAttributeChangedSignal("PowerDown"):Connect(updateBlackoutPeepholeState)

local savedNeckC0: CFrame? = nil local savedWaistC0: CFrame? = nil

local function lerpJointC0(joint: Motor6D?, targetC0: CFrame, duration: number) if not joint then return end local startC0 = joint.C0 task.spawn(function() local elapsed = 0 while elapsed < duration and joint and joint.Parent do local dt = task.wait(1 / 60) elapsed += dt local alpha = math.clamp(elapsed / duration, 0, 1) pcall(function() joint.C0 = startC0:Lerp(targetC0, alpha) end) end end) end

local function resetPeerPose() local char = localPlayer.Character if not char then return end local neck = char:FindFirstChild("Neck", true) :: Motor6D? local waist = char:FindFirstChild("Waist", true) :: Motor6D? if neck and savedNeckC0 then lerpJointC0(neck, savedNeckC0, 0.22) end if waist and savedWaistC0 then lerpJointC0(waist, savedWaistC0, 0.22) end end

local closePeephole: () -> ()

local function bindCloseKeyE(active: boolean) local actionName = "FecharOlhoMagico_E" if active then ContextActionService:BindActionAtPriority(actionName, function(_name, state, _obj) if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end if peepholePanel.Visible then closePeephole() return Enum.ContextActionResult.Sink end return Enum.ContextActionResult.Pass end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.E) else ContextActionService:UnbindAction(actionName) end end

closePeephole = function() isPeering = false bindCloseKeyE(false) vpDragging = false vpPanning = false peepholePanel.Visible = false registryModal.Visible = false resetPeerPose() if not startMenu.Visible then setMenuCamera(false) end syncTutorialAttributes() end

localPlayer.CharacterRemoving:Connect(function() savedNeckC0 = nil savedWaistC0 = nil if isPeering or peepholePanel.Visible then closePeephole() end end)

local function playPeerAnimationAndOpen(fallbackPart: BasePart?) if isPeering or startMenu.Visible then return end local room = Workspace:FindFirstChild("SalaSegurança") local peepPart = (room and room:FindFirstChild("OlhoMagico", true) :: BasePart?) or fallbackPart local char = localPlayer.Character local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?

if not peepPart or not hrp then
	warn("[PeepholeUI] OlhoMagico ou HumanoidRootPart não encontrado.")
	return
end
if (hrp.Position - peepPart.Position).Magnitude > 16.0 then
	return
end

isPeering = true

local aborted = false
local charRemovingConn: RBXScriptConnection? = nil
charRemovingConn = localPlayer.CharacterRemoving:Connect(function()
	aborted = true
	if charRemovingConn then
		charRemovingConn:Disconnect()
		charRemovingConn = nil
	end
	closePeephole()
end)

local targetFlat = Vector3.new(peepPart.Position.X, hrp.Position.Y, peepPart.Position.Z)
TweenService:Create(hrp, TweenInfo.new(0.22, Enum.EasingStyle.Quad), {
	CFrame = CFrame.lookAt(hrp.Position, targetFlat),
}):Play()

local neck = char:FindFirstChild("Neck", true) :: Motor6D?
local waist = char:FindFirstChild("Waist", true) :: Motor6D?
if neck then
	savedNeckC0 = savedNeckC0 or neck.C0
	lerpJointC0(neck, savedNeckC0 * CFrame.Angles(math.rad(-14), 0, 0), 0.30)
end
if waist then
	savedWaistC0 = savedWaistC0 or waist.C0
	lerpJointC0(waist, savedWaistC0 * CFrame.new(0, 0, -0.25) * CFrame.Angles(math.rad(-16), 0, 0), 0.30)
end

local cam = Workspace.CurrentCamera
if cam then
	cam.CameraType = Enum.CameraType.Scriptable
	local peerCamGoal = CFrame.lookAt(peepPart.Position + Vector3.new(0, -0.2, 2.2), peepPart.Position)
	TweenService:Create(cam, TweenInfo.new(0.42, Enum.EasingStyle.Sine), { CFrame = peerCamGoal }):Play()
end

task.wait(0.45)

if charRemovingConn then
	charRemovingConn:Disconnect()
	charRemovingConn = nil
end

if aborted or not localPlayer.Character or not isPeering then
	isPeering = false
	return
end

intercomIndex = 0
peepholePanel.Visible = true
historyPanel.Visible = false
passShopPanel.Visible = false
bindCloseKeyE(true)

if currentVisitorPayload then
	lblIntercomSpeech.Text = tr("intercomIdle")
	buildViewportPreview(currentVisitorPayload)
else
	lblIntercomSpeech.Text = tr("intercomEmpty")
	clearViewportPreview()
	lblNoVisitor.Visible = true
end

updateBlackoutPeepholeState()
isPeering = false
syncTutorialAttributes()

end

btnClosePeephole.MouseButton1Click:Connect(closePeephole)

local function toggleHistoryPanel() playUiSound(sndPaper) rebuildHistoryUI() historyPanel.Visible = not historyPanel.Visible passShopPanel.Visible = false syncTutorialAttributes() end

local function openVisitorRegistryModal(forceOpen: boolean?) playUiSound(sndPaper) if not currentVisitorPayload then toggleHistoryPanel() return end refreshRegistryModalContent() if forceOpen == true then registryModal.Visible = true else registryModal.Visible = not registryModal.Visible end syncTutorialAttributes() end

btnInspectRegistry.MouseButton1Click:Connect(function() openVisitorRegistryModal() end)

-- CR-03: Seleciona dinamicamente as falas do interfone no idioma atual (PT / EN / ES)
btnIntercom.MouseButton1Click:Connect(function() if Workspace:GetAttribute("PowerDown") == true then playUiSound(sndClick) if type(_G.ShowShiftBanner) == "function" then pcall(_G.ShowShiftBanner, "ALERT_POWER_NO_DECIDE") end return end if not currentVisitorPayload then return end playUiSound(sndClick) local lines = getLocalizedIntercomLines(currentVisitorPayload) if type(lines) == "table" and #lines > 0 then intercomIndex = (intercomIndex % #lines) + 1 renderIntercomSpeech() syncTutorialAttributes() end end)

local function sendDecision(decision: string) if Workspace:GetAttribute("PowerDown") == true then playUiSound(sndClick) if type(_G.ShowShiftBanner) == "function" then pcall(_G.ShowShiftBanner, "ALERT_POWER_NO_DECIDE") end return end if not currentVisitorPayload or decisionSent then return end decisionSent = true setDecisionButtonsEnabled(false) playUiSound(sndClick) evtPlayerDecision:FireServer(decision) closePeephole() end

btnAllow.MouseButton1Click:Connect(function() sendDecision("ALLOW") end) btnDeny.MouseButton1Click:Connect(function() sendDecision("DENY") end) btnSquad.MouseButton1Click:Connect(function() sendDecision("SQUAD") end)

btnToggleHistory.MouseButton1Click:Connect(toggleHistoryPanel)

btnToggleManual.MouseButton1Click:Connect(function() playUiSound(sndPaper) if type(_G.ToggleAnomalyManual) == "function" then pcall(_G.ToggleAnomalyManual) end end)

btnTogglePassShop.MouseButton1Click:Connect(function() playUiSound(sndClick) refreshStoreCardsLanguage() passShopPanel.Visible = not passShopPanel.Visible historyPanel.Visible = false syncTutorialAttributes() end)

ContextActionService:BindActionAtPriority("TeclaHistorico_F", function(_name, state, _obj) if startMenu.Visible or state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end toggleHistoryPanel() return Enum.ContextActionResult.Sink end, false, Enum.ContextActionPriority.Medium.Value, Enum.KeyCode.F)

ContextActionService:BindActionAtPriority("TeclaCancela_G", function(_name, state, _obj) if startMenu.Visible or state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end if not gateReadyToOpen then return Enum.ContextActionResult.Pass end playUiSound(sndClick) if evtOpenGate then evtOpenGate:FireServer() end return Enum.ContextActionResult.Sink end, false, Enum.ContextActionPriority.Medium.Value, Enum.KeyCode.G)

task.spawn(function() local room = Workspace:WaitForChild("SalaSegurança", 20) if not room then return end local function bindPrompt(prompt: ProximityPrompt) prompt.RequiresLineOfSight = false local pName = string.lower(prompt.Name .. " " .. (prompt.Parent and prompt.Parent.Name or "")) prompt.Triggered:Connect(function() if startMenu.Visible then return end if string.find(pName, "manual") or string.find(pName, "energia") or string.find(pName, "eletric") or string.find(pName, "quadro") or string.find(pName, "power") then return elseif string.find(pName, "registo") or string.find(pName, "ficha") or string.find(pName, "arquivo") then openVisitorRegistryModal() elseif string.find(pName, "doc") or string.find(pName, "pasta") or string.find(pName, "hist") then registryModal.Visible = false toggleHistoryPanel() elseif string.find(pName, "cancela") or string.find(pName, "gate") then if gateReadyToOpen and evtOpenGate then playUiSound(sndClick) evtOpenGate:FireServer() end elseif string.find(pName, "olho") or string.find(pName, "peep") or string.find(pName, "porta") then local parentPart = prompt.Parent and prompt.Parent:IsA("BasePart") and prompt.Parent or nil playPeerAnimationAndOpen(parentPart) end end) end for _, desc in room:GetDescendants() do if desc:IsA("ProximityPrompt") then bindPrompt(desc) end end room.DescendantAdded:Connect(function(desc) if desc:IsA("ProximityPrompt") then bindPrompt(desc) end end) end)

evtVisitorArrived.OnClientEvent:Connect(function(payload: any) startingShift = false btnNextDay.Active = true summaryPanel.Visible = false currentVisitorPayload = payload decisionSent = false intercomIndex = 0 lblDoorStatus.Text = tr("visitorDoor") lblDoorStatus.TextColor3 = Color3.fromRGB(255, 195, 75) if peepholePanel.Visible then buildViewportPreview(payload) end updateBlackoutPeepholeState() syncTutorialAttributes() end)

evtVisitorLeft.OnClientEvent:Connect(function() currentVisitorPayload = nil decisionSent = false if not gateReadyToOpen then lblDoorStatus.Text = tr("emptyDoor") lblDoorStatus.TextColor3 = Color3.fromRGB(150, 165, 180) end setDecisionButtonsEnabled(false) clearViewportPreview() lblNoVisitor.Visible = true syncTutorialAttributes() end)

if evtGateState then evtGateState.OnClientEvent:Connect(function(ready: boolean) gateReadyToOpen = ready if ready then lblDoorStatus.Text = tr("gateWait") lblDoorStatus.TextColor3 = Color3.fromRGB(85, 240, 130) else lblDoorStatus.Text = currentVisitorPayload and tr("visitorDoor") or tr("emptyDoor") lblDoorStatus.TextColor3 = Color3.fromRGB(150, 165, 180) end syncTutorialAttributes() end) end

evtTurnResult.OnClientEvent:Connect(function(result: any) if not result then return end if type(result.newMoney) == "number" then currentMoney = result.newMoney end if result.historyRecord then table.insert(processedHistory, result.historyRecord) rebuildHistoryUI() end resultBanner.Visible = true resultStroke.Color = result.correct and Color3.fromRGB(70, 220, 120) or Color3.fromRGB(235, 65, 65) lblResultMain.TextColor3 = result.correct and Color3.fromRGB(130, 255, 165) or Color3.fromRGB(255, 130, 130) lblResultMain.Text = result.correct and tr("resultValid") or tr("resultError") lblResultSub.Text = tr( "resultSub", tonumber(result.scoreGained) or 0, tonumber(result.moneyGained) or 0, tonumber(result.newMoney) or 0 ) task.delay(3.8, function() resultBanner.Visible = false end) end)

evtUpdateHUD.OnClientEvent:Connect(function(data: any) if not data then return end buyingUpgrade = false startingShift = false btnNextDay.Active = true

-- NM-04: Só fecha o painel de resumo e limpa o histórico quando o servidor confirma o novo turno
if data.clearHistory == true then
	summaryPanel.Visible = false
	processedHistory = {}
	rebuildHistoryUI()
end

lastHudPayload = data
if type(data.day) == "number" then
	currentDay = data.day
end
if type(data.tutorialCompleted) == "boolean" then
	tutorialCompleted = data.tutorialCompleted
end
if type(data.money) == "number" then
	currentMoney = data.money
end
playerUpgrades = data.upgrades or playerUpgrades
playerPasses = data.passes or playerPasses
if type(data.maxIntegrity) == "number" then
	currentMaxIntegrity = data.maxIntegrity
end
if type(data.shopCatalog) == "table" then
	currentShopCatalog = data.shopCatalog
	rebuildEndShopCatalog()
end
refreshStoreCardsLanguage()
refreshHudStats()
syncTutorialAttributes()

end)

evtShiftSummary.OnClientEvent:Connect(function(summary: any) if not summary then return end buyingUpgrade = false startingShift = false btnNextDay.Active = true lastSummaryData = summary if type(summary.day) == "number" then currentDay = summary.day end if type(summary.money) == "number" then currentMoney = summary.money end closePeephole() historyPanel.Visible = false passShopPanel.Visible = false if type(_G.ToggleAnomalyManual) == "function" then pcall(_G.ToggleAnomalyManual, false) end summaryPanel.Visible = true

if type(summary.maxIntegrity) == "number" then
	currentMaxIntegrity = summary.maxIntegrity
end

if type(summary.shopCatalog) == "table" then
	currentShopCatalog = summary.shopCatalog
end

if summary.isTutorialSummary then
	nextActionMode = "NEXT_DAY"
	local _, tutBtn = getTutorialDoneTexts()
	btnNextDay.Text = tutBtn
	btnNextDay.BackgroundColor3 = Color3.fromRGB(36, 138, 76)
elseif summary.gameOver or not summary.passed then
	nextActionMode = "RETRY"
	btnNextDay.Text = tr("retryBtn")
	btnNextDay.BackgroundColor3 = summary.gameOver and Color3.fromRGB(175, 45, 45) or Color3.fromRGB(165, 110, 35)
else
	nextActionMode = "NEXT_DAY"
	btnNextDay.Text = tr("nextDayBtn")
	btnNextDay.BackgroundColor3 = Color3.fromRGB(36, 138, 76)
end

refreshStoreCardsLanguage()
refreshSummaryTexts()
syncTutorialAttributes()

end)

evtTriggerAlarm.OnClientEvent:Connect(function(active: boolean) alarmToken += 1 local token = alarmToken alarmActive = active if active then alarmOverlay.Visible = true task.spawn(function() while alarmActive and alarmToken == token do TweenService:Create(alarmOverlay, TweenInfo.new(0.35), { BackgroundTransparency = 0.72 }):Play() task.wait(0.38) if not alarmActive or alarmToken ~= token then break end TweenService:Create(alarmOverlay, TweenInfo.new(0.35), { BackgroundTransparency = 0.92 }):Play() task.wait(0.38) end alarmOverlay.Visible = false end)
-- Timeout de segurança: evita alarme preso se a ligação falhar
task.delay(15.0, function() if alarmToken == token and alarmActive then alarmActive = false alarmOverlay.Visible = false end end) else alarmOverlay.Visible = false end end)

syncTutorialAttributes() print("[PeepholeUI] ✅ Olho Mágico, Tutorial, Lente Biométrica HD e Loja carregados!")
