--!strict
-- BLACKWOOD // Hobgoblin Merchant
-- LocalScript intended for StarterPlayer.StarterPlayerScripts.
-- The server owns prices, requirements, inventory and every transaction.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("CreatureGameRemotes")

local HobgoblinOpen = remotes:WaitForChild("HobgoblinOpen") :: RemoteEvent
local HobgoblinClose = remotes:WaitForChild("HobgoblinClose") :: RemoteEvent
local HobgoblinAction = remotes:WaitForChild("HobgoblinAction") :: RemoteEvent
local HobgoblinResult = remotes:WaitForChild("HobgoblinResult") :: RemoteEvent
local HobgoblinState = remotes:WaitForChild("HobgoblinState") :: RemoteEvent
local HobgoblinUseItem = remotes:WaitForChild("HobgoblinUseItem") :: RemoteEvent
local HobgoblinFX = remotes:WaitForChild("HobgoblinFX") :: RemoteEvent
local HobgoblinRequestOpen = remotes:WaitForChild("HobgoblinRequestOpen") :: RemoteEvent

local GUI_NAME = "BLACKWOOD_HobgoblinShop"
local BLOCK_ACTION = "BLACKWOOD_Hobgoblin_BlockCombat"
local DESIGN_SIZE = Vector2.new(1440, 820)
local SANCTUARY_DEFAULT = 20

local COLORS = {
	Void = Color3.fromRGB(3, 4, 6),
	Background = Color3.fromRGB(7, 8, 10),
	Panel = Color3.fromRGB(11, 13, 16),
	PanelLight = Color3.fromRGB(17, 20, 24),
	PanelRaised = Color3.fromRGB(23, 26, 31),
	Border = Color3.fromRGB(58, 63, 70),
	BorderSoft = Color3.fromRGB(34, 38, 44),
	Text = Color3.fromRGB(239, 239, 236),
	TextMuted = Color3.fromRGB(145, 153, 163),
	TextDim = Color3.fromRGB(91, 98, 108),
	Red = Color3.fromRGB(226, 18, 45),
	RedDark = Color3.fromRGB(105, 12, 25),
	RedBlack = Color3.fromRGB(38, 9, 15),
	Gold = Color3.fromRGB(216, 166, 71),
	GoldDark = Color3.fromRGB(92, 66, 27),
	Green = Color3.fromRGB(64, 201, 126),
	Orange = Color3.fromRGB(238, 137, 55),
	Blue = Color3.fromRGB(76, 148, 205),
	White = Color3.fromRGB(255, 255, 255),
	Black = Color3.fromRGB(0, 0, 0),
}

local CATEGORY_DEFS = {
	{ id = "Military", aliases = { "military", "militar", "weapons", "armasmilitares" }, number = "01", title = "ARMAS MILITARES", short = "MILITAR", caption = "Armamento convencional" },
	{ id = "Occult", aliases = { "occult", "oculto", "occultweapons", "armasocultas" }, number = "02", title = "ARMAS OCULTAS", short = "OCULTO", caption = "Artefatos proibidos" },
	{ id = "Upgrades", aliases = { "upgrades", "upgrade", "melhorias" }, number = "03", title = "MELHORIAS", short = "OFICINA", caption = "Aprimoramentos por arma" },
	{ id = "Enchantments", aliases = { "enchantments", "enchantment", "encantamentos", "runes", "runas" }, number = "04", title = "ENCANTAMENTOS", short = "RUNAS", caption = "Efeitos sobrenaturais" },
	{ id = "Supplies", aliases = { "supplies", "supply", "suprimentos", "consumables" }, number = "05", title = "SUPRIMENTOS", short = "CAMPO", caption = "Recursos para a missão" },
	{ id = "Relics", aliases = { "relics", "relic", "reliquias", "relíquias" }, number = "06", title = "RELÍQUIAS", short = "RELÍQUIAS", caption = "Poder de duração limitada" },
}

table.insert(CATEGORY_DEFS,2,{id="Melee",aliases={"melee","corpoacorpo"},title="CORPO A CORPO",short="LÂMINAS",caption="Armas de combate próximo"})
for i,category in CATEGORY_DEFS do category.number=string.format("%02d",i) end
local CATEGORY_BY_ID: {[string]: any} = {}
for _, definition in ipairs(CATEGORY_DEFS) do
	CATEGORY_BY_ID[definition.id] = definition
end

local function create(className: string, properties: {[string]: any}?, parent: Instance?): any
	local instance = Instance.new(className)
	if properties then
		for property, value in pairs(properties) do
			(instance :: any)[property] = value
		end
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function addCorner(parent: Instance, radius: number)
	return create("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function addStroke(parent: Instance, color: Color3, thickness: number, transparency: number?)
	return create("UIStroke", {
		Color = color,
		Thickness = thickness,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

local function addPadding(parent: Instance, left: number, right: number, top: number, bottom: number)
	return create("UIPadding", {
		PaddingLeft = UDim.new(0, left),
		PaddingRight = UDim.new(0, right),
		PaddingTop = UDim.new(0, top),
		PaddingBottom = UDim.new(0, bottom),
	}, parent)
end

local function formatNumber(value: number): string
	local sign = value < 0 and "-" or ""
	local digits = tostring(math.floor(math.abs(value) + 0.5))
	local result = digits
	while true do
		local nextResult, replacements = string.gsub(result, "^(%d+)(%d%d%d)", "%1.%2")
		result = nextResult
		if replacements == 0 then
			break
		end
	end
	return sign .. result
end

local function formatTime(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function normalizeKey(value: any): string
	local text = string.lower(tostring(value or ""))
	text = text:gsub("[%s%p_]", "")
	text = text:gsub("á", "a"):gsub("ã", "a"):gsub("â", "a")
	text = text:gsub("é", "e"):gsub("ê", "e"):gsub("í", "i")
	text = text:gsub("ó", "o"):gsub("ô", "o"):gsub("õ", "o")
	text = text:gsub("ú", "u"):gsub("ç", "c")
	return text
end

local function tableHas(container: any, id: string): boolean
	if type(container) ~= "table" then
		return false
	end
	local direct = container[id]
	if direct ~= nil then
		return direct == true or type(direct) == "number" or type(direct) == "table" or direct == id
	end
	local normalized = normalizeKey(id)
	for key, value in pairs(container) do
		if normalizeKey(key) == normalized and value ~= false and value ~= nil then
			return true
		end
		if type(value) == "string" and normalizeKey(value) == normalized then
			return true
		end
		if type(value) == "table" then
			local nestedId = value.id or value.productId or value.weaponId or value.Id
			if nestedId and normalizeKey(nestedId) == normalized then
				return true
			end
		end
	end
	return false
end

local function readField(source: any, names: {string}, fallback: any): any
	if type(source) ~= "table" then
		return fallback
	end
	for _, name in ipairs(names) do
		local value = source[name]
		if value ~= nil then
			return value
		end
	end
	return fallback
end

local screenGui = playerGui:FindFirstChild(GUI_NAME)
if screenGui then
	screenGui:Destroy()
end

screenGui = create("ScreenGui", {
	Name = GUI_NAME,
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 170,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = false,
}, playerGui)

local dim = create("Frame", {
	Name = "Dim",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = COLORS.Void,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	ZIndex = 1,
}, screenGui)

local vignetteTop = create("Frame", {
	Name = "VignetteTop",
	Size = UDim2.new(1, 0, 0, 180),
	BackgroundColor3 = COLORS.Black,
	BackgroundTransparency = 0.08,
	BorderSizePixel = 0,
	ZIndex = 2,
}, dim)
create("UIGradient", {
	Rotation = 90,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	}),
}, vignetteTop)

local vignetteBottom = vignetteTop:Clone()
vignetteBottom.Name = "VignetteBottom"
vignetteBottom.AnchorPoint = Vector2.new(0, 1)
vignetteBottom.Position = UDim2.fromScale(0, 1)
local bottomGradient = vignetteBottom:FindFirstChildOfClass("UIGradient")
if bottomGradient then
	bottomGradient.Rotation = 270
end
vignetteBottom.Parent = dim

local modalMouse = create("TextButton", {
	Name = "MouseUnlock",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "",
	AutoButtonColor = false,
	Active = true,
	Modal = true,
	Selectable = false,
	ZIndex = 2,
}, screenGui)

local panel = create("CanvasGroup", {
	Name = "MerchantPanel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.fromOffset(DESIGN_SIZE.X, DESIGN_SIZE.Y),
	BackgroundColor3 = COLORS.Background,
	BackgroundTransparency = 0.02,
	BorderSizePixel = 0,
	GroupTransparency = 0,
	ZIndex = 10,
}, screenGui)
addCorner(panel, 8)
addStroke(panel, COLORS.Border, 1, 0.15)

local panelScale = create("UIScale", { Scale = 1 }, panel)

create("Frame", {
	Name = "TopRedLine",
	Size = UDim2.new(1, 0, 0, 3),
	BackgroundColor3 = COLORS.Red,
	BorderSizePixel = 0,
	ZIndex = 13,
}, panel)

local header = create("Frame", {
	Name = "Header",
	Position = UDim2.fromOffset(28, 18),
	Size = UDim2.new(1, -56, 0, 98),
	BackgroundTransparency = 1,
	ZIndex = 12,
}, panel)

local eyebrow = create("TextLabel", {
	Name = "Eyebrow",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.fromOffset(570, 20),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "MERCADO OCULTO  //  BLACKWOOD FARM",
	TextColor3 = COLORS.Red,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 13,
}, header)

create("TextLabel", {
	Name = "Title",
	Position = UDim2.fromOffset(0, 20),
	Size = UDim2.fromOffset(570, 46),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	Text = "HOBGOBLIN",
	TextColor3 = COLORS.Text,
	TextSize = 38,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 13,
}, header)

create("TextLabel", {
	Name = "Subtitle",
	Position = UDim2.fromOffset(2, 66),
	Size = UDim2.fromOffset(590, 20),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	Text = "Trocas de campo, relíquias e pactos para sobreviver à noite.",
	TextColor3 = COLORS.TextMuted,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 13,
}, header)

local function makeInfoChip(name: string, x: number, width: number, caption: string): Frame
	local chip = create("Frame", {
		Name = name,
		Position = UDim2.fromOffset(x, 8),
		Size = UDim2.fromOffset(width, 72),
		BackgroundColor3 = COLORS.Panel,
		BorderSizePixel = 0,
		ZIndex = 13,
	}, header)
	addCorner(chip, 7)
	addStroke(chip, COLORS.BorderSoft, 1, 0)
	create("TextLabel", {
		Name = "Caption",
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -28, 0, 16),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = caption,
		TextColor3 = COLORS.TextDim,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 14,
	}, chip)
	return chip
end

local creditsChip = makeInfoChip("Credits", 650, 190, "CRÉDITOS DE COMBATE")
local creditsValue = create("TextLabel", {
	Name = "Value",
	Position = UDim2.fromOffset(14, 28),
	Size = UDim2.new(1, -28, 0, 30),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	Text = "0",
	TextColor3 = COLORS.Gold,
	TextSize = 24,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 14,
}, creditsChip)

local reputationChip = makeInfoChip("Reputation", 852, 210, "REPUTAÇÃO HOBGOBLIN")
local reputationValue = create("TextLabel", {
	Name = "Value",
	Position = UDim2.fromOffset(14, 27),
	Size = UDim2.new(1, -28, 0, 24),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "NÍVEL 0  //  0",
	TextColor3 = COLORS.Text,
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 14,
}, reputationChip)
local reputationBarBack = create("Frame", {
	Name = "ProgressBack",
	Position = UDim2.new(0, 14, 1, -13),
	Size = UDim2.new(1, -28, 0, 4),
	BackgroundColor3 = COLORS.BorderSoft,
	BorderSizePixel = 0,
	ZIndex = 14,
}, reputationChip)
addCorner(reputationBarBack, 2)
local reputationBar = create("Frame", {
	Name = "Progress",
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = COLORS.Red,
	BorderSizePixel = 0,
	ZIndex = 15,
}, reputationBarBack)
addCorner(reputationBar, 2)

local sanctuaryChip = makeInfoChip("Sanctuary", 1074, 220, "PROTEÇÃO DO CELEIRO")
local sanctuaryValue = create("TextLabel", {
	Name = "Value",
	Position = UDim2.fromOffset(14, 27),
	Size = UDim2.new(1, -28, 0, 24),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "AGUARDANDO",
	TextColor3 = COLORS.TextMuted,
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 14,
}, sanctuaryChip)
local sanctuaryBarBack = reputationBarBack:Clone()
sanctuaryBarBack.Name = "ProtectionBack"
sanctuaryBarBack.Parent = sanctuaryChip
local sanctuaryBar = sanctuaryBarBack:FindFirstChild("Progress") :: Frame
sanctuaryBar.Name = "Protection"
sanctuaryBar.BackgroundColor3 = COLORS.Green

local closeButton = create("TextButton", {
	Name = "Close",
	Position = UDim2.fromOffset(1307, 8),
	Size = UDim2.fromOffset(75, 72),
	BackgroundColor3 = COLORS.Panel,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Font = Enum.Font.GothamBlack,
	Text = "X",
	TextColor3 = COLORS.TextMuted,
	TextSize = 20,
	Selectable = true,
	ZIndex = 14,
}, header)
addCorner(closeButton, 7)
local closeStroke = addStroke(closeButton, COLORS.BorderSoft, 1, 0)

local headerDivider = create("Frame", {
	Name = "HeaderDivider",
	Position = UDim2.fromOffset(28, 118),
	Size = UDim2.new(1, -56, 0, 1),
	BackgroundColor3 = COLORS.BorderSoft,
	BorderSizePixel = 0,
	ZIndex = 12,
}, panel)

local body = create("Frame", {
	Name = "Body",
	Position = UDim2.fromOffset(28, 136),
	Size = UDim2.new(1, -56, 1, -164),
	BackgroundTransparency = 1,
	ZIndex = 12,
}, panel)

local nav = create("Frame", {
	Name = "Navigation",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.fromOffset(222, 656),
	BackgroundColor3 = COLORS.Panel,
	BorderSizePixel = 0,
	ZIndex = 12,
}, body)
addCorner(nav, 7)
addStroke(nav, COLORS.BorderSoft, 1, 0.1)

create("TextLabel", {
	Name = "NavTitle",
	Position = UDim2.fromOffset(18, 17),
	Size = UDim2.new(1, -36, 0, 18),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "INVENTÁRIO DO MERCADOR",
	TextColor3 = COLORS.TextDim,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 14,
}, nav)

local navButtonsHost = create("Frame", {
	Name = "Tabs",
	Position = UDim2.fromOffset(10, 46),
	Size = UDim2.new(1, -20, 0, 486),
	BackgroundTransparency = 1,
	ZIndex = 13,
}, nav)
create("UIListLayout", {
	Padding = UDim.new(0, 7),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, navButtonsHost)

local navLore = create("Frame", {
	Name = "Lore",
	Position = UDim2.new(0, 10, 1, -111),
	Size = UDim2.new(1, -20, 0, 101),
	BackgroundColor3 = COLORS.RedBlack,
	BorderSizePixel = 0,
	ZIndex = 13,
}, nav)
addCorner(navLore, 6)
addStroke(navLore, COLORS.RedDark, 1, 0.25)
create("Frame", {
	Name = "Mark",
	Position = UDim2.fromOffset(12, 14),
	Size = UDim2.fromOffset(3, 70),
	BackgroundColor3 = COLORS.Red,
	BorderSizePixel = 0,
	ZIndex = 14,
}, navLore)
create("TextLabel", {
	Name = "Quote",
	Position = UDim2.fromOffset(26, 13),
	Size = UDim2.new(1, -38, 0, 50),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	Text = "\"Todo favor cobra seu preço quando a floresta acorda.\"",
	TextColor3 = COLORS.TextMuted,
	TextSize = 11,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	ZIndex = 14,
}, navLore)
create("TextLabel", {
	Name = "Signature",
	Position = UDim2.new(0, 26, 1, -29),
	Size = UDim2.new(1, -38, 0, 16),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "— O HOBGOBLIN",
	TextColor3 = COLORS.Gold,
	TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 14,
}, navLore)

local catalogPanel = create("Frame", {
	Name = "Catalog",
	Position = UDim2.fromOffset(236, 0),
	Size = UDim2.fromOffset(482, 656),
	BackgroundColor3 = COLORS.Panel,
	BorderSizePixel = 0,
	ZIndex = 12,
}, body)
addCorner(catalogPanel, 7)
addStroke(catalogPanel, COLORS.BorderSoft, 1, 0.1)

local categoryTitle = create("TextLabel", {
	Name = "CategoryTitle",
	Position = UDim2.fromOffset(20, 17),
	Size = UDim2.fromOffset(330, 26),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	Text = "ARMAS MILITARES",
	TextColor3 = COLORS.Text,
	TextSize = 21,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 14,
}, catalogPanel)

local categoryCaption = create("TextLabel", {
	Name = "CategoryCaption",
	Position = UDim2.fromOffset(21, 44),
	Size = UDim2.fromOffset(330, 18),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	Text = "Armamento convencional",
	TextColor3 = COLORS.TextMuted,
	TextSize = 11,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 14,
}, catalogPanel)

local productCount = create("TextLabel", {
	Name = "ProductCount",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -18, 0, 22),
	Size = UDim2.fromOffset(92, 28),
	BackgroundColor3 = COLORS.PanelRaised,
	BorderSizePixel = 0,
	Font = Enum.Font.GothamBold,
	Text = "0 ITENS",
	TextColor3 = COLORS.TextMuted,
	TextSize = 10,
	ZIndex = 14,
}, catalogPanel)
addCorner(productCount, 5)

create("Frame", {
	Name = "Divider",
	Position = UDim2.fromOffset(20, 76),
	Size = UDim2.new(1, -40, 0, 1),
	BackgroundColor3 = COLORS.BorderSoft,
	BorderSizePixel = 0,
	ZIndex = 13,
}, catalogPanel)

local productScroll = create("ScrollingFrame", {
	Name = "Products",
	Position = UDim2.fromOffset(14, 89),
	Size = UDim2.new(1, -28, 1, -103),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = COLORS.Red,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
	ZIndex = 13,
}, catalogPanel)
addPadding(productScroll, 5, 7, 3, 8)
local productGrid = create("UIGridLayout", {
	CellSize = UDim2.fromOffset(215, 146),
	CellPadding = UDim2.fromOffset(10, 10),
	SortOrder = Enum.SortOrder.LayoutOrder,
	FillDirectionMaxCells = 2,
}, productScroll)

local emptyState = create("Frame", {
	Name = "EmptyState",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.48),
	Size = UDim2.fromOffset(360, 180),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 16,
}, catalogPanel)
create("TextLabel", {
	Name = "Glyph",
	Size = UDim2.new(1, 0, 0, 70),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	Text = "//",
	TextColor3 = COLORS.RedDark,
	TextSize = 52,
	ZIndex = 17,
}, emptyState)
create("TextLabel", {
	Name = "Title",
	Position = UDim2.fromOffset(0, 76),
	Size = UDim2.new(1, 0, 0, 24),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "NENHUM ITEM DISPONÍVEL",
	TextColor3 = COLORS.Text,
	TextSize = 15,
	ZIndex = 17,
}, emptyState)
create("TextLabel", {
	Name = "Caption",
	Position = UDim2.fromOffset(20, 106),
	Size = UDim2.new(1, -40, 0, 46),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	Text = "O mercador ainda não revelou produtos desta categoria.",
	TextColor3 = COLORS.TextMuted,
	TextSize = 12,
	TextWrapped = true,
	ZIndex = 17,
}, emptyState)

