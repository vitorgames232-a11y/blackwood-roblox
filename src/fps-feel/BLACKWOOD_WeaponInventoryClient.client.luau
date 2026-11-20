local Players = game:GetService("Players")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("CreatureGameRemotes"):WaitForChild("EquipWeaponSlot")

local ACTIONS = {
	{label = "1", slot = 1, key = Enum.KeyCode.One, position = UDim2.new(1, -210, 1, -220)},
	{label = "2", slot = 2, key = Enum.KeyCode.Two, position = UDim2.new(1, -140, 1, -220)},
	{label = "3", slot = 3, key = Enum.KeyCode.Three, position = UDim2.new(1, -70, 1, -220)},
}

local bound = false
local lastWheelAt = 0
local WHEEL_DEBOUNCE = 0.16

local SLOT_TYPES = {"PRIMÁRIA", "SECUNDÁRIA", "CORPO A CORPO"}
local hudGui
local slotBar
local slotScale
local slotWidgets = {}
local noticeLabel
local lastEquippedSlot = 0

local function setBackpackEnabled(enabled)
	for attempt = 1, 3 do
		local ok = pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, enabled)
		if ok then
			return
		end
		task.wait(0.1 * attempt)
	end
end

local function inputBlocked()
	return player:GetAttribute("InArena") ~= true
		or player:GetAttribute("Downed") == true
		or player:GetAttribute("HobgoblinShopOpen") == true
		or player:GetAttribute("BW_SettingsOpen") == true
		or player:GetAttribute("BW_BossCinematicActive") == true
		or player:GetAttribute("BW_WeaponSwitching") == true
		or UserInputService:GetFocusedTextBox() ~= nil
end

local function make(className, parent, properties)
	local object = Instance.new(className)
	for key, value in pairs(properties or {}) do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function showNotice(message)
	if not noticeLabel then return end
	noticeLabel.Text = message
	noticeLabel.TextTransparency = 0
	noticeLabel.BackgroundTransparency = 0.12
	TweenService:Create(noticeLabel, TweenInfo.new(0.18), {
		Position = UDim2.new(0.5, 0, 1, -188),
	}):Play()
	task.delay(1.15, function()
		if not noticeLabel or not noticeLabel.Parent or noticeLabel.Text ~= message then return end
		TweenService:Create(noticeLabel, TweenInfo.new(0.25), {
		TextTransparency = 1,
		BackgroundTransparency = 1,
		Position = UDim2.new(0.5, 0, 0, -24),
		}):Play()
	end)
end

local function requestSlot(slot)
	if inputBlocked() then return end
	local weaponId = player:GetAttribute("BW_Slot" .. slot)
	if type(weaponId) ~= "string" or weaponId == "" then
		showNotice("SLOT " .. slot .. " VAZIO")
		return
	end
	remote:FireServer("Equip", slot)
end

local function updateSlotScale()
	if not slotScale then return end
	local camera = workspace.CurrentCamera
	local width = camera and camera.ViewportSize.X or 1280
	slotScale.Scale = math.clamp(width / 1180, 0.70, 1)
end

local function createSlotHUD()
	if hudGui and hudGui.Parent then return end
	local playerGui = player:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("BLACKWOOD_WeaponSlots")
	if old then old:Destroy() end

	hudGui = make("ScreenGui", playerGui, {
		Name = "BLACKWOOD_WeaponSlots",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 18,
		Enabled = false,
	})
	slotBar = make("Frame", hudGui, {
		Name = "SlotBar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -140),
		Size = UDim2.fromOffset(390, 44),
		BackgroundTransparency = 1,
	})
	slotScale = make("UIScale", slotBar, {Scale = 1})
	make("UIListLayout", slotBar, {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	noticeLabel = make("TextLabel", hudGui, {
		Name = "Notice",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -24),
		Size = UDim2.fromOffset(170, 24),
		BackgroundColor3 = Color3.fromRGB(8, 10, 13),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		TextColor3 = Color3.fromRGB(240, 242, 244),
		TextSize = 11,
		TextTransparency = 1,
		Font = Enum.Font.GothamBold,
		ZIndex = 24,
	})
	make("UICorner", noticeLabel, {CornerRadius = UDim.new(0, 5)})

	for slot = 1, 3 do
		local button = make("TextButton", slotBar, {
			Name = "Slot" .. slot,
			LayoutOrder = slot,
			Size = UDim2.fromOffset(126, 44),
			BackgroundColor3 = Color3.fromRGB(8, 11, 15),
			BackgroundTransparency = 0.10,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 20,
		})
		make("UICorner", button, {CornerRadius = UDim.new(0, 5)})
		local outline = make("UIStroke", button, {
			Color = Color3.fromRGB(47, 58, 68),
			Transparency = 0.28,
			Thickness = 1,
		})
		local key = make("TextLabel", button, {
			Name = "Key",
			Position = UDim2.fromOffset(8, 6),
			Size = UDim2.fromOffset(22, 30),
			BackgroundColor3 = Color3.fromRGB(20, 25, 31),
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			Text = tostring(slot),
			TextColor3 = Color3.fromRGB(151, 165, 177),
			TextSize = 12,
			Font = Enum.Font.GothamBold,
			ZIndex = 21,
		})
		make("UICorner", key, {CornerRadius = UDim.new(0, 4)})
		local weapon = make("TextLabel", button, {
			Name = "Weapon",
			Position = UDim2.fromOffset(38, 5),
			Size = UDim2.new(1, -44, 0, 19),
			BackgroundTransparency = 1,
			Text = "VAZIO",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(235, 237, 240),
			TextSize = 13,
			Font = Enum.Font.GothamBold,
			ZIndex = 21,
		})
		local category = make("TextLabel", button, {
			Name = "Category",
			Position = UDim2.fromOffset(38, 24),
			Size = UDim2.new(1, -44, 0, 13),
			BackgroundTransparency = 1,
			Text = SLOT_TYPES[slot],
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(116, 132, 145),
			TextSize = 8,
			Font = Enum.Font.GothamBold,
			ZIndex = 21,
		})
		local accent = make("Frame", button, {
			Name = "Accent",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, 0),
			Size = UDim2.new(1, -10, 0, 2),
			BackgroundColor3 = Color3.fromRGB(229, 9, 43),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 22,
		})
		button.Activated:Connect(function()
			requestSlot(slot)
		end)
		slotWidgets[slot] = {
			button = button,
			key = key,
			weapon = weapon,
			category = category,
			accent = accent,
			outline = outline,
		}
	end

	updateSlotScale()
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateSlotScale)
	end
