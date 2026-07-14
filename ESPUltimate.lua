-- ============================================================================
-- 🚔 ESP SYSTEM ULTIMATE v6.0 — PERFORMANCE UPDATE
-- Optimización + Auto-Detector FPS + Modo Potato
-- Hecho por Hosito 171
-- ============================================================================

if _G.ESPSystemUltimate then
	local old = _G.ESPSystemUltimate
	if old.State then old.State.Running = false end
	if old.Connections then
		for _, conn in pairs(old.Connections) do
			if typeof(conn) == "table" then
				for _, c in ipairs(conn) do pcall(function() c:Disconnect() end) end
			else
				pcall(function() conn:Disconnect() end)
			end
		end
	end
	if old.State and old.State.ESPData then
		for _, data in pairs(old.State.ESPData) do
			if data.highlight then pcall(function() data.highlight:Destroy() end) end
			if data.billboard then pcall(function() data.billboard:Destroy() end) end
		end
	end
	if old.ScreenGui then pcall(function() old.ScreenGui:Destroy() end) end
	_G.ESPSystemUltimate = nil
	task.wait(0.4)
end

pcall(function()
	for _, p in ipairs(game:GetService("Players"):GetPlayers()) do
		if p.Character then
			for _, obj in ipairs(p.Character:GetDescendants()) do
				if obj.Name == "ESPUlt_Highlight" or obj.Name == "ESPUlt_Billboard" then
					obj:Destroy()
				end
			end
		end
	end
end)

print("═══════════════════════════════════════════")
print("  🚔 ESP System Ultimate v6.0 - PERFORMANCE")
print("  Hecho por Hosito 171")
print("═══════════════════════════════════════════")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local TEAM_COLORS = {
	["ciudadano"]           = { color = Color3.fromRGB(0, 220, 0),   cat = "civilian",  name = "Ciudadano" },
	["ciudadanos"]          = { color = Color3.fromRGB(0, 220, 0),   cat = "civilian",  name = "Ciudadano" },
	["civil"]               = { color = Color3.fromRGB(0, 220, 0),   cat = "civilian",  name = "Civil" },
	["patrulla fronteriza"] = { color = Color3.fromRGB(255, 220, 0), cat = "authority", name = "Patrulla Fronteriza" },
	["patrulla"]            = { color = Color3.fromRGB(255, 220, 0), cat = "authority", name = "Patrulla" },
	["frontera"]            = { color = Color3.fromRGB(255, 220, 0), cat = "authority", name = "Frontera" },
	["border"]              = { color = Color3.fromRGB(255, 220, 0), cat = "authority", name = "Border Patrol" },
	["policia"]             = { color = Color3.fromRGB(0, 160, 255), cat = "authority", name = "Policía" },
	["policía"]             = { color = Color3.fromRGB(0, 160, 255), cat = "authority", name = "Policía" },
	["police"]              = { color = Color3.fromRGB(0, 160, 255), cat = "authority", name = "Police" },
	["fbi"]                 = { color = Color3.fromRGB(0, 30, 150),  cat = "authority", name = "FBI" },
}
local DEFAULT_COLOR = Color3.fromRGB(200, 200, 200)

local TEAM_SOUNDS = {
	["policia"]             = "rbxassetid://94518817071888",
	["policía"]             = "rbxassetid://94518817071888",
	["police"]              = "rbxassetid://94518817071888",
	["patrulla"]            = "rbxassetid://109294763696757",
	["patrulla fronteriza"] = "rbxassetid://109294763696757",
	["frontera"]            = "rbxassetid://109294763696757",
	["border"]              = "rbxassetid://109294763696757",
	["fbi"]                 = "rbxassetid://92447638756988",
}
local SOUND_DEFAULT = "rbxassetid://94518817071888"

-- ============================================================================
-- ⚙ MODOS DE RENDIMIENTO
-- ============================================================================
local PERF_MODES = {
	Ultra    = { frameSkip = 1, maxDist = 2000, updateRate = 0.5 },
	Medium   = { frameSkip = 2, maxDist = 1000, updateRate = 1.0 },
	Low      = { frameSkip = 3, maxDist = 500,  updateRate = 1.5 },
	Potato   = { frameSkip = 5, maxDist = 300,  updateRate = 2.0 },
}

local State = {
	Running = true,
	MyCategory = nil,
	MyTeamName = nil,
	ESPData = {},
	LastNotified = {},
	ActiveNotifications = {},

	-- Performance tracking
	FPS = 60,
	FPSHistory = {},
	ScriptFPS = 60,
	FrameCounter = 0,
	LowFPSWarned = false,
	PotatoModeActive = false,
	OriginalGraphics = nil,

	Settings = {
		HighlightESP    = true,
		BoxESP          = false,
		SkeletonESP     = false,
		HeadDot         = false,
		Tracers         = false,
		NamesESP        = true,
		DistanceESP     = true,
		TeamCheckOnly   = false,
		AuthorityAlert  = true,
		SoundOnAlert    = true,
		DetectionRadius = 60,
		MaxESPDistance  = 800,
		DebugMode       = true,
		SoundVolume     = 2,

		-- 🆕 Performance settings
		PerformanceMode  = "Medium",       -- Ultra / Medium / Low / Potato
		AutoFPSDetector  = true,           -- Detecta lag automáticamente
		AutoDisableLag   = true,           -- Desactiva cosas si hay lag
		ShowFPSCounter   = true,           -- Mostrar contador de FPS
	},
}

local Connections = {}
local ScreenGui, ESPCanvas

_G.ESPSystemUltimate = {
	State = State, Connections = Connections, ScreenGui = nil, Version = "6.0",
}

-- ============================================================================
-- 🔊 SONIDO
-- ============================================================================
local function obtenerSonidoPorEquipo(teamName)
	if not teamName then return SOUND_DEFAULT end
	local nombre = teamName:lower()
	if TEAM_SOUNDS[nombre] then return TEAM_SOUNDS[nombre] end
	for keyword, soundId in pairs(TEAM_SOUNDS) do
		if string.find(nombre, keyword, 1, true) then return soundId end
	end
	return SOUND_DEFAULT
end

local function reproducirSonidoAlerta(teamName)
	if not State.Settings.SoundOnAlert then return end
	local soundId = obtenerSonidoPorEquipo(teamName)
	task.spawn(function()
		pcall(function()
			local s = Instance.new("Sound")
			s.SoundId = soundId
			s.Volume = State.Settings.SoundVolume
			s.Parent = SoundService
			local t = tick()
			while not s.IsLoaded and (tick() - t) < 3 do task.wait(0.1) end
			if s.IsLoaded then s:Play() end
			task.wait(6)
			if s then s:Destroy() end
		end)
	end)
end

task.spawn(function()
	for _, id in pairs(TEAM_SOUNDS) do
		pcall(function()
			local s = Instance.new("Sound")
			s.SoundId = id; s.Volume = 0
			s.Parent = SoundService
			task.delay(15, function() if s then s:Destroy() end end)
		end)
	end
end)

-- ============================================================================
-- UTILS
-- ============================================================================
local function getGuiParent()
	local ok = pcall(function()
		local t = Instance.new("Frame"); t.Parent = CoreGui; t:Destroy()
	end)
	return ok and CoreGui or LocalPlayer:WaitForChild("PlayerGui")
end

local function getTeamData(player)
	if not player or not player.Team then return nil end
	local tn = player.Team.Name:lower()
	if TEAM_COLORS[tn] then return TEAM_COLORS[tn] end
	for kw, data in pairs(TEAM_COLORS) do
		if string.find(tn, kw, 1, true) then return data end
	end
	return nil
end

local function getColor(player)
	local td = getTeamData(player)
	return td and td.color or DEFAULT_COLOR
end

local function esMiEquipo(otherPlayer)
	if not otherPlayer or not otherPlayer.Team then return false end
	if not LocalPlayer.Team then return false end
	return otherPlayer.Team.Name == LocalPlayer.Team.Name
end

local function crear(clase, props)
	local o = Instance.new(clase)
	for k, v in pairs(props) do o[k] = v end
	return o
end

local function addCorner(p, r)
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 8); c.Parent = p
end