local detailPanel = create("Frame", {
	Name = "Details",
	Position = UDim2.fromOffset(732, 0),
	Size = UDim2.new(1, -732, 1, 0),
	BackgroundColor3 = COLORS.Panel,
	BorderSizePixel = 0,
	ZIndex = 12,
}, body)
addCorner(detailPanel, 7)
addStroke(detailPanel, COLORS.BorderSoft, 1, 0.1)

local preview = create("Frame", {
	Name = "Preview",
	Position = UDim2.fromOffset(14, 14),
	Size = UDim2.new(1, -28, 0, 212),
	BackgroundColor3 = COLORS.Void,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 13,
}, detailPanel)
addCorner(preview, 6)
addStroke(preview, COLORS.Border, 1, 0.25)

for x = 0, 8 do
	create("Frame", {
		Name = "GridV",
		Position = UDim2.new(x / 8, 0, 0, 0),
		Size = UDim2.new(0, 1, 1, 0),
		BackgroundColor3 = COLORS.BorderSoft,
		BackgroundTransparency = 0.72,
		BorderSizePixel = 0,
		ZIndex = 14,
	}, preview)
end
for y = 0, 4 do
	create("Frame", {
		Name = "GridH",
		Position = UDim2.new(0, 0, y / 4, 0),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = COLORS.BorderSoft,
		BackgroundTransparency = 0.72,
		BorderSizePixel = 0,
		ZIndex = 14,
	}, preview)
end

create("TextLabel", {
	Name = "PreviewLabel",
	Position = UDim2.fromOffset(16, 12),
	Size = UDim2.fromOffset(270, 18),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "ANÁLISE DO ARTEFATO // AO VIVO",
	TextColor3 = COLORS.TextDim,
	TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 16,
}, preview)

local previewArt = create("Frame", {
	Name = "DynamicArt",
	Position = UDim2.fromOffset(30, 34),
	Size = UDim2.new(1, -60, 1, -54),
	BackgroundTransparency = 1,
	ZIndex = 16,
}, preview)

local previewCode = create("TextLabel", {
	Name = "Code",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -14, 1, -10),
	Size = UDim2.fromOffset(220, 18),
	BackgroundTransparency = 1,
	Font = Enum.Font.RobotoMono,
	Text = "BW // SEM SELEÇÃO",
	TextColor3 = COLORS.Red,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Right,
	ZIndex = 16,
}, preview)

local detailContent = create("Frame", {
	Name = "Content",
	Position = UDim2.fromOffset(20, 240),
	Size = UDim2.new(1, -40, 1, -260),
	BackgroundTransparency = 1,
	ZIndex = 13,
}, detailPanel)

local detailTag = create("TextLabel", {
	Name = "Tag",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.fromOffset(350, 18),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "SELECIONE UM ITEM",
	TextColor3 = COLORS.Red,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 14,
}, detailContent)

local detailName = create("TextLabel", {
	Name = "Name",
	Position = UDim2.fromOffset(0, 20),
	Size = UDim2.new(1, -8, 0, 34),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	Text = "MERCADO HOBGOBLIN",
	TextColor3 = COLORS.Text,
	TextSize = 27,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 14,
}, detailContent)

local detailDescription = create("TextLabel", {
	Name = "Description",
	Position = UDim2.fromOffset(0, 61),
	Size = UDim2.new(1, -8, 0, 55),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	Text = "Escolha um item no catálogo para inspecionar seus efeitos, requisitos e custo.",
	TextColor3 = COLORS.TextMuted,
	TextSize = 12,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	ZIndex = 14,
}, detailContent)

