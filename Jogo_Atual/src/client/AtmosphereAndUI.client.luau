--!strict
-- ============================================================================
-- AtmosphereAndUI.client.luau (StarterPlayerScripts.Client)
-- Ambiente, Som de Fundo Configurável, Alertas e Localização do Mundo 3D
-- ============================================================================

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared", 15)
local Localization = require(Shared:WaitForChild("Localization")) :: any

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
local evtVisitorArrived = Remotes:WaitForChild("VisitorArrived", 15) :: RemoteEvent
local evtShiftAlert = Remotes:WaitForChild("ShiftAlert", 15) :: RemoteEvent
local evtGateState = Remotes:WaitForChild("GateState", 15) :: RemoteEvent

-- ============================================================================
-- FLAGS DE AMBIENTE SONORO (CONFIGURÁVEIS NO TOPO)
-- ============================================================================
local ENABLE_WIND_BED = false
local ENABLE_RAIN_BED = true
local ENABLE_PADS = false
local ENABLE_MELODY = true

local COLOR_COLD_TINT = Color3.fromRGB(210, 222, 238)

local AUDIO_PAD_LOOP = "rbxasset://sounds/impact_water.mp3"
local AUDIO_RAIN_LOOP = "rbxasset://sounds/impact_water.mp3"
local AUDIO_WIND_LOOP = "rbxasset://sounds/wind.mp3"
local AUDIO_AMBIENT_KEY = "rbxasset://sounds/electronicpingshort.wav"
local AUDIO_FOOTSTEPS = "rbxasset://sounds/action_footsteps_plastic.mp3"
local AUDIO_DOOR_KNOCKS = "rbxasset://sounds/switch.wav"
local AUDIO_LENS_CLICK = "rbxasset://sounds/button.wav"

local depthOfField: DepthOfFieldEffect? = nil
local cinematicBloom: BloomEffect? = nil
local rainEmitterRef: ParticleEmitter? = nil
local splashEmitterRef: ParticleEmitter? = nil
local dustEmitterRef: ParticleEmitter? = nil

local windBedRef: Sound? = nil
local rainBedRef: Sound? = nil
local padLayer1Ref: Sound? = nil
local padLayer2Ref: Sound? = nil
local sndLensShutter: Sound? = nil

local function isMuted(): boolean
	return localPlayer:GetAttribute("Muted") == true
end

local function getLang(): string
	return (localPlayer:GetAttribute("Lang") :: string?) or "PT"
end

local function tr(key: string, ...: any): string
	return Localization.get(getLang(), key, ...)
end

-- ============================================================================
-- CONTROLO GLOBAL DE SILÊNCIO AMBIENTE (FONTE ÚNICA: LocalPlayer:GetAttribute("Muted"))
-- ============================================================================
local function syncMuteVolumes(muted: boolean)
	if windBedRef then
		windBedRef.Volume = (ENABLE_WIND_BED and not muted) and 0.14 or 0
	end
	if rainBedRef then
		rainBedRef.Volume = (ENABLE_RAIN_BED and not muted) and 0.032 or 0
	end
	if padLayer1Ref then
		padLayer1Ref.Volume = (ENABLE_PADS and not muted) and 0.05 or 0
	end
	if padLayer2Ref then
		padLayer2Ref.Volume = (ENABLE_PADS and not muted) and 0.035 or 0
	end

	for _, s in SoundService:GetDescendants() do
		if s:IsA("Sound") and s ~= windBedRef and s ~= rainBedRef and s ~= padLayer1Ref and s ~= padLayer2Ref then
			if muted then
				if s:GetAttribute("OrigVol") == nil then
					s:SetAttribute("OrigVol", s.Volume)
				end
				s.Volume = 0
			else
				local orig = s:GetAttribute("OrigVol")
				if type(orig) == "number" then
					s.Volume = orig
				end
			end
		end
	end
end

local function applyGlobalMuteState(muted: boolean)
	if (localPlayer:GetAttribute("Muted") == true) ~= muted then
		localPlayer:SetAttribute("Muted", muted)
	end
	syncMuteVolumes(muted)