local function addPadding(p, t, r, b, l)
	local pd = Instance.new("UIPadding")
	pd.PaddingTop = UDim.new(0, t or 0); pd.PaddingRight = UDim.new(0, r or 0)
	pd.PaddingBottom = UDim.new(0, b or 0); pd.PaddingLeft = UDim.new(0, l or 0)
	pd.Parent = p
end

local function tw(o, t, p, s, d)
	TweenService:Create(o, TweenInfo.new(t or 0.2, s or Enum.EasingStyle.Quad, d or Enum.EasingDirection.Out), p):Play()
end

local function worldToScreen(pos)
	local vp, onScreen = Camera:WorldToViewportPoint(pos)
	return Vector2.new(vp.X, vp.Y), onScreen, vp.Z
end

-- ============================================================================
-- 🥔 MODO POTATO — Baja gráficos del juego
-- ============================================================================
local function activarModoPotato()
	if State.PotatoModeActive then return end
	State.PotatoModeActive = true

	-- Guardar valores originales
	State.OriginalGraphics = {
		GlobalShadows = Lighting.GlobalShadows,
		FogEnd = Lighting.FogEnd,
		Brightness = Lighting.Brightness,
		Ambient = Lighting.Ambient,
		EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
		EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
	}

	pcall(function()
		-- Bajar iluminación pesada
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 300
		Lighting.Brightness = 1
		Lighting.EnvironmentDiffuseScale = 0
		Lighting.EnvironmentSpecularScale = 0

		-- Remover efectos pesados
		for _, obj in ipairs(Lighting:GetChildren()) do
			if obj:IsA("BlurEffect") or obj:IsA("SunRaysEffect")
				or obj:IsA("BloomEffect") or obj:IsA("DepthOfFieldEffect")
				or obj:IsA("ColorCorrectionEffect") then
				obj.Enabled = false
			end
		end

		-- Bajar terrain quality
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			terrain.WaterWaveSize = 0
			terrain.WaterWaveSpeed = 0
			terrain.WaterReflectance = 0
			terrain.WaterTransparency = 1
		end

		-- Ocultar partículas y decals en objetos lejanos
		task.spawn(function()
			for _, obj in ipairs(workspace:GetDescendants()) do
				if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire") then
					obj.Enabled = false
				elseif obj:IsA("Decal") or obj:IsA("Texture") then
					if obj.Parent and obj.Parent:IsA("BasePart") then
						local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
						if hrp and (obj.Parent.Position - hrp.Position).Magnitude > 100 then
							obj.Transparency = 1
						end
					end
				end
			end
		end)
	end)

	print("[ESPUlt] 🥔 Modo Potato ACTIVADO")
end

local function desactivarModoPotato()
	if not State.PotatoModeActive then return end
	State.PotatoModeActive = false

	pcall(function()
		if State.OriginalGraphics then
			Lighting.GlobalShadows = State.OriginalGraphics.GlobalShadows
			Lighting.FogEnd = State.OriginalGraphics.FogEnd
			Lighting.Brightness = State.OriginalGraphics.Brightness
			Lighting.Ambient = State.OriginalGraphics.Ambient
			Lighting.EnvironmentDiffuseScale = State.OriginalGraphics.EnvironmentDiffuseScale
			Lighting.EnvironmentSpecularScale = State.OriginalGraphics.EnvironmentSpecularScale
		end
		for _, obj in ipairs(Lighting:GetChildren()) do
			if obj:IsA("BlurEffect") or obj:IsA("SunRaysEffect")
				or obj:IsA("BloomEffect") or obj:IsA("DepthOfFieldEffect")
				or obj:IsA("ColorCorrectionEffect") then
				obj.Enabled = true
			end
		end
	end)

	print("[ESPUlt] 🥔 Modo Potato DESACTIVADO")
end

-- ============================================================================
-- SCREENGUI
-- ============================================================================
ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ESPSystemUltimate_v60"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999999
ScreenGui.Parent = getGuiParent()
_G.ESPSystemUltimate.ScreenGui = ScreenGui

ESPCanvas = Instance.new("Frame")
ESPCanvas.Name = "ESPCanvas"
ESPCanvas.Size = UDim2.new(1, 0, 1, 0)
ESPCanvas.BackgroundTransparency = 1
ESPCanvas.Parent = ScreenGui

local NotifContainer = crear("Frame", {
	Name = "NotifContainer", Parent = ScreenGui,
	Size = UDim2.new(0, 340, 1, -40),
	Position = UDim2.new(1, -360, 0, 20),
	BackgroundTransparency = 1,
})
crear("UIListLayout", {
	Parent = NotifContainer, Padding = UDim.new(0, 10),
	VerticalAlignment = Enum.VerticalAlignment.Top,
	SortOrder = Enum.SortOrder.LayoutOrder,
})

-- ============================================================================
-- 📊 FPS COUNTER (esquina superior izquierda)
-- ============================================================================
local FPSCounter = crear("Frame", {
	Parent = ScreenGui, Size = UDim2.new(0, 130, 0, 44),
	Position = UDim2.new(0, 340, 0, 10),
	BackgroundColor3 = Color3.fromRGB(15, 18, 26),
	BackgroundTransparency = 0.2, BorderSizePixel = 0,
})
addCorner(FPSCounter, 8)
local fpsStroke = Instance.new("UIStroke")
fpsStroke.Color = Color3.fromRGB(100, 200, 100); fpsStroke.Thickness = 1; fpsStroke.Transparency = 0.4
fpsStroke.Parent = FPSCounter
addPadding(FPSCounter, 6, 10, 6, 10)

local FPSLabel = crear("TextLabel", {
	Parent = FPSCounter, Size = UDim2.new(1, 0, 0, 14),
	BackgroundTransparency = 1, Text = "FPS: -- | Script: --",
	TextColor3 = Color3.fromRGB(100, 255, 100), TextSize = 11,
	Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left,
})

local PerfLabel = crear("TextLabel", {
	Parent = FPSCounter, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 16),
	BackgroundTransparency = 1, Text = "Mode: Medium",
	TextColor3 = Color3.fromRGB(160, 170, 195), TextSize = 10,
	Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left,
})

-- ============================================================================
-- DEBUG PANEL
-- ============================================================================
local DebugPanel = crear("Frame", {
	Parent = ScreenGui, Size = UDim2.new(0, 320, 0, 110),
	Position = UDim2.new(0.5, -160, 0, 10),
	BackgroundColor3 = Color3.fromRGB(15, 18, 26),
	BackgroundTransparency = 0.15, BorderSizePixel = 0,
})
addCorner(DebugPanel, 8)
local dStroke = Instance.new("UIStroke")
dStroke.Color = Color3.fromRGB(100, 140, 255); dStroke.Thickness = 1; dStroke.Transparency = 0.4
dStroke.Parent = DebugPanel
addPadding(DebugPanel, 8, 12, 8, 12)

crear("TextLabel", {
	Parent = DebugPanel, Size = UDim2.new(1, 0, 0, 16),
	BackgroundTransparency = 1, Text = "🐛 DEBUG PANEL · v6.0",
	TextColor3 = Color3.fromRGB(100, 140, 255), TextSize = 11,
	Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
})

local DebugMyTeam = crear("TextLabel", {
	Parent = DebugPanel, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 20),
	BackgroundTransparency = 1, Text = "Mi equipo: ...",
	TextColor3 = Color3.fromRGB(200, 205, 220), TextSize = 10,
	Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left,
})

local DebugAuths = crear("TextLabel", {
	Parent = DebugPanel, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 36),
	BackgroundTransparency = 1, Text = "Autoridades: 0",
	TextColor3 = Color3.fromRGB(255, 200, 80), TextSize = 10,
	Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left,
})

local DebugNear = crear("TextLabel", {
	Parent = DebugPanel, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 52),
	BackgroundTransparency = 1, Text = "En radio: 0",
	TextColor3 = Color3.fromRGB(80, 200, 100), TextSize = 10,
	Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left,
})

local DebugStatus = crear("TextLabel", {
	Parent = DebugPanel, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 68),
	BackgroundTransparency = 1, Text = "Status: OK",
	TextColor3 = Color3.fromRGB(80, 200, 100), TextSize = 10,
	Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left,
})

