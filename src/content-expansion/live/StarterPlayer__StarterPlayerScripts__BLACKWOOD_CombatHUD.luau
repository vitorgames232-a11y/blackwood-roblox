--!strict
-- BLACKWOOD 2.0 // Official combat HUD
-- Presentation only. Server systems and ACS remain authoritative.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- The official selector replaces only the default Backpack presentation.
-- Tools and the existing BLACKWOOD/ACS equip remotes remain authoritative.
local function suppressDefaultBackpack()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end)
end
suppressDefaultBackpack()

local function settleBackpackSuppression()
	-- Tool equip/unequip callbacks inside ACS can briefly re-enable CoreGui.
	-- Reassert at the end of the same event chain and once after the transition.
	suppressDefaultBackpack()
	task.defer(suppressDefaultBackpack)
	task.delay(0.12, suppressDefaultBackpack)
end
local remotes = ReplicatedStorage:WaitForChild("CreatureGameRemotes")
local zombieHUD = remotes:WaitForChild("ZombieHUD") :: RemoteEvent
local feedbackRemote = remotes:WaitForChild("PurchaseFeedback") :: RemoteEvent
local equipRemote = remotes:WaitForChild("EquipWeaponSlot") :: RemoteEvent
local catalogModule = require(ReplicatedStorage:WaitForChild("BLACKWOOD_WeaponCatalog"))
local weaponCatalog = catalogModule.Weapons or {}
local previewModels = ReplicatedStorage:FindFirstChild("WeaponPreviewModels")

local C = {
	void = Color3.fromRGB(4, 5, 7),
	panel = Color3.fromRGB(8, 9, 12),
	panelRaised = Color3.fromRGB(14, 16, 20),
	panelSoft = Color3.fromRGB(21, 23, 27),
	metal = Color3.fromRGB(65, 68, 72),
	metalDark = Color3.fromRGB(35, 38, 42),
	red = Color3.fromRGB(201, 15, 36),
	redBright = Color3.fromRGB(242, 26, 51),
	redDark = Color3.fromRGB(91, 9, 19),
	blood = Color3.fromRGB(126, 10, 25),
	bone = Color3.fromRGB(232, 228, 217),
	muted = Color3.fromRGB(148, 145, 139),
	dim = Color3.fromRGB(91, 91, 89),
	olive = Color3.fromRGB(105, 127, 70),
	oliveBright = Color3.fromRGB(137, 160, 84),
	gold = Color3.fromRGB(205, 164, 77),
}

-- ForgeGUI BLACKWOOD HUD kit V1. These are presentation assets only; all
-- values and interactions continue to come from the existing BLACKWOOD/ACS systems.
local ASSET = {
	CompactFrame = "rbxassetid://89979851577463",
	StatusBar = "rbxassetid://88699036787313",
	WeaponPanel = "rbxassetid://119718408803404",
	SelectorCard = "rbxassetid://123643462549483",
	Medkit = "rbxassetid://107202720230179",
}

local function make(className: string, parent: Instance, properties: {[string]: any}?): any
	local object = Instance.new(className)
	for key, value in pairs(properties or {}) do
		(object :: any)[key] = value
	end
	object.Parent = parent
	return object
end

local function addSkin(
	parent: GuiObject,
	image: string,
	zIndex: number,
	position: UDim2?,
	size: UDim2?,
	transparency: number?
): ImageLabel
	return make("ImageLabel", parent, {
		Name = "ForgeSkin",
		Position = position or UDim2.fromScale(0, 0),
		Size = size or UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Image = image,
		ImageTransparency = transparency or 0,
		ScaleType = Enum.ScaleType.Stretch,
		ZIndex = zIndex,
	}) :: ImageLabel
end

local function corner(parent: Instance, radius: number)
	return make("UICorner", parent, {CornerRadius = UDim.new(0, radius)})
end

local function stroke(parent: Instance, color: Color3, transparency: number?, thickness: number?)
	return make("UIStroke", parent, {
		Color = color,
		Transparency = transparency or 0,
		Thickness = thickness or 1,
	})
end

local function textConstraint(parent: Instance, minSize: number, maxSize: number)
	return make("UITextSizeConstraint", parent, {MinTextSize = minSize, MaxTextSize = maxSize})
end

local function addPanelFinish(panel: GuiObject, accentColor: Color3?): UIStroke
	corner(panel, 5)
	local outline = stroke(panel, accentColor or C.metal, 0.22, 1)
	-- UIGradient on CanvasGroup tints the entire composited group, including text.
	-- Keep CanvasGroup typography at full contrast; plain Frames may still use the plate gradient.
	if not panel:IsA("CanvasGroup") then
		make("UIGradient", panel, {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, C.panelRaised),
				ColorSequenceKeypoint.new(0.55, C.panel),
				ColorSequenceKeypoint.new(1, C.void),
			}),
			Rotation = 90,
		})
	end
	return outline
end

local function addTopRail(panel: GuiObject, leftInset: number?, rightInset: number?): Frame
	return make("Frame", panel, {
		Name = "BloodRail",
		Position = UDim2.fromOffset(leftInset or 10, 0),
		Size = UDim2.new(1, -((leftInset or 10) + (rightInset or 10)), 0, 2),
		BackgroundColor3 = C.red,
		BorderSizePixel = 0,
		ZIndex = panel.ZIndex + 2,
	})
end

local function addEdgeNotches(panel: GuiObject)
	for _, x in ipairs({0, 1}) do
		local anchor = x == 0 and Vector2.new(0, 0.5) or Vector2.new(1, 0.5)
		make("Frame", panel, {
			AnchorPoint = anchor,
			Position = UDim2.new(x, x == 0 and -2 or 2, 0.5, 0),
			Size = UDim2.fromOffset(4, 30),
			BackgroundColor3 = C.redDark,
			BorderSizePixel = 0,
			ZIndex = panel.ZIndex + 1,
		})
	end
end

local old = playerGui:FindFirstChild("BLACKWOOD_CombatHUD")
if old then old:Destroy() end

local gui = make("ScreenGui", playerGui, {
	Name = "BLACKWOOD_CombatHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 36,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = false,
}) :: ScreenGui