local statsFrame = create("Frame", {
	Name = "Stats",
	Position = UDim2.fromOffset(0, 128),
	Size = UDim2.new(0.52, -8, 0, 144),
	BackgroundColor3 = COLORS.PanelLight,
	BorderSizePixel = 0,
	ZIndex = 14,
}, detailContent)
addCorner(statsFrame, 6)
addStroke(statsFrame, COLORS.BorderSoft, 1, 0.2)
addPadding(statsFrame, 15, 15, 13, 10)
local statsLayout = create("UIListLayout", {
	Padding = UDim.new(0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, statsFrame)

local purchaseInfo = create("Frame", {
	Name = "PurchaseInfo",
	Position = UDim2.new(0.52, 8, 0, 128),
	Size = UDim2.new(0.48, -8, 0, 144),
	BackgroundColor3 = COLORS.PanelLight,
	BorderSizePixel = 0,
	ZIndex = 14,
}, detailContent)
addCorner(purchaseInfo, 6)
addStroke(purchaseInfo, COLORS.BorderSoft, 1, 0.2)

local priceCaption = create("TextLabel", {
	Name = "PriceCaption",
	Position = UDim2.fromOffset(14, 13),
	Size = UDim2.new(1, -28, 0, 15),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "VALOR DA TROCA",
	TextColor3 = COLORS.TextDim,
	TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 15,
}, purchaseInfo)

local priceValue = create("TextLabel", {
	Name = "Price",
	Position = UDim2.fromOffset(14, 31),
	Size = UDim2.new(1, -28, 0, 28),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	Text = "—",
	TextColor3 = COLORS.Gold,
	TextSize = 22,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 15,
}, purchaseInfo)

local requirementLabel = create("TextLabel", {
	Name = "Requirement",
	Position = UDim2.fromOffset(14, 65),
	Size = UDim2.new(1, -28, 0, 30),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	Text = "SEM REQUISITOS",
	TextColor3 = COLORS.TextMuted,
	TextSize = 10,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	ZIndex = 15,
}, purchaseInfo)

local stockLabel = create("TextLabel", {
	Name = "Stock",
	Position = UDim2.new(0, 14, 1, -31),
	Size = UDim2.new(1, -28, 0, 18),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "ESTOQUE DISPONÍVEL",
	TextColor3 = COLORS.Green,
	TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 15,
}, purchaseInfo)

local targetFrame = create("Frame", {
	Name = "WeaponTarget",
	Position = UDim2.fromOffset(0, 285),
	Size = UDim2.new(1, 0, 0, 48),
	BackgroundColor3 = COLORS.PanelLight,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 14,
}, detailContent)
addCorner(targetFrame, 6)
addStroke(targetFrame, COLORS.BorderSoft, 1, 0.2)
create("TextLabel", {
	Name = "Caption",
	Position = UDim2.fromOffset(14, 0),
	Size = UDim2.fromOffset(170, 48),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "APLICAR NA ARMA",
	TextColor3 = COLORS.TextDim,
	TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 15,
}, targetFrame)

local targetPrevious = create("TextButton", {
	Name = "Previous",
	Position = UDim2.new(1, -230, 0, 7),
	Size = UDim2.fromOffset(34, 34),
	BackgroundColor3 = COLORS.PanelRaised,
	BorderSizePixel = 0,
	Font = Enum.Font.GothamBlack,
	Text = "<",
	TextColor3 = COLORS.TextMuted,
	TextSize = 13,
	AutoButtonColor = false,
	Selectable = true,
	ZIndex = 15,
}, targetFrame)
addCorner(targetPrevious, 4)

local targetName = create("TextLabel", {
	Name = "TargetName",
	Position = UDim2.new(1, -190, 0, 7),
	Size = UDim2.fromOffset(148, 34),
	BackgroundColor3 = COLORS.Void,
	BorderSizePixel = 0,
	Font = Enum.Font.GothamBold,
	Text = "NENHUMA",
	TextColor3 = COLORS.Text,
	TextSize = 11,
	ZIndex = 15,
}, targetFrame)
addCorner(targetName, 4)

local targetNext = targetPrevious:Clone()
targetNext.Name = "Next"
targetNext.Position = UDim2.new(1, -36, 0, 7)
targetNext.Text = ">"
targetNext.Parent = targetFrame

local statusStrip = create("Frame", {
	Name = "Status",
	Position = UDim2.new(0, 0, 1, -99),
	Size = UDim2.new(1, 0, 0, 36),
	BackgroundColor3 = COLORS.RedBlack,
	BorderSizePixel = 0,
	ZIndex = 14,
}, detailContent)
addCorner(statusStrip, 5)
local statusMark = create("Frame", {
	Name = "Mark",
	Size = UDim2.fromOffset(3, 36),
	BackgroundColor3 = COLORS.Red,
	BorderSizePixel = 0,
	ZIndex = 15,
}, statusStrip)
local statusText = create("TextLabel", {
	Name = "Text",
	Position = UDim2.fromOffset(14, 0),
	Size = UDim2.new(1, -26, 1, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	Text = "Selecione um item do catálogo.",
	TextColor3 = COLORS.TextMuted,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 15,
}, statusStrip)

local actionButton = create("TextButton", {
	Name = "Action",
	Position = UDim2.new(0, 0, 1, -52),
	Size = UDim2.new(1, 0, 0, 52),
	BackgroundColor3 = COLORS.Red,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Font = Enum.Font.GothamBlack,
	Text = "SELECIONE UM ITEM",
	TextColor3 = COLORS.Text,
	TextSize = 15,
	Selectable = true,
	ZIndex = 14,
}, detailContent)
addCorner(actionButton, 6)
local actionStroke = addStroke(actionButton, COLORS.Red, 1, 0.05)
local actionGradient = create("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(246, 27, 56)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(167, 10, 31)),
	}),
	Rotation = 0,
}, actionButton)

local footerHint = create("TextLabel", {
	Name = "FooterHint",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -30, 1, -8),
	Size = UDim2.fromOffset(800, 18),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	Text = "[ESC / B] FECHAR   •   CLIQUE OU USE O DIRECIONAL PARA NAVEGAR   •   O SERVIDOR VALIDA TODAS AS TROCAS",
	TextColor3 = COLORS.TextDim,
	TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Right,
	ZIndex = 13,
}, panel)

