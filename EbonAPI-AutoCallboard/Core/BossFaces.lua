local Core = AutoCallboardCore

local pairs, ipairs = pairs, ipairs

local ICONS = [[Interface\Icons\]]
local FACES = [[Interface\AddOns\EbonAPI-AutoCallboard\Media\Boss\]]

Core.BOSS_FACES = {}

for folder, bosses in pairs({
  [ICONS] = {
    ACHIEVEMENT_BOSS_KILJAEDAN = { 620920 },
    ACHIEVEMENT_BOSS_LADYVASHJ = { 620906 },
    Achievement_Boss_Anubarak = { 620083 },
    ["Achievement_Boss_Archimonde "] = { 620916 },
    Achievement_Boss_CThun = { 620903 },
    Achievement_Boss_DevourerofSouls = { 620102 },
    Achievement_Boss_Eregos = { 620095 },
    Achievement_Boss_Exarch_Maladaar = { 620058 },
    Achievement_Boss_Galdarah = { 620089 },
    Achievement_Boss_Hakkar = { 620147 },
    Achievement_Boss_Harbinger_Skyriss = { 620073 },
    Achievement_Boss_HeraldVolazj = { 620084 },
    Achievement_Boss_Illidan = { 620904 },
    ["Achievement_Boss_Kael'thasSunstrider_01"] = { 620915, 620070 },
    Achievement_Boss_KargathBladefist_01 = { 620068 },
    Achievement_Boss_KelThuzad_01 = { 620912 },
    Achievement_Boss_KelidanTheBreaker = { 620050 },
    Achievement_Boss_Keristrasza = { 620081 },
    Achievement_Boss_KingYmiron = { 620104 },
    Achievement_Boss_LichKing = { 620908 },
    Achievement_Boss_LordMarrowgar = { 620117 },
    Achievement_Boss_Magtheridon = { 620120 },
    Achievement_Boss_Malygos_01 = { 620917 },
    Achievement_Boss_Murmur = { 620064 },
    Achievement_Boss_Nefarion = { 620905 },
    Achievement_Boss_Nexus_Prince_Shaffar = { 620056 },
    Achievement_Boss_Onyxia = { 620913 },
    Achievement_Boss_OssirianTheUnscarred = { 620914 },
    Achievement_Boss_PathaleonTheCalculator = { 620077 },
    Achievement_Boss_Prince_Malchezaar = { 620909 },
    Achievement_Boss_Quagmirran = { 620052 },
    Achievement_Boss_Ragnaros = { 620911 },
    Achievement_Boss_Sartharion_01 = { 620918 },
    Achievement_Boss_ScourgelordTyrannus = { 620098 },
    Achievement_Boss_Sjonnir = { 620091 },
    Achievement_Boss_TalonKingIkiss = { 620062 },
    Achievement_Boss_TheFlameLeviathan_01 = { 620142 },
    Achievement_Boss_Warlord_Kalithresh = { 620066 },
    Achievement_Boss_WarpSplinter = { 620075 },
    Achievement_Boss_YoggSaron_01 = { 620922 },
    Achievement_Boss_Zuljin = { 620924 },
    Achievement_Boss_theBlackStalker = { 620054 },
    achievement_boss_gruul = { 620907 },
  },
  [FACES] = {
    akilzon = { 620146 },
    alar = { 620129 },
    anubrekhan = { 620124 },
    attumenthehuntsman = { 620119 },
    baltharusthewarborn = { 620136 },
    halion = { 620919 },
    highkingmaulgar = { 620115 },
    highpriestessjeklik = { 620148 },
    highwarlordnajentus = { 620109 },
    hydrosstheunstable = { 620113 },
    ingvartheplunderer = { 620079 },
    kurinnaxx = { 620127 },
    lavanthor = { 621550 },
    loken = { 620093 },
    lucifron = { 620122 },
    prophetskeram = { 620107 },
    prophettharonja = { 621549 },
    ragewinterchill = { 620131 },
    razorgoretheuntamed = { 620111 },
    sathrovarrthecorruptor = { 620138 },
  },
}) do
  for name, quests in pairs(bosses) do
    for _, quest in ipairs(quests) do Core.BOSS_FACES[quest] = folder .. name end
  end
end
