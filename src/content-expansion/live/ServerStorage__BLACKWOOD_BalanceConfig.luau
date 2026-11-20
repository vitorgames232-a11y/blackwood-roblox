local Balance = {}

Balance.Version = "2026.11.09.content-expansion.v1"

local DEFAULTS = {
	UseBalancedWaves = true,
	BossInterval = 15,
	CountBase = 10,
	CountLinear = 1.22,
	CountSqrt = 2.40,
	PlayerCountScale = 0.22,
	PlayerCountExponent = 0.82,
	ActiveCapBase = 11,
	ActiveCapPerTenWaves = 1,
	ActiveCapPerPlayerSqrt = 2.20,
	ActiveCapMax = 32,
	SpawnIntervalBase = 1.15,
	SpawnIntervalPerWave = 0.008,
	SpawnIntervalPerPlayer = 0.035,
	SpawnIntervalMin = 0.28,
	SpecialRatioBase = 0.08,
	SpecialRatioPerWave = 0.006,
	SpecialRatioMax = 0.32,
	BossHealthBase = 15000,
	BossHealthPerTier = 0.22,
	BossHealthMaxMultiplier = 3.20,
	BossPlayerScale = 0.75,
	BossPlayerExponent = 0.82,
	BossIntroDuration = 7.6,
	BossArenaRadius = 78,
	BossMoveSpeed = 5.2,
	BossMoveSpeedPhaseTwo = 6.6,
	BossAttackCooldown = 1.8,
	BossAttackCooldownPhaseTwo = 1.35,
	BossStaggerPercent = 0.065,
	BossStaggerCooldown = 9,
	EconomyCombatBase = 180,
	EconomyCombatSqrt = 22,
	EconomyCombatLinear = 2.5,
	EconomyBossCombatMultiplier = 0.60,
	EconomyWaveBonusBase = 40,
	EconomyWaveBonusPerWave = 6,
	EconomyWaveBonusMax = 220,
	EconomyBossBonusBase = 500,
	EconomyBossBonusPerTier = 70,
	EconomyBossBonusMax = 1200,
	EconomyFinisherShare = 0.20,
	EconomyCommonThreshold = 0.15,
	EconomyBossThreshold = 0.05,
	EconomyBossTokenShare = 0.70,
}

local CONFIG_KEYS = {
	UseBalancedWaves = "bw_use_balanced_waves",
	BossInterval = "bw_boss_interval",
	CountBase = "bw_wave_count_base",
	CountLinear = "bw_wave_count_linear",
	CountSqrt = "bw_wave_count_sqrt",
	PlayerCountScale = "bw_wave_player_scale",
	PlayerCountExponent = "bw_wave_player_exponent",
	ActiveCapBase = "bw_active_cap_base",
	ActiveCapPerTenWaves = "bw_active_cap_per_ten",
	ActiveCapPerPlayerSqrt = "bw_active_cap_player_sqrt",
	ActiveCapMax = "bw_active_cap_max",
	SpawnIntervalBase = "bw_spawn_interval_base",
	SpawnIntervalPerWave = "bw_spawn_interval_wave",
	SpawnIntervalPerPlayer = "bw_spawn_interval_player",
	SpawnIntervalMin = "bw_spawn_interval_min",
	SpecialRatioBase = "bw_special_ratio_base",
	SpecialRatioPerWave = "bw_special_ratio_wave",
	SpecialRatioMax = "bw_special_ratio_max",
	BossHealthBase = "bw_boss_health_base",
	BossHealthPerTier = "bw_boss_health_per_tier",
	BossHealthMaxMultiplier = "bw_boss_health_max_multiplier",
	BossPlayerScale = "bw_boss_player_scale",
	BossPlayerExponent = "bw_boss_player_exponent",
	BossIntroDuration = "bw_boss_intro_duration",
	BossArenaRadius = "bw_boss_arena_radius",
	BossMoveSpeed = "bw_boss_move_speed",
	BossMoveSpeedPhaseTwo = "bw_boss_move_speed_phase_two",
	BossAttackCooldown = "bw_boss_attack_cooldown",
	BossAttackCooldownPhaseTwo = "bw_boss_attack_cooldown_phase_two",
	BossStaggerPercent = "bw_boss_stagger_percent",
	BossStaggerCooldown = "bw_boss_stagger_cooldown",
	EconomyCombatBase = "bw_economy_combat_base",
	EconomyCombatSqrt = "bw_economy_combat_sqrt",
	EconomyCombatLinear = "bw_economy_combat_linear",
	EconomyBossCombatMultiplier = "bw_economy_boss_combat_multiplier",
	EconomyWaveBonusBase = "bw_economy_wave_bonus_base",
	EconomyWaveBonusPerWave = "bw_economy_wave_bonus_wave",
	EconomyWaveBonusMax = "bw_economy_wave_bonus_max",
	EconomyBossBonusBase = "bw_economy_boss_bonus_base",
	EconomyBossBonusPerTier = "bw_economy_boss_bonus_tier",
	EconomyBossBonusMax = "bw_economy_boss_bonus_max",
	EconomyFinisherShare = "bw_economy_finisher_share",
	EconomyCommonThreshold = "bw_economy_common_threshold",
	EconomyBossThreshold = "bw_economy_boss_threshold",
	EconomyBossTokenShare = "bw_economy_boss_token_share",
}

