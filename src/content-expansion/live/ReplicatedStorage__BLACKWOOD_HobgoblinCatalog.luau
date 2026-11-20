--!strict
-- BLACKWOOD / HobgoblinCatalog
-- Catálogo compartilhado. Preços, limites e requisitos ficam centralizados aqui.

local Catalog = {}

Catalog.Version = 3
Catalog.CurrencyName = "CRÉDITOS"

Catalog.Config = table.freeze({
	InteractionDistance = 6,
	SessionDistance = 8,
	SanctuaryRadius = 15,
	SanctuarySeconds = 20,
	SanctuaryCooldown = 60,
	SafeExitPosition = Vector3.new(-45, 4, 26),
	RequestWindowSeconds = 2,
	MaxRequestsPerWindow = 10,
	RequestCacheSize = 40,
	DamageUpgradeMultipliers = table.freeze({ 1.10, 1.20, 1.30, 1.40, 1.50 }),
	UpgradePrices = table.freeze({ 250, 500, 900, 1500, 2500 }),
	MagazineUpgradePrices = table.freeze({ 300, 600, 1050, 1750, 2900 }),
	RecoilUpgradePrices = table.freeze({ 200, 450, 800, 1350, 2200 }),
	ReloadUpgradePrices = table.freeze({ 250, 550, 950, 1600, 2600 }),
	RecoilUpgradeMultipliers = table.freeze({ 1.00, 0.92, 0.84, 0.76, 0.68, 0.60 }),
	ReloadUpgradeMultipliers = table.freeze({ 1.00, 0.94, 0.88, 0.82, 0.76, 0.70 }),
	UpgradePriceCoefficients = table.freeze({ MP5 = 1.00, HK416 = 1.10, HK33 = 1.10, M870 = 1.05, USP = 0.85, R700 = 1.20 }),
	Reputation = table.freeze({
		CommonKillHalfUnits = 2,
		CommonAssistHalfUnits = 1,
		BossKillHalfUnits = 10,
		BossAssistHalfUnits = 4,
		CommonAssistThreshold = 0.15,
		BossAssistThreshold = 0.05,
	}),
})

-- A reputação é armazenada em meia-unidade: 1 = 0,5 ponto de reputação.
-- Os valores desta tabela são requisitos em pontos completos.
Catalog.ReputationLevelThresholds = table.freeze({
	0, 25, 75, 160, 280, 430, 620, 850, 1120, 1430,
	1780, 2170, 2600, 3070, 3580, 4130, 4720, 5350, 6020, 6730,
})

Catalog.Categories = table.freeze({
	{ Id = "Military", Name = "ARMAS MILITARES", Order = 1 },
	{Id="Melee",Name="CORPO A CORPO",Order=7},
	{ Id = "Occult", Name = "ARMAS OCULTAS", Order = 2 },
	{ Id = "Upgrades", Name = "APRIMORAMENTOS", Order = 3 },
	{ Id = "Enchantments", Name = "ENCANTAMENTOS", Order = 4 },
	{ Id = "Supplies", Name = "SUPRIMENTOS", Order = 5 },
	{ Id = "Relics", Name = "RELÍQUIAS", Order = 6 },
})

local Expansion=require(game.ReplicatedStorage:WaitForChild("BLACKWOOD_ContentExpansion"))
local ALL_WEAPONS={"MP5","HK416","HK33","M870","USP","R700","Knife"}
local FIREARMS={"MP5","HK416","HK33","M870","USP","R700"}
for _,id in Expansion.Order do table.insert(ALL_WEAPONS,id);if Expansion.Weapons[id].slot<3 then table.insert(FIREARMS,id) end end
table.freeze(ALL_WEAPONS);table.freeze(FIREARMS)

