--!strict
-- ============================================================================
-- MapSetup.server.luau (ServerScriptService.Server) -- Guarita com mobília e objetos detalhados (sem cubos simples),
-- Pórtico visível da janela com suporte PT/EN/ES, Manual [R],
-- Luz de Presença na Guarita, Sinalização do Quadro Elétrico e Iluminação Exterior
-- Corrigido: NM-01 (nomes e atributos de localização 3D), SV-L4, SV-L5
-- ============================================================================

local Lighting = game:GetService("Lighting") local Players = game:GetService("Players") local Workspace = game:GetService("Workspace")

for _, name in { "SalaSegurança", "ExteriorCondominio", "RoomBuilder" } do local old = Workspace:FindFirstChild(name) if old then old:Destroy() end end

for _, desc in Workspace:GetDescendants() do if desc:IsA("SpawnLocation") then desc:Destroy() end end

local baseplate = Workspace:FindFirstChild("Baseplate") if baseplate and baseplate:IsA("BasePart") then baseplate.Position = Vector3.new(0, -25, 0) baseplate.Transparency = 1 baseplate.CanCollide = false end

local function sanitizeSound(inst: Instance) if inst:IsA("Sound") then local id = string.lower(inst.SoundId) if string.find(id, "wind.mp3", 1, true) or string.find(id, "203785492", 1, true) then inst:Stop() inst.SoundId = "" end end end

for _, desc in game:GetDescendants() do pcall(sanitizeSound, desc) end

-- SV-L5: Guarda a ligação para desconectar após o carregamento inicial
local soundConn: RBXScriptConnection? = game.DescendantAdded:Connect(function(desc) pcall(sanitizeSound, desc) end)

-- SV-L4: Constrói modelos fora do Workspace e parenta no fim para replicação em lote
local room = Instance.new("Model") room.Name = "SalaSegurança"

local exterior = Instance.new("Model") exterior.Name = "ExteriorCondominio"

local function makePart( parent: Instance, name: string, size: Vector3, pos: Vector3, color: Color3, material: Enum.Material, transparency: number?, canCollide: boolean?, anchored: boolean?, shape: Enum.PartType? ): Part local p = Instance.new("Part") p.Name = name if shape then p.Shape = shape end p.Size = size p.Position = pos p.Color = color p.Material = material p.Transparency = transparency or 0 p.CanCollide = if canCollide ~= nil then canCollide else true p.Anchored = if anchored ~= nil then anchored else true p.CastShadow = false p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth p.Parent = parent return p end

-- ============================================================================
-- 1. SPAWN INVISÍVEL DENTRO DA GUARITA
-- ============================================================================
local playerSpawn = Instance.new("SpawnLocation") playerSpawn.Name = "SpawnGuardaInvisivel" playerSpawn.Size = Vector3.new(3, 0.1, 3) playerSpawn.Position = Vector3.new(-2.5, 0.05, 2.5) playerSpawn.Anchored = true playerSpawn.CanCollide = false playerSpawn.Transparency = 1 playerSpawn.Duration = 0 playerSpawn.Parent = room

local function placeCharacterInsideRoom(char: Model) local hrp = char:WaitForChild("HumanoidRootPart", 5) :: BasePart? if hrp then task.wait(0.05) hrp.CFrame = CFrame.new(-2.5, 3.2, 2.5) * CFrame.Angles(0, math.rad(180), 0) end end

Players.PlayerAdded:Connect(function(plr) plr.CharacterAdded:Connect(placeCharacterInsideRoom) end) for _, plr in Players:GetPlayers() do plr.CharacterAdded:Connect(placeCharacterInsideRoom) if plr.Character then placeCharacterInsideRoom(plr.Character) end end

-- ============================================================================
-- 2. ESTRUTURA ARQUITETÓNICA DA GUARITA
-- ============================================================================
local floorPart = makePart(room, "ChaoGuarita", Vector3.new(24, 2, 20), Vector3.new(0, -1, 0), Color3.fromRGB(38, 42, 50), Enum.Material.SmoothPlastic) makePart(room, "TapeteCentral", Vector3.new(11, 0.05, 8.5), Vector3.new(-1.2, 0.025, 1.0), Color3.fromRGB(26, 30, 38), Enum.Material.Fabric, 0, false) makePart(room, "TapeteSecretaria", Vector3.new(5.2, 0.04, 6.2), Vector3.new(7.4, 0.02, -1.2), Color3.fromRGB(20, 23, 28), Enum.Material.Rubber, 0, false)

-- Luz de presença ambiente permanente (mantém silhueta e orientação da guarita mesmo durante apagões)
local ambientPresenceLight = Instance.new("PointLight") ambientPresenceLight.Name = "LuzPresencaGuarita" ambientPresenceLight.Color = Color3.fromRGB(115, 138, 175) ambientPresenceLight.Brightness = 0.38 ambientPresenceLight.Range = 30 ambientPresenceLight.Shadows = false ambientPresenceLight.Parent = floorPart

makePart(room, "RodapeTras", Vector3.new(23.6, 0.45, 0.3), Vector3.new(0, 0.22, 9.75), Color3.fromRGB(22, 24, 30), Enum.Material.Metal) makePart(room, "RodapeEsq", Vector3.new(0.3, 0.45, 19.6), Vector3.new(-11.75, 0.22, 0), Color3.fromRGB(22, 24, 30), Enum.Material.Metal) makePart(room, "RodapeDir", Vector3.new(0.3, 0.45, 19.6), Vector3.new(11.75, 0.22, 0), Color3.fromRGB(22, 24, 30), Enum.Material.Metal)

makePart(room, "Tecto", Vector3.new(24, 1, 20), Vector3.new(0, 11.5, 0), Color3.fromRGB(30, 33, 40), Enum.Material.SmoothPlastic) makePart(room, "BeiralGuarita", Vector3.new(26.5, 0.7, 22.5), Vector3.new(0, 12.1, 0), Color3.fromRGB(24, 27, 34), Enum.Material.Metal) makePart(room, "UnidadeACGuarita", Vector3.new(3.2, 1.6, 2.4), Vector3.new(-6, 13.2, 4), Color3.fromRGB(130, 136, 144), Enum.Material.Metal)

makePart(room, "CondutaArTecto", Vector3.new(18, 0.65, 1.2), Vector3.new(0, 10.65, 6.5), Color3.fromRGB(72, 78, 88), Enum.Material.Metal, 0, false) makePart(room, "GrelhaVentilacao", Vector3.new(2.4, 0.15, 2.4), Vector3.new(-5.5, 10.92, -3.5), Color3.fromRGB(45, 50, 58), Enum.Material.Metal, 0, false)

local lamp = makePart(room, "LampadaTecto", Vector3.new(5.5, 0.2, 1.8), Vector3.new(0, 10.92, 0.5), Color3.fromRGB(120, 135, 155), Enum.Material.SmoothPlastic, 0, false)
local ceilingLight = Instance.new("PointLight")
ceilingLight.Color = Color3.fromRGB(175, 195, 220)
ceilingLight.Brightness = 0.38
ceilingLight.Range = 15
ceilingLight.Shadows = true
ceilingLight.Parent = lamp

local lowerWallColor = Color3.fromRGB(46, 52, 62) local upperWallColor = Color3.fromRGB(108, 115, 126) local trimColor = Color3.fromRGB(28, 31, 38)

makePart(room, "ParedeTrasInf", Vector3.new(24, 4, 1), Vector3.new(0, 2, 10), lowerWallColor, Enum.Material.WoodPlanks) makePart(room, "FrisoTras", Vector3.new(24, 0.25, 1.15), Vector3.new(0, 4.1, 10), trimColor, Enum.Material.Metal) makePart(room, "ParedeTrasSup", Vector3.new(24, 7, 1), Vector3.new(0, 7.6, 10), upperWallColor, Enum.Material.Concrete)