-- TOP LEFT // CREDITS
local creditsPanel = make("CanvasGroup", gui, {
	Name = "Credits",
	Position = UDim2.fromOffset(24, 72),
	Size = UDim2.fromOffset(214, 68),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 20,
}) :: CanvasGroup
addSkin(creditsPanel, ASSET.CompactFrame, 21)
local creditsStroke = addPanelFinish(creditsPanel, C.redDark)
addTopRail(creditsPanel, 12, 12)
addEdgeNotches(creditsPanel)
local creditIcon = make("Frame", creditsPanel, {
	Name = "Icon",
	Position = UDim2.fromOffset(12, 13),
	Size = UDim2.fromOffset(42, 42),
	BackgroundColor3 = C.gold,
	BackgroundTransparency = 0.82,
	BorderSizePixel = 0,
	ZIndex = 22,
})
corner(creditIcon, 4)
stroke(creditIcon, C.gold, 0.35, 1)
for index = 0, 2 do
	make("Frame", creditIcon, {
		Position = UDim2.fromOffset(9 + index * 4, 12 + index * 7),
		Size = UDim2.fromOffset(23, 6),
		BackgroundColor3 = C.gold,
		BorderSizePixel = 0,
		Rotation = index == 1 and -4 or 0,
		ZIndex = 23,
	})
end
make("TextLabel", creditsPanel, {
	Name = "Caption",
	Position = UDim2.fromOffset(66, 10),
	Size = UDim2.fromOffset(130, 17),
	BackgroundTransparency = 1,
	Text = "CRÉDITOS",
	TextColor3 = C.muted,
	Font = Enum.Font.GothamBold,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 22,
})
local creditsValue = make("TextLabel", creditsPanel, {
	Name = "Value",
	Position = UDim2.fromOffset(66, 25),
	Size = UDim2.fromOffset(132, 30),
	BackgroundTransparency = 1,
	Text = "00000",
	TextColor3 = C.bone,
	Font = Enum.Font.GothamBlack,
	TextSize = 25,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 22,
}) :: TextLabel
local creditGain = make("TextLabel", creditsPanel, {
	Name = "Gain",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 8),
	Size = UDim2.fromOffset(80, 18),
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = C.gold,
	TextTransparency = 1,
	Font = Enum.Font.GothamBlack,
	TextSize = 11,
	TextXAlignment = Enum.TextXAlignment.Right,
	ZIndex = 24,
}) :: TextLabel

-- TOP CENTER // WAVE
local wavePanel = make("CanvasGroup", gui, {
	Name = "Wave",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 18),
	Size = UDim2.fromOffset(280, 72),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 20,
}) :: CanvasGroup
addSkin(wavePanel, ASSET.CompactFrame, 21)
local waveStroke = addPanelFinish(wavePanel, C.redDark)
addTopRail(wavePanel, 22, 22)
addEdgeNotches(wavePanel)
local waveScale = make("UIScale", wavePanel, {Scale = 1}) :: UIScale
make("TextLabel", wavePanel, {
	Name = "Caption",
	Position = UDim2.fromOffset(18, 8),
	Size = UDim2.new(1, -36, 0, 17),
	BackgroundTransparency = 1,
	Text = "ZONA DE CONTENÇÃO",
	TextColor3 = C.muted,
	Font = Enum.Font.GothamBold,
	TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 22,
})
local waveValue = make("TextLabel", wavePanel, {
	Name = "Value",
	Position = UDim2.fromOffset(16, 24),
	Size = UDim2.new(1, -32, 0, 35),
	BackgroundTransparency = 1,
	Text = "ONDA 00",
	TextColor3 = C.bone,
	Font = Enum.Font.GothamBlack,
	TextSize = 27,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 22,
}) :: TextLabel
make("TextLabel", wavePanel, {
	Name = "Sigil",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, -10),
	Size = UDim2.fromOffset(38, 18),
	BackgroundTransparency = 1,
	Text = "◇",
	TextColor3 = C.red,
	TextSize = 15,
	Font = Enum.Font.GothamBlack,
	ZIndex = 23,
})

-- TOP RIGHT // THREATS
local threatPanel = make("CanvasGroup", gui, {
	Name = "Threats",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -24, 0, 72),
	Size = UDim2.fromOffset(236, 68),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 20,
}) :: CanvasGroup
addSkin(threatPanel, ASSET.CompactFrame, 21)
local threatStroke = addPanelFinish(threatPanel, C.redDark)
addTopRail(threatPanel, 12, 12)
addEdgeNotches(threatPanel)
local skull = make("TextLabel", threatPanel, {
	Position = UDim2.fromOffset(12, 12),
	Size = UDim2.fromOffset(42, 42),
	BackgroundColor3 = C.redDark,
	BackgroundTransparency = 0.4,
	BorderSizePixel = 0,
	Text = "☠",
	TextColor3 = C.redBright,
	Font = Enum.Font.GothamBlack,
	TextSize = 21,
	ZIndex = 22,
})
corner(skull, 21)
local threatValue = make("TextLabel", threatPanel, {
	Position = UDim2.fromOffset(66, 9),
	Size = UDim2.fromOffset(155, 25),
	BackgroundTransparency = 1,
	Text = "AMEAÇAS 000",
	TextColor3 = C.bone,
	Font = Enum.Font.GothamBlack,
	TextSize = 17,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 22,
}) :: TextLabel
local threatObjective = make("TextLabel", threatPanel, {
	Position = UDim2.fromOffset(66, 36),
	Size = UDim2.fromOffset(155, 18),
	BackgroundTransparency = 1,
	Text = "ELIMINE A HORDA",
	TextColor3 = C.redBright,
	Font = Enum.Font.GothamBold,
	TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 22,
}) :: TextLabel

-- BOTTOM LEFT // VITALS
local vitals = make("CanvasGroup", gui, {
	Name = "Vitals",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 24, 1, -24),
	Size = UDim2.fromOffset(336, 96),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 20,
}) :: CanvasGroup
local vitalsStroke = addPanelFinish(vitals, C.redDark)
addTopRail(vitals, 12, 50)
local function makeVitalRow(name: string, y: number, iconText: string, color: Color3)
	addSkin(vitals, ASSET.StatusBar, 21, UDim2.fromOffset(0, y - 10), UDim2.new(1, 0, 0, 53), 0.03)
	local icon = make("TextLabel", vitals, {
		Name = name .. "Icon",
		Position = UDim2.fromOffset(12, y),
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = C.panelSoft,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		Text = name == "Health" and "" or iconText,
		TextColor3 = color,
		Font = Enum.Font.GothamBlack,
		TextSize = 14,
		ZIndex = 22,
	})
	corner(icon, 16)
	stroke(icon, color, 0.35, 1)
	if name == "Health" then
		addSkin(icon, ASSET.Medkit, 24, UDim2.fromOffset(4, 4), UDim2.new(1, -8, 1, -8), 0)
	end
	local value = make("TextLabel", vitals, {
		Name = name .. "Value",
		Position = UDim2.fromOffset(54, y),
		Size = UDim2.fromOffset(104, 18),
		BackgroundTransparency = 1,
		Text = name == "Health" and "100 / 100" or "100 / 100",
		TextColor3 = C.bone,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
	}) :: TextLabel
	local track = make("Frame", vitals, {
		Name = name .. "Track",
		Position = UDim2.fromOffset(54, y + 21),
		Size = UDim2.fromOffset(262, 8),
		BackgroundColor3 = C.metalDark,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		ZIndex = 22,
	})
	corner(track, 3)
	local fill = make("Frame", track, {
		Name = "Fill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = 23,
	}) :: Frame
	corner(fill, 3)
	make("UIGradient", fill, {
		Color = ColorSequence.new(color:Lerp(Color3.new(0, 0, 0), 0.18), color:Lerp(Color3.new(1, 1, 1), 0.12)),
	})
	return value, fill