local weapons = {
	MP5 = table.freeze({
		DisplayName = "MP5", Class = "SUBMETRALHADORA", Slot = "Primary", Caliber = "9x19mm",
		Damage = 24, FireRate = 800, Range = 90, Magazine = 30, Reserve = 90, Recoil = 28, Reload = 2.25,
	}),
	HK416 = table.freeze({
		DisplayName = "HK416", Class = "FUZIL DE ASSALTO", Slot = "Primary", Caliber = "5.56x45mm",
		Damage = 34, FireRate = 700, Range = 155, Magazine = 30, Reserve = 120, Recoil = 42, Reload = 2.45,
	}),
	HK33 = table.freeze({
		DisplayName = "HK33", Class = "FUZIL DE ASSALTO", Slot = "Primary", Caliber = "5.56x45mm",
		Damage = 38, FireRate = 650, Range = 170, Magazine = 25, Reserve = 100, Recoil = 47, Reload = 2.55,
	}),
	M870 = table.freeze({
		DisplayName = "M870", Class = "ESCOPETA", Slot = "Primary", Caliber = "12 Gauge",
		Damage = 92, FireRate = 80, Range = 48, Magazine = 8, Reserve = 32, Recoil = 72, Reload = 3.10,
	}),
	USP = table.freeze({
		DisplayName = "USP", Class = "PISTOLA", Slot = "Secondary", Caliber = ".45 ACP",
		Damage = 31, FireRate = 360, Range = 85, Magazine = 12, Reserve = 60, Recoil = 31, Reload = 1.75,
	}),
	R700 = table.freeze({
		DisplayName = "R700", Class = "RIFLE DE PRECISÃO", Slot = "Primary", Caliber = ".308",
		Damage = 118, FireRate = 48, Range = 320, Magazine = 5, Reserve = 25, Recoil = 86, Reload = 3.00,
	}),
}
weapons.Knife=table.freeze({DisplayName="FACA",Class="CORPO A CORPO",Slot="Melee",Caliber="—",Damage=32,FireRate=100,Range=7,Magazine=0,Reserve=0,Recoil=0,Reload=0})
for _,id in Expansion.Order do
 local d=Expansion.Weapons[id]
 weapons[id]=table.freeze({DisplayName=d.title,Class=d.class,Slot=d.slot==1 and "Primary" or d.slot==2 and "Secondary" or "Melee",Caliber=d.caliber or "—",Damage=d.damage,FireRate=d.rpm or math.floor(60/d.cooldown),Range=d.range or (d.slot==2 and 80 or 160),Magazine=d.mag,Reserve=d.reserve,Recoil=d.slot==3 and 0 or math.floor((d.recoil or 1)*40),Reload=d.reload or 0})
end
-- Fonte única: dano, carregador, reserva, recarga e cadência das armas de fogo
-- vêm do BLACKWOOD_WeaponCatalog, que é o que o combate realmente aplica.
-- A loja só mantém classe, calibre, alcance e recuo, que não existem no catálogo de combate.
local CombatWeapons = require(game.ReplicatedStorage:WaitForChild("BLACKWOOD_WeaponCatalog")).Weapons
for _,id in ipairs({"MP5","HK416","HK33","M870","USP","R700"}) do
	local shop = weapons[id]
	local combat = CombatWeapons[id]
	weapons[id] = table.freeze({
		DisplayName = shop.DisplayName, Class = shop.Class, Slot = shop.Slot, Caliber = shop.Caliber,
		Damage = combat.damage, FireRate = math.floor(60 / combat.interval + 0.5), Range = shop.Range,
		Magazine = combat.mag, Reserve = combat.reserve, Recoil = shop.Recoil, Reload = combat.reloadTime,
	})
end
Catalog.Weapons=table.freeze(weapons)

local function weaponProduct(id, price, reputationLevel, order, description)
	local weapon = Catalog.Weapons[id]
	return table.freeze({
		Id = "weapon_" .. string.lower(id),
		Category = weapon.Slot=="Melee" and "Melee" or "Military",
		Order = order,
		Kind = "Weapon",
		Name = weapon.DisplayName,
		Subtitle = weapon.Class,
		Description = description,
		Price = price,
		ReputationLevel = reputationLevel,
		Available = true,
		WeaponId = id,
		Stats = weapon,
	})