makePart(room, "ParedeEsqInf", Vector3.new(1, 4, 20), Vector3.new(-12, 2, 0), lowerWallColor, Enum.Material.WoodPlanks) makePart(room, "FrisoEsq", Vector3.new(1.15, 0.25, 20), Vector3.new(-12, 4.1, 0), trimColor, Enum.Material.Metal) makePart(room, "ParedeEsqSup", Vector3.new(1, 7, 20), Vector3.new(-12, 7.6, 0), upperWallColor, Enum.Material.Concrete)

makePart(room, "ParedeDirInf", Vector3.new(1, 4, 20), Vector3.new(12, 2, 0), lowerWallColor, Enum.Material.WoodPlanks) makePart(room, "FrisoDir", Vector3.new(1.15, 0.25, 20), Vector3.new(12, 4.1, 0), trimColor, Enum.Material.Metal) makePart(room, "ParedeDirSup", Vector3.new(1, 7, 20), Vector3.new(12, 7.6, 0), upperWallColor, Enum.Material.Concrete)

makePart(room, "PilarFrenteEsq", Vector3.new(2.5, 11, 1), Vector3.new(-10.75, 5.5, -10), upperWallColor, Enum.Material.Concrete) makePart(room, "PilarFrenteDir", Vector3.new(2.5, 11, 1), Vector3.new(10.75, 5.5, -10), upperWallColor, Enum.Material.Concrete) makePart(room, "PilarPortaEsq", Vector3.new(1.5, 11, 1), Vector3.new(-3.25, 5.5, -10), upperWallColor, Enum.Material.Concrete) makePart(room, "PilarPortaDir", Vector3.new(1.5, 11, 1), Vector3.new(3.25, 5.5, -10), upperWallColor, Enum.Material.Concrete)

makePart(room, "PeitorilEsq", Vector3.new(5.5, 3.4, 1.1), Vector3.new(-6.75, 1.7, -10), lowerWallColor, Enum.Material.WoodPlanks) makePart(room, "VergaEsq", Vector3.new(5.5, 2.8, 1), Vector3.new(-6.75, 9.6, -10), upperWallColor, Enum.Material.Concrete) makePart(room, "PeitorilDir", Vector3.new(5.5, 3.4, 1.1), Vector3.new(6.75, 1.7, -10), lowerWallColor, Enum.Material.WoodPlanks) makePart(room, "VergaDir", Vector3.new(5.5, 2.8, 1), Vector3.new(6.75, 9.6, -10), upperWallColor, Enum.Material.Concrete)

makePart(room, "JanelaVidroEsq", Vector3.new(5.5, 4.8, 0.12), Vector3.new(-6.75, 5.8, -10), Color3.fromRGB(185, 215, 235), Enum.Material.Glass, 0.82, true) makePart(room, "JanelaVidroDir", Vector3.new(5.5, 4.8, 0.12), Vector3.new(6.75, 5.8, -10), Color3.fromRGB(185, 215, 235), Enum.Material.Glass, 0.82, true)

for _, xPos in { -6.75, 6.75 } do makePart(room, "MolduraInf", Vector3.new(5.6, 0.18, 1.2), Vector3.new(xPos, 3.45, -10), trimColor, Enum.Material.Metal) makePart(room, "MolduraSup", Vector3.new(5.6, 0.18, 1.2), Vector3.new(xPos, 8.15, -10), trimColor, Enum.Material.Metal) end

-- ============================================================================
-- 3. PORTA PRINCIPAL, OLHO MÁGICO, RELÓGIO, EXTINTOR E QUADRO DE ESCALAS
-- ============================================================================
makePart(room, "VergaPorta", Vector3.new(5, 2.6, 1), Vector3.new(0, 9.7, -10), upperWallColor, Enum.Material.Concrete) makePart(room, "BatenteEsq", Vector3.new(0.3, 8.4, 1.15), Vector3.new(-2.35, 4.2, -10), trimColor, Enum.Material.Metal) makePart(room, "BatenteDir", Vector3.new(0.3, 8.4, 1.15), Vector3.new(2.35, 4.2, -10), trimColor, Enum.Material.Metal) makePart(room, "PortaPrincipal", Vector3.new(4.4, 8.3, 0.45), Vector3.new(0, 4.15, -10), Color3.fromRGB(54, 60, 70), Enum.Material.Metal) makePart(room, "BarraPorta", Vector3.new(3.4, 0.22, 0.25), Vector3.new(0, 3.8, -9.68), Color3.fromRGB(175, 182, 192), Enum.Material.Metal, 0, false)

-- Candeeiro exterior focado apenas na soleira da Porta Principal
makePart(room, "SuporteLuzPorta", Vector3.new(1.4, 0.22, 0.55), Vector3.new(0, 8.65, -10.55), Color3.fromRGB(28, 32, 38), Enum.Material.Metal, 0, false)
local doorLamp = makePart(room, "LuzPortaExterior", Vector3.new(1.1, 0.12, 0.35), Vector3.new(0, 8.52, -10.65), Color3.fromRGB(210, 195, 165), Enum.Material.SmoothPlastic, 0, false)

local doorSpot = Instance.new("SpotLight")
doorSpot.Face = Enum.NormalId.Bottom
doorSpot.Angle = 72
doorSpot.Range = 16
doorSpot.Brightness = 1.35
doorSpot.Color = Color3.fromRGB(220, 205, 175)
doorSpot.Shadows = true
doorSpot.Parent = doorLamp

local doorFill = Instance.new("PointLight")
doorFill.Color = Color3.fromRGB(210, 195, 165)
doorFill.Brightness = 0.32
doorFill.Range = 8.5
doorFill.Shadows = false
doorFill.Parent = doorLamp

makePart(room, "AnelOlhoMagico", Vector3.new(0.62, 0.62, 0.55), Vector3.new(0, 5.4, -10), Color3.fromRGB(185, 150, 65), Enum.Material.Metal, 0, false) local peepLens = makePart(room, "OlhoMagico", Vector3.new(0.4, 0.4, 0.6), Vector3.new(0, 5.4, -10), Color3.fromRGB(80, 210, 130), Enum.Material.SmoothPlastic, 0.1, false)

local peepPrompt = Instance.new("ProximityPrompt") peepPrompt.Name = "PromptOlhoMagico" peepPrompt.ActionText = "Espreitar Olho Mágico" peepPrompt.ObjectText = "Entrada Principal" peepPrompt:SetAttribute("LocActionKey", "WORLD_PROMPT_PEEP_ACT") peepPrompt:SetAttribute("LocObjectKey", "WORLD_PROMPT_PEEP_OBJ") peepPrompt.KeyboardKeyCode = Enum.KeyCode.E peepPrompt.MaxActivationDistance = 8.5 peepPrompt.RequiresLineOfSight = false peepPrompt.Parent = peepLens

local signBoard = makePart(room, "PlacaPorta", Vector3.new(3.8, 0.65, 0.15), Vector3.new(0, 8.85, -9.42), Color3.fromRGB(20, 24, 30), Enum.Material.SmoothPlastic, 0, false) local signGui = Instance.new("SurfaceGui") signGui.Face = Enum.NormalId.Back signGui.CanvasSize = Vector2.new(380, 65) signGui.Parent = signBoard

local signLbl = Instance.new("TextLabel") signLbl.Name = "TituloEntrada" signLbl.Size = UDim2.new(1, 0, 1, 0) signLbl.BackgroundTransparency = 1 signLbl.TextColor3 = Color3.fromRGB(230, 236, 244) signLbl.Text = "ENTRADA PRINCIPAL" signLbl.Font = Enum.Font.GothamBold signLbl.TextScaled = true signLbl.Parent = signGui