end
local healthValue, healthFill = makeVitalRow("Health", 13, "+", C.redBright)
local staminaValue, staminaFill = makeVitalRow("Stamina", 54, ">", C.oliveBright)
local lowHealthTween: Tween? = nil

-- BOTTOM RIGHT // WEAPON
local weaponPanel = make("CanvasGroup", gui, {
	Name = "Weapon",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -24, 1, -24),
	Size = UDim2.fromOffset(372, 128),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 20,
	Visible = false,
}) :: CanvasGroup
addSkin(weaponPanel, ASSET.WeaponPanel, 21)
local weaponStroke = addPanelFinish(weaponPanel, C.redDark)
addTopRail(weaponPanel, 12, 12)
addEdgeNotches(weaponPanel)
local weaponPreview = make("ViewportFrame", weaponPanel, {
	Name = "Preview",
	Position = UDim2.fromOffset(12, 24),
	Size = UDim2.fromOffset(150, 76),
	BackgroundColor3 = C.void,
	BackgroundTransparency = 0.38,
	BorderSizePixel = 0,
	Ambient = Color3.fromRGB(190, 190, 190),
	LightColor = Color3.fromRGB(255, 233, 214),
	LightDirection = Vector3.new(-1, -0.4, -1),
	ZIndex = 22,
}) :: ViewportFrame
corner(weaponPreview, 3)
local world = make("WorldModel", weaponPreview, {Name = "World"}) :: WorldModel
local previewCamera = make("Camera", weaponPreview, {Name = "Camera", FieldOfView = 26}) :: Camera
weaponPreview.CurrentCamera = previewCamera
local weaponName = make("TextLabel", weaponPanel, {
	Position = UDim2.fromOffset(176, 17),
	Size = UDim2.fromOffset(182, 28),
	BackgroundTransparency = 1,
	Text = "SEM ARMA",
	TextColor3 = C.bone,
	Font = Enum.Font.GothamBlack,
	TextSize = 19,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 22,
}) :: TextLabel
local weaponCaliber = make("TextLabel", weaponPanel, {
	Position = UDim2.fromOffset(176, 43),
	Size = UDim2.fromOffset(100, 17),
	BackgroundTransparency = 1,
	Text = "CALIBRE --",
	TextColor3 = C.muted,
	Font = Enum.Font.GothamBold,
	TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 22,
}) :: TextLabel
local fireMode = make("TextLabel", weaponPanel, {
	Position = UDim2.fromOffset(176, 65),
	Size = UDim2.fromOffset(72, 21),
	BackgroundColor3 = C.redDark,
	BackgroundTransparency = 0.18,
	BorderSizePixel = 0,
	Text = "SEMI",
	TextColor3 = C.bone,
	Font = Enum.Font.GothamBlack,
	TextSize = 9,
	ZIndex = 22,
}) :: TextLabel
corner(fireMode, 3)
local ammoValue = make("TextLabel", weaponPanel, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 54),
	Size = UDim2.fromOffset(112, 38),
	BackgroundTransparency = 1,
	Text = "0 / 0",
	TextColor3 = C.bone,
	Font = Enum.Font.GothamBlack,
	TextSize = 27,
	TextXAlignment = Enum.TextXAlignment.Right,
	ZIndex = 22,
}) :: TextLabel
local weaponStatus = make("TextLabel", weaponPanel, {
	Position = UDim2.fromOffset(176, 91),
	Size = UDim2.fromOffset(182, 18),
	BackgroundTransparency = 1,
	Text = "PRONTO",
	TextColor3 = C.muted,
	Font = Enum.Font.GothamBold,
	TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Right,
	ZIndex = 22,
}) :: TextLabel
local ammoTrack = make("Frame", weaponPanel, {
	Position = UDim2.fromOffset(12, 112),
	Size = UDim2.new(1, -24, 0, 5),
	BackgroundColor3 = C.metalDark,
	BorderSizePixel = 0,
	ZIndex = 22,
})
corner(ammoTrack, 2)
local ammoFill = make("Frame", ammoTrack, {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = C.bone,
	BorderSizePixel = 0,
	ZIndex = 23,
}) :: Frame
corner(ammoFill, 2)