end

local function refreshSlotHUD(animate)
	createSlotHUD()
	local inArena = player:GetAttribute("InArena") == true
		and player:GetAttribute("HobgoblinShopOpen") ~= true
	-- Official HUD renders the temporary right-side selector; this client keeps authoritative input bindings.
	hudGui.Enabled = false
	local equippedSlot = math.clamp(math.floor(tonumber(player:GetAttribute("BW_EquippedSlot")) or 0), 0, 3)
	for slot = 1, 3 do
		local widget = slotWidgets[slot]
		local weaponId = player:GetAttribute("BW_Slot" .. slot)
		local hasWeapon = type(weaponId) == "string" and weaponId ~= ""
		local selected = inArena and equippedSlot == slot
		widget.weapon.Text = hasWeapon and string.upper(weaponId) or "VAZIO"
		widget.button.Active = hasWeapon
		widget.button.BackgroundColor3 = selected and Color3.fromRGB(38, 12, 17) or Color3.fromRGB(8, 11, 15)
		widget.outline.Color = selected and Color3.fromRGB(238, 27, 53) or Color3.fromRGB(47, 58, 68)
		widget.outline.Transparency = selected and 0.04 or 0.28
		widget.key.TextColor3 = selected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(151, 165, 177)
		widget.key.BackgroundColor3 = selected and Color3.fromRGB(180, 12, 35) or Color3.fromRGB(20, 25, 31)
		widget.category.TextColor3 = selected and Color3.fromRGB(217, 151, 160) or Color3.fromRGB(116, 132, 145)
		widget.accent.BackgroundTransparency = selected and 0 or 1
	end
	if animate and inArena and equippedSlot > 0 and equippedSlot ~= lastEquippedSlot then
		slotBar.Position = UDim2.new(0.5, 0, 1, -147)
		TweenService:Create(slotBar, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, 0, 1, -140),
		}):Play()
	end
	lastEquippedSlot = equippedSlot
	updateSlotScale()
end

local function equipAction(slot)
	return function(_, state)
		if state == Enum.UserInputState.Begin then
			requestSlot(slot)
		end
		return Enum.ContextActionResult.Sink
	end
end

local function cycleAction(direction)
	return function(_, state)
		if state == Enum.UserInputState.Begin and not inputBlocked() then
			remote:FireServer("Cycle", direction)
		end
		return Enum.ContextActionResult.Sink
	end
end

local function bindActions()
	if bound then
		return
	end
	bound = true
	setBackpackEnabled(false)
	for _, data in ipairs(ACTIONS) do
		local name = "BLACKWOOD_WeaponSlot" .. data.slot
		ContextActionService:BindActionAtPriority(name, equipAction(data.slot), false, 3000, data.key)
		ContextActionService:SetTitle(name, data.label)
		ContextActionService:SetPosition(name, data.position)
	end
	ContextActionService:BindActionAtPriority("BLACKWOOD_WeaponPrevious", cycleAction(-1), false, 3000, Enum.KeyCode.DPadLeft)
	ContextActionService:BindActionAtPriority("BLACKWOOD_WeaponNext", cycleAction(1), false, 3000, Enum.KeyCode.DPadRight)
end

local function unbindActions()
	if not bound then
		return
	end
	bound = false
	for _, data in ipairs(ACTIONS) do
		ContextActionService:UnbindAction("BLACKWOOD_WeaponSlot" .. data.slot)
	end
	ContextActionService:UnbindAction("BLACKWOOD_WeaponPrevious")
	ContextActionService:UnbindAction("BLACKWOOD_WeaponNext")
end

local function refreshBindings()
	if player:GetAttribute("InArena") == true then
		bindActions()
	else
		unbindActions()
		setBackpackEnabled(false)
	end
	refreshSlotHUD(false)
end

UserInputService.InputChanged:Connect(function(input, processed)
	if processed or input.UserInputType ~= Enum.UserInputType.MouseWheel or inputBlocked() then
		return
	end
	local now = os.clock()
	if now - lastWheelAt < WHEEL_DEBOUNCE then
		return
	end
	local z = input.Position.Z
	if z == 0 then
		return
	end
	lastWheelAt = now
	remote:FireServer("Cycle", z > 0 and -1 or 1)
end)

player:GetAttributeChangedSignal("InArena"):Connect(refreshBindings)
player:GetAttributeChangedSignal("BW_EquippedSlot"):Connect(function()
	refreshSlotHUD(true)
end)
for slot = 1, 3 do
	player:GetAttributeChangedSignal("BW_Slot" .. slot):Connect(function()
		refreshSlotHUD(false)
	end)
end
player:GetAttributeChangedSignal("HobgoblinShopOpen"):Connect(function()
	if player:GetAttribute("HobgoblinShopOpen") == true then
		lastWheelAt = os.clock()
	end
	refreshSlotHUD(false)
end)

refreshBindings()