local current = {}
local configService
local configSnapshot
local updateAvailable = false
local attemptedConnection = false
local warnedUnavailable = false

local function copyDefaults()
	local result = {}
	for key, value in pairs(DEFAULTS) do
		result[key] = value
	end
	return result
end

local function warnOnce(message)
	if warnedUnavailable then return end
	warnedUnavailable = true
	warn("[BLACKWOOD Balance] "..message)
end

local function connectConfig()
	if attemptedConnection then return end
	attemptedConnection = true
	local serviceOk, service = pcall(function()
		return game:GetService("ConfigService")
	end)
	if not serviceOk or not service then
		warnOnce("ConfigService indisponível; usando os valores locais seguros.")
		return
	end
	configService = service
	local snapshotOk, snapshot = pcall(function()
		return configService:GetConfigAsync()
	end)
	if not snapshotOk or not snapshot then
		warnOnce("Configuração ao vivo ainda não publicada; usando os valores locais seguros.")
		return
	end
	configSnapshot = snapshot
	pcall(function()
		snapshot.UpdateAvailable:Connect(function()
			updateAvailable = true
		end)
	end)
end

local function compatibleValue(value, fallback)
	if value == nil or typeof(value) ~= typeof(fallback) then
		return nil
	end
	if typeof(value) == "number" and (value ~= value or value == math.huge or value == -math.huge) then
		return nil
	end
	return value
end

function Balance.Refresh()
	connectConfig()
	if configSnapshot and updateAvailable then
		local ok = pcall(function()
			configSnapshot:Refresh()
		end)
		if ok then
			updateAvailable = false
		end
	end
	current = copyDefaults()
	if configSnapshot then
		for settingName, configKey in pairs(CONFIG_KEYS) do
			local ok, value = pcall(function()
				return configSnapshot:GetValue(configKey)
			end)
			if ok then
				local accepted = compatibleValue(value, DEFAULTS[settingName])
				if accepted ~= nil then
					current[settingName] = accepted
				end
			end
		end
	end
	return current
end

local function settings()
	if next(current) == nil then
		Balance.Refresh()
	end
	return current
end

local function round(value)
	return math.floor(value + 0.5)
end