-- RIGHT SIDE // TEMPORARY WEAPON SELECTOR
local selector = make("CanvasGroup", gui, {
	Name = "WeaponSelector",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, 285, 0.5, 0),
	Size = UDim2.fromOffset(260, 190),
	BackgroundTransparency = 1,
	GroupTransparency = 1,
	Visible = false,
	ZIndex = 30,
}) :: CanvasGroup
local selectorLayout = make("UIListLayout", selector, {
	Padding = UDim.new(0, 7),
	SortOrder = Enum.SortOrder.LayoutOrder,
})
local slotKinds = {"PRIMÁRIA", "SECUNDÁRIA", "CORPO A CORPO"}
local slotWidgets: {[number]: {button: TextButton, stroke: UIStroke, skin: ImageLabel, key: TextLabel, name: TextLabel, kind: TextLabel}} = {}
for slot = 1, 3 do
	local button = make("TextButton", selector, {
		Name = "Slot" .. slot,
		LayoutOrder = slot,
		Size = UDim2.new(1, -2, 0, 56),
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 31,
	}) :: TextButton
	corner(button, 4)
	local outline = stroke(button, C.metal, 0.35, 1)
	local skin = addSkin(button, ASSET.SelectorCard, 31, nil, nil, 0.10)
	local key = make("TextLabel", button, {
		Position = UDim2.fromOffset(8, 9),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = C.panelSoft,
		BorderSizePixel = 0,
		Text = tostring(slot),
		TextColor3 = C.muted,
		Font = Enum.Font.GothamBlack,
		TextSize = 14,
		ZIndex = 32,
	}) :: TextLabel
	corner(key, 17)
	local name = make("TextLabel", button, {
		Position = UDim2.fromOffset(52, 8),
		Size = UDim2.new(1, -62, 0, 22),
		BackgroundTransparency = 1,
		Text = "VAZIO",
		TextColor3 = C.bone,
		Font = Enum.Font.GothamBlack,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 32,
	}) :: TextLabel
	local kind = make("TextLabel", button, {
		Position = UDim2.fromOffset(52, 30),
		Size = UDim2.new(1, -62, 0, 15),
		BackgroundTransparency = 1,
		Text = slotKinds[slot],
		TextColor3 = C.dim,
		Font = Enum.Font.GothamBold,
		TextSize = 8,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 32,
	}) :: TextLabel
	button.Activated:Connect(function()
		if UserInputService.TouchEnabled and player:GetAttribute("InArena") == true
			and player:GetAttribute("Downed") ~= true and player:GetAttribute("AwaitingRespawn") ~= true
			and player:GetAttribute("HobgoblinShopOpen") ~= true then
			equipRemote:FireServer("Equip", slot)
		end
	end)
	slotWidgets[slot] = {button = button, stroke = outline, skin = skin, key = key, name = name, kind = kind}
end

-- BOSS // SPECIAL STATE
local bossPanel = make("CanvasGroup", gui, {
	Name = "Boss",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 102),
	Size = UDim2.fromOffset(650, 88),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.04,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 24,
}) :: CanvasGroup
local bossStroke = addPanelFinish(bossPanel, C.red)
addTopRail(bossPanel, 16, 16)
addEdgeNotches(bossPanel)
local bossName = make("TextLabel", bossPanel, {
	Position = UDim2.fromOffset(18, 8),
	Size = UDim2.new(0.62, -18, 0, 21),
	BackgroundTransparency = 1,
	Text = "AMEAÇA PRIORITÁRIA",
	TextColor3 = C.bone,
	Font = Enum.Font.GothamBlack,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 26,
}) :: TextLabel
local bossHealthText = make("TextLabel", bossPanel, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -18, 0, 8),
	Size = UDim2.new(0.36, 0, 0, 21),
	BackgroundTransparency = 1,
	Text = "0 / 0",
	TextColor3 = C.bone,
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Right,
	ZIndex = 26,
}) :: TextLabel
local bossTrack = make("Frame", bossPanel, {
	Position = UDim2.fromOffset(18, 34),
	Size = UDim2.new(1, -36, 0, 10),
	BackgroundColor3 = C.metalDark,
	BorderSizePixel = 0,
	ZIndex = 26,
})
corner(bossTrack, 4)
local bossFill = make("Frame", bossTrack, {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = C.redBright,
	BorderSizePixel = 0,
	ZIndex = 27,
}) :: Frame
corner(bossFill, 4)
local bossState = make("TextLabel", bossPanel, {
	Position = UDim2.fromOffset(18, 50),
	Size = UDim2.new(0.46, -18, 0, 17),
	BackgroundTransparency = 1,
	Text = "FASE 01 // AMEAÇA ATIVA",
	TextColor3 = C.redBright,
	Font = Enum.Font.GothamBold,
	TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 26,
}) :: TextLabel
local bossContribution = make("TextLabel", bossPanel, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -18, 0, 50),
	Size = UDim2.new(0.54, 0, 0, 30),
	BackgroundTransparency = 1,
	Text = "AGUARDANDO PRIMEIRO IMPACTO",
	TextColor3 = C.muted,
	Font = Enum.Font.GothamBold,
	TextSize = 8,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextWrapped = true,
	ZIndex = 26,
}) :: TextLabel

-- TEMPORARY FEEDBACK
local toast = make("CanvasGroup", gui, {
	Name = "Feedback",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, -70),
	Size = UDim2.fromOffset(360, 54),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.06,
	BorderSizePixel = 0,
	GroupTransparency = 1,
	Visible = false,
	ZIndex = 40,
}) :: CanvasGroup
local toastStroke = addPanelFinish(toast, C.redDark)
local toastAccent = make("Frame", toast, {
	Size = UDim2.new(0, 4, 1, -12),
	Position = UDim2.fromOffset(0, 6),
	BackgroundColor3 = C.red,
	BorderSizePixel = 0,
	ZIndex = 42,
})
local toastTitle = make("TextLabel", toast, {
	Position = UDim2.fromOffset(16, 7),
	Size = UDim2.new(1, -28, 0, 17),
	BackgroundTransparency = 1,
	Text = "BLACKWOOD",
	TextColor3 = C.redBright,
	Font = Enum.Font.GothamBlack,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 42,
}) :: TextLabel
local toastMessage = make("TextLabel", toast, {
	Position = UDim2.fromOffset(16, 25),
	Size = UDim2.new(1, -28, 0, 20),
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = C.bone,
	Font = Enum.Font.GothamBold,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 42,
}) :: TextLabel

-- DOWNED / DEATH
local stateOverlay = make("Frame", gui, {
	Name = "SpecialState",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = C.blood,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 50,
}) :: Frame
make("UIGradient", stateOverlay, {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(0.30, 1),
		NumberSequenceKeypoint.new(0.70, 1),
		NumberSequenceKeypoint.new(1, 0.18),
	}),
})
local stateCard = make("CanvasGroup", stateOverlay, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.72),
	Size = UDim2.fromOffset(430, 90),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.08,
	BorderSizePixel = 0,
	ZIndex = 52,
}) :: CanvasGroup
addPanelFinish(stateCard, C.red)
addTopRail(stateCard, 14, 14)
local stateTitle = make("TextLabel", stateCard, {
	Position = UDim2.fromOffset(16, 12),
	Size = UDim2.new(1, -32, 0, 30),
	BackgroundTransparency = 1,
	Text = "OPERADOR CAÍDO",
	TextColor3 = C.bone,
	Font = Enum.Font.GothamBlack,
	TextSize = 20,
	ZIndex = 54,
}) :: TextLabel
local stateMessage = make("TextLabel", stateCard, {
	Position = UDim2.fromOffset(16, 46),
	Size = UDim2.new(1, -32, 0, 28),
	BackgroundTransparency = 1,
	Text = "UM ALIADO COM KIT MÉDICO PODE REVIVER // 20s",
	TextColor3 = C.redBright,
	Font = Enum.Font.GothamBold,
	TextSize = 11,
	ZIndex = 54,
}) :: TextLabel

