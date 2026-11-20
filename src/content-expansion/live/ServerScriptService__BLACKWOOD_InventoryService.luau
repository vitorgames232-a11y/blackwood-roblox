local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local WeaponCatalog = require(ReplicatedStorage:WaitForChild("BLACKWOOD_WeaponCatalog"))
local weaponTemplates = ServerStorage:WaitForChild("WeaponTemplates")

local InventoryService = {}
local states = setmetatable({}, {__mode = "k"})

local HOLSTER_TIME = 0.14
local SWITCH_LOCK_TIME = 0.62
local MIN_SWITCH_INTERVAL = 0.18
local DEFAULT_SECONDARY = "USP"
local DEFAULT_MELEE = "Knife"

local remotes = ReplicatedStorage:FindFirstChild("CreatureGameRemotes") or Instance.new("Folder")
remotes.Name = "CreatureGameRemotes"
remotes.Parent = ReplicatedStorage

local equipSlotRemote = remotes:FindFirstChild("EquipWeaponSlot") or Instance.new("RemoteEvent")
equipSlotRemote.Name = "EquipWeaponSlot"
equipSlotRemote.Parent = remotes

local function weaponData(weaponId)
	return WeaponCatalog.Weapons[weaponId]
end

local function slotForWeapon(weaponId)
	if weaponId == DEFAULT_MELEE then
		return 3
	end
	local data = weaponData(weaponId)
	if data and tonumber(data.slot) then
		return math.clamp(math.floor(data.slot), 1, 3)
	end
	if weaponId == DEFAULT_SECONDARY then
		return 2
	end
	return 1
end

local function isManagedWeapon(tool)
	if not (tool and tool:IsA("Tool")) then
		return false
	end
	if tool:GetAttribute("BW_InventoryManaged") == true then
		return true
	end
	local id = tostring(tool:GetAttribute("WeaponId") or tool.Name)
	return id == DEFAULT_MELEE or weaponData(id) ~= nil
end

local function eachPlayerContainer(player, callback)
	for _, container in ipairs({player.Character, player:FindFirstChildOfClass("Backpack")}) do
		if container then
			callback(container)
		end
	end
end

local function clearManagedTools(player)
	eachPlayerContainer(player, function(container)
		for _, item in ipairs(container:GetChildren()) do
			if isManagedWeapon(item) then
				item:Destroy()
			end
		end
	end)
end

local function getState(player)
	return states[player]
end

local function syncAttributes(player, state)
	for slot = 1, 3 do
		local entry = state and state.slots[slot]
		player:SetAttribute("BW_Slot" .. slot, entry and entry.weaponId or "")
	end
	player:SetAttribute("BW_EquippedSlot", state and state.equippedSlot or 0)
	local equipped = state and state.slots[state.equippedSlot]
	player:SetAttribute("BW_EquippedWeapon", equipped and equipped.weaponId or "")
	player:SetAttribute("BW_WeaponInventoryReady", state ~= nil)
end

local function configureTool(player, tool, weaponId, slot, token)
	local data = weaponData(weaponId)
	tool.CanBeDropped = false
	tool:SetAttribute("WeaponId", weaponId)
	tool:SetAttribute("DisplayName", data and (data.display or data.title) or weaponId)
	tool:SetAttribute("BW_Slot", slot)
	tool:SetAttribute("BW_InventoryManaged", true)
	tool:SetAttribute("BW_LoadoutToken", token)
	if data then
		tool:SetAttribute("MagSize", data.mag)
		tool:SetAttribute("BW_BaseMagazine", data.mag)
		tool:SetAttribute("ReloadTime", data.reloadTime)
		tool:SetAttribute("FireInterval", data.interval)
	end
end

local function cloneWeapon(player, weaponId, slot, token)
	local template = weaponTemplates:FindFirstChild(weaponId)
	if not (template and template:IsA("Tool")) then
		warn("[BLACKWOOD Inventory] Template ausente:", weaponId)
		return nil
	end
	local tool = template:Clone()
	configureTool(player, tool, weaponId, slot, token)
	tool.Parent = player:WaitForChild("Backpack")
	return tool
end

