EbonAPI = EbonAPI or {}

local type, tonumber, setmetatable, rawset = type, tonumber, setmetatable, rawset
local find, sub, match, gmatch = string.find, string.sub, string.match, string.gmatch

local DATA = [[

10000=carac_pct,force,1,autre,sans_mesure,,,2,
10001=carac_pct,force,1,autre,sans_mesure,,,4,
10002=carac_pct,force,1,autre,sans_mesure,,,6,
10003=carac_pct,force,1,autre,sans_mesure,,,8,
10004=carac_pct,force,1,autre,sans_mesure,,,10,
10010=carac_pct,agilite,1,autre,sans_mesure,,,2,
10011=carac_pct,agilite,1,autre,sans_mesure,,,4,
10012=carac_pct,agilite,1,autre,sans_mesure,,,6,
10013=carac_pct,agilite,1,autre,sans_mesure,,,8,
10014=carac_pct,agilite,1,autre,sans_mesure,,,10,
10020=carac_pct,intelligence,1,autre,sans_mesure,,,2,
10021=carac_pct,intelligence,1,autre,sans_mesure,,,4,
10022=carac_pct,intelligence,1,autre,sans_mesure,,,6,
10023=carac_pct,intelligence,1,autre,sans_mesure,,,8,
10024=carac_pct,intelligence,1,autre,sans_mesure,,,10,
10030=inflige_pct,,1,infliges,sans_mesure,,,2,
10031=inflige_pct,,1,infliges,sans_mesure,,,3,
10032=inflige_pct,,1,infliges,sans_mesure,,,5,
10033,10071=inflige_pct,,1,infliges,sans_mesure,,,6,
10034=inflige_pct,,1,infliges,sans_mesure,,,8,
10040=crit,,1,autre,sans_mesure,,,2,
10041=crit,,1,autre,sans_mesure,,,3,
10042=crit,,1,autre,sans_mesure,,,5,
10043=crit,,1,autre,sans_mesure,,,6,
10044=crit,,1,autre,sans_mesure,,,8,
10050=crit_degats,,1,autre,sans_mesure,,,5,
10051=crit_degats,,1,autre,sans_mesure,,,8,
10052=crit_degats,,1,autre,sans_mesure,,,12,
10053=crit_degats,,1,autre,sans_mesure,,,17,
10054=crit_degats,,1,autre,sans_mesure,,,25,
10060,10061,10062,10063,10064,10120,10121,10122,10123,10124,10140,10141,10142,10143,10144,10410,10411,10412,10413,10414,10420,10421,10422,10423,10424,10430,10431,10432,10433,10434,10450,10451,10452,10453,10454,10520,10521,10522,10523,10524,10530,10531,10532,10533,10534,10540,10541,10542,10543,10544,10590,10591,10592,10593,10594,10620,10621,10622,10623,10624,10690,10691,10692,10693,10694,10710,10711,10712,10713,10714,10800,10801,10802,10803,10804,11000,11001,11002,11003,11004,11150,11151,11152,11153,11154,11210,11211,11212,11213,11214,11270,11271,11272,11273,11274,11390,11391,11392,11393,11394,11410,11411,11412,11413,11414,11440,11441,11442,11443,11444,11460,11461,11462,11463,11464,11500,11501,11502,11503,11504,11580,11581,11582,11583,11584,11590,11591,11592,11593,11594,11680,11681,11682,11683,11684,11700,11701,11702,11703,11704,11740,11741,11742,11743,11744,11750,11751,11752,11753,11754,11770,11771,11772,11773,11774,11790,11791,11792,11793,11794,11820,11821,11822,11823,11824,11860,11861,11862,11863,11864,11890,11891,11892,11893,11894,11920,11921,11922,11923,11924,11940,11941,11942,11943,11944,12000,12001,12002,12003,12004,12040,12041,12042,12043,12044,12060,12061,12062,12063,12064,12130,12131,12132,12133,12134,12240,12241,12242,12243,12244,12300,12301,12302,12303,12304,12310,12311,12312,12313,12314,12350,12351,12352,12353,12354,12360,12361,12362,12363,12364,12400,12401,12402,12403,12404,12420,12421,12422,12423,12424,12430,12431,12432,12433,12434,12460,12461,12462,12463,12464,12470,12471,12472,12473,12474,12520,12521,12522,12523,12524,12530,12531,12532,12533,12534,12580,12581,12582,12583,12584,12590,12591,12592,12593,12594,12600,12601,12602,12603,12604,12650,12651,12652,12653,12654,12660,12661,12662,12663,12664,12760,12761,12762,12763,12764,12770,12771,12772,12773,12774=non_chiffrable,,,,non,,,,
10070=inflige_pct,,1,infliges,sans_mesure,,,4,
10072,12080=inflige_pct,,1,infliges,sans_mesure,,,10,
10073=inflige_pct,,1,infliges,sans_mesure,,,14,
10074=inflige_pct,,1,infliges,sans_mesure,,,20,
10080=crit_degats,,1,autre,journal,,,10,
10081=crit_degats,,1,autre,journal,,,16,
10082=crit_degats,,1,autre,journal,,,24,
10083=crit_degats,,1,autre,journal,,,34,
10084=crit_degats,,1,autre,journal,,,50,
10090,10100,10812=declenchement,,1,autre,journal,par_min,,,6
10091=declenchement,,1,autre,journal,par_min,,,9
10092=declenchement,,1,autre,journal,par_min,,,14
10093=declenchement,,1,autre,journal,par_min,,,20
10094,10104=declenchement,,1,autre,journal,par_min,,,30
10101,10554,10814=declenchement,,1,autre,journal,par_min,,,10
10102=declenchement,,1,autre,journal,par_min,,,15
10103=declenchement,,1,autre,journal,par_min,,,22
10110=declenchement,,1,infliges,journal,par_min,,,5
10111=declenchement,,1,infliges,journal,par_min,,,8
10112=declenchement,,1,infliges,journal,par_min,,,12
10113=declenchement,,1,infliges,journal,par_min,,,17
10114=declenchement,,1,infliges,journal,par_min,,,25
10130=inflige_pct,,1,infliges,sans_mesure,,,10,;hate,,1,autre,sans_mesure,,,5,
10131=inflige_pct,,1,infliges,sans_mesure,,,16,;hate,,1,autre,sans_mesure,,,8,
10132=inflige_pct,,1,infliges,sans_mesure,,,24,;hate,,1,autre,sans_mesure,,,12,
10133=inflige_pct,,1,infliges,sans_mesure,,,34,;hate,,1,autre,sans_mesure,,,17,
10134=inflige_pct,,1,infliges,sans_mesure,,,50,;hate,,1,autre,sans_mesure,,,25,
10150=degats_periodiques,,1,infliges,journal,,,13,
10151=degats_periodiques,,1,infliges,journal,,,21,
10152,10201,10211,11021,12321,12391=degats_periodiques,,1,infliges,journal,,,32,
10153=degats_periodiques,,1,infliges,journal,,,45,
10154=degats_periodiques,,1,infliges,journal,,,67,
10160=degats_periodiques,,1,infliges,journal,,,27,
10161=degats_periodiques,,1,infliges,journal,,,43,
10162=degats_periodiques,,1,infliges,journal,,,63,
10163=degats_periodiques,,1,infliges,journal,,,90,
10164=degats_periodiques,,1,infliges,journal,,,135,
10170=degats_periodiques,,1,infliges,journal,toutes_s,153700,27,2;inflige_pct,,1,infliges,journal,,,1,
10171=degats_periodiques,,1,infliges,journal,toutes_s,153700,43,2;inflige_pct,,1,infliges,journal,,,2,
10172=degats_periodiques,,1,infliges,journal,toutes_s,153700,63,2;inflige_pct,,1,infliges,journal,,,3,
10173=degats_periodiques,,1,infliges,journal,toutes_s,153700,90,2;inflige_pct,,1,infliges,journal,,,4,
10174=degats_periodiques,,1,infliges,journal,toutes_s,153700,135,2;inflige_pct,,1,infliges,journal,,,5,
10180,10190,10310,10320,10330,10750=declenchement,,1,infliges,journal,,,27,
10181,10191,10311,10321,10331,10751=declenchement,,1,infliges,journal,,,43,
10182,10192,10312,10322,10332,10752=declenchement,,1,infliges,journal,,,63,
10183,10193,10313,10323,10333,10753=declenchement,,1,infliges,journal,,,90,
10184,10194,10314,10324,10334,10754,11063,11113,11143,11383,11603,11613,12073,12413,12453,12633,12723=declenchement,,1,infliges,journal,,,135,
10200,10210,10344,11020,11631,12320,12390=degats_periodiques,,1,infliges,journal,,,20,
10202,10212,11022,11181,11431,11561,11961,12011,12141,12201,12322,12371,12392=degats_periodiques,,1,infliges,journal,,,48,
10203,10213,11023,12323,12393=degats_periodiques,,1,infliges,journal,,,68,
10204,10214,11024,11183,11563,11963,12143,12203,12324,12373,12394=degats_periodiques,,1,infliges,journal,,,100,
10220,10230,10240,10250,10270,10290,11324,11670,11710,11721,11910,12030,12162,12620,12670=declenchement,,1,infliges,journal,,,20,
10221,10231,10241,10251,10271,10291,10302,12031,12671=declenchement,,1,infliges,journal,,,32,
10222,10232,10242,10252,10272,10292,11121,11171,11301,11311,11341,11371,11471,11531,11551,11871,11901,11931,11951,11981,12021,12032,12091,12151,12571,12672,12751=declenchement,,1,infliges,journal,,,48,
10223,10233,10243,10253,10273,10293,12033,12673=declenchement,,1,infliges,journal,,,68,
10224,10234,10244,10254,10274,10294,11123,11173,11303,11313,11343,11373,11473,11533,11553,11873,11903,11933,11953,11983,12023,12034,12093,12153,12573,12674,12753=declenchement,,1,infliges,journal,,,100,
10260=degats_periodiques,,1,infliges,journal,toutes_s,,13,3;declenchement,,1,infliges,journal,une_fois_toutes_s,,,6
10261=degats_periodiques,,1,infliges,journal,toutes_s,,21,3;declenchement,,1,infliges,journal,une_fois_toutes_s,,,6
10262=degats_periodiques,,1,infliges,journal,toutes_s,,32,3;declenchement,,1,infliges,journal,une_fois_toutes_s,,,6
10263=degats_periodiques,,1,infliges,journal,toutes_s,,45,3;declenchement,,1,infliges,journal,une_fois_toutes_s,,,6
10264=degats_periodiques,,1,infliges,journal,toutes_s,,67,3;declenchement,,1,infliges,journal,une_fois_toutes_s,,,6
10280=degats_periodiques,,1,infliges,journal,toutes_s,,13,3
10281=degats_periodiques,,1,infliges,journal,toutes_s,,21,3
10282=degats_periodiques,,1,infliges,journal,toutes_s,,32,3
10283=degats_periodiques,,1,infliges,journal,toutes_s,,45,3
10284=degats_periodiques,,1,infliges,journal,toutes_s,,67,3
10300=declenchement,,1,infliges,journal,,,13,
10301=declenchement,,1,infliges,journal,,,21,
10303=declenchement,,1,infliges,journal,,,45,
10304=declenchement,,1,infliges,journal,,,67,
10340=degats_periodiques,,1,infliges,journal,,,4,
10341=degats_periodiques,,1,infliges,journal,,,7,
10342,11350,11450,11520,12190,12210,12330,12380,12550,12610,12690=degats_periodiques,,1,infliges,journal,,,10,
10343=degats_periodiques,,1,infliges,journal,,,14,
10350,10360=declenchement,,1,infliges,journal,une_fois_toutes_s,,27,30
10351,10361=declenchement,,1,infliges,journal,une_fois_toutes_s,,43,30
10352,10362=declenchement,,1,infliges,journal,une_fois_toutes_s,,63,30
10353,10363=declenchement,,1,infliges,journal,une_fois_toutes_s,,90,30
10354,10364=declenchement,,1,infliges,journal,une_fois_toutes_s,,135,30
10370=carac_pct,endurance,1,autre,sans_mesure,,,2,
10371=carac_pct,endurance,1,autre,sans_mesure,,,4,
10372=carac_pct,endurance,1,autre,sans_mesure,,,6,
10373=carac_pct,endurance,1,autre,sans_mesure,,,8,
10374=carac_pct,endurance,1,autre,sans_mesure,,,10,
10380=carac_pct,armure,1,autre,sans_mesure,,,8,
10381=carac_pct,armure,1,autre,sans_mesure,,,13,
10382=carac_pct,armure,1,autre,sans_mesure,,,19,
10383=carac_pct,armure,1,autre,sans_mesure,,,27,
10384=carac_pct,armure,1,autre,sans_mesure,,,40,
10390=subis_pct,,1,subis,sans_mesure,,,2,
10391,10400,11090,11280,12220=subis_pct,,1,subis,sans_mesure,,,3,
10392,10401,11091,11281,12221=subis_pct,,1,subis,sans_mesure,,,5,
10393=subis_pct,,1,subis,sans_mesure,,,6,
10394=subis_pct,,1,subis,sans_mesure,,,8,
10402,11092,11282,12222=subis_pct,,1,subis,sans_mesure,,,7,
10403=subis_pct,,1,subis,sans_mesure,,,9,
10404=subis_pct,,1,subis,sans_mesure,,,12,
10440,10441,10442,10443,10444=declenchement,,1,autre,journal,toutes_s,,,12
10460=declenchement,,1,autre,journal,une_fois_toutes_s,,,120
10461=declenchement,,1,autre,journal,une_fois_toutes_s,,,100
10462=declenchement,,1,autre,journal,une_fois_toutes_s,,,80
10463=declenchement,,1,autre,journal,une_fois_toutes_s,,,60
10464=declenchement,,1,autre,journal,une_fois_toutes_s,,,40
10470=soin,,1,soins,journal,une_fois_toutes_s,,200,3
10471=soin,,1,soins,journal,une_fois_toutes_s,,600,3
10472=soin,,1,soins,journal,une_fois_toutes_s,,1300,3
10473=soin,,1,soins,journal,une_fois_toutes_s,,2400,3
10474=soin,,1,soins,journal,une_fois_toutes_s,,4000,3
10480=soin,,1,soins,journal,toutes_s,,0.5,5
10481=soin,,1,soins,journal,toutes_s,,0.8,5
10482=soin,,1,soins,journal,toutes_s,,1.2,5
10483=soin,,1,soins,journal,toutes_s,,1.7,5
10484=soin,,1,soins,journal,toutes_s,,2.5,5
10490=carac_pct,esprit,1,autre,sans_mesure,,,3,
10491=carac_pct,esprit,1,autre,sans_mesure,,,6,
10492=carac_pct,esprit,1,autre,sans_mesure,,,9,
10493=carac_pct,esprit,1,autre,sans_mesure,,,12,
10494=carac_pct,esprit,1,autre,sans_mesure,,,15,
10500=ressource,mana,1,autre,journal,toutes_s,,0.5,5
10501=ressource,mana,1,autre,journal,toutes_s,,0.8,5
10502=ressource,mana,1,autre,journal,toutes_s,,1.2,5
10503=ressource,mana,1,autre,journal,toutes_s,,1.7,5
10504=ressource,mana,1,autre,journal,toutes_s,,2.5,5
10510,10511,10512,10513,10514=declenchement,,1,autre,journal,une_fois_toutes_s,,,6
10550=declenchement,,1,autre,journal,par_min,,,2.5
10551,10810=declenchement,,1,autre,journal,par_min,,,4
10552=declenchement,,1,autre,journal,par_min,,,5.5
10553=declenchement,,1,autre,journal,par_min,,,7
10560,10561,10562,10563,10564=declenchement,,1,autre,journal,une_fois_toutes_s,,,10
10570,10571,10572,10573,10574,12170,12171,12172,12173,12174=declenchement,,1,autre,journal,une_fois_toutes_s,,,15
10580=subis_pct,,1,subis,journal,,,1,
10581,12110=subis_pct,,1,subis,journal,,,2,
10582,11290,11830,12111,12490=subis_pct,,1,subis,journal,,,3,
10583,12112=subis_pct,,1,subis,journal,,,4,
10584,11291,11831,12113,12491=subis_pct,,1,subis,journal,,,5,
10600=inflige_pct,,1,infliges,journal,,,1,
10601,12730=inflige_pct,,1,infliges,journal,,,2,
10602,12731=inflige_pct,,1,infliges,journal,,,3,
10603,12732=inflige_pct,,1,infliges,journal,,,4,
10604,11880,12733=inflige_pct,,1,infliges,journal,,,5,
10610,11320=declenchement,,1,infliges,journal,,,5,
10611,11321=declenchement,,1,infliges,journal,,,8,
10612=declenchement,,1,infliges,journal,,,12,
10613=declenchement,,1,infliges,journal,,,17,
10614,11722,12163=declenchement,,1,infliges,journal,,,25,
10630=hate,,1,autre,journal,,,1,
10631=hate,,1,autre,journal,,,2,
10632=hate,,1,autre,journal,,,3,
10633=hate,,1,autre,journal,,,4,
10634=hate,,1,autre,journal,,,5,
10640=soin,,1,soins,journal,,,1,
10641=soin,,1,soins,journal,,,1.5,
10642=soin,,1,soins,journal,,,2.5,
10643=soin,,1,soins,journal,,,3.5,
10644,10670,11623=soin,,1,soins,journal,,,5,
10650=soin,,1,soins,sans_mesure,,,5,
10651=soin,,1,soins,sans_mesure,,,8,
10652=soin,,1,soins,sans_mesure,,,12,
10653=soin,,1,soins,sans_mesure,,,17,
10654,11251,11333,11841,11973=soin,,1,soins,sans_mesure,,,25,
10660,10762,11100,11330,11970=soin,,1,soins,sans_mesure,,,10,
10661,11101=soin,,1,soins,sans_mesure,,,16,
10662,11102=soin,,1,soins,sans_mesure,,,24,
10663,11103=soin,,1,soins,sans_mesure,,,34,
10664,11104,11403,12183=soin,,1,soins,sans_mesure,,,50,
10671=soin,,1,soins,journal,,,8,
10672=soin,,1,soins,journal,,,12,
10673=soin,,1,soins,journal,,,17,
10674,11241,11803,12261=soin,,1,soins,journal,,,25,
10680,11010,11760=vitesse_deplacement,,1,autre,sans_mesure,,,10,
10681,11761=vitesse_deplacement,,1,autre,sans_mesure,,,15,
10682,11011,11762,12540=vitesse_deplacement,,1,autre,sans_mesure,,,20,
10683,11763=vitesse_deplacement,,1,autre,sans_mesure,,,25,
10684=vitesse_deplacement,,1,autre,sans_mesure,,,35,
10700,10820,12780=vitesse_deplacement,,1,autre,journal,,,10,
10701,10821=vitesse_deplacement,,1,autre,journal,,,16,
10702,10822=vitesse_deplacement,,1,autre,journal,,,24,
10703,10823=vitesse_deplacement,,1,autre,journal,,,34,
10704,10824=vitesse_deplacement,,1,autre,journal,,,50,
10720,10730,12734=inflige_pct,,1,infliges,journal,,,6,
10721,10731,11882,12290,12480=inflige_pct,,1,infliges,journal,,,10,
10722,10732=inflige_pct,,1,infliges,journal,,,14,
10723,10733,12482=inflige_pct,,1,infliges,journal,,,20,
10724,10734,12484=inflige_pct,,1,infliges,journal,,,30,
10740=crit,,1,autre,sans_mesure,,,2,;subis_pct,,-1,subis,sans_mesure,,,1,
10741=crit,,1,autre,sans_mesure,,,4,;subis_pct,,-1,subis,sans_mesure,,,2,
10742=crit,,1,autre,sans_mesure,,,6,;subis_pct,,-1,subis,sans_mesure,,,3,
10743=crit,,1,autre,sans_mesure,,,8,;subis_pct,,-1,subis,sans_mesure,,,4,
10744=crit,,1,autre,sans_mesure,,,10,;subis_pct,,-1,subis,sans_mesure,,,5,
10760=soin,,1,soins,sans_mesure,,,4,
10761=soin,,1,soins,sans_mesure,,,6,
10763=soin,,1,soins,sans_mesure,,,14,
10764,11250,11332,11400,11840,11972,12180=soin,,1,soins,sans_mesure,,,20,
10770=carac_pct,endurance,1,autre,journal,,,5,;vitesse_deplacement,,-1,autre,journal,,,5,
10771=carac_pct,endurance,1,autre,journal,,,10,;vitesse_deplacement,,-1,autre,journal,,,10,
10772=carac_pct,endurance,1,autre,journal,,,20,;vitesse_deplacement,,-1,autre,journal,,,20,
10773=carac_pct,endurance,1,autre,journal,,,35,;vitesse_deplacement,,-1,autre,journal,,,35,
10774=carac_pct,endurance,1,autre,journal,,,50,;vitesse_deplacement,,-1,autre,journal,,,50,
10780=soin,,1,soins,journal,une_fois_toutes_s,,40,45
10781=soin,,1,soins,journal,une_fois_toutes_s,,65,45
10782=soin,,1,soins,journal,une_fois_toutes_s,,95,45
10783=soin,,1,soins,journal,une_fois_toutes_s,,135,45
10784=soin,,1,soins,journal,une_fois_toutes_s,,200,45
10790,10791,10792,10793,10794=declenchement,,1,infliges,journal,une_fois_toutes_s,,,6
10811=declenchement,,1,autre,journal,par_min,,,5
10813=declenchement,,1,autre,journal,par_min,,,8
10830=inflige_pct,,-1,infliges,sans_mesure,,,1,
10831=inflige_pct,,-1,infliges,sans_mesure,,,2,
10832=inflige_pct,,-1,infliges,sans_mesure,,,3,
10833=inflige_pct,,-1,infliges,sans_mesure,,,4,
10834=inflige_pct,,-1,infliges,sans_mesure,,,5,
10840=carac_pct,points_vie,1,autre,sans_mesure,,,5,;inflige_pct,,-1,infliges,sans_mesure,,,2,
10841=carac_pct,points_vie,1,autre,sans_mesure,,,10,;inflige_pct,,-1,infliges,sans_mesure,,,4,
10842=carac_pct,points_vie,1,autre,sans_mesure,,,15,;inflige_pct,,-1,infliges,sans_mesure,,,6,
10843=carac_pct,points_vie,1,autre,sans_mesure,,,20,;inflige_pct,,-1,infliges,sans_mesure,,,8,
10844=carac_pct,points_vie,1,autre,sans_mesure,,,25,;inflige_pct,,-1,infliges,sans_mesure,,,10,
10850=vitesse_deplacement,,1,autre,sans_mesure,,,12,;carac_pct,points_vie,-1,autre,sans_mesure,,,2,
10851=vitesse_deplacement,,1,autre,sans_mesure,,,24,;carac_pct,points_vie,-1,autre,sans_mesure,,,4,
10852=vitesse_deplacement,,1,autre,sans_mesure,,,36,;carac_pct,points_vie,-1,autre,sans_mesure,,,6,
10853=vitesse_deplacement,,1,autre,sans_mesure,,,48,;carac_pct,points_vie,-1,autre,sans_mesure,,,8,
10854=vitesse_deplacement,,1,autre,sans_mesure,,,60,;carac_pct,points_vie,-1,autre,sans_mesure,,,10,
11012,11764,12541=vitesse_deplacement,,1,autre,sans_mesure,,,30,
11013,12542=vitesse_deplacement,,1,autre,sans_mesure,,,40,
11014,12543=vitesse_deplacement,,1,autre,sans_mesure,,,50,
11030=degats_periodiques,,1,infliges,journal,toutes_s,,10,2
11031=degats_periodiques,,1,infliges,journal,toutes_s,,16,2
11032=degats_periodiques,,1,infliges,journal,toutes_s,,24,2
11033=degats_periodiques,,1,infliges,journal,toutes_s,,34,2
11034=degats_periodiques,,1,infliges,journal,toutes_s,,50,2
11040=ressource,rage,1,autre,journal,,,5,;declenchement,,1,infliges,journal,chance_pct,,,20
11041=ressource,rage,1,autre,journal,,,7,;declenchement,,1,infliges,journal,chance_pct,,,20
11042=ressource,rage,1,autre,journal,,,9,;declenchement,,1,infliges,journal,chance_pct,,,20
11043=ressource,rage,1,autre,journal,,,12,;declenchement,,1,infliges,journal,chance_pct,,,20
11044=ressource,rage,1,autre,journal,,,15,;declenchement,,1,infliges,journal,chance_pct,,,20
11050,11650,12050,12114,12640,12710=subis_pct,,1,subis,journal,,,6,
11051,11293,11651,11833,12051,12493,12641,12711=subis_pct,,1,subis,journal,,,10,
11052,11652,12052,12642,12712=subis_pct,,1,subis,journal,,,14,
11053,11653,12053,12643,12713=subis_pct,,1,subis,journal,,,20,
11054,11654,12054,12644,12714=subis_pct,,1,subis,journal,,,30,
11060,11071,11110,11131,11140,11361,11380,11481,11600,11610,11672,11712,11724,11781,11912,12070,12340,12410,12440,12450,12561,12622,12630,12720,12740=declenchement,,1,infliges,journal,,,40,
11061,11111,11141,11381,11601,11611,12071,12411,12451,12631,12721=declenchement,,1,infliges,journal,,,65,
11062,11112,11142,11382,11602,11612,12072,12412,12452,12632,12722=declenchement,,1,infliges,journal,,,95,
11064,11114,11144,11384,11604,11614,12074,12414,12454,12634,12724=declenchement,,1,infliges,journal,,,200,
11070,11120,11130,11170,11300,11310,11340,11360,11370,11470,11480,11530,11550,11671,11711,11723,11780,11870,11900,11911,11930,11950,11980,12020,12090,12150,12164,12560,12570,12621,12750=declenchement,,1,infliges,journal,,,30,
11072,11132,11362,11482,11673,11713,11782,11913,12341,12441,12514,12562,12623,12741=declenchement,,1,infliges,journal,,,50,
11073,11133,11363,11483,11660,11674,11714,11783,11914,12342,12442,12563,12624,12742=declenchement,,1,infliges,journal,,,60,
11074,11134,11364,11484,11784,12564=declenchement,,1,infliges,journal,,,75,
11080=ressource,rage,1,autre,journal,,,2,
11081=ressource,rage,1,autre,journal,,,4,
11082=ressource,rage,1,autre,journal,,,6,
11083=ressource,rage,1,autre,journal,,,8,
11084=ressource,rage,1,autre,journal,,,10,
11093,11283,12223=subis_pct,,1,subis,sans_mesure,,,10,
11094,11284,12224=subis_pct,,1,subis,sans_mesure,,,15,
11122,11172,11302,11312,11342,11372,11472,11532,11552,11872,11902,11932,11952,11982,12022,12092,12152,12572,12752=declenchement,,1,infliges,journal,,,72,
11124,11174,11304,11314,11344,11374,11474,11534,11554,11874,11904,11934,11954,11984,12024,12094,12154,12574,12754=declenchement,,1,infliges,journal,,,150,
11160=ressource,rage,1,autre,sans_mesure,,,2,
11161=ressource,rage,1,autre,sans_mesure,,,3,
11162=ressource,rage,1,autre,sans_mesure,,,4,
11163=ressource,rage,1,autre,sans_mesure,,,5,
11164=ressource,rage,1,autre,sans_mesure,,,6,
11180,11430,11560,11633,11960,12010,12140,12200,12370=degats_periodiques,,1,infliges,journal,,,30,
11182,11432,11562,11962,12012,12142,12202,12372=degats_periodiques,,1,infliges,journal,,,72,
11184,11434,11564,11964,12014,12144,12204,12374=degats_periodiques,,1,infliges,journal,,,150,
11190,11490,12100=declenchement,,1,autre,journal,,,10,
11191,11491,12101=declenchement,,1,autre,journal,,,15,
11192,11492,11994,12102=declenchement,,1,autre,journal,,,20,
11193,11493,12103=declenchement,,1,autre,journal,,,25,
11194,11494,12104=declenchement,,1,autre,journal,,,30,
11200=soin,,1,soins,journal,,,300,
11201=soin,,1,soins,journal,,,480,
11202=soin,,1,soins,journal,,,720,
11203=soin,,1,soins,journal,,,1020,
11204=soin,,1,soins,journal,,,1500,
11220=subis_pct,,1,subis,journal,toutes_s,,3,10
11221=subis_pct,,1,subis,journal,toutes_s,,5,10
11222=subis_pct,,1,subis,journal,toutes_s,,7,10
11223=subis_pct,,1,subis,journal,toutes_s,,10,10
11224=subis_pct,,1,subis,journal,toutes_s,,15,10
11230,11800,11810,12790,12810=soin,,1,soins,journal,,,10,
11231,11811,12791,12811=soin,,1,soins,journal,,,16,
11232,11812,12792,12812=soin,,1,soins,journal,,,24,
11233,11813,12793,12813=soin,,1,soins,journal,,,34,
11234,11814,12794,12814=soin,,1,soins,journal,,,50,
11240,11802,12260=soin,,1,soins,journal,,,20,
11242,11804,11850,12262,12800=soin,,1,soins,journal,,,30,
11243,12263=soin,,1,soins,journal,,,35,
11244,12230,12250,12264,12270=soin,,1,soins,journal,,,40,
11252,11334,11401,11842,11974,12181=soin,,1,soins,sans_mesure,,,30,
11253,11843=soin,,1,soins,sans_mesure,,,35,
11254,11402,11844,12182=soin,,1,soins,sans_mesure,,,40,
11260,11420,12680=declenchement,,1,infliges,journal,,,120,
11261,11421,12681=declenchement,,1,infliges,journal,,,195,
11262,11422,12682=declenchement,,1,infliges,journal,,,285,
11263,11423,12683=declenchement,,1,infliges,journal,,,405,
11264,11424,12684=declenchement,,1,infliges,journal,,,600,
11292,11832,12492=subis_pct,,1,subis,journal,,,7,
11294,11834,12494=subis_pct,,1,subis,journal,,,15,
11322=declenchement,,1,infliges,journal,,,11,
11323=declenchement,,1,infliges,journal,,,14,
11331,11971=soin,,1,soins,sans_mesure,,,15,
11351,11451,11521,12191,12211,12331,12381,12551,12611,12691=degats_periodiques,,1,infliges,journal,,,16,
11352,11452,11522,12192,12212,12332,12382,12552,12612,12692=degats_periodiques,,1,infliges,journal,,,24,
11353,11453,11523,12193,12213,12333,12383,12553,12613,12693=degats_periodiques,,1,infliges,journal,,,34,
11354,11454,11524,12194,12214,12334,12384,12554,12614,12694=degats_periodiques,,1,infliges,journal,,,50,
11404,12184=soin,,1,soins,sans_mesure,,,60,
11433,12013=degats_periodiques,,1,infliges,journal,,,102,
11510=declenchement,,1,autre,journal,,,3,
11511,11990=declenchement,,1,autre,journal,,,5,
11512=declenchement,,1,autre,journal,,,7,
11513=declenchement,,1,autre,journal,,,9,
11514=declenchement,,1,autre,journal,,,12,
11540=degats_periodiques,,1,infliges,journal,toutes_s,,20,2;declenchement,,1,infliges,journal,toutes_s,,,2
11541=degats_periodiques,,1,infliges,journal,toutes_s,,32,2;declenchement,,1,infliges,journal,toutes_s,,,2
11542=degats_periodiques,,1,infliges,journal,toutes_s,,48,2;declenchement,,1,infliges,journal,toutes_s,,,2
11543=degats_periodiques,,1,infliges,journal,toutes_s,,68,2;declenchement,,1,infliges,journal,toutes_s,,,2
11544=degats_periodiques,,1,infliges,journal,toutes_s,,100,2;declenchement,,1,infliges,journal,toutes_s,,,2
11570=ressource,energie,1,autre,sans_mesure,,,6,
11571=ressource,energie,1,autre,sans_mesure,,,10,
11572=ressource,energie,1,autre,sans_mesure,,,14,
11573=ressource,energie,1,autre,sans_mesure,,,18,
11574=ressource,energie,1,autre,sans_mesure,,,24,
11620=soin,,1,soins,journal,,,2,
11621=soin,,1,soins,journal,,,3,
11622=soin,,1,soins,journal,,,4,
11624=soin,,1,soins,journal,,,6,
11630=degats_periodiques,,1,infliges,journal,,,15,
11632=degats_periodiques,,1,infliges,journal,,,25,
11634=degats_periodiques,,1,infliges,journal,,,40,
11640=ressource,energie,1,autre,journal,,,6,
11641=ressource,energie,1,autre,journal,,,8,
11642,12700=ressource,energie,1,autre,journal,,,10,
11643=ressource,energie,1,autre,journal,,,12,
11644,12701=ressource,energie,1,autre,journal,,,16,
11661=declenchement,,1,infliges,journal,,,96,
11662=declenchement,,1,infliges,journal,,,144,
11663=declenchement,,1,infliges,journal,,,204,
11664=declenchement,,1,infliges,journal,,,300,
11690=ressource,energie,1,autre,journal,une_fois_toutes_s,,40,30
11691=ressource,energie,1,autre,journal,une_fois_toutes_s,,55,30
11692=ressource,energie,1,autre,journal,une_fois_toutes_s,,70,30
11693=ressource,energie,1,autre,journal,une_fois_toutes_s,,85,30
11694=ressource,energie,1,autre,journal,une_fois_toutes_s,,100,30
11720,12161=declenchement,,1,infliges,journal,,,15,
11730=ressource,energie,1,autre,sans_mesure,,,20,
11731=ressource,energie,1,autre,sans_mesure,,,30,
11732=ressource,energie,1,autre,sans_mesure,,,40,
11733=ressource,energie,1,autre,sans_mesure,,,50,
11734=ressource,energie,1,autre,sans_mesure,,,60,
11801=soin,,1,soins,journal,,,15,
11851,12801=soin,,1,soins,journal,,,48,
11852,12802=soin,,1,soins,journal,,,72,
11853,12803=soin,,1,soins,journal,,,100,
11854,12804=soin,,1,soins,journal,,,150,
11881=inflige_pct,,1,infliges,journal,,,8,
11883=inflige_pct,,1,infliges,journal,,,12,
11884,12481=inflige_pct,,1,infliges,journal,,,15,
11991=declenchement,,1,autre,journal,,,8,
11992=declenchement,,1,autre,journal,,,11,
11993=declenchement,,1,autre,journal,,,14,
12081=inflige_pct,,1,infliges,sans_mesure,,,16,
12082=inflige_pct,,1,infliges,sans_mesure,,,24,
12083=inflige_pct,,1,infliges,sans_mesure,,,34,
12084=inflige_pct,,1,infliges,sans_mesure,,,50,
12120=declenchement,,1,infliges,journal,,,30,;declenchement,,1,infliges,journal,,,30,
12121=declenchement,,1,infliges,journal,,,48,;declenchement,,1,infliges,journal,,,48,
12122=declenchement,,1,infliges,journal,,,72,;declenchement,,1,infliges,journal,,,72,
12123=declenchement,,1,infliges,journal,,,100,;declenchement,,1,infliges,journal,,,100,
12124=declenchement,,1,infliges,journal,,,150,;declenchement,,1,infliges,journal,,,150,
12160,12510=declenchement,,1,infliges,journal,,,10,
12231,12251,12271=soin,,1,soins,journal,,,65,
12232,12252,12272=soin,,1,soins,journal,,,95,
12233,12253,12273=soin,,1,soins,journal,,,135,
12234,12254,12274=soin,,1,soins,journal,,,200,
12280=declenchement,,1,infliges,journal,chance_pct,,30,30
12281=declenchement,,1,infliges,journal,chance_pct,,40,30
12282=declenchement,,1,infliges,journal,chance_pct,,50,30
12283=declenchement,,1,infliges,journal,chance_pct,,60,30
12284=declenchement,,1,infliges,journal,chance_pct,,75,30
12291=inflige_pct,,1,infliges,journal,,,16,
12292=inflige_pct,,1,infliges,journal,,,24,
12293=inflige_pct,,1,infliges,journal,,,34,
12294=inflige_pct,,1,infliges,journal,,,50,
12343,12443,12743=declenchement,,1,infliges,journal,,,70,
12344,12444,12744=declenchement,,1,infliges,journal,,,80,
12483=inflige_pct,,1,infliges,journal,,,25,
12500=degats_periodiques,,1,infliges,journal,chance_pct,,10,20
12501=degats_periodiques,,1,infliges,journal,chance_pct,,16,20
12502=degats_periodiques,,1,infliges,journal,chance_pct,,24,20
12503=degats_periodiques,,1,infliges,journal,chance_pct,,34,20
12504=degats_periodiques,,1,infliges,journal,chance_pct,,50,20
12511=declenchement,,1,infliges,journal,,,16,
12512=declenchement,,1,infliges,journal,,,24,
12513=declenchement,,1,infliges,journal,,,34,
12544=vitesse_deplacement,,1,autre,sans_mesure,,,60,
12702=ressource,energie,1,autre,journal,,,20,
12703=ressource,energie,1,autre,journal,,,24,
12704=ressource,energie,1,autre,journal,,,30,
12781=vitesse_deplacement,,1,autre,journal,,,15,
12782=vitesse_deplacement,,1,autre,journal,,,20,
12783=vitesse_deplacement,,1,autre,journal,,,25,
12784=vitesse_deplacement,,1,autre,journal,,,30,
]]