local currentWave = 0
local lastPoints: number? = nil
local selectorToken = 0
local toastToken = 0
local suppressedQuickbar: GuiObject? = nil
local suppressedQuickbarWasVisible = false
local downedDeadline: number? = nil
local humanoid: Humanoid? = nil
local healthConnection: RBXScriptConnection? = nil
local maxHealthConnection: RBXScriptConnection? = nil
local acsRoot: GuiObject? = nil
local acsConnections: {RBXScriptConnection} = {}
local renderedWeapon = ""

local bossActionNames = {
	Awakening = "O REI ROMPE O SELO",
	Hunting = "EM PERSEGUIÇÃO",
	BrutalSwing = "GOLPE BRUTAL",
	GraveSlam = "IMPACTO SEPULCRAL",
	ChargeWindup = "PREPARE-SE: INVESTIDA",
	GolemCharge = "INVESTIDA DO COLOSSO",
	ChargeRecover = "RECUPERANDO A GUARDA",
	SupernaturalBurst = "EXPLOSÃO SOBRENATURAL",
	PhaseAwakening = "FASE DOIS: IRA DESPERTA",
	Staggered = "GUARDA ROMPIDA",
	Defeated = "AMEAÇA ELIMINADA",
}

local previewRotation: {[string]: CFrame} = {
	MP5 = CFrame.Angles(0, math.rad(90), 0),
	HK416 = CFrame.new(),
	HK33 = CFrame.Angles(0, 0, math.rad(-90)),
	M870 = CFrame.Angles(0, 0, math.rad(-90)),
	USP = CFrame.new(),
	R700 = CFrame.Angles(0, 0, math.rad(-90)),
}

-- New ACS models have a normalized Handle; derive a consistent side view.
for _,id in require(ReplicatedStorage.BLACKWOOD_ContentExpansion).Order do
 local d=require(ReplicatedStorage.BLACKWOOD_ContentExpansion).Weapons[id]
 previewRotation[id]=d.slot==3 and CFrame.Angles(0,0,math.rad(-60)) or CFrame.Angles(0,math.rad(-90),0)
end
local function normalize(value: any): string
	return string.upper(tostring(value or "")):gsub("[^%w]", "")
end

local function resolvePreview(id: string, displayName: string): Model?
	if not previewModels then return nil end
	for _, candidateName in ipairs({id, displayName}) do
		local direct = previewModels:FindFirstChild(candidateName)
		if direct and direct:IsA("Model") then return direct end
	end
	local a, b = normalize(id), normalize(displayName)
	for _, candidate in ipairs(previewModels:GetChildren()) do
		if candidate:IsA("Model") then
			local key = normalize(candidate.Name)
			if key == a or key == b then return candidate end
		end
	end
	return nil
end

local function transformModel(model: Model, transform: CFrame)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CFrame = transform * descendant.CFrame
		end
	end
end

local function renderWeapon(id: string, displayName: string)
	local template = resolvePreview(id, displayName)
	local resolvedName = template and template.Name or ""
	if resolvedName == renderedWeapon then return end
	renderedWeapon = resolvedName
	world:ClearAllChildren()
	if not template then return end
	local model = template:Clone()
	model.Name = "Weapon"
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BaseScript") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
			descendant.CastShadow = false
			-- A Tool's Handle is often the visible weapon mesh (not a helper).
			-- Hide only known rig/aim helpers so pistols are not reduced to a magazine.
			if table.find({"AimPart", "VMRoot", "FlashPoint", "LaserPoint"}, descendant.Name) then
				descendant.Transparency = 1
			end
		end
	end
	model.Parent = world
	local boxCFrame = model:GetBoundingBox()
	transformModel(model, CFrame.new(-boxCFrame.Position))
	transformModel(model, previewRotation[resolvedName] or CFrame.new())
	local centered, size = model:GetBoundingBox()
	transformModel(model, CFrame.new(-centered.Position))
	centered, size = model:GetBoundingBox()
	local vFov = math.rad(previewCamera.FieldOfView)
	local aspect = math.max(weaponPreview.AbsoluteSize.X / math.max(weaponPreview.AbsoluteSize.Y, 1), 1)
	local hFov = 2 * math.atan(math.tan(vFov / 2) * aspect)
	local distance = math.max(size.X / (2 * math.tan(hFov / 2)), size.Y / (2 * math.tan(vFov / 2))) + size.Z * 0.62
	distance = math.max(distance * 1.18, 2)
	previewCamera.CFrame = CFrame.lookAt(Vector3.new(0, size.Y * 0.03, distance), Vector3.zero)
end

local function tweenBar(fill: Frame, ratio: number, duration: number?)
	TweenService:Create(fill, TweenInfo.new(duration or 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1),
	}):Play()
end

local function updateHealth()
	if not humanoid then return end
	local maxHealth = math.max(humanoid.MaxHealth, 1)
	local current = math.clamp(humanoid.Health, 0, maxHealth)
	local ratio = current / maxHealth
	healthValue.Text = string.format("%d / %d", math.ceil(current), math.ceil(maxHealth))
	tweenBar(healthFill, ratio, 0.16)
	if ratio <= 0.25 and current > 0 then
		healthValue.TextColor3 = C.redBright
		vitalsStroke.Color = C.red
		if not lowHealthTween then
			lowHealthTween = TweenService:Create(healthValue, TweenInfo.new(0.65, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {TextTransparency = 0.35})
			lowHealthTween:Play()
		end
	else
		if lowHealthTween then lowHealthTween:Cancel(); lowHealthTween = nil end
		healthValue.TextTransparency = 0
		healthValue.TextColor3 = C.bone
		vitalsStroke.Color = C.redDark
	end
end

local function bindCharacter(character: Model)
	if healthConnection then healthConnection:Disconnect() end
	if maxHealthConnection then maxHealthConnection:Disconnect() end
	humanoid = character:WaitForChild("Humanoid") :: Humanoid
	healthConnection = humanoid.HealthChanged:Connect(updateHealth)
	maxHealthConnection = humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(updateHealth)
	updateHealth()
end

local function updateStamina()
	local value = math.clamp(tonumber(player:GetAttribute("BW_Stamina")) or 100, 0, 100)
	staminaValue.Text = string.format("%d / 100", math.floor(value + 0.5))
	tweenBar(staminaFill, value / 100, 0.09)
	local exhausted = player:GetAttribute("BW_SprintExhausted") == true
	staminaValue.TextColor3 = exhausted and C.gold or C.bone
	staminaFill.BackgroundColor3 = exhausted and C.gold or (value <= 25 and Color3.fromRGB(133, 113, 55) or C.oliveBright)
end

local function showToast(success: boolean, title: string, message: string)
	toastToken += 1
	local token = toastToken
	local accentColor = success and C.redBright or C.gold
	toastTitle.Text = string.upper(tostring(title or "BLACKWOOD"))
	toastMessage.Text = tostring(message or "")
	toastTitle.TextColor3 = accentColor
	toastAccent.BackgroundColor3 = accentColor
	toastStroke.Color = accentColor
	toast.Visible = true
	toast.GroupTransparency = 1
	toast.Position = UDim2.new(0.5, 0, 0, -70)
	TweenService:Create(toast, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, 106),
		GroupTransparency = 0,
	}):Play()
	task.delay(2.2, function()
		if token ~= toastToken or not toast.Parent then return end
		local tween = TweenService:Create(toast, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, 0, 0, 88),
			GroupTransparency = 1,
		})
		tween:Play()
		tween.Completed:Once(function()
			if token == toastToken then toast.Visible = false end
		end)
	end)