local toastHost = create("Frame", {
	Name = "Toasts",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 22),
	Size = UDim2.fromOffset(520, 150),
	BackgroundTransparency = 1,
	ZIndex = 300,
}, screenGui)
create("UIListLayout", {
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Top,
	Padding = UDim.new(0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, toastHost)

local confirmShade = create("Frame", {
	Name = "ConfirmShade",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = COLORS.Black,
	BackgroundTransparency = 0.28,
	BorderSizePixel = 0,
	Visible = false,
	Active = true,
	ZIndex = 100,
}, panel)

local confirmPanel = create("CanvasGroup", {
	Name = "ConfirmPanel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(520, 330),
	BackgroundColor3 = COLORS.Panel,
	BorderSizePixel = 0,
	ZIndex = 101,
}, confirmShade)
addCorner(confirmPanel, 8)
addStroke(confirmPanel, COLORS.Red, 1, 0.15)
create("Frame", {
	Name = "TopLine",
	Size = UDim2.new(1, 0, 0, 3),
	BackgroundColor3 = COLORS.Red,
	BorderSizePixel = 0,
	ZIndex = 102,
}, confirmPanel)
create("TextLabel", {
	Name = "Eyebrow",
	Position = UDim2.fromOffset(28, 27),
	Size = UDim2.new(1, -56, 0, 18),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "CONFIRMAÇÃO DE TROCA // SERVIDOR SEGURO",
	TextColor3 = COLORS.Red,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 102,
}, confirmPanel)
local confirmTitle = create("TextLabel", {
	Name = "Title",
	Position = UDim2.fromOffset(28, 51),
	Size = UDim2.new(1, -56, 0, 36),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	Text = "CONFIRMAR AQUISIÇÃO?",
	TextColor3 = COLORS.Text,
	TextSize = 23,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 102,
}, confirmPanel)
local confirmItem = create("TextLabel", {
	Name = "Item",
	Position = UDim2.fromOffset(28, 103),
	Size = UDim2.new(1, -56, 0, 30),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "ITEM",
	TextColor3 = COLORS.Gold,
	TextSize = 17,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 102,
}, confirmPanel)
local confirmDetails = create("TextLabel", {
	Name = "Details",
	Position = UDim2.fromOffset(28, 139),
	Size = UDim2.new(1, -56, 0, 66),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	Text = "O valor e os requisitos serão validados novamente pelo servidor.",
	TextColor3 = COLORS.TextMuted,
	TextSize = 12,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	ZIndex = 102,
}, confirmPanel)
local cancelButton = create("TextButton", {
	Name = "Cancel",
	Position = UDim2.fromOffset(28, 245),
	Size = UDim2.fromOffset(215, 56),
	BackgroundColor3 = COLORS.PanelRaised,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Font = Enum.Font.GothamBold,
	Text = "CANCELAR",
	TextColor3 = COLORS.TextMuted,
	TextSize = 13,
	Selectable = true,
	ZIndex = 102,
}, confirmPanel)
addCorner(cancelButton, 6)
addStroke(cancelButton, COLORS.Border, 1, 0.15)
local confirmButton = create("TextButton", {
	Name = "Confirm",
	Position = UDim2.fromOffset(257, 245),
	Size = UDim2.fromOffset(235, 56),
	BackgroundColor3 = COLORS.Red,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Font = Enum.Font.GothamBlack,
	Text = "CONFIRMAR TROCA",
	TextColor3 = COLORS.Text,
	TextSize = 13,
	Selectable = true,
	ZIndex = 102,
}, confirmPanel)
addCorner(confirmButton, 6)
create("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(242, 25, 55), Color3.fromRGB(159, 9, 30)),
}, confirmButton)

local snapshot: {[string]: any}? = nil
local normalizedCatalog: {[string]: {any}} = {}
local productsById: {[string]: any} = {}
local tabButtons: {[string]: TextButton} = {}
local productCards: {[string]: any} = {}
local currentCategory = CATEGORY_DEFS[1].id
local selectedProduct: any = nil
local targetWeapons: {string} = {}
local targetWeaponIndex = 1
local shopOpen = false
local closing = false
local pending = false
local pendingProduct: any = nil
local pendingAction = "purchase"
local snapshotReceivedAt = 0
local previousMouseBehavior = Enum.MouseBehavior.Default
local previousMouseIconEnabled = true
local mouseConnection: RBXScriptConnection? = nil
local timerConnection: RBXScriptConnection? = nil

local function findCategorySource(catalog: any, definition: any): any
	if type(catalog) ~= "table" then
		return nil
	end
	local containers = { catalog, catalog.categories, catalog.Categories }
	local wanted = { normalizeKey(definition.id) }
	for _, alias in ipairs(definition.aliases) do
		table.insert(wanted, normalizeKey(alias))
	end
	for _, container in ipairs(containers) do
		if type(container) == "table" then
			for key, value in pairs(container) do
				local candidateKey = normalizeKey(key)
				if type(value) == "table" then
					candidateKey = normalizeKey(value.id or value.Id or value.categoryId or value.Category or value.name or value.Name or key)
				end
				for _, alias in ipairs(wanted) do
					if candidateKey == alias then
						return value
					end
				end
			end
		end
	end
	return nil
end

local function appendProducts(destination: {any}, source: any, categoryId: string)
	if type(source) ~= "table" then
		return
	end
	local list = source.products or source.items or source.catalog or source.Products or source.Items or source
	if type(list) ~= "table" then
		return
	end
	for key, raw in pairs(list) do
		if type(raw) == "table" then
			local rawCategory = raw.category or raw.categoryId or raw.Category
			if rawCategory == nil or normalizeKey(rawCategory) == normalizeKey(categoryId) then
				local productId = tostring(raw.id or raw.Id or raw.productId or raw.ProductId or raw.weaponId or raw.WeaponId or key)
				local product = {
					id = productId,
					name = tostring(raw.displayName or raw.DisplayName or raw.name or raw.Name or productId),
					subtitle = tostring(raw.subtitle or raw.Subtitle or raw.kind or raw.typeName or raw.weaponType or raw.Type or "ITEM DE CAMPO"),
					description = tostring(raw.description or raw.Description or raw.lore or "Item negociado pelo Hobgoblin durante esta missão."),
					price = tonumber(raw.price or raw.cost or raw.credits or raw.Price or raw.Cost) or 0,
					reputation = tonumber(raw.reputationRequired or raw.requiredReputation or raw.repRequired or raw.minReputation or raw.ReputationLevel or raw.Reputation) or 0,
					available = raw.Available ~= false and raw.available ~= false and raw.enabled ~= false and raw.disabled ~= true,
					lockedReason = raw.lockedReason or raw.reason or raw.unavailableReason or raw.UnavailableReason,
					weaponId = raw.weaponId or raw.WeaponId,
					action = raw.action or raw.Action,
					order = tonumber(raw.order or raw.Order or raw.sortOrder) or 1000,
					stock = tonumber(raw.stock or raw.remaining or raw.Stock),
					maxLevel = tonumber(raw.maxLevel or raw.MaxLevel),
					categoryId = categoryId,
					stats = raw.stats or raw.Stats,
					rarity = raw.rarity or raw.Rarity,
					raw = raw,
				}
				table.insert(destination, product)
				productsById[productId] = product
			end
		end
	end
end

local function normalizeCatalog(catalog: any)
	table.clear(normalizedCatalog)
	table.clear(productsById)
	for _, definition in ipairs(CATEGORY_DEFS) do
		local products = {}
		local source = findCategorySource(catalog, definition)
		appendProducts(products, source, definition.id)
		if #products == 0 and type(catalog) == "table" then
			local globalProducts = catalog.products or catalog.Products or catalog.items or catalog.Items
			if type(globalProducts) == "table" then
				for key, raw in pairs(globalProducts) do
					if type(raw) == "table" then
						local rawCategory = raw.category or raw.categoryId or raw.Category
						if normalizeKey(rawCategory) == normalizeKey(definition.id) then
							appendProducts(products, { [key] = raw }, definition.id)
						end
					end
				end
			end
		end
		table.sort(products, function(a, b)
			if a.order == b.order then
				return a.name < b.name
			end
			return a.order < b.order
		end)
		normalizedCatalog[definition.id] = products
	end
end

local function getInventory(): {[string]: any}
	if snapshot and type(snapshot.inventory) == "table" then
		return snapshot.inventory
	elseif snapshot then
		-- The merchant server keeps the run inventory directly in `state`.
		return snapshot
	end
	return {}
end

local function getProductState(productId: string): {[string]: any}
	if not snapshot then
		return {}
	end
	local states = snapshot.productStates or snapshot.states
	if type(states) ~= "table" then
		return {}
	end
	local direct = states[productId]
	if type(direct) == "table" then
		return direct
	end
	for key, state in pairs(states) do
		if normalizeKey(key) == normalizeKey(productId) and type(state) == "table" then
			return state
		end
	end
	return {}
end

local function currentCredits(): number
	if snapshot then
		return tonumber(snapshot.credits or snapshot.points or snapshot.Pontos) or 0
	end
	return 0
end

local function currentReputationHalfUnits(): number
	if snapshot then
		return tonumber(snapshot.reputationHalfUnits or snapshot.reputation or snapshot.reputationPoints) or 0
	end
	return 0
end

local function isOwned(product: any): boolean
	local state = getProductState(product.id)
	if state.owned == true or state.purchased == true then
		return true
	end
	local inventory = getInventory()
	return tableHas(inventory.owned, product.id)
		or tableHas(inventory.ownedProducts, product.id)
		or tableHas(inventory.products, product.id)
		or tableHas(inventory.ownedWeapons, product.id)
		or tableHas(inventory.weapons, product.id)
		or (product.weaponId and (tableHas(inventory.ownedWeapons, tostring(product.weaponId)) or tableHas(inventory.weapons, tostring(product.weaponId))))
end

local function equippedWeaponId(): string?
	if not snapshot then
		return nil
	end
	local inventory = getInventory()
	local value = inventory.equippedWeapon or inventory.selectedWeapon or snapshot.equippedWeapon or snapshot.selectedWeapon
	return value and tostring(value) or nil
end

local function isEquipped(product: any): boolean
	local state = getProductState(product.id)
	if state.equipped == true then
		return true
	end
	local equipped = equippedWeaponId()
	if not equipped then
		return false
	end
	return normalizeKey(equipped) == normalizeKey(product.weaponId or product.id)
end

local function productQuantity(product: any): number
	local state = getProductState(product.id)
	local direct = tonumber(state.quantity or state.count)
	if direct then
		return direct
	end
	local inventory = getInventory()
	local quantities = inventory.quantities or inventory.consumables or inventory.items
	if type(quantities) == "table" then
		local itemKey = product.raw and (product.raw.ItemKey or product.raw.itemKey)
		return tonumber(quantities[itemKey or product.id]) or tonumber(quantities[product.id]) or 0
	end
	return 0
end

local function productLevel(product: any): number
	local state = getProductState(product.id)
	local level = tonumber(state.level or state.tier)
	if level then
		return level
	end
	local inventory = getInventory()
	local upgrades = inventory.upgrades
	if type(upgrades) == "table" then
		local targetId = targetWeapons[targetWeaponIndex]
		local weaponUpgrades = targetId and upgrades[targetId]
		if type(weaponUpgrades) == "table" then
			local upgradeKey = product.raw and (product.raw.Upgrade or product.raw.upgrade)
			return tonumber(weaponUpgrades[upgradeKey or product.id]) or tonumber(weaponUpgrades[product.id]) or 0
		end
		return tonumber(upgrades[product.id]) or 0
	end
	return 0
end

local function productPrice(product: any): number
	local raw = product.raw
	local prices = raw and (raw.PriceByLevel or raw.priceByLevel)
	if type(prices) == "table" then
		local basePrice = tonumber(prices[productLevel(product) + 1]) or 0
		local targetId = targetWeapons[targetWeaponIndex]
		local coefficients = raw.PriceCoefficientByWeapon or raw.priceCoefficientByWeapon
		local coefficient = type(coefficients) == "table" and tonumber(coefficients[targetId]) or 1
		return math.max(0, math.floor(basePrice * (coefficient or 1) + 0.5))
	end
	return tonumber(product.price) or 0
end

local function productNeedsWeapon(product: any): boolean
	local raw = product.raw
	if raw.requiresWeapon == true or raw.targetWeapon == true then
		return true
	end
	return product.categoryId == "Upgrades" or product.categoryId == "Enchantments"
end

local function effectiveAction(product: any): string
	if type(product.action) == "string" and product.action ~= "" then
		return string.lower(product.action)
	end
	if (product.categoryId == "Military" or product.categoryId == "Occult") and isOwned(product) and not isEquipped(product) then
		return "equip"
	end
	return "purchase"
end

local function productLock(product: any): (boolean, string)
	local state = getProductState(product.id)
	if state.available == false or state.locked == true then
		return true, tostring(state.reason or state.lockedReason or product.lockedReason or "Este item está bloqueado.")
	end
	if not product.available then
		return true, tostring(product.lockedReason or "O Hobgoblin ainda não oferece este item.")
	end
	if product.stock and product.stock <= 0 then
		return true, "Estoque esgotado nesta missão."
	end
	if state.stock and tonumber(state.stock) and tonumber(state.stock) <= 0 then
		return true, "Estoque esgotado nesta missão."
	end
	if product.maxLevel and productLevel(product) >= product.maxLevel then
		return true, "Nível máximo atingido para esta arma."
	end
	if productNeedsWeapon(product) and #targetWeapons == 0 then
		return true, "Equipe ou adquira uma arma compatível primeiro."
	end
	local currentLevel = snapshot and tonumber(snapshot.reputationLevel or snapshot.level) or 0
	if currentLevel < product.reputation then
		return true, string.format("Requer reputação %s.", tostring(product.reputation))
	end
	local action = effectiveAction(product)
	if action ~= "equip" and currentCredits() < productPrice(product) then
		return true, "Créditos de combate insuficientes."
	end
	if action == "equip" and isEquipped(product) then
		return true, "Esta arma já está equipada."
	end
	return false, "Disponível para negociação."
end

local function weaponDisplayName(weaponId: string): string
	local direct = productsById[weaponId]
	if direct then
		return direct.name
	end
	for _, product in pairs(productsById) do
		if product.weaponId and normalizeKey(product.weaponId) == normalizeKey(weaponId) then
			return product.name
		end
	end
	return weaponId
end

local function rebuildTargetWeapons()
	table.clear(targetWeapons)
	local seen: {[string]: boolean} = {}
	local function add(value: any)
		if value == nil then
			return
		end
		local id = tostring(value)
		local key = normalizeKey(id)
		if key ~= "" and not seen[key] then
			seen[key] = true
			table.insert(targetWeapons, id)
		end
	end
	local inventory = getInventory()
	local collections = { inventory.ownedWeapons, inventory.weapons }
	for _, collection in ipairs(collections) do
		if type(collection) == "table" then
			for key, value in pairs(collection) do
				if type(value) == "string" then
					add(value)
				elseif type(value) == "table" then
					add(value.id or value.weaponId or value.name or key)
				elseif value == true or type(value) == "number" then
					add(key)
				end
			end
		end
	end
	add(equippedWeaponId())
	if #targetWeapons == 0 and snapshot then
		add(snapshot.selectedWeapon)
	end
	table.sort(targetWeapons, function(a, b)
		return weaponDisplayName(a) < weaponDisplayName(b)
	end)
	local equipped = equippedWeaponId()
	targetWeaponIndex = math.clamp(targetWeaponIndex, 1, math.max(1, #targetWeapons))
	if equipped then
		for index, id in ipairs(targetWeapons) do
			if normalizeKey(id) == normalizeKey(equipped) then
				targetWeaponIndex = index
				break
			end
		end
	end
	if #targetWeapons > 0 then
		targetName.Text = weaponDisplayName(targetWeapons[targetWeaponIndex])
	else
		targetName.Text = "NENHUMA"
	end
end

local function reputationProgress(): number
	if not snapshot then
		return 0
	end
	local value = snapshot.reputationProgress
	if type(value) == "number" then
		if value > 1 then
			return math.clamp(value / 100, 0, 1)
		end
		return math.clamp(value, 0, 1)
	elseif type(value) == "table" then
		local current = tonumber(value.current or value.value) or 0
		local required = tonumber(value.required or value.max or value.next) or 1
		return math.clamp(current / math.max(1, required), 0, 1)
	end
	local points = currentReputationHalfUnits() / 2
	local currentRequirement = tonumber(snapshot.reputationCurrentRequirement) or 0
	local nextRequirement = tonumber(snapshot.reputationNextRequirement) or currentRequirement
	if nextRequirement > currentRequirement then
		return math.clamp((points - currentRequirement) / (nextRequirement - currentRequirement), 0, 1)
	end
	return 0
end

local function updateHeader()
	creditsValue.Text = formatNumber(currentCredits())
	local halfUnits = currentReputationHalfUnits()
	local level = snapshot and tonumber(snapshot.reputationLevel or snapshot.level) or 0
	reputationValue.Text = string.format("NÍVEL %d  //  %.1f REP", level or 0, halfUnits / 2)
	TweenService:Create(reputationBar, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {
		Size = UDim2.fromScale(reputationProgress(), 1),
	}):Play()
end

local function sanctuaryTimes(): (number, number, number)
	if not snapshot then
		return 0, 0, SANCTUARY_DEFAULT
	end
	local elapsed = math.max(0, os.clock() - snapshotReceivedAt)
	local sanctuary = type(snapshot.sanctuary) == "table" and snapshot.sanctuary
		or type(snapshot.protection) == "table" and snapshot.protection
		or snapshot
	local duration = tonumber(sanctuary.sanctuaryDuration or sanctuary.duration) or SANCTUARY_DEFAULT
	local remaining = tonumber(sanctuary.sanctuaryRemaining or sanctuary.remaining) or 0
	local cooldown = tonumber(sanctuary.sanctuaryCooldown or sanctuary.cooldown) or 0
	local serverNow = Workspace:GetServerTimeNow()
	if tonumber(sanctuary.sanctuaryEndsAt or sanctuary.endsAt or sanctuary.expiresAt) then
		remaining = math.max(0, tonumber(sanctuary.sanctuaryEndsAt or sanctuary.endsAt or sanctuary.expiresAt) - serverNow)
	else
		remaining = math.max(0, remaining - elapsed)
	end
	if tonumber(sanctuary.sanctuaryCooldownEndsAt or sanctuary.cooldownEndsAt or sanctuary.cooldownUntil) then
		cooldown = math.max(0, tonumber(sanctuary.sanctuaryCooldownEndsAt or sanctuary.cooldownEndsAt or sanctuary.cooldownUntil) - serverNow)
	else
		cooldown = math.max(0, cooldown - elapsed)
	end
	return remaining, cooldown, duration
end

local function updateSanctuary()
	local remaining, cooldown, duration = sanctuaryTimes()
	if remaining > 0 then
		sanctuaryValue.Text = "ATIVA  //  " .. formatTime(remaining)
		sanctuaryValue.TextColor3 = COLORS.Green
		sanctuaryBar.BackgroundColor3 = COLORS.Green
		sanctuaryBar.Size = UDim2.fromScale(math.clamp(remaining / math.max(1, duration), 0, 1), 1)
	elseif cooldown > 0 then
		sanctuaryValue.Text = "RECARGA  //  " .. formatTime(cooldown)
		sanctuaryValue.TextColor3 = COLORS.Orange
		sanctuaryBar.BackgroundColor3 = COLORS.Orange
		sanctuaryBar.Size = UDim2.fromScale(0, 1)
	else
		sanctuaryValue.Text = "SEM PROTEÇÃO"
		sanctuaryValue.TextColor3 = COLORS.Red
		sanctuaryBar.BackgroundColor3 = COLORS.Red
		sanctuaryBar.Size = UDim2.fromScale(0, 1)
	end
end

local function showToast(message: string, kind: string?)
	if message == "" then
		return
	end
	local accent = COLORS.TextMuted
	if kind == "success" then
		accent = COLORS.Green
	elseif kind == "error" then
		accent = COLORS.Red
	elseif kind == "warning" then
		accent = COLORS.Orange
	elseif kind == "reputation" then
		accent = COLORS.Gold
	end
	local toast = create("CanvasGroup", {
		Name = "Toast",
		Size = UDim2.fromOffset(500, 58),
		BackgroundColor3 = COLORS.Panel,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		ZIndex = 301,
	}, toastHost)
	addCorner(toast, 6)
	addStroke(toast, accent, 1, 0.15)
	create("Frame", {
		Name = "Accent",
		Size = UDim2.fromOffset(4, 58),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
		ZIndex = 302,
	}, toast)
	create("TextLabel", {
		Name = "Message",
		Position = UDim2.fromOffset(20, 0),
		Size = UDim2.new(1, -34, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = message,
		TextColor3 = COLORS.Text,
		TextSize = 12,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 302,
	}, toast)
	TweenService:Create(toast, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		GroupTransparency = 0,
	}):Play()
	task.delay(3.2, function()
		if toast.Parent then
			local tween = TweenService:Create(toast, TweenInfo.new(0.22, Enum.EasingStyle.Quad), {
				GroupTransparency = 1,
			})
			tween:Play()
			tween.Completed:Once(function()
				toast:Destroy()
			end)
		end
	end)
end

local function clearChildrenExceptLayouts(parent: Instance)
	for _, child in ipairs(parent:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UIGridLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

local function drawWeaponPreview(occult: boolean)
	local baseColor = occult and COLORS.Gold or Color3.fromRGB(161, 168, 177)
	local shadowColor = occult and COLORS.GoldDark or Color3.fromRGB(64, 70, 78)
	local receiver = create("Frame", {
		Name = "Receiver",
		Position = UDim2.new(0.25, 0, 0.38, 0),
		Size = UDim2.new(0.35, 0, 0.18, 0),
		BackgroundColor3 = baseColor,
		BorderSizePixel = 0,
		ZIndex = 18,
	}, previewArt)
	addCorner(receiver, 4)
	create("UIGradient", {
		Color = ColorSequence.new(shadowColor, baseColor),
		Rotation = 90,
	}, receiver)
	create("Frame", {
		Name = "Barrel",
		Position = UDim2.new(0.59, 0, 0.41, 0),
		Size = UDim2.new(0.27, 0, 0.07, 0),
		BackgroundColor3 = baseColor,
		BorderSizePixel = 0,
		ZIndex = 18,
	}, previewArt)
	create("Frame", {
		Name = "Muzzle",
		Position = UDim2.new(0.84, 0, 0.38, 0),
		Size = UDim2.new(0.045, 0, 0.13, 0),
		BackgroundColor3 = shadowColor,
		BorderSizePixel = 0,
		ZIndex = 18,
	}, previewArt)
	local stock = create("Frame", {
		Name = "Stock",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(0.26, 0, 0.47, 0),
		Size = UDim2.new(0.17, 0, 0.12, 0),
		Rotation = -8,
		BackgroundColor3 = shadowColor,
		BorderSizePixel = 0,
		ZIndex = 17,
	}, previewArt)
	addCorner(stock, 3)
	local grip = create("Frame", {
		Name = "Grip",
		Position = UDim2.new(0.47, 0, 0.53, 0),
		Size = UDim2.new(0.065, 0, 0.22, 0),
		Rotation = 12,
		BackgroundColor3 = shadowColor,
		BorderSizePixel = 0,
		ZIndex = 17,
	}, previewArt)
	addCorner(grip, 3)
	local magazine = create("Frame", {
		Name = "Magazine",
		Position = UDim2.new(0.55, 0, 0.54, 0),
		Size = UDim2.new(0.075, 0, 0.25, 0),
		Rotation = -8,
		BackgroundColor3 = shadowColor,
		BorderSizePixel = 0,
		ZIndex = 17,
	}, previewArt)
	addCorner(magazine, 3)
	create("Frame", {
		Name = "Rail",
		Position = UDim2.new(0.29, 0, 0.33, 0),
		Size = UDim2.new(0.30, 0, 0.035, 0),
		BackgroundColor3 = COLORS.Text,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 19,
	}, previewArt)
	if occult then
		local rune = create("Frame", {
			Name = "Rune",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.42, 0, 0.47, 0),
			Size = UDim2.fromOffset(34, 34),
			Rotation = 45,
			BackgroundColor3 = COLORS.Red,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			ZIndex = 20,
		}, previewArt)
		addStroke(rune, COLORS.Gold, 1, 0)
	end
end

local function drawRunePreview(categoryId: string)
	local accent = categoryId == "Supplies" and COLORS.Green or (categoryId == "Relics" and COLORS.Gold or COLORS.Red)
	local outer = create("Frame", {
		Name = "OuterRune",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(118, 118),
		Rotation = 45,
		BackgroundColor3 = COLORS.Void,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		ZIndex = 17,
	}, previewArt)
	addStroke(outer, accent, 3, 0.05)
	local middle = create("Frame", {
		Name = "MiddleRune",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(74, 74),
		BackgroundColor3 = accent,
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		ZIndex = 18,
	}, outer)
	addStroke(middle, accent, 2, 0.25)
	create("TextLabel", {
		Name = "Sigil",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(130, 64),
		Rotation = -45,
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		Text = categoryId == "Supplies" and "+" or (categoryId == "Upgrades" and "III" or "◇"),
		TextColor3 = COLORS.Text,
		TextSize = 36,
		ZIndex = 19,
	}, outer)
	for index = 1, 4 do
		local pip = create("Frame", {
			Name = "RunePip",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.cos(index * math.pi / 2) * 100, 0.5, math.sin(index * math.pi / 2) * 100),
			Size = UDim2.fromOffset(8, 8),
			Rotation = 45,
			BackgroundColor3 = accent,
			BorderSizePixel = 0,
			ZIndex = 18,
		}, previewArt)
		addCorner(pip, 4)
	end
end

local function renderPreview(product: any?)
	clearChildrenExceptLayouts(previewArt)
	if not product then
		previewCode.Text = "BW // SEM SELEÇÃO"
		drawRunePreview("Relics")
		return
	end
	previewCode.Text = string.upper(string.format("BW // %s // %s", product.categoryId, product.id))
	if product.categoryId == "Military" or product.categoryId == "Occult" then
		drawWeaponPreview(product.categoryId == "Occult")
	else
		drawRunePreview(product.categoryId)
	end
end

local DEFAULT_STATS = {
	Military = { { "POTÊNCIA", 0.72 }, { "CONTROLE", 0.64 }, { "MOBILIDADE", 0.68 }, { "CADÊNCIA", 0.76 } },
	Occult = { { "POTÊNCIA", 0.86 }, { "INSTABILIDADE", 0.61 }, { "ALCANCE", 0.72 }, { "CUSTO", 0.77 } },
	Upgrades = { { "GANHO", 0.70 }, { "EFICIÊNCIA", 0.78 }, { "DURAÇÃO", 0.82 }, { "RISCO", 0.34 } },
	Enchantments = { { "PODER", 0.84 }, { "CONTROLE", 0.48 }, { "DURAÇÃO", 0.69 }, { "RISCO", 0.61 } },
	Supplies = { { "UTILIDADE", 0.78 }, { "RAPIDEZ", 0.72 }, { "DURAÇÃO", 0.55 }, { "RARIDADE", 0.33 } },
	Relics = { { "PODER", 0.90 }, { "DURAÇÃO", 0.58 }, { "RARIDADE", 0.81 }, { "RISCO", 0.71 } },
}

local STAT_LABELS = {
	damage = "DANO", cadence = "CADÊNCIA", firerate = "CADÊNCIA", mobility = "MOBILIDADE",
	control = "CONTROLE", range = "ALCANCE", capacity = "CAPACIDADE", duration = "DURAÇÃO",
	power = "POTÊNCIA", utility = "UTILIDADE", risk = "RISCO", efficiency = "EFICIÊNCIA",
}

local function statRatio(value: any): number
	local number = tonumber(value) or 0
	if number > 1 and number <= 10 then
		number /= 10
	elseif number > 10 then
		number /= 100
	end
	return math.clamp(number, 0, 1)
end

local function collectStats(product: any): {any}
	local result = {}
	if type(product.stats) == "table" then
		for key, value in pairs(product.stats) do
			if type(value) == "number" then
				table.insert(result, { string.upper(STAT_LABELS[normalizeKey(key)] or tostring(key)), statRatio(value) })
			end
		end
		table.sort(result, function(a, b)
			return a[1] < b[1]
		end)
	end
	if #result == 0 then
		for _, stat in ipairs(DEFAULT_STATS[product.categoryId] or DEFAULT_STATS.Supplies) do
			table.insert(result, stat)
		end
	end
	while #result > 4 do
		table.remove(result)
	end
	return result
end

local function renderStats(product: any?)
	clearChildrenExceptLayouts(statsFrame)
	if not product then
		create("TextLabel", {
			Name = "Empty",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium,
			Text = "DADOS INDISPONÍVEIS",
			TextColor3 = COLORS.TextDim,
			TextSize = 10,
			ZIndex = 15,
		}, statsFrame)
		return
	end
	for order, stat in ipairs(collectStats(product)) do
		local row = create("Frame", {
			Name = "Stat",
			Size = UDim2.new(1, 0, 0, 21),
			BackgroundTransparency = 1,
			LayoutOrder = order,
			ZIndex = 15,
		}, statsFrame)
		create("TextLabel", {
			Name = "Name",
			Size = UDim2.fromOffset(92, 21),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			Text = stat[1],
			TextColor3 = COLORS.TextMuted,
			TextSize = 9,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 16,
		}, row)
		local back = create("Frame", {
			Name = "Back",
			Position = UDim2.fromOffset(96, 7),
			Size = UDim2.new(1, -96, 0, 6),
			BackgroundColor3 = COLORS.BorderSoft,
			BorderSizePixel = 0,
			ZIndex = 16,
		}, row)
		addCorner(back, 3)
		local fill = create("Frame", {
			Name = "Fill",
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = order == 4 and COLORS.Gold or COLORS.Red,
			BorderSizePixel = 0,
			ZIndex = 17,
		}, back)
		addCorner(fill, 3)
		task.defer(function()
			if fill.Parent then
				TweenService:Create(fill, TweenInfo.new(0.38, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
					Size = UDim2.fromScale(stat[2], 1),
				}):Play()
			end
		end)
	end
end

local function actionPresentation(product: any): (string, boolean, string)
	local locked, reason = productLock(product)
	if isEquipped(product) then
		return "EQUIPADA", false, "Esta arma está equipada no momento."
	end
	local action = effectiveAction(product)
	if locked then
		return string.upper(reason), false, reason
	end
	if pending then
		return "PROCESSANDO...", false, "Aguardando validação do servidor."
	end
	if action == "equip" then
		return "EQUIPAR ARMA", true, "Item adquirido. Clique para equipar."
	elseif action == "use" then
		return "USAR ITEM", true, reason
	end
	return "NEGOCIAR  //  " .. formatNumber(productPrice(product)) .. " CR", true, reason
end

local function updateDetail()
	local product = selectedProduct
	renderPreview(product)
	renderStats(product)
	if not product then
		detailTag.Text = "SELECIONE UM ITEM"
		detailName.Text = "MERCADO HOBGOBLIN"
		detailDescription.Text = "Escolha um item no catálogo para inspecionar seus efeitos, requisitos e custo."
		priceValue.Text = "—"
		requirementLabel.Text = "SEM REQUISITOS"
		stockLabel.Text = "AGUARDANDO SELEÇÃO"
		stockLabel.TextColor3 = COLORS.TextDim
		targetFrame.Visible = false
		statusText.Text = "Selecione um item do catálogo."
		statusText.TextColor3 = COLORS.TextMuted
		statusMark.BackgroundColor3 = COLORS.Red
		actionButton.Text = "SELECIONE UM ITEM"
		actionButton.Active = false
		actionButton.Selectable = false
		actionButton.BackgroundColor3 = COLORS.PanelRaised
		actionGradient.Enabled = false
		return
	end
	local definition = CATEGORY_BY_ID[product.categoryId]
	local quantity = productQuantity(product)
	local level = productLevel(product)
	detailTag.Text = string.upper(string.format("%s  //  %s", definition and definition.short or product.categoryId, product.subtitle))
	detailName.Text = product.name
	detailDescription.Text = product.description
	local shownPrice = productPrice(product)
	priceValue.Text = shownPrice > 0 and (formatNumber(shownPrice) .. " CRÉDITOS") or "SEM CUSTO"
	if product.reputation > 0 then
		requirementLabel.Text = string.format("REQUER REPUTAÇÃO %.1f", product.reputation)
	else
		requirementLabel.Text = "SEM REQUISITO DE REPUTAÇÃO"
	end
	if product.maxLevel then
		stockLabel.Text = string.format("NÍVEL %d / %d", level, product.maxLevel)
	elseif quantity > 0 then
		stockLabel.Text = string.format("NO INVENTÁRIO: %d", quantity)
	elseif product.stock then
		stockLabel.Text = string.format("ESTOQUE: %d", math.max(0, product.stock))
	elseif isOwned(product) then
		stockLabel.Text = "ITEM ADQUIRIDO"
	else
		stockLabel.Text = "ESTOQUE DISPONÍVEL"
	end
	stockLabel.TextColor3 = isOwned(product) and COLORS.Gold or COLORS.Green
	targetFrame.Visible = productNeedsWeapon(product)
	if targetFrame.Visible then
		rebuildTargetWeapons()
	end
	local text, enabled, reason = actionPresentation(product)
	statusText.Text = reason
	statusText.TextColor3 = enabled and COLORS.TextMuted or COLORS.Orange
	statusMark.BackgroundColor3 = enabled and COLORS.Green or COLORS.Red
	actionButton.Text = text
	actionButton.Active = enabled
	actionButton.Selectable = enabled
	actionButton.BackgroundColor3 = enabled and COLORS.Red or COLORS.PanelRaised
	actionGradient.Enabled = enabled
	actionStroke.Color = enabled and COLORS.Red or COLORS.Border
end

local function updateCardVisual(cardData: any)
	local product = cardData.product
	local selected = selectedProduct and selectedProduct.id == product.id
	local locked = select(1, productLock(product))
	local equipped = isEquipped(product)
	local owned = isOwned(product)
	local button = cardData.button :: TextButton
	local stroke = cardData.stroke :: UIStroke
	local accent = cardData.accent :: Frame
	button.BackgroundColor3 = selected and COLORS.RedBlack or COLORS.PanelLight
	stroke.Color = selected and COLORS.Red or (equipped and COLORS.Gold or COLORS.BorderSoft)
	stroke.Thickness = selected and 2 or 1
	accent.BackgroundColor3 = equipped and COLORS.Gold or (selected and COLORS.Red or COLORS.BorderSoft)
	cardData.name.TextColor3 = locked and COLORS.TextMuted or COLORS.Text
	cardData.price.TextColor3 = locked and COLORS.TextDim or COLORS.Gold
	if equipped then
		cardData.state.Text = "EQUIPADA"
		cardData.state.TextColor3 = COLORS.Gold
	elseif owned then
		cardData.state.Text = "ADQUIRIDA"
		cardData.state.TextColor3 = COLORS.Green
	elseif locked then
		cardData.state.Text = "BLOQUEADA"
		cardData.state.TextColor3 = COLORS.Red
	else
		cardData.state.Text = "DISPONÍVEL"
		cardData.state.TextColor3 = COLORS.Green
	end
	local quantity = productQuantity(product)
	if quantity > 0 then
		cardData.state.Text = string.format("INVENTÁRIO %02d", quantity)
		cardData.state.TextColor3 = COLORS.Green
	end
end

local function refreshCards()
	for _, cardData in pairs(productCards) do
		updateCardVisual(cardData)
	end
end

local function selectProduct(product: any)
	selectedProduct = product
	refreshCards()
	updateDetail()
end

local function createProductCard(product: any, index: number): TextButton
	local button = create("TextButton", {
		Name = "Product_" .. product.id,
		Size = UDim2.fromOffset(215, 146),
		BackgroundColor3 = COLORS.PanelLight,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Selectable = true,
		LayoutOrder = index,
		ZIndex = 14,
	}, productScroll)
	addCorner(button, 6)
	local stroke = addStroke(button, COLORS.BorderSoft, 1, 0)
	local accent = create("Frame", {
		Name = "Accent",
		Size = UDim2.fromOffset(3, 146),
		BackgroundColor3 = COLORS.BorderSoft,
		BorderSizePixel = 0,
		ZIndex = 15,
	}, button)
	local number = create("TextLabel", {
		Name = "Number",
		Position = UDim2.fromOffset(14, 13),
		Size = UDim2.fromOffset(36, 18),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		Text = string.format("%02d", index),
		TextColor3 = COLORS.TextDim,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 15,
	}, button)
	local name = create("TextLabel", {
		Name = "ProductName",
		Position = UDim2.fromOffset(14, 38),
		Size = UDim2.new(1, -28, 0, 27),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		Text = string.upper(product.name),
		TextColor3 = COLORS.Text,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 15,
	}, button)
	local kind = create("TextLabel", {
		Name = "Kind",
		Position = UDim2.fromOffset(14, 66),
		Size = UDim2.new(1, -28, 0, 18),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = string.upper(product.subtitle),
		TextColor3 = COLORS.TextMuted,
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 15,
	}, button)
	local state = create("TextLabel", {
		Name = "State",
		Position = UDim2.fromOffset(14, 91),
		Size = UDim2.new(1, -28, 0, 17),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "DISPONÍVEL",
		TextColor3 = COLORS.Green,
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 15,
	}, button)
	local price = create("TextLabel", {
		Name = "Price",
		Position = UDim2.new(0, 14, 1, -27),
		Size = UDim2.new(1, -28, 0, 18),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = productPrice(product) > 0 and (formatNumber(productPrice(product)) .. " CR") or "SEM CUSTO",
		TextColor3 = COLORS.Gold,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 15,
	}, button)
	local cardData = {
		button = button,
		stroke = stroke,
		accent = accent,
		number = number,
		name = name,
		kind = kind,
		state = state,
		price = price,
		product = product,
	}
	productCards[product.id] = cardData
	button.Activated:Connect(function()
		selectProduct(product)
	end)
	button.MouseEnter:Connect(function()
		if not (selectedProduct and selectedProduct.id == product.id) then
			TweenService:Create(button, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.PanelRaised }):Play()
		end
	end)
	button.MouseLeave:Connect(function()
		updateCardVisual(cardData)
	end)
	button.SelectionGained:Connect(function()
		selectProduct(product)
		local canvasTop = button.AbsolutePosition.Y - productScroll.AbsolutePosition.Y + productScroll.CanvasPosition.Y
		local canvasBottom = canvasTop + button.AbsoluteSize.Y
		if canvasTop < productScroll.CanvasPosition.Y then
			productScroll.CanvasPosition = Vector2.new(0, math.max(0, canvasTop - 8))
		elseif canvasBottom > productScroll.CanvasPosition.Y + productScroll.AbsoluteSize.Y then
			productScroll.CanvasPosition = Vector2.new(0, canvasBottom - productScroll.AbsoluteSize.Y + 8)
		end
	end)
	updateCardVisual(cardData)
	return button
end

local function updateTabVisuals()
	for id, button in pairs(tabButtons) do
		local selected = id == currentCategory
		button.BackgroundColor3 = selected and COLORS.RedBlack or COLORS.PanelLight
		local stroke = button:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = selected and COLORS.Red or COLORS.BorderSoft
			stroke.Thickness = selected and 1.5 or 1
		end
		local mark = button:FindFirstChild("Mark") :: Frame?
		if mark then
			mark.BackgroundColor3 = selected and COLORS.Red or COLORS.BorderSoft
		end
		local title = button:FindFirstChild("Title") :: TextLabel?
		if title then
			title.TextColor3 = selected and COLORS.Text or COLORS.TextMuted
		end
	end
end

local function renderCategory(categoryId: string, preserveSelection: boolean?)
	currentCategory = CATEGORY_BY_ID[categoryId] and categoryId or CATEGORY_DEFS[1].id
	local definition = CATEGORY_BY_ID[currentCategory]
	categoryTitle.Text = definition.title
	categoryCaption.Text = definition.caption
	updateTabVisuals()
	for _, child in ipairs(productScroll:GetChildren()) do
		if not child:IsA("UIGridLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
	table.clear(productCards)
	local products = normalizedCatalog[currentCategory] or {}
	productCount.Text = string.format("%d %s", #products, #products == 1 and "ITEM" or "ITENS")
	emptyState.Visible = #products == 0
	local keepId = preserveSelection and selectedProduct and selectedProduct.id or nil
	selectedProduct = nil
	local firstCard: TextButton? = nil
	for index, product in ipairs(products) do
		local card = createProductCard(product, index)
		firstCard = firstCard or card
		if keepId and product.id == keepId then
			selectedProduct = product
		end
	end
	if not selectedProduct and products[1] then
		selectedProduct = products[1]
	end
	refreshCards()
	updateDetail()
	if shopOpen and UserInputService.GamepadEnabled and firstCard and not confirmShade.Visible then
		GuiService.SelectedObject = firstCard
	end
end

for order, definition in ipairs(CATEGORY_DEFS) do
	local button = create("TextButton", {
		Name = definition.id,
		Size = UDim2.new(1, 0, 0, 64),
		BackgroundColor3 = COLORS.PanelLight,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Selectable = true,
		LayoutOrder = order,
		ZIndex = 14,
	}, navButtonsHost)
	addCorner(button, 5)
	addStroke(button, COLORS.BorderSoft, 1, 0.15)
	create("Frame", {
		Name = "Mark",
		Size = UDim2.fromOffset(3, 64),
		BackgroundColor3 = COLORS.BorderSoft,
		BorderSizePixel = 0,
		ZIndex = 15,
	}, button)
	create("TextLabel", {
		Name = "Number",
		Position = UDim2.fromOffset(14, 15),
		Size = UDim2.fromOffset(28, 18),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		Text = definition.number,
		TextColor3 = COLORS.Red,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 15,
	}, button)
	create("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(44, 13),
		Size = UDim2.new(1, -54, 0, 22),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = definition.title,
		TextColor3 = COLORS.TextMuted,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 15,
	}, button)
	create("TextLabel", {
		Name = "Caption",
		Position = UDim2.fromOffset(44, 37),
		Size = UDim2.new(1, -54, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = definition.caption,
		TextColor3 = COLORS.TextDim,
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 15,
	}, button)
	tabButtons[definition.id] = button
	button.Activated:Connect(function()
		renderCategory(definition.id, false)
	end)
	button.MouseEnter:Connect(function()
		if currentCategory ~= definition.id then
			TweenService:Create(button, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.PanelRaised }):Play()
		end
	end)
	button.MouseLeave:Connect(updateTabVisuals)
end

local function changeTarget(delta: number)
	if #targetWeapons == 0 then
		return
	end
	targetWeaponIndex = ((targetWeaponIndex - 1 + delta) % #targetWeapons) + 1
	targetName.Text = weaponDisplayName(targetWeapons[targetWeaponIndex])
	updateDetail()
end

targetPrevious.Activated:Connect(function()
	changeTarget(-1)
end)
targetNext.Activated:Connect(function()
	changeTarget(1)
end)

local function setButtonHover(button: TextButton, normal: Color3, hover: Color3)
	button.MouseEnter:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12), { BackgroundColor3 = hover }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12), { BackgroundColor3 = normal }):Play()
	end)
