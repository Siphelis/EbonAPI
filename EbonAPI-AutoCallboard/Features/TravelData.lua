local Core = AutoCallboardCore

local function share(target, name, ...)
  for i = 1, select("#", ...) do
    target[select(i, ...)] = name
  end
end

Core.travelZones = {
  { "Alterac Mountains", 16, 0, 783.333313, -2016.666626, 1500, -366.6666565 },
  { "Arathi Highlands", 17, 0, -866.666626, -4466.666504, -133.3333282, -2533.333252 },
  { "Ashenvale", 44, 1, 1699.999878, -4066.666504, 4672.916504, 829.166626 },
  { "Azshara", 182, 1, -3277.083252, -8347.916016, 5341.666504, 1960.416626 },
  { "Azuremyst Isle", 465, 530, false, false, false, false, "draenei" },
  { "Badlands", 18, 0, -2079.166504, -4566.666504, -5889.583008, -7547.916504 },
  { "Blade's Edge Mountains", 476, 530, 8845.833008, 3420.833252, 4408.333008, 791.666626 },
  { "Blasted Lands", 20, 0, -1241.666626, -4591.666504, -10566.66602, -12800 },
  { "Bloodmyst Isle", 477, 530, false, false, false, false, "draenei" },
  { "Borean Tundra", 487, 571, 8570.830078, 2806.25, 4897.919922, 1054.170044 },
  { "Burning Steppes", 30, 0, -266.6666565, -3195.833252, -7031.249512, -8983.333008 },
  { "Crystalsong Forest", 511, 571, 1443.75, -1279.170044, 6502.080078, 4687.5 },
  { "Dalaran", 505.1, 571, 1052.51001, 222.4949951, 6066.669922, 5513.330078 },
  { "Darkshore", 43, 1, 2941.666504, -3608.333252, 8333.333008, 3966.666504 },
  { "Darnassus", 382, 1, 2938.362793, 1880.029541, 10238.31641, 9532.586914 },
  { "Deadwind Pass", 33, 0, -833.333313, -3333.333252, -9866.666016, -11533.33301 },
  { "Desolace", 102, 1, 4233.333008, -262.5, 452.083313, -2545.833252 },
  { "Dragonblight", 489, 571, 3627.080078, -1981.25, 5575, 1835.420044 },
  { "Dun Morogh", 28, 0, 1802.083252, -3122.916504, -3877.083252, -7160.416504 },
  { "Durotar", 5, 1, -1962.499878, -7249.999512, 1808.333252, -1716.666626 },
  { "Duskwood", 35, 0, 833.333313, -1866.666626, -9716.666016, -11516.66602 },
  { "Dustwallow Marsh", 142, 1, -974.999939, -6225, -2033.333252, -5533.333008 },
  { "Eastern Plaguelands", 24, 0, -2185.416504, -6056.25, 3799.999756, 1218.75 },
  { "Elwynn Forest", 31, 0, 1535.416626, -1935.416626, -7939.583008, -10254.16602 },
  { "Eversong Woods", 463, 530, false, false, false, false, "bloodelf" },
  { "Felwood", 183, 1, 1641.666626, -4108.333008, 7133.333008, 3299.999756 },
  { "Feralas", 122, 1, 5441.666504, -1508.333252, -2366.666504, -6999.999512 },
  { "Ghostlands", 464, 530, false, false, false, false, "bloodelf" },
  { "Grizzly Hills", 491, 571, -1110.420044, -6360.419922, 5516.669922, 2016.670044 },
  { "Hellfire Peninsula", 466, 530, 5539.583008, 375, 1481.25, -1962.499878 },
  { "Hillsbrad Foothills", 25, 0, 1066.666626, -2133.333252, 400, -1733.333252 },
  { "Howling Fjord", 492, 571, -1397.920044, -7443.75, 3116.669922, -914.5830078 },
  { "Hrothgar's Landing", 542, 571, 2797.919922, -879.1669922, 10781.2998, 8329.169922 },
  { "Icecrown", 493, 571, 5443.75, -827.0830078, 9427.080078, 5245.830078 },
  { "Ironforge", 342, 0, -713.5913696, -1504.216431, -4569.241211, -5096.845703 },
  { "Isle of Quel'Danas", 500, 530, false, false, false, false, "bloodelf" },
  { "Loch Modan", 36, 0, -1993.749878, -4752.083008, -4487.5, -6327.083008 },
  { "Moonglade", 242, 1, -1381.25, -3689.583252, 8491.666016, 6952.083008 },
  { "Mulgore", 10, 1, 2047.916626, -3089.583252, -272.9166565, -3697.916504 },
  { "Nagrand", 478, 530, 10295.83301, 4770.833008, 41.66666412, -3641.666504 },
  { "Netherstorm", 480, 530, 5483.333008, -91.66666412, 5456.25, 1739.583252 },
  { "Orgrimmar", 322, 1, -3680.601074, -5083.205566, 2273.877197, 1338.460571 },
  { "Redridge Mountains", 37, 0, -1570.833252, -3741.666504, -8575, -10022.91602 },
  { "Searing Gorge", 29, 0, -322.9166565, -2554.166504, -6100, -7587.499512 },
  { "Shadowmoon Valley", 474, 530, 4225, -1275, -1947.916626, -5614.583008 },
  { "Shattrath City", 482, 530, 6135.258789, 4829.008789, -1473.954468, -2344.787842 },
  { "Sholazar Basin", 494, 571, 6929.169922, 2572.919922, 7287.5, 4383.330078 },
  { "Silithus", 262, 1, 2537.5, -945.8339844, -5958.333984, -8281.25 },
  { "Silvermoon City", 481, 530, false, false, false, false, "bloodelf" },
  { "Silverpine Forest", 22, 0, 3449.999756, -750, 1666.666626, -1133.333252 },
  { "Stonetalon Mountains", 82, 1, 3245.833252, -1637.499878, 2916.666504, -339.583313 },
  { "Stormwind City", 302, 0, 1380.971436, 36.70063019, -8278.850586, -9175.205078 },
  { "Stranglethorn Vale", 38, 0, 2220.833252, -4160.416504, -11168.75, -15422.91602 },
  { "Swamp of Sorrows", 39, 0, -2222.916504, -4516.666504, -9620.833008, -11150 },
  { "Tanaris", 162, 1, -218.7499847, -7118.749512, -5875, -10475 },
  { "Teldrassil", 42, 1, 3814.583252, -1277.083252, 11831.25, 8437.5 },
  { "Terokkar Forest", 479, 530, 7083.333008, 1683.333252, -999.999939, -4600 },
  { "The Barrens", 12, 1, 2622.916504, -7510.416504, 1612.499878, -5143.75 },
  { "The Exodar", 472, 530, false, false, false, false, "draenei" },
  { "The Hinterlands", 27, 0, -1575, -5425, 1466.666626, -1100 },
  { "The Storm Peaks", 496, 571, 1841.670044, -5270.830078, 10197.90039, 5456.25 },
  { "Thousand Needles", 62, 1, -433.333313, -4833.333008, -3966.666504, -6899.999512 },
  { "Thunder Bluff", 363, 1, 516.666626, -527.083313, -849.999939, -1545.833252 },
  { "Tirisfal Glades", 21, 0, 3033.333252, -1485.416626, 3837.499756, 824.999939 },
  { "Un'Goro Crater", 202, 1, 533.333313, -3166.666504, -5966.666504, -8433.333008 },
  { "Undercity", 383, 0, 873.192627, -86.18240356, 1877.945312, 1237.841187 },
  { "Western Plaguelands", 23, 0, 416.6666565, -3883.333252, 3366.666504, 499.9999695 },
  { "Westfall", 40, 0, 3016.666504, -483.333313, -9400, -11733.33301 },
  { "Wetlands", 41, 0, -389.583313, -4525, -2147.916504, -4904.166504 },
  { "Wintergrasp", 502, 571, 4329.169922, 1354.170044, 5716.669922, 3733.330078 },
  { "Winterspring", 282, 1, -316.6666565, -7416.666504, 8533.333008, 3799.999756 },
  { "Zangarmarsh", 468, 530, 9475, 4447.916504, 1935.416626, -1416.666626 },
  { "Zul'Drak", 497, 571, -600, -5593.75, 7668.75, 4339.580078 },
}

Core.travelAreaNames = {}