end

local function animateWave(newWave: number)
	if newWave <= 0 or newWave == currentWave then return end
	currentWave = newWave
	waveScale.Scale = 1.12
	waveStroke.Color = C.redBright
	wavePanel.BackgroundColor3 = C.redDark
	TweenService:Create(waveScale, TweenInfo.new(0.46, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	TweenService:Create(wavePanel, TweenInfo.new(0.65, Enum.EasingStyle.Quad), {BackgroundColor3 = C.panel}):Play()
	task.delay(0.9, function()
		if waveStroke.Parent then TweenService:Create(waveStroke, TweenInfo.new(0.5), {Color = C.redDark}):Play() end
	end)
end

local function compact(value: any): string
	local number = math.max(0, tonumber(value) or 0)
	if number >= 1000000 then return string.format("%.1fM", number / 1000000) end
	if number >= 1000 then return string.format("%.1fK", number / 1000) end
	return tostring(math.floor(number + 0.5))
end

local function updateCredits()
	local stats = player:FindFirstChild("leaderstats")
	local points = stats and stats:FindFirstChild("Pontos")
	local value = points and (points :: IntValue).Value or 0
	creditsValue.Text = string.format("%05d", value)
	if lastPoints and value > lastPoints then
		creditGain.Text = "+" .. tostring(value - lastPoints)
		creditGain.TextTransparency = 0
		creditsStroke.Color = C.gold
		TweenService:Create(creditsValue, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {TextSize = 28}):Play()
		task.delay(0.14, function()
			if creditsValue.Parent then TweenService:Create(creditsValue, TweenInfo.new(0.2), {TextSize = 25}):Play() end
		end)
		task.delay(1.1, function()
			if creditGain.Parent then
				TweenService:Create(creditGain, TweenInfo.new(0.3), {TextTransparency = 1}):Play()
				TweenService:Create(creditsStroke, TweenInfo.new(0.3), {Color = C.redDark}):Play()
			end
		end)
	end
	lastPoints = value
end

local function updateSelector()
	local equipped = math.clamp(math.floor(tonumber(player:GetAttribute("BW_EquippedSlot")) or 0), 0, 3)
	for slot = 1, 3 do
		local widget = slotWidgets[slot]
		local id = tostring(player:GetAttribute("BW_Slot" .. slot) or "")
		local selected = equipped == slot
		widget.name.Text = id ~= "" and string.upper(catalogModule.Weapons[id] and catalogModule.Weapons[id].title or id) or "VAZIO"
		widget.button.BackgroundColor3 = selected and Color3.fromRGB(45, 8, 15) or C.panel
		widget.stroke.Color = selected and C.redBright or C.metal
		widget.stroke.Transparency = selected and 0.02 or 0.35
		widget.skin.ImageTransparency = selected and 0 or 0.34
		widget.skin.ImageColor3 = selected and Color3.new(1, 1, 1) or Color3.fromRGB(145, 145, 145)
		widget.key.BackgroundColor3 = selected and C.redDark or C.panelSoft
		widget.key.TextColor3 = selected and C.bone or C.muted
		widget.kind.TextColor3 = selected and Color3.fromRGB(213, 135, 145) or C.dim
		widget.button.Active = id ~= ""
	end
end

local function selectorAllowed(): boolean
	return player:GetAttribute("InArena") == true
		and player:GetAttribute("Downed") ~= true
		and player:GetAttribute("AwaitingRespawn") ~= true
		and player:GetAttribute("HobgoblinShopOpen") ~= true
end

local function setCompactQuickbarSuppressed(suppressed: boolean)
	if suppressed then
		if suppressedQuickbar then return end
		local shopGui = playerGui:FindFirstChild("BLACKWOOD_HobgoblinShop")
		local quickbar = shopGui and shopGui:FindFirstChild("FieldQuickbar", true)
		if quickbar and quickbar:IsA("GuiObject") then
			suppressedQuickbar = quickbar
			suppressedQuickbarWasVisible = quickbar.Visible
			quickbar.Visible = false
		end
		return
	end
	if suppressedQuickbar and suppressedQuickbar.Parent then
		suppressedQuickbar.Visible = suppressedQuickbarWasVisible
			and player:GetAttribute("InArena") == true
			and player:GetAttribute("Downed") ~= true
			and player:GetAttribute("AwaitingRespawn") ~= true
			and player:GetAttribute("HobgoblinShopOpen") ~= true
	end
	suppressedQuickbar = nil
	suppressedQuickbarWasVisible = false
end

local function hideSelector(immediate: boolean?)
	selectorToken += 1
	if immediate then
		setCompactQuickbarSuppressed(false)
		selector.Visible = false
		selector.GroupTransparency = 1
		selector.Position = UDim2.new(1, 285, 0.5, 0)
		return
	end
	local tween = TweenService:Create(selector, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = UDim2.new(1, 28, 0.5, 0),
		GroupTransparency = 1,
	})
	tween:Play()
	tween.Completed:Once(function()
		if selector.GroupTransparency >= 0.95 then
			selector.Visible = false
			setCompactQuickbarSuppressed(false)
		end
	end)
end

local function showSelector()
	if not selectorAllowed() then hideSelector(true); return end
	selectorToken += 1
	local token = selectorToken
	updateSelector()
	local camera = Workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(1920, 1080)
	setCompactQuickbarSuppressed(viewport.X < 1200 or viewport.Y < 700)
	selector.Visible = true
	selector.Position = UDim2.new(1, 34, 0.5, 0)
	selector.GroupTransparency = 1
	TweenService:Create(selector, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Position = UDim2.new(1, -24, 0.5, 0),
		GroupTransparency = 0,
	}):Play()
	task.delay(1.5, function()
		if token == selectorToken then hideSelector(false) end
	end)
