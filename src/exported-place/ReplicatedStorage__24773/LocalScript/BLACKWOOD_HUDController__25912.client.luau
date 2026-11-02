-- BLACKWOOD weapon HUD presentation controller.
-- ACS remains authoritative; this script only renders the attributes exported by ACS_Framework.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local root = script.Parent
local card = root:WaitForChild("BW_WeaponCard")
local scaleObject = root:WaitForChild("BW_ResponsiveScale")
local preview = card:WaitForChild("BW_WeaponPreview")
local world = preview:WaitForChild("BW_World")
local previewCamera = preview:FindFirstChild("BW_Camera")
if not previewCamera then
	previewCamera = Instance.new("Camera")
	previewCamera.Name = "BW_Camera"
	previewCamera.FieldOfView = 28
	previewCamera.Parent = preview
end
preview.CurrentCamera = previewCamera
local ammoGroup = card:WaitForChild("BW_AmmoGroup")
local ammoScale = ammoGroup:WaitForChild("BW_PulseScale")
local ammoCurrentText = ammoGroup:WaitForChild("BW_AmmoCurrent")
local ammoReserveText = ammoGroup:WaitForChild("BW_AmmoReserve")
local ammoFill = card:WaitForChild("BW_AmmoTrack"):WaitForChild("BW_AmmoFill")
local statusStrip = card:WaitForChild("BW_StatusStrip")
local statusText = statusStrip:WaitForChild("BW_StatusText")
local technicalText = card:WaitForChild("BW_Technical")
local secondary = root:WaitForChild("BW_SecondaryPreview")
local secondaryName = secondary:WaitForChild("BW_SecondaryName")
local secondaryAmmo = secondary:WaitForChild("BW_SecondaryAmmo")
local weaponNameText = root:WaitForChild("NText")
local caliberText = root:WaitForChild("BText")
local fireModeText = root:WaitForChild("FText")
local brandText = card:WaitForChild("BW_Brand")

local previews = ReplicatedStorage:FindFirstChild("WeaponPreviewModels")
local catalog = {}
do
	local catalogModule = ReplicatedStorage:FindFirstChild("BLACKWOOD_WeaponCatalog")
	if catalogModule and catalogModule:IsA("ModuleScript") then
		local ok, value = pcall(require, catalogModule)
		if ok and type(value) == "table" and type(value.Weapons) == "table" then
			catalog = value.Weapons
		end
	end
end

local COLORS = {
	text = Color3.fromRGB(242, 242, 242),
	muted = Color3.fromRGB(154, 165, 177),
	metal = Color3.fromRGB(67, 74, 82),
	red = Color3.fromRGB(229, 9, 43),
	darkRed = Color3.fromRGB(116, 13, 26),
	critical = Color3.fromRGB(255, 48, 72),
	surface = Color3.fromRGB(17, 21, 26),
}

local attributeNames = {
	"BW_Equipped", "BW_WeaponId", "BW_WeaponName", "BW_Caliber",
	"BW_FireMode", "BW_Ammo", "BW_Reserve", "BW_Capacity",
	"BW_Reloading", "BW_Jammed", "BW_Safe", "BW_ZeroEnabled",
	"BW_Zero", "BW_Sensitivity", "BW_WeaponType",
}

local currentPreviewId
local previousSnapshot
local lastAmmo
local refreshPending = false
local secondaryToken = 0
local criticalTween
local barTween
local cameraConnection
local inventoryConnections = {}

local function normalize(value)
	return string.upper(tostring(value or "")):gsub("[^%w]", "")
end

local function resolveWeaponId(id, displayName)
	if not previews then
		return nil
	end
	local direct = previews:FindFirstChild(tostring(id or ""))
	if direct and direct:IsA("Model") then
		return direct.Name
	end
	direct = previews:FindFirstChild(tostring(displayName or ""))
	if direct and direct:IsA("Model") then
		return direct.Name
	end
	local wantedA = normalize(id)
	local wantedB = normalize(displayName)
	for _, candidate in ipairs(previews:GetChildren()) do
		if candidate:IsA("Model") then
			local key = normalize(candidate.Name)
			if key == wantedA or key == wantedB then
				return candidate.Name
			end
		end
	end
	return nil
end

local function moveModelParts(model, transform)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CFrame = transform * descendant.CFrame
		end
	end
end

