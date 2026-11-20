local Catalog={}

Catalog.Default="MP5"
Catalog.Order={"MP5","HK416","HK33","M870","USP","R700"}

Catalog.Weapons={
 MP5={
  title="MP5",
  class="SUBMETRALHADORA",
  slot=1,
  description="Leve, rápida e ideal para limpar os corredores apertados da fazenda.",
  ammo="30 / 90",
  role="CURTA E MÉDIA DISTÂNCIA",
  showcaseFov=29,
  bars={.91,.57,.93,.62},
  mag=30,
  reserve=90,
  damage=26,
  interval=.08,
  reloadTime=1.65,
  display="MP5",
 },
 HK416={
  title="HK416",
  class="FUZIL DE ASSALTO",
  slot=1,
  description="Controle e precisão para conter grupos antes que alcancem a equipe.",
  ammo="30 / 90",
  role="MÉDIA E LONGA DISTÂNCIA",
  showcaseFov=31,
  bars={.78,.84,.69,.88},
  mag=30,
  reserve=90,
  damage=34,
  interval=.09,
  reloadTime=1.8,
  display="HK416",
 },
 HK33={
  title="HK33",
  class="FUZIL DE ASSALTO",
  slot=1,
  description="Cadência firme e carregador compacto para patrulhar áreas abertas sem perder mobilidade.",
  ammo="25 / 75",
  role="MÉDIA E LONGA DISTÂNCIA",
  showcaseFov=32,
  bars={.84,.8,.72,.8},
  mag=25,
  reserve=75,
  damage=32,
  interval=.08,
  reloadTime=1.9,
  display="HK33",
 },
 M870={
  title="M870",
  class="ESCOPETA",
  slot=1,
  description="Impacto devastador a curta distância para romper grupos que cercam a equipe.",
  ammo="7 / 21",
  role="CURTA DISTÂNCIA",
  showcaseFov=34,
  bars={.3,1,.62,.5},
  mag=7,
  reserve=21,
  damage=48,
  interval=.75,
  reloadTime=3.6,
  display="M870",
 },
 USP={
  title="USP",
  class="PISTOLA",
  slot=2,
  description="Secundária leve, precisa e rápida para sobreviver quando cada movimento importa.",
  ammo="12 / 60",
  role="CURTA E MÉDIA DISTÂNCIA",
  showcaseFov=28,
  bars={.69,.6,1,.88},
  mag=12,
  reserve=60,
  damage=32,
  interval=.11,
  reloadTime=1.5,
  display="USP",
 },
 R700={
  title="R700",
  class="RIFLE DE PRECISÃO",
  slot=1,
  description="Alta potência e alcance para eliminar ameaças perigosas antes da aproximação.",
  ammo="10 / 30",
  role="LONGA DISTÂNCIA",
  showcaseFov=36,
  bars={.24,1,.4,.72},
  mag=10,
  reserve=30,
  damage=105,
  interval=1,
  reloadTime=2.8,
  display="R700",
 },
}

-- The expansion shares the existing data contract.
local Expansion=require(game.ReplicatedStorage:WaitForChild("BLACKWOOD_ContentExpansion"))
Catalog.Weapons.Knife={title="FACA",display="FACA",class="CORPO A CORPO",slot=3,description="Lâmina de emergência.",ammo="—",role="CURTO ALCANCE",showcaseFov=29,bars={.7,.3,1,.8},mag=0,reserve=0,damage=32,interval=.6,reloadTime=0,unlockLevel=1}
table.insert(Catalog.Order,"Knife")
for _,id in Expansion.Order do
 local d=Expansion.Weapons[id]
 Catalog.Weapons[id]={title=d.title,display=d.title,class=d.class,slot=d.slot,description=d.description,ammo=d.slot==3 and "—" or string.format("%d / %d",d.mag,d.reserve),role=d.slot==3 and "CORPO A CORPO" or d.slot==2 and "ARMA SECUNDÁRIA" or "ARMA PRIMÁRIA",showcaseFov=d.slot==3 and 34 or 31,bars={math.clamp((d.rpm or (60/d.cooldown))/1000,.08,1),math.clamp(d.damage/130,.08,1),d.slot==3 and .82 or d.slot==2 and .9 or id=="MG42" and .4 or .7,.7},mag=d.mag,reserve=d.reserve,damage=d.damage,interval=d.cooldown or 60/d.rpm,reloadTime=d.reload or 0,unlockLevel=d.level}
 table.insert(Catalog.Order,id)
end
function Catalog.GetPlayerLevel(player)
 local profile=player:FindFirstChild("HobgoblinProfile")
 local rep=profile and profile:FindFirstChild("ReputationHalfUnits")
 return require(game.ReplicatedStorage.BLACKWOOD_HobgoblinCatalog).GetReputationLevel(rep and rep.Value or 0)
end
function Catalog.CanSelect(player,id)
 local data=Catalog.Weapons[id]
 return data~=nil and Catalog.GetPlayerLevel(player)>=(data.unlockLevel or 1)
end
return Catalog