do
  local t = Core.travelAreaNames
  share(t, "Dun Morogh", 1,77,131,132,134,135,136,137,138,189,211,212,716,800,801,802,803,804,805,806,807,808,809,2102)
  share(t, "Westfall", 2,20,26,40,107,108,109,111,113,115,219,916,917,918,919,920,921,922,1518,4668)
  share(t, "Badlands", 3,337,338,339,340,341,342,343,344,345,346,347,1877,1878,1879,1897,1898)
  share(t, "Blasted Lands", 4,72,73,1437,1438,1439,1440,1441,1457,2517)
  share(t, "Stranglethorn Vale", 7,19,33,35,37,43,99,100,101,102,103,104,105,106,117,122,123,125,126,127,128,129,297,301,302,303,310,311,312,477,1577,1578,1737,1738,1739,1740,1741,1742,1757,1758,1759,1760,2177,2338,3357)
  share(t, "Swamp of Sorrows", 8,74,75,76,116,300,657,1777,1778,1779,1780,1797,1798,1817,1978)
  share(t, "Elwynn Forest", 9,12,18,23,24,34,53,54,55,56,57,59,60,61,62,63,64,80,86,87,88,89,91,92,120,797,798)
  share(t, "Duskwood", 10,13,32,42,93,94,121,241,242,243,244,245,492,536,576,799,856,1097,1098,2098,2161)
  share(t, "Wetlands", 11,118,150,205,298,299,309,1016,1017,1018,1020,1021,1022,1023,1024,1025,1036,1037,1038,1039,2103,2104)
  share(t, "Durotar", 14,362,363,364,365,366,367,368,369,370,371,372,373,374,375,393,407,410,638,639,640,816,817,1296,1297,2337,2979)
  share(t, "Dustwallow Marsh", 15,403,496,497,498,499,500,501,502,503,504,505,506,507,508,509,510,511,512,513,514,515,516,517,518,2079,2158,2302,4010,4046,4047,4049)
  share(t, "Azshara", 16,1216,1217,1218,1219,1220,1221,1222,1223,1224,1225,1226,1227,1228,1229,1230,1231,1232,1233,1234,1235,1236,1237,1256,2497,3137,3138,3140)
  share(t, "The Barrens", 17,359,378,379,380,381,382,383,384,385,386,387,388,390,391,392,401,458,720,877,1156,1157,1597,1598,1599,1600,1601,1602,1603,1697,1698,1699,1700,1701,1702,1703,1704,1718,2138,2157,2757)
  share(t, "Western Plaguelands", 28,190,192,193,195,196,197,198,199,200,201,202,203,813,2297,2298,2620,3197)
  share(t, "Alterac Mountains", 36,277,278,279,280,281,282,283,284,1357,1677,1678,1679,1680,1681,1682,1683,1684,3486)
  share(t, "Loch Modan", 38,142,143,144,145,146,147,149,556,838,839,923,924,925,936,2101)
  share(t, "Deadwind Pass", 41,2558,2559,2560,2561,2563,2697,2837,2937,2938)
  share(t, "Redridge Mountains", 44,68,69,70,71,95,96,97,98,996,997,998,999,1000,1001,1002,2099)
  share(t, "Arathi Highlands", 45,313,314,315,316,317,318,320,321,322,323,324,325,326,327,328,333,334,335,336,1837,1858)
  share(t, "Burning Steppes", 46,249,250,251,252,253,255,2417,2418,2419,2420,2421)
  share(t, "The Hinterlands", 47,307,348,349,350,351,352,353,354,355,356,1880,1881,1882,1883,1884,1885,1886,1887,1917,3317)
  share(t, "Searing Gorge", 51,246,247,1442,1443,1444,1446,1957,1958,1959)
  share(t, "Dragonblight", 65,4151,4152,4153,4154,4155,4156,4157,4158,4160,4161,4162,4163,4164,4165,4166,4167,4168,4169,4170,4171,4172,4173,4174,4175,4176,4177,4178,4179,4180,4181,4182,4183,4184,4185,4186,4187,4188,4189,4190,4191,4192,4193,4194,4195,4198,4223,4224,4225,4227,4230,4232,4233,4234,4241,4243,4246,4253,4254,4256)
  share(t, "Dragonblight", 4257,4396,4414,4478,14287,14336,14337,14338,14339,14340,14341)
  share(t, "Zul'Drak", 66,4275,4276,4278,4279,4280,4294,4299,4309,4310,4311,4312,4313,4314,4315,4316,4317,4318,4319,4320,4321,4322,4323,4324,4325,4326,4327,4328,4329,4371,4372,4373,4374,4390,4468,4469,4481,4489,4579)
  share(t, "The Storm Peaks", 67,4418,4419,4420,4421,4422,4423,4424,4425,4426,4427,4428,4429,4430,4431,4432,4433,4434,4435,4436,4437,4438,4439,4440,4441,4442,4443,4444,4446,4447,4448,4449,4450,4451,4452,4453,4454,4455,4457,4458,4459,4460,4461,4462,4463,4464,4465,4466,4472,4473,4476,4484,4485,4486,4487,4488,4490,4495,4499,4502)
  share(t, "The Storm Peaks", 4535,4536,4542,4543,4547,4592,4621,4629,4631)
  share(t, "Tirisfal Glades", 85,152,153,154,155,156,157,158,159,160,161,162,163,164,165,166,167,168,169,173,459,810,811,812,2117,2118,2119)
  share(t, "Silverpine Forest", 130,172,204,213,226,227,228,229,230,231,232,233,235,236,237,238,239,240,305,306,926,927,928)
  share(t, "Eastern Plaguelands", 139,1019,2258,2259,2260,2261,2262,2263,2264,2265,2266,2267,2268,2269,2270,2271,2272,2273,2274,2275,2276,2277,2278,2299,2619,2621,2622,2623,2624,2625,2626,2627,4067,4281,4544,4545,4546)
  share(t, "Teldrassil", 141,186,187,188,256,257,258,259,260,261,262,263,264,265,266,478,696,697,698,699,700,701,702,736)
  share(t, "Darkshore", 148,442,443,444,445,446,447,448,449,450,452,453,454,455,456,2077,2078)
  share(t, "Utgarde Keep", 206)
  share(t, "Shadowfang Keep", 209)
  share(t, "Icecrown", 210,4417,4467,4470,4477,4492,4496,4497,4498,4501,4503,4504,4505,4506,4507,4508,4509,4510,4511,4512,4513,4514,4515,4516,4517,4518,4519,4520,4521,4523,4524,4525,4526,4527,4528,4529,4530,4531,4533,4537,4540,4541,4580,4588,4591,4593,4594,4595,4596,4597,4615,4622,4658,4666,4667,4669,4670,4671,4672,4673)
  share(t, "Icecrown", 4674,4676,4677,4692,4743,4862,14285,14334,14335)
  share(t, "Mulgore", 215,220,221,222,223,224,225,358,360,396,397,398,399,404,470,471,472,473,474,475,476,637,818,819,820,821,2137)
  share(t, "Hillsbrad Foothills", 267,271,272,275,285,286,287,288,289,290,294,295,896,1056)
  share(t, "Ashenvale", 331,411,412,413,414,415,416,417,418,419,420,421,422,424,425,426,427,428,429,430,431,432,433,434,435,436,437,438,441,1276,2301,2357,2358,2359,2360,2457,2637,2897,3177,3319)
  share(t, "Feralas", 357,489,1099,1100,1101,1102,1103,1104,1105,1106,1107,1108,1109,1110,1111,1112,1113,1114,1115,1116,1117,1118,1119,1120,1121,1136,1137,2518,2519,2520,2521,2522,3117)
  share(t, "Felwood", 361,1761,1762,1763,1764,1765,1766,1767,1768,1769,1770,1771,1997,1998,2478,2479,2480,2481,2618)
  share(t, "Grizzly Hills", 394,395,4159,4199,4200,4203,4204,4205,4206,4207,4208,4209,4210,4211,4212,4213,4214,4215,4216,4217,4218,4219,4220,4221,4222,4229,4231,4235,4236,4237,4238,4239,4240,4242,4244,4245,4247,4248,4249,4250,4251,4255,4259,4262,4266,4267,4268,4270,4366,4456,4475,4480,4482,4491,4646)
  share(t, "Thousand Needles", 400,439,479,480,481,482,483,484,485,486,487,488,1557,2097,2237,2238,2239,2240,2303,3037,3038,3039)
  share(t, "Desolace", 405,596,597,598,599,600,602,603,604,606,607,608,609,2198,2217,2404,2405,2406,2407,2408,2617,2657)
  share(t, "Stonetalon Mountains", 406,460,461,463,464,465,466,467,468,469,636,1076,1277,2160,2537,2538,2539,2540,2541,3157)
  share(t, "Tanaris", 440,976,977,979,980,981,982,983,984,985,986,987,988,989,990,991,992,1336,1937,1938,1939,1940,2317,2857)
  share(t, "Un'Goro Crater", 490,537,538,539,540,541,542,543,1942,1943,4381,4382)
  share(t, "Razorfen Kraul", 491)
  share(t, "Moonglade", 493,656,2361,2362,2363)
  share(t, "Howling Fjord", 495,3980,3981,3982,3984,3985,3986,3987,3988,3989,3990,3991,3992,3993,3994,3995,3996,3997,3998,3999,4000,4001,4002,4003,4004,4005,4006,4007,4018,4048,4050,4051,4052,4053,4054,4055,4056,4057,4058,4059,4060,4061,4062,4063,4064,4065,4066,4068,4069,4070,4071,4073,4074,4077,4079,4226,4252,4260,4261,4263)
  share(t, "Howling Fjord", 4379,4380,4402,4403,4404,4474,4479,4532,4534)
  share(t, "Winterspring", 618,2241,2242,2243,2244,2245,2246,2247,2248,2249,2250,2251,2252,2253,2254,2255,2256,3139)
  share(t, "The Stockade", 717)
  share(t, "Wailing Caverns", 718)
  share(t, "Blackfathom Deeps", 719)
  share(t, "Gnomeregan", 721)
  share(t, "Razorfen Downs", 722)
  share(t, "Scarlet Monastery", 796)
  share(t, "Zul'Farrak", 1176)
  share(t, "Utgarde Pinnacle", 1196)
  share(t, "Uldaman", 1337)
  share(t, "Silithus", 1377,2737,2738,2739,2740,2741,2742,2743,2744,3077,3097,3098,3099,3100,3257,3425,3426,3427,3446,3447,3454)
  share(t, "The Temple of Atal'Hakkar", 1477)
  share(t, "Undercity", 1497,4617)
  share(t, "Stormwind City", 1519,1617,4411)
  share(t, "Ironforge", 1537,4679)
  share(t, "The Deadmines", 1581)
  share(t, "Blackrock Spire", 1583)
  share(t, "Blackrock Depths", 1584,1585)
  share(t, "Orgrimmar", 1637)
  share(t, "Thunder Bluff", 1638,1639,1640,1641,2197)
  share(t, "Darnassus", 1657,1658,1659,1660,1661,1662)
  share(t, "Zul'Gurub", 1977)
  share(t, "Stratholme", 2017)
  share(t, "Scholomance", 2057)
  share(t, "Maraudon", 2100)
  share(t, "Onyxia's Lair", 2159)
  share(t, "The Black Morass", 2366)
  share(t, "Old Hillsbrad Foothills", 2367)
  share(t, "Ragefire Chasm", 2437)
  share(t, "Dire Maul", 2557)
  share(t, "Alterac Valley", 2597)
  share(t, "Blackwing Lair", 2677)
  share(t, "Molten Core", 2717)
  share(t, "Crystalsong Forest", 2817,4549,4550,4551,4552,4553,4554,4555,4556,4557,4558,4559)
  share(t, "Warsong Gulch", 3277)
  share(t, "Arathi Basin", 3358)
  share(t, "Ahn'Qiraj", 3428)
  share(t, "Ruins of Ahn'Qiraj", 3429)
  share(t, "Eversong Woods", 3430,3431,3432,3460,3461,3462,3463,3464,3465,3466,3467,3468,3469,3470,3471,3472,3473,3474,3475,3476,3480,3481,3482,3484,3485,3531,3532,3533,3534,3558,3662,3663,3664,3665,3911,3912,3913,3914)
  share(t, "Ghostlands", 3433,3488,3489,3490,3491,3492,3493,3494,3495,3496,3497,3498,3499,3500,3501,3502,3503,3504,3505,3506,3507,3508,3509,3510,3511,3512,3513,3514,3515,3516,3517,3823,3856,3861)
  share(t, "Naxxramas", 3456)
  share(t, "Karazhan", 3457)
  share(t, "Azuremyst Isle", 3479,3524,3526,3527,3528,3529,3530,3559,3560,3561,3564,3566,3567,3568,3569,3570,3571,3572,3573,3574,3575,3576,3577,3578,3579,3580,3581,3639,3857,3915,3916)
  share(t, "Hellfire Peninsula", 3483,3536,3538,3539,3541,3542,3543,3544,3546,3547,3548,3549,3550,3551,3552,3553,3554,3555,3556,3582,3669,3670,3671,3765,3793,3794,3795,3796,3797,3798,3799,3800,3801,3802,3803,3804,3806,3807,3808,3809,3810,3811,3812,3813,3814,3815,3816,3835,3838,3884,3920,3955)
  share(t, "Silvermoon City", 3487,3704)
  share(t, "Nagrand", 3518,3609,3610,3611,3613,3614,3615,3616,3617,3618,3619,3620,3621,3622,3623,3624,3625,3626,3627,3628,3629,3630,3631,3632,3633,3634,3635,3636,3637,3638,3666,3672,3673,3699,3700,3701,3705,3760,3761,3762,3763,3764,3788,3839)
  share(t, "Terokkar Forest", 3519,3674,3675,3676,3677,3678,3679,3680,3681,3682,3683,3684,3685,3686,3687,3689,3690,3691,3692,3693,3694,3695,3696,3697,3719,3858,3859,3860,3885,3886,3887,3888,3889,3890,3891,3892,3893,3894,3901,3902,3946,3956,3957,3958,3961,3973,3974,3975,3976,3977,3978,4078)
  share(t, "Shadowmoon Valley", 3520,3743,3744,3745,3746,3747,3748,3749,3750,3751,3752,3753,3754,3755,3756,3757,3758,3759,3821,3822,3926,3927,3928,3929,3930,3932,3933,3936,3937,3938,3939,3940,3941,3943,3944,3945,3947,3949,3950,3965,3966,3967)
  share(t, "Zangarmarsh", 3521,3565,3640,3641,3642,3643,3644,3645,3646,3647,3648,3649,3650,3651,3652,3653,3654,3655,3656,3657,3658,3659,3660,3661,3667,3668,3718,3720,3766,3818,3819,3841,3895)
  share(t, "Blade's Edge Mountains", 3522,3767,3768,3769,3770,3771,3772,3773,3775,3776,3777,3778,3779,3780,3781,3782,3783,3784,3785,3786,3787,3824,3825,3826,3827,3828,3829,3830,3831,3832,3833,3834,3844,3855,3862,3863,3864,3865,3866,3867,3903,3904,3918,3919,3922,3924,3925,3931,3942,3951,3952,3953,3954,3960,3962,3963,3964,3969,3970,3971)
  share(t, "Blade's Edge Mountains", 3972,4008)
  share(t, "Netherstorm", 3523,3712,3721,3722,3723,3724,3725,3726,3727,3728,3729,3730,3731,3732,3733,3734,3735,3736,3737,3738,3739,3740,3741,3742,3837,3842,3850,3851,3852,3854,3868,3873,3874,3875,3876,3877,3878,3879,3880,3881,3882,3883,3900,3921,3934,3935)
  share(t, "Bloodmyst Isle", 3525,3583,3584,3585,3586,3587,3588,3589,3590,3591,3592,3593,3594,3595,3596,3597,3598,3599,3600,3601,3602,3603,3604,3608,3612,3906,3907,3908,3909,3910)
  share(t, "Hellfire Citadel", 3535)
  share(t, "Borean Tundra", 3537,4020,4021,4022,4023,4024,4025,4026,4027,4028,4029,4030,4031,4032,4033,4034,4035,4036,4037,4038,4039,4040,4041,4042,4043,4097,4098,4099,4101,4102,4103,4104,4105,4106,4107,4108,4109,4110,4111,4112,4113,4114,4115,4116,4117,4118,4119,4121,4122,4123,4124,4125,4126,4127,4128,4129,4130,4132,4133,4134)
  share(t, "Borean Tundra", 4135,4136,4137,4138,4141,4142,4143,4144,4145,4146,4147,4148,4149,4150,4269,4399,4401,4639,4640,4641,4642,14284,14321,14322,14323,14324,14325,14326,14327,14328,14329,14330,14331,14332,14333)
  share(t, "The Exodar", 3557)
  share(t, "Hellfire Ramparts", 3562)
  share(t, "Hyjal Summit", 3606)
  share(t, "Serpentshrine Cavern", 3607)
  share(t, "Shattrath City", 3703,3896,3897,3898,3899)
  share(t, "Sholazar Basin", 3711,4282,4283,4284,4285,4286,4287,4288,4289,4290,4291,4292,4293,4295,4296,4297,4300,4302,4303,4304,4306,4307,4308,4367,4368,4369,4376,4383,4385,4386,4387,4388,4389,4391,4392,4393,4400,4412,4413,4483,14286,14305,14306,14307,14308,14309,14310,14311,14312,14313,14314,14315,14316,14317,14318,14319,14320)
  share(t, "The Blood Furnace", 3713)
  share(t, "The Shattered Halls", 3714)
  share(t, "The Steamvault", 3715)
  share(t, "The Underbog", 3716)
  share(t, "The Slave Pens", 3717)
  share(t, "Shadow Labyrinth", 3789)
  share(t, "Auchenai Crypts", 3790)
  share(t, "Sethekk Halls", 3791)
  share(t, "Mana-Tombs", 3792)
  share(t, "Zul'Aman", 3805)
  share(t, "Eye of the Storm", 3820)
  share(t, "Magtheridon's Lair", 3836)
  share(t, "Tempest Keep", 3845)
  share(t, "The Botanica", 3847)
  share(t, "The Arcatraz", 3848)
  share(t, "The Mechanar", 3849)
  share(t, "Gruul's Lair", 3923)
  share(t, "Black Temple", 3959)
  share(t, "The Frozen Sea", 3979)
  share(t, "Sunwell Plateau", 4075)
  share(t, "Isle of Quel'Danas", 4080,4081,4082,4083,4084,4085,4086,4087,4088,4089,4090,4091,4092,4093)
  share(t, "The Culling of Stratholme", 4100)
  share(t, "Magisters' Terrace", 4131)
  share(t, "Drak'Tharon Keep", 4196)
  share(t, "Wintergrasp", 4197,4538,4539,4575,4576,4577,4578,4581,4582,4583,4584,4585,4586,4587,4589,4590,4611,4612,14288,14289,14290,14291,14292,14293,14294,14295,14296,14297,14298,14299,14300,14301,14302,14303,14304)
  share(t, "The Oculus", 4228)
  share(t, "Halls of Stone", 4264)
  share(t, "The Nexus", 4265)
  share(t, "Halls of Lightning", 4272)
  share(t, "Ulduar", 4273,4657)
  share(t, "Azjol-Nerub", 4277)
  share(t, "Plaguelands: The Scarlet Enclave", 4298)
  share(t, "Strand of the Ancients", 4384)
  share(t, "Dalaran", 4395,4564,4568,4569,4570,4598,4599,4601,4613,4614,4616,4618,4619,4620,4632,4637,4638,4739,4740)
  share(t, "The Violet Hold", 4415)
  share(t, "Gundrak", 4416)
  share(t, "The Obsidian Sanctum", 4493)
  share(t, "Ahn'kahet: The Old Kingdom", 4494)
  share(t, "The Eye of Eternity", 4500)
  share(t, "The Underbelly", 4560)
  share(t, "Vault of Archavon", 4603)
  share(t, "Isle of Conquest", 4710)
  share(t, "Trial of the Crusader", 4722)
  share(t, "Trial of the Champion", 4723)
  share(t, "Hrothgar's Landing", 4742,4760)
  share(t, "The Forge of Souls", 4809)
  share(t, "Icecrown Citadel", 4812)
  share(t, "Pit of Saron", 4813)
  share(t, "Halls of Reflection", 4820)
  share(t, "The Ruby Sanctum", 4987)