local DebugESPs = crear("TextLabel", {
	Parent = DebugPanel, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 84),
	BackgroundTransparency = 1, Text = "ESPs: 0 | Potato: OFF",
	TextColor3 = Color3.fromRGB(140, 148, 165), TextSize = 10,
	Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left,
})

-- ============================================================================
-- TEMA
-- ============================================================================
local TH = {
	BG = Color3.fromRGB(18, 20, 28), Header = Color3.fromRGB(14, 16, 24),
	Card = Color3.fromRGB(26, 30, 40), CardHover = Color3.fromRGB(34, 38, 50),
	Accent = Color3.fromRGB(100, 140, 255), AccGreen = Color3.fromRGB(80, 200, 100),
	AccRed = Color3.fromRGB(255, 90, 90), AccYellow = Color3.fromRGB(255, 200, 80),
	AccOrange = Color3.fromRGB(255, 150, 60),
	Text = Color3.fromRGB(235, 238, 250), TextDim = Color3.fromRGB(140, 148, 165),
	TextMuted = Color3.fromRGB(100, 108, 125), Border = Color3.fromRGB(40, 44, 58),
	TogOff = Color3.fromRGB(55, 58, 70), TogOn = Color3.fromRGB(100, 140, 255),
}

-- ============================================================================
-- MENÚ
-- ============================================================================
local MenuFrame = crear("Frame", {
	Parent = ScreenGui, Size = UDim2.new(0, 320, 0, 660),
	Position = UDim2.new(0, 18, 0.5, -330),
	BackgroundColor3 = TH.BG, BorderSizePixel = 0,
	ClipsDescendants = true, Active = true,
})
addCorner(MenuFrame, 14)

local menuStroke = Instance.new("UIStroke")
menuStroke.Color = TH.Border; menuStroke.Thickness = 1; menuStroke.Parent = MenuFrame

MenuFrame.Size = UDim2.new(0, 0, 0, 0)
MenuFrame.Position = UDim2.new(0, 18, 0.5, 0)
tw(MenuFrame, 0.45, {
	Size = UDim2.new(0, 320, 0, 660),
	Position = UDim2.new(0, 18, 0.5, -330),
}, Enum.EasingStyle.Back)

local Header = crear("Frame", {
	Parent = MenuFrame, Size = UDim2.new(1, 0, 0, 52),
	BackgroundColor3 = TH.Header, BorderSizePixel = 0,
})
addPadding(Header, 0, 10, 0, 12)

crear("Frame", {
	Parent = MenuFrame, Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 0, 52),
	BackgroundColor3 = TH.Border, BorderSizePixel = 0,
})

local logoHolder = crear("Frame", {
	Parent = Header, Size = UDim2.new(0, 32, 0, 32), Position = UDim2.new(0, 0, 0.5, -16),
	BackgroundColor3 = TH.Accent, BorderSizePixel = 0,
})
addCorner(logoHolder, 8)

crear("TextLabel", {
	Parent = logoHolder, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
	Text = "👁", TextSize = 18, Font = Enum.Font.GothamBold,
})

crear("TextLabel", {
	Parent = Header, Size = UDim2.new(0, 180, 0, 18), Position = UDim2.new(0, 40, 0, 8),
	BackgroundTransparency = 1, Text = "ESP System Ultimate", TextColor3 = TH.Text,
	TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
})

crear("TextLabel", {
	Parent = Header, Size = UDim2.new(0, 180, 0, 14), Position = UDim2.new(0, 40, 0, 26),
	BackgroundTransparency = 1, Text = "v6.0 · Performance", TextColor3 = TH.TextMuted,
	TextSize = 10, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
})

local MinBtn = crear("TextButton", {
	Parent = Header, Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(1, -52, 0.5, -12),
	BackgroundTransparency = 1, Text = "─", TextColor3 = TH.TextDim,
	TextSize = 14, Font = Enum.Font.GothamBold,
})

local CloseBtn = crear("TextButton", {
	Parent = Header, Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(1, -24, 0.5, -12),
	BackgroundTransparency = 1, Text = "✕", TextColor3 = TH.TextDim,
	TextSize = 14, Font = Enum.Font.GothamBold,
})

CloseBtn.MouseEnter:Connect(function() tw(CloseBtn, 0.15, {TextColor3 = TH.AccRed}) end)
CloseBtn.MouseLeave:Connect(function() tw(CloseBtn, 0.15, {TextColor3 = TH.TextDim}) end)

local Content = crear("ScrollingFrame", {
	Parent = MenuFrame, Size = UDim2.new(1, 0, 1, -52), Position = UDim2.new(0, 0, 0, 52),
	BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 3, ScrollBarImageColor3 = TH.Accent,
	CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
})
addPadding(Content, 12, 12, 12, 12)

crear("UIListLayout", {
	Parent = Content, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
})

local function crearSeccion(orden, texto, icono)
	crear("TextLabel", {
		Parent = Content, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1,
		Text = icono .. "  " .. texto, TextColor3 = TH.Accent,
		TextSize = 11, Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = orden,
	})
end

local linePool = {}
local function limpiarTodasLasLineas()
	for _, line in ipairs(linePool) do
		line._used = false; line.Visible = false
	end
end