end

local products = {
	weaponProduct("USP", 250, 1, 1, "Pistola confiável para emergências e corredores estreitos."),
	weaponProduct("MP5", 450, 1, 2, "Alta cadência e controle para combate a curta distância."),
	weaponProduct("M870", 850, 2, 3, "Impacto elevado a curta distância; ideal contra grupos compactos."),
	weaponProduct("HK33", 1100, 3, 4, "Fuzil equilibrado, preciso e eficiente a média distância."),
	weaponProduct("HK416", 1400, 4, 5, "Fuzil moderno com boa cadência, alcance e estabilidade."),
	weaponProduct("R700", 1900, 6, 6, "Rifle de precisão para alvos resistentes e pontos fracos."),

	-- Permanecem visíveis para comunicar a progressão, mas só poderão ser vendidos
	-- quando existirem Tools ACS próprios e aprovados em WeaponTemplates.
	table.freeze({ Id = "occult_condemned_revolver", Category = "Occult", Order = 1, Kind = "Weapon", Name = "REVÓLVER DO CONDENADO", Subtitle = "ARMA OCULTA", Description = "Disparo lento, munição escassa e alto dano espectral.", Price = 2800, ReputationLevel = 8, Available = false, UnavailableReason = "MODELO OCULTO EM PREPARAÇÃO" }),
	table.freeze({ Id = "occult_soul_carbine", Category = "Occult", Order = 2, Kind = "Weapon", Name = "CARABINA DAS ALMAS", Subtitle = "ARMA OCULTA", Description = "Projéteis de energia contra criaturas corrompidas.", Price = 3600, ReputationLevel = 10, Available = false, UnavailableReason = "MODELO OCULTO EM PREPARAÇÃO" }),
	table.freeze({ Id = "occult_infernal_shotgun", Category = "Occult", Order = 3, Kind = "Weapon", Name = "ESCOPETA INFERNAL", Subtitle = "ARMA OCULTA", Description = "Grande impacto e queimadura em alcance limitado.", Price = 4400, ReputationLevel = 15, Available = false, UnavailableReason = "MODELO OCULTO EM PREPARAÇÃO" }),
	table.freeze({ Id = "occult_spectral_rifle", Category = "Occult", Order = 4, Kind = "Weapon", Name = "FUZIL ESPECTRAL", Subtitle = "ARMA OCULTA", Description = "Armamento especializado contra manifestações sobrenaturais.", Price = 5200, ReputationLevel = 20, Available = false, UnavailableReason = "MODELO OCULTO EM PREPARAÇÃO" }),

	table.freeze({
		Id = "upgrade_damage", Category = "Upgrades", Order = 1, Kind = "Upgrade", Upgrade = "Damage",
		Name = "NÚCLEO DE DANO", Subtitle = "APRIMORAMENTO MECÂNICO",
		Description = "Aumenta o dano real da arma selecionada. Cinco níveis por arma.",
		PriceByLevel = Catalog.Config.UpgradePrices, PriceCoefficientByWeapon = Catalog.Config.UpgradePriceCoefficients, ReputationLevel = 1, MaxLevel = 5, Available = true,
		CompatibleWeapons = ALL_WEAPONS,
	}),
	table.freeze({
		Id = "upgrade_magazine", Category = "Upgrades", Order = 2, Kind = "Upgrade", Upgrade = "Magazine",
		Name = "CARREGADOR ESTENDIDO", Subtitle = "APRIMORAMENTO MECÂNICO",
		Description = "Amplia o carregador da arma selecionada sem criar munição durante a compra.",
		PriceByLevel = Catalog.Config.MagazineUpgradePrices, PriceCoefficientByWeapon = Catalog.Config.UpgradePriceCoefficients, ReputationLevel = 2, MaxLevel = 5, Available = true, CompatibleWeapons = FIREARMS,
	}),
	table.freeze({
		Id = "upgrade_recoil", Category = "Upgrades", Order = 3, Kind = "Upgrade", Upgrade = "Recoil",
		Name = "CONTROLE DE RECUO", Subtitle = "APRIMORAMENTO MECÂNICO",
		Description = "Reduz progressivamente o recuo visual e mecânico da arma selecionada.",
		PriceByLevel = Catalog.Config.RecoilUpgradePrices, PriceCoefficientByWeapon = Catalog.Config.UpgradePriceCoefficients, ReputationLevel = 2, MaxLevel = 5, Available = true, CompatibleWeapons = FIREARMS,
	}),
	table.freeze({
		Id = "upgrade_reload", Category = "Upgrades", Order = 4, Kind = "Upgrade", Upgrade = "Reload",
		Name = "RECARGA TÁTICA", Subtitle = "APRIMORAMENTO MECÂNICO",
		Description = "Acelera as etapas e a animação de recarga da arma selecionada.",
		PriceByLevel = Catalog.Config.ReloadUpgradePrices, PriceCoefficientByWeapon = Catalog.Config.UpgradePriceCoefficients, ReputationLevel = 3, MaxLevel = 5, Available = true, CompatibleWeapons = FIREARMS,
	}),

	table.freeze({
		Id = "enchant_ash", Category = "Enchantments", Order = 1, Kind = "Enchantment", Enchantment = "Ash",
		Name = "RUNA DAS CINZAS", Subtitle = "QUEIMADURA", Description = "Pode aplicar queimadura curta; reaplicações renovam e não acumulam infinitamente.",
		Price = 600, ReputationLevel = 5, Available = true, CompatibleWeapons = ALL_WEAPONS,
		Effect = table.freeze({ ProcChance = 0.24, Ticks = 4, DamageFraction = 0.16, TickInterval = 1, BossMultiplier = 0.55 }),
	}),
	table.freeze({
		Id = "enchant_storm", Category = "Enchantments", Order = 2, Kind = "Enchantment", Enchantment = "Storm",
		Name = "RUNA DA TEMPESTADE", Subtitle = "DESCARGA EM CADEIA", Description = "Uma descarga limitada é liberada após uma sequência de acertos válidos.",
		Price = 850, ReputationLevel = 7, Available = true, CompatibleWeapons = ALL_WEAPONS,
		Effect = table.freeze({ HitsRequired = 6, Cooldown = 1, Radius = 16, MaxTargets = 3, DamageFraction = 0.30 }),
	}),
	table.freeze({
		Id = "enchant_spectral", Category = "Enchantments", Order = 3, Kind = "Enchantment", Enchantment = "Spectral",
		Name = "RUNA ESPECTRAL", Subtitle = "CAÇA SOBRENATURAL", Description = "Concede dano adicional apenas contra inimigos espectrais ou mágicos.",
		Price = 900, ReputationLevel = 8, Available = true, CompatibleWeapons = ALL_WEAPONS,
		Effect = table.freeze({ BonusFraction = 0.25 }),
	}),
	table.freeze({
		Id = "enchant_pestilence", Category = "Enchantments", Order = 4, Kind = "Enchantment", Enchantment = "Pestilence",
		Name = "RUNA DA PESTILÊNCIA", Subtitle = "ENFRAQUECIMENTO", Description = "Reduz temporariamente a velocidade do alvo; chefes possuem resistência.",
		Price = 750, ReputationLevel = 6, Available = true, CompatibleWeapons = ALL_WEAPONS,
		Effect = table.freeze({ Duration = 2.5, SlowFraction = 0.18, BossDuration = 1.5, BossSlowFraction = 0.06 }),
	}),

	table.freeze({
		Id = "supply_medkit", Category = "Supplies", Order = 1, Kind = "Consumable", ItemKey = "Medkit",
		Name = "KIT MÉDICO", Subtitle = "CURA E REANIMAÇÃO", Description = "Cura ferimentos ou permite concluir uma reanimação.",
		Price = 300, ReputationLevel = 1, MaxOwned = 3, Available = true,
		Effect = table.freeze({ Heal = 45, Cooldown = 8 }),
	}),
	table.freeze({
		Id = "supply_ammo", Category = "Supplies", Order = 2, Kind = "Consumable", ItemKey = "AmmoPack",
		Name = "CAIXA DE MUNIÇÃO", Subtitle = "REABASTECIMENTO", Description = "Reabastece a reserva da arma equipada quando utilizada.",
		Price = 180, ReputationLevel = 1, MaxOwned = 3, Available = true,
		Effect = table.freeze({ Cooldown = 3 }),
	}),
	table.freeze({ Id = "supply_grenade", Category = "Supplies", Order = 3, Kind = "Consumable", Name = "GRANADA M67", Subtitle = "EXPLOSIVO MILITAR", Description = "Reservada para a integração do projétil ACS validado pelo servidor.", Price = 350, ReputationLevel = 2, MaxOwned = 2, Available = false, UnavailableReason = "INTEGRAÇÃO ACS EM PREPARAÇÃO" }),
	table.freeze({ Id = "supply_mine", Category = "Supplies", Order = 4, Kind = "Consumable", Name = "MINA DE PROXIMIDADE", Subtitle = "ARMADILHA", Description = "Reservada para a etapa de armadilhas autoritativas.", Price = 500, ReputationLevel = 4, MaxOwned = 2, Available = false, UnavailableReason = "EM PREPARAÇÃO" }),

	table.freeze({
		Id = "relic_vitality", Category = "Relics", Order = 1, Kind = "Consumable", ItemKey = "VitalityAmulet",
		Name = "AMULETO DA VITALIDADE", Subtitle = "RELÍQUIA", Description = "Reduz parte do dano recebido durante um curto período.",
		Price = 650, ReputationLevel = 3, MaxOwned = 2, Available = true,
		Effect = table.freeze({ Duration = 12, DamageReduction = 0.20, Cooldown = 35 }),
	}),
	table.freeze({
		Id = "relic_hunter", Category = "Relics", Order = 2, Kind = "Consumable", ItemKey = "HunterElixir",
		Name = "ELIXIR DO CAÇADOR", Subtitle = "RELÍQUIA", Description = "Concede um bônus controlado de movimento por tempo limitado.",
		Price = 450, ReputationLevel = 2, MaxOwned = 2, Available = true,
		Effect = table.freeze({ Duration = 8, SpeedMultiplier = 1.15, Cooldown = 30 }),
	}),
	table.freeze({
		Id = "relic_revelation", Category = "Relics", Order = 3, Kind = "Consumable", ItemKey = "RevelationSeal",
		Name = "SELO DE REVELAÇÃO", Subtitle = "RELÍQUIA", Description = "Revela inimigos próximos através da névoa por alguns segundos.",
		Price = 700, ReputationLevel = 5, MaxOwned = 2, Available = true,
		Effect = table.freeze({ Duration = 10, Radius = 70, Cooldown = 30 }),
	}),
	table.freeze({
		Id = "relic_totem", Category = "Relics", Order = 4, Kind = "Consumable", ItemKey = "ProtectionTotem",
		Name = "TOTEM DE PROTEÇÃO", Subtitle = "RELÍQUIA", Description = "Cria uma área temporária que reduz parcialmente o dano dos aliados.",
		Price = 1100, ReputationLevel = 8, MaxOwned = 1, Available = true,
		Effect = table.freeze({ Duration = 8, Radius = 14, DamageReduction = 0.30, Cooldown = 50 }),
	}),
	table.freeze({
		Id = "relic_soul_grenade", Category = "Relics", Order = 5, Kind = "Consumable", ItemKey = "SoulGrenade",
		Name = "GRANADA DE ALMAS", Subtitle = "RELÍQUIA", Description = "Projétil sobrenatural com explosão validada no servidor.",
		Price = 900, ReputationLevel = 7, MaxOwned = 2, Available = true,
		Effect = table.freeze({ Fuse = 0.75, MaxThrowDistance = 45, Radius = 16, Damage = 72, Cooldown = 10 }),
	}),
}