end

Core.travelEntrances = {
  ["Utgarde Keep"] = { { "Howling Fjord", 0.588, 0.483 } },
  ["Shadowfang Keep"] = { { "Silverpine Forest", 0.448, 0.678 } },
  ["Razorfen Kraul"] = { { "The Barrens", 0.423, 0.899 } },
  ["Wailing Caverns"] = { { "The Barrens", 0.46, 0.365 } },
  ["Blackfathom Deeps"] = { { "Ashenvale", 0.145, 0.142 } },
  ["Gnomeregan"] = { { "Dun Morogh", 0.244, 0.398 } },
  ["Razorfen Downs"] = { { "The Barrens", 0.508, 0.928 } },
  ["Scarlet Monastery"] = { { "Tirisfal Glades", 0.826, 0.338 } },
  ["Zul'Farrak"] = { { "Tanaris", 0.387, 0.201 } },
  ["Utgarde Pinnacle"] = { { "Howling Fjord", 0.573, 0.468 } },
  ["Uldaman"] = { { "Badlands", 0.444, 0.122 }, { "Badlands", 0.652, 0.435 } },
  ["The Temple of Atal'Hakkar"] = { { "Swamp of Sorrows", 0.699, 0.535 } },
  ["The Deadmines"] = { { "Westfall", 0.425, 0.717 } },
  ["Blackrock Spire"] = { { "Searing Gorge", 0.348, 0.853 }, { "Burning Steppes", 0.294, 0.383 } },
  ["Blackrock Depths"] = { { "Searing Gorge", 0.348, 0.853 }, { "Burning Steppes", 0.294, 0.383 } },
  ["Blackrock Depths"] = { { "Searing Gorge", 0.348, 0.853 }, { "Burning Steppes", 0.294, 0.383 } },
  ["Zul'Gurub"] = { { "Stranglethorn Vale", 0.538, 0.175 } },
  ["Stratholme"] = { { "Eastern Plaguelands", 0.271, 0.157 }, { "Eastern Plaguelands", 0.435, 0.194 } },
  ["Scholomance"] = { { "Western Plaguelands", 0.697, 0.732 } },
  ["Maraudon"] = { { "Desolace", 0.291, 0.625 } },
  ["Onyxia's Lair"] = { { "Dustwallow Marsh", 0.526, 0.768 } },
  ["The Black Morass"] = { { "Tanaris", 0.657, 0.498 } },
  ["Old Hillsbrad Foothills"] = { { "Tanaris", 0.657, 0.498 } },
  ["Ragefire Chasm"] = { { "Orgrimmar", 0.517, 0.498 } },
  ["Dire Maul"] = { { "Feralas", 0.592, 0.451 } },
  ["Alterac Valley"] = { { "Alterac Mountains", 0.666, 0.513 } },
  ["Blackwing Lair"] = { { "Searing Gorge", 0.348, 0.853 }, { "Burning Steppes", 0.294, 0.383 } },
  ["Molten Core"] = { { "Searing Gorge", 0.348, 0.853 }, { "Burning Steppes", 0.294, 0.383 } },
  ["Ahn'Qiraj"] = { { "Silithus", 0.286, 0.923 } },
  ["Ruins of Ahn'Qiraj"] = { { "Silithus", 0.286, 0.923 } },
  ["Karazhan"] = { { "Deadwind Pass", 0.469, 0.747 } },
  ["Hellfire Ramparts"] = { { "Hellfire Peninsula", 0.477, 0.536 } },
  ["Hyjal Summit"] = { { "Tanaris", 0.657, 0.498 } },
  ["Serpentshrine Cavern"] = { { "Zangarmarsh", 0.504, 0.409 } },
  ["The Blood Furnace"] = { { "Hellfire Peninsula", 0.46, 0.518 } },
  ["The Shattered Halls"] = { { "Hellfire Peninsula", 0.477, 0.52 } },
  ["The Steamvault"] = { { "Zangarmarsh", 0.504, 0.409 } },
  ["The Underbog"] = { { "Zangarmarsh", 0.504, 0.409 } },
  ["The Slave Pens"] = { { "Zangarmarsh", 0.504, 0.409 } },
  ["Shadow Labyrinth"] = { { "Terokkar Forest", 0.396, 0.71 } },
  ["Auchenai Crypts"] = { { "Terokkar Forest", 0.361, 0.656 } },
  ["Sethekk Halls"] = { { "Terokkar Forest", 0.432, 0.656 } },
  ["Mana-Tombs"] = { { "Terokkar Forest", 0.397, 0.602 } },
  ["Zul'Aman"] = { { "Ghostlands", 0.8225, 0.643 } },
  ["Magtheridon's Lair"] = { { "Hellfire Peninsula", 0.4655, 0.5281 } },
  ["Tempest Keep"] = { { "Netherstorm", 0.737, 0.637 } },
  ["The Botanica"] = { { "Netherstorm", 0.717, 0.55 } },
  ["The Arcatraz"] = { { "Netherstorm", 0.744, 0.577 } },
  ["The Mechanar"] = { { "Netherstorm", 0.706, 0.697 } },
  ["Gruul's Lair"] = { { "Blade's Edge Mountains", 0.687, 0.243 } },
  ["Black Temple"] = { { "Shadowmoon Valley", 0.711, 0.463 } },
  ["Sunwell Plateau"] = { { "Isle of Quel'Danas", 0.443, 0.455 } },
  ["The Culling of Stratholme"] = { { "Tanaris", 0.657, 0.498 } },
  ["Magisters' Terrace"] = { { "Isle of Quel'Danas", 0.612, 0.309 } },
  ["Drak'Tharon Keep"] = { { "Zul'Drak", 0.29, 0.839 }, { "Grizzly Hills", 0.175, 0.27 } },
  ["The Nexus"] = { { "Borean Tundra", 0.276, 0.266 } },
  ["The Oculus"] = { { "Borean Tundra", 0.276, 0.266 } },
  ["Halls of Stone"] = { { "The Storm Peaks", 0.396, 0.269 } },
  ["Halls of Lightning"] = { { "The Storm Peaks", 0.454, 0.214 } },
  ["Ulduar"] = { { "The Storm Peaks", 0.416, 0.178 } },
  ["Azjol-Nerub"] = { { "Dragonblight", 0.262, 0.496 } },
  ["The Violet Hold"] = { { "Dalaran", 0.668, 0.682 } },
  ["Gundrak"] = { { "Zul'Drak", 0.762, 0.211 }, { "Zul'Drak", 0.812, 0.289 } },
  ["The Obsidian Sanctum"] = { { "Dragonblight", 0.596, 0.511 } },
  ["Ahn'kahet: The Old Kingdom"] = { { "Dragonblight", 0.262, 0.496 } },
  ["The Eye of Eternity"] = { { "Borean Tundra", 0.276, 0.266 } },
  ["Vault of Archavon"] = { { "Wintergrasp", 0.505, 0.164 } },
  ["Trial of the Crusader"] = { { "Icecrown", 0.751, 0.218 } },
  ["Trial of the Champion"] = { { "Icecrown", 0.742, 0.205 } },
  ["The Forge of Souls"] = { { "Icecrown", 0.526, 0.894 } },
  ["Icecrown Citadel"] = { { "Icecrown", 0.533, 0.855 } },
  ["Pit of Saron"] = { { "Icecrown", 0.526, 0.894 } },
  ["Halls of Reflection"] = { { "Icecrown", 0.526, 0.894 } },
  ["The Ruby Sanctum"] = { { "Dragonblight", 0.596, 0.511 } },
}