local function findSlotTool(player, state, slot)
	local entry = state and state.slots[slot]
	if not entry then
		return nil
	end
	local expectedToken = state.token
	local found
	eachPlayerContainer(player, function(container)
		if found then
			return
		end
		for _, item in ipairs(container:GetChildren()) do
			if item:IsA("Tool")
				and item:GetAttribute("BW_InventoryManaged") == true
				and item:GetAttribute("BW_LoadoutToken") == expectedToken
				and item:GetAttribute("BW_Slot") == slot then
				found = item
				break
			end
		end
	end)
	entry.tool = found
	return found
end

local function rebuildMissingSlot(player, state, slot)
	local entry = state and state.slots[slot]
	if not entry then
		return nil
	end
	local existing = findSlotTool(player, state, slot)
	if existing then
		return existing
	end
	entry.tool = cloneWeapon(player, entry.weaponId, slot, state.token)
	return entry.tool
end

local function setSwitching(player, enabled)
	player:SetAttribute("BW_WeaponSwitching", enabled == true)
end

function InventoryService.RegisterPlayer(player)
	setSwitching(player, false)
	player:SetAttribute("BW_WeaponInventoryReady", false)
	player:SetAttribute("BW_EquippedSlot", 0)
	player:SetAttribute("BW_EquippedWeapon", "")
	for slot = 1, 3 do
		player:SetAttribute("BW_Slot" .. slot, "")
	end
end

function InventoryService.InitializeLoadout(player, requestedPrimary)
	if not (player and player:IsA("Player") and player.Parent) then
		return false, "INVALID_PLAYER"
	end

	local primary = weaponData(requestedPrimary) and requestedPrimary or WeaponCatalog.Default
	if not WeaponCatalog.CanSelect(player,primary) or slotForWeapon(primary) ~= 1 then
		primary = WeaponCatalog.Default
	end

	local secondary=player:GetAttribute("BW_MenuSlot2") or DEFAULT_SECONDARY
 local melee=player:GetAttribute("BW_MenuSlot3") or DEFAULT_MELEE
 if not WeaponCatalog.CanSelect(player,secondary) or slotForWeapon(secondary)~=2 then secondary=DEFAULT_SECONDARY end
 if not WeaponCatalog.CanSelect(player,melee) or slotForWeapon(melee)~=3 then melee=DEFAULT_MELEE end
 clearManagedTools(player)
 local token = HttpService:GenerateGUID(false)
	local state = {
		token = token,
		slots = {
			[1] = {weaponId = primary},
			[2] = {weaponId = secondary},
			[3] = {weaponId = melee},
		},
		equippedSlot = 0,
		nextSwitchAt = 0,
		switchSerial = 0,
	}
	states[player] = state

	for slot = 1, 3 do
		local entry = state.slots[slot]
		entry.tool = cloneWeapon(player, entry.weaponId, slot, token)
		if not entry.tool then
			states[player] = nil
			clearManagedTools(player)
			syncAttributes(player, nil)
			return false, "MISSING_TEMPLATE_" .. entry.weaponId
		end
	end

	player:SetAttribute("SelectedWeapon", primary)
	syncAttributes(player, state)
	return InventoryService.EquipSlot(player, 1, true)
end

function InventoryService.EquipSlot(player, requestedSlot, force)
	local state = getState(player)
	local slot = math.floor(tonumber(requestedSlot) or 0)
	if not state or slot < 1 or slot > 3 or not state.slots[slot] then
		return false, "INVALID_SLOT"
	end
	if player:GetAttribute("InArena") ~= true or player:GetAttribute("Downed") == true then
		return false, "NOT_COMBAT_READY"
	end
	if player:GetAttribute("HobgoblinShopOpen") == true and not force then
		return false, "SHOP_OPEN"
	end

	local now = os.clock()
	if not force and (player:GetAttribute("BW_WeaponSwitching") == true or now < state.nextSwitchAt) then
		return false, "SWITCH_LOCKED"
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false, "NO_HUMANOID"
	end

	local tool = rebuildMissingSlot(player, state, slot)
	if not tool then
		return false, "MISSING_TOOL"
	end
	if tool.Parent == character and state.equippedSlot == slot then
		syncAttributes(player, state)
		return true, "ALREADY_EQUIPPED"
	end

	state.switchSerial += 1
	local serial = state.switchSerial
	state.nextSwitchAt = now + MIN_SWITCH_INTERVAL
	setSwitching(player, true)

	-- Mantém o Tool atual no personagem durante o curto movimento local de guardar.
	-- A autoridade continua bloqueada por BW_WeaponSwitching desde o primeiro frame.
	task.delay(HOLSTER_TIME, function()
		if states[player] ~= state or state.switchSerial ~= serial or not player.Parent then
			return
		end
		local currentCharacter = player.Character
		local currentHumanoid = currentCharacter and currentCharacter:FindFirstChildOfClass("Humanoid")
		if not currentHumanoid or currentHumanoid.Health <= 0 or player:GetAttribute("InArena") ~= true then
			setSwitching(player, false)
			return
		end
		currentHumanoid:UnequipTools()
		local currentTool = rebuildMissingSlot(player, state, slot)
		if not currentTool then
			setSwitching(player, false)
			return
		end
		currentHumanoid:EquipTool(currentTool)
		state.equippedSlot = slot
		syncAttributes(player, state)
	end)

	task.delay(SWITCH_LOCK_TIME, function()
		if states[player] == state and state.switchSerial == serial and player.Parent then
			setSwitching(player, false)
		end
	end)

	return true, "SWITCHING"