function Balance.GetWavePlan(waveNumber, playerCount)
	local s = settings()
	local wave = math.max(1, math.floor(tonumber(waveNumber) or 1))
	local players = math.clamp(math.floor(tonumber(playerCount) or 1), 1, 8)
	local bossInterval = math.max(1, math.floor(tonumber(s.BossInterval) or 15))
	local bossWave = wave % bossInterval == 0

	if not s.UseBalancedWaves then
		local commonHealth = 68 * (1.085 ^ math.max(0, wave - 1)) * (1 + 0.15 * (players - 1))
		local commonDamage = 8 + wave * 0.55
		local total = bossWave and 1 or math.min(7 + wave * 3 + players * 2, 48)
		return {
			Version = Balance.Version,
			Mode = "LegacyFallback",
			Wave = wave,
			PlayerCount = players,
			BossWave = bossWave,
			TotalEnemies = total,
			ActiveCap = math.min(48, total),
			SpawnInterval = math.max(0.18, 0.72 - wave * 0.018),
			SpecialRatio = wave >= 7 and 0.32 or wave >= 5 and 0.24 or wave >= 3 and 0.16 or 0,
			CommonHealth = commonHealth,
			CommonDamage = commonDamage,
			BossHealth = commonHealth * (9 + players * 1.8),
		}
	end

	local waveOffset = wave - 1
	local baseCount = s.CountBase + s.CountLinear * waveOffset + s.CountSqrt * math.sqrt(waveOffset)
	baseCount *= 1 + math.min(.08,math.max(0,wave-4)*.004)
	local playerMultiplier = 1 + s.PlayerCountScale * ((players - 1) ^ s.PlayerCountExponent)
	local normalTotal = math.max(1, round(baseCount * playerMultiplier))
	local totalEnemies = bossWave and 1 or normalTotal

	local activeCap = s.ActiveCapBase
		+ math.floor(waveOffset / 10) * s.ActiveCapPerTenWaves
		+ math.ceil(s.ActiveCapPerPlayerSqrt * math.sqrt(players))
	activeCap = math.clamp(round(activeCap), 2, s.ActiveCapMax)
	activeCap = math.min(activeCap, totalEnemies)

	local spawnInterval = math.clamp(
		s.SpawnIntervalBase - s.SpawnIntervalPerWave * waveOffset - s.SpawnIntervalPerPlayer * (players - 1),
		s.SpawnIntervalMin,
		s.SpawnIntervalBase
	)

	local healthMultiplier = 1
		+ 0.09 * math.min(waveOffset, 19)
		+ 0.035 * math.min(math.max(wave - 20, 0), 30)
		+ 0.012 * math.min(math.max(wave - 50, 0), 50)
	local damageMultiplier = 1
		+ 0.025 * math.min(waveOffset, 29)
		+ 0.008 * math.min(math.max(wave - 30, 0), 70)

	local specialRatio = 0
	if wave >= 4 then
		specialRatio = math.min(s.SpecialRatioMax, s.SpecialRatioBase + s.SpecialRatioPerWave * math.max(0,wave - 4))
	end

	local bossTier = math.max(1, math.floor(wave / bossInterval))
	local bossTierMultiplier = math.min(s.BossHealthMaxMultiplier, 1 + s.BossHealthPerTier * (bossTier - 1))
	local bossPlayerMultiplier = 1 + s.BossPlayerScale * ((players - 1) ^ s.BossPlayerExponent)

	return {
		Version = Balance.Version,
		Mode = "BalancedV1",
		Wave = wave,
		PlayerCount = players,
		BossWave = bossWave,
		TotalEnemies = totalEnemies,
		ActiveCap = activeCap,
		SpawnInterval = spawnInterval,
		SpecialRatio = specialRatio,
		CommonHealth = 68 * healthMultiplier,
		CommonDamage = 8 * damageMultiplier,
		BossHealth = s.BossHealthBase * bossTierMultiplier * bossPlayerMultiplier,
	}
end

local THREAT_WEIGHTS = {
	Walker = 1.00,
	Runner = 1.15,
	TorcedorBR = 1.60,
	Toxic = 1.75,
	Brute = 2.50,
	Boss = 1.00,
	Stalker = 1.25,
	Ravager = 2.20,
	Wailer = 1.85,
}

function Balance.GetEconomyPlan(waveNumber, playerCount, bossWave)
	local s = settings()
	local wave = math.max(1, math.floor(tonumber(waveNumber) or 1))
	local players = math.clamp(math.floor(tonumber(playerCount) or 1), 1, 8)
	local combatPerPlayer = round(s.EconomyCombatBase + s.EconomyCombatSqrt * math.sqrt(wave) + s.EconomyCombatLinear * wave)
	if bossWave == true then
		combatPerPlayer = round(combatPerPlayer * s.EconomyBossCombatMultiplier)
	end
	return {
		CombatPerPlayer = combatPerPlayer,
		CombatPool = combatPerPlayer * players,
		WaveBonus = math.min(s.EconomyWaveBonusMax, round(s.EconomyWaveBonusBase + s.EconomyWaveBonusPerWave * wave)) + (wave%5==0 and not bossWave and math.min(250,75+wave*3) or 0),
		BossBonus = math.min(s.EconomyBossBonusMax, round(s.EconomyBossBonusBase + s.EconomyBossBonusPerTier * math.max(1, math.floor(wave / math.max(1, math.floor(tonumber(s.BossInterval) or 15)))))),
		FinisherShare = math.clamp(s.EconomyFinisherShare, 0, 1),
		CommonThreshold = math.clamp(s.EconomyCommonThreshold, 0, 1),
		BossThreshold = math.clamp(s.EconomyBossThreshold, 0, 1),
		BossTokenShare = math.clamp(s.EconomyBossTokenShare, 0, 1),
	}
end

function Balance.GetThreatWeight(enemyType)
	return THREAT_WEIGHTS[enemyType] or 1
end