end

setButtonHover(closeButton, COLORS.Panel, COLORS.RedBlack)
setButtonHover(cancelButton, COLORS.PanelRaised, Color3.fromRGB(34, 38, 44))

closeButton.MouseEnter:Connect(function()
	closeButton.TextColor3 = COLORS.Text
	closeStroke.Color = COLORS.Red
end)
closeButton.MouseLeave:Connect(function()
	closeButton.TextColor3 = COLORS.TextMuted
	closeStroke.Color = COLORS.BorderSoft
end)

-- Compact field quickbar. It sits above the existing ACS weapon HUD.
local quickbar = create("Frame", {
	Name = "FieldQuickbar",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -24, 1, -162),
	Size = UDim2.fromOffset(346, 78),
	BackgroundColor3 = COLORS.Panel,
	BackgroundTransparency = 0.05,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 40,
}, screenGui)
addCorner(quickbar, 6)
addStroke(quickbar, COLORS.Border, 1, 0.2)
create("Frame", {
	Name = "TopLine",
	Size = UDim2.new(1, 0, 0, 2),
	BackgroundColor3 = COLORS.Red,
	BorderSizePixel = 0,
	ZIndex = 41,
}, quickbar)

local quickbarScale = create("UIScale", { Scale = 1 }, quickbar)
local quickSlots: {[number]: any} = {}
local quickPending: {[number]: boolean} = {}
local quickItemIds: {[number]: string} = {
	[4] = "Medkit",
	[5] = "AmmoPack",
	[6] = "QuickRelic",
}