local FIELDS = "^([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*)$"

local function number(text)
  if text ~= "" then return tonumber(text) end
end

local function text(value)
  if value ~= "" then return value end
end

local function decode(spec)
  local t, n, s, c, k, unit, sort, v, fv = match(spec, FIELDS)
  local effect = { t = t, n = text(n), s = number(s), c = text(c), k = k, v = number(v), sort = number(sort) }

  if unit ~= "" then effect.f = { u = unit, v = number(fv) } end

  return effect
end

local function build(body)
  local list, count = {}, 0

  for spec in gmatch(body, "[^;]+") do
    count = count + 1
    list[count] = decode(spec)
  end

  return list
end

local MISS_LIMIT = 512
local misses, missCount = {}, 0

local function lookup(effects, id)
  if type(id) ~= "number" or id % 1 ~= 0 or id < 0 or id > 1e9 then return nil end

  if misses[id] then return nil end

  local from = find(DATA, "\n" .. id .. "[,=]") or find(DATA, "\n[%d,]*," .. id .. "[,=]")

  if not from then
    if missCount < MISS_LIMIT then
      misses[id] = true
      missCount = missCount + 1
    end

    return nil
  end

  local lineEnd = find(DATA, "\n", from + 1, true)
  local mark = find(DATA, "=", from + 1, true)
  local list = build(sub(DATA, mark + 1, lineEnd - 1))

  rawset(effects, id, list)

  return list
end

EbonAPI.AffixEffects = setmetatable({}, { __index = lookup })