Core.travelSubzones = {}

do
  local t = Core.travelSubzones
  share(t, "Dragonblight", "7th Legion Front","Agmar's Hammer","Angrathar the Wrathgate","Azure Dragonshrine","Bronze Dragonshrine","Coldwind Heights","Coldwind Pass","Crusader's Landing","Dawn's Reach","Dragon's Fall","Dragonspine Tributary","Drak'Mar Lake","Eldritch Heights","Emerald Dragonshrine","Fordragon Hold","Frostmourne Cavern","Galakrond's Rest","Glittering Strand","Ice Heart Cavern","Icemist Falls","Icemist Village","Indu'le Village","Jintha'kalar","Kili'ua's Atoll","Kor'kron Vanguard","Lake Indu'le","Light's Trust","Lothalor Woodlands","Maw of Neltharion","Moa'ki Harbor","Moonrest Gardens","New Hearthglen","Nozzlerust Post","Obsidian Dragonshrine","Onslaught Base Camp","Ruby Dragonshrine","Scarlet Point","Scarlet Tower","Sinner's Folly","Snowfall Glade","Stars' Rest","Surge Needle","The Briny Pinnacle","The Carrion Fields","The Court of Skulls","The Crystal Vice","The Dragon Wastes","The Forgotten Shore","The Half Shell","The Mirror of Dawn","The Pit of Narjun","The Wicked Coil","Thorson's Post","Vengeance Pass","Venomspite","Westwind Refugee Camp","Wintergarde Crypt","Wintergarde Keep","Wintergarde Mausoleum","Wintergarde Mine")
  share(t, "Dragonblight", "Wyrmrest Temple")
  share(t, "Nagrand", "Abandoned Armory","Aeris Landing","Ancestral Grounds","Arena Floor","Auren Falls","Auren Ridge","Burning Blade Ruins","Clan Watch","Elemental Plateau","Forge Camp: Fear","Forge Camp: Hate","Garadar","Halaa","Halaani Basin","Kil'sorrow Fortress","Lake Sunspring","Laughing Skull Courtyard","Laughing Skull Ruins","Mag'hari Procession","Nesingwary Safari","Northwind Cleft","Oshu'gun","Shamanar","Skysong Lake","Southwind Cleft","Spirit Fields","Sunspring Post","Telaar","Telaari Basin","The High Path","The Low Path","The Ring of Blood","The Ring of Trials","The Twilight Ridge","Throne of the Elements","Unused2","Unused3","Warmaul Hill","Windyreed Pass","Windyreed Village","Zangar Ridge")
  share(t, "The Storm Peaks", "Abandoned Camp","Argent Vanguard","Bor's Breath","Bor's Breath River","Bor's Fall","Bouldercrag's Refuge","Brann's Base-Camp","Brunnhildar Village","Camp Tunka'lo","Crystalweb Cavern","Dragonspine Peaks","Dun Niffelem","Engine of the Makers","Fjorn's Anvil","Frostfield Lake","Frostfloe Deep","Frostgrip's Hollow","Frosthold","Frosthowl Cavern","Garm","Garm's Bane","Garm's Rise","Gate of Echoes","Gate of Lightning","Gimorak's Den","Grom'arsh Crash-Site","Hall of the Shaper","Hibernal Cavern","K3","Loken's Bargain","Mimir's Workshop","Narvir's Cradle","Nidavelir","Plain of Echoes","Ricket's Folly","Rohemdal Pass","Sifreldar Village","Snowblind Hills","Snowblind Terrace","Snowdrift Plains","Sparksocket Minefield","Stormcrest","Temple of Invention","Temple of Life","Temple of Order","Temple of Storms","Temple of Winter","Temple of Wisdom","Terrace of the Makers","The Argent Vanguard","The Blighted Pool","The Broodmother's Nest","The Foot Steppes","The Forlorn Mine","The Frigid Tomb","The Frozen Mine","The Howling Hollow","The Inventor's Library","The Pit of the Fang","The Storm Foundry")
  share(t, "The Storm Peaks", "Thunderfall","Torseg's Rest","UNUSED","Uldis","Valkyrion","Valley of Ancient Winters","Winter's Heart")
  share(t, "Eastern Plaguelands", "Abandoned Mine","Acherus: The Ebon Hold","Blackwood Lake","Browman Mill","Corin's Crossing","Crown Guard Tower","Darrowshire","Death's Breach","Eastwall Gate","Eastwall Tower","Lake Mereldar","Light's Hope Chapel","Mazra'Alor","Northdale","Northpass Tower","Pestilent Scar","Plaguewood","Plaguewood Tower","Quel'Lithien Lodge","Ruins of the Scarlet Enclave","Scarlet Base Camp","Scourgehold","Terrordale","Terrorweb Tunnel","The Fungal Vale","The Infectis Scar","The Marris Stead","The Noxious Glade","The Scarlet Basilica","The Undercroft","Tyr's Hand","UNUSEDThe Marris Stead","Zul'Mashar")
  share(t, "Tanaris", "Abyssal Sands","Broken Pillar","Dunemaul Compound","Eastmoon Ruins","Gadgetzan","Gunstan's Post","Land's End Beach","Lost Rigger Cove","Noonshade Ruins","Sandsorrow Watch","Southbreak Shore","Southmoon Ruins","Steamwheedle Port","The Gaping Chasm","The Noxious Lair","The Rumble Cage","Thistleshrub Valley","Uldum","Valley of the Watchers","Waterspring Field","Wavestrider Beach","Zalashji's Den")
  share(t, "Netherstorm", "Access Shaft Zeon","Area 52","Arklon Ruins","Arklonis Ridge","Camp of Boom","Celestial Ridge","Chapel Yard","Cosmowrench","Eco-Dome Farfield","Eco-Dome Midrealm","Eco-Dome Skyperch","Eco-Dome Sutheron","Ethereum Staging Grounds","Forge Base: Gehenna","Forge Base: Oblivion","Gyro-Plank Bridge","Invasion Point: Destroyer","Invasion Point: Overlord","Kirin'Var Village","Manaforge Ara","Manaforge B'naar","Manaforge Coruu","Manaforge Duro","Manaforge Ultris","Midrealm Post","Netherstone","Protectorate Watch Post","Ruins of Enkaat","Ruins of Farahlon","Socrethar's Seat","Sunfury Hold","The Crumbling Waste","The Heap","The Proving Grounds","The Scrap Field","The Stormspire","The Tempest Rift","The Violet Tower","The Vortex Fields","Town Square","Trelleum Mine","Tuluman's Landing","Voidwind Plateau","Wizard Row")
  share(t, "Duskwood", "Addle's Stead","Beggar's Haunt","Brightwood Grove","Darkshire","Dawning Wood Catacombs","Forlorn Rowe","Manor Mistmantle","Raven Hill","Raven Hill Cemetery","Roland's Doom","The Cemetary","The Darkened Bank","The Hushed Bank","The Rotting Orchard","The Whipple Estate","The World Tree","The Yorgen Farmstead","Tranquil Gardens Cemetery","Twilight Grove","Vul'Gol Ogre Mound")
  share(t, "The Hinterlands", "Aerie Peak","Agol'watha","Bogen's Ledge","Featherbeard's Hovel","Hiri'watha","Jintha'Alor","Plaguemist Ravine","Quel'Danil Lodge","Revantusk Village","Seradane","Shadra'Alor","Shaol'watha","Shindigger's Camp","Skulk Rock","The Altar of Zul","The Creeping Ruin","The Overlook Cliffs","Valorwind Lake","Wildhammer Keep","Zun'watha")
  share(t, "The Barrens", "Agama'gor","Agama'gor UNUSED","Bael Modan","Bael'dun Keep","Blackthorn Ridge","Blackthorn Ridge UNUSED","Boulder Lode Mine","Bramblescar","Bramblescar UNUSED","Camp Taurajo","Delete ME","Dreadmist Den","Dreadmist Peak","Far Watch Post","Field of Giants","Fray Island","Gold Road","Grol'dom Farm","Grol'dom Farm UNUSED","Honor's Stand","Honor's Stand UNUSED","Lushwater Oasis","Mor'shan Base Camp","Northwatch Hold","Raptor Grounds","Raptor Grounds UNUSED","Ratchet","Shrine of the Fallen Warrior","Southern Barrens","Southern Gold Road","The Crossroads","The Dry Hills","The Forgotten Pools","The Merchant Coast","The Mor'shan Rampart","The Sludge Fen","The Stagnant Oasis","The Tidus Stair","Thorn Hill")
  share(t, "Tirisfal Glades", "Agamand Family Crypt","Agamand Mills","Balnir Farmstead","Brightwater Lake","Brill","Brill Town Hall","Cold Hearth Manor","Crusader Outpost","Deathknell","Faol's Rest","Gallows' End Tavern","Garren's Haunt","Gunther's Retreat","Night Web's Hollow","Nightmare Vale","Ruins of Lordaeron","Scarlet Watch Post","Shadow Grave","Solliden Farmstead","Stillwater Pond","Terrace of Repose","The North Coast","Venomweb Vale","Whispering Gardens","Whispering Shore")
  share(t, "Badlands", "Agmond's End","Angor Fortress","Apocryphan's Rest","Camp Boff","Camp Cagg","Camp Kosh","Camp Wurg","Dustbelch Grotto","Dustwind Gulch","Hammertoe's Digsite","Kargath","Lethlor Ravine","Mirage Flats","The Dustbowl","The Maker's Terrace","Valley of Fangs")
  share(t, "Dustwallow Marsh", "Alcaz Island","Beezil's Wreck","Blackhoof Village","Bloodfen Burrow","Bluefen","Brackenwall Village","Darkmist Cavern","Direhorn Post","Dreadmurk Shore","Dustwallow Bay","Emberstrife's Den","Foothold Citadel","Ironclad Prison","Lost Point","Moggle Point","Mudsprocket","Nat's Landing","North Point Tower","Sentry Point","Shady Rest Inn","Stonemaul Ruins","Swamplight Manor","Tabetha's Farm","The Den of Flame","The Dragonmurk","The Quagmire","Theramore Isle","Tidefury Cove","West Point Tower","Witch Hill","Wyrmbog")
  share(t, "Shattrath City", "Aldor Rise","Lower City","Scryer's Tier","Terrace of Light")
  share(t, "Teldrassil", "Aldrassil","Ban'ethil Barrow Den","Ban'ethil Hollow","Cenarion Enclave UNUSED","Craftsmen's Terrace UNUSED","Darnassus UNUSED","Dolanaar","Fel Rock","Gnarlpine Hold","Lake Al'Ameth","Pools of Arlithrien","Rut'theran Village","Shadowglen","Shadowthread Cave","Starbreeze Village","Temple of Elune UNUSED","The Cleft","The Oracle Glade","The Temple Gardens UNUSED","Tradesmen's Terrace UNUSED","Warrior's Terrace UNUSED","Wellspring Lake","Wellspring River")
  share(t, "Icecrown", "Aldur'thar: The Desolation Gate","Argent Pavilion","Argent Tournament Grounds","Balargarde Fortress","Battlescar Spire","Blackwatch","Cathedral of Darkness","Corp'rethar: The Horror Gate","Crusaders' Pinnacle","Death's Rise","Deathspeaker's Watch","First Legion Forward Camp","Hall of Horrors","Halls of the Ancestors","Icecrown Glacier","Ironwall Dam","Ironwall Rampart","Jotunheim","Kul'galar Keep","Malykriss: The Vile Hold","Mord'rethar: The Death Gate","Naz'anak: The Forgotten Depths","Njorndar Village","Onslaught Harbor","Orgrim's Hammer","Quel'Delar's Rest","Rise of Suffering","Sanctum of Reanimation","Saronite Mines","Savage Ledge","Scourgeholme","Silent Vigil","Silver Covenant Pavilion","Sindragosa's Fall","Sunreaver Pavilion","The Alliance Valiants' Ring","The Argent Valiants' Ring","The Aspirants' Ring","The Bombardment","The Breach","The Broken Front","The Circle of Suffering","The Conflagration","The Court of Bones","The Crimson Cathedral","The Fleshwerks","The Frozen Halls","The Hidden Hollow","The Horde Valiants' Ring","The Pit of Fiends","The Ring of Champions","The Shadow Vault","The Skybreaker","The Underhalls","The Valley of Fallen Heroes","The Valley of Lost Hope","Ufrang's Hall","Valhalas","Valley of Echoes","Vanguard Infirmary")
  share(t, "Icecrown", "Weeping Quarry","Ymirheim")
  share(t, "Westfall", "Alexston Farmstead","Demont's Place","Furlbrow's Pumpkin Farm","Gold Coast Quarry","Jangolode Mine","Lighthouse","Longshore","Moonbrook","Not Used Deadmines","Saldean's Farm","Sentinel Hill","Stendel's Pond","The Cooper Residence","The Dagger Hills","The Dead Acre","The Dust Plains","The Jansen Stead","The Molsen Farm","Westfall Lighthouse")
  share(t, "Loch Modan", "Algaz Gate","Algaz Station","Grizzlepaw Ridge","Ironband's Excavation Site","Mo'grosh Stronghold","Silver Stream Mine","Stonesplinter Valley","Stonewrought Dam","Stoutlager Inn","The Farstrider Lodge","The Loch","Thelsamar","Valley of Kings")
  share(t, "Terokkar Forest", "Allerian Post","Allerian Stronghold","Auchenai Grounds","Blackwind Lake","Blackwind Landing","Blackwind Valley","Bleeding Hollow Ruins","Bonechewer Ruins","Carrion Hill","Cenarion Thicket","Derelict Caravan","Firewing Point","Grangol'var Village","Lake Ere'Noru","Lake Jorune","Lower Veil Shil'ak","Misty Ridge","Netherweb Ridge","Olembas","Raastok Glade","Razorthorn Rise","Razorthorn Shelf","Refugee Caravan","Ring of Observance","Sha'tari Base Camp","Sha'tari Outpost","Shadow Tomb","Silmyr Lake","Skethyl Mountains","Skettis","Sorrow Wing Point","Stonebreaker Camp","Stonebreaker Hold","Terokk's Rest","The Bone Wastes","The Broken Hills","The Shadow Stair","Tomb of Lights","Tuurem","Upper Veil Shil'ak","Veil Ala'rak","Veil Harr'ik","Veil Lithic","Veil Reskk","Veil Rhaze","Veil Shalas","Veil Shienor","Veil Skith","Wayne's Refuge","Writhing Mound")
  share(t, "Zul'Drak", "Altar of Har'koa","Altar of Mam'toth","Altar of Quetz'lun","Altar of Rhunok","Altar of Sseratus","Amphitheater of Anguish","Crusader Forward Camp","Dargath's Demise","Drak'Agal","Drak'Mabwa","Drak'Sotra","Drak'Sotra Fields","Dubra'Jin","Ebon Watch","Frigid Breach","Heb'Drakkar","Heb'Valok","Jintha'kalar Passage","Kolramas","Light's Breach","Mam'toth Crater","Pools of Jin'Alai","Pools of Zha'Jin","Rageclaw Den","Rageclaw Lake","Reliquary of Agony","Reliquary of Pain","The Argent Stand","The Dead Fields","Thrym's End","Voltarus","Zeramas","Zim'Abwa","Zim'Rhuk","Zim'Torga","Zol'Heb","Zol'Maz Stronghold")
  share(t, "Shadowmoon Valley", "Altar of Sha'tar","Ata'mal Terrace","Coilskar Cistern","Coilskar Point","Crimson Watch","Deathforge Tower","Dragonmaw Base Camp","Dragonmaw Fortress","Dragonmaw Skyway","Eclipse Point","Eclipsion Fields","Illidari Point","Invasion Point: Cataclysm","Legion Hold","Magma Fields","Netherwing Fields","Netherwing Ledge","Netherwing Mines","Netherwing Pass","Oronok's Farm","Ruins of Baa'ri","Ruins of Karabor","Sanctum of the Stars","Scalding Pools","Shadowmoon Village","Shattered Plains","Sketh'lon Base Camp","Sketh'lon Wreckage","Slag Watch","Sunfire Point","Test","The Altar of Damnation","The Altar of Shadows","The Deathforge","The Fel Pits","The Fetid Pool","The Hand of Gul'dan","The Path of Conquest","The Scalding Pools","The Stair of Doom","Warden's Cage","Wildhammer Stronghold")
  share(t, "Redridge Mountains", "Alther's Mill","Galardell Valley","Lake Everstill","Lakeridge Highway","Lakeshire","Redridge Canyons","Render's Camp","Render's Rock","Render's Valley","Rethban Caverns","Stonewatch","Stonewatch Falls","Stonewatch Keep","Stonewatch Tower","Three Corners","Tower of Ilgalar")
  share(t, "Ghostlands", "Amani Catacombs","Amani Pass","An'daroth","An'owyn","An'telas","Andilien Estate","Bleeding Ziggurat","Dawnstar Spire","Deatholme","Elrendar Crossing","Elrendar River","Farstrider Enclave","Goldenmist Village","Hatchet Hills","Howling Ziggurat","Isle of Tribulations","Sanctum of the Moon","Sanctum of the Sun","Shalandis Isle","Suncrown Village","Sungraze Peak","Thalassian Pass","Toryl Estate","Tower of the Damned","Tranquillien","Underlight Mines","Windrunner Spire","Windrunner Village","Zeb'Nowa","Zeb'Sora","Zeb'Tela")
  share(t, "Borean Tundra", "Amber Ledge","Band of Acceleration","Band of Alignment","Band of Transmutation","Band of Variance","Beryl Point","Blistering Pool","Bloodspore Plains","Bor'gorok Outpost","Charred Rise","Coast of Echoes","Coast of Idols","Coldarra","Coldrock Quarry","D.E.H.T.A. Encampment","Death's Stand","Echo Cove","Farshire","Farshire Fields","Farshire Lighthouse","Farshire Mine","Festering Pools","Fizzcrank Airstrip","Fizzcrank Pumping Station","Frozen Reach","Gammoth","Garrosh's Landing","Glimmer Bay","Kaskala","Kaw's Roost","Krom's Landing","Lake Kum'uya","Magmoth","Magnamoth Caverns","Mid Point Station","Mightstone Quarry","Nasam's Talon","Naxxanar","Njord's Breath Bay","North Point Station","Pal'ea","Plains of Nasam","Riplash Ruins","Riplash Strand","Ruins of Eldra'nath","Sands of Nasam","Saragosa's Landing","Shrine of Scales","South Point Station","Spire of Blood","Spire of Decay","Spire of Pain","Steam Springs","Steeljaw's Caravan","Talramas","Taunka'le Village","Temple City of En'kilah","The Abandoned Reach","The Borean Wall","The Dens of Dying")
  share(t, "Borean Tundra", "The Flood Plains","The Geyser Fields","The Transitus Stair","The Wailing Ziggurat","The Westrift","Torp's Farm","Transborea","Transitus Shield","Unu'pe","Valiance Keep","Warsong Farms Outpost","Warsong Granary","Warsong Hold","Warsong Jetty","Warsong Slaughterhouse","West Point Station","Winterfin Caverns","Winterfin Retreat","Winterfin Village")
  share(t, "Silverpine Forest", "Ambermill","Beren's Peril","Bucklebree Farm","Deep Elem Mine","Fenris Isle","Fenris Keep","Malden's Orchard","North Tide's Hollow","North Tide's Run","Olsen's Farthing","Pyrewood Village","South Tide's Run","The Dawning Isles","The Dead Field","The Decrepit Ferry","The Greymane Wall","The Ivar Patch","The Sepulcher","The Shining Strand","The Skittering Dark","Valgan's Field")
  share(t, "Grizzly Hills", "Amberpine Lodge","Arriga Footbridge","Ashwood Lake","Ashwood Post","Aspen Grove Post","Blackriver Logging Camp","Bloodmoon Isle","Blue Sky Logging Grounds","Bonesnap's Camp","Boulder Hills","Camp Oneqwah","Conquest Hold","Drak'atal Passage","Drak'ural","Drakil'jin Ruins","Dun Argol","Duskhowl Den","Eastwind Shore","Evergreen Trading Post","Forest's Edge Post","Granite Springs","Grizzlemaw","Harkor's Camp","Heart's Blood Shrine","Heartwood Trading Post","Hollowstone Mine","Prospector's Point","Rage Fang Shrine","Redwood Trading Post","Ruins of Drak'Zin","Ruins of Tethys","Ruuna's Camp","Shadowfang Tower","Silverbrook","Silverbrook Hills","Solstice Village","Spruce Point Post","The Conquest Pit","The Forgotten Overlook","The Path of Iron","Thor Modan","Ursoc's Den","Venture Bay","Voldrune","Voldrune Dwelling","Vordrassil Pass","Vordrassil's Heart","Vordrassil's Limb","Westfall Brigade Encampment","White Pine Trading Post","Zeb'Halak","Zim'bo's Hideout")
  share(t, "Dun Morogh", "Amberstill Ranch","Anvilmar","Brewnall Village","Chill Breeze Valley","Coldridge Pass","Coldridge Valley","Frostmane Hold","Gates of Ironforge","Gol'Bolar Quarry","Helm's Bed Lake","Iceflow Lake","Ironband's Compound","Kharanos","Misty Pine Refuge","North Gate Outpost","Shimmer Ridge","South Gate Outpost","Steelgrill's Depot","The Grizzled Den","The Tundrid Hills","Thunderbrew Distillery")
  share(t, "Bloodmyst Isle", "Amberweb Pass","Axxarien","Beryl Coast","Blacksilt Shore","Bladewood","Blood Watch","Bloodcurse Isle","Bristlelimb Enclave","Kessel's Crossing","Middenvale","Mystwood","Nazzivian","Ragefeather Ridge","Ruins of Loreth'Aran","Talon Stand","Tel'athion's Camp","The Bloodcursed Reef","The Bloodwash","The Crimson Reach","The Cryo-Core","The Foul Pool","The Hidden Reef","The Lost Fold","The Vector Coil","The Warp Piston","Veridian Point","Vindicator's Rest","Wrathscale Lair","Wyrmscar Island")
  share(t, "Darkshore", "Ameth'Aran","Auberdine","Bashal'Aran","Blackwood Den","Cliffspring Falls","Cliffspring River","Grove of the Ancients","Mist's Edge","Remtravel's Excavation","Ruins of Mathystra","The Long Wash","The Master's Glaive","Tower of Althalaxx","Twilight Shore","Twilight Vale","Wildbend River")
  share(t, "Azuremyst Isle", "Ammen Fields","Ammen Ford","Ammen Vale","Azure Watch","Bristlelimb Village","Crash Site","Emberglade","Fairbridge Strand","Geezle's Camp","Menagerie Wreckage","Moongraze Woods","Moonwing Den","Nestlewood Hills","Nestlewood Thicket","Odesyus' Landing","Pod Cluster","Pod Wreckage","Shadow Ridge","Silting Shore","Silverline Lake","Silvermyst Isle","Stillpine Hold","The Sacred Grove","The Veiled Sea","Tides' Hollow","Traitor's Cove","Valaar's Berth","Wildwind Path","Wildwind Peak","Wrathscale Point")
  share(t, "Wetlands", "Angerfang Encampment","Baradin Bay","Black Channel Marsh","Bluegill Marsh","Deepwater Tavern","Direforge Hill","Dragonmaw Gates","Dun Modr","Grim Batol","Ironbeard's Tomb","Menethil Bay","Menethil Harbor","Menethil Keep","Mosshide Fen","Raptor Ridge","Saltspray Glen","Sundown Marsh","The Lost Fleet","Thelgen Rock","Whelgar's Excavation Site")
  share(t, "Zangarmarsh", "Ango'rosh Grounds","Ango'rosh Stronghold","Bloodscale Enclave","Bloodscale Grounds","Boha'mu Ruins","Cenarion Refuge","Cenarion Watchpost","Daggerfen Village","Darkcrest Enclave","Darkcrest Shore","Feralfen Village","Funggor Cavern","Hewn Bog","Marshlight Lake","Orebor Harborage","Portal Clearing","Quagg Ridge","Serpent Lake","Sporeggar","Sporewind Lake","Swamprat Post","Telredor","The Dead Mire","The Drain","The Lagoon","The Spawning Glen","Twin Spire Ruins","Umbrafen Lake","Umbrafen Village","Zabra'jin")
  share(t, "Dalaran", "Antonidas Memorial","Circle of Wills","Dalaran City","Dalaran Floating Rocks","Dalaran Island","Krasus' Landing","Magus Commerce Exchange","Runeweaver Square","Sewer Exit Pipe","Sunreaver's Sanctuary","The Eventide","The Silver Enclave","The Violet Citadel","The Violet Citadel Spire","Vargoth's Retreat","Violet Citadel Balcony")
  share(t, "Howling Fjord", "Apothecary Camp","Baelgun's Excavation Site","Baleheim","Balejar Watch","Bleeding Vale","Caldemere Lake","Camp Winterhoof","Cauldros Isle","Chillmere Coast","Daggercap Bay","Derelict Strand","Echo Reach","Ember Clutch","Ember Spear Tower","Explorers' League Outpost","Falls of Ymiron","Fort Wildervar","Frostblade Pass","Frostblade Peak","Garvan's Reef","Ghostblade Post","Giants' Run","Gjalerbron","Gjalerhorn","Halgrind","Iskaal","Ivald's Ruin","Kamagua","Lake Cauldros","Lydell's Ambush","New Agamand","New Agamand Inn","Nifflevar","North Spear Tower","Rivenwood","Scalawag Point","Shattered Straits","Shield Hill","Skorn","Sorlof's Strand","Steel Gate","The Ancient Lift","The Frozen Glade","The Isle of Spears","The Laughing Stand","The Twisted Glade","The Vibrant Glade","The Waking Halls","Thorvald's Camp","Tomb of the Lost Kings","Twin Shores","Utgarde Catacombs","Valgarde","Vengeance Landing","Vengeance Landing Inn","Vengeance Lift","Vileprey Village","West Spear Tower","Westguard Inn","Westguard Keep")
  share(t, "Howling Fjord", "Westguard Turret","Whisper Gulch","Wildervar Mine","Winter's Breath Lake","Winter's Terrace","Wyrmskull Village")
  share(t, "Deadwind Pass", "Ariden's Camp","Deadman's Crossing","Deadwind Ravine","Diamondhead River","Grosh'gok Compound","Morgan's Plot","Sleeping Gorge","The Master's Cellar","The Vice")
  share(t, "Ashenvale", "Astranaar","Bathran's Haunt","Bloodtooth Camp","Bough Shadow","Demon Fall Canyon","Demon Fall Ridge","Falfarren River","Fallen Sky Lake","Felfire Hill","Fire Scar Shrine","Forest Song","Greenpaw Village","Iris Lake","Kargathia Keep","Lake Falathim","Maestra's Post","Moonwell","Mystral Lake","Night Run","Nightsong Woods","Raynewood Retreat","Satyrnaar","Silverwind Refuge","Silverwing Grove","Silverwing Outpost","Splintertree Post","The Dor'Danil Barrow Den","The Howling Vale","The Ruins of Ordil'Aran","The Ruins of Stardust","The Shady Nook","The Shrine of Aessina","The Zoram Strand","Thistlefur Village","Warsong Labor Camp","Warsong Lumber Camp","Xavian","Zoram'gar Outpost")
  share(t, "Eversong Woods", "Azurebreeze Coast","Commons Hall","Dawning Lane","Derelict Manor","Duskwither Grounds","Duskwither Spire","East Sanctum","Elrendar Falls","Fairbreeze Village","Falconwing Square","Falthrien Academy","Farstrider Retreat","Feth's Way","Golden Strand","Goldenbough Pass","Huntress of the Sun","Magisters Gate","North Sanctum","Ruins of Silvermoon","Runestone Falithas","Runestone Shan'dor","Saltheril's Haven","Shrine of Dath'Remar","Skulking Row","Stillwhisper Pond","Sunsail Anchorage","Sunstrider Isle","The Living Wood","The Scorched Grove","The Sunspire","Thuron's Livery","Tor'Watha","Tranquil Shore","West Sanctum","Zeb'Watha")
  share(t, "Hillsbrad Foothills", "Azurelode Mine","Darrow Hill","Dun Garok","Durnholde Keep","Eastern Strand","Hillsbrad","Hillsbrad Fields","Nethander Stead","Purgation Isle","Southpoint Tower","Southshore","Tarren Mill","Western Strand")
  share(t, "Mulgore", "Bael'dun Digsite","Bloodhoof Village","Brambleblade Ravine","Brave Wind Mesa","Camp Narache","Elder RiseUNUSED","Fire Stone Mesa","Hunter Rise UNUSED","Kodo Rock","Mantle Rock","Palemane Rock","Ravaged Caravan","Red Cloud Mesa","Red Rocks","Skyline Ridge","Spirit RiseUNUSED","Stonebull Lake","The Golden Plains","The Pools of VisionUNUSED","The Rolling Plains","The Venture Co. Mine","Thunder Bluff UNUSED","Thunderhorn Water Well","Wildmane Water Well","Windfury Ridge","Winterhoof Water Well")
  share(t, "Stranglethorn Vale", "Bal'lal Ruins","Balia'mah Ruins","Battle Ring","Blackwater Cove","Bloodsail Compound","Booty Bay","Crystalvein Mine","Grom'gol Base Camp","Gurubashi Arena","Jaguero Isle","Janeiro's Point","Kal'ai Ruins","Kurzen's Compound","Lake Nazferiti","Mistvale Valley","Mizjah Ruins","Mosh'Ogg Ogre Mound","Nek'mani Wellspring","Nesingwary's Expedition","Rebel Camp","Ruins of Aboraz","Ruins of Jubuwal","Ruins of Zul'Kunda","Ruins of Zul'Mamwe","Shell Beach","Southern Savage Coast","Spirit Den","The Cape of Stranglethorn","The Crimson Veil","The Crystal Shore","The Damsel's Luck","The Riptide","The Savage Coast","The Stockpile","The Vile Reef","Tkashi Ruins","Venture Co. Base Camp","Venture Co. Operations Center","Wild Shore","Yojamba Isle","Ziata'jai Ruins","Zuuldaia Ruins")
  share(t, "Winterspring", "Ban'Thallow Barrow Den","Darkwhisper Gorge","Dun Mandarr","Everlook","Frostfire Hot Springs","Frostsaber Rock","Frostwhisper Gorge","Ice Thistle Hills","Lake Kel'Theril","Mazthoril","Moon Horror Den","Owl Wing Thicket","Starfall Village","The Hidden Grove","The Ruins of Kel'Theril","Timbermaw Post","Winterfall Village")
  share(t, "Blade's Edge Mountains", "Bash'ir Landing","Blackwing Coven","Bladed Gulch","Bladespire Grounds","Bladespire Hold","Bladespire Outpost","Bloodmaul Camp","Bloodmaul Outpost","Bloodmaul Ravine","Boulder'mok","Broken Wilds","Churning Gulch","Circle of Blood","Circle of Blood Arena","Crystal Spine","Cursed Hollow","Daggermaw Canyon","Death's Door","Draenethyst Mine","Dragons' End","Dragonspine Ridge","Evergrove","Forge Camp: Anger","Forge Camp: Terror","Forge Camp: Wrath","Furywing's Perch","Grishnath","Insidion's Perch","Jagged Ridge","Mok'Nathal Village","Northmaul Tower","Obsidia's Perch","Ogri'la","Raven's Wood","Razaan's Landing","Razor Ridge","Ridge of Madness","Rivendark's Perch","Ruuan Weald","Scalewing Shelf","Shartuul's Transporter","Singing Ridge","Skald","Skyguard Outpost","Soulgrinder's Barrow","Southmaul Tower","Sylvanaar","The Living Grove","Thunderlord Stronghold","Toshley's Station","Trogma's Claim","Veil Lashh","Veil Ruuan","Veil Vekh","Vekhaar Stand","Vim'gol's Circle","Vortex Pinnacle","Wyrmskull Bridge","Wyrmskull Tunnel")
  share(t, "Azshara", "Bay of Storms","Bear's Head","Bitter Reaches","Forlorn Ridge","Haldarr Encampment","Hetaera's Clutch","Jagged Reef","Lake Mennar","Legash Encampment","Ravencrest Monument","Rethress Sanctum","Ruins of Eldarath","Scalebeard's Cave","Shadowsong Shrine","Southridge Beach","TESTAzshara","Talrendis Point","Temple of Arkkoran","Temple of Zin-Malor","Thalassian Base Camp","The Ruined Reaches","The Shattered Strand","Tower of Eldara","Ursolan","Valormok","Vanndir Encampment")
  share(t, "Sholazar Basin", "Bittertide Lake","Death's Hand Encampment","Dorian's Outpost","Frenzyheart Hill","Frenzyheart River","Hardknuckle Clearing","Kartak's Hold","Lakeside Landing","Mistwhisper Refuge","Mosswalker Village","Nesingwary Base Camp","Rainspeaker Canopy","Rainspeaker Rapids","River's Heart","Sapphire Hive","Sparktouched Haven","Spearborn Encampment","Swindlegrin's Dig","The Avalanche","The Blight Line","The Bonefields","The Bones of Nozronn","The Glimmering Pillar","The Lifeblood Pillar","The Lost Lands","The Lost Passage","The Makers' Overlook","The Makers' Perch","The Mosslight Pillar","The Path of the Lifewarden","The Savage Thicket","The Seabreach Flow","The Skyreach Pillar","The Stormwright's Shelf","The Sundered Shard","The Suntouched Pillar","Wildgrowth Mangal","Wintergrasp River")
  share(t, "Searing Gorge", "Blackchar Cave","Dustfire Valley","Firewatch Ridge","Grimesilt Dig Site","Tanner Camp","The Cauldron","The Sea of Cinders","The Slag Pit","Thorium Point")
  share(t, "Burning Steppes", "Blackrock Pass","Blackrock Stronghold","Draco'dar","Dreadmaul Rock","Flame Crest","Morgan's Vigil","Ruins of Thaurissan","Slither Rock","Terror Wing Path","The Pillar of Ash")
  share(t, "Arathi Highlands", "Blackwater Shipwrecks","Boulder'gor","Boulderfist Hall","Circle of East Binding","Circle of Inner Binding","Circle of Outer Binding","Circle of West Binding","Dabyrie's Farmstead","Drywhisker Gorge","Faldir's Cove","Go'Shek Farm","Hammerfall","Northfold Manor","O'Breen's Camp","Refuge Pointe","Stromgarde Keep","The Drowned Reef","The Sanctum","The Tower of Arathor","Witherbark Caverns","Witherbark Village")
  share(t, "Stonetalon Mountains", "Blackwolf River","Boulderslide Cavern","Boulderslide Ravine","Camp Aparaje","Cragpool Lake","Greatwood Vale","Grimtotem Post","Malaka'jin","Mirkfallon Lake","Sishir Canyon","Stonetalon Peak","Sun Rock Retreat","The Charred Vale","The Talon Den","Valley of the Bloodfuries","Webwinder Path","Windshear Crag","Windshear Mine")
  share(t, "Durotar", "Bladefist Bay","Burning Blade Coven","Darkspear Strand","Deadeye Shore","Drygulch Ravine","Dustwind Cave","Echo Isles","Hidden Path","Jaggedswine Farm","Kolkar Crag","Orgrimmar UNUSED","Razor Hill","Razor Hill Barracks","Razormane Grounds","Razorwind Canyon","Rocktusk Farm","Scuttle Coast","Sen'jin Village","Shrine of the Dormant Flame","Skull Rock","Spirit Rock","The Den","Thunder Ridge","Tiragarde Keep","Tor'kren Farm","Valley of Trials")
  share(t, "Felwood", "Bloodvenom Falls","Bloodvenom Post","Bloodvenom River","Deadwood Village","Emerald Sanctuary","Felpaw Village","Irontree Cavern","Irontree Woods","Jadefire Glen","Jadefire Run","Jaedenar","Morlos'Aran","Ruins of Constellas","Shadow Hold","Shatter Scar Vale","Shrine of the Deceiver","Talonbranch Glade")
  share(t, "Desolace", "Bolgan's Hole","Broken Spear Village","Ethel Rethor","Gelkis Village","Ghost Walker Post","Kodo Graveyard","Kolkar Village","Kormek's Hut","Magram Village","Mannoroc Coven","Nijel's Point","Ranazjar Isle","Sar'theris Strand","Sargeron","Scrabblescrew's Camp","Shadowbreak Ravine","Shadowprey Village","Tethris Aran","Thunder Axe Fortress","Valley of Spears")
  share(t, "Silithus", "Bones of Grakkarond","Bronzebeard Encampment","Cenarion Hold","Hive'Ashi","Hive'Regal","Hive'Zora","Ortell's Hideout","Ravaged Twilight Camp","Southwind Village","Staghelm Point","The Crystal Vale","The Scarab Dais","The Scarab Wall","The Swarming Pillar","Twilight Base Camp","Twilight Outpost","Twilight Post","Twilight's Run","Valor's Rest")
  share(t, "Hellfire Peninsula", "Borune Ruins","Broken Hill","Cenarion Post","Den of Haal'esh","Dustquill Ravine","East Supply Caravan","Expedition Armory","Expedition Point","Falcon Watch","Fallen Sky Ridge","Felspark Ravine","Forge Camp: Mageddon","Forge Camp: Rage","Gor'gaz Outpost","Haal'eshi Gorge","Hellfire Basin","Honor Hold","Invasion Point: Annihilator","Mag'har Grounds","Mag'har Post","Northern Rampart","Plain of Shards","Pools of Aggonar","Razorthorn Trail","Reaver's Fall","Ruins of Sha'naar","Sha'naari Wastes","Shatter Point","Southern Rampart","Spinebreaker Mountains","Spinebreaker Pass","Spinebreaker Post","Stonewall Canyon","Supply Caravan","Temple of Telhamat","The Abyssal Shelf","The Great Fissure","The Legion Front","The Overlook","The Path of Anguish","The Path of Glory","The Stadium","The Stair of Destiny","The Warp Fields","Thornfang Hill","Thrallmar","Throne of Kil'jaeden","Void Ridge","Zeppelin Crash","Zeth'Gor")
  share(t, "Elwynn Forest", "Brackwell Pumpkin Patch","Crystal Lake","Eastvale Logging Camp","Echo Ridge Mine","Fargodeep Mine","Forest's Edge","Goldshire","Heroes' Vigil","Jasperlode Mine","Jerod's Landing","Mirror Lake","Mirror Lake Orchard","Northshire Abbey","Northshire River","Northshire Valley","Northshire Vineyards","Ridgepoint Tower","Stone Cairn Lake","Stormwind Mountains","The Maclure Vineyards","The Stonefield Farm","Thieves Camp","Thunder Falls","Tower of Azora","Valley of Heroes UNUSED","Westbrook Garrison")
  share(t, "Western Plaguelands", "Caer Darrow","Chillwind Camp","Dalson's Tears","Felstone Field","Gahrron's Withering","Hearthglen","Mardenholde Keep","Northridge Lumber Camp","Ruins of Andorhal","School of Necromancy","Sorrow Hill","The Weeping Cave","The Writhing Haunt","Uther's Tomb")
  share(t, "Thousand Needles", "Camp E'thok","Darkcloud Pinnacle","Freewind Post","Galak Hold","Gornia","Highperch","Ironstone Camp","Mirage Raceway","Roguefeather Den","Splithoof Crag","Splithoof Hold","Tahonda Ruins","The Rustmaul Dig Site","The Screeching Canyon","The Shimmering Flats","The Weathered Nook","Weazel's Crater","Whitereach Post","Windbreak Canyon","Zane's Eye Crater")
  share(t, "Feralas", "Camp Mojache","Dream Bough","East Pillar","Feathermoon Stronghold","Feral Scar Vale","Frayfeather Highlands","Gordunni Outpost","Grimtotem Compound","High Wilderness","Idlewind Lake","Isle of Dread","Jademir Lake","Lariss Pavilion","Lower Wilds","Lower Wilds UNUSED","Mok'Gordun","Oneiros","Rage Scar Hold","Ruins of Isildien","Ruins of Ravenwind","Ruins of Solarsal","Sardor Isle","Shalzaru's Lair","Thalanaar","The Forgotten Coast","The Twin Colossals","The Writhing Deep","Verdantis River","West Pillar","Wildwind Lake","Woodpaw Den","Woodpaw Hills")
  share(t, "Darnassus", "Cenarion Enclave","Craftsmen's Terrace","The Temple Gardens","Tradesmen's Terrace","Warrior's Terrace")
  share(t, "Wintergrasp", "Central Bridge","Eastern Bridge","Eastspark Workshop","Flamewatch Tower","Glacial Falls","Shadowsight Tower","The Broken Temple","The Cauldron of Flames","The Chilled Quagmire","The Forest of Shadows","The Steppe of Life","The Sunken Ring","Western Bridge","Westspark Workshop","Windy Bluffs","Winter's Edge Tower","Wintergrasp Fortress")
  share(t, "Alterac Mountains", "Chillwind Point","Corrahn's Dagger","Crushridge Hold","Dalaran Crater","Dandred's Fold","Gallows' Corner","Gavin's Naze","Growless Cave","Lordamere Internment Camp","Misty Shore","Ravenholdt Manor","Ruins of Alterac","Slaughter Hollow","Sofera's Naze","Strahnbrad","The Foothill Caverns","The Headland","The Uplands")
  share(t, "Isle of Quel'Danas", "Dawnstar Village","Greengill Coast","Shattered Sun Staging Area","Silvermoon's Pride","Sun's Reach Armory","Sun's Reach Harbor","Sun's Reach Sanctum","The Bloodoath","The Dawnchaser","The Dawning Square","The Sin'loren","The Sun Forge")
  share(t, "Swamp of Sorrows", "Draenil'dur Village","Fallow Sanctuary","Itharius's Cave","Misty Reed Post","Misty Reed Strand","Misty Valley","Pool of Tears","Sorrowmurk","Splinterspear Junction","Stagalbog","Stagalbog Cave","Stonard","The Harborage","The Shifting Mire")
  share(t, "Blasted Lands", "Dreadmaul Hold","Dreadmaul Post","Garrison Armory","Nethergarde Keep","Rise of the Defiler","Serpent's Coil","The Dark Portal","The Tainted Scar")
  share(t, "Thunder Bluff", "Elder Rise","Hunter Rise","Spirit Rise","The Pools of Vision")
  share(t, "Undercity", "Elevator")
  share(t, "Un'Goro Crater", "Fire Plume Ridge","Fungal Rock","Golakka Hot Springs","Ironstone Plateau","Lakkari Tar Pits","Marshal's Refuge","Terror Run","The Marshlands","The Shaper's Terrace","The Slithering Scar")
  share(t, "Crystalsong Forest", "Forlorn Woods","Ruins of Shandaral","Sunreaver's Command","The Azure Front","The Decrepit Flow","The Great Tree","The Mirror of Twilight","The Twilight Rivulet","The Unbound Thicket","Violet Stand","Windrunner's Overlook")
  share(t, "Moonglade", "Lake Elune'ara","Nighthaven","Shrine of Remulos","Stormrage Barrow Dens")
  share(t, "Stormwind City", "Stormwind Harbor","Valley of Heroes")
  share(t, "Ironforge", "The Forlorn Cavern")
  share(t, "Hrothgar's Landing", "The Sea Reaver's Run")
  share(t, "Silvermoon City", "The Shepherd's Gate")
end