local function makeQuickSlot(slot: number, x: number, label: string, symbol: string): any
	local button = create("TextButton", {
		Name = "Slot" .. tostring(slot),
		Position = UDim2.fromOffset(x, 8),
		Size = UDim2.fromOffset(104, 62),
		BackgroundColor3 = COLORS.PanelLight,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Selectable = true,
		ZIndex = 42,
	}, quickbar)
	addCorner(button, 5)
	local stroke = addStroke(button, COLORS.BorderSoft, 1, 0.1)
	create("TextLabel", {
		Name = "Key",
		Position = UDim2.fromOffset(6, 5),
		Size = UDim2.fromOffset(20, 18),
		BackgroundColor3 = COLORS.Void,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBlack,
		Text = tostring(slot),
		TextColor3 = COLORS.TextMuted,
		TextSize = 9,
		ZIndex = 43,
	}, button)
	local icon = create("TextLabel", {
		Name = "Icon",
		Position = UDim2.fromOffset(31, 4),
		Size = UDim2.fromOffset(38, 30),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		Text = symbol,
		TextColor3 = slot == 4 and COLORS.Green or (slot == 5 and COLORS.Text or COLORS.Gold),
		TextSize = slot == 5 and 13 or 20,
		ZIndex = 43,
	}, button)
	local count = create("TextLabel", {
		Name = "Count",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -7, 0, 6),
		Size = UDim2.fromOffset(28, 18),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		Text = "0",
		TextColor3 = COLORS.Text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 43,
	}, button)
	create("TextLabel", {
		Name = "Label",
		Position = UDim2.fromOffset(6, 40),
		Size = UDim2.new(1, -12, 0, 15),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = label,
		TextColor3 = COLORS.TextMuted,
		TextSize = 8,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 43,
	}, button)
	local data = { button = button, stroke = stroke, count = count, icon = icon }
	quickSlots[slot] = data
	button.MouseEnter:Connect(function()
		if button.Active then
			button.BackgroundColor3 = COLORS.PanelRaised
			stroke.Color = COLORS.Red
		end
	end)
	button.MouseLeave:Connect(function()
		button.BackgroundColor3 = COLORS.PanelLight
		stroke.Color = COLORS.BorderSoft
	end)
	return data