end

local function clearACSConnections()
	for _, connection in ipairs(acsConnections) do connection:Disconnect() end
	table.clear(acsConnections)
end

local function updateWeapon()
	if not acsRoot then weaponPanel.Visible = false; return end
	local equipped = acsRoot:GetAttribute("BW_Equipped") == true
	local id = tostring(acsRoot:GetAttribute("BW_WeaponId") or "")
	local data=catalogModule.Weapons[id]
	local melee=data and data.slot==3
	local displayName = data and data.title or tostring(acsRoot:GetAttribute("BW_WeaponName") or id)
	local caliber = tostring(acsRoot:GetAttribute("BW_Caliber") or "CALIBRE --")
	local mode = tostring(acsRoot:GetAttribute("BW_FireMode") or "SEMI")
	local ammo = math.max(0, tonumber(acsRoot:GetAttribute("BW_Ammo")) or 0)
	local reserve = math.max(0, tonumber(acsRoot:GetAttribute("BW_Reserve")) or 0)
	local capacity = math.max(1, tonumber(acsRoot:GetAttribute("BW_Capacity")) or 1)
	local reloading = acsRoot:GetAttribute("BW_Reloading") == true
	local jammed = acsRoot:GetAttribute("BW_Jammed") == true
	local safe = acsRoot:GetAttribute("BW_Safe") == true
	weaponName.Text = string.upper(displayName ~= "" and displayName or "SEM ARMA")
	weaponCaliber.Text = melee and "CORPO A CORPO" or string.upper(caliber)
	fireMode.Text = melee and "GOLPE" or string.upper(mode)
	ammoValue.Text = melee and "—" or string.format("%d / %d", math.floor(ammo), math.floor(reserve))
	local ratio = melee and 1 or math.clamp(ammo / capacity, 0, 1)
	tweenBar(ammoFill, ratio, 0.09)
	local low = not melee and (ammo <= 0 or ratio <= 0.2)
	ammoValue.TextColor3 = low and C.redBright or C.bone
	ammoFill.BackgroundColor3 = low and C.redBright or C.bone
	if melee then
		weaponStatus.Text,weaponStatus.TextColor3="CURTO ALCANCE",C.muted
	elseif jammed then
		weaponStatus.Text, weaponStatus.TextColor3 = "ARMA TRAVADA", C.redBright
	elseif reloading then
		weaponStatus.Text, weaponStatus.TextColor3 = "RECARREGANDO", C.gold
	elseif ammo <= 0 and reserve <= 0 then
		weaponStatus.Text, weaponStatus.TextColor3 = "SEM MUNIÇÃO", C.redBright
	elseif ammo <= 0 then
		weaponStatus.Text, weaponStatus.TextColor3 = "CARREGADOR VAZIO", C.redBright
	elseif safe then
		weaponStatus.Text, weaponStatus.TextColor3 = "TRAVA ATIVA", C.gold
	else
		weaponStatus.Text, weaponStatus.TextColor3 = "PRONTO", C.muted
	end
	renderWeapon(id, displayName)
	weaponPanel.Visible = equipped and selectorAllowed()
end

local function attachACS()
	clearACSConnections()
	acsRoot = nil
	local statusUI = playerGui:FindFirstChild("StatusUI")
	local gunHUD = statusUI and statusUI:FindFirstChild("GunHUD", true)
	if gunHUD and gunHUD:IsA("GuiObject") then
		acsRoot = gunHUD
		for _, name in ipairs({"BW_Equipped", "BW_WeaponId", "BW_WeaponName", "BW_Caliber", "BW_FireMode", "BW_Ammo", "BW_Reserve", "BW_Capacity", "BW_Reloading", "BW_Jammed", "BW_Safe"}) do
			table.insert(acsConnections, gunHUD:GetAttributeChangedSignal(name):Connect(updateWeapon))
		end
	end
	updateWeapon()
end

local function updateSpecialState()
	local downed = player:GetAttribute("Downed") == true
	local waiting = player:GetAttribute("AwaitingRespawn") == true
	stateOverlay.Visible = downed or waiting
	if waiting then
		downedDeadline = nil
		stateOverlay.BackgroundTransparency = 0.82
		stateTitle.Text = "OPERADOR ELIMINADO"
		stateMessage.Text = "AGUARDE // RETORNO NA PRÓXIMA ONDA"
	elseif downed then
		if not downedDeadline then downedDeadline = os.clock() + 20 end
		stateOverlay.BackgroundTransparency = 0.76
		stateTitle.Text = "OPERADOR CAÍDO"
	else
		downedDeadline = nil
	end
end

local function refreshVisibility()
	local inArena = player:GetAttribute("InArena") == true
	local downed = player:GetAttribute("Downed") == true
	local waiting = player:GetAttribute("AwaitingRespawn") == true
	local shop = player:GetAttribute("HobgoblinShopOpen") == true
	if inArena then
		-- MainMenu and some ACS medical states may touch CoreGui. Reassert after
		-- their attribute listeners have completed without polling every frame.
		task.defer(suppressDefaultBackpack)
		task.delay(0.25, suppressDefaultBackpack)
	end
	gui.Enabled = inArena or downed or waiting
	local combat = inArena and not downed and not waiting and not shop
	creditsPanel.Visible = inArena and not waiting
	wavePanel.Visible = inArena and not waiting
	threatPanel.Visible = inArena and not waiting
	vitals.Visible = combat
	if not combat then
		weaponPanel.Visible = false
		hideSelector(true)
	else
		updateWeapon()
	end
	updateSpecialState()
end

