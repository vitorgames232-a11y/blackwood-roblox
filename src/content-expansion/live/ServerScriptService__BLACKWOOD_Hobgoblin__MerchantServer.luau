--!strict
-- BLACKWOOD / HobgoblinMerchantServer
-- Servidor autoritativo para sessões, compras, proteção, consumíveis e reputação.
-- Instalar em ServerScriptService. O catálogo deve ser instalado em
-- ReplicatedStorage como BLACKWOOD_HobgoblinCatalog.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Catalog = require(ReplicatedStorage:WaitForChild("BLACKWOOD_HobgoblinCatalog"))

local REMOTE_FOLDER_NAME = "CreatureGameRemotes"
local MODEL_PATH = { "ZombieModeMap", "RuralFarm", "EnvironmentalStorytelling", "HobgoblinWitchery" }
local ITEM_ATTRIBUTES = {
	Medkit = "BW_Medkits",
	AmmoPack = "BW_AmmoPacks",
	VitalityAmulet = "BW_VitalityAmulets",
	HunterElixir = "BW_HunterElixirs",
	RevelationSeal = "BW_RevelationSeals",
	ProtectionTotem = "BW_ProtectionTotems",
	SoulGrenade = "BW_SoulGrenades",
}

local function ensureChild(parent: Instance, className: string, name: string): Instance
	local current = parent:FindFirstChild(name)
	if current and current.ClassName == className then
		return current
	end
	if current then
		current:Destroy()
	end
	local child = Instance.new(className)
	child.Name = name
	child.Parent = parent
	return child
end

local remoteFolder = ensureChild(ReplicatedStorage, "Folder", REMOTE_FOLDER_NAME) :: Folder
local openRemote = ensureChild(remoteFolder, "RemoteEvent", "HobgoblinOpen") :: RemoteEvent
local closeRemote = ensureChild(remoteFolder, "RemoteEvent", "HobgoblinClose") :: RemoteEvent
local actionRemote = ensureChild(remoteFolder, "RemoteEvent", "HobgoblinAction") :: RemoteEvent
local resultRemote = ensureChild(remoteFolder, "RemoteEvent", "HobgoblinResult") :: RemoteEvent
local stateRemote = ensureChild(remoteFolder, "RemoteEvent", "HobgoblinState") :: RemoteEvent
local useItemRemote = ensureChild(remoteFolder, "RemoteEvent", "HobgoblinUseItem") :: RemoteEvent
local fxRemote = ensureChild(remoteFolder, "RemoteEvent", "HobgoblinFX") :: RemoteEvent
local requestOpenRemote = ensureChild(remoteFolder, "RemoteEvent", "HobgoblinRequestOpen") :: RemoteEvent
local getStateRemote = ensureChild(remoteFolder, "RemoteFunction", "HobgoblinGetState") :: RemoteFunction
local hobgoblinFolder = ServerScriptService:WaitForChild("BLACKWOOD_Hobgoblin")
local CombatService = require(hobgoblinFolder:WaitForChild("CombatService"))

local runtimeRelics = workspace:FindFirstChild("BLACKWOOD_RuntimeRelics")
if not runtimeRelics then
	runtimeRelics = Instance.new("Folder")
	runtimeRelics.Name = "BLACKWOOD_RuntimeRelics"
	runtimeRelics.Parent = workspace
end

local sanitizedCatalog = Catalog.GetSanitizedCatalog()
local states = {}
local liveConfigCache = {}
local merchantModel: Model? = nil
local merchantRoot: BasePart? = nil
local prompt: ProximityPrompt? = nil

