-- Made by route/build_professions.py from questdb and LibForeverProfessions. Do not edit by hand.
-- One string, read by NR.prof.plan() only for a character with this profession. Lines:
--   R|from,to,rank name,level;...   V|vendor items item:copper   W|item=gathering weight (where not 1)
--   K|to|b book or q quest|its id|npcs who have it   (a rank no trainer teaches)
--   I|item=name   N|npc|name|side|map|x|y|dungeon|place|when   Q|quest|title|giver|level|side
--   C|spell|name|learned at|yellow|green|grey|makes|how many|recipe item|item:n,...|where from
--     where from: a from the start, t<copper>:<how far a trainer has to teach> trainer, p<copper> what the s ones ask, v<npc> vendor, l a vendor with few, q<quest>, d<npc>:<chance>, w<low>:<high> many mobs, s<npc>:<turn> a trainer of one turn, i<D> bosses of these dungeons, c<O> in a chest, x not known, r<faction>:<standing>
--   S|from|to|spell|crafts   (the planned line; A and H rows instead where the sides differ)
--   T|item (0: a place)|name|what does as well|m<recipe that makes it> or v<copper>|recipes that need it, or *   (a tool)
--   M|quest|item:n,...   (what it asks you to bring)   F|faction|name|A or H where it serves one side
--   Q rows go on: |from what level|the quest before it=its name   (or |feast)   T with x: a place no town has
--     and where from has z<n>: only for that turn of the trade (TURNS in Profession.lua). Corrections by hand: questdb/corrections/craft-plans.json
local NR = _G.EmbertraceTradesHost
if not NR then return end
NR.profData = NR.profData or {}
NR.profData[164] = [==[
R|1,75,Apprentice,0;50,150,Journeyman,10;125,225,Expert,20;200,300,Artisan,35
V|2320:10,2605:100,2880:100,3466:2000
W|774=3;818=4;1206=7;1210=5;1529=9;1705=7;2459=4;2836=1.1;2841=1.1;2842=5;2863=1.1;3391=4;3470=2;3478=2.2;3486=3;3575=1.3;3577=6;3823=4;3824=4;3829=4;3860=1.6;3864=10;4234=1.3;4255=12;4304=1.6;4338=1.7;5498=5;5500=10;5635=4;5637=4;5966=12;6037=7;7067=4;7068=4;7069=4;7070=4;7071=0.7;7075=4;7076=14;7077=8;7078=14;7079=4;7080=14;7081=4;7082=14;7909=10;7910=14;7912=1.6;7966=4;7971=14;7972=4;8146=4;8153=12;8170=2;10938=1.5;11139=8;11184=4;11185=4;11186=4;11188=4;11371=4;11382=12;11754=12;12359=2;12360=60;12361=12;12364=12;12365=2;12644=4;12655=4;12662=12;12753=12;12799=12;12800=12;12803=14;12804=4;12808=14;12809=12;12810=4;12811=12;13510=4;13511=4;13512=4;13926=12;15417=4;17010=40;17011=40;17012=4;17203=90;18567=4;19726=12;19774=12;20520=12;20725=60;22202=4;22203=4;22682=40;213373=12;248820=12;248822=12;249410=12;249427=12;249432=12;249726=12;251290=12;251291=12;266139=90;273127=12;274030=90
I|774=Malachite
I|818=Tigerseye
I|1206=Moss Agate
I|1210=Shadowgem
I|1529=Jade
I|1705=Lesser Moonstone
I|2318=Light Leather
I|2319=Medium Leather
I|2320=Coarse Thread
I|2459=Swiftness Potion
I|2589=Linen Cloth
I|2605=Green Dye
I|2835=Rough Stone
I|2836=Coarse Stone
I|2838=Heavy Stone
I|2840=Copper Bar
I|2841=Bronze Bar
I|2842=Silver Bar
I|2845=Copper Axe
I|2851=Copper Chain Belt
I|2857=Runed Copper Belt
I|2863=Coarse Sharpening Stone
I|2868=Patterned Bronze Bracers
I|2880=Weak Flux
I|3241=Heavy Weightstone
I|3391=Elixir of Ogre Strength
I|3466=Strong Flux
I|3470=Rough Grinding Stone
I|3478=Coarse Grinding Stone
I|3482=Silvered Bronze Boots
I|3483=Silvered Bronze Gauntlets
I|3486=Heavy Grinding Stone
I|3575=Iron Bar
I|3577=Gold Bar
I|3823=Lesser Invisibility Potion
I|3824=Shadow Oil
I|3829=Frost Oil
I|3835=Green Iron Bracers
I|3836=Green Iron Helm
I|3842=Green Iron Leggings
I|3851=Solid Iron Maul
I|3855=Massive Iron Axe
I|3859=Steel Bar
I|3860=Mithril Bar
I|3864=Citrine
I|4234=Heavy Leather
I|4255=Green Leather Armor
I|4304=Thick Leather
I|4338=Mageweave Cloth
I|5498=Small Lustrous Pearl
I|5500=Iridescent Pearl
I|5635=Sharp Claw
I|5637=Large Fang
I|5966=Guardian Gloves
I|6037=Truesilver Bar
I|6040=Golden Scale Bracers
I|6214=Heavy Copper Maul
I|7067=Elemental Earth
I|7068=Elemental Fire
I|7069=Elemental Air
I|7070=Elemental Water
I|7071=Iron Buckle
I|7075=Core of Earth
I|7076=Essence of Earth
I|7077=Heart of Fire
I|7078=Essence of Fire
I|7079=Globe of Water
I|7080=Essence of Water
I|7081=Breath of Wind
I|7082=Essence of Air
I|7909=Aquamarine
I|7910=Star Ruby
I|7912=Solid Stone
I|7922=Steel Plate Helm
I|7926=Ornate Mithril Pants
I|7927=Ornate Mithril Gloves
I|7928=Ornate Mithril Shoulders
I|7930=Heavy Mithril Breastplate
I|7931=Mithril Coif
I|7933=Heavy Mithril Boots
I|7956=Bronze Warhammer
I|7957=Bronze Greatsword
I|7958=Bronze Battle Axe
I|7963=Steel Breastplate
I|7966=Solid Grinding Stone
I|7971=Black Pearl
I|7972=Ichor of Undeath
I|8146=Wicked Claw
I|8153=Wildvine
I|8170=Rugged Leather
I|8831=Purple Lotus
I|10938=Lesser Magic Essence
I|10940=Strange Dust
I|11139=Large Glowing Shard
I|11184=Blue Power Crystal
I|11185=Green Power Crystal
I|11186=Red Power Crystal
I|11188=Yellow Power Crystal
I|11371=Dark Iron Bar
I|11382=Blood of the Mountain
I|11754=Black Diamond
I|12359=Thorium Bar
I|12360=Arcanite Bar
I|12361=Blue Sapphire
I|12364=Huge Emerald
I|12365=Dense Stone
I|12644=Dense Grinding Stone
I|12655=Enchanted Thorium Bar
I|12662=Demonic Rune
I|12753=Skin of Shadow
I|12799=Large Opal
I|12800=Azerothian Diamond
I|12803=Living Essence
I|12804=Powerful Mojo
I|12808=Essence of Undeath
I|12809=Guardian Stone
I|12810=Enchanted Leather
I|12811=Righteous Orb
I|12812=Unfired Plate Gauntlets
I|13510=Flask of the Titans
I|13511=Flask of Distilled Wisdom
I|13512=Flask of Supreme Power
I|13926=Golden Pearl
I|15417=Devilsaur Leather
I|17010=Fiery Core
I|17011=Lava Core
I|17012=Core Leather
I|17203=Sulfuron Ingot
I|18567=Elemental Flux
I|18779=Bottom Half of Advanced Armorsmithing: Volume I
I|18780=Top Half of Advanced Armorsmithing: Volume I
I|18781=Bottom Half of Advanced Armorsmithing: Volume II
I|18782=Top Half of Advanced Armorsmithing: Volume II
I|18783=Bottom Half of Advanced Armorsmithing: Volume III
I|18784=Top Half of Advanced Armorsmithing: Volume III
I|19726=Bloodvine
I|19774=Souldarite
I|20520=Dark Rune
I|20725=Nexus Crystal
I|22202=Small Obsidian Shard
I|22203=Large Obsidian Shard
I|22682=Frozen Rune
I|213373=Reflective Scrapmetal
I|248820=Torbernite
I|248822=Death Lotus
I|249410=Sulfuric Acid
I|249427=Pristine Leather
I|249432=Sandpaper
I|249726=Azerothium Bar
I|251290=Legionite Bar
I|251291=Heavy Thorium Bar
I|266139=Incendius' Fury
I|273127=Golem Heart
I|274030=Malleable Essence of Nature
Q|1578|Supplying the Front|6031|12|A|
Q|1618|Gearing Redridge|6031|16|A|
Q|2751|Barbaric Battlements|7790|32|H|32
Q|2752|On Iron Pauldrons|7790|32|H|32|2751=Barbaric Battlements
Q|2753|Trampled Under Foot|7790|36|H|32|2752=On Iron Pauldrons
Q|2754|Horns of Frenzy|7790|36|H|32|2753=Trampled Under Foot
Q|2755|Joys of Omosh|7790|36|H|32|2754=Horns of Frenzy
Q|2756|The Old Ways|7792|40|H|40
Q|2758|The Origins of Smithing|7798|40|A|40
Q|2761|Smelt On, Smelt Off|7802|45|B|40|2760=The Mithril Order
Q|2762|The Great Silver Deceiver|7802|45|B|40|2760=The Mithril Order
Q|2763|The Art of the Imbue|7802|45|B|40|2760=The Mithril Order
Q|2771|A Good Head On Your Shoulders|7804|45|B|40|2764=Galvan's Finest Pupil
Q|2772|The World At Your Feet|7804|45|B|40|2764=Galvan's Finest Pupil
Q|2773|The Mithril Kid|7804|45|B|40|2764=Galvan's Finest Pupil
Q|5124|Fiery Plate Gauntlets|10637|60|B|55|5103=Hot Fiery Death
Q|5127|The Demon Forge|10918|60|B|55|5126=Lorax's Tale
Q|5305|Sweet Serenity|11191|60|B|50
Q|5306|Snakestone of the Shadow Huntress|11192|60|B|50
Q|5307|Corruption|11193|60|B|50
Q|6984|A Smokywood Pastures' Thank You!|13418|60|H|feast
Q|7045|A Smokywood Pastures' Thank You!|13433|60|A|feast
Q|7649|Enchanted Thorium Platemail: Volume I|14368|60|B|50
Q|7650|Enchanted Thorium Platemail: Volume II|14368|60|B|50
Q|7651|Enchanted Thorium Platemail: Volume III|14368|60|B|50
Q|7653|Imperial Plate Belt|14567|60|B|50|7652=A Blue Light Bargain
Q|7654|Imperial Plate Boots|14567|60|B|50|7652=A Blue Light Bargain
Q|7655|Imperial Plate Bracer|14567|60|B|50|7652=A Blue Light Bargain
Q|7656|Imperial Plate Chest|14567|60|B|50|7652=A Blue Light Bargain
Q|7657|Imperial Plate Helm|14567|60|B|50|7652=A Blue Light Bargain
Q|7658|Imperial Plate Leggings|14567|60|B|50|7652=A Blue Light Bargain
Q|7659|Imperial Plate Shoulders|14567|60|B|50|7652=A Blue Light Bargain
Q|8769|A Ticking Present|o180748|40|B|feast
Q|92189|Back to the Grind|265866|57|A|54
Q|92818|Big, No, MASSIVE Iron Axes|253163|35|B|30|1369=Broken Tears
Q|95217|The Quarry's Smith|1698|10|A|7
Q|96026|Step Two: More Rock|263440|41|H|38|95183=Step One: Rock
Q|96044|Camping 101: Blacksmithing|265813|6|A|4|95998=The Great Outdoors
Q|96874|This Is Spinal Axe|10266|10|H|6
Q|97900|Camping 101: Blacksmithing|265809|6|H|4|95998=The Great Outdoors
Q|97916|Camping 101: Blacksmithing|263399|6|A|4|95998=The Great Outdoors
Q|97928|Camping 101: Blacksmithing|265810|6|H|4|95998=The Great Outdoors
Q|97939|Camping 101: Blacksmithing|265811|6|A|4|95998=The Great Outdoors
Q|97952|Camping 101: Blacksmithing|265812|6|H|4|95998=The Great Outdoors
Q|97964|Camping 101: Blacksmithing|263664|6|B|4|95998=The Great Outdoors
D|1|The Deadmines/Ragefire Chasm/Wailing Caverns/Shadowfang Keep
D|2|Shadowfang Keep/Wailing Caverns/Blackfathom Deeps/The Deadmines/The Stockade
D|3|Razorfen Kraul/Gnomeregan/Scarlet Monastery/The Stockade/Blackfathom Deeps
D|4|Uldaman/Zul'Farrak/Razorfen Downs/Scarlet Monastery
D|5|Blackrock Depths/Maraudon/Zul'Farrak/Sunken Temple/Uldaman
F|59|Thorium Brotherhood|
F|93|Magram Clan Centaur|
F|270|Zandalar Tribe|
F|529|Argent Dawn|
F|576|Timbermaw Hold|
F|609|Cenarion Circle|
F|749|Hydraxian Waterlords|
F|2586|Azeroth Commerce Authority|A
F|2587|Durotar Supply and Logistics|H
F|2740|Kirin Tor|
F|2758|Nightclaw Druids|
F|2787|Earthen Ring|
O|173232|Blacksmithing Plans|B||||Blackrock Depths|
O|173234|Blacksmithing Plans|B||||Blackrock Depths|
O|180748|Ticking Present|B|1454|52.0|69.5|Orgrimmar or Ironforge|
T|5956|Blacksmith Hammer|285280,285281,260811|v18|2661,2662,2663,2664,2666,2667,2668,2670,2671,2672,2673,2675,2737,2738,2739,2740,2741,2742,3292,3293,3294,3295,3296,3297,3319,3321,3323,3324,3325,3328,3330,3331,3333,3334,3336,3491,3492,3493,3494,3495,3496,3497,3498,3500,3501,3502,3503,3504,3505,3506,3507,3508,3511,3513,3515,6517,6518,7221,7222,7223,7224,7408,7817,7818,8366,8367,8368,8768,8880,9811,9813,9814,9818,9820,9916,9926,9928,9931,9933,9935,9937,9939,9942,9945,9950,9952,9954,9957,9959,9961,9964,9966,9968,9970,9972,9974,9979,9980,9983,9985,9986,9987,9993,9995,9997,10001,10003,10005,10007,10009,10011,10013,10015,11454,11643,12259,12260,14379,14380,15292,15293,15294,15295,15296,15972,15973,16642,16643,16644,16645,16646,16647,16648,16649,16651,16652,16653,16654,16655,16656,16657,16658,16659,16660,16662,16663,16664,16665,16667,16724,16725,16726,16729,16730,16731,16732,16741,16742,16744,16745,16960,16965,16967,16969,16970,16971,16973,16978,16983,16984,16985,16986,16987,16988,16990,16991,16992,16993,16994,16995,19666,19667,19668,19669,20201,20872,20873,20874,20876,20890,20897,21161,21913,23632,23633,23636,23637,23638,23639,23650,23652,23653,24136,24137,24138,24139,24140,24141,24399,24912,24913,24914,27585,27586,27587,27588,27589,27590,27829,27830,27832,28242,28243,28244,435910,439120,1245287,1252229,1252230,1252231,1252232,1252233,1252234,1252235,1252236,1252237,1252238,1252239,1252240,1252241,1252242,1252243,1252244,1252245,1252246,1252247,1252248,1252249,1252250,1252251,1252252,1252253,1252254,1252255,1252256,1252257,1252258,1252259,1252260,1252261,1252262,1252263,1252264,1252265,1252266,1252267,1252268,1252269,1252270,1252271,1252272,1252273,1252274,1252275,1252276,1252277,1252278,1252279,1252280,1252281,1252282,1252283,1252284,1252285,1252286,1252287,1252288,1252289,1252290,1252291,1252292,1252293,1252294,1252295,1252296,1252297,1252298,1252299,1252300,1252301,1252302,1252303,1252304,1252305,1252306,1252307,1252308,1252309,1252310,1252311,1252312,1252313,1252314,1252315,1252316,1252317,1252318,1252319,1252320,1252321,1252322,1252323,1252324,1252325,1252326,1252327,1252328,1252329,1252330,1252331,1252332,1252333,1252334,1252335,1252336,1252337,1252338,1252339,1252340,1252341,1252342,1252343,1252344,1252345,1252346,1252347,1252348,1252349,1252350,1252351,1252352,1252353,1252354,1252355,1252356,1252357,1252358,1252359,1252360,1252361,1252362,1252363,1252364,1252365,1252366,1252367,1252368,1292945,1292946,1292947,1292948,1292949,1292950,1292951,1292952,1292953,1292954,1292955,1292956,1292981,1292982,1292983,1292984,1292985,1292986,1292987,1292988,1297138,1297139,1297140,1297141,1297142,1297143,1301422,1301423,1301424,1301425,1301426,1301445,1301446,1301447,1301448,1301449,1301450,1301526,1301527,1301534,1301535,1302598,1306533,1306534,1306535,1306536,1306537,1306538,1306539
T|0|an anvil||-|2661,2662,2663,2664,2666,2667,2668,2670,2671,2672,2673,2675,2737,2738,2739,2740,2741,2742,3292,3293,3294,3295,3296,3297,3319,3321,3323,3324,3325,3328,3330,3331,3333,3334,3336,3491,3492,3493,3494,3495,3496,3497,3498,3500,3501,3502,3503,3504,3505,3506,3507,3508,3511,3513,3515,6517,6518,7221,7222,7223,7224,7408,7817,7818,8366,8367,8368,8768,8880,9811,9813,9814,9818,9820,9916,9926,9928,9931,9933,9935,9937,9939,9942,9945,9950,9952,9954,9957,9959,9961,9964,9966,9968,9970,9972,9974,9979,9980,9983,9985,9986,9987,9993,9995,9997,10001,10003,10005,10007,10009,10011,10013,10015,11454,11643,12259,12260,14379,14380,15972,15973,16642,16643,16644,16645,16646,16647,16648,16649,16651,16652,16653,16654,16655,16656,16657,16658,16659,16660,16662,16663,16664,16665,16667,16725,16726,16730,16731,16732,16960,16965,16967,16969,16970,16971,16973,16978,16983,16984,16985,16991,19666,19667,19668,19669,20201,21913,23632,24136,24137,24138,24139,24140,24141,24912,24913,24914,27586,27587,27588,27589,27590,435910,439120,1245287,1252229,1252230,1252231,1252232,1252233,1252234,1252235,1252236,1252237,1252238,1252239,1252240,1252241,1252242,1252243,1252244,1252245,1252246,1252247,1252248,1252249,1252250,1252251,1252252,1252253,1252254,1252255,1252256,1252257,1252258,1252259,1252260,1252261,1252262,1252263,1252264,1252265,1252266,1252267,1252268,1252269,1252270,1252271,1252272,1252273,1252274,1252275,1252276,1252277,1252278,1252279,1252280,1252281,1252282,1252283,1252284,1252285,1252286,1252287,1252288,1252289,1252290,1252291,1252292,1252293,1252294,1252295,1252296,1252297,1252298,1252299,1252300,1252301,1252302,1252303,1252304,1252305,1252306,1252307,1252308,1252309,1252310,1252311,1252312,1252313,1252314,1252315,1252316,1252317,1252318,1252319,1252320,1252321,1252322,1252323,1252324,1252325,1252326,1252327,1252328,1252329,1252330,1252331,1252332,1252333,1252334,1252335,1252336,1252337,1252338,1252339,1252340,1252341,1252342,1252343,1252351,1252352,1252353,1252354,1252355,1252356,1252357,1252358,1252359,1252360,1252361,1252362,1252363,1252364,1252365,1277780,1301421,1301422,1301423,1301424,1301425,1301426,1301445,1301446,1301447,1301448,1301449,1301450,1301526,1301527,1301534,1301535,1302598,1317962,1317963,1317964
T|0|the Black Anvil||x|15292,15293,15294,15295,15296,20872,20873,20874,20876,20890,20897,21161,23636,23637,23638,23639,23650,23652,23653,24399
T|0|a master forge||x|16724,16729,16741,16742,16744,16745,16986,16987,16988,16990,16992,16993,16994,16995,23633,27585,27829,27830,27832,1252344,1252345,1252346,1252347,1252348,1252349,1252350,1252366,1252367,1252368,1292945,1292946,1292947,1292948,1292949,1292950,1292951,1292952,1292953,1292954,1292955,1292956,1292981,1292982,1292983,1292984,1292985,1292986,1292987,1292988,1297138,1297139,1297140,1297141,1297142,1297143,1306533,1306534,1306535,1306536,1306537,1306538,1306539
T|0|the Icebellow Anvil||x|28242,28243,28244
M|1578|2845:6,2851:6
M|1618|2857:4,6214:4
M|2751|2868:2,7957:2,5635:2
M|2752|7958:4,7956:4
M|2753|3836:4,3835:4,3842:2
M|2754|3851:2,3482:2,3483:2
M|2756|7963:4,7922:4
M|2758|6040:6
M|2761|3575:40,3860:40
M|2762|3860:40,6037:5
M|2763|3860:40,3864:4
M|2771|7931:2,7928:1
M|2772|7933:2,7926:1
M|2773|7930:2,7927:1
M|5124|12812:1,12655:6,7078:2,7910:4
M|7649|18780:1,18779:1
M|7650|18782:1,18781:1
M|7651|18784:1,18783:1
M|7653|12359:20
M|7654|12359:40
M|7655|12359:20
M|7656|12359:60
M|7657|12359:50
M|7658|12359:60
M|7659|12359:20
M|92818|3855:2
M|96026|3241:10
N|48|Skeletal Warrior|B|1431|78.7|70.8||Tranquil Gardens Cemetery|
N|433|Shadowhide Gnoll|B|1433|70.1|49.9||Galardell Valley|
N|436|Blackrock Shadowcaster|B|1433|63.2|56.3||Stonewatch|
N|639|Edwin VanCleef|B|1436|42.5|71.7|Deadmines||
N|644|Rhahk'Zor|B|1436|42.5|71.7|Deadmines||
N|759|Lost One Hunter|B|1435|57.8|24.8||Fallow Sanctuary|
N|937|Kurzen Jungle Fighter|B|1434|44.6|10.0||Kurzen's Compound|
N|1053|Dark Iron Tunneler|B|1437|46.0|16.9||Dun Modr|
N|1146|Vharr|H|1434|32.3|28.0||Grom'gol Base Camp|
N|1383|Snarl|H|1454|79.6|23.2||Valley of Honor|
N|1471|Jannos Ironwill|A|1417|46.0|47.6||Refuge Pointe|
N|1545|Vile Fin Muckdweller|B|1420|67.6|27.3||The North Coast|
N|1663|Dextren Ward|B|1453|52.4|70.0|Stormwind Stockades||
N|1666|Kam Deepfury|B|1453|52.4|70.0|Stormwind Stockades||
N|1696|Targorr the Dread|B|1453|52.4|70.0|Stormwind Stockades||
N|1698|Frast Dokner|A|1426|69.0|55.9||Gol'Bolar Quarry|
N|1707|Defias Captive|B|1453|52.4|70.0|Stormwind Stockades||
N|1717|Hamhock|B|1453|52.4|70.0|Stormwind Stockades||
N|1763|Gilnid|B|1436|42.5|71.7|Deadmines||
N|1836|Scarlet Cavalier|B|1422|41.7|15.4||Hearthglen|
N|1844|Foreman Marcrid|B|1422|44.4|34.4||Northridge Lumber Camp|
N|1885|Scarlet Smith|B|1422|46.8|12.0||Hearthglen|
N|1907|Naga Explorer|B|1434|27.1|63.0||The Cape of Stranglethorn|
N|2252|Crushridge Ogre|B|1416|47.6|60.0||Gallows' Corner|
N|2261|Syndicate Watchman|B|1424|78.2|43.2||Durnholde Keep|
N|2269|Hillsbrad Miner|A|1424|29.7|55.0||Azurelode Mine|
N|2271|Dalaran Shield Guard|A|1416|18.8|86.1||Dalaran|
N|2408|Snapjaw|B|1416|22.8|45.8||Misty Shore|
N|2482|Zarena Cromwind|B|1434|28.4|75.5||Booty Bay|
N|2483|Jaquilina Dramet|B|1434|35.7|10.7||Nesingwary's Expedition|
N|2556|Witherbark Headhunter|B|1417|68.3|80.1||Witherbark Village|
N|2596|Daggerspine Sorceress|B|1417|22.5|84.4||The Drowned Reef|
N|2611|Fozruk|B|1417|64.5|27.5||Circle of East Binding|
N|2653|Witherbark Sadist|B|1425|35.7|65.9||Shadra'Alor|
N|2836|Brikk Keencraft|B|1434|29.0|75.4||Booty Bay|
N|2843|Jutak|B|1434|27.5|77.5||Booty Bay|
N|2893|Stonevault Bonesnapper|B|1418|50.0|67.3||Agmond's End|
N|2894|Stonevault Shaman|B|1418|49.9|68.4||Agmond's End|
N|2906|Dustbelcher Warrior|B|1418|65.7|23.5||Camp Kosh|
N|2998|Karn Stonehoof|H|1456|39.4|55.4|||
N|3174|Dwukk|H|1411|52.1|40.8||Razor Hill|
N|3355|Saru Steelfury|H|1454|82.2|23.0||Valley of Honor|
N|3356|Sumi|H|1454|82.4|23.8||Valley of Honor|
N|3637|Deviate Guardian|B|1413|46.0|36.5|Wailing Caverns||
N|3653|Kresh|B|1413|46.0|36.5|Wailing Caverns||
N|3672|Boahn|B|1413|49.1|33.9||west of Gold Road|
N|3674|Skum|B|1413|46.0|36.5|Wailing Caverns||
N|3727|Dark Strand Enforcer|B|1440|31.6|31.2||The Ruins of Ordil'Aran|
N|3771|Bleakheart Hellcaller|B|1440|80.1|50.2||Satyrnaar|
N|3886|Razorclaw the Butcher|B|1421|44.8|67.8|Shadowfang Keep||
N|4064|Blackrock Scout|B|1433|58.4|49.3||Stonewatch Tower|
N|4101|Screeching Roguefeather|B|1449|57.5|-17.3||The Shaper's Terrace|
N|4151|Saltstone Crystalhide|B|1441|78.5|89.0||Tahonda Ruins|
N|4258|Bengus Deepforge|A|1455|52.2|41.7||The Great Forge|
N|4274|Fenrus the Devourer|B|1421|44.8|67.8|Shadowfang Keep||
N|4275|Archmage Arugal|B|1421|44.8|67.8|Shadowfang Keep||
N|4278|Commander Springvale|B|1421|44.8|67.8|Shadowfang Keep||
N|4362|Mirefin Coastrunner|B|1445|64.0|28.0||Dreadmurk Shore|
N|4364|Strashaz Warrior|B|1445|77.3|20.1||Alcaz Island|
N|4366|Strashaz Serpent Guard|B|1445|76.3|19.5||Alcaz Island|
N|4368|Strashaz Myrmidon|B|1445|76.6|17.6||Alcaz Island|
N|4420|Overlord Ramtusk|B|1413|42.9|90.2|Razorfen Kraul||
N|4421|Charlga Razorflank|B|1413|42.9|90.2|Razorfen Kraul||
N|4422|Agathelos the Raging|B|1413|42.9|90.2|Razorfen Kraul||
N|4424|Aggem Thorncurse|B|1413|42.9|90.2|Razorfen Kraul||
N|4543|Bloodmage Thalnos|B|1420|82.6|33.8|Scarlet Monastery - Graveyard||
N|4596|James Van Brunt|H|1458|61.2|30.2||War Quarter|
N|4605|Basil Frye|H|1458|60.4|28.5||War Quarter|
N|4711|Slitherblade Naga|B|1443|37.0|21.9||Sar'theris Strand|
N|4829|Aku'mai|B||||Blackfathom Deeps||
N|4831|Lady Sarevess|B|1440|14.5|14.2|Blackfathom Deeps||
N|4854|Grimlok|B|1418|44.6|12.1|Uldaman||
N|5048|Deviate Adder|B|1413|46.0|36.5|Wailing Caverns||
N|5164|Grumnus Steelshaper|A|1455|50.2|42.6||The Great Forge|
N|5232|Gordunni Brute|B|1444|75.4|33.9||Gordunni Outpost|
N|5249|Woodpaw Mongrel|B|1444|72.8|38.5||east of Grimtotem Compound|
N|5267|Unliving Atal'ai|B|1435|69.9|53.5|Sunken Temple||
N|5411|Krinkle Goodsteel|B|1446|51.5|28.8||Gadgetzan|
N|5511|Therum Deepforge|A|1453|63.5|37.4||Dwarven District|
N|5512|Kaita Deepforge|A|1453|63.3|37.6||Dwarven District|
N|5721|Dreamscythe|B||||Sunken Temple||
N|5775|Verdan the Everliving|B|1413|46.0|36.5|Wailing Caverns||
N|6031|Tormus Deepforge|A|1455|48.6|42.5||The Great Forge|
N|6109|Azuregos|B|1447|56.8|78.7||south of Southridge Beach|
N|6117|Highborne Lichling|B|1447|17.2|68.7||northeast of Shadowsong Shrine|
N|6199|Blood Elf Reclaimer|B|1447|56.7|28.1||Thalassian Base Camp|
N|6207|Caverndeep Ambusher|B|1426|24.3|39.8|Gnomeregan||
N|6229|Crowd Pummeler 9-60|B|1426|24.3|39.8|Gnomeregan||
N|7023|Obsidian Sentinel|B|1418|44.6|12.1|Uldaman||
N|7108|Jadefire Betrayer|B|1448|42.4|17.1||Jadefire Run|
N|7155|Deadwood Pathfinder|B|1448|48.4|91.4||Deadwood Village|
N|7230|Shayis Steelfury|H|1454|80.2|23.2||Valley of Honor|
N|7231|Kelgruk Bloodaxe|H|1454|81.9|18.3||Valley of Honor|
N|7232|Borgus Steelhand|A|1453|59.6|34.2||Dwarven District|
N|7358|Amnennar the Coldbringer|B|1413|49.0|93.9|Razorfen Downs||
N|7451|Raging Owlbeast|B|1452|58.3|34.4||northwest of Everlook|
N|7790|Orokk Omosh|H|1454|79.4|22.4||Valley of Honor|
N|7792|Aturk the Anvil|H|1454|80.8|23.2||Valley of Honor|
N|7798|Hank the Hammer|A|1453|62.9|36.8||Dwarven District|
N|7802|Galvan the Ancient|B|1434|50.6|20.5||southwest of Zul'Gurub|
N|7804|Trenton Lighthammer|B|1446|51.4|28.7||Gadgetzan|
N|7855|Southsea Pirate|B|1446|72.4|47.4||Lost Rigger Cove|
N|7873|Razorfen Battleguard|B|1413|46.7|91.6||Razorfen Downs|
N|8161|Harggan|A|1425|13.4|44.1||Wildhammer Keep|
N|8176|Gharash|H|1435|45.5|51.5||Stonard|
N|8215|Grimungous|B|1425|62.8|55.0||south of Skulk Rock|
N|8566|Dark Iron Lookout|B|1427|33.2|53.3||north of The Cauldron|
N|8600|Plaguebat|B|1423|13.4|67.4||north of Darrowmere Lake|
N|8878|Muuran|H|1443|55.7|56.6||Ghost Walker Post|
N|8893|Anvilrage Soldier|B|1427|34.8|85.3|Blackrock Depths||
N|8983|Golem Lord Argelmach|B|1427|34.8|85.3|Blackrock Depths||
N|9018|High Interrogator Gerstahn|B|1427|34.8|85.3|Blackrock Depths||
N|9025|Lord Roccor|B|1427|34.8|85.3|Blackrock Depths||
N|9027|Gorosh the Dervish|B|1427|34.8|85.3|Blackrock Depths||
N|9179|Jazzrik|B|1418|42.5|52.7||Valley of Fangs|
N|9216|Spirestone Warlord|B|1427|34.8|85.3|Lower Blackrock Spire||
N|9267|Smolderthorn Axe Thrower|B|1427|34.8|85.3|Lower Blackrock Spire||
N|9268|Smolderthorn Berserker|B|1427|34.8|85.3|Lower Blackrock Spire||
N|9537|Hurley Blackbreath|B|1427|34.8|85.3|Blackrock Depths||
N|9543|Ribbly Screwspigot|B|1427|34.8|85.3|Blackrock Depths||
N|9554|Hammered Patron|B|1427|34.8|85.3|Blackrock Depths||
N|9583|Bloodaxe Veteran|B|1427|34.8|85.3|Blackrock Spire||
N|9596|Bannok Grimaxe|B|1427|34.8|85.3|Lower Blackrock Spire||
N|9736|Quartermaster Zigris|B|1427|34.8|85.3|Lower Blackrock Spire||
N|10043|Ribbly's Crony|B|1427|34.8|85.3|Blackrock Depths||
N|10119|Volchan|B|1428|72.0|43.6||east of Ruins of Thaurissan|
N|10184|Onyxia|B|1445|52.6|76.8|Onyxia's Lair||
N|10266|Ug'thok|H|1454|80.6|23.6||Valley of Honor|
N|10317|Blackhand Elite|B|1427|34.8|85.3|Lower Blackrock Spire||
N|10438|Maleki the Pallid|B|1423|26.5|10.4|Stratholme (Service Gate)||
N|10637|Malyfous Darkhammer|B|1452|61.0|38.7||Everlook|
N|10856|Argent Quartermaster Hasana|B|1420|83.2|68.2||The Bulwark|
N|10857|Argent Quartermaster Lightspark|B|1422|42.8|83.8||Chillwind Camp|
N|10899|Goraluk Anvilcrack|B|1427|34.8|85.3|Lower Blackrock Spire||
N|10918|Lorax|B|1452|63.9|73.8||Frostwhisper Gorge|
N|10997|Cannon Master Willey|B|1423|26.5|10.4|Stratholme (Main Gate)||
N|11120|Crimson Hammersmith|B|1423|26.5|10.4|Stratholme (Main Gate)||
N|11121|Black Guard Swordsmith|B|1423|26.5|10.4|Stratholme (Service Gate)||
N|11146|Ironus Coldsteel|A|1455|50.8|43.0||The Great Forge|
N|11177|Okothos Ironrager|H|1454|79.7|23.6||Valley of Honor|
N|11178|Borgosh Corebender|H|1454|79.6|23.6||Valley of Honor|
N|11191|Lilith the Lithe|B|1452|61.3|37.1||Everlook|
N|11192|Kilram|B|1452|61.3|37.1||Everlook|
N|11193|Seril Scourgebane|B|1452|61.3|37.1||Everlook|
N|11278|Magnus Frostwake|B|1422|68.1|77.6||Caer Darrow|Ghost, needs the Spectral Essence
N|11441|Gordok Brute|B|1444|62.6|24.9|Dire Maul||
N|11517|Oggleflint|B|1454|52.6|49.0|Ragefire Chasm||
N|11518|Jergosh the Invoker|B|1454|52.6|49.0|Ragefire Chasm||
N|11520|Taragaman the Hungerer|B|1454|52.6|49.0|Ragefire Chasm||
N|11536|Quartermaster Miranda Breechlock|B|1423|71.7|50.2||Light's Hope Chapel|
N|11557|Meilosh|B|1450|31.5|92.0||northeast of Felpaw Village|
N|11559|Outcast Necromancer|B|2652|32.4|26.4||Valley of Bones|
N|11562|Drysnap Crawler|B|1443|24.1|81.9||Sar'theris Strand|
N|11787|Rock Borer|B|1443|28.2|56.4||Valley of Spears|
N|12118|Lucifron|B|1427|34.8|85.3|Molten Core||
N|12258|Razorlash|B|1443|29.1|62.5|Maraudon||
N|12259|Gehennas|B|1427|34.8|85.3|Molten Core||
N|12264|Shazzrah|B|1427|34.8|85.3|Molten Core||
N|12397|Lord Kazzak|B|1419|35.6|74.3||The Tainted Scar|
N|12944|Lokhtos Darkbargainer|B|1427|34.8|85.3|Blackrock Depths||
N|13141|Deeprot Stomper|B|1443|29.1|62.5|Maraudon||
N|13142|Deeprot Tangler|B|1443|29.1|62.5|Maraudon||
N|13418|Kaymard Copperpinch|B|1454|53.4|66.9||Valley of Strength|Winter Veil only
N|13433|Wulmort Jinglepocket|B|1455|33.4|67.8|||Winter Veil only
N|13437|Wing Commander Ichman|A|1459|48.3|84.1|Alterac Valley||
N|13956|Winterax Mystic|B|1459|37.6|46.2||west of Winterax Hold|
N|14368|Lorekeeper Lydros|B|1444|60.3|31.4|Dire Maul||
N|14424|Mirelow|B|1437|18.6|28.4||Sundown Marsh|
N|14461|Baron Charr|B|1449|44.6|46.0||Fire Plume Ridge|
N|14476|Krellack|B|1451|59.8|19.6||west of Staghelm Point|
N|14567|Derotain Mudsipper|B|1446|51.4|28.7||Gadgetzan|
N|14890|Taerar|B|1440|94.2|35.7||Bough Shadow|
N|14921|Rin'wosho the Trader|B|1434|15.1|16.0||Yojamba Isle|
N|15176|Vargus|B|1451|51.1|38.7||Cenarion Hold|
N|15263|The Prophet Skeram|B|1451|28.6|92.3|Temple of Ahn'Qiraj||
N|15340|Moam|B|1451|28.6|92.3|Ruins of Ahn'Qiraj||
N|16072|Tidelord Rrurgaz|B|1445|76.5|19.5||Alcaz Island|
N|32287|Archmage Alvareaux|B|1416|14.0|63.3||Dalaran|
N|247248|Legashi Summoner|B|1447|38.6|33.2|Blackmaw Hold||
N|248197|Gor'mak|H|1413|49.8|29.7||west of The Crossroads|
N|250187|Bladetooth Frenzy|B|1434|21.2|27.8|The Drowned City||
N|253139|Gorhak|B|1443|66.3|79.5||Magram Village|
N|253140|Molkar|B|1443|35.7|92.1||Gelkis Village|
N|253163|Grolkar|B|1443|69.8|77.9||Magram Village|
N|254151|Vayn Moongaze|B|2521|63.8|36.1||Shadowgale Forest|
N|255309|Defias Bounty Hunter|B|1445|75.3|14.1|Alcaz Prison||
N|256658|Gur'dok|H|2548|60.0|46.3||Rog'mar|
N|256730|Stondry Darkhammer|A|1433|10.3|74.7||Three Corners|
N|259250|Alphonse Dumas|A|2548|64.4|82.0||Farholde Keep|
N|259860|Martha Wellsworth|A|2548|64.2|84.1||Farholde Keep|
N|263399|Sam Sarsaparilla|A|1429|44.9|63.2||Goldshire|
N|263440|Hamur|H|2548|67.2|21.7||Bolder'ok|
N|263664|Raan Wildwind|B|2521|41.8|44.7||Shen'dar Village|
N|264078|Sutara Plainstalker|H|1412|34.5|22.9||Camp Gev'rek|
N|264797|Aisarra Nightmeadow|B|2482|71.0|51.0||Summit of Eternity|
N|265809|Brakk|H|1411|52.1|47.3||east of Razormane Grounds|
N|265810|Kaga Wildhoof|H|1412|46.2|67.2||Stonebull Lake|
N|265811|Lyreena Duskblade|A|1438|57.6|56.6||east of Dolanaar|
N|265812|Eleanor Shackleton|H|1420|57.2|55.5||east of Cold Hearth Manor|
N|265813|Eric Brighthammer|B|1426|46.7|53.9||Kharanos|
N|265866|Trigg Ironhand|A|2482|15.8|50.7||Elderwild|
N|266901|Pexmit|B|2482|58.8|34.0||Dae'gun|
N|267065|Syndicate Smuggler|B|1417|15.4|42.8||Thoradin's Wall|
C|2660|Rough Sharpening Stone|1|15|35|55|2862|1|0|2835:1|a
C|2661|Copper Chain Belt|30|70|90|110|2851|1|0|2840:6|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p100
C|2662|Copper Chain Pants|15|50|70|90|2852|1|0|2840:4|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p50
C|2663|Copper Bracers|1|20|40|60|2853|1|0|2840:2|a
C|2664|Runed Copper Bracers|65|90|102|115|2854|1|0|2840:10,3470:3|t500:150
C|2665|Coarse Sharpening Stone|40|40|47|55|2863|1|0|2836:1|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p100
C|2666|Runed Copper Belt|45|85|105|125|2857|1|0|2840:10|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p200
C|2667|Runed Copper Breastplate|55|95|115|135|2864|1|2881|2840:12,1210:1,3470:2|d3672:0.64
C|2668|Rough Bronze Leggings|80|120|135|150|2865|1|0|2841:6|t300:150
C|2670|Rough Bronze Cuirass|80|120|135|150|2866|1|0|2841:7|t500:150
C|2671|Rough Bronze Bracers|115|115|130|145|2867|1|0|2841:4|x
C|2672|Patterned Bronze Bracers|95|125|140|155|2868|1|0|2841:5,3478:2|t500:150
C|2673|Silvered Bronze Breastplate|105|135|150|165|2869|1|5578|2841:10,2842:2,3478:2,1705:1|d5048:5.6
C|2674|Heavy Sharpening Stone|100|100|107|115|2871|1|0|2838:1|t1000:150
C|2675|Shining Silver Breastplate|120|150|165|180|2870|1|0|2841:20,1206:2,1705:2,5500:2,2842:4|t1000:150
C|2737|Copper Mace|15|55|75|95|2844|1|0|2840:6,2880:1,2589:2|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p50
C|2738|Copper Axe|20|60|80|100|2845|1|0|2840:6,2880:1,2589:2|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p50
C|2739|Copper Shortsword|25|65|85|105|2847|1|0|2840:6,2880:1,2589:2|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p50
C|2740|Bronze Mace|85|115|130|145|2848|1|0|2841:6,2880:4,2319:1|t200:150
C|2741|Bronze Axe|90|120|135|150|2849|1|0|2841:7,2880:4,2319:1|t200:150
C|2742|Bronze Shortsword|95|125|140|155|2850|1|0|2841:5,2880:4,2319:2|t200:150
C|3115|Rough Weightstone|1|15|35|55|3239|1|0|2835:1|a
C|3116|Coarse Weightstone|40|40|47|55|3240|1|0|2836:1|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p100
C|3117|Heavy Weightstone|100|100|107|115|3241|1|0|2838:1|t1000:150
C|3292|Heavy Copper Broadsword|70|110|130|150|3487|1|0|2840:14,2880:2,818:2,2319:2|t500:150
C|3293|Copper Battle Axe|30|70|90|110|3488|1|0|2840:12,2880:2,774:2,3470:2,2318:2|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p250
C|3294|Thick War Axe|45|85|105|125|3489|1|0|2840:10,2880:2,2842:2,3470:2,2318:2|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p500
C|3295|Deadly Bronze Poniard|100|130|145|160|3490|1|2883|2841:4,3466:1,2459:1,1210:2,3478:2,2319:2|d14424:0.86
C|3296|Heavy Bronze Mace|105|135|150|165|3491|1|0|2841:8,3466:1,1206:1,1210:1,3478:2,2319:2|t1000:150
C|3297|Mighty Iron Hammer|120|150|165|180|3492|1|3608|3575:6,3466:2,3391:1,1705:2,3478:2,2319:2|w21:34
C|3319|Copper Chain Boots|20|60|80|100|3469|1|0|2840:8|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p50
C|3320|Rough Grinding Stone|25|45|65|85|3470|1|0|2835:2|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p100
C|3321|Copper Chain Vest|30|70|90|110|3471|1|3609|2840:8,774:1,3470:2|q1578
C|3323|Runed Copper Gauntlets|35|75|95|115|3472|1|0|2840:8,3470:2|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p100
C|3324|Runed Copper Pants|35|75|95|115|3473|1|0|2840:8,2320:3,3470:3|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p200
C|3325|Gemmed Copper Gauntlets|35|75|95|115|3474|1|3610|2840:8,818:1,774:1|d1545:0
C|3326|Coarse Grinding Stone|50|50|70|90|3478|1|0|2836:2|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p250
C|3328|Rough Bronze Shoulders|85|115|130|145|3480|1|0|2841:5,1210:1,3478:1|t500:150
C|3330|Silvered Bronze Shoulders|100|130|145|160|3481|1|2882|2841:8,2842:2,3478:2|w16:27
C|3331|Silvered Bronze Boots|105|135|150|165|3482|1|0|2841:6,2842:1,3478:2|t500:150
C|3333|Silvered Bronze Gauntlets|110|140|155|170|3483|1|0|2841:8,2842:1,3478:2|t1000:150
C|3334|Green Iron Boots|120|150|165|180|3484|1|3611|3575:4,1705:2,3478:2,2605:1|d436:7.1;d3637:2.4;d2269:1.8
C|3336|Green Iron Gauntlets|125|155|170|185|3485|1|3612|3575:4,5498:2,3478:2,2605:1|d4064:8.3
C|3337|Heavy Grinding Stone|100|100|112|125|3486|1|0|2838:3|t1000:150
C|3491|Big Bronze Knife|80|110|125|140|3848|1|0|2841:6,2880:4,3470:2,818:1,2319:1|t600:150
C|3492|Hardened Iron Shortsword|135|160|172|185|3849|1|12162|3575:6,3466:2,3486:1,1705:2,4234:3|v2843;v3356;v5512
C|3493|Jade Serpentblade|150|175|187|200|3850|1|3866|3575:8,3466:2,3486:2,1529:2,4234:3|d2271:0.96;w26:38
C|3494|Solid Iron Maul|130|155|167|180|3851|1|10858|3575:8,3466:2,3486:1,2842:4,4234:2|v1471;v8878;v9179
C|3495|Golden Iron Destroyer|145|170|182|195|3852|1|3867|3575:10,3577:4,1705:2,3466:2,4234:2,3486:2|d6207:3.4;d1707:2.9
C|3496|Moonsteel Broadsword|155|180|192|205|3853|1|12163|3859:8,3466:2,3486:2,1705:3,4234:3|v2482
C|3497|Frost Tiger Blade|175|200|212|225|3854|1|3868|3859:8,3466:2,3486:2,1529:2,3829:1,4234:4|w32:44
C|3498|Massive Iron Axe|160|185|197|210|3855|1|12164|3575:14,3466:2,3486:2,3577:4,4234:2|v1146;v2483
C|3500|Shadow Crescent Axe|175|200|212|225|3856|1|3869|3859:10,3466:2,3486:3,3864:2,3824:1,4234:3|d11562:5.3
C|3501|Green Iron Bracers|140|165|177|190|3835|1|0|3575:6,2605:1|t1000:225
C|3502|Green Iron Helm|145|170|182|195|3836|1|0|3575:12,3864:1,2605:1|t1250:225
C|3503|Golden Scale Coif|165|190|202|215|3837|1|6047|3859:8,3577:2,3486:2|v5411
C|3504|Green Iron Shoulders|135|160|172|185|3840|1|3870|3575:7,3486:1,2605:1|w26:38
C|3505|Golden Scale Shoulders|150|175|187|200|3841|1|3871|3859:6,3577:2,3486:1|d7873:5.3
C|3506|Green Iron Leggings|130|155|167|180|3842|1|0|3575:8,3486:1,2605:1|t5000:225
C|3507|Golden Scale Leggings|145|170|182|195|3843|1|3872|3575:10,3577:2,3486:1|d1053:10
C|3508|Green Iron Hauberk|155|180|192|205|3844|1|0|3575:20,3486:4,1529:2,1206:2,4255:1|t7500:225
C|3511|Golden Scale Cuirass|170|195|207|220|3845|1|3873|3859:12,3577:2,3486:4,1529:2|w32:44
C|3513|Polished Steel Boots|160|185|197|210|3846|1|3874|3859:8,3864:1,1705:1,3486:2|d2556:1.3
C|3515|Golden Scale Boots|175|200|212|225|3847|1|3875|3859:10,3577:4,3486:4,3864:1|w
C|6517|Pearl-handled Dagger|85|115|130|145|5540|1|0|2841:6,3466:1,5498:2,3478:2|t800:150
C|6518|Iridescent Hammer|115|145|160|175|5541|1|5543|2841:10,3466:1,5500:1,3478:2,2319:2|w21:33
C|7221|Iron Shield Spike|125|155|170|185|6042|1|6044|3575:6,3478:4|d2408:0.55
C|7222|Iron Counterweight|140|165|177|190|6043|1|6045|3575:4,3478:2,1705:1|w27:38
C|7223|Golden Scale Bracers|160|185|197|210|6040|1|0|3859:5,3486:2|t1000:225
C|7224|Steel Weapon Chain|165|190|202|215|6041|1|6046|3859:8,3486:2,4234:4|d250187:0
C|7408|Heavy Copper Maul|40|80|100|120|6214|1|0|2840:12,2880:2,2318:2|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p300
C|7817|Rough Bronze Boots|70|100|115|130|6350|1|0|2841:6,3470:6|t200:150
C|7818|Silver Rod|75|80|82|85|6338|1|0|2842:1,3470:2|t100:150
C|8366|Ironforge Chain|80|80|100|120|6730|1|0|2840:12,774:2,3470:2|x
C|8367|Ironforge Breastplate|100|115|135|155|6731|1|6735|2840:16,818:2,3470:3|q1618
C|8368|Ironforge Gauntlets|140|140|155|170|6733|1|0|2841:8,1210:3,3478:4|x
C|8768|Iron Buckle|125|125|127|130|7071|2|0|3575:1|t250:150
C|8880|Copper Dagger|25|65|85|105|7166|1|0|2840:6,2880:1,3470:1,2318:1|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p100
C|9811|Barbaric Iron Shoulders|140|160|172|185|7913|1|7978|3575:8,5635:4,1210:2,3486:2|q2752
C|9813|Barbaric Iron Breastplate|140|160|172|185|7914|1|7979|3575:20,3486:4|q2751
C|9814|Barbaric Iron Helm|150|175|187|200|7915|1|7980|3575:10,5637:2,5635:2|q2754
C|9818|Barbaric Iron Boots|155|180|192|205|7916|1|7981|3575:12,5637:4,818:4,3486:2|q2753
C|9820|Barbaric Iron Gloves|160|185|197|210|7917|1|7982|3575:14,3486:3,5637:2|q2755
C|9916|Steel Breastplate|175|200|212|225|7963|1|0|3859:16,3486:3|t2500:225
C|9918|Solid Sharpening Stone|175|175|180|185|7964|1|0|7912:1|t2500:225
C|9920|Solid Grinding Stone|175|175|180|185|7966|1|0|7912:4|t2500:225
C|9921|Solid Weightstone|175|175|180|185|7965|1|0|7912:1|t2500:225
C|9926|Heavy Mithril Shoulder|180|200|210|220|7918|1|0|3860:8,4234:6|t5000:225
C|9928|Heavy Mithril Gauntlet|180|200|210|220|7919|1|0|3860:6,4338:4|t5000:225
C|9931|Mithril Plate Pants|185|205|215|225|7920|1|0|3860:12|t5000:225
C|9933|Heavy Mithril Pants|185|205|215|225|7921|1|7975|3860:10,1705:2|w36:48
C|9935|Steel Plate Helm|190|210|220|230|7922|1|0|3859:14,7966:1|t5000:225
C|9937|Mithril Plate Bracers|190|210|220|230|7924|1|7995|3860:8,3864:2|v8161;v8176
C|9939|Mithril Shield Spike|190|210|220|230|7967|1|7976|3860:4,6037:2,7966:4|w38:49
C|9942|Mithril Plate Gloves|215|215|225|235|7925|1|0|3860:8,4234:6,4338:4|x
C|9945|Ornate Mithril Pants|210|215|225|235|7926|1|7983|3860:12,6037:1,7966:1,7909:1|q2761
C|9950|Ornate Mithril Gloves|210|215|225|235|7927|1|7984|3860:10,4338:6,6037:1,7966:1|q2762
C|9952|Ornate Mithril Shoulders|210|220|230|240|7928|1|7985|3860:12,6037:1,4304:6|q2763
C|9954|Truesilver Gauntlets|220|220|230|240|7938|1|0|3860:10,6037:8,7909:3,3864:3,5966:1,7966:2|s5164:6;s7230:6;s11177:6
C|9957|Orcish War Leggings|210|225|235|245|7929|1|7994|3860:12,7067:1|q2756
C|9959|Heavy Mithril Breastplate|205|225|235|245|7930|1|0|3860:16|t15000:300
C|9961|Mithril Coif|205|225|235|245|7931|1|0|3860:10,4338:6|t15000:300
C|9964|Mithril Spurs|210|230|240|250|7969|1|7989|3860:4,7966:3|d13142:0
C|9966|Mithril Plate Shoulders|210|230|240|250|7932|1|7991|3860:14,4304:4,3864:4|d10184:0
C|9968|Heavy Mithril Boots|210|230|240|250|7933|1|0|3860:14,4304:4|t20000:300
C|9970|Heavy Mithril Helm|220|230|240|250|7934|1|7990|3860:14,7909:1|d8215:2.02
C|9972|Ornate Mithril Breastplate|240|235|245|255|7935|1|0|3860:16,6037:6,7077:1,7966:1|q2773
C|9974|Truesilver Breastplate|240|240|250|260|7939|1|0|3860:12,6037:24,7910:4,7971:4,7966:2|s5164:6;s7230:6;s11177:6
C|9979|Ornate Mithril Boots|245|240|250|260|7936|1|0|3860:14,6037:2,4304:4,7966:1,7909:1|q2772
C|9980|Ornate Mithril Helm|245|240|250|260|7937|1|0|3860:16,6037:2,7971:1,7966:1|q2771
C|9983|Copper Claymore|25|65|85|105|7955|1|0|2840:10,2880:2,3470:1,2318:1|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p100
C|9985|Bronze Warhammer|100|155|170|185|7956|1|0|2841:8,3466:1,2319:1|t250:150
C|9986|Bronze Greatsword|105|135|150|165|7957|1|0|2841:12,3466:2,2319:2|t500:150
C|9987|Bronze Battle Axe|110|140|155|170|7958|1|0|2841:14,3466:1,2319:2|t500:150
C|9993|Heavy Mithril Axe|185|210|222|235|7941|1|0|3860:12,3864:2,7966:1,4234:4|t10000:225
C|9995|Blue Glittering Axe|195|220|232|245|7942|1|7992|3860:16,7909:2,7966:1,4304:4|w37:48
C|9997|Wicked Mithril Blade|200|225|237|250|7943|1|8029|3860:14,6037:4,7966:1,4304:2|d11787:0.94;d2611:0.84;d13141:0.81
C|10001|Big Black Mace|205|230|242|255|7945|1|0|3860:16,7971:1,1210:4,7966:1,4304:2|t15000:300
C|10003|The Shatterer|210|235|247|260|7954|1|0|3860:24,7075:4,6037:6,3864:5,1529:5,7966:4,4304:4|s7231:7;s7232:7;s11146:7;s11178:7;p13500
C|10005|Dazzling Mithril Rapier|215|240|252|265|7944|1|7993|3860:14,7909:1,1705:2,1206:2,7966:1,4338:2|w42:54
C|10007|Phantom Blade|220|245|257|270|7961|1|0|3860:28,7081:6,6037:8,3823:2,7909:6,7966:4,4304:2|s7231:7;s7232:7;s11146:7;s11178:7;p13500
C|10009|Runed Mithril Hammer|220|245|257|270|7946|1|8028|3860:18,7075:2,7966:1,4304:4|w43:53
C|10011|Blight|225|250|262|275|7959|1|0|3860:28,7972:10,6037:10,7966:6,4304:6|s7231:7;s7232:7;s11146:7;s11178:7;p13500
C|10013|Ebon Shiv|230|255|267|280|7947|1|8030|3860:12,6037:6,7910:2,7966:1,4304:2|v11278
C|10015|Truesilver Champion|235|260|272|285|7960|1|0|3860:30,6037:16,7910:6,7081:4,7966:8,4304:6|s7231:7;s7232:7;s11146:7;s11178:7;p13500
C|11454|Inlaid Mithril Cylinder|200|200|212|225|9060|1|10713|3860:5,3577:1,6037:1|x
C|11643|Golden Scale Gauntlets|210|200|210|220|9366|1|9367|3859:10,3577:4,3486:4,3864:1|q2758
C|12259|Silvered Bronze Leggings|130|155|167|180|10423|1|10424|2841:12,2842:4,3478:2|w21:33
C|12260|Rough Copper Vest|1|15|35|55|10421|1|0|2840:4|a
C|14379|Golden Rod|125|130|132|135|11128|1|0|3577:1,3478:2|t250:150
C|14380|Truesilver Rod|175|180|182|185|11144|1|0|6037:1,3486:1|t2500:225
C|15292|Dark Iron Pulverizer|240|260|270|280|11608|1|11610|11371:18,7077:4|d9027:0;z7
C|15293|Dark Iron Mail|245|265|275|285|11606|1|11614|11371:10,7077:2|c173232
C|15294|Dark Iron Sunderer|250|270|280|290|11607|1|11611|11371:26,7077:4|d10043:9.24;d9554:7.76;z7
C|15295|Dark Iron Shoulders|255|275|285|295|11605|1|11615|11371:6,7077:1|c173234
C|15296|Dark Iron Plate|260|280|290|300|11604|1|11612|11371:20,7077:8|d9543:0;z6
C|15972|Glinting Steel Dagger|155|180|192|205|12259|1|0|3859:10,3466:2,1206:1,7067:1,4234:1|t7500:225
C|15973|Searing Golden Blade|165|190|202|215|12260|1|12261|3859:10,3577:4,7068:2,4234:2|w
C|16639|Dense Grinding Stone|225|230|232|235|12644|1|0|12365:4|t10000:300
C|16640|Dense Weightstone|225|230|232|235|12643|1|0|12365:1|t10000:300
C|16641|Dense Sharpening Stone|225|230|232|235|12404|1|0|12365:1|t10000:300
C|16642|Thorium Armor|225|245|255|265|12405|1|12682|12359:16,12361:1,11188:4|d5267:5.3
C|16643|Thorium Belt|225|245|255|265|12406|1|12683|12359:12,11186:4|w47:58
C|16644|Thorium Bracers|230|250|260|270|12408|1|12684|12359:12,11184:4|d255309:4.8
C|16645|Radiant Belt|235|255|265|275|12416|1|12685|12359:10,7077:2|d12397:2.46;d6109:2.46;d14890:1.65
C|16646|Imperial Plate Shoulders|265|260|270|280|12428|1|12687|12359:24,8170:6,3864:2|q7659
C|16647|Imperial Plate Belt|265|260|270|280|12424|1|12688|12359:22,8170:6,7909:1|q7653
C|16648|Radiant Breastplate|245|265|275|285|12415|1|12689|12359:18,7077:2,7910:1|w47:58
C|16649|Imperial Plate Bracers|265|265|275|285|12425|1|12690|12359:20,7910:1|q7655
C|16651|Thorium Shield Spike|250|270|280|290|12645|1|12692|12359:4,12644:4,7076:2|w49:57
C|16652|Thorium Boots|255|275|285|295|12409|1|12693|12359:20,8170:8,11185:4|d9216:7.7
C|16653|Thorium Helm|255|275|285|295|12410|1|12694|12359:24,7910:1,11188:4|d13437:1;w51:58
C|16654|Radiant Gloves|260|280|290|300|12418|1|12695|12359:18,7077:4|d13956:0.62
C|16655|Fiery Plate Gauntlets|265|285|295|305|12631|1|12699|12359:20,12655:6,7078:2,7910:4|q5124;z6
C|16656|Radiant Boots|265|285|295|305|12419|1|12697|12359:14,7077:4|w52:59
C|16657|Imperial Plate Boots|270|290|300|310|12426|1|12700|12359:34,7910:1,7909:1|q7654
C|16658|Imperial Plate Helm|270|290|300|310|12427|1|12701|12359:34,7910:2|q7657
C|16659|Radiant Circlet|270|290|300|310|12417|1|12702|12359:18,7077:4|d12397:2.46;d6109:2.46;d14890:1.65
C|16660|Dawnbringer Shoulders|265|285|295|305|12625|1|12698|12359:20,12360:4,12364:2,7080:2|r529:21000;d12397:3.75;d6109:3.75;z6
C|16662|Thorium Leggings|275|295|305|315|12414|1|12704|12359:26,11186:4|d14461:0.68;d14476:0.52
C|16663|Imperial Plate Chest|275|295|305|315|12422|1|12705|12359:40,7910:2|q7656
C|16664|Runic Plate Shoulders|275|295|305|315|12610|1|12706|12359:20,12360:2,3577:6|d4366:9.21
C|16665|Runic Plate Boots|275|295|305|315|12611|1|12707|12359:20,12360:2,2842:10|d1836:10.02
C|16667|Demon Forged Breastplate|260|280|290|300|12628|1|12696|12359:40,12662:10,12361:4,7910:4|q5127;d10899:0;z6
C|16724|Whitesoul Helm|290|310|320|330|12633|1|12711|12359:20,12655:4,6037:6,3577:6,12800:2|w53:59;z6
C|16725|Radiant Leggings|280|300|310|320|12420|1|12713|12359:20,7077:4|d9268:10;d9267:5.3;d10317:5;w55:59
C|16726|Runic Plate Helm|280|300|310|320|12612|1|12714|12359:30,12360:2,6037:2,12364:1|d4364:5.52
C|16729|Lionheart Helm|300|320|330|340|12640|1|12717|12359:80,12360:12,8146:40,12361:10,12800:4|d12397:3.75;d6109:3.75;z6
C|16730|Imperial Plate Leggings|280|300|310|320|12429|1|12715|12359:44,7910:2|q7658
C|16731|Runic Breastplate|285|305|315|325|12613|1|12718|12359:40,12360:2,7910:1|d4368:11.44;d16072:0
C|16732|Runic Plate Leggings|285|305|315|325|12614|1|12719|12359:40,12360:2,7910:1|d1885:100
C|16741|Stronghold Gauntlets|300|320|330|340|12639|1|12720|12360:15,12655:20,7076:10,12361:4,12799:4|d12397:3.75;d6109:3.75;z6
C|16742|Enchanted Thorium Helm|300|320|330|340|12620|1|12725|12360:6,12655:16,7076:6,12799:2,12800:1|q7651;z6
C|16744|Enchanted Thorium Leggings|300|320|330|340|12619|1|12726|12360:10,12655:20,7080:6,12361:2,12364:1|q7650;z6
C|16745|Enchanted Thorium Breastplate|300|320|330|340|12618|1|12727|12360:8,12655:24,7076:4,7080:4,12364:2,12800:2|q7649;z6
C|16960|Thorium Greatsword|260|260|272|285|12764|1|0|12359:16,12644:2,8170:4|x
C|16965|Bleakwood Hew|270|270|282|295|12769|1|0|12359:30,12803:6,8153:6,12799:6,12644:2,8170:8|x
C|16967|Inlaid Thorium Hammer|270|270|282|295|12772|1|0|12359:30,3577:4,6037:2,12361:2,8170:4|x
C|16969|Ornate Thorium Handaxe|250|275|287|300|12773|1|12819|12359:20,12799:2,12644:2,8170:4|v11278
C|16970|Dawn's Edge|250|275|287|300|12774|1|12821|12359:30,12655:4,7910:4,12361:4,12644:2,8170:4|q5306;z7
C|16971|Huge Thorium Battleaxe|255|280|292|305|12775|1|12823|12359:40,12644:6,8170:6|v11278
C|16973|Enchanted Battlehammer|255|280|292|305|12776|1|12824|12359:20,12655:6,12364:2,12804:4,8170:4|q5305;z7
C|16978|Blazing Rapier|255|280|292|305|12777|1|12825|12655:10,7078:4,7077:4,12800:2,12644:2|q5307;z7
C|16983|Serenity|260|285|297|310|12781|1|12827|12655:6,12360:2,12804:4,12799:2,12361:2,12364:1|d11120:0;z7
C|16984|Volcanic Hammer|265|290|302|315|12792|1|12828|12359:30,7077:4,7910:4,8170:4|d10119:100
C|16985|Corruption|265|290|302|315|12782|1|12830|12359:40,12360:2,12662:16,12808:8,12361:2,12644:2,8170:4|d11121:0;z7
C|16986|Blood Talon|325|325|337|350|12795|1|0|12655:10,12360:10,12662:8,7910:10,12644:2|x
C|16987|Darkspear|325|325|337|350|12802|1|0|12655:20,12804:20,12364:2,12800:2,12644:2|x
C|16988|Hammer of the Titans|300|320|330|340|12796|1|12833|12359:50,12360:15,12809:4,12810:6,7076:10|d10438:10.3;z7
C|16990|Arcanite Champion|300|320|330|340|12790|1|12834|12360:15,12800:8,12811:1,12799:4,12810:8,12644:2|d10899:0;z7
C|16991|Annihilator|300|295|305|315|12798|1|12835|12359:40,12360:12,12808:10,12364:8,12644:2,12810:4|d9736:6.7;z7
C|16992|Frostguard|300|320|330|340|12797|1|12836|12360:18,12361:8,12800:8,7080:4,12644:2,12810:4|d1844:100;z7
C|16993|Masterwork Stormhammer|300|320|330|340|12794|1|12837|12655:20,12364:8,12799:8,7076:6,12810:4|d10899:0;z7
C|16994|Arcanite Reaper|300|320|330|340|12784|1|12838|12360:20,12810:6,12644:2|d9596:0;z7
C|16995|Heartseeker|300|320|330|340|12783|1|12839|12360:10,12655:10,12810:2,7910:6,12800:6,12799:6,12644:4|d10997:0;z7
C|19666|Silver Skeleton Key|75|75|85|95|15869|2|0|2842:1,3470:1|t100:150
C|19667|Golden Skeleton Key|125|125|135|145|15870|2|0|3577:1,3486:1|t250:150
C|19668|Truesilver Skeleton Key|175|175|185|195|15871|2|0|6037:1,7966:1|t2500:225
C|19669|Arcanite Skeleton Key|250|250|255|260|15872|2|0|12360:1,12644:1|t10000:300
C|20201|Arcanite Rod|250|250|255|260|16206|1|0|12360:3,12644:1|t10000:300
C|20872|Fiery Chain Girdle|270|290|300|310|16989|1|17049|11371:6,17010:3,17011:3|v12944;r59:9000;z6;l
C|20873|Fiery Chain Shoulders|300|320|330|340|16988|1|17053|11371:16,17010:4,17011:5|v12944;r59:21000;z6
C|20874|Dark Iron Bracers|270|290|300|310|17014|1|17051|11371:4,17010:2,17011:2|v12944;r59:3000;z6;l
C|20876|Dark Iron Leggings|300|320|330|340|17013|1|17052|11371:16,17010:4,17011:6|v12944;r59:21000;z6
C|20890|Dark Iron Reaver|300|320|330|340|17015|1|17059|11371:16,17010:12,11382:2,12810:2|v12944;r59:9000;z7;l
C|20897|Dark Iron Destroyer|300|320|330|340|17016|1|17060|11371:18,17011:12,11382:2,12810:2|v12944;r59:9000;z7;l
C|21161|Sulfuron Hammer|300|325|337|350|17193|1|18592|17203:8,11371:20,12360:50,7078:25,11382:10,17011:10,17010:10|d9537:0
C|21913|Edge of Winter|165|190|202|215|17704|1|17706|3859:10,3829:1,7070:2,7069:2,4234:2|q6984;q7045;q8769
C|22757|Elemental Sharpening Stone|300|275|285|295|18262|1|18264|7067:2,12365:3|d12264:1.4;d12259:1.4;d12118:1.4
C|23632|Girdle of the Dawn|265|285|295|305|19051|1|19203|12359:8,6037:6,12811:1|r529:9000;v10856;v10857;v11536
C|23633|Gloves of the Dawn|300|320|330|340|19057|1|19205|12360:2,6037:10,12811:1|r529:21000;v10856;v10857;v11536
C|23636|Dark Iron Helm|300|320|330|340|19148|1|19206|17011:4,17010:2,11371:4|v12944;r59:9000;z6;l
C|23637|Dark Iron Gauntlets|300|320|330|340|19164|1|19207|17011:3,17010:5,17012:4,11371:4,11382:2|v12944;r59:21000;z6
C|23638|Black Amnesty|300|320|330|340|19166|1|19208|17011:3,17010:6,12360:12,11382:1,11371:4|v12944;r59:21000;z7
C|23639|Blackfury|300|320|330|340|19167|1|19209|17011:5,17010:2,12360:16,11371:6|v12944;r59:21000;z7
C|23650|Ebon Hand|300|295|305|315|19170|1|19210|17011:4,17010:7,12360:12,11371:8,12800:4|v12944;r59:42000;z7
C|23652|Blackguard|300|295|305|315|19168|1|19211|17011:6,17010:6,12360:10,11371:6,12809:12|v12944;r59:42000;z7
C|23653|Nightfall|300|295|305|315|19169|1|19212|17011:8,17010:5,12360:10,11371:12,12364:4|v12944;r59:42000;z7
C|24136|Bloodsoul Breastplate|300|320|330|340|19690|1|19776|12359:20,19774:10,19726:2,7910:2|v14921;r270:21000
C|24137|Bloodsoul Shoulders|300|320|330|340|19691|1|19777|12359:16,19774:8,19726:2,7910:1|v14921;r270:9000
C|24138|Bloodsoul Gauntlets|300|320|330|340|19692|1|19778|12359:12,19774:6,19726:2,12810:4|v14921;r270:3000
C|24139|Darksoul Breastplate|300|320|330|340|19693|1|19779|12359:20,19774:14,12799:2|v14921;r270:21000
C|24140|Darksoul Leggings|300|320|330|340|19694|1|19780|12359:18,19774:12,12799:2|v14921;r270:9000
C|24141|Darksoul Shoulders|300|320|330|340|19695|1|19781|12359:16,19774:10,12799:1|v14921;r270:3000
C|24399|Dark Iron Boots|300|320|330|340|20039|1|20040|17011:3,17010:3,17012:4,11371:6|v12944;r59:42000;z6
C|24912|Darkrune Gauntlets|300|320|330|340|20549|1|20553|12359:12,20520:6,6037:6,12810:2|x
C|24913|Darkrune Helm|300|320|330|340|20551|1|20555|12359:16,20520:8,6037:8,11754:1|x
C|24914|Darkrune Breastplate|300|320|330|340|20550|1|20554|12359:20,20520:10,6037:10|x
C|27585|Heavy Obsidian Belt|320|320|330|340|22197|1|0|22202:14,12655:4,7076:2|x
C|27586|Jagged Obsidian Shield|300|320|330|340|22198|1|22219|22203:8,22202:24,12655:8,7076:4|x;r609:21000
C|27587|Thick Obsidian Breastplate|300|320|330|340|22196|1|22222|22203:18,22202:40,12655:12,7076:10,12364:4|d15263:15
C|27588|Light Obsidian Belt|320|320|330|340|22195|1|0|22202:14,12810:4|x
C|27589|Black Grasp of the Destroyer|300|320|330|340|22194|1|22220|22203:8,22202:24,12810:8,13512:1|d15340:15
C|27590|Obsidian Mail Tunic|300|320|330|340|22191|1|22221|22203:15,22202:36,12810:12,12809:10,12800:4|x;r609:42000
C|27829|Titanic Leggings|300|320|330|340|22385|1|22388|12360:12,12655:20,7076:10,13510:2|d12397:3.75;d6109:3.75;z6
C|27830|Persuader|300|320|330|340|22384|1|22390|12360:15,11371:10,12808:20,20520:20,15417:10,12753:2|d12397:3.75;d6109:3.75;z7
C|27832|Sageblade|300|320|330|340|22383|1|22389|12360:12,20725:2,13512:2,12810:4|d12397:3.75;d6109:3.75;z7
C|28242|Icebane Breastplate|300|320|330|340|22669|1|22703|22682:7,12359:16,12360:2,7080:4|x;r529:42000
C|28243|Icebane Gauntlets|300|320|330|340|22670|1|22704|22682:5,12359:12,12360:2,7080:2|x;r529:21000
C|28244|Icebane Bracers|300|320|330|340|22671|1|22705|22682:4,12359:12,12360:2,7080:2|x;r749:21000
C|430397|Blackfathom Sharpening Stone|100|100|110|120|211845|1|211846|2863:1,10938:1|x
C|435910|Low-Background Truesilver Plates|200|200|210|220|213376|1|215384|6037:1,213373:5|x
C|439120|Golden Scale Gauntlets|205|225|235|245|217273|1|217274|3859:10,3577:4,3486:4,3864:1|x
C|1230171|Sharpening Wheel|20|20|20|20|279944|1|0|2835:1,2840:1|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p100;q96044;q97900;q97916;q97928;q97939;q97952;q97964
C|1245287|Copper Rod|1|10|12|15|6217|1|0|2840:1|a
C|1252229|Gemmed Copper Boots|35|40|40|40|250620|1|251332|2840:2,818:2,774:2,2318:4|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p100
C|1252230|Strange Copper Boots|35|40|40|40|250621|1|251333|2840:2,10940:4,2318:2|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p100
C|1252231|Glowing Copper Boots|35|40|40|40|250482|1|251334|2840:2,10938:4,2318:2|s1383:0;s2836:0;s2998:0;s3174:0;s3355:0;s4258:0;s4596:0;s4605:0;s5511:0;s256658:0;s259250:0;p100
C|1252232|Sterling Silver Boots|100|130|145|160|250483|1|251335|2842:6,2840:2,3478:2,2319:2|d2261:2.6
C|1252233|Sterling Silver Leggings|105|135|150|165|250484|1|251336|2842:10,2840:3,3478:3|d48:2
C|1252234|Sterling Silver Gauntlet|105|135|150|165|250485|1|251337|2842:6,2840:2,3478:2|x
C|1252235|Sterling Silver Shoulders|110|140|155|170|250486|1|251338|2842:6,2840:2,3478:2|d433:4.4
C|1252236|Sterling Silver Breastplate|125|155|170|185|250487|1|251339|2842:12,2840:4,3478:3|x
C|1252237|Veteran's Chain Shirt|80|85|85|85|250488|1|251340|2841:4,3470:2,5498:2|d644:0
C|1252238|Guard's Chain Shirt|80|85|85|85|250489|1|251341|2841:4,3470:2,1210:2|i1
C|1252239|Protector's Chain Shirt|80|85|85|85|250490|1|251342|2841:4,3470:2,818:2|i1
C|1252240|Acolyte's Chain Shirt|80|85|85|85|250491|1|251343|2841:4,3470:2,10940:2|d11517:8.3
C|1252241|Crusader's Chain Shirt|80|85|85|85|250492|1|251344|2841:4,3470:2,10938:2|d3653:0
C|1252242|Veteran's Chain Leggings|95|100|100|100|250493|1|251345|2841:6,3478:2,5498:4|d5775:0;d3886:0
C|1252243|Guard's Chain Leggings|95|100|100|100|250494|1|251346|2841:6,3478:2,1210:4|d4278:0
C|1252244|Protector's Chain Leggings|95|100|100|100|250495|1|251347|2841:6,3478:2,818:4|i2
C|1252245|Acolyte's Chain Leggings|95|100|100|100|250496|1|251348|2841:6,3478:2,10940:4|d639:0
C|1252246|Crusader's Chain Leggings|95|100|100|100|250497|1|251349|2841:6,3478:2,10938:4|d4275:0;d3674:0
C|1252247|Veteran's Chain Helm|125|130|130|130|250498|1|251350|2841:8,3478:2,5498:6|d6229:0;d4424:0;d4420:0
C|1252248|Guard's Chain Helm|125|130|130|130|250499|1|251351|2841:8,3478:2,1210:6|i3
C|1252249|Protector's Chain Helm|125|130|130|130|250500|1|251352|2841:8,3478:2,818:6|d4543:0
C|1252250|Acolyte's Chain Helm|125|130|130|130|250501|1|251353|2841:8,3478:2,10940:6|d4421:0
C|1252251|Crusader's Chain Helm|125|130|130|130|250502|1|251354|2841:8,3478:2,10938:6|i3
C|1252252|Veteran's Boots|85|115|130|145|250503|1|251355|2841:12,3478:2,249427:4,5498:5|v248197;v256730;d256730:0
C|1252253|Guard's Boots|85|115|130|145|250504|1|251356|2841:12,3478:2,249427:4,1210:5|v248197;v256730;d256730:0
C|1252254|Protector's Boots|85|115|130|145|250505|1|251357|2841:12,3478:2,249427:4,818:5|v248197;v256730;d256730:0
C|1252255|Acolyte's Boots|85|115|130|145|250506|1|251358|2841:12,3478:2,249427:4,10940:5|v248197;v256730;d256730:0
C|1252256|Crusader's Boots|85|115|130|145|250507|1|251359|2841:12,3478:2,249427:4,10938:5|v248197;v256730;d256730:0
C|1252257|Veteran's Gloves|80|110|125|140|250508|1|251360|2841:10,3470:4,249410:2,5498:3|v248197;v256730;d11518:0
C|1252258|Guard's Gloves|80|110|125|140|250509|1|251361|2841:10,3470:4,249410:2,1210:3|v248197;v256730;d11520:0
C|1252259|Protector's Gloves|80|110|125|140|250510|1|251362|2841:10,3470:4,249410:2,818:3|v248197;v256730;d11520:0
C|1252260|Acolyte's Gloves|80|110|125|140|250511|1|251363|2841:10,3470:4,249410:2,10940:3|v248197;v256730;d11520:0
C|1252261|Crusader's Gloves|80|110|125|140|250512|1|251364|2841:10,3470:4,249410:2,10938:3|v248197;v256730;d256730:0
C|1252262|Veteran's Chain Belt|45|85|105|125|250513|1|251365|2840:12,3470:4,249427:2,5498:2|v248197;v256730;d256730:0
C|1252263|Guard's Chain Belt|45|85|105|125|250514|1|251366|2840:12,3470:4,249427:2,1210:2|v248197;v256730;d256730:0
C|1252264|Protector's Chain Belt|45|85|105|125|250515|1|251367|2840:12,3470:4,249427:2,818:2|v248197;v256730;d256730:0
C|1252265|Acolyte's Chain Belt|45|85|105|125|250516|1|251368|2840:12,3470:4,249427:2,10940:2|v248197;v256730;d256730:0
C|1252266|Crusader's Chain Belt|45|85|105|125|250517|1|251369|2840:12,3470:4,249427:2,10938:2|v248197;v256730;d256730:0
C|1252267|Veteran's Silvered Chain Shirt|110|140|155|170|250518|1|251370|2841:20,3478:6,2842:5,249427:6,5498:8|v248197;v256730;d256730:0
C|1252268|Guard's Silvered Chain Shirt|110|140|155|170|250519|1|251371|2841:20,3478:6,2842:5,249427:6,1210:8|v248197;v256730;d256730:0
C|1252269|Protector's Silvered Chain Shirt|110|140|155|170|250520|1|251372|2841:20,3478:6,2842:5,249427:6,818:8|v248197;v256730;d256730:0
C|1252270|Acolyte's Silvered Chain Shirt|110|140|155|170|250521|1|251373|2841:20,3478:6,2842:5,249427:6,10940:8|v248197;v256730;d256730:0
C|1252271|Crusader's Silvered Chain Shirt|110|140|155|170|250522|1|251374|2841:20,3478:6,2842:5,249427:6,10938:8|v248197;v256730;d256730:0
C|1252272|Veteran's Silvered Chain Leggings|125|155|170|185|250523|1|251375|2841:20,3478:8,2842:6,249427:6,5498:8|v248197;v256730;d1663:0
C|1252273|Guard's Silvered Chain Leggings|125|155|170|185|250524|1|251376|2841:20,3478:8,2842:6,249427:6,1210:8|v248197;v256730;d4829:0;d1663:0
C|1252274|Protector's Silvered Chain Leggings|125|155|170|185|250525|1|251377|2841:20,3478:8,2842:6,249427:6,818:8|v248197;v256730;d1717:0
C|1252275|Acolyte's Silvered Chain Leggings|125|155|170|185|250526|1|251378|2841:20,3478:8,2842:6,249427:6,10940:8|v248197;v256730;d4829:0;d4422:0
C|1252276|Crusader's Silvered Chain Leggings|125|155|170|185|250527|1|251379|2841:20,3478:8,2842:6,249427:6,10938:8|v248197;v256730;d4420:0;d1666:0
C|1252277|Veteran's Silvered Chain Helm|95|125|140|155|250528|1|251380|2841:15,3478:6,2842:4,249427:4,5498:6|v248197;v256730;d4274:0;d1696:0
C|1252278|Guard's Silvered Chain Helm|95|125|140|155|250529|1|251381|2841:15,3478:6,2842:4,249427:4,1210:6|v248197;v256730;d256730:0
C|1252279|Protector's Silvered Chain Helm|95|125|140|155|250530|1|251382|2841:15,3478:6,2842:4,249427:4,818:6|v248197;v256730;d1696:0
C|1252280|Acolyte's Silvered Chain Helm|95|125|140|155|250531|1|251383|2841:15,3478:6,2842:4,249427:4,10940:6|v248197;v256730;d4831:0
C|1252281|Crusader's Silvered Chain Helm|95|125|140|155|250532|1|251384|2841:15,3478:6,2842:4,249427:4,10938:6|v248197;v256730;d256730:0
C|1252282|Hard Gold Cuirass|145|170|182|195|250533|1|251385|3577:12,3859:3,3486:2|d4101:0
C|1252283|Hard Gold Boots|150|175|187|200|250534|1|251386|3577:6,3859:2,3486:2,4234:2|d267065:0
C|1252284|Hard Gold Bracers|160|185|197|210|250535|1|251387|3577:6,3859:1,3486:2|d4711:0
C|1252285|Hard Gold Leggings|165|190|202|215|250536|1|251388|3577:10,3859:2,3486:2|d937:0
C|1252286|Hard Gold Coif|170|195|207|220|250537|1|251389|3577:10,3859:2,3486:2|d2906:0
C|1252287|Hard Gold Gauntlet|175|200|212|225|250538|1|251390|3577:8,3859:2,3486:2|v253139;v253140;q92818;r93:3000;d253139:0
C|1252288|Hard Gold Pauldrons|175|200|212|225|250539|1|251391|3577:8,3859:2,3486:2|d2252:0
C|1252289|Shining Mithril Breastplate|195|215|225|235|250540|1|251392|3860:8,6037:9,3486:2,7971:2|d11559:5.3
C|1252290|Shining Mithril Pauldrons|195|215|225|235|250541|1|251393|3860:6,6037:3,3486:2,4304:2|d2596:0
C|1252291|Shining Mithril Boots|200|220|230|240|250542|1|251394|3860:4,6037:3,3486:2,4304:4|d2894:2.6
C|1252292|Shining Mithril Helm|215|235|245|255|250543|1|251395|3860:8,6037:9,3486:2,7075:1|d1907:0.8
C|1252293|Shining Mithril Pants|220|240|250|260|250544|1|251396|3860:6,6037:9,3486:2,7075:1|d2653:0
C|1252294|Shining Mithril Gauntlet|220|240|250|260|250545|1|251397|3860:5,6037:6,3486:2,7909:2|d7855:0
C|1252295|Officer's Boots|200|205|205|205|250546|1|251398|3859:4,3486:4,1529:4|d7023:0
C|1252296|Sentinel's Boots|200|205|205|205|250547|1|251399|3859:4,3486:4,8831:4|i4
C|1252297|Warder's Boots|200|205|205|205|250548|1|251400|3859:4,3486:4,7971:4|i4
C|1252298|Prefect's Boots|200|205|205|205|250549|1|251401|3859:4,3486:4,13926:1|d7358:0
C|1252299|Justicar's Boots|200|205|205|205|250550|1|251402|3859:4,3486:4,7079:4|d4854:0
C|1252300|Officer's Gloves|250|255|255|255|250551|1|251403|12359:8,7966:4,1529:4|d12258:0;d9025:0
C|1252301|Sentinel's Gloves|250|255|255|255|250552|1|251404|12359:8,7966:4,8831:4|d9018:0
C|1252302|Warder's Gloves|250|255|255|255|250553|1|251405|12359:8,7966:4,7971:4|i5
C|1252303|Prefect's Gloves|250|255|255|255|250554|1|251406|12359:8,7966:4,13926:1|d5721:0
C|1252304|Justicar's Gloves|250|255|255|255|250555|1|251407|12359:8,7966:4,7079:4|i5
C|1252305|Officer's Belt|150|155|155|155|250556|1|251408|3575:6,3486:2,1529:2|t4250:150
C|1252306|Sentinel's Belt|150|155|155|155|250557|1|251409|3575:6,3486:2,8831:2|t4250:150
C|1252307|Warder's Belt|150|155|155|155|250558|1|251410|3575:6,3486:2,7971:2|t4250:150
C|1252308|Prefect's Belt|150|155|155|155|250559|1|251411|3575:6,3486:2,13926:1|t4250:150
C|1252309|Justicar's Belt|150|155|155|155|250560|1|251412|3575:6,3486:2,7079:2|t4250:150
C|1252310|Officer's Sabatons|240|260|270|280|250561|1|251413|12359:12,7966:3,249432:4,249410:4,1529:6,249427:4|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252311|Sentinel's Sabatons|240|260|270|280|250562|1|251414|12359:12,7966:3,249432:4,249410:4,8831:6,249427:4|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252312|Warder's Sabatons|240|260|270|280|250563|1|251415|12359:12,7966:3,249432:4,249410:4,7971:3,249427:4|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252313|Prefect's Sabatons|240|260|270|280|250564|1|251416|12359:12,7966:3,249432:4,249410:4,13926:1,249427:4|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252314|Justicar's Sabatons|240|260|270|280|250565|1|251417|12359:12,7966:3,249432:4,249410:4,7079:3,249427:4|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252315|Officer's Gauntlet|175|200|212|225|250566|1|251418|3859:10,3486:4,249432:4,249410:2,1529:4|v248197;v256730;d256730:0;r2586:3000;r2587:3000
C|1252316|Sentinel's Gauntlet|175|200|212|225|250567|1|251419|3859:10,3486:4,249432:4,249410:2,8831:4|v248197;v256730;d256730:0;r2586:3000;r2587:3000
C|1252317|Warder's Gauntlet|175|200|212|225|250568|1|251420|3859:10,3486:4,249432:4,249410:2,7971:2|v248197;v256730;d256730:0;r2586:3000;r2587:3000
C|1252318|Prefect's Gauntlet|175|200|212|225|250569|1|251421|3859:10,3486:4,249432:4,249410:2,13926:1|v248197;v256730;d256730:0;r2586:3000;r2587:3000
C|1252319|Justicar's Gauntlet|175|200|212|225|250570|1|251422|3859:10,3486:4,249432:4,249410:2,7079:2|v248197;v256730;d256730:0;r2586:3000;r2587:3000
C|1252320|Officer's Waistguard|250|270|280|290|250571|1|251423|12359:16,7966:4,249432:6,249410:6,1529:10|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252321|Sentinel's Waistguard|250|270|280|290|250572|1|251424|12359:16,7966:4,249432:6,249410:6,8831:10|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252322|Warder's Waistguard|250|270|280|290|250573|1|251425|12359:16,7966:4,249432:6,249410:6,7971:5|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252323|Prefect's Waistguard|250|270|280|290|250574|1|251426|12359:16,7966:4,249432:6,249410:6,13926:1|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252324|Justicar's Waistguard|250|270|280|290|250575|1|251427|12359:16,7966:4,249432:6,249410:6,7079:5|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252325|Officer's Pauldrons|210|230|240|250|250576|1|251428|3860:12,7966:2,249432:6,249410:4,1529:8,11139:1|v248197;v256730;d256730:0;r2586:3000;r2587:3000
C|1252326|Sentinel's Pauldrons|210|230|240|250|250577|1|251429|3860:12,7966:2,249432:6,249410:4,8831:8,11139:1|v248197;v256730;d256730:0;r2586:3000;r2587:3000
C|1252327|Warder's Pauldrons|210|230|240|250|250578|1|251430|3860:12,7966:2,249432:6,249410:4,7971:4,11139:1|v248197;v256730;d256730:0;r2586:3000;r2587:3000
C|1252328|Prefect's Pauldrons|210|230|240|250|250579|1|251431|3860:12,7966:2,249432:6,249410:4,13926:1,11139:1|v248197;v256730;d256730:0;r2586:3000;r2587:3000
C|1252329|Justicar's Pauldrons|210|230|240|250|250580|1|251432|3860:12,7966:2,249432:6,249410:4,7079:4,11139:1|v248197;v256730;d256730:0;r2586:3000;r2587:3000
C|1252330|Officer's Wristguards|225|250|262|275|250581|1|251433|12359:10,7966:2,249432:6,249410:4,1529:6,11139:1|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252331|Sentinel's Wristguards|225|250|262|275|250582|1|251434|12359:10,7966:2,249432:6,249410:4,8831:6,11139:1|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252332|Warder's Wristguards|225|250|262|275|250583|1|251435|12359:10,7966:2,249432:6,249410:4,7971:3,11139:1|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252333|Prefect's Wristguards|225|250|262|275|250584|1|251436|12359:10,7966:2,249432:6,249410:4,13926:1,11139:1|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252334|Justicar's Wristguards|225|250|262|275|250585|1|251437|12359:10,7966:2,249432:6,249410:4,7079:3,11139:1|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252335|Blessed Plate Pauldrons|240|260|270|280|250586|1|251438|12359:20,12361:1,8170:6|d6117:0
C|1252336|Blessed Plate Boots|240|260|270|280|250587|1|251439|12359:24,12361:1,8170:6|d8566:0
C|1252337|Blessed Plate Gauntlet|245|265|275|285|250588|1|251440|12359:20,12361:2|d7155:0
C|1252338|Imperial Plate Gauntlets|255|275|285|295|250589|1|251441|12359:24,7910:1|d6199:8.3
C|1252339|Blessed Plate Bracers|255|275|285|295|250590|1|251442|12359:16,12361:1|d7108:0
C|1252340|Blessed Plate Leggings|270|290|300|310|250591|1|251443|12359:40,12361:2|d7451:0
C|1252341|Blessed Plate Belt|270|290|300|310|250592|1|251444|12359:18,12361:1,7071:1,8170:6|d8600:0
C|1252342|Blessed Plate Helm|275|295|305|315|250593|1|251445|12359:30,12361:2|x
C|1252343|Blessed Plate Chest|280|300|310|320|250594|1|251446|12359:36,12361:2|x
C|1252344|Enriched Thorium Breastplate|300|320|330|340|250595|1|251447|251290:8,251291:16,7082:4,7078:4,249726:4|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252345|Enriched Thorium Leggings|300|320|330|340|250596|1|251448|251290:10,251291:12,7082:6,249726:3|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252346|Enriched Thorium Helm|300|320|330|340|250597|1|251449|251290:6,251291:10,7078:6,249726:3|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252347|Champion's Legplates|300|320|330|340|250598|1|251450|251290:12,251291:20,7082:10,13512:2|x
C|1252348|Stalwart Helm|300|320|330|340|250599|1|251451|251290:12,12359:80,7910:10,12800:4,7971:20|d9583:0
C|1252349|Martyr's Legplates|300|320|330|340|250600|1|251452|251290:12,251291:20,7078:10,13511:2|d11441:0
C|1252350|Breastplate of Salvation|300|320|330|340|250601|1|251453|251290:12,12359:80,12361:10,12800:4,12662:20|d247248:0
C|1252351|Brass Knuckles|80|110|125|140|250602|1|251454|2841:6,2880:4,3470:2,1210:2,2319:1|x
C|1252352|Bronze Dory|95|125|140|155|250603|1|251455|2841:8,2880:4,2319:1|d3727:0
C|1252353|Iron Fists|130|155|167|180|250604|1|251456|3575:6,3466:2,3486:1,2842:2,4234:2|d3771:0
C|1252354|Steel Spear|160|185|197|210|250605|1|251457|3859:10,3466:2,7069:1,3486:4,4234:1|d4151:5.6
C|1252355|Iron Morningstar|165|190|202|215|250606|1|251458|3575:14,3466:2,3486:2,3864:4,4234:2|v253139;v253140;q92818;r93:3000;d253139:0
C|1252356|Mithril Shortsword|180|200|210|220|250607|1|251459|3860:8,3466:2,3486:2,1705:4,4234:2|d4362:0
C|1252357|Mithril Warhammer|190|210|220|230|250608|1|251460|3860:12,3864:2,7966:1,4234:4|v259860;q96026
C|1252358|Mithril Claws|195|215|225|235|250609|1|251461|3860:8,1529:1,7966:1,4234:2|d2893:0
C|1252359|Mithril Claymore|195|215|225|235|250610|1|251462|3860:16,3577:6,7966:2,4234:4|d5249:0
C|1252360|Mithril Stiletto|210|230|240|250|250611|1|251463|3860:16,1210:6,3577:2,7966:1|d759:0
C|1252361|Charged Mithril Battleaxe|215|235|245|255|250612|1|251464|3860:20,7082:6,7966:4,4234:4|d5232:0
C|1252362|Thorium Greatmace|250|270|280|290|250613|1|251465|12359:18,251291:4,7076:4,249726:10,12644:2|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252363|Thorium Cestus|250|270|280|290|250614|1|251466|12359:12,251291:6,7082:4,249726:10,12644:1|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1252364|Thorium Poleaxe|260|280|292|305|250615|1|251467|12359:20,251291:6,249726:10,12803:4,8170:4|d8893:0
C|1252365|Bold Dirk|270|290|300|310|250616|1|251468|12359:30,7082:4,249726:10,8170:4|v266901;q92189
C|1252366|Stormcarver|300|320|330|340|250617|1|251469|251290:20,249726:10,12644:2|v11557;d11557:0;r576:21000
C|1252367|Bagh Nakh|300|320|330|340|250618|1|251470|251290:10,251291:10,249726:10,7910:4,12361:4|v11557;d11557:0;r576:21000
C|1252368|Legionite Glaive|300|320|330|340|250619|1|251471|251290:15,251291:6,249726:10,248820:4,248822:1|v248197;v256730;d256730:0;r2586:9000;r2587:9000
C|1263041|Anvil|140|140|140|140|279988|1|273086|2841:5,3478:2,2319:2|d1763:0
C|1263073|Master Forge|300|300|300|300|279955|1|273113|273127:1,12359:5,8170:2|d8983:0
C|1277780|Dark Iron Brazier|300|315|315|315|266145|1|266133|266139:1,12360:12,11371:8|x
C|1292945|Justice Leggings|300|320|325|330|273908|1|273976|274030:5,12360:4,251291:18,18567:1|v264797
C|1292946|Justice Gauntlets|300|320|325|330|273909|1|273977|274030:3,12360:2,251291:12,18567:1|v264797
C|1292947|Justice Spaulders|300|320|325|330|273910|1|273978|274030:3,12360:2,251291:12,18567:1|v264797
C|1292948|Justice Greaves|300|320|325|330|273911|1|273979|274030:3,12360:2,251291:12,18567:1|v264797
C|1292949|Justice Legplates|300|320|325|330|273912|1|273980|274030:5,12360:4,251291:18,18567:1|v264797
C|1292950|Justice Gloves|300|320|325|330|273913|1|273981|274030:3,12360:2,251291:12,18567:1|v264797
C|1292951|Justice Epaulets|300|320|325|330|273914|1|273982|274030:3,12360:2,251291:12,18567:1|v264797
C|1292952|Justice Treads|300|320|325|330|273915|1|273983|274030:3,12360:2,251291:12,18567:1|v264797
C|1292953|Justice Legguards|300|320|325|330|273916|1|273984|274030:5,12360:4,251291:18,18567:1|v264797
C|1292954|Justice Handguards|300|320|325|330|273917|1|273985|274030:3,12360:2,251291:12,18567:1|v264797
C|1292955|Justice Pauldrons|300|320|325|330|273918|1|273986|274030:3,12360:2,251291:12,18567:1|v264797
C|1292956|Justice Sabatons|300|320|325|330|273919|1|273987|274030:3,12360:2,251291:12,18567:1|v264797
C|1292981|Legplates of Glory|300|320|325|330|273944|1|274012|274030:5,12360:4,251291:18,18567:1|v264797
C|1292982|Gauntlets of Glory|300|320|325|330|273945|1|274013|274030:3,12360:2,251291:12,18567:1|v264797
C|1292983|Shoulders of Glory|300|320|325|330|273946|1|274014|274030:3,12360:2,251291:12,18567:1|v264797
C|1292984|Greaves of Glory|300|320|325|330|273947|1|274015|274030:3,12360:2,251291:12,18567:1|v264797
C|1292985|Legguards of Glory|300|320|325|330|273948|1|274016|274030:5,12360:4,251291:18,18567:1|v264797
C|1292986|Handguards of Glory|300|320|325|330|273949|1|274017|274030:3,12360:2,251291:12,18567:1|v264797
C|1292987|Pauldrons of Glory|300|320|325|330|273950|1|274018|274030:3,12360:2,251291:12,18567:1|v264797
C|1292988|Sabatons of Glory|300|320|325|330|273951|1|274019|274030:3,12360:2,251291:12,18567:1|v264797
C|1297138|Goregasher Grips|285|290|292|295|275622|1|275598|12359:7,12655:5,7078:3,18567:1|r609:3000;v15176
C|1297139|Goregasher Support|290|295|297|300|275623|1|275599|12359:11,12655:5,7078:3,18567:1|r609:9000;v15176
C|1297140|Goregasher Stompers|295|295|297|300|275624|1|275600|12359:9,12655:5,7078:3,18567:1|r609:9000;v15176
C|1297141|Clutchlord's Grips|285|290|292|295|275625|1|275601|12359:7,12655:5,7076:3,18567:1|r609:3000;v15176
C|1297142|Clutchlord's Support|290|295|297|300|275626|1|275602|12359:11,12655:5,7076:3,18567:1|r609:9000;v15176
C|1297143|Clutchlord's Stompers|295|295|297|300|275627|1|275603|12359:9,12655:5,7076:3,18567:1|r609:9000;v15176
C|1301421|Cloudy Skyforged Chainmail|60|65|67|70|276992|1|276928|2840:8,2880:1|r2758:9000;v254151
C|1301422|Cloudy Skyforged Wristguards|50|55|57|60|276993|1|276929|2840:5|r2758:3000;v254151
C|1301423|Cloudy Skyforged Gauntlets|55|60|62|65|276994|1|276930|2840:7|r2758:3000;v254151
C|1301424|Cloudy Skyforged Chain|50|55|57|60|276995|1|276931|2840:6|r2758:3000;v254151
C|1301425|Cloudy Skyforged Legguards|60|65|67|70|276996|1|276932|2840:8,2880:1|r2758:9000;v254151
C|1301426|Cloudy Skyforged Greaves|55|60|62|65|276997|1|276933|2840:7|r2758:3000;v254151
C|1301445|Azure Skyforged Chainmail|60|65|67|70|277016|1|276952|2840:8,2880:1|r2758:9000;v254151
C|1301446|Azure Skyforged Wristguards|50|55|57|60|277017|1|276953|2840:5|r2758:3000;v254151
C|1301447|Azure Skyforged Gauntlets|55|60|62|65|277018|1|276954|2840:7|r2758:3000;v254151
C|1301448|Azure Skyforged Chain|50|55|57|60|277019|1|276955|2840:6|r2758:3000;v254151
C|1301449|Azure Skyforged Legguards|60|65|67|70|277020|1|276956|2840:8,2880:1|r2758:9000;v254151
C|1301450|Azure Skyforged Greaves|55|60|62|65|277021|1|276957|2840:7|r2758:3000;v254151
C|1301526|Cloudy Skyforged Helm|175|185|187|190|277040|1|276976|3575:18,3486:5,5498:1|r2787:3000;v264078
C|1301527|Cloudy Skyforged Pauldrons|175|185|187|190|277041|1|276977|3575:14,3486:3,5498:1|r2787:3000;v264078
C|1301534|Azure Skyforged Helm|175|185|187|190|277048|1|276984|3575:18,3486:5,7909:1|r2740:3000;v32287;d32287:0
C|1301535|Azure Skyforged Pauldrons|175|185|187|190|277049|1|276985|3575:14,3486:3,7909:1|r2740:3000;v32287;d32287:0
C|1302598|Rough Copper Chain Boots|50|60|65|70|277672|1|277673|2840:9|q95217;q96874
C|1306533|Ironwood Blade|300|310|317|325|279259|1|279308|274030:2,251290:1,251291:14|x
C|1306534|Forest Defender's Axe|300|310|317|325|279260|1|279309|274030:4,251290:1,251291:20|x
C|1306535|Greenhammer|300|310|317|325|279261|1|279310|274030:2,251290:1,251291:16|x
C|1306536|Evergreen Shield|300|310|317|325|279262|1|279311|274030:2,251290:1,251291:10|x
C|1306537|Depleted Thorium Sabatons|300|310|317|325|279263|1|279312|274030:2,251290:1,251291:12|x
C|1306538|Heavy Thorium Gauntlets|300|310|317|325|279264|1|279313|274030:2,251290:1,251291:14|x
C|1306539|Azerothium Legplates|300|310|317|325|279265|1|279314|274030:3,251290:1,251291:18|x
C|1317962|Cracked Blacksmith Hammer|110|115|117|120|285279|1|285289|2841:18,2842:2,818:1|v248197;v256730;d256730:0
C|1317963|Mithril Blacksmith Hammer|195|200|202|205|285280|1|285290|3860:10,3577:2,7910:1|v248197;v256730;d256730:0
C|1317964|Arcanite Blacksmith Hammer|270|275|277|280|285281|1|285291|11371:4,12360:1,12361:1|v248197;v256730;d256730:0
S|1|16|2660|15
S|16|31|2660|20
S|31|41|3320|10
S|41|50|3320|10
S|50|63|3326|16
S|63|75|3326|23
S|75|85|2661|14
S|85|100|2668|15
S|100|109|3337|11
S|109|118|3337|20
S|118|130|2668|14
S|130|140|9985|10
S|140|150|3501|10
S|150|163|3501|13
S|163|175|3501|15
S|175|184|9918|20
S|184|194|7223|12
S|194|204|9928|11
S|204|215|9935|12
S|215|225|9959|10
S|225|235|16640|17
S|235|245|9968|21
S|245|255|16644|11
S|255|265|16644|21
S|265|275|16649|14
S|275|290|16657|15
S|290|300|16730|10
]==]
local N = NR.profNotes or { pack = ",", way = "", bound = "," }
NR.profNotes = N
N.way = N.way .. "\nI|22682|xLies on the ground/Inside Naxxramas"
N.bound = N.bound .. "8029,11614,11615,12696,12706,12707,12714,12718,12719,18264,22219,22221,22703,22704,22705,215384,251335,251336,251337,251338,251339,251340,251341,251342,251343,251344,251345,251346,251347,251348,251349,251350,251351,251352,251353,251354,251355,251356,251357,251358,251359,251360,251361,251362,251363,251364,251365,251366,251367,251368,251369,251370,251371,251372,251373,251374,251375,251376,251377,251378,251379,251380,251381,251382,251383,251384,251385,251386,251387,251388,251389,251390,251391,251392,251393,251394,251395,251396,251397,251398,251399,251400,251401,251402,251403,251404,251405,251406,251407,251413,251414,251415,251416,251417,251418,251419,251420,251421,251422,251423,251424,251425,251426,251427,251428,251429,251430,251431,251432,251433,251434,251435,251436,251437,251438,251439,251440,251441,251442,251443,251444,251445,251446,251447,251448,251449,251450,251451,251452,251453,251454,251455,251456,251457,251458,251459,251461,251462,251463,251464,251465,251466,251467,251469,251470,251471,266133,276984,276985,279308,279309,279310,279311,279312,279313,279314,285289,285290,285291,"