local function crearToggle(orden, titulo, settingKey, desc, onChange)
	local card = crear("Frame", {
		Parent = Content, Size = UDim2.new(1, 0, 0, desc and 50 or 38),
		BackgroundColor3 = TH.Card, BorderSizePixel = 0, LayoutOrder = orden,
	})
	addCorner(card, 8)

	crear("TextLabel", {
		Parent = card, Size = UDim2.new(1, -60, 0, 18),
		Position = UDim2.new(0, 12, 0, desc and 6 or 10),
		BackgroundTransparency = 1, Text = titulo, TextColor3 = TH.Text,
		TextSize = 12, Font = Enum.Font.GothamSemibold,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	if desc then
		crear("TextLabel", {
			Parent = card, Size = UDim2.new(1, -60, 0, 14), Position = UDim2.new(0, 12, 0, 24),
			BackgroundTransparency = 1, Text = desc, TextColor3 = TH.TextMuted,
			TextSize = 10, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
		})
	end

	local estado = State.Settings[settingKey]

	local togBG = crear("TextButton", {
		Parent = card, Size = UDim2.new(0, 36, 0, 18),
		Position = UDim2.new(1, -48, 0.5, -9),
		BackgroundColor3 = estado and TH.TogOn or TH.TogOff,
		BorderSizePixel = 0, Text = "", AutoButtonColor = false,
	})
	addCorner(togBG, 9)

	local knob = crear("Frame", {
		Parent = togBG, Size = UDim2.new(0, 14, 0, 14),
		Position = UDim2.new(0, estado and 20 or 2, 0.5, -7),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0,
	})
	addCorner(knob, 7)

	togBG.MouseButton1Click:Connect(function()
		estado = not estado
		State.Settings[settingKey] = estado
		tw(togBG, 0.2, {BackgroundColor3 = estado and TH.TogOn or TH.TogOff})
		tw(knob, 0.2, {Position = UDim2.new(0, estado and 20 or 2, 0.5, -7)})

		if settingKey == "DebugMode" then DebugPanel.Visible = estado end
		if settingKey == "ShowFPSCounter" then FPSCounter.Visible = estado end
		if settingKey == "SkeletonESP" or settingKey == "BoxESP"
			or settingKey == "HeadDot" or settingKey == "Tracers" then
			limpiarTodasLasLineas()
		end

		if onChange then onChange(estado) end
	end)
end

local function crearSlider(orden, titulo, minV, maxV, valInit, settingKey, sufijo)
	local card = crear("Frame", {
		Parent = Content, Size = UDim2.new(1, 0, 0, 58),
		BackgroundColor3 = TH.Card, BorderSizePixel = 0, LayoutOrder = orden,
	})
	addCorner(card, 8)

	crear("TextLabel", {
		Parent = card, Size = UDim2.new(1, -80, 0, 18), Position = UDim2.new(0, 12, 0, 8),
		BackgroundTransparency = 1, Text = titulo, TextColor3 = TH.Text,
		TextSize = 12, Font = Enum.Font.GothamSemibold, TextXAlignment = Enum.TextXAlignment.Left,
	})

	local valLabel = crear("TextLabel", {
		Parent = card, Size = UDim2.new(0, 70, 0, 18), Position = UDim2.new(1, -80, 0, 8),
		BackgroundTransparency = 1, Text = valInit .. (sufijo or ""), TextColor3 = TH.Accent,
		TextSize = 12, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right,
	})

	local sliderBG = crear("Frame", {
		Parent = card, Size = UDim2.new(1, -24, 0, 6), Position = UDim2.new(0, 12, 0, 34),
		BackgroundColor3 = TH.TogOff, BorderSizePixel = 0,
	})
	addCorner(sliderBG, 3)

	local rel = (valInit - minV) / (maxV - minV)
	local sliderFill = crear("Frame", {
		Parent = sliderBG, Size = UDim2.new(rel, 0, 1, 0),
		BackgroundColor3 = TH.Accent, BorderSizePixel = 0,
	})
	addCorner(sliderFill, 3)

	local knob = crear("TextButton", {
		Parent = sliderBG, Size = UDim2.new(0, 14, 0, 14),
		Position = UDim2.new(rel, -7, 0.5, -7),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0,
		Text = "", AutoButtonColor = false,
	})
	addCorner(knob, 7)

	local dragging = false
	local function actualizarValor(inputX)
		local absPos = sliderBG.AbsolutePosition.X
		local absSize = sliderBG.AbsoluteSize.X
		local relPos = math.clamp((inputX - absPos) / absSize, 0, 1)
		local nuevo = math.floor(minV + (maxV - minV) * relPos)
		sliderFill.Size = UDim2.new(relPos, 0, 1, 0)
		knob.Position = UDim2.new(relPos, -7, 0.5, -7)
		valLabel.Text = nuevo .. (sufijo or "")
		State.Settings[settingKey] = nuevo
	end

	knob.MouseButton1Down:Connect(function() dragging = true end)
	sliderBG.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true; actualizarValor(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			actualizarValor(input.Position.X)
		end
	end)
end

-- 🆕 SELECTOR DE MODO (botones cíclicos)
local function crearSelectorModo(orden)
	local card = crear("Frame", {
		Parent = Content, Size = UDim2.new(1, 0, 0, 62),
		BackgroundColor3 = TH.Card, BorderSizePixel = 0, LayoutOrder = orden,
	})
	addCorner(card, 8)

	crear("TextLabel", {
		Parent = card, Size = UDim2.new(1, -24, 0, 16), Position = UDim2.new(0, 12, 0, 6),
		BackgroundTransparency = 1, Text = "⚙ Modo de Rendimiento", TextColor3 = TH.Text,
		TextSize = 12, Font = Enum.Font.GothamSemibold, TextXAlignment = Enum.TextXAlignment.Left,
	})

	local descLabel = crear("TextLabel", {
		Parent = card, Size = UDim2.new(1, -24, 0, 12), Position = UDim2.new(0, 12, 0, 22),
		BackgroundTransparency = 1, Text = "Balance entre calidad y FPS",
		TextColor3 = TH.TextMuted, TextSize = 9, Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local btnHolder = crear("Frame", {
		Parent = card, Size = UDim2.new(1, -24, 0, 24), Position = UDim2.new(0, 12, 0, 36),
		BackgroundTransparency = 1,
	})

	crear("UIListLayout", {
		Parent = btnHolder, FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
	})

	local modos = { "Ultra", "Medium", "Low", "Potato" }
	local colores = { TH.AccGreen, TH.Accent, TH.AccYellow, TH.AccOrange }
	local botones = {}

	for i, modo in ipairs(modos) do
		local btn = crear("TextButton", {
			Parent = btnHolder, Size = UDim2.new(0.25, -3, 1, 0),
			BackgroundColor3 = State.Settings.PerformanceMode == modo and colores[i] or TH.TogOff,
			BorderSizePixel = 0, Text = modo, TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 10, Font = Enum.Font.GothamBold, AutoButtonColor = false,
			LayoutOrder = i,
		})
		addCorner(btn, 6)
		botones[modo] = { btn = btn, color = colores[i] }
	end

	local function actualizarBtns()
		for m, data in pairs(botones) do
			if m == State.Settings.PerformanceMode then
				tw(data.btn, 0.2, {BackgroundColor3 = data.color})
			else
				tw(data.btn, 0.2, {BackgroundColor3 = TH.TogOff})
			end
		end
	end

	for modo, data in pairs(botones) do
		data.btn.MouseButton1Click:Connect(function()
			State.Settings.PerformanceMode = modo
			actualizarBtns()
			PerfLabel.Text = "Mode: " .. modo
			print("[ESPUlt] ⚙ Modo cambiado a: " .. modo)

			-- Activar Potato Mode del juego si es modo Potato
			if modo == "Potato" then
				activarModoPotato()
			else
				desactivarModoPotato()
			end
		end)
	end
end

-- ============================================================================
-- CONSTRUIR MENÚ
-- ============================================================================
crearSeccion(1, "PERFORMANCE ⚡", "🎮")
crearSelectorModo(2)
crearToggle(3, "🔍 Auto-Detector FPS", "AutoFPSDetector", "Detecta lag y sugiere modo Potato")
crearToggle(4, "🛡 Auto-Desactivar en Lag", "AutoDisableLag", "Apaga Skeleton/Tracers si hay lag")
crearToggle(5, "📊 Mostrar Contador FPS", "ShowFPSCounter", "Panel de FPS en pantalla")

crearSeccion(6, "ESP MODES", "👁")
crearToggle(7, "🔆 Highlight ESP", "HighlightESP", "Contorno brillante")
crearToggle(8, "📦 Box ESP", "BoxESP", "Cuadro 2D (afecta FPS)")
crearToggle(9, "🦴 Skeleton ESP", "SkeletonESP", "Huesos (MUY afecta FPS)")
crearToggle(10, "🎯 Head Dot", "HeadDot", "Punto en la cabeza")
crearToggle(11, "📍 Tracers", "Tracers", "Líneas (afecta FPS)")

crearSeccion(12, "INFO DISPLAY", "📛")
crearToggle(13, "📛 Names & Teams", "NamesESP", "Nombre y equipo flotante")
crearToggle(14, "📏 Distance", "DistanceESP", "Distancia en studs")
crearToggle(15, "👥 Enemies Only", "TeamCheckOnly", "Solo mostrar enemigos")

crearSeccion(16, "SLIDERS", "🎚")
crearSlider(17, "Max ESP Distance", 100, 2000, 800, "MaxESPDistance", " studs")
crearSlider(18, "Alert Radius", 30, 200, 60, "DetectionRadius", " studs")
crearSlider(19, "Sound Volume", 1, 10, 2, "SoundVolume", "")

crearSeccion(20, "ALERTS", "🚨")
crearToggle(21, "⚠ Authority Alert", "AuthorityAlert", "Aviso de policía cerca")
crearToggle(22, "🔊 Sound on Alert", "SoundOnAlert", "Reproducir sonido")

local testAlertBtn = crear("TextButton", {
	Parent = Content, Size = UDim2.new(1, 0, 0, 36),
	BackgroundColor3 = TH.AccGreen, BorderSizePixel = 0,
	Text = "🧪 TEST ALERTA (rota equipos)", TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 11, Font = Enum.Font.GothamBold, AutoButtonColor = false,
	LayoutOrder = 23,
})
addCorner(testAlertBtn, 8)

-- 🆕 Botón forzar Potato Mode
local potatoBtn = crear("TextButton", {
	Parent = Content, Size = UDim2.new(1, 0, 0, 36),
	BackgroundColor3 = TH.AccOrange, BorderSizePixel = 0,
	Text = "🥔 FORZAR MODO POTATO (gráficos bajos)", TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 11, Font = Enum.Font.GothamBold, AutoButtonColor = false,
	LayoutOrder = 24,
})
addCorner(potatoBtn, 8)

potatoBtn.MouseButton1Click:Connect(function()
	if State.PotatoModeActive then
		desactivarModoPotato()
		potatoBtn.Text = "🥔 FORZAR MODO POTATO (gráficos bajos)"
	else
		activarModoPotato()
		potatoBtn.Text = "✅ MODO POTATO ACTIVO (click para desactivar)"
	end
end)

crearSeccion(25, "DEBUG", "🐛")
crearToggle(26, "🐛 Debug Panel", "DebugMode", "Ver info en tiempo real")

crearSeccion(27, "INFO", "ℹ")
local creditCard = crear("Frame", {
	Parent = Content, Size = UDim2.new(1, 0, 0, 50),
	BackgroundColor3 = TH.Card, BorderSizePixel = 0, LayoutOrder = 28,
})
addCorner(creditCard, 8)

crear("TextLabel", {
	Parent = creditCard, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 0, 8),
	BackgroundTransparency = 1, Text = "Hecho por Hosito 171",
	TextColor3 = TH.Accent, TextSize = 12, Font = Enum.Font.GothamBold,
})

local decorLine = crear("Frame", {
	Parent = creditCard, Size = UDim2.new(1, -24, 0, 3), Position = UDim2.new(0, 12, 0, 32),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0,
})
addCorner(decorLine, 2)

local decorGrad = Instance.new("UIGradient")
decorGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 220, 0)),
	ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 220, 0)),
	ColorSequenceKeypoint.new(0.66, Color3.fromRGB(0, 160, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 30, 150)),
})
decorGrad.Parent = decorLine