local rulesBoard = makePart(room, "QuadroProtocoloParede", Vector3.new(4.8, 1.15, 0.16), Vector3.new(6.75, 9.45, -9.42), Color3.fromRGB(22, 26, 34), Enum.Material.Metal, 0, false) local rulesGui = Instance.new("SurfaceGui") rulesGui.Face = Enum.NormalId.Back rulesGui.CanvasSize = Vector2.new(480, 115) rulesGui.LightInfluence = 0 rulesGui.Parent = rulesBoard local rulesLbl = Instance.new("TextLabel") rulesLbl.Name = "Regras" rulesLbl.Size = UDim2.new(1, 0, 1, 0) rulesLbl.BackgroundColor3 = Color3.fromRGB(18, 22, 30) rulesLbl.TextColor3 = Color3.fromRGB(235, 210, 130) rulesLbl.Font = Enum.Font.GothamBold rulesLbl.TextSize = 20 rulesLbl.Text = "PROTOCOLO NOTURNO: 00:00 — 06:00\n[E] Olho Mágico • [G] Cancela • [R] Manual" rulesLbl.Parent = rulesGui

local extBody = makePart(room, "ExtintorCorpo", Vector3.new(1.85, 0.65, 0.65), Vector3.new(-3.25, 2.55, -9.15), Color3.fromRGB(205, 32, 36), Enum.Material.Metal, 0, false, true, Enum.PartType.Cylinder) extBody.Orientation = Vector3.new(0, 0, 90) makePart(room, "ExtintorCupula", Vector3.new(0.64, 0.64, 0.64), Vector3.new(-3.25, 3.45, -9.15), Color3.fromRGB(205, 32, 36), Enum.Material.Metal, 0, false, true, Enum.PartType.Ball) makePart(room, "ExtintorValvula", Vector3.new(0.24, 0.35, 0.24), Vector3.new(-3.25, 3.85, -9.15), Color3.fromRGB(25, 28, 34), Enum.Material.Metal, 0, false) makePart(room, "ExtintorManometro", Vector3.new(0.16, 0.16, 0.16), Vector3.new(-3.25, 3.82, -8.98), Color3.fromRGB(235, 240, 245), Enum.Material.Neon, 0, false, true, Enum.PartType.Ball) makePart(room, "ExtintorMangueira", Vector3.new(0.12, 1.35, 0.12), Vector3.new(-2.92, 3.0, -9.05), Color3.fromRGB(18, 20, 24), Enum.Material.Rubber, 0, false)

local clockBoard = makePart(room, "RelogioParede", Vector3.new(2.8, 0.95, 0.2), Vector3.new(-6.75, 9.45, -9.4), Color3.fromRGB(16, 18, 24), Enum.Material.Metal, 0, false) local clockGui = Instance.new("SurfaceGui") clockGui.Face = Enum.NormalId.Back clockGui.CanvasSize = Vector2.new(280, 95) clockGui.LightInfluence = 0 clockGui.Parent = clockBoard local clockLbl = Instance.new("TextLabel") clockLbl.Size = UDim2.new(1, 0, 1, 0) clockLbl.BackgroundTransparency = 1 clockLbl.TextColor3 = Color3.fromRGB(255, 95, 75) clockLbl.Font = Enum.Font.Code clockLbl.TextSize = 44 clockLbl.Text = "00:00" clockLbl.Parent = clockGui

local alarmLamp = makePart(room, "LuzAlarme", Vector3.new(0.9, 0.45, 0.45), Vector3.new(0, 10.35, -9.3), Color3.fromRGB(235, 30, 30), Enum.Material.Neon, 1, false) local alarmPL = Instance.new("PointLight") alarmPL.Color = Color3.fromRGB(255, 40, 40) alarmPL.Brightness = 2.5 alarmPL.Range = 20 alarmPL.Shadows = false alarmPL.Enabled = false alarmPL.Parent = alarmLamp

-- ============================================================================
-- 4. SECRETÁRIA REALISTA, COMPUTADOR, CANDEEIRO CÓNICO E RÁDIO VHF
-- ============================================================================
local woodColor = Color3.fromRGB(92, 64, 42) local metalDesk = Color3.fromRGB(36, 40, 48)

makePart(room, "MesaPrincipal", Vector3.new(3.2, 0.22, 8.5), Vector3.new(9.6, 3.0, -1.5), woodColor, Enum.Material.Wood) makePart(room, "MesaLateral", Vector3.new(5.5, 0.22, 3.0), Vector3.new(8.45, 3.0, 4.25), woodColor, Enum.Material.Wood) makePart(room, "GaveteiroMesa", Vector3.new(2.5, 2.7, 1.8), Vector3.new(9.6, 1.4, 1.6), Color3.fromRGB(42, 47, 56), Enum.Material.Metal) for gIdx = 1, 3 do local yGav = 0.65 + (gIdx - 1) * 0.82 makePart(room, "FrenteGaveta_" .. gIdx, Vector3.new(0.12, 0.68, 1.62), Vector3.new(8.32, yGav, 1.6), Color3.fromRGB(54, 60, 72), Enum.Material.Metal, 0, false) makePart(room, "PuxadorGaveta_" .. gIdx, Vector3.new(0.12, 0.08, 0.55), Vector3.new(8.22, yGav + 0.12, 1.6), Color3.fromRGB(195, 202, 212), Enum.Material.Metal, 0, false) end

makePart(room, "TorrePC", Vector3.new(1.8, 1.9, 0.85), Vector3.new(9.8, 0.98, -3.2), Color3.fromRGB(22, 25, 30), Enum.Material.Metal) makePart(room, "LedTorrePC", Vector3.new(0.08, 1.4, 0.08), Vector3.new(8.88, 1.0, -3.55), Color3.fromRGB(55, 195, 255), Enum.Material.Neon, 0, false)

for _, legPos in { Vector3.new(8.2, 1.45, -5.4), Vector3.new(11.0, 1.45, -5.4), Vector3.new(11.0, 1.45, 5.5), Vector3.new(6.0, 1.45, 5.5), Vector3.new(6.0, 1.45, 3.0), } do makePart(room, "PernaMesa", Vector3.new(0.28, 2.9, 0.28), legPos, metalDesk, Enum.Material.Metal) end

local chairPos = Vector3.new(7.1, 0, -1.2) makePart(room, "BaseCadeira1", Vector3.new(2.1, 0.16, 0.28), chairPos + Vector3.new(0, 0.12, 0), metalDesk, Enum.Material.Metal) makePart(room, "BaseCadeira2", Vector3.new(0.28, 0.16, 2.1), chairPos + Vector3.new(0, 0.12, 0), metalDesk, Enum.Material.Metal) makePart(room, "PistaoCadeira", Vector3.new(0.26, 1.5, 0.26), chairPos + Vector3.new(0, 0.9, 0), metalDesk, Enum.Material.Metal) makePart(room, "AssentoCadeira", Vector3.new(2.0, 0.26, 2.0), chairPos + Vector3.new(0, 1.75, 0), Color3.fromRGB(32, 36, 44), Enum.Material.Fabric) makePart(room, "EncostoCadeira", Vector3.new(0.26, 2.3, 1.85), chairPos + Vector3.new(-0.92, 2.95, 0), Color3.fromRGB(32, 36, 44), Enum.Material.Fabric) makePart(room, "ApoioCabecaCadeira", Vector3.new(0.24, 0.55, 1.05), chairPos + Vector3.new(-0.94, 4.35, 0), Color3.fromRGB(42, 47, 56), Enum.Material.Fabric) makePart(room, "BracoCadeiraEsq", Vector3.new(1.3, 0.14, 0.18), chairPos + Vector3.new(-0.2, 2.45, -0.95), metalDesk, Enum.Material.Metal) makePart(room, "BracoCadeiraDir", Vector3.new(1.3, 0.14, 0.18), chairPos + Vector3.new(-0.2, 2.45, 0.95), metalDesk, Enum.Material.Metal)

for idx, zOff in { -2.4, -0.4 } do makePart(room, "BaseMonitor" .. idx, Vector3.new(0.65, 0.08, 0.85), Vector3.new(10.3, 3.15, zOff), metalDesk, Enum.Material.Metal, 0, false) makePart(room, "HasteMonitor" .. idx, Vector3.new(0.16, 0.72, 0.2), Vector3.new(10.45, 3.5, zOff), metalDesk, Enum.Material.Metal, 0, false) local scr = makePart(room, "Monitor_" .. idx, Vector3.new(0.14, 1.35, 2.1), Vector3.new(10.3, 4.25, zOff), Color3.fromRGB(22, 26, 32), Enum.Material.Metal, 0, false) scr.Orientation = Vector3.new(0, idx == 1 and 8 or -8, 0)

