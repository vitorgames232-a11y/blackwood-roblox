-- BLACKWOOD content expansion / 2026-11-08. Shared metadata; server owns damage.
local E = {}
E.Order = {"MP7A2","STG44","MCX","HK417","MG42","M1911","Beretta92","Glock18C","Model36","DesertEagle","Crowbar","BaseballBat","Machete","FireAxe","Sledgehammer"}
E.Weapons = {
 MP7A2={title="MP7A2",class="SUBMETRALHADORA",slot=1,mag=40,reserve=120,damage=34,rpm=900,reload=2.4,level=2,price=900,caliber="4.6x30mm",recoil=.85,description="Compacta e rápida. Carregador amplo, alcance curto e consumo elevado.",source="Quinns_ACS_201",model="Quinn's MP7A2",base="HK416"},
 STG44={title="STG44",class="FUZIL DE ASSALTO",slot=1,mag=30,reserve=90,damage=60,rpm=500,reload=2.6,level=3,price=1250,caliber="7.92x33mm",recoil=1.25,description="Cadência controlada e impacto elevado. Exige disciplina no recuo.",source="Quinns_ACS_201",model="STG44",base="HK416"},
 MCX={title="SIG MCX",class="CARABINA TÁTICA",slot=1,mag=30,reserve=90,damage=54,rpm=720,reload=2.4,level=5,price=1650,caliber=".300 BLK",recoil=1,description="Carabina versátil para a média distância e reposicionamentos rápidos.",source="Quinns_ACS_201",model="Sig MCX",base="HK416"},
 HK417={title="HK417",class="FUZIL DE PRECISÃO",slot=1,mag=20,reserve=80,damage=95,rpm=300,reload=2.8,level=6,price=2000,caliber="7.62x51mm",recoil=1.4,semi=true,description="Semiautomático de alto impacto. Premia tiros precisos contra alvos resistentes.",source="Quinns_ACS_201",model="HK417",base="HK416"},
 MG42={title="MG42",class="METRALHADORA",slot=1,mag=50,reserve=150,damage=46,rpm=1000,reload=4.2,level=8,price=2600,caliber="7.92x57mm",recoil=1.5,description="Supressão intensa com recuo forte e recarga longa. Proteja a equipe.",source="Quinns_ACS_201",model="MG42",base="HK416"},
 M1911={title="M1911A1",class="PISTOLA",slot=2,mag=7,reserve=42,damage=48,rpm=300,reload=1.8,level=1,price=300,caliber=".45 ACP",recoil=1.15,semi=true,description="Pistola de impacto consistente; sete disparos pedem boa precisão.",source="M1911",model="M1911A1",base="USP"},
 Beretta92={title="BERETTA 92FS",class="PISTOLA",slot=2,mag=15,reserve=75,damage=36,rpm=420,reload=1.9,level=2,price=450,caliber="9x19mm",recoil=.85,semi=true,description="Boa capacidade e recuperação rápida para emergências.",source="Beretta92",model="Beretta 92FS",base="USP"},
 Glock18C={title="GLOCK 18C",class="PISTOLA AUTOMÁTICA",slot=2,mag=20,reserve=100,damage=24,rpm=1000,reload=2,level=4,price=750,caliber="9x19mm",recoil=1.4,description="Rajadas curtas a pouca distância. Alto consumo de munição.",source="Glock18C",model="Glock 18C",base="USP"},
 Model36={title="S&W MODEL 36",class="REVÓLVER",slot=2,mag=5,reserve=30,damage=82,rpm=180,reload=3,level=4,price=700,caliber=".38 Special",recoil=1.6,semi=true,description="Cinco tiros potentes e recarga cuidadosa. Use os pontos fracos.",source="Model36",model="S&W Model 36",base="USP"},
 DesertEagle={title="DESERT EAGLE",class="PISTOLA PESADA",slot=2,mag=7,reserve=35,damage=95,rpm=200,reload=2.6,level=6,price=1000,caliber=".50 AE",recoil=1.8,semi=true,description="Alto impacto com recuo pesado; evite desperdiçar disparos.",source="DesertEagle",model="Desert Eagle",base="USP"},
 Crowbar={title="PÉ DE CABRA",class="CORPO A CORPO",slot=3,mag=0,reserve=0,damage=44,cooldown=.72,range=6.5,length=2.6,level=1,price=300,description="Golpes rápidos e boa recuperação para abrir espaço.",source="Crowbar",base="Knife"},
 BaseballBat={title="TACO DE BEISEBOL",class="CORPO A CORPO",slot=3,mag=0,reserve=0,damage=50,cooldown=.85,range=7,length=3.2,level=1,price=350,description="Alcance confortável e golpes amplos. Acerte antes de ser cercado.",source="BaseballBat",base="Knife"},
 Machete={title="FACÃO",class="CORPO A CORPO",slot=3,mag=0,reserve=0,damage=62,cooldown=.70,range=7,length=2.5,level=2,price=550,description="Cortes rápidos contra infectados isolados.",source="Machete",base="Knife"},
 FireAxe={title="MACHADO DE INCÊNDIO",class="CORPO A CORPO",slot=3,mag=0,reserve=0,damage=90,cooldown=1.05,range=7,length=3.2,level=4,price=800,description="Golpe pesado com preparação visível. Planeje a recuperação.",source="FireAxe",base="Knife"},
 Sledgehammer={title="MARRETA",class="CORPO A CORPO",slot=3,mag=0,reserve=0,damage=120,cooldown=1.35,range=7.5,length=3.7,level=6,price=1100,description="Impacto máximo e recuperação lenta. Poderosa contra um alvo por golpe.",source="Sledgehammer",base="Knife"},
}
return E