end

makeQuickSlot(4, 8, "KIT MÉDICO", "+")
makeQuickSlot(5, 121, "MUNIÇÃO", "|||" )
makeQuickSlot(6, 234, "ITEM RÁPIDO", "◇")

local function attributeNumber(names: {string}): number?
	for _, name in ipairs(names) do
		local value = player:GetAttribute(name)
		if type(value) == "number" then
			return value
		end
	end
	return nil
end

local function inventoryItemCount(ids: {string}): number
	local inventory = getInventory()
	local items = inventory.items or inventory.consumables or inventory.quantities
	if type(items) ~= "table" then
		return 0
	end
	for _, wanted in ipairs(ids) do
		for key, value in pairs(items) do
			local candidateId = key
			local count = value
			if type(value) == "table" then
				candidateId = value.id or value.itemId or value.name or key
				count = value.count or value.quantity or value.charges
			end
			if normalizeKey(candidateId) == normalizeKey(wanted) then
				return tonumber(count) or 0
			end
		end
	end
	return 0
end

local function discoverQuickRelic(): (string, number)
	local inventory = getInventory()
	local preferred = inventory.quickItem or inventory.preferredRelic or inventory.quickRelic
	if preferred then
		local id = tostring(preferred)
		return id, inventoryItemCount({ id })
	end
	local items = inventory.items
	if type(items) == "table" then
		for key, value in pairs(items) do
			local id = tostring(key)
			local count = value
			local isRelic = false
			if type(value) == "table" then
				id = tostring(value.id or value.itemId or key)
				count = value.count or value.quantity or value.charges
				isRelic = value.quick == true or value.isRelic == true or normalizeKey(value.category) == "relics"
			else
				isRelic = normalizeKey(id):find("relic", 1, true) ~= nil
					or normalizeKey(id):find("grenade", 1, true) ~= nil
					or normalizeKey(id):find("totem", 1, true) ~= nil
			end
			if isRelic and (tonumber(count) or 0) > 0 then
				return id, tonumber(count) or 0
			end
		end
	end
	return "QuickRelic", attributeNumber({ "BW_QuickItemCount", "BW_RelicCharges", "HobgoblinQuickItemCount" }) or 0
end

local function quickCounts(): {[number]: number}
	local medkits = attributeNumber({ "BW_Medkits", "Medkits", "HobgoblinMedkits" })
		or inventoryItemCount({ "Medkit", "MedicalKit", "KitMedico" })
	local ammo = attributeNumber({ "BW_AmmoPacks", "AmmoPacks", "HobgoblinAmmoPacks" })
		or inventoryItemCount({ "AmmoPack", "AmmoRefill", "Municao" })
	local quickId, quickCount = discoverQuickRelic()
	quickItemIds[4] = "Medkit"
	quickItemIds[5] = "AmmoPack"
	quickItemIds[6] = quickId
	return { [4] = medkits, [5] = ammo, [6] = quickCount }
end

local function updateQuickbar()
	local counts = quickCounts()
	local inArena = player:GetAttribute("InArena") == true
	quickbar.Visible = inArena and not shopOpen
		and player:GetAttribute("Downed") ~= true
		and player:GetAttribute("AwaitingRespawn") ~= true
	for slot, data in pairs(quickSlots) do
		local count = math.max(0, math.floor(counts[slot] or 0))
		data.count.Text = tostring(count)
		local enabled = count > 0 and not quickPending[slot]
		data.button.Active = enabled
		data.button.Selectable = enabled
		data.button.BackgroundTransparency = enabled and 0 or 0.28
		data.count.TextColor3 = enabled and COLORS.Text or COLORS.TextDim
		data.icon.TextTransparency = enabled and 0 or 0.55
		data.stroke.Color = quickPending[slot] and COLORS.Orange or COLORS.BorderSoft
	end
end

local function useQuickSlot(slot: number)
	if shopOpen or player:GetAttribute("InArena") ~= true or quickPending[slot] then
		return
	end
	local counts = quickCounts()
	if (counts[slot] or 0) <= 0 then
		showToast("Nenhuma carga disponível neste espaço.", "warning")
		return
	end
	quickPending[slot] = true
	updateQuickbar()
	local targetPosition = nil
	local camera = Workspace.CurrentCamera
	if slot == 6 and camera then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = player.Character and { player.Character } or {}
		local hit = Workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * 45, params)
		targetPosition = hit and hit.Position or (camera.CFrame.Position + camera.CFrame.LookVector * 32)
	end
	HobgoblinUseItem:FireServer({
		itemKey = quickItemIds[slot],
		slot = slot,
		requestId = HttpService:GenerateGUID(false),
		targetPosition = targetPosition,
	})
	task.delay(0.65, function()
		quickPending[slot] = nil
		updateQuickbar()
	end)
end

for slot, data in pairs(quickSlots) do
	data.button.Activated:Connect(function()
		useQuickSlot(slot)
	end)
end

local confirmScale = create("UIScale", { Scale = 1 }, confirmPanel)

local function hideConfirmation()
	if not confirmShade.Visible then
		return
	end
	GuiService.SelectedObject = nil
	local tween = TweenService:Create(confirmPanel, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		GroupTransparency = 1,
	})
	TweenService:Create(confirmScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.96 }):Play()
	tween:Play()
	tween.Completed:Once(function()
		confirmShade.Visible = false
		confirmPanel.GroupTransparency = 0
		confirmScale.Scale = 1
		if shopOpen and UserInputService.GamepadEnabled and selectedProduct then
			local card = productCards[selectedProduct.id]
			GuiService.SelectedObject = card and card.button or actionButton
		end
	end)
end