local sg = Instance.new("SurfaceGui")
sg.Face = Enum.NormalId.Left
sg.CanvasSize = Vector2.new(320, 200)
sg.LightInfluence = 0
sg.Parent = scr
local screenLbl = Instance.new("TextLabel")
screenLbl.Name = "TextoMonitor"
screenLbl.Size = UDim2.new(1, 0, 1, 0)
screenLbl.BackgroundColor3 = (idx == 1) and Color3.fromRGB(12, 26, 40) or Color3.fromRGB(12, 32, 24)
screenLbl.TextColor3 = (idx == 1) and Color3.fromRGB(115, 200, 255) or Color3.fromRGB(105, 245, 165)
screenLbl.Font = Enum.Font.Code
screenLbl.TextSize = 16
screenLbl.Text = (idx == 1)
	and "BASE DE DADOS MORADORES\n------------------------\nESTADO: ONLINE\nVERIFICAÇÃO BIOMÉTRICA"
	or "SISTEMA DE CONTROLO\n------------------------\nINTERFONE: ATIVO\nCANCELA AUTOMÁTICA"
screenLbl.Parent = sg

end

makePart(room, "TapeteRato", Vector3.new(0.85, 0.03, 2.35), Vector3.new(9.35, 3.12, -1.1), Color3.fromRGB(22, 25, 30), Enum.Material.Fabric, 0, false) makePart(room, "TecladoBase", Vector3.new(0.52, 0.06, 1.42), Vector3.new(9.35, 3.15, -1.45), Color3.fromRGB(34, 38, 46), Enum.Material.Metal, 0, false) makePart(room, "TeclasRelevo", Vector3.new(0.42, 0.04, 1.32), Vector3.new(9.35, 3.19, -1.45), Color3.fromRGB(58, 64, 76), Enum.Material.SmoothPlastic, 0, false) makePart(room, "RatoMesa", Vector3.new(0.34, 0.11, 0.22), Vector3.new(9.35, 3.18, -0.35), Color3.fromRGB(28, 32, 38), Enum.Material.SmoothPlastic, 0, false, true, Enum.PartType.Ball)

makePart(room, "RadioVHF", Vector3.new(0.68, 0.44, 0.88), Vector3.new(10.15, 3.33, 1.15), Color3.fromRGB(28, 32, 38), Enum.Material.Metal, 0, false) makePart(room, "VisorVHF", Vector3.new(0.06, 0.18, 0.42), Vector3.new(9.79, 3.38, 1.15), Color3.fromRGB(85, 225, 130), Enum.Material.Neon, 0, false) makePart(room, "AntenaVHF", Vector3.new(0.06, 0.95, 0.06), Vector3.new(10.32, 3.95, 1.42), Color3.fromRGB(20, 22, 26), Enum.Material.Metal, 0, false)

local mug = makePart(room, "CanecaCafe", Vector3.new(0.36, 0.34, 0.34), Vector3.new(8.55, 3.29, 0.55), Color3.fromRGB(235, 235, 240), Enum.Material.SmoothPlastic, 0, false, true, Enum.PartType.Cylinder) mug.Orientation = Vector3.new(0, 0, 90) local coffeeFill = makePart(room, "LiquidoCafe", Vector3.new(0.04, 0.28, 0.28), Vector3.new(8.55, 3.45, 0.55), Color3.fromRGB(48, 28, 16), Enum.Material.SmoothPlastic, 0, false, true, Enum.PartType.Cylinder) coffeeFill.Orientation = Vector3.new(0, 0, 90)

local penCup = makePart(room, "PortaCanetas", Vector3.new(0.42, 0.28, 0.28), Vector3.new(9.8, 3.32, 2.2), Color3.fromRGB(45, 50, 60), Enum.Material.Metal, 0, false, true, Enum.PartType.Cylinder) penCup.Orientation = Vector3.new(0, 0, 90) makePart(room, "CanetaAzul", Vector3.new(0.05, 0.52, 0.05), Vector3.new(9.78, 3.55, 2.18), Color3.fromRGB(45, 115, 225), Enum.Material.SmoothPlastic, 0, false).Orientation = Vector3.new(10, 0, -12) makePart(room, "CanetaVermelha", Vector3.new(0.05, 0.52, 0.05), Vector3.new(9.83, 3.55, 2.24), Color3.fromRGB(215, 45, 45), Enum.Material.SmoothPlastic, 0, false).Orientation = Vector3.new(-8, 0, 14)

makePart(room, "ConsolaCancelaBase", Vector3.new(1.3, 0.34, 1.8), Vector3.new(9.2, 3.28, -4.3), Color3.fromRGB(28, 32, 38), Enum.Material.Metal, 0, false) local gateBtnPart = makePart(room, "BotaoAbrirCancela", Vector3.new(0.28, 0.65, 0.65), Vector3.new(9.1, 3.52, -4.3), Color3.fromRGB(130, 32, 32), Enum.Material.SmoothPlastic, 0, false, true, Enum.PartType.Cylinder) gateBtnPart.Orientation = Vector3.new(0, 0, 90)

local gateStatusBoard = makePart(room, "PlacaEstadoCancela", Vector3.new(0.12, 0.7, 2.2), Vector3.new(11.35, 5.2, -4.3), Color3.fromRGB(20, 24, 30), Enum.Material.Metal, 0, false) local gateStatusGui = Instance.new("SurfaceGui") gateStatusGui.Name = "StatusGui" gateStatusGui.Face = Enum.NormalId.Left gateStatusGui.CanvasSize = Vector2.new(260, 80) gateStatusGui.Parent = gateStatusBoard local gateStatusLbl = Instance.new("TextLabel") gateStatusLbl.Name = "EstadoCancela" gateStatusLbl.Size = UDim2.new(1, 0, 1, 0) gateStatusLbl.BackgroundTransparency = 1 gateStatusLbl.TextColor3 = Color3.fromRGB(240, 85, 85) gateStatusLbl.Font = Enum.Font.GothamBold gateStatusLbl.TextSize = 24 gateStatusLbl.Text = "CANCELA: BLOQUEADA" gateStatusLbl.Parent = gateStatusGui

local gatePrompt = Instance.new("ProximityPrompt") gatePrompt.Name = "PromptAbrirCancela" gatePrompt.ActionText = "Abrir Cancela" gatePrompt.ObjectText = "Controlo de Entrada [G]" gatePrompt:SetAttribute("LocActionKey", "WORLD_PROMPT_GATE_ACT") gatePrompt:SetAttribute("LocObjectKey", "WORLD_PROMPT_GATE_OBJ") gatePrompt.KeyboardKeyCode = Enum.KeyCode.G gatePrompt.MaxActivationDistance = 12 gatePrompt.RequiresLineOfSight = false gatePrompt.Enabled = false gatePrompt.Parent = gateBtnPart

local folderPart = makePart(room, "PastaDocumentos", Vector3.new(1.45, 0.12, 1.75), Vector3.new(8.7, 3.18, -1.7), Color3.fromRGB(205, 178, 122), Enum.Material.SmoothPlastic, 0, false) makePart(room, "FolhasPasta", Vector3.new(1.36, 0.08, 1.66), Vector3.new(8.7, 3.26, -1.7), Color3.fromRGB(242, 242, 245), Enum.Material.SmoothPlastic, 0, false) local docPrompt = Instance.new("ProximityPrompt") docPrompt.Name = "PromptDocumentos" docPrompt.ActionText = "Histórico do Turno" docPrompt.ObjectText = "Registos Processados [F]" docPrompt:SetAttribute("LocActionKey", "WORLD_PROMPT_DOC_ACT") docPrompt:SetAttribute("LocObjectKey", "WORLD_PROMPT_DOC_OBJ") docPrompt.KeyboardKeyCode = Enum.KeyCode.F docPrompt.MaxActivationDistance = 9 docPrompt.RequiresLineOfSight = false docPrompt.Parent = folderPart