local function renderWeaponPreview(id, displayName)
	local resolved = resolveWeaponId(id, displayName)
	if resolved == currentPreviewId then
		return false
	end
	currentPreviewId = resolved
	world:ClearAllChildren()
	if not resolved or not previews then
		return true
	end

	local template = previews:FindFirstChild(resolved)
	if not template or not template:IsA("Model") then
		return true
	end

	local model = template:Clone()
	model.Name = "Weapon"
	model.Parent = world

	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BaseScript") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
			descendant.CastShadow = false
			if descendant.Name == "Handle" or descendant.Name == "AimPart" or descendant.Name == "VMRoot"
				or descendant.Name == "FlashPoint" or descendant.Name == "LaserPoint" then
				descendant.Transparency = 1
			end
		end
	end

	local boxCFrame, boxSize = model:GetBoundingBox()
	moveModelParts(model, CFrame.new(-boxCFrame.Position))

	local rotation = CFrame.new()
	if boxSize.Y >= boxSize.X and boxSize.Y >= boxSize.Z then
		rotation = CFrame.Angles(0, 0, math.rad(-90))
	elseif boxSize.Z >= boxSize.X and boxSize.Z >= boxSize.Y then
		rotation = CFrame.Angles(0, math.rad(90), 0)
	end
	moveModelParts(model, rotation)

	local centeredCFrame, centeredSize = model:GetBoundingBox()
	moveModelParts(model, CFrame.new(-centeredCFrame.Position))
	centeredCFrame, centeredSize = model:GetBoundingBox()

	local verticalFov = math.rad(previewCamera.FieldOfView)
	local aspect = math.max(preview.AbsoluteSize.X / math.max(preview.AbsoluteSize.Y, 1), 1)
	local horizontalFov = 2 * math.atan(math.tan(verticalFov / 2) * aspect)
	local distanceX = centeredSize.X / (2 * math.tan(horizontalFov / 2))
	local distanceY = centeredSize.Y / (2 * math.tan(verticalFov / 2))
	local distance = math.max(distanceX, distanceY) + centeredSize.Z * 0.7
	distance = math.max(distance * 1.12, 2)

	previewCamera.CFrame = CFrame.lookAt(
		Vector3.new(0, centeredSize.Y * 0.03, distance),
		Vector3.new(0, 0, 0)
	)
	return true
end

local function stopCriticalPulse()
	if criticalTween then
		criticalTween:Cancel()
		criticalTween = nil
	end
	ammoCurrentText.TextTransparency = 0
end

local function startCriticalPulse()
	if criticalTween then
		return
	end
	criticalTween = TweenService:Create(
		ammoCurrentText,
		TweenInfo.new(0.72, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{TextTransparency = 0.28}
	)
	criticalTween:Play()
end

local function pulseAmmo()
	ammoScale.Scale = 1
	TweenService:Create(ammoScale, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Scale = 1.08,
	}):Play()
	task.delay(0.065, function()
		if ammoScale.Parent then
			TweenService:Create(ammoScale, TweenInfo.new(0.10, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Scale = 1,
			}):Play()
		end
	end)
end

local function showPrevious(snapshot)
	if not snapshot or snapshot.id == "" then
		return
	end
	secondaryToken += 1
	local token = secondaryToken
	secondaryName.Text = snapshot.name
	secondaryAmmo.Text = string.format("%d / %d", snapshot.ammo, snapshot.reserve)
	secondary.Visible = true
	secondary.GroupTransparency = 1
	secondary.Position = UDim2.new(1, 0, 0, -1)
	TweenService:Create(secondary, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		GroupTransparency = 0,
		Position = UDim2.new(1, 0, 0, -8),
	}):Play()
	task.delay(1.8, function()
		if token ~= secondaryToken or not secondary.Parent then
			return
		end
		local tween = TweenService:Create(secondary, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			GroupTransparency = 1,
			Position = UDim2.new(1, 0, 0, -2),
		})
		tween:Play()
		tween.Completed:Once(function()
			if token == secondaryToken and secondary.Parent then
				secondary.Visible = false
			end
		end)
	end)
end

local function setStatus(message, color)
	if message then
		statusText.Text = message
		statusStrip.BackgroundColor3 = color or COLORS.darkRed
		statusStrip.Visible = true
	else
		statusStrip.Visible = false
	end
end