local TYPE_STATS = {
	Stalker = {Health=.80,Damage=.95,Speed=17,Scale=.56},
	Ravager = {Health=2.20,Damage=1.35,Speed=8.7,Scale=.68},
	Wailer = {Health=1.25,Damage=.80,Speed=10.5,Scale=.60},
	Walker = {Health = 1.00, Damage = 1.00, Speed = 9.5, Scale = 0.58},
	Runner = {Health = 0.72, Damage = 0.80, Speed = 15.0, Scale = 0.55},
	Brute = {Health = 2.80, Damage = 1.55, Speed = 7.9, Scale = 0.92},
	Toxic = {Health = 1.40, Damage = 1.05, Speed = 10.0, Scale = 0.66},
	TorcedorBR = {Health = 1.15, Damage = 1.10, Speed = 8.8, Scale = 1.00},
	Boss = {Health = 1.00, Damage = 2.10, Speed = 8.5, Scale = 1.35},
}

function Balance.GetBossCombatConfig()
	local s = settings()
	return {
		IntroDuration = math.clamp(tonumber(s.BossIntroDuration) or 7.6, 5.5, 11),
		ArenaRadius = math.clamp(tonumber(s.BossArenaRadius) or 78, 45, 120),
		MoveSpeed = math.clamp(tonumber(s.BossMoveSpeed) or 5.2, 3, 10),
		MoveSpeedPhaseTwo = math.clamp(tonumber(s.BossMoveSpeedPhaseTwo) or 6.6, 4, 13),
		AttackCooldown = math.clamp(tonumber(s.BossAttackCooldown) or 1.8, .8, 4),
		AttackCooldownPhaseTwo = math.clamp(tonumber(s.BossAttackCooldownPhaseTwo) or 1.35, .65, 3),
		StaggerPercent = math.clamp(tonumber(s.BossStaggerPercent) or .065, .03, .16),
		StaggerCooldown = math.clamp(tonumber(s.BossStaggerCooldown) or 9, 4, 18),
	}
end

function Balance.GetEnemyStats(plan, enemyType)
	local archetype = TYPE_STATS[enemyType] or TYPE_STATS.Walker
	local health = enemyType == "Boss" and plan.BossHealth or plan.CommonHealth * archetype.Health
	local speed = archetype.Speed
	if enemyType == "Boss" then
		speed = 8.5 + math.min(plan.Wave * 0.08, 2)
	end
	return {
		Health = math.max(1, round(health)),
		Damage = math.max(0, plan.CommonDamage * archetype.Damage),
		Speed = math.max(0, speed),
		Scale = archetype.Scale,
	}
end

local SPECIAL_WEIGHTS = {
	{Type="Stalker",Weight=18,UnlockWave=4},
	{Type="Ravager",Weight=14,UnlockWave=8},
	{Type="Wailer",Weight=12,UnlockWave=11},
	{Type = "Runner", Weight = 30, UnlockWave = 6},
	{Type = "TorcedorBR", Weight = 25, UnlockWave = 6},
	{Type = "Brute", Weight = 20, UnlockWave = 6},
	{Type = "Toxic", Weight = 15, UnlockWave = 7},
}

local function chooseSpecial(wave, rng)
	local totalWeight = 0
	for _, entry in ipairs(SPECIAL_WEIGHTS) do
		if wave >= entry.UnlockWave then
			totalWeight += entry.Weight
		end
	end
	if totalWeight <= 0 then return "Walker" end
	local roll = rng:NextNumber(0, totalWeight)
	local cursor = 0
	for _, entry in ipairs(SPECIAL_WEIGHTS) do
		if wave >= entry.UnlockWave then
			cursor += entry.Weight
			if roll <= cursor then
				return entry.Type
			end
		end
	end
	return "Runner"
end

function Balance.BuildSpawnQueue(plan, rng)
	local random = rng or Random.new()
	if plan.BossWave then
		-- A arena do Rei Zumbi é um duelo dedicado: nenhum inimigo comum divide a cena.
		return {"Boss"}
	end
	local queue = {"TorcedorBR"}
	-- Introduce each new silhouette on its milestone, then include it in the weighted pool.
	local debut=({[4]="Stalker",[8]="Ravager",[11]="Wailer"})[plan.Wave]
	if debut then table.insert(queue,debut) end

	local fixedCount = #queue
	local remaining = math.max(0, plan.TotalEnemies - fixedCount)
	local specialCount = math.clamp(round(remaining * plan.SpecialRatio), 0, remaining)
	for _ = 1, specialCount do
		table.insert(queue, chooseSpecial(plan.Wave, random))
	end
	for _ = specialCount + 1, remaining do
		table.insert(queue, "Walker")
	end

	for index = #queue, fixedCount + 1, -1 do
		local swapIndex = random:NextInteger(fixedCount + 1, index)
		queue[index], queue[swapIndex] = queue[swapIndex], queue[index]
	end
	return queue
end

function Balance.GetSettingsSnapshot()
	local result = {}
	for key, value in pairs(settings()) do
		result[key] = value
	end
	return result
end

return Balance