local manualPart = makePart(room, "ManualAnomalias", Vector3.new(1.55, 0.22, 1.95), Vector3.new(7.4, 3.22, 4.1), Color3.fromRGB(175, 38, 44), Enum.Material.SmoothPlastic, 0, false) manualPart.Orientation = Vector3.new(0, -18, 0) local manualStripe = makePart(room, "FaixaManualAnomalias", Vector3.new(1.58, 0.24, 0.32), Vector3.new(7.4, 3.23, 4.1), Color3.fromRGB(240, 195, 75), Enum.Material.Neon, 0, false) manualStripe.Orientation = Vector3.new(0, -18, 0)

local manualPrompt = Instance.new("ProximityPrompt") manualPrompt.Name = "PromptManualAnomalias" manualPrompt.ActionText = "Abrir Guia de Anomalias" manualPrompt.ObjectText = "Manual de Segurança [R]" manualPrompt:SetAttribute("LocActionKey", "WORLD_PROMPT_MAN_ACT") manualPrompt:SetAttribute("LocObjectKey", "WORLD_PROMPT_MAN_OBJ") manualPrompt.KeyboardKeyCode = Enum.KeyCode.R manualPrompt.MaxActivationDistance = 9 manualPrompt.RequiresLineOfSight = false manualPrompt.Parent = manualPart

local lampBase = makePart(room, "BaseCandeeiro", Vector3.new(0.12, 0.62, 0.62), Vector3.new(9.2, 3.17, 1.6), Color3.fromRGB(40, 42, 46), Enum.Material.Metal, 0, false, true, Enum.PartType.Cylinder) lampBase.Orientation = Vector3.new(0, 0, 90) makePart(room, "HasteCandeeiro1", Vector3.new(0.08, 0.72, 0.08), Vector3.new(9.32, 3.55, 1.6), Color3.fromRGB(165, 145, 90), Enum.Material.Metal, 0, false).Orientation = Vector3.new(0, 0, -18) makePart(room, "HasteCandeeiro2", Vector3.new(0.08, 0.68, 0.08), Vector3.new(9.22, 4.10, 1.6), Color3.fromRGB(165, 145, 90), Enum.Material.Metal, 0, false).Orientation = Vector3.new(0, 0, 22) local shade = makePart(room, "CupulaCandeeiro", Vector3.new(0.42, 0.88, 0.88), Vector3.new(9.05, 4.35, 1.6), Color3.fromRGB(32, 95, 65), Enum.Material.SmoothPlastic, 0, false, true, Enum.PartType.Cylinder) shade.Orientation = Vector3.new(0, 0, 75) local warmLight = Instance.new("PointLight") warmLight.Color = Color3.fromRGB(255, 210, 145) warmLight.Brightness = 0.95 warmLight.Range = 10 warmLight.Shadows = false warmLight.Parent = shade

makePart(room, "MolduraQuadroAvisos", Vector3.new(0.14, 3.0, 4.6), Vector3.new(11.42, 6.4, 2.1), Color3.fromRGB(62, 42, 26), Enum.Material.Wood, 0, false) makePart(room, "CorticaQuadro", Vector3.new(0.16, 2.65, 4.25), Vector3.new(11.35, 6.4, 2.1), Color3.fromRGB(166, 126, 82), Enum.Material.Sand, 0, false)

local notesData = { { pos = Vector3.new(11.24, 7.05, 0.75), size = Vector3.new(0.05, 0.62, 0.58), col = Color3.fromRGB(250, 232, 95), rot = 5 }, { pos = Vector3.new(11.24, 6.25, 0.85), size = Vector3.new(0.05, 0.58, 0.55), col = Color3.fromRGB(125, 215, 250), rot = -4 }, { pos = Vector3.new(11.24, 6.85, 1.85), size = Vector3.new(0.05, 0.95, 0.80), col = Color3.fromRGB(240, 238, 230), rot = 2 }, { pos = Vector3.new(11.24, 5.75, 2.05), size = Vector3.new(0.05, 0.62, 0.62), col = Color3.fromRGB(250, 175, 95), rot = -6 }, { pos = Vector3.new(11.24, 6.95, 3.05), size = Vector3.new(0.05, 0.82, 0.72), col = Color3.fromRGB(235, 95, 95), rot = 4 }, { pos = Vector3.new(11.24, 5.85, 3.35), size = Vector3.new(0.05, 0.55, 0.55), col = Color3.fromRGB(165, 240, 145), rot = -3 }, } for i, n in notesData do local note = makePart(room, "PostIt_" .. i, n.size, n.pos, n.col, Enum.Material.SmoothPlastic, 0, false) note.Orientation = Vector3.new(n.rot, 0, 0) makePart(room, "Piones_" .. i, Vector3.new(0.12, 0.12, 0.12), n.pos + Vector3.new(-0.04, n.size.Y * 0.35, 0), Color3.fromRGB(210, 30, 30), Enum.Material.Neon, 0, false, true, Enum.PartType.Ball) end

-- ============================================================================
-- 4.2 PAREDE TRASEIRA, QUADRO ELÉTRICO COM SINALIZAÇÃO LUMINOSA E LATERAL ESQUERDA
-- ============================================================================
makePart(room, "CaixaQuadroEletrico", Vector3.new(2.3, 2.9, 0.32), Vector3.new(-4.5, 5.6, 9.35), Color3.fromRGB(48, 54, 64), Enum.Material.Metal, 0, false) makePart(room, "MolduraQuadroEletrico", Vector3.new(2.0, 2.55, 0.08), Vector3.new(-4.5, 5.6, 9.18), Color3.fromRGB(30, 34, 42), Enum.Material.Metal, 0, false) makePart(room, "VisorVoltagem", Vector3.new(1.5, 0.42, 0.06), Vector3.new(-4.5, 6.55, 9.12), Color3.fromRGB(16, 36, 26), Enum.Material.Neon, 0, false)

-- Placa e marcador luminoso acima do Quadro Elétrico (visível mesmo no escuro)
local breakerSign = makePart(room, "PlacaQuadroEletrico", Vector3.new(2.65, 0.54, 0.14), Vector3.new(-4.5, 7.45, 9.32), Color3.fromRGB(24, 26, 32), Enum.Material.Metal, 0, false) local breakerSignGui = Instance.new("SurfaceGui") breakerSignGui.Name = "GuiPlacaQuadro" breakerSignGui.Face = Enum.NormalId.Front breakerSignGui.CanvasSize = Vector2.new(320, 64) breakerSignGui.LightInfluence = 0 breakerSignGui.Parent = breakerSign

local breakerSignLbl = Instance.new("TextLabel") breakerSignLbl.Name = "TextoQuadroEletrico" breakerSignLbl.Size = UDim2.new(1, 0, 1, 0) breakerSignLbl.BackgroundColor3 = Color3.fromRGB(32, 24, 12) breakerSignLbl.TextColor3 = Color3.fromRGB(255, 215, 85) breakerSignLbl.Font = Enum.Font.GothamBlack breakerSignLbl.TextSize = 22 breakerSignLbl.Text = "⚡ QUADRO ELÉTRICO" breakerSignLbl.Parent = breakerSignGui

local breakerBeacon = makePart(room, "SetaQuadroEletrico", Vector3.new(0.75, 0.38, 0.24), Vector3.new(-4.5, 8.05, 9.25), Color3.fromRGB(255, 195, 55), Enum.Material.Neon, 0, false) local breakerLight = Instance.new("PointLight") breakerLight.Name = "LuzQuadroEletrico" breakerLight.Color = Color3.fromRGB(255, 195, 65) breakerLight.Brightness = 0.85 breakerLight.Range = 14 breakerLight.Shadows = false breakerLight.Parent = breakerBeacon