-- ============================================================================
-- ARRASTRAR
-- ============================================================================
local dragging, dragInput, dragStart, startPos
Header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true; dragStart = input.Position; startPos = MenuFrame.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then dragging = false end
		end)
	end
end)
Header.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		dragInput = input
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if input == dragInput and dragging then
		local delta = input.Position - dragStart
		MenuFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end
end)

local minimizado = false
MinBtn.MouseButton1Click:Connect(function()
	minimizado = not minimizado
	tw(MenuFrame, 0.25, {Size = minimizado and UDim2.new(0, 320, 0, 52) or UDim2.new(0, 320, 0, 660)})
end)

CloseBtn.MouseButton1Click:Connect(function()
	tw(MenuFrame, 0.3, {Size = UDim2.new(0, 0, 0, 0), Position = UDim2.new(0, 18, 0.5, 0)},
		Enum.EasingStyle.Back, Enum.EasingDirection.In)
end)

-- ============================================================================
-- ESP 3D
-- ============================================================================
local function destruirTodoESPDelPlayer(userId)
	local d = State.ESPData[userId]
	if not d then return end
	if d.highlight then pcall(function() d.highlight:Destroy() end); d.highlight = nil end
	if d.billboard then pcall(function() d.billboard:Destroy() end); d.billboard = nil end
end

local function destruirESPCompleto(userId)
	destruirTodoESPDelPlayer(userId)
	State.ESPData[userId] = nil
end

local function actualizarESP3D(player)
	if player == LocalPlayer or not player.Character then return end
	local userId = player.UserId
	local char = player.Character

	if State.Settings.TeamCheckOnly and esMiEquipo(player) then
		destruirTodoESPDelPlayer(userId); return
	end

	local color = getColor(player)
	local teamData = getTeamData(player)
	local teamName = teamData and teamData.name or "Sin Equipo"

	if not State.ESPData[userId] then State.ESPData[userId] = {} end
	local data = State.ESPData[userId]
	data.character = char; data.color = color

	if State.Settings.HighlightESP then
		if not data.highlight or not data.highlight.Parent then
			if data.highlight then pcall(function() data.highlight:Destroy() end) end
			local hl = Instance.new("Highlight")
			hl.Name = "ESPUlt_Highlight"
			hl.FillColor = color; hl.FillTransparency = 0.65
			hl.OutlineColor = color; hl.OutlineTransparency = 0
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.Adornee = char; hl.Parent = char
			data.highlight = hl
		else
			data.highlight.FillColor = color; data.highlight.OutlineColor = color
		end
	else
		if data.highlight then pcall(function() data.highlight:Destroy() end); data.highlight = nil end
	end

	local necesitaBillboard = State.Settings.NamesESP or State.Settings.DistanceESP
	local head = char:FindFirstChild("Head")

	if necesitaBillboard and head then
		if data.billboard then pcall(function() data.billboard:Destroy() end); data.billboard = nil end
		local bb = Instance.new("BillboardGui")
		bb.Name = "ESPUlt_Billboard"; bb.Adornee = head
		bb.Size = UDim2.new(0, 220, 0, 60)
		bb.StudsOffset = Vector3.new(0, 2.8, 0)
		bb.AlwaysOnTop = true
		bb.MaxDistance = State.Settings.MaxESPDistance
		bb.Parent = head

		if State.Settings.NamesESP then
			crear("TextLabel", {
				Parent = bb, Size = UDim2.new(1, 0, 0, 20),
				BackgroundTransparency = 1, Text = player.Name,
				TextColor3 = color, TextSize = 14, Font = Enum.Font.GothamBold,
				TextStrokeTransparency = 0, TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
			})
			crear("TextLabel", {
				Parent = bb, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 0, 20),
				BackgroundTransparency = 1, Text = "[" .. teamName:upper() .. "]",
				TextColor3 = color, TextSize = 11, Font = Enum.Font.GothamSemibold,
				TextStrokeTransparency = 0, TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
			})
		end

		if State.Settings.DistanceESP then
			crear("TextLabel", {
				Parent = bb, Name = "DistLabel", Size = UDim2.new(1, 0, 0, 14),
				Position = UDim2.new(0, 0, 0, State.Settings.NamesESP and 38 or 4),
				BackgroundTransparency = 1, Text = "0 studs",
				TextColor3 = Color3.fromRGB(200, 210, 225), TextSize = 10,
				Font = Enum.Font.Gotham, TextStrokeTransparency = 0,
				TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
			})
		end
		data.billboard = bb
	else
		if data.billboard then pcall(function() data.billboard:Destroy() end); data.billboard = nil end
	end
end

-- ============================================================================
-- LÍNEAS 2D
-- ============================================================================
local function getLine()
	for _, line in ipairs(linePool) do
		if not line._used then line._used = true; line.Visible = true; return line end
	end
	local line = Instance.new("Frame")
	line.BorderSizePixel = 0; line.AnchorPoint = Vector2.new(0, 0.5)
	line.Parent = ESPCanvas; line._used = true
	table.insert(linePool, line); return line
end

local function drawLine(from, to, color, thickness)
	local line = getLine()
	local dx = to.X - from.X; local dy = to.Y - from.Y
	local len = math.sqrt(dx*dx + dy*dy)
	local angle = math.deg(math.atan2(dy, dx))
	line.Size = UDim2.new(0, len, 0, thickness or 1.5)
	line.Position = UDim2.new(0, from.X, 0, from.Y)
	line.Rotation = angle; line.BackgroundColor3 = color
	line.BackgroundTransparency = 0; line.AnchorPoint = Vector2.new(0, 0.5)
	for _, c in ipairs(line:GetChildren()) do if c:IsA("UICorner") then c:Destroy() end end
end

local function drawDot(pos, color, size)
	local dot = getLine()
	local s = size or 6
	dot.Size = UDim2.new(0, s, 0, s)
	dot.Position = UDim2.new(0, pos.X - s/2, 0, pos.Y - s/2)
	dot.Rotation = 0; dot.BackgroundColor3 = color
	dot.AnchorPoint = Vector2.new(0, 0)
	if not dot:FindFirstChildOfClass("UICorner") then
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = dot
	end
end

local function resetLines()
	for _, line in ipairs(linePool) do line._used = false; line.Visible = false end
end