local function finiteNumber(value): boolean
	return typeof(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function clampNumber(value, low, high, fallback)
	if not finiteNumber(value) then
		return fallback
	end
	return math.clamp(value, low, high)
end

local function now(): number
	return os.clock()
end

local function serverTime(): number
	return workspace:GetServerTimeNow()
end

local function readLiveNumber(key: string, fallback: number, low: number, high: number): number
	if game:GetAttribute("BLACKWOOD_UseLiveConfig") ~= true then
		return fallback
	end
	local cached = liveConfigCache[key]
	local clock = now()
	if cached and clock - cached.readAt < 60 then
		return cached.value
	end

	local value = fallback
	local ok, configured = pcall(function()
		local service = game:GetService("ConfigService")
		local config
		if service.GetConfigAsync then
			config = service:GetConfigAsync("BLACKWOOD_HOBGOBLIN")
		elseif service.GetConfig then
			config = service:GetConfig("BLACKWOOD_HOBGOBLIN")
		end
		if config and config.GetValue then
			return config:GetValue(key)
		end
		return nil
	end)
	if ok and finiteNumber(configured) then
		value = math.clamp(configured, low, high)
	end
	liveConfigCache[key] = { value = value, readAt = clock }
	return value
end

local function configNumber(key: string): number
	if key == "SanctuarySeconds" then
		return readLiveNumber("BW_Hobgoblin_SanctuarySeconds", Catalog.Config.SanctuarySeconds, 5, 60)
	elseif key == "SanctuaryCooldown" then
		return readLiveNumber("BW_Hobgoblin_SanctuaryCooldown", Catalog.Config.SanctuaryCooldown, 10, 300)
	elseif key == "PriceMultiplier" then
		return readLiveNumber("BW_Hobgoblin_PriceMultiplier", 1, 0.25, 4)
	elseif key == "ReputationMultiplier" then
		return readLiveNumber("BW_Hobgoblin_ReputationMultiplier", 1, 0, 5)
	end
	error("Configuração desconhecida: " .. key)
end

local function findByPath(root: Instance, path): Instance?
	local current: Instance? = root
	for _, name in ipairs(path) do
		current = current and current:FindFirstChild(name) or nil
		if not current then
			return nil
		end
	end
	return current
end

local function locateMerchant(): (Model?, BasePart?)
	local found = findByPath(workspace, MODEL_PATH)
	if not found then
		found = workspace:FindFirstChild("HobgoblinWitchery", true)
	end
	if not found or not found:IsA("Model") then
		return nil, nil
	end
	local root = found.PrimaryPart
		or found:FindFirstChild("HumanoidRootPart", true)
		or found:FindFirstChildWhichIsA("BasePart", true)
	if root and root:IsA("BasePart") then
		return found, root
	end
	return found, nil
end

local function characterParts(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		root = character.PrimaryPart
	end
	return character, humanoid, root :: BasePart?
end

local function isAlive(player: Player): boolean
	local _, humanoid, root = characterParts(player)
	return humanoid ~= nil and root ~= nil and humanoid.Health > 0
end

local function isInRun(player: Player): boolean
	return player:GetAttribute("InArena") == true or player:GetAttribute("WasInRun") == true
end

local function isDowned(player: Player): boolean
	return player:GetAttribute("Downed") == true
end

local function getCreditsValue(player: Player): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	local points = leaderstats and leaderstats:FindFirstChild("Pontos")
	if points and points:IsA("IntValue") then
		return points
	end
	return nil
end

local function getReputationHalfUnits(player: Player): number
	local profile = player:FindFirstChild("HobgoblinProfile")
	local value = profile and profile:FindFirstChild("ReputationHalfUnits")
	if value and value:IsA("IntValue") then
		return math.max(0, value.Value)
	end
	local attribute = player:GetAttribute("HobgoblinReputationHalfUnits")
	return finiteNumber(attribute) and math.max(0, math.floor(attribute)) or 0
end

local function defaultState(player: Player)
	local selected = player:GetAttribute("SelectedWeapon")
	local ownedWeapons = {}
	if typeof(selected) == "string" and Catalog.IsKnownWeapon(selected) then
		ownedWeapons[selected] = true
	end
	return {
		ownedWeapons = ownedWeapons,
		selectedWeapon = typeof(selected) == "string" and selected or nil,
		upgrades = {},
		enchantments = {},
		items = {},
		itemCooldowns = {},
		enchantCounters = {},
		session = nil,
		protection = {
			active = false,
			expiresAt = 0,
			cooldownUntil = 0,
			wasInside = false,
			healthFloor = nil,
		},
		useRequests = {},
		useRequestOrder = {},
		useWindowStart = 0,
		useWindowCount = 0,
		lastWasInRun = player:GetAttribute("WasInRun") == true,
	}
end

local function getPlayerState(player: Player)
	local state = states[player]
	if not state then
		state = defaultState(player)
		states[player] = state
	end
	return state
end

local function copyDictionary(source)
	local result = {}
	for key, value in pairs(source) do
		if typeof(value) == "table" then
			result[key] = copyDictionary(value)
		else
			result[key] = value
		end
	end
	return result
end

local function syncItemAttributes(player: Player, state)
	for itemKey, attributeName in pairs(ITEM_ATTRIBUTES) do
		player:SetAttribute(attributeName, math.max(0, state.items[itemKey] or 0))
	end
end

local function syncWeaponAttributes(player: Player, state)
	for weaponId in pairs(Catalog.Weapons) do
		local upgrades = state.upgrades[weaponId]
		local damageTier = upgrades and upgrades.Damage or 0
		local magazineTier = upgrades and upgrades.Magazine or 0
		local recoilTier = upgrades and upgrades.Recoil or 0
		local reloadTier = upgrades and upgrades.Reload or 0
		player:SetAttribute("BW_Damage_" .. weaponId, damageTier)
		player:SetAttribute("BW_Magazine_" .. weaponId, magazineTier)
		player:SetAttribute("BW_Recoil_" .. weaponId, recoilTier)
		player:SetAttribute("BW_Reload_" .. weaponId, reloadTier)
		player:SetAttribute("BW_Enchant_" .. weaponId, state.enchantments[weaponId] or "")
	end
end

local function makeSnapshot(player: Player, state)
	local credits = getCreditsValue(player)
	local reputationHalfUnits = getReputationHalfUnits(player)
	local level, currentRequirement, nextRequirement = Catalog.GetReputationLevel(reputationHalfUnits)
	local protection = state.protection
	return {
		serverTime = serverTime(),
		sessionToken = state.session and state.session.open and state.session.token or nil,
		sessionVersion = Catalog.Version,
		currencyName = Catalog.CurrencyName,
		credits = credits and credits.Value or 0,
		reputationHalfUnits = reputationHalfUnits,
		reputation = reputationHalfUnits / 2,
		reputationLevel = level,
		reputationCurrentRequirement = currentRequirement,
		reputationNextRequirement = nextRequirement,
		ownedWeapons = copyDictionary(state.ownedWeapons),
		selectedWeapon = state.selectedWeapon or player:GetAttribute("SelectedWeapon"),
		upgrades = copyDictionary(state.upgrades),
		enchantments = copyDictionary(state.enchantments),
		items = copyDictionary(state.items),
		quickItem = state.quickItem,
		itemCooldowns = copyDictionary(state.itemCooldowns),
		protection = {
			active = protection.active,
			expiresAt = protection.expiresAt,
			cooldownUntil = protection.cooldownUntil,
			remaining = math.max(0, protection.expiresAt - serverTime()),
		},
	}
end

local function sendState(player: Player, state)
	if state.session and state.session.open then
		stateRemote:FireClient(player, makeSnapshot(player, state))
	end
end

local function closeSession(player: Player, state, reason: string)
	local session = state.session
	if not session or not session.open then
		return
	end
	session.open = false
	session.token = ""
	player:SetAttribute("HobgoblinShopOpen", false)
	local closeMessages = {
		TEMPO_DO_CELEIRO_ENCERRADO = "SEU TEMPO NO CELEIRO ACABOU",
		SAIU_DO_CELEIRO = "VOCÊ SAIU DA ÁREA DE NEGOCIAÇÃO",
		JOGADOR_DERRUBADO = "A NEGOCIAÇÃO FOI INTERROMPIDA",
		JOGADOR_MORTO = "A NEGOCIAÇÃO FOI INTERROMPIDA",
		MUITO_DISTANTE = "VOCÊ SE AFASTOU DO HOBGOBLIN",
	}
	closeRemote:FireClient(player, { reason = reason, message = closeMessages[reason], serverTime = serverTime() })
end

local function merchantDistance(player: Player): number
	if not merchantRoot then
		return math.huge
	end
	local _, _, root = characterParts(player)
	if not root then
		return math.huge
	end
	return (root.Position - merchantRoot.Position).Magnitude
end

local function insideSanctuary(player: Player): boolean
	return merchantDistance(player) <= Catalog.Config.SanctuaryRadius
end

local function canTrade(player: Player, state, requireSession: boolean): (boolean, string)
	if not isAlive(player) then
		return false, "JOGADOR_INDISPONIVEL"
	end
	if isDowned(player) then
		return false, "JOGADOR_DERRUBADO"
	end
	if not isInRun(player) then
		return false, "FORA_DA_PARTIDA"
	end
	if not merchantRoot or merchantRoot.Parent == nil then
		return false, "COMERCIANTE_INDISPONIVEL"
	end
	if merchantDistance(player) > Catalog.Config.SessionDistance then
		return false, "MUITO_DISTANTE"
	end
	if not state.protection.active or state.protection.expiresAt <= serverTime() then
		return false, "SEM_PROTECAO_DO_CELEIRO"
	end
	if requireSession and (not state.session or not state.session.open) then
		return false, "SESSAO_ENCERRADA"
	end
	return true, "OK"
end

local function setProtectionAttributes(player: Player, state)
	local protection = state.protection
	player:SetAttribute("BarnProtected", protection.active)
	player:SetAttribute("BarnProtectionEndsAt", protection.expiresAt)
	player:SetAttribute("BarnProtectionCooldownUntil", protection.cooldownUntil)
end

local function safeExitPlayer(player: Player)
	local character, humanoid, root = characterParts(player)
	if not character or not humanoid or not root or humanoid.Health <= 0 then
		return
	end

	local desired = Catalog.Config.SafeExitPosition
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { character, merchantModel, runtimeRelics }
	local hit = workspace:Raycast(desired + Vector3.new(0, 30, 0), Vector3.new(0, -100, 0), rayParams)
	if hit then
		desired = hit.Position + Vector3.new(0, 3.5, 0)
	end
	character:PivotTo(CFrame.lookAt(desired, Vector3.new(merchantRoot and merchantRoot.Position.X or desired.X, desired.Y, merchantRoot and merchantRoot.Position.Z or desired.Z - 1)))
end

local function endProtection(player: Player, state, reason: string, eject: boolean)
	local protection = state.protection
	if not protection.active then
		return
	end
	protection.active = false
	protection.expiresAt = 0
	protection.healthFloor = nil
	if protection.forceField then
		protection.forceField:Destroy()
		protection.forceField = nil
	end
	protection.cooldownUntil = serverTime() + configNumber("SanctuaryCooldown")
	setProtectionAttributes(player, state)
	closeSession(player, state, reason)
	if eject then
		safeExitPlayer(player)
	end
end

local function startProtection(player: Player, state): boolean
	local clock = serverTime()
	if state.protection.active or clock < state.protection.cooldownUntil then
		return state.protection.active
	end
	if not isAlive(player) or isDowned(player) or not isInRun(player) then
		return false
	end
	local character, humanoid = characterParts(player)
	state.protection.active = true
	state.protection.expiresAt = clock + configNumber("SanctuarySeconds")
	state.protection.healthFloor = humanoid and humanoid.Health or nil
	if character then
		local old = character:FindFirstChild("BLACKWOOD_BarnProtection")
		if old then old:Destroy() end
		local forceField = Instance.new("ForceField")
		forceField.Name = "BLACKWOOD_BarnProtection"
		forceField.Visible = false
		forceField.Parent = character
		state.protection.forceField = forceField
	end
	setProtectionAttributes(player, state)
	return true
end

local function openSession(player: Player)
	local state = getPlayerState(player)
	if insideSanctuary(player) and not state.protection.active then
		startProtection(player, state)
	end
	local allowed, code = canTrade(player, state, false)
	if not allowed then
		resultRemote:FireClient(player, { ok = false, code = code, message = "NÃO É POSSÍVEL NEGOCIAR AGORA" })
		return
	end
	if merchantDistance(player) > Catalog.Config.InteractionDistance + 1.5 then
		resultRemote:FireClient(player, { ok = false, code = "MUITO_DISTANTE", message = "APROXIME-SE DO HOBGOBLIN" })
		return
	end

	if state.session and state.session.open then
		local snapshot = makeSnapshot(player, state)
		snapshot.catalog = sanitizedCatalog
		openRemote:FireClient(player, snapshot)
		return
	end
	local session = {
		open = true,
		token = HttpService:GenerateGUID(false),
		openedAt = now(),
		processing = false,
		requestCache = {},
		requestOrder = {},
		windowStart = now(),
		windowCount = 0,
	}
	state.session = session
	player:SetAttribute("HobgoblinShopOpen", true)
	local snapshot = makeSnapshot(player, state)
	snapshot.catalog = sanitizedCatalog
	snapshot.sessionToken = session.token
	snapshot.sessionVersion = Catalog.Version
	openRemote:FireClient(player, snapshot)
end

local function rememberResponse(session, requestId: string, response)
	session.requestCache[requestId] = response
	table.insert(session.requestOrder, requestId)
	while #session.requestOrder > Catalog.Config.RequestCacheSize do
		local oldest = table.remove(session.requestOrder, 1)
		session.requestCache[oldest] = nil
	end
end

local function validRequestId(requestId): boolean
	return typeof(requestId) == "string" and #requestId >= 8 and #requestId <= 80 and requestId:match("^[%w%-%_]+$") ~= nil
end

local function checkRateLimit(container): boolean
	local clock = now()
	if clock - container.windowStart >= Catalog.Config.RequestWindowSeconds then
		container.windowStart = clock
		container.windowCount = 0
	end
	container.windowCount += 1
	return container.windowCount <= Catalog.Config.MaxRequestsPerWindow
end

local function economyBus(): BindableEvent?
	local bus = ServerStorage:FindFirstChild("ZombieEconomyBus")
	return bus and bus:IsA("BindableEvent") and bus or nil
end

local function deliverWeapon(player: Player, weaponId: string, keepReserve: boolean): boolean
	local delivery = ServerStorage:FindFirstChild("BLACKWOOD_WeaponDelivery")
	if delivery and delivery:IsA("BindableFunction") then
		local ok, delivered = pcall(function()
			return delivery:Invoke("GiveWeapon", player, weaponId, keepReserve)
		end)
		return ok and delivered == true
	end
	return false
end

local function weaponTemplateExists(weaponId: string): boolean
	local templates = ServerStorage:FindFirstChild("WeaponTemplates")
	return templates ~= nil and templates:FindFirstChild(weaponId) ~= nil
end

local function selectedOwnedWeapon(player: Player, state, requested): (string?, string?)
	local weaponId = typeof(requested) == "string" and requested or state.selectedWeapon or player:GetAttribute("SelectedWeapon")
	if typeof(weaponId) ~= "string" or not Catalog.IsKnownWeapon(weaponId) then
		return nil, "ARMA_INVALIDA"
	end
	if not state.ownedWeapons[weaponId] then
		return nil, "ARMA_NAO_POSSUIDA"
	end
	return weaponId, nil
end

local function productRequirement(player: Player, product): (boolean, string)
	if product.Available ~= true then
		return false, "PRODUTO_INDISPONIVEL"
	end
	local level = Catalog.GetReputationLevel(getReputationHalfUnits(player))
	if level < (product.ReputationLevel or 1) then
		return false, "REPUTACAO_INSUFICIENTE"
	end
	return true, "OK"
end

local function planPurchase(player: Player, state, product, payload)
	local requirementOk, requirementCode = productRequirement(player, product)
	if not requirementOk then
		return nil, requirementCode
	end

	if product.Kind == "Weapon" then
		local weaponId = product.WeaponId
		if typeof(weaponId) ~= "string" or not Catalog.IsKnownWeapon(weaponId) or not weaponTemplateExists(weaponId) then
			return nil, "ARMA_INDISPONIVEL"
		end
		if state.ownedWeapons[weaponId] then
			return nil, "ITEM_JA_POSSUIDO"
		end
		if not ServerStorage:FindFirstChild("BLACKWOOD_WeaponDelivery") then
			return nil, "SISTEMA_DE_ARMAS_INDISPONIVEL"
		end
		return {
			price = Catalog.ResolvePrice(product, nil, configNumber("PriceMultiplier")),
			apply = function()
				if not deliverWeapon(player, weaponId, false) then
					error("A arma não pôde ser entregue")
				end
				state.ownedWeapons[weaponId] = true
				state.selectedWeapon = weaponId
				if Catalog.Weapons[weaponId].Slot=="Primary" then player:SetAttribute("SelectedWeapon", weaponId) end
				return { weaponId = weaponId, equipped = true }
			end,
			rollback = function()
				state.ownedWeapons[weaponId] = nil
			end,
		}, nil
	elseif product.Kind == "Upgrade" then
		local weaponId, weaponError = selectedOwnedWeapon(player, state, payload.weaponId)
		if not weaponId then
			return nil, weaponError
		end
		if not Catalog.IsCompatible(product, weaponId) then
			return nil, "ARMA_INCOMPATIVEL"
		end
		local weaponUpgrades = state.upgrades[weaponId] or {}
		local current = weaponUpgrades[product.Upgrade] or 0
		if current >= (product.MaxLevel or 0) then
			return nil, "NIVEL_MAXIMO"
		end
		local priceMultiplier = configNumber("PriceMultiplier") * Catalog.GetUpgradePriceCoefficient(weaponId)
		local price = Catalog.ResolvePrice(product, current, priceMultiplier)
		if not price then
			return nil, "PRECO_INDISPONIVEL"
		end
		return {
			price = price,
			apply = function()
				weaponUpgrades[product.Upgrade] = current + 1
				state.upgrades[weaponId] = weaponUpgrades
				syncWeaponAttributes(player, state)
				return { weaponId = weaponId, upgrade = product.Upgrade, oldLevel = current, newLevel = current + 1 }
			end,
			rollback = function()
				weaponUpgrades[product.Upgrade] = current
				syncWeaponAttributes(player, state)
			end,
		}, nil
	elseif product.Kind == "Enchantment" then
		local weaponId, weaponError = selectedOwnedWeapon(player, state, payload.weaponId)
		if not weaponId then
			return nil, weaponError
		end
		if not Catalog.IsCompatible(product, weaponId) then
			return nil, "ARMA_INCOMPATIVEL"
		end
		local previous = state.enchantments[weaponId]
		if previous == product.Enchantment then
			return nil, "ITEM_JA_EQUIPADO"
		end
		return {
			price = Catalog.ResolvePrice(product, nil, configNumber("PriceMultiplier")),
			apply = function()
				state.enchantments[weaponId] = product.Enchantment
				syncWeaponAttributes(player, state)
				return { weaponId = weaponId, enchantment = product.Enchantment, replaced = previous }
			end,
			rollback = function()
				state.enchantments[weaponId] = previous
				syncWeaponAttributes(player, state)
			end,
		}, nil
	elseif product.Kind == "Consumable" then
		local itemKey = product.ItemKey
		if typeof(itemKey) ~= "string" or not ITEM_ATTRIBUTES[itemKey] then
			return nil, "ITEM_INDISPONIVEL"
		end
		local current = state.items[itemKey] or 0
		if current >= (product.MaxOwned or 1) then
			return nil, "LIMITE_ATINGIDO"
		end
		return {
			price = Catalog.ResolvePrice(product, nil, configNumber("PriceMultiplier")),
			apply = function()
				state.items[itemKey] = current + 1
				if itemKey ~= "Medkit" and itemKey ~= "AmmoPack" then
					state.quickItem = itemKey
				end
				syncItemAttributes(player, state)
				return { itemKey = itemKey, oldCount = current, newCount = current + 1 }
			end,
			rollback = function()
				state.items[itemKey] = current
				syncItemAttributes(player, state)
			end,
		}, nil
	end
	return nil, "TIPO_DE_PRODUTO_INVALIDO"
end

local RESULT_MESSAGES = {
	OK = "COMPRA REALIZADA",
	ARMA_EQUIPADA = "ARMA EQUIPADA",
	SALDO_INSUFICIENTE = "CRÉDITOS INSUFICIENTES",
	REPUTACAO_INSUFICIENTE = "REPUTAÇÃO INSUFICIENTE",
	ITEM_JA_POSSUIDO = "ITEM JÁ POSSUÍDO",
	ITEM_JA_EQUIPADO = "ITEM JÁ EQUIPADO",
	LIMITE_ATINGIDO = "LIMITE DE ITENS ATINGIDO",
	NIVEL_MAXIMO = "NÍVEL MÁXIMO ATINGIDO",
	ARMA_INCOMPATIVEL = "ARMA INCOMPATÍVEL",
	PRODUTO_INDISPONIVEL = "PRODUTO INDISPONÍVEL",
	SESSAO_INVALIDA = "SESSÃO INVÁLIDA",
	SESSAO_ENCERRADA = "SESSÃO ENCERRADA",
	MUITO_DISTANTE = "AFASTE-SE NÃO; APROXIME-SE DO HOBGOBLIN",
	LIMITE_DE_SOLICITACOES = "AGUARDE UM INSTANTE",
	FALHA_NA_ENTREGA = "FALHA NA ENTREGA; NENHUM CRÉDITO FOI PERDIDO",
	ITEM_USADO = "ITEM UTILIZADO",
	ITEM_ESGOTADO = "ITEM ESGOTADO",
	ITEM_EM_RECARGA = "ITEM EM RECARGA",
	VIDA_CHEIA = "SUA VIDA JÁ ESTÁ COMPLETA",
	POSICAO_INVALIDA = "POSIÇÃO INVÁLIDA",
}

local function response(ok: boolean, code: string, requestId: string?, state, details)
	return {
		ok = ok,
		code = code,
		message = RESULT_MESSAGES[code] or (ok and "OPERAÇÃO CONCLUÍDA" or "NÃO É POSSÍVEL NEGOCIAR AGORA"),
		requestId = requestId,
		state = state,
		snapshot = state,
		details = details,
	}
end

local function processPurchase(player: Player, state, payload)
	local productId = payload.productId
	if typeof(productId) ~= "string" or #productId > 80 then
		return false, "PRODUTO_INVALIDO", nil
	end
	local product = Catalog.GetProduct(productId)
	if not product then
		return false, "PRODUTO_INVALIDO", nil
	end
	local plan, planError = planPurchase(player, state, product, payload)
	if not plan then
		return false, planError, nil
	end
	local points = getCreditsValue(player)
	if not points then
		return false, "ECONOMIA_INDISPONIVEL", nil
	end
	local price = plan.price
	if not finiteNumber(price) or price < 0 then
		return false, "PRECO_INDISPONIVEL", nil
	end
	price = math.floor(price)
	if points.Value < price then
		return false, "SALDO_INSUFICIENTE", { price = price, balance = points.Value }
	end

	points.Value -= price
	local applied, details = pcall(plan.apply)
	if not applied then
		points.Value += price
		pcall(plan.rollback)
		warn("[BLACKWOOD Hobgoblin] entrega revertida:", details)
		return false, "FALHA_NA_ENTREGA", { price = price }
	end
	return true, "OK", { price = price, balance = points.Value, delivery = details, productId = productId }
end

local function processEquip(player: Player, state, payload)
	local weaponId, weaponError = selectedOwnedWeapon(player, state, payload.weaponId)
	if not weaponId then
		return false, weaponError, nil
	end
	if not weaponTemplateExists(weaponId) or not ServerStorage:FindFirstChild("BLACKWOOD_WeaponDelivery") then
		return false, "ARMA_INDISPONIVEL", nil
	end
	local ok = deliverWeapon(player, weaponId, true)
	if not ok then
		warn("[BLACKWOOD Hobgoblin] falha ao equipar", weaponId)
		return false, "FALHA_NA_ENTREGA", nil
	end
	state.selectedWeapon = weaponId
	if Catalog.Weapons[weaponId].Slot=="Primary" then player:SetAttribute("SelectedWeapon", weaponId) end
	return true, "ARMA_EQUIPADA", { weaponId = weaponId }
end

local function validateSessionRequest(player: Player, state, payload)
	if typeof(payload) ~= "table" then
		return nil, response(false, "SOLICITACAO_INVALIDA", nil, nil, nil)
	end
	local session = state.session
	local requestId = payload.requestId
	local suppliedToken = payload.token or payload.sessionToken
	if not session or not session.open or typeof(suppliedToken) ~= "string" or suppliedToken ~= session.token then
		return nil, response(false, "SESSAO_INVALIDA", validRequestId(requestId) and requestId or nil, nil, nil)
	end
	if not validRequestId(requestId) then
		return nil, response(false, "SOLICITACAO_INVALIDA", nil, nil, nil)
	end
	local cached = session.requestCache[requestId]
	if cached then
		return nil, cached
	end
	local tradeOk, tradeCode = canTrade(player, state, true)
	if not tradeOk then
		return nil, response(false, tradeCode, requestId, nil, nil)
	end
	if not checkRateLimit(session) then
		return nil, response(false, "LIMITE_DE_SOLICITACOES", requestId, nil, nil)
	end
	if session.processing then
		return nil, response(false, "TRANSACAO_EM_ANDAMENTO", requestId, nil, nil)
	end
	return session, nil
end

actionRemote.OnServerEvent:Connect(function(player: Player, payload)
	local state = getPlayerState(player)
	local session, rejected = validateSessionRequest(player, state, payload)
	if rejected then
		resultRemote:FireClient(player, rejected)
		return
	end

	session.processing = true
	local ok, operationOk, code, details = pcall(function()
		local action = string.lower(tostring(payload.action or ""))
		if action == "purchase" then
			return processPurchase(player, state, payload)
		elseif action == "equip" then
			return processEquip(player, state, payload)
		elseif action == "refresh" then
			return true, "OK", nil
		end
		return false, "ACAO_INVALIDA", nil
	end)
	session.processing = false

	if not ok then
		warn("[BLACKWOOD Hobgoblin] erro de transação:", operationOk)
		operationOk, code, details = false, "FALHA_NA_ENTREGA", nil
	end
	local finalResponse = response(operationOk == true, code, payload.requestId, makeSnapshot(player, state), details)
	rememberResponse(session, payload.requestId, finalResponse)
	resultRemote:FireClient(player, finalResponse)
end)

closeRemote.OnServerEvent:Connect(function(player: Player, token)
	local state = getPlayerState(player)
	if typeof(token) == "table" then token = token.token or token.sessionToken end
	if state.session and state.session.open and typeof(token) == "string" and token == state.session.token then
		closeSession(player, state, "FECHADO_PELO_JOGADOR")
	end
end)

requestOpenRemote.OnServerEvent:Connect(function(player: Player)
	openSession(player)
end)

getStateRemote.OnServerInvoke = function(player: Player, token)
	local state = getPlayerState(player)
	if not state.session or not state.session.open or typeof(token) ~= "string" or token ~= state.session.token then
		return { ok = false, code = "SESSAO_INVALIDA" }
	end
	local allowed, code = canTrade(player, state, true)
	if not allowed then
		return { ok = false, code = code }
	end
	return { ok = true, state = makeSnapshot(player, state), catalogVersion = Catalog.Version }
end

local function itemProduct(itemKey: string)
	for _, product in ipairs(Catalog.Products) do
		if product.ItemKey == itemKey and product.Available == true then
			return product
		end
	end
	return nil
end

local function isEnemyModel(model: Model?): boolean
	if not model or model == merchantModel or Players:GetPlayerFromCharacter(model) then
		return false
	end
	if CollectionService:HasTag(model, "Zombie") or CollectionService:HasTag(model, "Creature") then
		return true
	end
	if model:GetAttribute("IsZombie") == true or model:GetAttribute("EnemyType") ~= nil or model:GetAttribute("ZombieType") ~= nil then
		return true
	end
	local parentName = model.Parent and string.lower(model.Parent.Name) or ""
	local name = string.lower(model.Name)
	return string.find(parentName, "zombie") ~= nil
		or string.find(parentName, "inimigo") ~= nil
		or string.find(name, "zumbi") ~= nil
		or string.find(name, "zombie") ~= nil
		or string.find(name, "torcedor") ~= nil
end

local function enemyModelsInRadius(position: Vector3, radius: number, excluded: Model?)
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = excluded and { excluded, merchantModel, runtimeRelics } or { merchantModel, runtimeRelics }
	overlap.MaxParts = 250
	local models = {}
	local result = {}
	for _, part in ipairs(workspace:GetPartBoundsInRadius(position, radius, overlap)) do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and not models[model] and isEnemyModel(model) then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 then
				models[model] = true
				table.insert(result, { model = model, humanoid = humanoid, root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart") })
			end
		end
	end
	return result
end

local function validatedGroundTarget(player: Player, requested, maxDistance: number): Vector3?
	if typeof(requested) ~= "Vector3" then
		return nil
	end
	local character, _, root = characterParts(player)
	if not character or not root then
		return nil
	end
	local delta = requested - root.Position
	if delta.Magnitude > maxDistance then
		requested = root.Position + delta.Unit * maxDistance
	end
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { character, merchantModel, runtimeRelics }
	local lineHit = workspace:Raycast(root.Position + Vector3.new(0, 1.5, 0), requested - root.Position, rayParams)
	if lineHit then
		requested = lineHit.Position - (requested - root.Position).Unit * 1.5
	end
	local groundHit = workspace:Raycast(requested + Vector3.new(0, 15, 0), Vector3.new(0, -45, 0), rayParams)
	return groundHit and groundHit.Position or nil
end

local function createTotem(player: Player, position: Vector3, effect)
	local totem = Instance.new("Part")
	totem.Name = "ProtectionTotem_" .. tostring(player.UserId)
	totem.Shape = Enum.PartType.Cylinder
	totem.Size = Vector3.new(1.8, 1.1, 1.8)
	totem.CFrame = CFrame.new(position + Vector3.new(0, 0.9, 0)) * CFrame.Angles(0, 0, math.rad(90))
	totem.Anchored = true
	totem.CanCollide = false
	totem.CanTouch = false
	totem.CanQuery = false
	totem.CastShadow = false
	totem.Material = Enum.Material.Neon
	totem.Color = Color3.fromRGB(103, 53, 166)
	totem.Transparency = 0.16
	totem.Parent = runtimeRelics
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(127, 79, 196)
	light.Brightness = 1.3
	light.Range = math.min(12, effect.Radius)
	light.Shadows = false
	light.Parent = totem
	Debris:AddItem(totem, effect.Duration + 1)
	fxRemote:FireAllClients("TotemCreated", { part = totem, radius = effect.Radius, duration = effect.Duration })

	task.spawn(function()
		local expires = serverTime() + effect.Duration
		while totem.Parent and serverTime() < expires do
			for _, other in ipairs(Players:GetPlayers()) do
				local _, humanoid, root = characterParts(other)
				if humanoid and root and humanoid.Health > 0 and (root.Position - position).Magnitude <= effect.Radius then
					other:SetAttribute("BW_TotemProtectionUntil", math.max(other:GetAttribute("BW_TotemProtectionUntil") or 0, serverTime() + 0.7))
					other:SetAttribute("BW_TotemDamageReduction", effect.DamageReduction)
				end
			end
			task.wait(0.35)
		end
	end)
end

local function createSoulGrenade(player: Player, targetPosition: Vector3, effect)
	local character, _, root = characterParts(player)
	if not character or not root then
		return false
	end
	local origin = root.Position + root.CFrame.LookVector * 2 + Vector3.new(0, 1.2, 0)
	local orb = Instance.new("Part")
	orb.Name = "SoulGrenade_" .. tostring(player.UserId)
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(0.75, 0.75, 0.75)
	orb.CFrame = CFrame.new(origin)
	orb.Anchored = true
	orb.CanCollide = false
	orb.CanTouch = false
	orb.CanQuery = false
	orb.CastShadow = false
	orb.Material = Enum.Material.Neon
	orb.Color = Color3.fromRGB(110, 38, 185)
	orb.Parent = runtimeRelics
	local light = Instance.new("PointLight")
	light.Color = orb.Color
	light.Brightness = 2
	light.Range = 9
	light.Shadows = false
	light.Parent = orb
	Debris:AddItem(orb, effect.Fuse + 2)
	local midpoint = (origin + targetPosition) / 2 + Vector3.new(0, math.min(10, (targetPosition - origin).Magnitude * 0.20), 0)
	local first = TweenService:Create(orb, TweenInfo.new(effect.Fuse * 0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = midpoint })
	local second = TweenService:Create(orb, TweenInfo.new(effect.Fuse * 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = targetPosition + Vector3.new(0, 0.5, 0) })
	task.spawn(function()
		first:Play()
		first.Completed:Wait()
		if not orb.Parent then return end
		second:Play()
		second.Completed:Wait()
		if not orb.Parent then return end
		local detonation = orb.Position
		fxRemote:FireAllClients("SoulExplosion", { position = detonation, radius = effect.Radius })
		for _, enemy in ipairs(enemyModelsInRadius(detonation, effect.Radius, nil)) do
			CombatService.DamageCreature(player, enemy.model, effect.Damage, "SoulGrenade")
		end
		orb:Destroy()
	end)
	return true
end

local function applyItem(player: Player, state, itemKey: string, requestedPosition)
	local product = itemProduct(itemKey)
	if not product or not product.Effect then
		return false, "ITEM_INDISPONIVEL", nil
	end
	local effect = product.Effect
	local character, humanoid = characterParts(player)
	if not character or not humanoid or humanoid.Health <= 0 then
		return false, "JOGADOR_INDISPONIVEL", nil
	end

	if itemKey == "Medkit" then
		if humanoid.Health >= humanoid.MaxHealth then
			return false, "VIDA_CHEIA", nil
		end
		local before = humanoid.Health
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + effect.Heal)
		return true, "ITEM_USADO", { healed = humanoid.Health - before }
	elseif itemKey == "AmmoPack" then
		local bus = economyBus()
		if not bus then
			return false, "SISTEMA_DE_ARMAS_INDISPONIVEL", nil
		end
		bus:Fire("RefillAmmo", player)
		return true, "ITEM_USADO", { refilled = true }
	elseif itemKey == "VitalityAmulet" then
		local expiresAt = serverTime() + effect.Duration
		player:SetAttribute("BW_AmuletUntil", expiresAt)
		player:SetAttribute("BW_AmuletDamageReduction", effect.DamageReduction)
		return true, "ITEM_USADO", { expiresAt = expiresAt }
	elseif itemKey == "HunterElixir" then
		local expiresAt = serverTime() + effect.Duration
		local originalSpeed = humanoid.WalkSpeed
		local token = HttpService:GenerateGUID(false)
		state.hunterToken = token
		player:SetAttribute("BW_HunterElixirUntil", expiresAt)
		player:SetAttribute("BW_HunterSpeedMultiplier", effect.SpeedMultiplier)
		humanoid.WalkSpeed = math.min(30, math.max(originalSpeed, originalSpeed * effect.SpeedMultiplier))
		task.delay(effect.Duration, function()
			if state.hunterToken == token and player.Parent == Players then
				player:SetAttribute("BW_HunterElixirUntil", nil)
				player:SetAttribute("BW_HunterSpeedMultiplier", nil)
				local _, currentHumanoid = characterParts(player)
				if currentHumanoid and currentHumanoid == humanoid and currentHumanoid.Health > 0 then
					currentHumanoid.WalkSpeed = math.min(currentHumanoid.WalkSpeed, originalSpeed)
				end
			end
		end)
		return true, "ITEM_USADO", { expiresAt = expiresAt }
	elseif itemKey == "RevelationSeal" then
		local _, _, root = characterParts(player)
		if not root then return false, "JOGADOR_INDISPONIVEL", nil end
		local targets = {}
		for _, enemy in ipairs(enemyModelsInRadius(root.Position, effect.Radius, character)) do
			table.insert(targets, enemy.model)
		end
		fxRemote:FireClient(player, "Revelation", { targets = targets, duration = effect.Duration })
		return true, "ITEM_USADO", { revealed = #targets, expiresAt = serverTime() + effect.Duration }
	elseif itemKey == "ProtectionTotem" then
		local target = validatedGroundTarget(player, requestedPosition, 16)
		if not target then
			return false, "POSICAO_INVALIDA", nil
		end
		createTotem(player, target, effect)
		return true, "ITEM_USADO", { position = target, expiresAt = serverTime() + effect.Duration }
	elseif itemKey == "SoulGrenade" then
		local target = validatedGroundTarget(player, requestedPosition, effect.MaxThrowDistance)
		if not target or not createSoulGrenade(player, target, effect) then
			return false, "POSICAO_INVALIDA", nil
		end
		return true, "ITEM_USADO", { position = target }
	end
	return false, "ITEM_INDISPONIVEL", nil
end

local function rememberUseResponse(state, requestId: string, finalResponse)
	state.useRequests[requestId] = finalResponse
	table.insert(state.useRequestOrder, requestId)
	while #state.useRequestOrder > Catalog.Config.RequestCacheSize do
		local oldest = table.remove(state.useRequestOrder, 1)
		state.useRequests[oldest] = nil
	end
end

useItemRemote.OnServerEvent:Connect(function(player: Player, payload)
	local state = getPlayerState(player)
	if typeof(payload) ~= "table" or not validRequestId(payload.requestId) then
		resultRemote:FireClient(player, response(false, "SOLICITACAO_INVALIDA", nil, nil, nil))
		return
	end
	local cached = state.useRequests[payload.requestId]
	if cached then
		resultRemote:FireClient(player, cached)
		return
	end
	local useRate = { windowStart = state.useWindowStart, windowCount = state.useWindowCount }
	local rateOk = checkRateLimit(useRate)
	state.useWindowStart, state.useWindowCount = useRate.windowStart, useRate.windowCount
	if not rateOk then
		local denied = response(false, "LIMITE_DE_SOLICITACOES", payload.requestId, nil, nil)
		rememberUseResponse(state, payload.requestId, denied)
		resultRemote:FireClient(player, denied)
		return
	end
	if not isAlive(player) or isDowned(player) or not isInRun(player) then
		local denied = response(false, "JOGADOR_INDISPONIVEL", payload.requestId, nil, nil)
		rememberUseResponse(state, payload.requestId, denied)
		resultRemote:FireClient(player, denied)
		return
	end
	local itemKey = payload.itemKey or payload.itemId
	if typeof(itemKey) ~= "string" then
		local denied = response(false, "ITEM_INDISPONIVEL", payload.requestId, makeSnapshot(player, state), nil)
		rememberUseResponse(state, payload.requestId, denied)
		resultRemote:FireClient(player, denied)
		return
	end
	if (state.items[itemKey] or 0) <= 0 then
		local denied = response(false, "ITEM_ESGOTADO", payload.requestId, makeSnapshot(player, state), nil)
		rememberUseResponse(state, payload.requestId, denied)
		resultRemote:FireClient(player, denied)
		return
	end
	local product = itemProduct(itemKey)
	local cooldownUntil = state.itemCooldowns[itemKey] or 0
	if serverTime() < cooldownUntil then
		local denied = response(false, "ITEM_EM_RECARGA", payload.requestId, makeSnapshot(player, state), { cooldownUntil = cooldownUntil })
		rememberUseResponse(state, payload.requestId, denied)
		resultRemote:FireClient(player, denied)
		return
	end

	local applied, useOk, code, details = pcall(applyItem, player, state, itemKey, payload.targetPosition)
	if not applied then
		warn("[BLACKWOOD Hobgoblin] erro ao usar item:", useOk)
		useOk, code, details = false, "FALHA_NA_ENTREGA", nil
	end
	if useOk then
		state.items[itemKey] = math.max(0, (state.items[itemKey] or 0) - 1)
		state.itemCooldowns[itemKey] = serverTime() + (product and product.Effect and product.Effect.Cooldown or 0)
		syncItemAttributes(player, state)
	end
	local finalResponse = response(useOk == true, code, payload.requestId, makeSnapshot(player, state), details)
	rememberUseResponse(state, payload.requestId, finalResponse)
	resultRemote:FireClient(player, finalResponse)
end)

local function clearTemporaryState(player: Player, state)
	closeSession(player, state, "PARTIDA_ENCERRADA")
	state.ownedWeapons = {}
	state.upgrades = {}
	state.enchantments = {}
	state.items = {}
	state.itemCooldowns = {}
	state.enchantCounters = {}
	state.useRequests = {}
	state.useRequestOrder = {}
	state.hunterToken = nil
	state.quickItem = nil
	state.protection.active = false
	state.protection.expiresAt = 0
	state.protection.cooldownUntil = 0
	state.protection.healthFloor = nil
	if state.protection.forceField then
		state.protection.forceField:Destroy()
		state.protection.forceField = nil
	end
	state.protection.wasInside = false
	player:SetAttribute("BarnProtected", false)
	player:SetAttribute("BarnProtectionEndsAt", 0)
	player:SetAttribute("BarnProtectionCooldownUntil", 0)
	player:SetAttribute("BW_AmuletUntil", nil)
	player:SetAttribute("BW_AmuletDamageReduction", nil)
	player:SetAttribute("BW_TotemProtectionUntil", nil)
	player:SetAttribute("BW_TotemDamageReduction", nil)
	player:SetAttribute("BW_HunterElixirUntil", nil)
	player:SetAttribute("BW_HunterSpeedMultiplier", nil)
	if state.baseWeapon and Catalog.IsKnownWeapon(state.baseWeapon) then
		state.selectedWeapon = state.baseWeapon
		state.ownedWeapons[state.baseWeapon] = true
		player:SetAttribute("SelectedWeapon", state.baseWeapon)
	else
		state.selectedWeapon = nil
	end
	syncItemAttributes(player, state)
	syncWeaponAttributes(player, state)
	CombatService.ClearPlayer(player)
end

local function bindProfileUpdates(player: Player, state, profile: Instance)
	local reputation = profile:FindFirstChild("ReputationHalfUnits")
	if reputation and reputation:IsA("IntValue") then
		reputation.Changed:Connect(function()
			sendState(player, state)
		end)
	end
end

local function bindPlayer(player: Player)
	local state = getPlayerState(player)
	state.baseWeapon = state.selectedWeapon
	syncItemAttributes(player, state)
	syncWeaponAttributes(player, state)
	setProtectionAttributes(player, state)
	player:SetAttribute("HobgoblinShopOpen", false)

	local profile = player:FindFirstChild("HobgoblinProfile")
	if profile then
		bindProfileUpdates(player, state, profile)
	end
	player.ChildAdded:Connect(function(child)
		if child.Name == "HobgoblinProfile" then
			bindProfileUpdates(player, state, child)
		end
	end)

	for itemKey, attributeName in pairs(ITEM_ATTRIBUTES) do
		player:GetAttributeChangedSignal(attributeName):Connect(function()
			local attributeValue = player:GetAttribute(attributeName)
			if finiteNumber(attributeValue) then
				state.items[itemKey] = math.max(0, math.floor(attributeValue))
				sendState(player, state)
			end
		end)
	end

	for slot=1,3 do
  local key="BW_Slot"..slot
  local function ownSlot()
   local id=player:GetAttribute(key)
   if typeof(id)=="string" and Catalog.IsKnownWeapon(id) then state.ownedWeapons[id]=true end
  end
  player:GetAttributeChangedSignal(key):Connect(ownSlot)
  ownSlot()
 end
 player:GetAttributeChangedSignal("SelectedWeapon"):Connect(function()
		local selected = player:GetAttribute("SelectedWeapon")
		if typeof(selected) == "string" and Catalog.IsKnownWeapon(selected) then
			state.selectedWeapon = selected
			state.ownedWeapons[selected] = true
			sendState(player, state)
		end
	end)

	player:GetAttributeChangedSignal("Downed"):Connect(function()
		if player:GetAttribute("Downed") == true then
			endProtection(player, state, "JOGADOR_DERRUBADO", false)
		end
	end)

	player:GetAttributeChangedSignal("WasInRun"):Connect(function()
		local inRun = player:GetAttribute("WasInRun") == true
		if state.lastWasInRun and not inRun then
			clearTemporaryState(player, state)
		elseif not state.lastWasInRun and inRun then
			local selected = player:GetAttribute("SelectedWeapon")
			if typeof(selected) == "string" and Catalog.IsKnownWeapon(selected) then
				state.baseWeapon = selected
				state.selectedWeapon = selected
				state.ownedWeapons[selected] = true
			end
		end
		state.lastWasInRun = inRun
	end)

	player.CharacterAdded:Connect(function(character)
		closeSession(player, state, "PERSONAGEM_RECRIADO")
		if state.protection.active then
			endProtection(player, state, "PERSONAGEM_RECRIADO", false)
		end
		task.defer(function()
			if player.Parent == Players then
				syncItemAttributes(player, state)
				syncWeaponAttributes(player, state)
			end
		end)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				closeSession(player, state, "JOGADOR_MORTO")
				if state.protection.active then
					endProtection(player, state, "JOGADOR_MORTO", false)
				end
			end)
		end
	end)
end

merchantModel, merchantRoot = locateMerchant()
if merchantRoot then
	prompt = merchantRoot:FindFirstChild("BLACKWOOD_HobgoblinPrompt") :: ProximityPrompt?
	if not prompt or not prompt:IsA("ProximityPrompt") then
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "BLACKWOOD_HobgoblinPrompt"
		prompt.Parent = merchantRoot
	end
	prompt.ActionText = "NEGOCIAR"
	prompt.ObjectText = "HOBGOBLIN"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Catalog.Config.InteractionDistance
	prompt.RequiresLineOfSight = false
	prompt.ClickablePrompt = true
	prompt.Enabled = true
	prompt.Triggered:Connect(openSession)
else
	warn("[BLACKWOOD Hobgoblin] modelo/raiz não encontrado; a loja ficará inativa até o mapa carregar.")
end

for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(bindPlayer, player)
end
Players.PlayerAdded:Connect(bindPlayer)
Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)

local heartbeatAccumulator = 0
local locateAccumulator = 0
local repelAccumulator = 0
RunService.Heartbeat:Connect(function(deltaTime)
	heartbeatAccumulator += deltaTime
	locateAccumulator += deltaTime
	repelAccumulator += deltaTime
	if heartbeatAccumulator < 0.20 then
		return
	end
	heartbeatAccumulator = 0

	if (not merchantRoot or merchantRoot.Parent == nil) and locateAccumulator >= 3 then
		locateAccumulator = 0
		merchantModel, merchantRoot = locateMerchant()
	end

	local clock = serverTime()
	for player, state in pairs(states) do
		if player.Parent ~= Players then
			states[player] = nil
			continue
		end
		local protection = state.protection
		local inside = merchantRoot ~= nil and insideSanctuary(player)

		if inside and not protection.wasInside and not protection.active and clock >= protection.cooldownUntil then
			startProtection(player, state)
		end
		if protection.active then
			if not isAlive(player) or isDowned(player) or not isInRun(player) then
				endProtection(player, state, "PROTECAO_CANCELADA", false)
			elseif not inside then
				endProtection(player, state, "SAIU_DO_CELEIRO", false)
			elseif clock >= protection.expiresAt then
				endProtection(player, state, "TEMPO_DO_CELEIRO_ENCERRADO", true)
			else
				local _, humanoid = characterParts(player)
				if humanoid and humanoid.Health > 0 and protection.healthFloor then
					if humanoid.Health < protection.healthFloor then
						humanoid.Health = math.min(humanoid.MaxHealth, protection.healthFloor)
					else
						protection.healthFloor = humanoid.Health
					end
				end
			end
		end
		protection.wasInside = inside

		if state.session and state.session.open then
			local allowed, reason = canTrade(player, state, true)
			if not allowed then
				closeSession(player, state, reason)
			end
		end

		local amuletUntil = player:GetAttribute("BW_AmuletUntil")
		if finiteNumber(amuletUntil) and amuletUntil > 0 and clock >= amuletUntil then
			player:SetAttribute("BW_AmuletUntil", nil)
			player:SetAttribute("BW_AmuletDamageReduction", nil)
		end
		local totemUntil = player:GetAttribute("BW_TotemProtectionUntil")
		if finiteNumber(totemUntil) and totemUntil > 0 and clock >= totemUntil then
			player:SetAttribute("BW_TotemProtectionUntil", nil)
			player:SetAttribute("BW_TotemDamageReduction", nil)
		end
	end

	if merchantRoot and repelAccumulator >= 0.40 then
		repelAccumulator = 0
		for _, enemy in ipairs(enemyModelsInRadius(merchantRoot.Position, Catalog.Config.SanctuaryRadius - 1, merchantModel)) do
			local enemyRoot = enemy.root
			if enemyRoot and enemyRoot:IsA("BasePart") then
				local horizontal = Vector3.new(enemyRoot.Position.X - merchantRoot.Position.X, 0, enemyRoot.Position.Z - merchantRoot.Position.Z)
				if horizontal.Magnitude < 0.01 then
					horizontal = Vector3.new(0, 0, -1)
				end
				local destination = merchantRoot.Position + horizontal.Unit * (Catalog.Config.SanctuaryRadius + 3)
				enemy.humanoid:MoveTo(destination)
				enemyRoot.AssemblyLinearVelocity += horizontal.Unit * 12
			end
		end
	end
end)

print("[BLACKWOOD] HobgoblinMerchantServer pronto: sessões, compras, proteção e itens ativos.")