local breakerBillboard = Instance.new("BillboardGui") breakerBillboard.Name = "MarcadorQuadroEletrico" breakerBillboard.Adornee = breakerBeacon breakerBillboard.Size = UDim2.new(0, 84, 0, 34) breakerBillboard.StudsOffset = Vector3.new(0, 0.45, 0) breakerBillboard.MaxDistance = 35 breakerBillboard.AlwaysOnTop = false breakerBillboard.Parent = breakerBeacon

local breakerArrowLbl = Instance.new("TextLabel") breakerArrowLbl.Size = UDim2.new(1, 0, 1, 0) breakerArrowLbl.BackgroundTransparency = 1 breakerArrowLbl.TextColor3 = Color3.fromRGB(255, 220, 90) breakerArrowLbl.TextStrokeTransparency = 0.2 breakerArrowLbl.Font = Enum.Font.GothamBlack breakerArrowLbl.TextScaled = true breakerArrowLbl.Text = "⚡ ▼" breakerArrowLbl.Parent = breakerBillboard

for dIdx = 1, 4 do local xD = -5.1 + (dIdx - 1) * 0.4 makePart(room, "Disjuntor_" .. dIdx, Vector3.new(0.24, 0.45, 0.12), Vector3.new(xD, 5.95, 9.12), Color3.fromRGB(20, 22, 26), Enum.Material.Metal, 0, false) makePart(room, "LedDisjuntor_" .. dIdx, Vector3.new(0.12, 0.08, 0.06), Vector3.new(xD, 6.22, 9.10), Color3.fromRGB(65, 235, 115), Enum.Material.Neon, 0, false) end local breakerBtn = makePart(room, "AlavancaDisjuntor", Vector3.new(0.85, 0.36, 0.24), Vector3.new(-4.5, 5.05, 9.08), Color3.fromRGB(55, 225, 95), Enum.Material.Neon, 0, false) local breakerPrompt = Instance.new("ProximityPrompt") breakerPrompt.Name = "PromptDisjuntor" breakerPrompt.HoldDuration = 2 breakerPrompt.ActionText = "Religar Energia (manter)" breakerPrompt.ObjectText = "Quadro Elétrico [E]" breakerPrompt:SetAttribute("LocActionKey", "WORLD_PROMPT_BRK_ACT") breakerPrompt:SetAttribute("LocObjectKey", "WORLD_PROMPT_BRK_OBJ") breakerPrompt.KeyboardKeyCode = Enum.KeyCode.E breakerPrompt.MaxActivationDistance = 9 breakerPrompt.RequiresLineOfSight = false breakerPrompt.Enabled = false breakerPrompt.Parent = breakerBtn

makePart(room, "ArmarioCafe", Vector3.new(4.3, 2.65, 1.8), Vector3.new(2.5, 1.32, 8.6), Color3.fromRGB(64, 46, 34), Enum.Material.Wood) makePart(room, "TampoGranitoCafe", Vector3.new(4.45, 0.18, 1.92), Vector3.new(2.5, 2.72, 8.6), Color3.fromRGB(32, 35, 42), Enum.Material.Slate) for pIdx, xDoor in { 1.45, 3.55 } do makePart(room, "PortaArmarioCafe_" .. pIdx, Vector3.new(1.85, 2.25, 0.1), Vector3.new(xDoor, 1.32, 7.68), Color3.fromRGB(78, 56, 42), Enum.Material.Wood, 0, false) makePart(room, "PuxadorCafe_" .. pIdx, Vector3.new(0.08, 0.45, 0.1), Vector3.new(xDoor + (pIdx == 1 and 0.72 or -0.72), 1.45, 7.60), Color3.fromRGB(190, 195, 205), Enum.Material.Metal, 0, false) end

makePart(room, "MaquinaCafeCorpo", Vector3.new(1.15, 1.25, 1.05), Vector3.new(1.5, 3.42, 8.65), Color3.fromRGB(26, 28, 34), Enum.Material.Metal, 0, false) makePart(room, "MaquinaCafeInox", Vector3.new(1.05, 0.55, 0.12), Vector3.new(1.5, 3.75, 8.10), Color3.fromRGB(185, 192, 202), Enum.Material.Metal, 0, false) makePart(room, "MaquinaCafeBandeja", Vector3.new(1.08, 0.14, 0.45), Vector3.new(1.5, 2.88, 8.0), Color3.fromRGB(165, 172, 182), Enum.Material.DiamondPlate, 0, false) makePart(room, "DepositoAguaCafe", Vector3.new(0.32, 0.95, 0.85), Vector3.new(2.15, 3.35, 8.65), Color3.fromRGB(115, 190, 240), Enum.Material.Glass, 0.4, false) local cupStack = makePart(room, "PilhaCopos", Vector3.new(0.62, 0.26, 0.26), Vector3.new(2.55, 3.12, 8.4), Color3.fromRGB(240, 240, 244), Enum.Material.SmoothPlastic, 0, false, true, Enum.PartType.Cylinder) cupStack.Orientation = Vector3.new(0, 0, 90)

makePart(room, "BaseDispensadorAgua", Vector3.new(1.05, 2.6, 1.05), Vector3.new(3.85, 1.3, 8.55), Color3.fromRGB(215, 220, 228), Enum.Material.SmoothPlastic) makePart(room, "TorneiraFria", Vector3.new(0.12, 0.14, 0.18), Vector3.new(3.68, 2.15, 7.98), Color3.fromRGB(45, 135, 235), Enum.Material.SmoothPlastic, 0, false) makePart(room, "TorneiraQuente", Vector3.new(0.12, 0.14, 0.18), Vector3.new(4.02, 2.15, 7.98), Color3.fromRGB(225, 55, 55), Enum.Material.SmoothPlastic, 0, false) local waterJug = makePart(room, "GarrafaoAgua", Vector3.new(1.35, 0.88, 0.88), Vector3.new(3.85, 3.28, 8.55), Color3.fromRGB(95, 175, 235), Enum.Material.Glass, 0.35, false, true, Enum.PartType.Cylinder) waterJug.Orientation = Vector3.new(0, 0, 90)

makePart(room, "ArquivadorCorpo", Vector3.new(2.1, 5.2, 2.2), Vector3.new(-10.2, 2.6, 3.6), Color3.fromRGB(72, 79, 90), Enum.Material.Metal) for g = 1, 4 do local yG = 0.72 + (g - 1) * 1.22 makePart(room, "GavetaArq_" .. g, Vector3.new(0.1, 1.05, 1.95), Vector3.new(-9.12, yG, 3.6), Color3.fromRGB(86, 94, 108), Enum.Material.Metal, 0, false) makePart(room, "PuxadorArq_" .. g, Vector3.new(0.12, 0.12, 0.65), Vector3.new(-9.02, yG + 0.15, 3.6), Color3.fromRGB(205, 212, 222), Enum.Material.Metal, 0, false) makePart(room, "EtiquetaArq_" .. g, Vector3.new(0.06, 0.22, 0.45), Vector3.new(-9.05, yG + 0.36, 3.6), Color3.fromRGB(240, 240, 244), Enum.Material.SmoothPlastic, 0, false) end

makePart(room, "CacifoCorpo", Vector3.new(2.1, 6.8, 2.8), Vector3.new(-10.2, 3.4, 6.7), Color3.fromRGB(58, 65, 76), Enum.Material.Metal) for cIdx, zCac in { 6.0, 7.4 } do makePart(room, "PortaCacifo_" .. cIdx, Vector3.new(0.1, 6.4, 1.25), Vector3.new(-9.12, 3.4, zCac), Color3.fromRGB(70, 78, 92), Enum.Material.Metal, 0, false) makePart(room, "FechaduraCacifo_" .. cIdx, Vector3.new(0.12, 0.35, 0.18), Vector3.new(-9.04, 3.55, zCac + 0.42), Color3.fromRGB(195, 202, 212), Enum.Material.Metal, 0, false) for v = 1, 3 do makePart(room, string.format("VentCacifo_%d_%d", cIdx, v), Vector3.new(0.06, 0.08, 0.72), Vector3.new(-9.06, 5.4 + v * 0.24, zCac), Color3.fromRGB(24, 28, 34), Enum.Material.Metal, 0, false) end end