local BONES_R15 = {
	{"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
	{"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
	{"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
	{"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
	{"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
}
local BONES_R6 = {
	{"Head", "Torso"}, {"Torso", "Left Arm"}, {"Torso", "Right Arm"},
	{"Torso", "Left Leg"}, {"Torso", "Right Leg"},
}

-- ============================================================================
-- 🔁 RENDER LOOP OPTIMIZADO (con Frame Skip)
-- ============================================================================
Connections["RS"] = RunService.RenderStepped:Connect(function(dt)
	if not State.Running then return end

	-- Frame skip según modo
	State.FrameCounter = State.FrameCounter + 1
	local perfMode = PERF_MODES[State.Settings.PerformanceMode]
	if State.FrameCounter % perfMode.frameSkip ~= 0 then return end

	Camera = workspace.CurrentCamera
	resetLines()

	if not State.Settings.BoxESP and not State.Settings.SkeletonESP
		and not State.Settings.HeadDot and not State.Settings.Tracers
		and not State.Settings.DistanceESP then
		return
	end

	local myChar = LocalPlayer.Character
	local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local screenBottom = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)

	-- Distancia dinámica: usar el menor entre setting y modo perf
	local maxDist = math.min(State.Settings.MaxESPDistance, perfMode.maxDist)

	for _, player in ipairs(Players:GetPlayers()) do
		if player == LocalPlayer then continue end
		local char = player.Character
		if not char then continue end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp then continue end
		if State.Settings.TeamCheckOnly and esMiEquipo(player) then continue end

		local color = getColor(player)
		local scrPos, onScreen, depth = worldToScreen(hrp.Position)
		if depth <= 0 then continue end

		local dist = myHRP and (hrp.Position - myHRP.Position).Magnitude or 999

		-- FILTRO DISTANCIA DINÁMICA
		if dist > maxDist then continue end

		local espData = State.ESPData[player.UserId]
		if espData and espData.billboard and espData.billboard.Parent and State.Settings.DistanceESP then
			local dl = espData.billboard:FindFirstChild("DistLabel")
			if dl then dl.Text = math.floor(dist) .. " studs" end
		end

		if not onScreen then continue end

		if State.Settings.BoxESP then
			local ok, cf, sz = pcall(function() return char:GetBoundingBox() end)
			if ok and cf then
				local hx, hy, hz = sz.X/2, sz.Y/2, sz.Z/2
				local corners = {
					cf * Vector3.new(hx, hy, hz), cf * Vector3.new(hx, hy, -hz),
					cf * Vector3.new(hx, -hy, hz), cf * Vector3.new(hx, -hy, -hz),
					cf * Vector3.new(-hx, hy, hz), cf * Vector3.new(-hx, hy, -hz),
					cf * Vector3.new(-hx, -hy, hz), cf * Vector3.new(-hx, -hy, -hz),
				}
				local mnx, mny, mxx, mxy = math.huge, math.huge, -math.huge, -math.huge
				local vis = false
				for _, corner in ipairs(corners) do
					local vp = Camera:WorldToViewportPoint(corner)
					if vp.Z > 0 then
						vis = true
						if vp.X < mnx then mnx = vp.X end
						if vp.Y < mny then mny = vp.Y end
						if vp.X > mxx then mxx = vp.X end
						if vp.Y > mxy then mxy = vp.Y end
					end
				end
				if vis then
					drawLine(Vector2.new(mnx, mny), Vector2.new(mxx, mny), color, 1.5)
					drawLine(Vector2.new(mnx, mxy), Vector2.new(mxx, mxy), color, 1.5)
					drawLine(Vector2.new(mnx, mny), Vector2.new(mnx, mxy), color, 1.5)
					drawLine(Vector2.new(mxx, mny), Vector2.new(mxx, mxy), color, 1.5)
				end
			end
		end

		if State.Settings.SkeletonESP then
			local bones = char:FindFirstChild("UpperTorso") and BONES_R15 or BONES_R6
			for _, bone in ipairs(bones) do
				local a = char:FindFirstChild(bone[1])
				local b = char:FindFirstChild(bone[2])
				if a and b then
					local pa, oa = worldToScreen(a.Position)
					local pb, ob = worldToScreen(b.Position)
					if oa and ob then drawLine(pa, pb, color, 1.5) end
				end
			end
		end

		if State.Settings.HeadDot then
			local head = char:FindFirstChild("Head")
			if head then
				local hp, ho = worldToScreen(head.Position)
				if ho then drawDot(hp, color, 6) end
			end
		end

		if State.Settings.Tracers then
			local foot = hrp.Position - Vector3.new(0, 3, 0)
			local fs, fo = worldToScreen(foot)
			if fo then drawLine(screenBottom, fs, color, 1.5) end
		end
	end
end)

-- ============================================================================
-- 📊 FPS TRACKER
-- ============================================================================
local lastFPSUpdate = tick()
local frameCount = 0

Connections["FPS"] = RunService.RenderStepped:Connect(function()
	frameCount = frameCount + 1
	local now = tick()
	if now - lastFPSUpdate >= 1 then
		State.FPS = frameCount
		frameCount = 0
		lastFPSUpdate = now

		if FPSLabel then
			local color = Color3.fromRGB(100, 255, 100)
			if State.FPS < 30 then color = Color3.fromRGB(255, 100, 100)
			elseif State.FPS < 60 then color = Color3.fromRGB(255, 200, 80) end

			FPSLabel.Text = "FPS: " .. State.FPS .. " | Mode: " .. State.Settings.PerformanceMode
			FPSLabel.TextColor3 = color
		end

		-- 🚨 AUTO-DETECTOR DE FPS BAJOS
		if State.Settings.AutoFPSDetector and State.FPS < 25 and not State.LowFPSWarned and not State.PotatoModeActive then
			State.LowFPSWarned = true
			task.spawn(function()
				mostrarNotificacionRendimiento(State.FPS)
			end)
		end

		-- Auto-desactivar en lag extremo
		if State.Settings.AutoDisableLag and State.FPS < 15 then
			if State.Settings.SkeletonESP or State.Settings.Tracers or State.Settings.BoxESP then
				State.Settings.SkeletonESP = false
				State.Settings.Tracers = false
				State.Settings.BoxESP = false
				limpiarTodasLasLineas()
				print("[ESPUlt] ⚠ FPS crítico! Desactivado Skeleton/Tracers/Box")
			end
		end

		-- Reset warning si FPS mejora
		if State.FPS > 45 then State.LowFPSWarned = false end
	end
end)

-- ============================================================================
-- 🚨 NOTIFICACIÓN DE RENDIMIENTO (con Sí/No)
-- ============================================================================
function mostrarNotificacionRendimiento(fpsActual)
	if State.PotatoModeActive then return end

	local perfNotif = crear("Frame", {
		Parent = ScreenGui, Size = UDim2.new(0, 400, 0, 200),
		Position = UDim2.new(0.5, -200, 0.5, -100),
		BackgroundColor3 = Color3.fromRGB(20, 24, 36), BorderSizePixel = 0,
		ClipsDescendants = true,
	})
	addCorner(perfNotif, 14)

	local pStroke = Instance.new("UIStroke")
	pStroke.Color = TH.AccOrange; pStroke.Thickness = 2; pStroke.Transparency = 0.15
	pStroke.Parent = perfNotif

	-- Header con ícono
	local pHeader = crear("Frame", {
		Parent = perfNotif, Size = UDim2.new(1, 0, 0, 50),
		BackgroundColor3 = Color3.fromRGB(28, 32, 46), BorderSizePixel = 0,
	})

	crear("TextLabel", {
		Parent = pHeader, Size = UDim2.new(0, 40, 0, 40), Position = UDim2.new(0, 10, 0.5, -20),
		BackgroundTransparency = 1, Text = "⚡", TextColor3 = TH.AccOrange,
		TextSize = 24, Font = Enum.Font.GothamBold,
	})

	crear("TextLabel", {
		Parent = pHeader, Size = UDim2.new(1, -60, 0, 20), Position = UDim2.new(0, 55, 0, 8),
		BackgroundTransparency = 1, Text = "⚠ Rendimiento Bajo Detectado",
		TextColor3 = TH.AccOrange, TextSize = 14, Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	crear("TextLabel", {
		Parent = pHeader, Size = UDim2.new(1, -60, 0, 16), Position = UDim2.new(0, 55, 0, 28),
		BackgroundTransparency = 1, Text = "FPS actual: " .. fpsActual,
		TextColor3 = TH.TextDim, TextSize = 11, Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	-- Descripción
	crear("TextLabel", {
		Parent = perfNotif, Size = UDim2.new(1, -24, 0, 60),
		Position = UDim2.new(0, 12, 0, 60),
		BackgroundTransparency = 1,
		Text = "Tus FPS están muy bajos. ¿Quieres activar Modo Potato?\n\nEsto bajará la calidad gráfica del juego (sombras, fog, partículas) SIN afectar el ESP. Recuperarás muchos FPS.",
		TextColor3 = TH.Text, TextSize = 11, Font = Enum.Font.Gotham,
		TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	-- Botones
	local btnHolder = crear("Frame", {
		Parent = perfNotif, Size = UDim2.new(1, -24, 0, 32),
		Position = UDim2.new(0, 12, 1, -44),
		BackgroundTransparency = 1,
	})

	local btnSi = crear("TextButton", {
		Parent = btnHolder, Size = UDim2.new(0.5, -4, 1, 0), Position = UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = TH.AccGreen, BorderSizePixel = 0,
		Text = "✅ SÍ, activar Modo Potato", TextColor3 = Color3.fromRGB(255, 255, 255),
		TextSize = 11, Font = Enum.Font.GothamBold, AutoButtonColor = false,
	})
	addCorner(btnSi, 6)

	local btnNo = crear("TextButton", {
		Parent = btnHolder, Size = UDim2.new(0.5, -4, 1, 0), Position = UDim2.new(0.5, 4, 0, 0),
		BackgroundColor3 = TH.TogOff, BorderSizePixel = 0,
		Text = "❌ No, dejarlo así", TextColor3 = Color3.fromRGB(255, 255, 255),
		TextSize = 11, Font = Enum.Font.GothamBold, AutoButtonColor = false,
	})
	addCorner(btnNo, 6)

	-- Animación entrada
	perfNotif.Size = UDim2.new(0, 0, 0, 0)
	perfNotif.Position = UDim2.new(0.5, 0, 0.5, 0)
	tw(perfNotif, 0.4, {
		Size = UDim2.new(0, 400, 0, 200),
		Position = UDim2.new(0.5, -200, 0.5, -100),
	}, Enum.EasingStyle.Back)

	local function cerrar()
		tw(perfNotif, 0.3, {
			Size = UDim2.new(0, 0, 0, 0),
			Position = UDim2.new(0.5, 0, 0.5, 0),
		}, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.4); perfNotif:Destroy()
	end

	btnSi.MouseButton1Click:Connect(function()
		activarModoPotato()
		potatoBtn.Text = "✅ MODO POTATO ACTIVO (click para desactivar)"
		cerrar()
	end)

	btnNo.MouseButton1Click:Connect(function()
		State.LowFPSWarned = true
		task.delay(60, function() State.LowFPSWarned = false end)
		cerrar()
	end)

	-- Auto-cerrar después de 15 segundos
	task.delay(15, function()
		if perfNotif and perfNotif.Parent then cerrar() end
	end)
end

-- ============================================================================
-- ALERTAS
-- ============================================================================
local notifCounter = 0

local function crearAlerta(authPlayer, teamData, distancia)
	notifCounter = notifCounter + 1
	local playerKey = tostring(authPlayer.UserId)
	if State.ActiveNotifications[playerKey] then return end

	local notif = crear("Frame", {
		Parent = NotifContainer, Size = UDim2.new(1, 0, 0, 82),
		BackgroundColor3 = Color3.fromRGB(16, 20, 30), BorderSizePixel = 0,
		LayoutOrder = notifCounter, ClipsDescendants = true,
	})
	addCorner(notif, 12)

	local stroke = Instance.new("UIStroke")
	stroke.Color = teamData.color; stroke.Thickness = 2; stroke.Transparency = 0.15
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = notif

	local side = crear("Frame", {
		Parent = notif, Size = UDim2.new(0, 5, 1, -16), Position = UDim2.new(0, 8, 0, 8),
		BackgroundColor3 = teamData.color, BorderSizePixel = 0,
	})
	addCorner(side, 3)

	local iconH = crear("Frame", {
		Parent = notif, Size = UDim2.new(0, 48, 0, 48), Position = UDim2.new(0, 22, 0.5, -24),
		BackgroundColor3 = Color3.fromRGB(26, 32, 44), BorderSizePixel = 0,
	}); addCorner(iconH, 10)

	crear("TextLabel", {
		Parent = iconH, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
		Text = "🚔", TextColor3 = teamData.color, TextSize = 24, Font = Enum.Font.GothamBold,
	})

	crear("TextLabel", {
		Parent = notif, Size = UDim2.new(1, -90, 0, 18), Position = UDim2.new(0, 80, 0, 10),
		BackgroundTransparency = 1, Text = "⚠ AUTORIDAD CERCA",
		TextColor3 = teamData.color, TextSize = 11, Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	crear("TextLabel", {
		Parent = notif, Size = UDim2.new(1, -90, 0, 20), Position = UDim2.new(0, 80, 0, 28),
		BackgroundTransparency = 1, Text = "👤 " .. authPlayer.Name,
		TextColor3 = TH.Text, TextSize = 13, Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})

	crear("TextLabel", {
		Parent = notif, Size = UDim2.new(1, -90, 0, 16), Position = UDim2.new(0, 80, 0, 48),
		BackgroundTransparency = 1,
		Text = "🏷 " .. teamData.name .. "  ·  📏 " .. math.floor(distancia) .. " studs",
		TextColor3 = TH.TextDim, TextSize = 11, Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local pbBG = crear("Frame", {
		Parent = notif, Size = UDim2.new(1, -20, 0, 3), Position = UDim2.new(0, 10, 1, -8),
		BackgroundColor3 = Color3.fromRGB(30, 34, 46), BorderSizePixel = 0,
	}); addCorner(pbBG, 2)

	local pb = crear("Frame", {
		Parent = pbBG, Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = teamData.color, BorderSizePixel = 0,
	}); addCorner(pb, 2)

	State.ActiveNotifications[playerKey] = notif

	notif.Position = UDim2.new(1, 30, 0, 0); notif.BackgroundTransparency = 1
	tw(notif, 0.5, {Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0}, Enum.EasingStyle.Quart)

	TweenService:Create(pb, TweenInfo.new(5, Enum.EasingStyle.Linear),
		{Size = UDim2.new(0, 0, 1, 0)}):Play()

	reproducirSonidoAlerta(teamData.name)

	task.delay(5, function()
		if not notif or not notif.Parent then return end
		local tout = TweenService:Create(notif,
			TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
			{Position = UDim2.new(1, 30, 0, 0), BackgroundTransparency = 1})
		tout:Play()
		for _, obj in ipairs(notif:GetDescendants()) do
			if obj:IsA("TextLabel") then tw(obj, 0.5, {TextTransparency = 1})
			elseif obj:IsA("Frame") then tw(obj, 0.5, {BackgroundTransparency = 1})
			elseif obj:IsA("UIStroke") then tw(obj, 0.5, {Transparency = 1}) end
		end
		tout.Completed:Wait()
		State.ActiveNotifications[playerKey] = nil
		notif:Destroy()
	end)
end

-- BOTONES TEST
local testCounter = 0
local testTeams = {
	{ color = Color3.fromRGB(0, 160, 255), cat = "authority", name = "Policía" },
	{ color = Color3.fromRGB(255, 220, 0), cat = "authority", name = "Patrulla" },
	{ color = Color3.fromRGB(0, 30, 150), cat = "authority", name = "FBI" },
}

testAlertBtn.MouseButton1Click:Connect(function()
	testCounter = testCounter + 1
	local team = testTeams[((testCounter - 1) % 3) + 1]
	crearAlerta({Name = "TEST_" .. team.name, UserId = 900000 + testCounter}, team, 42)
end)

-- ============================================================================
-- DETECCIÓN
-- ============================================================================
local function actualizarCategoria()
	local d = getTeamData(LocalPlayer)
	State.MyCategory = d and d.cat or nil
	State.MyTeamName = LocalPlayer.Team and LocalPlayer.Team.Name or nil
end

local function detectarAutoridades()
	if not State.Running then return end
	local totalAuths, nearAuths = 0, 0
	local statusText = ""
	local espCount = 0
	for _ in pairs(State.ESPData) do espCount = espCount + 1 end

	if not State.Settings.AuthorityAlert then
		statusText = "⏸ Alertas OFF"
	elseif State.MyCategory ~= "civilian" then
		statusText = "⚠ No eres civil"
	else
		local myChar = LocalPlayer.Character
		local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not myHRP then
			statusText = "❌ Sin HRP"
		else
			local ahora = tick()
			local radio = State.Settings.DetectionRadius
			for _, p in ipairs(Players:GetPlayers()) do
				if p == LocalPlayer then continue end
				if esMiEquipo(p) then continue end
				local td = getTeamData(p)
				if not td or td.cat ~= "authority" then continue end
				totalAuths = totalAuths + 1
				local ch = p.Character
				if not ch then continue end
				local hrp = ch:FindFirstChild("HumanoidRootPart")
				if not hrp then continue end
				local dist = (hrp.Position - myHRP.Position).Magnitude
				if dist > radio then continue end
				nearAuths = nearAuths + 1
				local lt = State.LastNotified[p.UserId] or 0
				if (ahora - lt) < 15 then continue end
				State.LastNotified[p.UserId] = ahora
				crearAlerta(p, td, dist)
			end
			statusText = "✅ Activo"
		end
	end

	DebugMyTeam.Text = "Mi equipo: " .. (State.MyTeamName or "ninguno") .. " [" .. (State.MyCategory or "null") .. "]"
	DebugAuths.Text = "Autoridades totales: " .. totalAuths
	DebugNear.Text = "En radio " .. State.Settings.DetectionRadius .. "s: " .. nearAuths
	DebugStatus.Text = "Status: " .. statusText
	DebugESPs.Text = "ESPs: " .. espCount .. " | Potato: " .. (State.PotatoModeActive and "ON 🥔" or "OFF")
end

local function repararESPs()
	if not State.Running then return end
	for _, player in ipairs(Players:GetPlayers()) do
		if player == LocalPlayer then continue end
		local userId = player.UserId
		local char = player.Character
		if not char or not char.Parent then
			if State.ESPData[userId] then destruirTodoESPDelPlayer(userId) end
			continue
		end
		if State.Settings.TeamCheckOnly and esMiEquipo(player) then
			destruirTodoESPDelPlayer(userId); continue
		end
		local esp = State.ESPData[userId]
		local needUpdate = false
		if not esp then needUpdate = true
		elseif esp.character ~= char then needUpdate = true
		elseif State.Settings.HighlightESP and (not esp.highlight or not esp.highlight.Parent) then needUpdate = true
		elseif not State.Settings.HighlightESP and esp.highlight then needUpdate = true
		else
			local necesitaBB = State.Settings.NamesESP or State.Settings.DistanceESP
			if necesitaBB and (not esp.billboard or not esp.billboard.Parent) then needUpdate = true
			elseif not necesitaBB and esp.billboard then needUpdate = true end
		end
		if needUpdate then actualizarESP3D(player) end
	end
	for userId, _ in pairs(State.ESPData) do
		local exists = false
		for _, p in ipairs(Players:GetPlayers()) do
			if p.UserId == userId then exists = true; break end
		end
		if not exists then destruirESPCompleto(userId) end
	end
end

-- EVENTOS
local function conectarPlayer(player)
	if player == LocalPlayer then return end
	local c1 = player.CharacterAdded:Connect(function()
		if not State.Running then return end
		task.wait(0.8); actualizarESP3D(player)
	end)
	local c2 = player:GetPropertyChangedSignal("Team"):Connect(function()
		if not State.Running then return end
		task.wait(0.2); actualizarESP3D(player)
	end)
	Connections["p_" .. player.UserId] = {c1, c2}
	if player.Character then
		task.spawn(function() task.wait(0.5); if State.Running then actualizarESP3D(player) end end)
	end
end

Connections["PA"] = Players.PlayerAdded:Connect(conectarPlayer)
Connections["PR"] = Players.PlayerRemoving:Connect(function(p)
	destruirESPCompleto(p.UserId); State.LastNotified[p.UserId] = nil
	if Connections["p_" .. p.UserId] then
		for _, c in ipairs(Connections["p_" .. p.UserId]) do pcall(function() c:Disconnect() end) end
	end
end)

Connections["MT"] = LocalPlayer:GetPropertyChangedSignal("Team"):Connect(function()
	if not State.Running then return end
	actualizarCategoria(); State.LastNotified = {}
end)

Connections["MC"] = LocalPlayer.CharacterAdded:Connect(function()
	if not State.Running then return end; task.wait(1); actualizarCategoria()
end)

actualizarCategoria()
for _, p in ipairs(Players:GetPlayers()) do conectarPlayer(p) end

-- 🆕 Loops con rate según performance mode
task.spawn(function()
	while State.Running do
		pcall(repararESPs)
		local perfMode = PERF_MODES[State.Settings.PerformanceMode]
		task.wait(perfMode.updateRate)
	end
end)

task.spawn(function()
	while State.Running do
		pcall(detectarAutoridades)
		task.wait(1)
	end
end)

-- WELCOME
task.wait(0.5)
local Welcome = crear("Frame", {
	Parent = ScreenGui, Size = UDim2.new(0, 420, 0, 140),
	Position = UDim2.new(0.5, -210, 0.5, -70),
	BackgroundColor3 = Color3.fromRGB(16, 20, 30), BorderSizePixel = 0, ClipsDescendants = true,
})
addCorner(Welcome, 14)

local wStr = Instance.new("UIStroke")
wStr.Color = TH.Accent; wStr.Thickness = 2; wStr.Transparency = 0.2; wStr.Parent = Welcome

local wGrad = Instance.new("UIGradient")
wGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 40, 70)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(15, 18, 28)),
})
wGrad.Rotation = 135; wGrad.Parent = Welcome

crear("TextLabel", {
	Parent = Welcome, Size = UDim2.new(0, 60, 0, 40), Position = UDim2.new(0.5, -30, 0, 12),
	BackgroundTransparency = 1, Text = "⚡", TextSize = 34, Font = Enum.Font.GothamBold,
})

crear("TextLabel", {
	Parent = Welcome, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 0, 56),
	BackgroundTransparency = 1, Text = "ESP ULTIMATE v6.0 · PERFORMANCE",
	TextColor3 = TH.Accent, TextSize = 14, Font = Enum.Font.GothamBold,
})

crear("TextLabel", {
	Parent = Welcome, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 0, 80),
	BackgroundTransparency = 1, Text = "Hecho por Hosito 171",
	TextColor3 = Color3.fromRGB(220, 225, 240), TextSize = 12, Font = Enum.Font.GothamSemibold,
})

crear("TextLabel", {
	Parent = Welcome, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 100),
	BackgroundTransparency = 1, Text = "🎮 4 Modos · 🥔 Potato Mode · 📊 FPS Tracker",
	TextColor3 = Color3.fromRGB(140, 148, 165), TextSize = 10, Font = Enum.Font.Gotham,
})

Welcome.Size = UDim2.new(0, 0, 0, 0); Welcome.Position = UDim2.new(0.5, 0, 0.5, 0)
Welcome.BackgroundTransparency = 1
tw(Welcome, 0.6, {
	Size = UDim2.new(0, 420, 0, 140),
	Position = UDim2.new(0.5, -210, 0.5, -70),
	BackgroundTransparency = 0,
}, Enum.EasingStyle.Back)

task.spawn(function()
	local rot = 135
	while Welcome and Welcome.Parent and State.Running do
		rot = rot + 1; if wGrad then wGrad.Rotation = rot end; task.wait(0.04)
	end
end)

task.delay(4, function()
	if not Welcome or not Welcome.Parent then return end
	tw(Welcome, 0.5, {
		Size = UDim2.new(0, 0, 0, 0), Position = UDim2.new(0.5, 0, 0.5, 0),
		BackgroundTransparency = 1,
	}, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
	for _, obj in ipairs(Welcome:GetDescendants()) do
		if obj:IsA("TextLabel") then tw(obj, 0.4, {TextTransparency = 1})
		elseif obj:IsA("Frame") then tw(obj, 0.4, {BackgroundTransparency = 1})
		elseif obj:IsA("UIStroke") then tw(obj, 0.4, {Transparency = 1}) end
	end
	task.wait(0.6); if Welcome then Welcome:Destroy() end
end)

print("  ✅ v6.0 Performance cargado")
print("  🎮 Modo activo: " .. State.Settings.PerformanceMode)
print("  📊 FPS Counter activo")
print("  🥔 Modo Potato disponible")