end

function InventoryService.Cycle(player, direction)
	local state = getState(player)
	if not state then
		return false, "NO_LOADOUT"
	end
	local step = (tonumber(direction) or 1) >= 0 and 1 or -1
	local start = state.equippedSlot >= 1 and state.equippedSlot or 1
	for offset = 1, 3 do
		local slot = ((start - 1 + step * offset) % 3) + 1
		if state.slots[slot] then
			return InventoryService.EquipSlot(player, slot, false)
		end
	end
	return false, "NO_SLOT"
end

function InventoryService.ReplaceWeapon(player, weaponId, keepAmmo)
	if not weaponData(weaponId) then
		return false, "UNKNOWN_WEAPON"
	end
	local state = getState(player)
	if not state then
		return InventoryService.InitializeLoadout(player, weaponId)
	end

	local slot = slotForWeapon(weaponId)
	local previous = state.slots[slot]
	if previous and previous.weaponId == weaponId then
		local existing = rebuildMissingSlot(player, state, slot)
		if existing then
			return true, slot
		end
	end

	if previous then
		local previousTool = findSlotTool(player, state, slot)
		if previousTool then
			previousTool:Destroy()
		end
	end

	state.slots[slot] = {weaponId = weaponId}
	state.slots[slot].tool = cloneWeapon(player, weaponId, slot, state.token)
	if not state.slots[slot].tool then
		state.slots[slot] = previous
		if previous then
			previous.tool = cloneWeapon(player, previous.weaponId, slot, state.token)
		end
		syncAttributes(player, state)
		return false, "MISSING_TEMPLATE"
	end

	if slot == 1 then
		player:SetAttribute("SelectedWeapon", weaponId)
	end
	syncAttributes(player, state)
	if state.equippedSlot == slot or state.equippedSlot == 0 then
		InventoryService.EquipSlot(player, slot, true)
	end
	return true, slot
end

function InventoryService.RestoreLoadout(player)
	local state = getState(player)
	if not state then
		return InventoryService.InitializeLoadout(player, player:GetAttribute("SelectedWeapon"))
	end
	for slot = 1, 3 do
		if state.slots[slot] and not rebuildMissingSlot(player, state, slot) then
			return false, "RESTORE_FAILED_" .. slot
		end
	end
	syncAttributes(player, state)
	local slot = state.equippedSlot >= 1 and state.equippedSlot or 1
	return InventoryService.EquipSlot(player, slot, true)
end

function InventoryService.ClearTools(player, clearState)
	local state = getState(player)
	if state then
		state.switchSerial += 1
	end
	clearManagedTools(player)
	setSwitching(player, false)
	if clearState then
		states[player] = nil
		syncAttributes(player, nil)
	elseif state then
		state.equippedSlot = 0
		syncAttributes(player, state)
	end
end

function InventoryService.GetEquippedWeaponId(player)
	local state = getState(player)
	local entry = state and state.slots[state.equippedSlot]
	return entry and entry.weaponId or nil
end

local started = false

function InventoryService.Start()
	if started then
		return
	end
	started = true
	equipSlotRemote.OnServerEvent:Connect(function(player, action, value)
		if action == "Equip" then
			InventoryService.EquipSlot(player, value, false)
		elseif action == "Cycle" then
			InventoryService.Cycle(player, value)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
end

return InventoryService