local function showConfirmation(product: any)
	if pending or not product then
		return
	end
	local locked, reason = productLock(product)
	if locked then
		showToast(reason, "warning")
		return
	end
	pendingProduct = product
	pendingAction = effectiveAction(product)
	confirmTitle.Text = pendingAction == "equip" and "EQUIPAR ESTE ARMAMENTO?" or "CONFIRMAR AQUISIÇÃO?"
	confirmItem.Text = string.upper(product.name)
	local details = {}
	if pendingAction == "equip" then
		table.insert(details, "A arma selecionada substituirá o armamento primário ativo.")
	else
		table.insert(details, string.format("Custo: %s créditos de combate.", formatNumber(productPrice(product))))
	end
	if productNeedsWeapon(product) and targetWeapons[targetWeaponIndex] then
		table.insert(details, "Aplicar em: " .. weaponDisplayName(targetWeapons[targetWeaponIndex]) .. ".")
	end
	table.insert(details, "O servidor verificará distância, saldo, reputação e limites da missão.")
	confirmDetails.Text = table.concat(details, "\n")
	confirmButton.Text = pendingAction == "equip" and "EQUIPAR" or "CONFIRMAR TROCA"
	confirmShade.Visible = true
	confirmPanel.GroupTransparency = 1
	confirmScale.Scale = 0.94
	TweenService:Create(confirmPanel, TweenInfo.new(0.17, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		GroupTransparency = 0,
	}):Play()
	TweenService:Create(confirmScale, TweenInfo.new(0.17, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()
	GuiService.SelectedObject = confirmButton
end

local function submitPendingAction()
	if pending or not pendingProduct or not snapshot then
		return
	end
	local locked, reason = productLock(pendingProduct)
	if locked then
		hideConfirmation()
		showToast(reason, "warning")
		return
	end
	pending = true
	local product = pendingProduct
	local requestId = HttpService:GenerateGUID(false)
	local weaponId: any = product.weaponId
	if productNeedsWeapon(product) then
		weaponId = targetWeapons[targetWeaponIndex]
	elseif weaponId == nil and (product.categoryId == "Military" or product.categoryId == "Occult") then
		weaponId = product.id
	end
	confirmButton.Text = "VALIDANDO..."
	confirmButton.Active = false
	actionButton.Text = "PROCESSANDO..."
	actionButton.Active = false
	HobgoblinAction:FireServer({
		action = pendingAction,
		productId = product.id,
		weaponId = weaponId,
		requestId = requestId,
		token = snapshot.sessionToken,
		sessionVersion = snapshot.sessionVersion,
	})
	task.delay(6, function()
		if pending then
			pending = false
			confirmButton.Text = "TENTAR NOVAMENTE"
			confirmButton.Active = true
			updateDetail()
			showToast("A negociação demorou mais que o esperado. Tente novamente.", "warning")
		end
	end)
end

actionButton.Activated:Connect(function()
	if selectedProduct and actionButton.Active then
		showConfirmation(selectedProduct)
	end
end)
cancelButton.Activated:Connect(hideConfirmation)
confirmButton.Activated:Connect(submitPendingAction)

local function setCombatBlocked(blocked: boolean)
	if blocked then
		ContextActionService:BindActionAtPriority(
			BLOCK_ACTION,
			function()
				return Enum.ContextActionResult.Sink
			end,
			false,
			Enum.ContextActionPriority.High.Value + 200,
			Enum.UserInputType.MouseButton1,
			Enum.UserInputType.MouseButton2,
			Enum.KeyCode.R,
			Enum.KeyCode.F,
			Enum.KeyCode.G,
			Enum.KeyCode.T,
			Enum.KeyCode.C,
			Enum.KeyCode.V,
			Enum.KeyCode.LeftShift,
			Enum.KeyCode.RightShift,
			Enum.KeyCode.One,
			Enum.KeyCode.Two,
			Enum.KeyCode.Three,
			Enum.KeyCode.Four,
			Enum.KeyCode.Five,
			Enum.KeyCode.Six,
			Enum.KeyCode.Seven,
			Enum.KeyCode.Eight,
			Enum.KeyCode.Nine,
			Enum.KeyCode.ButtonR2,
			Enum.KeyCode.ButtonL2,
			Enum.KeyCode.ButtonX,
			Enum.KeyCode.ButtonY
		)
	else
		ContextActionService:UnbindAction(BLOCK_ACTION)
	end
end

local function updateScale()
	local camera = Workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(1920, 1080)
	local fit = math.min((viewport.X - 20) / DESIGN_SIZE.X, (viewport.Y - 20) / DESIGN_SIZE.Y, 1)
	panelScale.Scale = math.max(0.48, fit)
	quickbarScale.Scale = viewport.X < 900 and 0.82 or 1
	if viewport.X < 900 then
		quickbar.Position = UDim2.new(1, -10, 1, -166)
	else
		quickbar.Position = UDim2.new(1, -20, 1, -202)
	end
end

local closeShop: (boolean?, string?) -> ()

closeShop = function(notifyServer: boolean?, reason: string?)
	if not shopOpen or closing then
		return
	end
	closing = true
	if confirmShade.Visible then
		confirmShade.Visible = false
	end
	GuiService.SelectedObject = nil
	setCombatBlocked(false)
	if mouseConnection then
		mouseConnection:Disconnect()
		mouseConnection = nil
	end
	if timerConnection then
		timerConnection:Disconnect()
		timerConnection = nil
	end
	UserInputService.MouseBehavior = previousMouseBehavior
	UserInputService.MouseIconEnabled = previousMouseIconEnabled
	if notifyServer ~= false and snapshot then
		HobgoblinClose:FireServer({
			reason = reason or "client_close",
			sessionToken = snapshot.sessionToken,
			sessionVersion = snapshot.sessionVersion,
		})
	end
	local tween = TweenService:Create(panel, TweenInfo.new(0.17, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		GroupTransparency = 1,
		Position = UDim2.new(0.5, 0, 0.5, 14),
	})
	TweenService:Create(dim, TweenInfo.new(0.17), { BackgroundTransparency = 1 }):Play()
	tween:Play()
	tween.Completed:Once(function()
		panel.Visible = false
		dim.Visible = false
		modalMouse.Visible = false
		panel.GroupTransparency = 0
		panel.Position = UDim2.new(0.5, 0, 0.5, 0)
		dim.BackgroundTransparency = 0.2
		shopOpen = false
		closing = false
		pending = false
		pendingProduct = nil
		updateQuickbar()
	end)
end

local function applySnapshot(newSnapshot: any, preserveSelection: boolean?)
	if type(newSnapshot) ~= "table" then
		return
	end
	if snapshot then
		newSnapshot.sessionToken = newSnapshot.sessionToken or snapshot.sessionToken
		newSnapshot.sessionVersion = newSnapshot.sessionVersion or snapshot.sessionVersion
		newSnapshot.catalog = newSnapshot.catalog or snapshot.catalog
	end
	snapshot = newSnapshot
	snapshotReceivedAt = os.clock()
	if newSnapshot.catalog then
		normalizeCatalog(newSnapshot.catalog)
	end
	rebuildTargetWeapons()
	updateHeader()
	updateSanctuary()
	renderCategory(currentCategory, preserveSelection == true)
	updateQuickbar()
end

local function openShop(newSnapshot: any)
	if type(newSnapshot) ~= "table" then
		return
	end
	if newSnapshot.state and newSnapshot.catalog then
		local combined = newSnapshot.state
		combined.catalog = newSnapshot.catalog
		combined.sessionToken = newSnapshot.token or newSnapshot.sessionToken
		combined.sessionVersion = newSnapshot.sessionVersion
		newSnapshot = combined
	end
	if shopOpen then
		applySnapshot(newSnapshot, true)
		return
	end
	shopOpen = true
	closing = false
	pending = false
	pendingProduct = nil
	previousMouseBehavior = UserInputService.MouseBehavior
	previousMouseIconEnabled = UserInputService.MouseIconEnabled
	applySnapshot(newSnapshot, false)
	quickbar.Visible = false
	screenGui.Enabled = true
	dim.Visible = true
	modalMouse.Visible = true
	panel.Visible = true
	panel.Position = UDim2.new(0.5, 0, 0.5, 18)
	panel.GroupTransparency = 1
	dim.BackgroundTransparency = 1
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
	setCombatBlocked(true)
	mouseConnection = RunService.RenderStepped:Connect(function()
		if shopOpen then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end
	end)
	local updateAccumulator = 0
	timerConnection = RunService.Heartbeat:Connect(function(delta)
		updateAccumulator += delta
		if updateAccumulator >= 0.12 then
			updateAccumulator = 0
			updateSanctuary()
		end
	end)
	TweenService:Create(dim, TweenInfo.new(0.2), { BackgroundTransparency = 0.2 }):Play()
	TweenService:Create(panel, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0.5, 0),
		GroupTransparency = 0,
	}):Play()
	task.delay(0.3, function()
		if shopOpen and panel.Visible and panel.GroupTransparency > 0.9 then
			panel.GroupTransparency = 0
			panel.Position = UDim2.new(0.5, 0, 0.5, 0)
		end
	end)
	task.defer(function()
		if UserInputService.GamepadEnabled then
			local products = normalizedCatalog[currentCategory]
			local first = products and products[1]
			local card = first and productCards[first.id]
			GuiService.SelectedObject = card and card.button or tabButtons[currentCategory]
		end
	end)
end

ProximityPromptService.PromptTriggered:Connect(function(triggeredPrompt)
	if triggeredPrompt and triggeredPrompt.Name == "BLACKWOOD_HobgoblinPrompt" then
		HobgoblinRequestOpen:FireServer()
	end
end)

closeButton.Activated:Connect(function()
	closeShop(true, "close_button")
end)

local function shiftCategory(delta: number)
	local currentIndex = 1
	for index, definition in ipairs(CATEGORY_DEFS) do
		if definition.id == currentCategory then
			currentIndex = index
			break
		end
	end
	local nextIndex = ((currentIndex - 1 + delta) % #CATEGORY_DEFS) + 1
	renderCategory(CATEGORY_DEFS[nextIndex].id, false)
end

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if shopOpen then
		if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
			if confirmShade.Visible then
				hideConfirmation()
			else
				closeShop(true, "input_close")
			end
		elseif not confirmShade.Visible and input.KeyCode == Enum.KeyCode.ButtonL1 then
			shiftCategory(-1)
		elseif not confirmShade.Visible and input.KeyCode == Enum.KeyCode.ButtonR1 then
			shiftCategory(1)
		end
		return
	end
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.Four or input.KeyCode == Enum.KeyCode.DPadLeft then
		useQuickSlot(4)
	elseif input.KeyCode == Enum.KeyCode.Five or input.KeyCode == Enum.KeyCode.DPadDown then
		useQuickSlot(5)
	elseif input.KeyCode == Enum.KeyCode.Six or input.KeyCode == Enum.KeyCode.DPadRight then
		useQuickSlot(6)
	end
end)

HobgoblinOpen.OnClientEvent:Connect(openShop)

HobgoblinClose.OnClientEvent:Connect(function(payload: any)
	local message = type(payload) == "table" and payload.message or nil
	closeShop(false, "server_close")
	if message then
		showToast(tostring(message), "warning")
	end
end)

HobgoblinState.OnClientEvent:Connect(function(newSnapshot: any)
	if type(newSnapshot) == "table" then
		if shopOpen then
			applySnapshot(newSnapshot, true)
		else
			snapshot = newSnapshot
			snapshotReceivedAt = os.clock()
			updateQuickbar()
		end
	end
end)

HobgoblinResult.OnClientEvent:Connect(function(result: any, resultSnapshot: any)
	local payload = type(result) == "table" and result or {}
	local nextSnapshot = type(resultSnapshot) == "table" and resultSnapshot or payload.snapshot or payload.state
	local success = payload.success == true or payload.ok == true
	local message = tostring(payload.message or payload.reason or (success and "Negociação concluída." or "A negociação foi recusada."))
	local resultKind = success and "success" or "error"
	if payload.kind == "item" or payload.action == "use" then
		for slot in pairs(quickPending) do
			quickPending[slot] = nil
		end
	end
	if nextSnapshot then
		if shopOpen then
			applySnapshot(nextSnapshot, true)
		else
			snapshot = nextSnapshot
			snapshotReceivedAt = os.clock()
			updateQuickbar()
		end
	end
	if pending then
		pending = false
		confirmButton.Active = true
		hideConfirmation()
		updateDetail()
		refreshCards()
	end
	showToast(message, resultKind)
	if payload.closeShop == true or payload.requiresClose == true then
		closeShop(false, "server_result")
	end
end)

HobgoblinFX.OnClientEvent:Connect(function(kind: any, data: any, extra: any)
	if kind == "Revelation" and type(data) == "table" then
		for _, target in ipairs(data.targets or {}) do
			if typeof(target) == "Instance" and target:IsA("Model") and target.Parent then
				local highlight = Instance.new("Highlight")
				highlight.Name = "BLACKWOOD_Revelation"
				highlight.Adornee = target
				highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				highlight.FillColor = Color3.fromRGB(126, 77, 198)
				highlight.OutlineColor = Color3.fromRGB(232, 214, 255)
				highlight.FillTransparency = 0.68
				highlight.OutlineTransparency = 0.12
				highlight.Parent = target
				Debris:AddItem(highlight, tonumber(data.duration) or 8)
			end
		end
		showToast(string.format("%d ameaças reveladas.", #(data.targets or {})), "reputation")
	elseif kind == "StormArc" and typeof(data) == "Vector3" and typeof(extra) == "Vector3" then
		local distance = (extra - data).Magnitude
		if distance > 0.05 then
			local arc = Instance.new("Part")
			arc.Name = "BLACKWOOD_StormArc"
			arc.Anchored = true
			arc.CanCollide = false
			arc.CanTouch = false
			arc.CanQuery = false
			arc.CastShadow = false
			arc.Material = Enum.Material.Neon
			arc.Color = Color3.fromRGB(77, 174, 255)
			arc.Size = Vector3.new(0.1, 0.1, distance)
			arc.CFrame = CFrame.lookAt((data + extra) * 0.5, extra)
			arc.Parent = Workspace
			TweenService:Create(arc, TweenInfo.new(0.18), { Transparency = 1, Size = Vector3.new(0.02, 0.02, distance) }):Play()
			Debris:AddItem(arc, 0.22)
		end
	elseif kind == "SoulExplosion" and type(data) == "table" and typeof(data.position) == "Vector3" then
		local pulse = Instance.new("Part")
		pulse.Name = "BLACKWOOD_SoulPulse"
		pulse.Shape = Enum.PartType.Ball
		pulse.Anchored = true
		pulse.CanCollide = false
		pulse.CanTouch = false
		pulse.CanQuery = false
		pulse.CastShadow = false
		pulse.Material = Enum.Material.Neon
		pulse.Color = Color3.fromRGB(122, 46, 193)
		pulse.Transparency = 0.28
		pulse.Size = Vector3.new(1, 1, 1)
		pulse.Position = data.position
		pulse.Parent = Workspace
		local diameter = (tonumber(data.radius) or 12) * 2
		TweenService:Create(pulse, TweenInfo.new(0.34, Enum.EasingStyle.Quad), { Size = Vector3.new(diameter, diameter, diameter), Transparency = 1 }):Play()
		Debris:AddItem(pulse, 0.4)
	elseif type(kind) == "string" and type(data) == "table" then
		local message = data.message or data.text
		if message then showToast(tostring(message), tostring(data.kind or "reputation")) end
	elseif type(kind) == "string" then
		showToast(kind, "reputation")
	end
end)

for _, attributeName in ipairs({
	"InArena", "Downed", "AwaitingRespawn", "BW_Medkits", "Medkits", "HobgoblinMedkits",
	"BW_AmmoPacks", "AmmoPacks", "HobgoblinAmmoPacks",
	"BW_QuickItemCount", "BW_RelicCharges", "HobgoblinQuickItemCount",
}) do
	player:GetAttributeChangedSignal(attributeName):Connect(updateQuickbar)
end

local cameraConnection: RBXScriptConnection? = nil
local function watchCamera()
	if cameraConnection then
		cameraConnection:Disconnect()
	end
	local camera = Workspace.CurrentCamera
	if camera then
		cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end
	updateScale()
end

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
player.CharacterAdded:Connect(function()
	if shopOpen then
		closeShop(true, "character_reset")
	end
	task.defer(updateQuickbar)
end)

screenGui.Enabled = true
dim.Visible = false
modalMouse.Visible = false
panel.Visible = false
renderPreview(nil)
renderStats(nil)
updateTabVisuals()
watchCamera()
updateQuickbar()