for i,id in Expansion.Order do local d=Expansion.Weapons[id];table.insert(products,weaponProduct(id,d.price,d.level,i+6,d.description)) end
Catalog.Products = table.freeze(products)

local byId = {}
local enchantmentByName = {}
for _, product in ipairs(products) do
	byId[product.Id] = product
	if product.Enchantment then
		enchantmentByName[product.Enchantment] = product
	end
end

function Catalog.GetProduct(productId: string)
	return byId[productId]
end

function Catalog.GetEnchantment(name: string)
	return enchantmentByName[name]
end

function Catalog.IsKnownWeapon(weaponId: string): boolean
	return Catalog.Weapons[weaponId] ~= nil
end

function Catalog.IsCompatible(product, weaponId: string): boolean
	if not Catalog.IsKnownWeapon(weaponId) then
		return false
	end
	local compatible = product.CompatibleWeapons
	if compatible == nil then
		return true
	end
	for _, allowedId in ipairs(compatible) do
		if allowedId == weaponId then
			return true
		end
	end
	return false
end

function Catalog.GetUpgradePriceCoefficient(weaponId: string): number
	return Catalog.Config.UpgradePriceCoefficients[weaponId] or 1
end

function Catalog.GetReputationLevel(halfUnits: number): (number, number, number)
	local points = math.max(0, halfUnits) / 2
	local level = 1
	for index, threshold in ipairs(Catalog.ReputationLevelThresholds) do
		if points >= threshold then
			level = index
		else
			break
		end
	end
	local currentThreshold = Catalog.ReputationLevelThresholds[level] or 0
	local nextThreshold = Catalog.ReputationLevelThresholds[level + 1] or currentThreshold
	return level, currentThreshold, nextThreshold