local shelfX, shelfZ = -7.6, 8.7 for _, xPost in { shelfX - 1.65, shelfX + 1.65 } do for _, zPost in { shelfZ - 0.65, shelfZ + 0.65 } do makePart(room, "PosteEstante", Vector3.new(0.16, 6.2, 0.16), Vector3.new(xPost, 3.1, zPost), Color3.fromRGB(40, 45, 54), Enum.Material.Metal) end end local binderColors = { Color3.fromRGB(42, 95, 165), Color3.fromRGB(165, 45, 48), Color3.fromRGB(38, 125, 75), Color3.fromRGB(185, 145, 45), Color3.fromRGB(55, 62, 74), } for pLevel = 1, 4 do local yShelf = 0.6 + (pLevel - 1) * 1.75 makePart(room, "Prateleira" .. pLevel, Vector3.new(3.5, 0.14, 1.45), Vector3.new(shelfX, yShelf, shelfZ), Color3.fromRGB(64, 70, 82), Enum.Material.Metal) if pLevel < 4 then for b = 1, 6 do local bCol = binderColors[(pLevel + b) % #binderColors + 1] makePart(room, string.format("Dossier_%d_%d", pLevel, b), Vector3.new(0.32, 1.15, 0.95), Vector3.new(shelfX - 1.25 + (b - 1) * 0.42, yShelf + 0.65, shelfZ - 0.1), bCol, Enum.Material.SmoothPlastic, 0, false) end end end

-- ============================================================================
-- 5. CENÁRIO EXTERIOR, CANCELA E PÓRTICO VISÍVEL DE DENTRO DA SALA (PT/EN/ES)
-- ============================================================================
makePart(exterior, "TerrenoBaseGlobal", Vector3.new(420, 0.6, 260), Vector3.new(0, -0.35, -10), Color3.fromRGB(26, 32, 28), Enum.Material.Grass) makePart(exterior, "PatioAtrasGuarita", Vector3.new(160, 0.4, 75), Vector3.new(0, -0.05, 34), Color3.fromRGB(38, 42, 48), Enum.Material.Concrete)

makePart(exterior, "PasseioGuarita", Vector3.new(340, 0.5, 9.5), Vector3.new(0, 0.10, -14.8), Color3.fromRGB(92, 98, 106), Enum.Material.Concrete) makePart(exterior, "LancilGuarita", Vector3.new(340, 0.55, 0.45), Vector3.new(0, 0.12, -19.5), Color3.fromRGB(130, 135, 142), Enum.Material.Concrete)

-- Marquise e projetor exterior na entrada da guarita (garante nitidez do visitante e passeio)
makePart(exterior, "MarquiseEntrada", Vector3.new(7.4, 0.35, 3.2), Vector3.new(0, 8.75, -11.9), Color3.fromRGB(32, 36, 44), Enum.Material.Metal) local porchLamp = makePart(exterior, "LuzEntradaExterior", Vector3.new(5.6, 0.16, 1.4), Vector3.new(0, 8.5, -11.9), Color3.fromRGB(255, 240, 205), Enum.Material.Neon, 0, false) local porchSpot = Instance.new("SpotLight") porchSpot.Face = Enum.NormalId.Bottom porchSpot.Angle = 120 porchSpot.Range = 30 porchSpot.Brightness = 3.2 porchSpot.Color = Color3.fromRGB(255, 232, 188) porchSpot.Shadows = false porchSpot.Parent = porchLamp

local porchFill = Instance.new("PointLight") porchFill.Color = Color3.fromRGB(240, 225, 195) porchFill.Brightness = 1.35 porchFill.Range = 22 porchFill.Shadows = false porchFill.Parent = porchLamp

for _, bx in { -14, -8.5, -4.5, 4.5, 8.5, 14 } do makePart(exterior, "BalizadorBase_" .. bx, Vector3.new(0.35, 2.1, 0.35), Vector3.new(bx, 1.4, -18.8), Color3.fromRGB(35, 38, 44), Enum.Material.Metal) makePart(exterior, "BalizadorFaixa_" .. bx, Vector3.new(0.38, 0.35, 0.38), Vector3.new(bx, 2.1, -18.8), Color3.fromRGB(225, 180, 35), Enum.Material.SmoothPlastic) end

makePart(exterior, "RuaAsfalto", Vector3.new(340, 0.4, 18.5), Vector3.new(0, 0.0, -28.7), Color3.fromRGB(34, 38, 44), Enum.Material.Asphalt)

for i = -3, 3, 2 do makePart(exterior, "FaixaPassadeira_" .. i, Vector3.new(1.2, 0.06, 15.2), Vector3.new(i * 1.45, 0.22, -28.7), Color3.fromRGB(220, 225, 230), Enum.Material.SmoothPlastic, 0, false) end for xDash = -150, 150, 10 do if math.abs(xDash) > 7 then makePart(exterior, "LinhaAmarela_" .. xDash, Vector3.new(4.5, 0.06, 0.35), Vector3.new(xDash, 0.22, -28.7), Color3.fromRGB(225, 185, 55), Enum.Material.SmoothPlastic, 0, false) end end

makePart(exterior, "IlhaCancela", Vector3.new(2.2, 0.4, 2.2), Vector3.new(7.5, 0.35, -19.8), Color3.fromRGB(120, 125, 132), Enum.Material.Concrete) makePart(exterior, "CaixaCancela", Vector3.new(1.2, 3.6, 1.2), Vector3.new(7.5, 2.2, -19.8), Color3.fromRGB(225, 165, 25), Enum.Material.Metal) makePart(exterior, "ApoioOpostoCancela", Vector3.new(0.9, 3.1, 0.9), Vector3.new(7.5, 1.75, -36.8), Color3.fromRGB(54, 60, 68), Enum.Material.Metal) makePart(exterior, "SemaforoCancela", Vector3.new(0.6, 0.6, 0.6), Vector3.new(7.5, 4.3, -19.8), Color3.fromRGB(235, 45, 45), Enum.Material.Neon, 0, false)

local gatePivot = makePart(exterior, "PivotCancela", Vector3.new(0.45, 0.45, 0.45), Vector3.new(7.5, 3.2, -20.4), Color3.fromRGB(40, 40, 40), Enum.Material.Metal, 0, false, true)

for s = 1, 8 do local segLen = 2.0 local zCenter = -20.4 - (s - 0.5) * segLen local isRed = (s % 2 == 1) local seg = makePart( exterior, "HasteCancela_" .. s, Vector3.new(0.24, 0.28, segLen), Vector3.new(7.5, 3.2, zCenter), isRed and Color3.fromRGB(220, 40, 40) or Color3.fromRGB(240, 242, 245), Enum.Material.SmoothPlastic, 0, false, false ) seg.Massless = true local w = Instance.new("WeldConstraint") w.Part0 = gatePivot w.Part1 = seg w.Parent = seg end

makePart(exterior, "PasseioPredio", Vector3.new(340, 0.5, 9.5), Vector3.new(0, 0.10, -42.4), Color3.fromRGB(92, 98, 106), Enum.Material.Concrete)

makePart(exterior, "PilarPorticoCondoEsq", Vector3.new(3.0, 11.5, 3.0), Vector3.new(25, 5.75, -18.5), Color3.fromRGB(78, 82, 92), Enum.Material.Brick) makePart(exterior, "PilarPorticoCondoDir", Vector3.new(3.0, 11.5, 3.0), Vector3.new(25, 5.75, -38.5), Color3.fromRGB(78, 82, 92), Enum.Material.Brick) local porticoViga = makePart(exterior, "VigaPorticoCondo", Vector3.new(3.6, 2.6, 23.5), Vector3.new(25, 9.8, -28.5), Color3.fromRGB(20, 24, 32), Enum.Material.Metal)

local function attachPorticoSignFace(face: Enum.NormalId) local sg = Instance.new("SurfaceGui") sg.Name = "LetreiroPortico_" .. face.Name sg.Face = face sg.CanvasSize = Vector2.new(720, 96) sg.LightInfluence = 0 sg.MaxDistance = 500 sg.Parent = porticoViga

local lbl = Instance.new("TextLabel")
lbl.Name = "TextoPortico"
lbl.Size = UDim2.new(1, 0, 1, 0)
lbl.BackgroundTransparency = 1
lbl.TextColor3 = Color3.fromRGB(252, 218, 122)
lbl.TextStrokeTransparency = 0.25
lbl.Font = Enum.Font.GothamBlack
lbl.TextSize = 27
lbl.Text = "CONDOMÍNIO VALE SERENO • RESIDENTES"
lbl.Parent = sg

end attachPorticoSignFace(Enum.NormalId.Left) attachPorticoSignFace(Enum.NormalId.Back)

local porticoLuz = makePart(exterior, "LuzPorticoCondo", Vector3.new(2.0, 0.22, 18), Vector3.new(25, 8.35, -28.5), Color3.fromRGB(255, 232, 185), Enum.Material.Neon, 0, false) local porticoPL = Instance.new("PointLight") porticoPL.Color = Color3.fromRGB(255, 225, 175) porticoPL.Brightness = 2.6 porticoPL.Range = 34 porticoPL.Shadows = false porticoPL.Parent = porticoLuz

makePart(exterior, "ParedeTunelCondoEsq", Vector3.new(46, 16, 4), Vector3.new(58, 8, -17.5), Color3.fromRGB(52, 56, 66), Enum.Material.Concrete) makePart(exterior, "ParedeTunelCondoDir", Vector3.new(46, 16, 4), Vector3.new(58, 8, -39.5), Color3.fromRGB(52, 56, 66), Enum.Material.Concrete) makePart(exterior, "TectoTunelCondo", Vector3.new(46, 24, 26), Vector3.new(58, 28, -28.5), Color3.fromRGB(62, 66, 76), Enum.Material.Brick) makePart(exterior, "FundoEscuroGaragem", Vector3.new(2, 15, 22), Vector3.new(80, 7.5, -28.5), Color3.fromRGB(8, 10, 14), Enum.Material.SmoothPlastic)

makePart(exterior, "PredioCondominio", Vector3.new(88, 38, 14), Vector3.new(-6, 19, -53), Color3.fromRGB(62, 66, 76), Enum.Material.Brick) makePart(exterior, "AlaOesteCondominio", Vector3.new(55, 34, 16), Vector3.new(-76, 17, -54), Color3.fromRGB(54, 58, 68), Enum.Material.Concrete) makePart(exterior, "TorreEntradaCondo", Vector3.new(48, 42, 28), Vector3.new(58, 21, -54), Color3.fromRGB(58, 62, 72), Enum.Material.Brick)

for row = 1, 3 do for col = -12, 11 do if col ~= 0 then local lit = ((row + col) % 2 == 0) makePart( exterior, string.format("JanelaPredio_%d_%d", row, col), Vector3.new(3.4, 3.8, 0.3), Vector3.new(col * 6.8, 6.5 + row * 7.2, -45.9), lit and Color3.fromRGB(245, 215, 145) or Color3.fromRGB(26, 32, 42), lit and Enum.Material.Neon or Enum.Material.Glass, 0, false ) end end end

for idx, xLamp in { -85, -62, -38, -10.5, 10.5, 21, 38 } do
	makePart(exterior, "PosteRua_" .. idx, Vector3.new(0.45, 14, 0.45), Vector3.new(xLamp, 7.0, -18.8), Color3.fromRGB(32, 35, 40), Enum.Material.Metal)
	makePart(exterior, "BracoPoste_" .. idx, Vector3.new(0.3, 0.3, 3.2), Vector3.new(xLamp, 13.8, -20.1), Color3.fromRGB(32, 35, 40), Enum.Material.Metal)
	local foco = makePart(exterior, "FocoPoste_" .. idx, Vector3.new(1.2, 0.25, 1.6), Vector3.new(xLamp, 13.65, -21.3), Color3.fromRGB(165, 145, 110), Enum.Material.Neon, 0, false)
	if math.abs(xLamp) <= 38 then
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Bottom
		sl.Angle = 68
		sl.Range = 24
		sl.Brightness = (math.abs(xLamp) < 15) and 0.75 or 0.45
		sl.Color = Color3.fromRGB(225, 195, 145)
		sl.Shadows = true
		sl.Parent = foco
	end
end

for _, tx in { -55, -42, -28, -18, -11, 13, 20 } do makePart(exterior, "Canteiro_" .. tx, Vector3.new(3.2, 0.5, 3.2), Vector3.new(tx, 0.55, -41.5), Color3.fromRGB(55, 58, 64), Enum.Material.Concrete) makePart(exterior, "Tronco_" .. tx, Vector3.new(0.8, 5.5, 0.8), Vector3.new(tx, 3.2, -41.5), Color3.fromRGB(68, 48, 34), Enum.Material.Wood) makePart(exterior, "Copa_" .. tx, Vector3.new(4.8, 4.5, 4.8), Vector3.new(tx, 7.2, -41.5), Color3.fromRGB(28, 54, 38), Enum.Material.Grass) end

makePart(exterior, "MuroPerimetroTras", Vector3.new(180, 9, 1.5), Vector3.new(0, 4.5, 58), Color3.fromRGB(50, 54, 62), Enum.Material.Concrete) makePart(exterior, "MuroPerimetroEsq", Vector3.new(1.5, 9, 80), Vector3.new(-75, 4.5, 22), Color3.fromRGB(50, 54, 62), Enum.Material.Concrete) makePart(exterior, "MuroPerimetroDir", Vector3.new(1.5, 9, 80), Vector3.new(75, 4.5, 22), Color3.fromRGB(50, 54, 62), Enum.Material.Concrete) makePart(exterior, "EdificioApoioTras", Vector3.new(46, 22, 18), Vector3.new(-28, 11, 44), Color3.fromRGB(48, 52, 62), Enum.Material.Brick) makePart(exterior, "GaragemSeguranca", Vector3.new(32, 12, 16), Vector3.new(28, 6, 44), Color3.fromRGB(44, 48, 56), Enum.Material.Concrete)

for _, xBack in { -42, -30, -18, 18, 34 } do makePart(exterior, "ArvoreTras_" .. xBack, Vector3.new(1.0, 6.5, 1.0), Vector3.new(xBack, 3.2, 24), Color3.fromRGB(62, 44, 32), Enum.Material.Wood) makePart(exterior, "CopaTras_" .. xBack, Vector3.new(6.0, 5.2, 6.0), Vector3.new(xBack, 8.2, 24), Color3.fromRGB(24, 48, 34), Enum.Material.Grass) end

makePart(exterior, "PortaoAvenidaEsq", Vector3.new(18, 28, 70), Vector3.new(-125, 14, -28), Color3.fromRGB(36, 40, 48), Enum.Material.Concrete)

-- SV-L4: Replicação em lote única para os clientes
room.Parent = Workspace exterior.Parent = Workspace

-- SV-L5: Desconecta ligação de DescendantAdded após a carga inicial do mapa
task.delay(5, function() if soundConn then soundConn:Disconnect() soundConn = nil end end)

Lighting.ClockTime = 1.5
Lighting.Brightness = 0.92
Lighting.ExposureCompensation = 0
Lighting.Ambient = Color3.fromRGB(68, 74, 86)
Lighting.OutdoorAmbient = Color3.fromRGB(58, 66, 80)
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.6

print("[MapSetup] ✅ Guarita realista, iluminação exterior/quadro elétrico, pórtico e manual [R] carregados")