local function updateResponsive()
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local viewport = camera.ViewportSize
	local compactMode = viewport.X < 1000 or viewport.Y < 650
	local scale = math.clamp(math.min(viewport.X / 1600, viewport.Y / 900), 0.72, 1)
	-- wavePanel owns waveScale for its announcement pulse; a second UIScale would
	-- compete with that animation. Its fixed 280 px width is already mobile-safe.
	for _, panel in ipairs({creditsPanel, threatPanel, vitals, weaponPanel, bossPanel}) do
		local scaler = panel:FindFirstChild("ResponsiveScale") :: UIScale?
		if not scaler then scaler = make("UIScale", panel, {Name = "ResponsiveScale"}) end
		scaler.Scale = scale
	end
	if compactMode then
		creditsPanel.Position = UDim2.fromOffset(14, 64)
		threatPanel.Position = UDim2.new(1, -14, 0, 64)
		vitals.Position = UDim2.new(0, 14, 1, -16)
		weaponPanel.Position = UDim2.new(1, -14, 1, -16)
		selector.Position = selector.Visible and UDim2.new(1, -14, 0.5, 0) or UDim2.new(1, 285, 0.5, 0)
	else
		creditsPanel.Position = UDim2.fromOffset(24, 72)
		threatPanel.Position = UDim2.new(1, -24, 0, 72)
		vitals.Position = UDim2.new(0, 24, 1, -24)
		weaponPanel.Position = UDim2.new(1, -24, 1, -24)
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		selector.Size = UDim2.fromOffset(230, 190)
	end
end

player.CharacterAdded:Connect(function()
	task.defer(suppressDefaultBackpack)
end)

zombieHUD.OnClientEvent:Connect(function(packet)
	if type(packet) ~= "table" then return end
	local wave = math.max(0, math.floor(tonumber(packet.wave) or 0))
	waveValue.Text = string.format("ONDA %02d", wave)
	animateWave(wave)
	local remaining = math.max(0, math.floor(tonumber(packet.remaining) or 0))
	threatValue.Text = string.format("AMEAÇAS %03d", remaining)
	threatObjective.Text = remaining <= 5 and remaining > 0 and "CAÇADA FINAL" or string.upper(tostring(packet.objective or "ELIMINE A HORDA"))
	threatValue.TextColor3 = remaining <= 5 and remaining > 0 and C.redBright or C.bone
	threatStroke.Color = remaining <= 5 and remaining > 0 and C.red or C.redDark
	local bossMax = math.max(0, tonumber(packet.bossMax) or 0)
	bossPanel.Visible = bossMax > 0 and player:GetAttribute("AwaitingRespawn") ~= true
	if bossMax > 0 then
		local health = math.max(0, tonumber(packet.bossHealth) or 0)
		bossName.Text = string.upper(tostring(packet.bossName or "AMEAÇA PRIORITÁRIA"))
		bossHealthText.Text = packet.bossInvulnerable and ("INVULNERÁVEL // " .. compact(health) .. " / " .. compact(bossMax)) or (compact(health) .. " / " .. compact(bossMax))
		tweenBar(bossFill, health / bossMax, 0.12)
		local phase = math.max(1, math.floor(tonumber(packet.bossPhase) or 1))
		bossState.Text = string.format("FASE %02d // %s", phase, bossActionNames[packet.bossAction] or "AMEAÇA ATIVA")
		local rows = {}
		for index, entry in ipairs(packet.bossContributions or {}) do
			if index > 3 then break end
			table.insert(rows, string.format("%s %s", entry.displayName or entry.name or "Jogador", compact(entry.damage)))
		end
		bossContribution.Text = #rows > 0 and table.concat(rows, "  •  ") or "AGUARDANDO PRIMEIRO IMPACTO"
	end
end)

feedbackRemote.OnClientEvent:Connect(function(success, title, message)
	showToast(success == true, tostring(title or "BLACKWOOD"), tostring(message or ""))
end)

player:GetAttributeChangedSignal("BW_Stamina"):Connect(updateStamina)
player:GetAttributeChangedSignal("BW_SprintExhausted"):Connect(updateStamina)
for _, attribute in ipairs({"InArena", "Downed", "AwaitingRespawn", "HobgoblinShopOpen"}) do
	player:GetAttributeChangedSignal(attribute):Connect(refreshVisibility)
end
player:GetAttributeChangedSignal("Downed"):Connect(function()
	if player:GetAttribute("Downed") == true then downedDeadline = os.clock() + 20 else downedDeadline = nil end
	updateSpecialState()
end)
player:GetAttributeChangedSignal("BW_EquippedSlot"):Connect(function()
	updateSelector()
	showSelector()
	settleBackpackSuppression()
end)
for slot = 1, 3 do
	player:GetAttributeChangedSignal("BW_Slot" .. slot):Connect(updateSelector)
end

UserInputService.InputBegan:Connect(function(input, processed)
	local weaponKey = input.KeyCode == Enum.KeyCode.One or input.KeyCode == Enum.KeyCode.Two or input.KeyCode == Enum.KeyCode.Three
		or input.KeyCode == Enum.KeyCode.DPadLeft or input.KeyCode == Enum.KeyCode.DPadRight
	if weaponKey and UserInputService:GetFocusedTextBox() == nil then
		showSelector()
		settleBackpackSuppression()
	end
end)
UserInputService.InputChanged:Connect(function(input, processed)
	if not processed and input.UserInputType == Enum.UserInputType.MouseWheel and input.Position.Z ~= 0 then
		showSelector()
		settleBackpackSuppression()
	end
end)

local backpack = player:WaitForChild("Backpack")
backpack.ChildAdded:Connect(settleBackpackSuppression)
backpack.ChildRemoved:Connect(settleBackpackSuppression)

playerGui.DescendantAdded:Connect(function(descendant)
	if descendant.Name == "GunHUD" then task.defer(attachACS) end
end)
player.CharacterAdded:Connect(function(character)
	task.spawn(bindCharacter, character)
	task.defer(attachACS)
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then settleBackpackSuppression() end
	end)
	character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then settleBackpackSuppression() end
	end)
end)
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(updateResponsive)
if Workspace.CurrentCamera then Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsive) end

task.spawn(function()
	local stats = player:WaitForChild("leaderstats", 15)
	local points = stats and stats:WaitForChild("Pontos", 5)
	if points then points:GetPropertyChangedSignal("Value"):Connect(updateCredits) end
	updateCredits()
end)

RunService.RenderStepped:Connect(function()
	if stateOverlay.Visible and player:GetAttribute("Downed") == true and downedDeadline then
		local remaining = math.max(0, math.ceil(downedDeadline - os.clock()))
		stateMessage.Text = string.format("UM ALIADO COM KIT MÉDICO PODE REVIVER // %02ds", remaining)
	end
end)

if player.Character then task.spawn(bindCharacter, player.Character) end
updateStamina()
updateSelector()
attachACS()
updateResponsive()
refreshVisibility()