end

function Catalog.ResolvePrice(product, currentLevel: number?, multiplier: number?): number?
	local rawPrice = product.Price
	if product.PriceByLevel then
		local nextLevel = (currentLevel or 0) + 1
		rawPrice = product.PriceByLevel[nextLevel]
	end
	if typeof(rawPrice) ~= "number" then
		return nil
	end
	return math.max(0, math.floor(rawPrice * math.max(0, multiplier or 1) + 0.5))
end

local SAFE_PRODUCT_KEYS = table.freeze({
	"Id", "Category", "Order", "Kind", "Name", "Subtitle", "Description", "Price",
	"ReputationLevel", "Available", "UnavailableReason", "WeaponId", "Upgrade", "MaxLevel",
	"Enchantment", "ItemKey", "MaxOwned", "Stats", "Effect", "CompatibleWeapons", "PriceByLevel", "PriceCoefficientByWeapon",
})

local function copyPublic(value)
	if typeof(value) ~= "table" then
		return value
	end
	local result = {}
	for key, child in pairs(value) do
		if typeof(child) ~= "function" and typeof(child) ~= "Instance" then
			result[key] = copyPublic(child)
		end
	end
	return result
end

function Catalog.GetSanitizedCatalog()
	local result = {
		version = Catalog.Version,
		currencyName = Catalog.CurrencyName,
		categories = copyPublic(Catalog.Categories),
		products = {},
	}
	for _, product in ipairs(products) do
		local publicProduct = {}
		for _, key in ipairs(SAFE_PRODUCT_KEYS) do
			local value = product[key]
			if value ~= nil then
				publicProduct[key] = copyPublic(value)
			end
		end
		table.insert(result.products, publicProduct)
	end
	return result
end

return table.freeze(Catalog)