local function refresh()
	refreshPending = false

	local id = tostring(root:GetAttribute("BW_WeaponId") or "")
	local displayName = tostring(root:GetAttribute("BW_WeaponName") or id)
	local caliber = tostring(root:GetAttribute("BW_Caliber") or "CALIBRE --")
	local fireMode = tostring(root:GetAttribute("BW_FireMode") or "SEMI")
	local ammo = math.max(tonumber(root:GetAttribute("BW_Ammo")) or 0, 0)
	local reserve = math.max(tonumber(root:GetAttribute("BW_Reserve")) or 0, 0)
	local capacity = math.max(tonumber(root:GetAttribute("BW_Capacity")) or 1, 1)
	local reloading = root:GetAttribute("BW_Reloading") == true
	local jammed = root:GetAttribute("BW_Jammed") == true
	local safe = root:GetAttribute("BW_Safe") == true
	local zeroEnabled = root:GetAttribute("BW_ZeroEnabled") == true
	local zeroDistance = tonumber(root:GetAttribute("BW_Zero")) or 0
	local sensitivity = tonumber(root:GetAttribute("BW_Sensitivity")) or 1

	weaponNameText.Text = string.upper(displayName)
	caliberText.Text = caliber
	fireModeText.Text = string.upper(fireMode)
	ammoCurrentText.Text = tostring(math.floor(ammo))
	ammoReserveText.Text = tostring(math.floor(reserve))

	local catalogEntry = catalog[id] or catalog[displayName]
	if catalogEntry and catalogEntry.class then
		brandText.Text = "BLACKWOOD // " .. tostring(catalogEntry.class)
	else
		brandText.Text = "BLACKWOOD // ARMAMENTO"
	end

	local technicalParts = {}
	if zeroEnabled then
		table.insert(technicalParts, string.format("ZERO %d M", zeroDistance))
	else
		table.insert(technicalParts, "ZERO FIXO")
	end
	table.insert(technicalParts, string.format("SENS %.2f", sensitivity))
	technicalText.Text = table.concat(technicalParts, "  //  ")

	local ratio = math.clamp(ammo / capacity, 0, 1)
	if barTween then
		barTween:Cancel()
	end
	barTween = TweenService:Create(ammoFill, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(ratio, 0, 1, 0),
	})
	barTween:Play()

	local low = ammo > 0 and ratio <= 0.20
	if low or ammo <= 0 then
		ammoFill.BackgroundColor3 = COLORS.critical
		ammoCurrentText.TextColor3 = COLORS.critical
		if low then
			startCriticalPulse()
		else
			stopCriticalPulse()
		end
	else
		stopCriticalPulse()
		ammoFill.BackgroundColor3 = COLORS.text
		ammoCurrentText.TextColor3 = COLORS.text
	end

	if jammed then
		setStatus("ARMA TRAVADA", COLORS.critical)
	elseif reloading then
		setStatus("RECARREGANDO", COLORS.darkRed)
	elseif ammo <= 0 and reserve <= 0 then
		setStatus("SEM MUNIÇÃO", COLORS.critical)
	elseif ammo <= 0 then
		setStatus("CARREGADOR VAZIO", COLORS.critical)
	elseif safe then
		setStatus("TRAVA ATIVA", COLORS.darkRed)
	else
		setStatus(nil)
	end

	if lastAmmo ~= nil and ammo < lastAmmo then
		pulseAmmo()
	end
	lastAmmo = ammo

	local resolved = resolveWeaponId(id, displayName)
	if currentPreviewId and resolved and currentPreviewId ~= resolved and previousSnapshot then
		showPrevious(previousSnapshot)
	end
	local weaponChanged = renderWeaponPreview(id, displayName)
	previousSnapshot = {
		id = resolved or id,
		name = string.upper(displayName),
		ammo = math.floor(ammo),
		reserve = math.floor(reserve),
	}

	if weaponChanged then
		card.GroupTransparency = 0.12
		TweenService:Create(card, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			GroupTransparency = 0,
		}):Play()
	end
end

local function queueRefresh()
	if refreshPending then
		return
	end
	refreshPending = true
	task.defer(refresh)
end

local function updateResponsive()
	local currentCamera = Workspace.CurrentCamera
	if not currentCamera then
		return
	end
	local viewportSize = currentCamera.ViewportSize
	local scale = math.clamp(math.min(viewportSize.X / 1920, viewportSize.Y / 1080), 0.72, 1.08)
	local touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	if touchOnly then
		scale = math.clamp(scale * 0.92, 0.68, 0.86)
		root.Position = UDim2.new(1, -20, 1, -132)
	else
		root.Position = UDim2.new(1, -28, 1, -24)
	end
	scaleObject.Scale = scale
	if viewportSize.X < 900 then
		secondaryToken += 1
		secondary.Visible = false
	end
end