end

localPlayer:GetAttributeChangedSignal("Muted"):Connect(function()
	syncMuteVolumes(isMuted())
end)

_G.SetAmbientMuted = applyGlobalMuteState
_G.ToggleAmbientMute = function()
	applyGlobalMuteState(not isMuted())
end

local function setupCinematicLighting()
	Lighting.Ambient = Color3.fromRGB(18, 21, 28)
	Lighting.OutdoorAmbient = Color3.fromRGB(10, 13, 20)
	Lighting.Brightness = 0.18
	Lighting.ExposureCompensation = -0.35
	Lighting.ShadowSoftness = 0.35
	Lighting.EnvironmentDiffuseScale = 0.25
	Lighting.EnvironmentSpecularScale = 0.25

	local cc = Lighting:FindFirstChild("AtmosphereColorCorrection") :: ColorCorrectionEffect?
	if not cc then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "AtmosphereColorCorrection"
		cc.Parent = Lighting
	end
	cc.Brightness = -0.04
	cc.Contrast = 0.18
	cc.Saturation = -0.28
	cc.TintColor = Color3.fromRGB(185, 202, 228)

	local dof = Lighting:FindFirstChild("CinematicDepthOfField") :: DepthOfFieldEffect?
	if not dof then
		dof = Instance.new("DepthOfFieldEffect")
		dof.Name = "CinematicDepthOfField"
		dof.Parent = Lighting
	end
	depthOfField = dof
	dof.FarIntensity = 0.45
	dof.FocusDistance = 16.0
	dof.InFocusRadius = 14.0
	dof.NearIntensity = 0.0
	dof.Enabled = false

	local bloom = Lighting:FindFirstChild("CinematicAtmosphereBloom") :: BloomEffect?
	if not bloom then
		bloom = Instance.new("BloomEffect")
		bloom.Name = "CinematicAtmosphereBloom"
		bloom.Parent = Lighting
	end
	cinematicBloom = bloom
	cinematicBloom.Intensity = 0.12
	cinematicBloom.Size = 12
	cinematicBloom.Threshold = 2.4

	-- Nevoeiro denso logo após a porta para obscurecer a rua
	Lighting.FogStart = 12
	Lighting.FogEnd = 52
	Lighting.FogColor = Color3.fromRGB(6, 8, 13)
end

_G.ApplyGraphicsPreset = function(level: string)
	local mode = string.upper(level or "MEDIUM")
	if mode == "LOW" then
		Lighting.GlobalShadows = false
		Lighting.ExposureCompensation = -0.50
		if depthOfField then depthOfField.Enabled = false end
		if cinematicBloom then cinematicBloom.Enabled = false end
		if rainEmitterRef then rainEmitterRef.Rate = 95 end
		if splashEmitterRef then splashEmitterRef.Rate = 25 end
		if dustEmitterRef then dustEmitterRef.Enabled = false end
	elseif mode == "HIGH" then
		Lighting.GlobalShadows = true
		Lighting.ExposureCompensation = -0.35
		if depthOfField then depthOfField.Enabled = true end
		if cinematicBloom then cinematicBloom.Enabled = true end
		if rainEmitterRef then rainEmitterRef.Rate = 450 end
		if splashEmitterRef then splashEmitterRef.Rate = 130 end
		if dustEmitterRef then
			dustEmitterRef.Enabled = true
			dustEmitterRef.Rate = 35
		end
	else
		Lighting.GlobalShadows = true
		Lighting.ExposureCompensation = -0.35
		if depthOfField then depthOfField.Enabled = false end
		if cinematicBloom then cinematicBloom.Enabled = true end
		if rainEmitterRef then rainEmitterRef.Rate = 240 end
		if splashEmitterRef then splashEmitterRef.Rate = 65 end
		if dustEmitterRef then
			dustEmitterRef.Enabled = true
			dustEmitterRef.Rate = 18
		end
	end