local function setSlot(slot, count, state, enabled)
	local countLabel = slot:FindFirstChild("BW_Count")
	local stateLabel = slot:FindFirstChild("BW_State")
	local slotStroke = slot:FindFirstChild("BW_Stroke")
	if countLabel then
		countLabel.Text = count == nil and "—" or tostring(count)
		countLabel.TextColor3 = enabled and COLORS.text or COLORS.muted
	end
	if stateLabel then
		stateLabel.Text = state
		stateLabel.TextColor3 = enabled and COLORS.text or COLORS.muted
	end
	if slotStroke then
		slotStroke.Color = enabled and COLORS.metal or Color3.fromRGB(42, 47, 53)
		slotStroke.Transparency = enabled and 0.20 or 0.58
	end
	slot.BackgroundTransparency = enabled and 0.08 or 0.38
end

local medicalNames = {
	"PainKiller", "Bandage", "Splint", "Tourniquet",
	"EnergyShot", "Epinephrine", "Morphine", "BloodBag",
}

local function isGrenadeTool(tool)
	if not tool:IsA("Tool") then
		return false
	end
	local lower = string.lower(tool.Name)
	if string.find(lower, "grenade", 1, true) or string.find(lower, "flashbang", 1, true)
		or string.find(lower, "m67", 1, true) then
		return true
	end
	local moduleRoot = tool:FindFirstChild("ACS_Modulo")
	local variables = moduleRoot and moduleRoot:FindFirstChild("Variaveis")
	local settings = variables and variables:FindFirstChild("Settings")
	if settings and settings:IsA("ModuleScript") then
		local ok, data = pcall(require, settings)
		return ok and type(data) == "table" and data.Type == "Grenade"
	end
	return false
end

local function refreshSupplies()
	local character = player.Character
	local acsClient = character and character:FindFirstChild("ACS_Client")
	local kit = acsClient and acsClient:FindFirstChild("Kit")
	local medicalCount = 0
	if kit then
		for _, valueName in ipairs(medicalNames) do
			local value = kit:FindFirstChild(valueName)
			if value and value:IsA("ValueBase") then
				medicalCount += math.max(tonumber(value.Value) or 0, 0)
			end
		end
	end

	local grenadeCount = 0
	local backpack = player:FindFirstChildOfClass("Backpack")
	for _, container in ipairs({backpack, character}) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if isGrenadeTool(item) then
					grenadeCount += 1
				end
			end
		end
	end

	setSlot(root.BW_Supplies.BW_MedkitSlot, medicalCount, medicalCount > 0 and "PRONTO" or "VAZIO", medicalCount > 0)
	setSlot(root.BW_Supplies.BW_GrenadeSlot, grenadeCount, grenadeCount > 0 and "DISP." or "VAZIO", grenadeCount > 0)

	local ammoPackValue = kit and kit:FindFirstChild("AmmoPack")
	if ammoPackValue and ammoPackValue:IsA("ValueBase") then
		local count = math.max(tonumber(ammoPackValue.Value) or 0, 0)
		setSlot(root.BW_Supplies.BW_AmmoPackSlot, count, count > 0 and "DISP." or "VAZIO", count > 0)
	else
		setSlot(root.BW_Supplies.BW_AmmoPackSlot, nil, "EM BREVE", false)
	end
end

local function connectInventory()
	for _, connection in ipairs(inventoryConnections) do
		connection:Disconnect()
	end
	table.clear(inventoryConnections)

	local character = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	local acsClient = character and character:FindFirstChild("ACS_Client")
	local kit = acsClient and acsClient:FindFirstChild("Kit")

	if kit then
		for _, valueName in ipairs(medicalNames) do
			local value = kit:FindFirstChild(valueName)
			if value and value:IsA("ValueBase") then
				table.insert(inventoryConnections, value.Changed:Connect(refreshSupplies))
			end
		end
		local ammoPack = kit:FindFirstChild("AmmoPack")
		if ammoPack and ammoPack:IsA("ValueBase") then
			table.insert(inventoryConnections, ammoPack.Changed:Connect(refreshSupplies))
		end
	end
	for _, container in ipairs({backpack, character}) do
		if container then
			table.insert(inventoryConnections, container.ChildAdded:Connect(refreshSupplies))
			table.insert(inventoryConnections, container.ChildRemoved:Connect(refreshSupplies))
		end
	end
	refreshSupplies()
end

for _, attributeName in ipairs(attributeNames) do
	root:GetAttributeChangedSignal(attributeName):Connect(queueRefresh)
end
root:GetPropertyChangedSignal("Visible"):Connect(queueRefresh)

local function connectCamera()
	if cameraConnection then
		cameraConnection:Disconnect()
	end
	local currentCamera = Workspace.CurrentCamera
	if currentCamera then
		cameraConnection = currentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsive)
	end
	updateResponsive()
end

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(connectCamera)
UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(updateResponsive)
player.CharacterAdded:Connect(function()
	task.defer(connectInventory)
end)

connectCamera()
connectInventory()
queueRefresh()