end

local function setupAtmosphericParticles(room: Model)
	local rainPart = Instance.new("Part")
	rainPart.Name = "EmissorChuvaExterior"
	rainPart.Size = Vector3.new(150, 1, 110)
	rainPart.CFrame = CFrame.new(0, 26, -15)
	rainPart.Anchored = true
	rainPart.CanCollide = false
	rainPart.Transparency = 1
	rainPart.Parent = room

	local rainEmitter = Instance.new("ParticleEmitter")
	rainEmitter.Name = "ChuvaGotas"
	rainEmitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rainEmitter.Rate = 240
	rainEmitter.Lifetime = NumberRange.new(0.45, 0.65)
	rainEmitter.Speed = NumberRange.new(70, 95)
	rainEmitter.EmissionDirection = Enum.NormalId.Bottom
	rainEmitter.SpreadAngle = Vector2.new(4, 4)
	rainEmitter.Acceleration = Vector3.new(-3, -145, -2)
	rainEmitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.35) })
	rainEmitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
	rainEmitter.Color = ColorSequence.new(Color3.fromRGB(195, 220, 250))
	rainEmitter.Parent = rainPart
	rainEmitterRef = rainEmitter

	local splashPart = Instance.new("Part")
	splashPart.Name = "EmissorSalpicosChuva"
	splashPart.Size = Vector3.new(130, 0.1, 80)
	splashPart.CFrame = CFrame.new(0, 0.4, -20)
	splashPart.Anchored = true
	splashPart.CanCollide = false
	splashPart.Transparency = 1
	splashPart.Parent = room

	local splashEmitter = Instance.new("ParticleEmitter")
	splashEmitter.Name = "SalpicosChao"
	splashEmitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	splashEmitter.Rate = 65
	splashEmitter.Lifetime = NumberRange.new(0.12, 0.22)
	splashEmitter.Speed = NumberRange.new(3, 6)
	splashEmitter.EmissionDirection = Enum.NormalId.Top
	splashEmitter.SpreadAngle = Vector2.new(65, 65)
	splashEmitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 0.35) })
	splashEmitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	splashEmitter.Color = ColorSequence.new(Color3.fromRGB(210, 230, 255))
	splashEmitter.Parent = splashPart
	splashEmitterRef = splashEmitter

	local dustPart = Instance.new("Part")
	dustPart.Name = "EmissorPoSala"
	dustPart.Size = Vector3.new(20, 7, 16)
	dustPart.CFrame = CFrame.new(0, 5, 0)
	dustPart.Anchored = true
	dustPart.CanCollide = false
	dustPart.Transparency = 1
	dustPart.Parent = room

	local dustEmitter = Instance.new("ParticleEmitter")
	dustEmitter.Name = "ParticulasPo"
	dustEmitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	dustEmitter.Rate = 18
	dustEmitter.Lifetime = NumberRange.new(8, 14)
	dustEmitter.Speed = NumberRange.new(0.1, 0.3)
	dustEmitter.SpreadAngle = Vector2.new(180, 180)
	dustEmitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.02),
		NumberSequenceKeypoint.new(0.5, 0.05),
		NumberSequenceKeypoint.new(1, 0.02),
	})
	dustEmitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.55),
		NumberSequenceKeypoint.new(0.7, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	dustEmitter.Color = ColorSequence.new(Color3.fromRGB(245, 235, 205))
	dustEmitter.Parent = dustPart
	dustEmitterRef = dustEmitter
end

local function createFilteredPad(name: string, pitch: number, baseVolume: number): Sound
	local pad = Instance.new("Sound")
	pad.Name = name
	pad.SoundId = AUDIO_PAD_LOOP
	pad.Looped = true
	pad.PlaybackSpeed = pitch
	pad.Volume = (ENABLE_PADS and not isMuted()) and baseVolume or 0
	pad:SetAttribute("OrigVol", baseVolume)
	pad.Parent = SoundService

	local eq = Instance.new("EqualizerSoundEffect")
	eq.HighGain = -28
	eq.MidGain = -10
	eq.LowGain = 5
	eq.Parent = pad

	local rev = Instance.new("ReverbSoundEffect")
	rev.DecayTime = 8.5
	rev.Density = 0.95
	rev.Diffusion = 0.95
	rev.WetLevel = 3
	rev.Parent = pad

	pcall(function() pad:Play() end)
	return pad
end

local function playSoftMelodicNote(pitch: number)
	if not ENABLE_MELODY or isMuted() then
		return
	end

	local note = Instance.new("Sound")
	note.Name = "NotaAmbiente"
	note.SoundId = AUDIO_AMBIENT_KEY
	note.Volume = 0
	note.PlaybackSpeed = pitch
	note.Parent = SoundService

	local eq = Instance.new("EqualizerSoundEffect")
	eq.HighGain = -24
	eq.MidGain = -5
	eq.LowGain = 4
	eq.Parent = note

	local rev = Instance.new("ReverbSoundEffect")
	rev.DecayTime = 9.0
	rev.Density = 0.95
	rev.Diffusion = 1.0
	rev.WetLevel = 4
	rev.Parent = note

	pcall(function() note:Play() end)
	TweenService:Create(note, TweenInfo.new(0.45, Enum.EasingStyle.Sine), { Volume = 0.095 }):Play()

	task.delay(0.65, function()
		if note and note.Parent then
			TweenService:Create(note, TweenInfo.new(1.8, Enum.EasingStyle.Sine), { Volume = 0 }):Play()
		end
	end)
	Debris:AddItem(note, 4.5)
end

local function setupMysteriousAmbientAudio()
	local muted = isMuted()

	local windBed = Instance.new("Sound")
	windBed.Name = "VentoNoturnoAmbiente"
	windBed.SoundId = ENABLE_WIND_BED and AUDIO_WIND_LOOP or ""
	windBed.Looped = true
	windBed.Volume = (ENABLE_WIND_BED and not muted) and 0.14 or 0
	windBed:SetAttribute("OrigVol", 0.14)
	windBed.Parent = SoundService
	windBedRef = windBed
	if ENABLE_WIND_BED then
		pcall(function() windBed:Play() end)
	end

	local rainBed = Instance.new("Sound")
	rainBed.Name = "ChuvaSuaveAmbiente"
	rainBed.SoundId = AUDIO_RAIN_LOOP
	rainBed.Looped = true
	rainBed.Volume = (ENABLE_RAIN_BED and not muted) and 0.032 or 0
	rainBed:SetAttribute("OrigVol", 0.032)
	rainBed.PlaybackSpeed = 0.28
	rainBed.Parent = SoundService
	rainBedRef = rainBed

	local rainEq = Instance.new("EqualizerSoundEffect")
	rainEq.HighGain = -22
	rainEq.MidGain = -10
	rainEq.LowGain = -6
	rainEq.Parent = rainBed

	pcall(function() rainBed:Play() end)

	padLayer1Ref = createFilteredPad("PadNoturnoBase", 0.17, 0.05)
	padLayer2Ref = createFilteredPad("PadNoturnoQuinta", 0.26, 0.035)

	task.spawn(function()
		local toggle = false
		while true do
			task.wait(5.5)
			if ENABLE_PADS and not isMuted() and padLayer1Ref and padLayer2Ref then
				toggle = not toggle
				TweenService:Create(padLayer1Ref, TweenInfo.new(5.0, Enum.EasingStyle.Sine), {
					Volume = toggle and 0.13 or 0.08,
				}):Play()
				TweenService:Create(padLayer2Ref, TweenInfo.new(5.0, Enum.EasingStyle.Sine), {
					Volume = toggle and 0.05 or 0.10,
				}):Play()
			end
		end
	end)

	local melodySequence = {
		0.334, 0.400, 0.500, 0.445,
		0.297, 0.445, 0.530, 0.500,
		0.250, 0.375, 0.445, 0.500,
		0.280, 0.420, 0.561, 0.500,
	}

	task.spawn(function()
		local idx = 1
		task.wait(0.8)
		while true do
			playSoftMelodicNote(melodySequence[idx])
			idx = (idx % #melodySequence) + 1
			task.wait(2.15)
		end
	end)

	local shutter = Instance.new("Sound")
	shutter.Name = "ObturadorOlhoMagico"
	shutter.SoundId = AUDIO_LENS_CLICK
	shutter.Volume = muted and 0 or 0.45
	shutter:SetAttribute("OrigVol", 0.45)
	shutter.PlaybackSpeed = 0.9
	shutter.Parent = SoundService
	sndLensShutter = shutter
end

local function playApproachingFootsteps(room: Model, onArrival: () -> ())
	if isMuted() then
		onArrival()
		return
	end
	local door = room:FindFirstChild("PortaPrincipal") :: BasePart?
	local doorZ = door and door.Position.Z or -10

	task.spawn(function()
		for i = 1, 3 do
			if isMuted() then
				break
			end
			local stepPart = Instance.new("Part")
			stepPart.Size = Vector3.new(0.4, 0.4, 0.4)
			stepPart.CFrame = CFrame.new(-3 + i * 1.0, 0.5, doorZ - 3.5)
			stepPart.Anchored = true
			stepPart.CanCollide = false
			stepPart.Transparency = 1
			stepPart.Parent = Workspace

			local s = Instance.new("Sound")
			s.SoundId = AUDIO_FOOTSTEPS
			s.Volume = 0.42
			s.PlaybackSpeed = 0.72
			s.Parent = stepPart
			pcall(function() s:Play() end)
			Debris:AddItem(stepPart, 1.5)
			task.wait(0.32)
		end
		onArrival()
	end)
end

local function playDoorKnocks(room: Model)
	if isMuted() then
		return
	end
	local door = room:FindFirstChild("PortaPrincipal") :: BasePart?
	local targetPart: Instance = door or Workspace
	task.spawn(function()
		for i = 1, 3 do
			if isMuted() then
				return
			end
			local k = Instance.new("Sound")
			k.SoundId = AUDIO_DOOR_KNOCKS
			k.Volume = 0.8
			k.PlaybackSpeed = 0.44 + i * 0.02
			k.Parent = targetPart
			pcall(function() k:Play() end)
			Debris:AddItem(k, 1.4)
			task.wait(0.28)
		end
	end)
end

-- ============================================================================
-- BANNER PERSISTENTE COM FILA DE MENSAGENS (SEM SOBREPOSIÇÃO COM resultBanner)
-- ============================================================================
local oldBannerGui = playerGui:FindFirstChild("ShiftEventBannerGui")
if oldBannerGui then
	oldBannerGui:Destroy()
end

local bannerGui = Instance.new("ScreenGui")
bannerGui.Name = "ShiftEventBannerGui"
bannerGui.ResetOnSpawn = false
bannerGui.DisplayOrder = 35
bannerGui.Enabled = false
bannerGui.Parent = playerGui

local bannerLabel = Instance.new("TextLabel")
bannerLabel.Size = UDim2.new(0, 620, 0, 44)
bannerLabel.Position = UDim2.new(0.5, -310, 0, 126) -- Abaixo de resultBanner (Y=66..120)
bannerLabel.BackgroundColor3 = Color3.fromRGB(28, 18, 22)
bannerLabel.BackgroundTransparency = 0.1
bannerLabel.TextColor3 = Color3.fromRGB(255, 225, 130)
bannerLabel.Font = Enum.Font.GothamBold
bannerLabel.TextSize = 14
bannerLabel.TextWrapped = true
bannerLabel.Text = ""
bannerLabel.Parent = bannerGui

local bannerCorner = Instance.new("UICorner")
bannerCorner.CornerRadius = UDim.new(0, 8)
bannerCorner.Parent = bannerLabel

local bannerStroke = Instance.new("UIStroke")
bannerStroke.Color = Color3.fromRGB(235, 85, 75)
bannerStroke.Thickness = 1.5
bannerStroke.Parent = bannerLabel

local bannerQueue: { string } = {}
local bannerLoopRunning = false

local function showShiftBanner(messageOrKey: string, ...: any)
	local finalText = messageOrKey
	if string.sub(messageOrKey, 1, 6) == "ALERT_" or string.sub(messageOrKey, 1, 5) == "ANOM_" then
		finalText = tr(messageOrKey, ...)
	elseif select("#", ...) > 0 then
		local ok, fmt = pcall(string.format, messageOrKey, ...)
		if ok then
			finalText = fmt
		end
	end

	if bannerGui.Enabled and bannerLabel.Text == finalText and #bannerQueue == 0 then
		return
	end
	if bannerQueue[#bannerQueue] == finalText then
		return
	end

	table.insert(bannerQueue, finalText)
	if bannerLoopRunning then
		return
	end

	bannerLoopRunning = true
	task.spawn(function()
		while #bannerQueue > 0 do
			local nextMsg = table.remove(bannerQueue, 1) :: string
			bannerLabel.Text = nextMsg
			bannerGui.Enabled = true

			local elapsed = 0
			while elapsed < 5.5 do
				local dt = task.wait(0.25)
				elapsed += dt
				if #bannerQueue > 0 and elapsed >= 2.6 then
					break
				end
			end
		end
		bannerGui.Enabled = false
		bannerLoopRunning = false
	end)
end

if evtShiftAlert then
	evtShiftAlert.OnClientEvent:Connect(function(msg: unknown, ...: any)
		if type(msg) == "string" then
			showShiftBanner(msg, ...)
		end
	end)
end

local function addCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function addStroke(parent: Instance, color: Color3, thickness: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Parent = parent
end

local function injectCRTScanlines(viewport: ViewportFrame)
	if viewport:FindFirstChild("CRTScanlinesContainer") then
		return
	end

	local crtContainer = Instance.new("Frame")
	crtContainer.Name = "CRTScanlinesContainer"
	crtContainer.Size = UDim2.new(1, 0, 1, 0)
	crtContainer.BackgroundTransparency = 1
	crtContainer.ClipsDescendants = true
	crtContainer.ZIndex = 5
	crtContainer.Parent = viewport
	addCorner(crtContainer, 24) -- Igual ao CornerRadius (24) do ViewportNPC

	for i = 0, 45 do
		local line = Instance.new("Frame")
		line.Size = UDim2.new(1, 0, 0, 1)
		line.Position = UDim2.new(0, 0, i / 45, 0)
		line.BackgroundColor3 = Color3.fromRGB(5, 18, 10)
		line.BackgroundTransparency = 0.84
		line.BorderSizePixel = 0
		line.Parent = crtContainer
	end

	local crtVignette = Instance.new("Frame")
	crtVignette.Size = UDim2.new(1, 0, 1, 0)
	crtVignette.BackgroundTransparency = 1
	crtVignette.Parent = crtContainer
	addCorner(crtVignette, 24)
	addStroke(crtVignette, Color3.fromRGB(5, 12, 8), 8)
end

-- ============================================================================
-- LOCALIZAÇÃO DO MUNDO 3D COM CACHE DE REFERÊNCIAS (EVITA VARRER 200+ PARTES)
-- ============================================================================
local LOCALIZED_LABEL_NAMES: { [string]: boolean } = {
	TituloEntrada = true,
	Regras = true,
	TextoMonitor = true,
	EstadoCancela = true,
	TextoPortico = true,
	TextoSWAT = true,
}

local function localizeWorld(room: Model)
	local gateReady = false
	local cachedLabels: { TextLabel } = {}
	local cachedPrompts: { ProximityPrompt } = {}

	local function applyLabelText(lbl: TextLabel)
		local n = lbl.Name
		if n == "TituloEntrada" then
			lbl.Text = tr("WORLD_SIGN_ENTRANCE")
		elseif n == "Regras" then
			lbl.Text = tr("WORLD_PROTOCOL_BOARD")
		elseif n == "TextoMonitor" then
			local parentName = lbl.Parent and lbl.Parent.Parent and lbl.Parent.Parent.Name or ""
			if parentName == "Monitor_1" then
				lbl.Text = tr("WORLD_MONITOR_1")
			else
				lbl.Text = tr("WORLD_MONITOR_2")
			end
		elseif n == "EstadoCancela" then
			lbl.Text = tr(gateReady and "WORLD_GATE_READY" or "WORLD_GATE_LOCKED")
		elseif n == "TextoPortico" then
			lbl.Text = tr("WORLD_PORTICO")
		elseif n == "TextoSWAT" then
			lbl.Text = tr("WORLD_SWAT_VAN")
		end
	end

	local function applyPromptText(prompt: ProximityPrompt)
		local actKey = prompt:GetAttribute("LocActionKey")
		local objKey = prompt:GetAttribute("LocObjectKey")
		if type(actKey) == "string" then
			prompt.ActionText = tr(actKey)
		end
		if type(objKey) == "string" then
			prompt.ObjectText = tr(objKey)
		end
	end

	local function registerDescendant(desc: Instance)
		if desc:IsA("TextLabel") and LOCALIZED_LABEL_NAMES[desc.Name] then
			table.insert(cachedLabels, desc)
			applyLabelText(desc)
		elseif desc:IsA("ProximityPrompt") then
			table.insert(cachedPrompts, desc)
			applyPromptText(desc)
		end
	end

	local function refreshTexts()
		for i = #cachedLabels, 1, -1 do
			local lbl = cachedLabels[i]
			if lbl.Parent then
				applyLabelText(lbl)
			else
				table.remove(cachedLabels, i)
			end
		end

		for i = #cachedPrompts, 1, -1 do
			local prompt = cachedPrompts[i]
			if prompt.Parent then
				applyPromptText(prompt)
			else
				table.remove(cachedPrompts, i)
			end
		end
	end

	for _, desc in room:GetDescendants() do
		registerDescendant(desc)
	end

	localPlayer:GetAttributeChangedSignal("Lang"):Connect(refreshTexts)
	room.DescendantAdded:Connect(registerDescendant)

	if evtGateState then
		evtGateState.OnClientEvent:Connect(function(ready: unknown)
			gateReady = (ready == true)
			refreshTexts()
		end)
	end
end

local function hookPeepholeViewport(screenGui: ScreenGui)
	local peepholePanel = screenGui:WaitForChild("PainelOlhoMagico", 8) :: Frame?
	if peepholePanel then
		local viewport = peepholePanel:WaitForChild("ViewportNPC", 8) :: ViewportFrame?
		if viewport then
			injectCRTScanlines(viewport)
		end
		peepholePanel:GetPropertyChangedSignal("Visible"):Connect(function()
			if peepholePanel.Visible and sndLensShutter and not isMuted() then
				pcall(function() sndLensShutter:Play() end)
			end
		end)
	end
end

local function initialize()
	setupCinematicLighting()
	setupMysteriousAmbientAudio()

	task.spawn(function()
		local room = Workspace:WaitForChild("SalaSegurança", 20) :: Model?
		if room then
			setupAtmosphericParticles(room)
			localizeWorld(room)
			if evtVisitorArrived then
				evtVisitorArrived.OnClientEvent:Connect(function()
					playApproachingFootsteps(room, function()
						playDoorKnocks(room)
					end)
				end)
			end
		end
	end)

	task.spawn(function()
		local screenGui = playerGui:WaitForChild("VizinhoEstranhoUI", 15) :: ScreenGui?
		if screenGui then
			hookPeepholeViewport(screenGui)
		else
			playerGui.ChildAdded:Connect(function(child)
				if child.Name == "VizinhoEstranhoUI" and child:IsA("ScreenGui") then
					hookPeepholeViewport(child)
				end
			end)
		end
	end)
end

initialize()
