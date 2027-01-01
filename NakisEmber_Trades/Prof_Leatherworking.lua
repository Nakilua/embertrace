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
NR.profData[165] = [==[
R|1,75,Apprentice,0;50,150,Journeyman,10;125,225,Expert,20;200,300,Artisan,35
V|2320:10,2321:100,2324:25,2325:1000,2605:100,4289:50,4291:500,4340:350,4470:38,6260:50,8343:2000,14341:5000
W|783=2;1206=7;1210=5;1529=9;2312=6.5;2313=4;2454=4;2455=4;2457=4;2458=4;2459=4;2997=4;3182=4;3383=4;3385=4;3389=4;3390=4;3391=4;3824=4;3827=4;3864=10;4096=4;4231=2.1;4232=2.2;4233=2.4;4234=1.3;4235=2.5;4236=3;4243=12;4246=6.3;4265=4;4304=1.6;4305=4;4337=4;4338=1.7;4461=4;5082=4;5116=4;5373=4;5498=5;5500=10;5633=4;5637=4;5784=4;5785=4;6261=4;6470=4;6471=4;6662=4;7067=4;7069=4;7070=4;7071=4;7075=4;7076=14;7077=8;7078=14;7079=4;7080=14;7082=14;7286=4;7287=4;7392=4;7428=4;7971=14;8146=4;8150=4;8151=4;8152=4;8153=12;8154=4;8165=4;8167=4;8168=4;8169=3;8170=2;8171=4;8172=4;8173=4;8368=4;8949=4;8951=4;9206=4;11083=1.2;11137=1.4;11176=1.7;11754=12;12361=12;12364=12;12607=40;12753=12;12799=12;12800=12;12803=14;12804=4;12809=12;12810=4;13423=4;13444=4;14044=12;14047=2;14048=4;14227=4;14256=4;14342=40;15407=4;15408=4;15409=4;15410=40;15412=4;15414=4;15415=4;15416=4;15417=4;15419=4;15420=4;15422=4;15423=4;15564=4;17010=40;17011=40;17012=4;18240=12;18512=4;19726=12;19767=4;19768=4;20381=12;20498=4;20500=4;20501=4;22682=40;213370=12;248824=4;248825=4;249409=12;249410=12;249427=12;249428=12;249429=12;266142=90;273130=12;274030=90
I|783=Light Hide
I|1206=Moss Agate
I|1210=Shadowgem
I|1529=Jade
I|2309=Embossed Leather Boots
I|2310=Embossed Leather Cloak
I|2312=Fine Leather Gloves
I|2313=Medium Armor Kit
I|2318=Light Leather
I|2319=Medium Leather
I|2320=Coarse Thread
I|2321=Fine Thread
I|2324=Bleach
I|2325=Black Dye
I|2454=Elixir of Minor Strength
I|2455=Minor Mana Potion
I|2457=Elixir of Minor Agility
I|2458=Elixir of Minor Fortitude
I|2459=Swiftness Potion
I|2605=Green Dye
I|2934=Ruined Leather Scraps
I|2997=Bolt of Woolen Cloth
I|3182=Spider's Silk
I|3356=Kingsblood
I|3383=Elixir of Wisdom
I|3385=Lesser Mana Potion
I|3389=Elixir of Lesser Defense
I|3390=Elixir of Lesser Agility
I|3391=Elixir of Ogre Strength
I|3824=Shadow Oil
I|3827=Mana Potion
I|3864=Citrine
I|4096=Coarse Gorilla Hair
I|4231=Cured Light Hide
I|4232=Medium Hide
I|4233=Cured Medium Hide
I|4234=Heavy Leather
I|4235=Heavy Hide
I|4236=Cured Heavy Hide
I|4239=Embossed Leather Gloves
I|4243=Fine Leather Tunic
I|4246=Fine Leather Belt
I|4265=Heavy Armor Kit
I|4289=Salt
I|4291=Silken Thread
I|4304=Thick Leather
I|4305=Bolt of Silk Cloth
I|4337=Thick Spider's Silk
I|4338=Mageweave Cloth
I|4340=Gray Dye
I|4461=Raptor Hide
I|4470=Simple Wood
I|5082=Thin Kodo Leather
I|5116=Long Tail Feather
I|5373=Lucky Charm
I|5498=Small Lustrous Pearl
I|5500=Iridescent Pearl
I|5633=Great Rage Potion
I|5637=Large Fang
I|5739=Barbaric Harness
I|5784=Slimy Murloc Scale
I|5785=Thick Murloc Scale
I|6260=Blue Dye
I|6261=Orange Dye
I|6470=Deviate Scale
I|6471=Perfect Deviate Scale
I|6662=Elixir of Giant Growth
I|7067=Elemental Earth
I|7069=Elemental Air
I|7070=Elemental Water
I|7071=Iron Buckle
I|7075=Core of Earth
I|7076=Essence of Earth
I|7077=Heart of Fire
I|7078=Essence of Fire
I|7079=Globe of Water
I|7080=Essence of Water
I|7082=Essence of Air
I|7286=Black Whelp Scale
I|7287=Red Whelp Scale
I|7392=Green Whelp Scale
I|7428=Shadowcat Hide
I|7971=Black Pearl
I|8146=Wicked Claw
I|8150=Deeprock Salt
I|8151=Flask of Mojo
I|8152=Flask of Big Mojo
I|8153=Wildvine
I|8154=Scorpid Scale
I|8165=Worn Dragonscale
I|8167=Turtle Scale
I|8168=Jet Black Feather
I|8169=Thick Hide
I|8170=Rugged Leather
I|8171=Rugged Hide
I|8172=Cured Thick Hide
I|8173=Thick Armor Kit
I|8175=Nightscape Tunic
I|8176=Nightscape Headband
I|8187=Turtle Scale Gloves
I|8189=Turtle Scale Breastplate
I|8191=Turtle Scale Helm
I|8193=Nightscape Pants
I|8197=Nightscape Boots
I|8198=Turtle Scale Bracers
I|8343=Heavy Silken Thread
I|8368=Thick Wolfhide
I|8949=Elixir of Agility
I|8951=Elixir of Defense
I|9206=Elixir of Greater Strength
I|10940=Strange Dust
I|11083=Soul Dust
I|11137=Vision Dust
I|11176=Dream Dust
I|11754=Black Diamond
I|12361=Blue Sapphire
I|12364=Huge Emerald
I|12607=Brilliant Chromatic Scale
I|12753=Skin of Shadow
I|12799=Large Opal
I|12800=Azerothian Diamond
I|12803=Living Essence
I|12804=Powerful Mojo
I|12809=Guardian Stone
I|12810=Enchanted Leather
I|13423=Stonescale Oil
I|13444=Major Mana Potion
I|14044=Cindercloth Cloak
I|14047=Runecloth
I|14048=Bolt of Runecloth
I|14227=Ironweb Spider Silk
I|14256=Felcloth
I|14341=Rune Thread
I|14342=Mooncloth
I|15407=Cured Rugged Hide
I|15408=Heavy Scorpid Scale
I|15409=Refined Deeprock Salt
I|15410=Scale of Onyxia
I|15412=Green Dragonscale
I|15414=Red Dragonscale
I|15415=Blue Dragonscale
I|15416=Black Dragonscale
I|15417=Devilsaur Leather
I|15419=Warbear Leather
I|15420=Ironfeather
I|15422=Frostsaber Leather
I|15423=Chimera Leather
I|15564=Rugged Armor Kit
I|17010=Fiery Core
I|17011=Lava Core
I|17012=Core Leather
I|18240=Ogre Tannin
I|18512=Larval Acid
I|19726=Bloodvine
I|19767=Primal Bat Leather
I|19768=Primal Tiger Leather
I|20381=Dreamscale
I|20498=Silithid Chitin
I|20500=Light Silithid Carapace
I|20501=Heavy Silithid Carapace
I|22682=Frozen Rune
I|213370=Irradiated Leather Scraps
I|248824=Fel Hide
I|248825=Fel Leather
I|249409=Cerulean Dye
I|249410=Sulfuric Acid
I|249427=Pristine Leather
I|249428=Pristine Hide
I|249429=Pristine Scale
I|266142=Smoldering Hide of the Beast
I|273130=Undeath Engine
I|274030=Malleable Essence of Nature
Q|769|Kodo Hide Bag|3050|10|H|4
Q|1487|Deviate Eradication|5768|21|B|15
Q|1582|Moonglow Vest|6034|18|A|8
Q|2848|Wild Leather Shoulders|7852|45|A|30|2847=Wild Leather Armor
Q|2849|Wild Leather Vest|7852|45|A|30|2847=Wild Leather Armor
Q|2850|Wild Leather Helmet|7852|45|A|30|2847=Wild Leather Armor
Q|2851|Wild Leather Boots|7852|45|A|30|2848=Wild Leather Shoulders
Q|2852|Wild Leather Leggings|7852|45|A|30|2848=Wild Leather Shoulders
Q|2853|Master of the Wild Leather|7852|45|A|30|2851=Wild Leather Boots
Q|2855|Wild Leather Shoulders|7854|45|H|30|2854=Wild Leather Armor
Q|2856|Wild Leather Vest|7854|45|H|30|2854=Wild Leather Armor
Q|2857|Wild Leather Helmet|7854|45|H|30|2854=Wild Leather Armor
Q|2858|Wild Leather Boots|7854|45|H|30|2855=Wild Leather Shoulders
Q|2859|Wild Leather Leggings|7854|45|H|30|2855=Wild Leather Shoulders
Q|2860|Master of the Wild Leather|7854|45|H|30|2858=Wild Leather Boots
Q|5518|The Gordok Ogre Suit|14338|60|B|56
Q|6984|A Smokywood Pastures' Thank You!|13418|60|H|feast
Q|7045|A Smokywood Pastures' Thank You!|13433|60|A|feast
Q|7493|The Journey Has Just Begun|14392|60|H|60|7491=For All To See
Q|7497|The Journey Has Just Begun|14394|60|A|60|7496=Celebrating Good Times
Q|8769|A Ticking Present|o180748|40|B|feast
Q|90854|Leather for Inclement Weather|244511|57|H|54|92449=Blight No More
Q|92817|Leather Technique|253166|35|B|30|1370=Stealing Supplies
Q|96031|Camping 101: Leatherworking|265813|6|A|4|95998=The Great Outdoors
Q|96875|Beasts of Thunder Ridge|5811|10|H|6
Q|97906|Camping 101: Leatherworking|265809|6|H|4|95998=The Great Outdoors
Q|97922|Camping 101: Leatherworking|263399|6|A|4|95998=The Great Outdoors
Q|97934|Camping 101: Leatherworking|265810|6|H|4|95998=The Great Outdoors
Q|97946|Camping 101: Leatherworking|265811|6|A|4|95998=The Great Outdoors
Q|97958|Camping 101: Leatherworking|265812|6|H|4|95998=The Great Outdoors
Q|97969|Camping 101: Leatherworking|263664|6|B|4|95998=The Great Outdoors
D|2|Shadowfang Keep/Wailing Caverns/Blackfathom Deeps/The Deadmines/The Stockade
D|3|Razorfen Kraul/Gnomeregan/Scarlet Monastery/The Stockade/Blackfathom Deeps
D|4|Uldaman/Zul'Farrak/Razorfen Downs/Scarlet Monastery
D|5|Blackrock Depths/Maraudon/Zul'Farrak/Sunken Temple/Uldaman
F|59|Thorium Brotherhood|
F|92|Gelkis Clan Centaur|
F|270|Zandalar Tribe|
F|529|Argent Dawn|
F|576|Timbermaw Hold|
F|609|Cenarion Circle|
F|2586|Azeroth Commerce Authority|A
F|2587|Durotar Supply and Logistics|H
F|2740|Kirin Tor|
F|2758|Nightclaw Druids|
F|2787|Earthen Ring|
O|179501|Knot Thimblejack's Cache|B|1444|62.6|24.9|Dire Maul|
O|180748|Ticking Present|B|1454|52.0|69.5|Orgrimmar or Ironforge|
T|0|a tanning rack||x|3778,10619,10621,10630,10632,10647,10650,19047,19050,22711,23399,1255000,1255001,1255002,1255003,1255004,1255005,1255006,1255007,1255008,1255009,1255010,1255011,1255060,1255061,1255062,1255063,1255064,1255065,1255066,1255067,1255068,1255069,1255070,1255071,1255075,1255076,1255077,1255078,1255079,1255080,1255081,1255082,1255083,1255084,1255085,1255086,1255087
T|0|a sewing machine||x|19054,19093,19094,19095,19097,19106,19107,22921,22922,22923,22926,22927,22928,23629,23704,23706,23707,24654,24703,24846,24847,24848,24849,24850,24851,26279,1254967,1254968,1254969,1254970,1255012,1255013,1255014,1255015,1255016,1255017,1292920,1292921,1292923,1292924,1292925,1292926,1292927,1292928,1292929,1292930,1292931,1292932,1292933,1292934,1292935,1292936,1292937,1292938,1292939,1292940,1292965,1292966,1292967,1292968,1292969,1292970,1292971,1292972,1292973,1292974,1292975,1292976,1297126,1297127,1297128,1297129,1297130,1297131,1297132,1297133,1297134,1297135,1297136,1297137,1299914,1299915,1299916,1299917,1306526,1306527,1306528,1306529,1306530,1306531,1306532
M|1582|4239:1,2309:5,2310:5
M|2848|8173:6,8153:1
M|2849|8189:2,8187:2,8153:1
M|2850|8175:2,8176:2,8153:1
M|2851|8193:2,8197:2,8153:2
M|2852|8191:2,8198:2,8153:2
M|2855|8173:6,8153:1
M|2856|8189:2,8187:2,8153:1
M|2857|8175:2,8176:2,8153:1
M|2858|8193:2,8197:2,8153:2
M|2859|8191:2,8198:2,8153:2
M|5518|14048:4,8170:8,14341:2,18240:1
M|92817|5739:1
M|96875|4231:2
N|113|Stonetusk Boar|B|1429|39.7|88.5||The Maclure Vineyards|
N|423|Redridge Mongrel|B|1433|25.4|81.2||Lakeridge Highway|
N|441|Black Dragon Whelp|B|1433|29.4|73.1||Lakeridge Highway|
N|639|Edwin VanCleef|B|1436|42.5|71.7|Deadmines||
N|646|Mr. Smite|B|1436|42.5|71.7|Deadmines||
N|647|Captain Greenskin|B|1436|42.5|71.7|Deadmines||
N|657|Defias Pirate|B|1436|42.5|71.7|Deadmines||
N|682|Stranglethorn Tiger|B|1434|46.6|16.1||north of Venture Co. Base Camp|
N|777|Amy Davenport|A|1433|24.0|47.6||Lakeshire|
N|843|Gina MacGregor|A|1436|57.6|54.0||Sentinel Hill|
N|938|Kurzen Commando|B|1434|45.7|8.1||Kurzen's Compound|
N|950|Swamp Talker|B|1419|72.2|18.0||east of Nethergarde Keep|
N|1007|Mosshide Gnoll|B|1437|62.3|72.0||south of Mosshide Fen|
N|1160|Captain Halyndor|B|1437|15.4|23.6||The Lost Fleet|
N|1561|Bloodsail Raider|B|1434|32.5|73.2||Wild Shore|
N|1663|Dextren Ward|B|1453|52.4|70.0|Stormwind Stockades||
N|1666|Kam Deepfury|B|1453|52.4|70.0|Stormwind Stockades||
N|1716|Bazil Thredd|B|1453|52.4|70.0|Stormwind Stockades||
N|1732|Defias Squallshaper|B|1436|42.5|71.7|The Deadmines||
N|1763|Gilnid|B|1436|42.5|71.7|Deadmines||
N|1784|Skeletal Sorcerer|B|1422|37.4|56.3||Felstone Field|
N|1809|Carrion Vulture|B|1422|29.9|54.7||The Bulwark|
N|1813|Decaying Horror|B|1422|61.6|36.2||west of The Weeping Cave|
N|1831|Scarlet Hunter|B|1422|40.4|52.6||Felstone Field|
N|1841|Scarlet Executioner|B|1422|44.2|18.6||Hearthglen|
N|2053|Haggard Refugee|A|1421|46.3|86.5||The Greymane Wall|
N|2250|Mountain Yeti|B|1416|37.0|70.5||Growless Cave|
N|2381|Micha Yance|A|1424|49.0|55.1||Southshore|
N|2393|Christoph Jeffcoat|H|1424|62.3|19.2||Tarren Mill|
N|2643|Vilebranch Berserker|B|1425|66.5|72.9||Jintha'Alor|
N|2644|Vilebranch Hideskinner|B|1425|65.4|75.6||Jintha'Alor|
N|2679|Wenna Silkbeard|A|1437|25.7|25.9||Sundown Marsh|
N|2697|Clyde Ranthal|A|1433|83.9|70.9||east of Render's Valley|
N|2698|George Candarte|H|1424|92.0|38.6||Thoradin's Wall|
N|2699|Rikqiz|B|1434|28.4|76.0||Booty Bay|
N|2748|Archaedas|B|1418|44.6|12.1|Uldaman||
N|2810|Hammon Karwn|A|1417|46.4|47.4||Refuge Pointe|
N|2816|Androd Fadran|A|1417|45.0|46.9||Refuge Pointe|
N|2819|Tunkk|H|1417|74.8|34.6||Hammerfall|
N|2821|Keena|H|1417|74.0|32.7||Hammerfall|
N|2846|Blixrez Goodstitch|B|1434|28.2|77.5||Booty Bay|
N|3005|Mahu|H|1456|43.7|44.8|||
N|3050|Veren Tallstrider|H|1456|44.1|44.5|||
N|3117|Dustwind Savage|B|1411|54.0|25.3||Drygulch Ravine|
N|3129|Kul Tiras Marine|A|1411|59.5|56.3||Tiragarde Keep|
N|3244|Greater Plainstrider|B|1413|51.9|22.4||west of Gold Road|
N|3269|Razormane Geomancer|B|1413|59.1|24.2||Thorn Hill|
N|3366|Tamar|H|1454|63.0|45.4||The Drag|
N|3385|Theramore Marine|A|1413|62.2|56.3||Northwatch Hold|
N|3537|Zixil|B|1424|55.6|34.8||southeast of Darrow Hill|Walks between Tarren Mill and Southshore
N|3556|Andrew Hilbert|H|1421|43.2|40.8||The Sepulcher|
N|3670|Lord Pythas|B|1413|46.0|36.5|Wailing Caverns||
N|3783|Shadethicket Raincaller|B|1440|31.5|68.4||The Ruins of Stardust|
N|3864|Fel Steed|B|1421|44.8|67.8|Shadowfang Keep||
N|3886|Razorclaw the Butcher|B|1421|44.8|67.8|Shadowfang Keep||
N|3887|Baron Silverlaine|B|1421|44.8|67.8|Shadowfang Keep||
N|3958|Lardan|A|1440|34.8|49.8||Astranaar|
N|3975|Herod|B|1420|82.6|33.8|Scarlet Monastery||
N|3976|Scarlet Commander Mograine|B|1420|82.6|33.8|Scarlet Monastery||
N|3977|High Inquisitor Whitemane|B|1420|82.6|33.8|Scarlet Monastery - Cathedral||
N|4186|Mavralyn|A|1439|37.0|41.2||Auberdine|
N|4225|Saenorion|A|1457|63.6|22.6||Craftsmen's Terrace|
N|4420|Overlord Ramtusk|B|1413|42.9|90.2|Razorfen Kraul||
N|4424|Aggem Thorncurse|B|1413|42.9|90.2|Razorfen Kraul||
N|4436|Razorfen Quilguard|B|1413|42.9|90.2|Razorfen Kraul||
N|4518|Death's Head Sage|B|1413|42.9|90.2|Razorfen Kraul||
N|4542|High Inquisitor Fairbanks|B|1420|82.6|33.8|Scarlet Monastery - Cathedral||
N|4543|Bloodmage Thalnos|B|1420|82.6|33.8|Scarlet Monastery - Graveyard||
N|4589|Joseph Moore|H|1458|70.5|58.8||Rogues' Quarter|
N|4829|Aku'mai|B||||Blackfathom Deeps||
N|4831|Lady Sarevess|B|1440|14.5|14.2|Blackfathom Deeps||
N|4832|Twilight Lord Kelris|B|1440|14.5|14.2|Blackfathom Deeps||
N|4877|Jandia|H|1441|46.2|51.5||Freewind Post|
N|4887|Ghamoo-ra|B|1440|14.5|14.2|Blackfathom Deeps||
N|4897|Helenia Olden|A|1445|66.4|51.5||Theramore Isle|
N|5128|Bombus Finespindle|A|1455|39.6|34.2||The Great Forge|
N|5226|Murk Worm|B|1435|69.9|53.5|Sunken Temple||
N|5259|Atal'ai Witch Doctor|B|1435|69.9|53.5|Sunken Temple||
N|5262|Groddoc Thunderer|B|1444|43.2|23.1||The Twin Colossals|
N|5296|Rage Scar Yeti|B|1444|54.5|32.5||east of Rage Scar Hold|
N|5471|Dunemaul Ogre|B|1446|46.4|66.2||Eastmoon Ruins|
N|5565|Jillian Tanner|A|1453|71.7|62.7||Old Town|
N|5615|Wastewander Rogue|B|1446|64.2|39.3||Waterspring Field|
N|5616|Wastewander Thief|B|1446|63.8|29.7||Waterspring Field|
N|5617|Wastewander Shadow Mage|B|1446|64.2|39.3||Waterspring Field|
N|5618|Wastewander Bandit|B|1446|63.8|29.7||Waterspring Field|
N|5623|Wastewander Assassin|B|1446|64.2|39.3||Waterspring Field|
N|5649|Sandfury Blood Drinker|B|1446|38.7|20.1|Zul'Farrak||
N|5709|Shade of Eranikus|B|1435|69.9|53.5|Sunken Temple||
N|5761|Deviate Shambler|B|1413|46.0|36.5|Wailing Caverns||
N|5768|Ebru|B|1413|45.9|35.6||north of Lushwater Oasis|
N|5783|Kalldan Felmoon|B|1413|45.9|35.6||north of Lushwater Oasis|
N|5811|Kamari|H|1454|63.1|45.0||The Drag|
N|5846|Dark Iron Taskmaster|B|1427|44.4|31.0||east of Thorium Point|
N|5912|Deviate Faerie Dragon|B|1413|46.0|36.5|Wailing Caverns||
N|5981|Portal Seeker|B|1419|45.2|35.2||south of Rise of the Defiler|
N|6004|Shadowsworn Cultist|B|1419|66.0|31.7||Serpent's Coil|
N|6005|Shadowsworn Thug|B|1419|66.0|31.7||Serpent's Coil|
N|6006|Shadowsworn Adept|B|1419|66.0|31.7||Serpent's Coil|
N|6034|Lotherias|A|1438|30.6|51.6||Craftsmen's Terrace|
N|6116|Highborne Apparition|B|1447|17.2|68.7||northeast of Shadowsong Shrine|
N|6138|Arkkoran Oracle|B|1447|77.2|42.6||Temple of Arkkoran|
N|6144|Son of Arkkoroc|B|1447|59.5|64.7||Bay of Storms|
N|6146|Cliff Breaker|B|1447|74.4|18.5||Bitter Reaches|
N|6195|Spitelash Siren|B|1447|42.9|48.1||The Shattered Strand|
N|6198|Blood Elf Surveyor|B|1447|56.7|28.1||Thalassian Base Camp|
N|6199|Blood Elf Reclaimer|B|1447|56.7|28.1||Thalassian Base Camp|
N|6201|Legashi Rogue|B|1447|57.0|21.0||Legashi Encampment|
N|6505|Ravasaur|B|1449|60.6|78.1||west of The Marshlands|
N|6520|Scorching Elemental|B|1449|50.9|47.1||Fire Plume Ridge|
N|6527|Tar Creeper|B|1449|46.6|33.4||Lakkari Tar Pits|
N|6557|Primal Ooze|B|1449|57.2|66.2||west of The Marshlands|
N|6559|Glutinous Ooze|B|1449|38.9|38.6||northwest of Fire Plume Ridge|
N|6731|Harlown Darkweave|A|1440|18.2|60.0||The Shrine of Aessina|
N|6907|Eric "The Swift"|A||||Uldaman||
N|7025|Blackrock Soldier|B|1428|42.4|54.7||west of The Pillar of Ash|
N|7027|Blackrock Slayer|B|1428|42.4|35.7||Blackrock Stronghold|
N|7029|Blackrock Battlemaster|B|1428|40.0|33.8||Blackrock Stronghold|
N|7035|Firegut Brute|B|1428|81.4|44.1||Dreadmaul Rock|
N|7107|Jadefire Trickster|B|1448|42.4|17.1||Jadefire Run|
N|7112|Jaedenar Cultist|B|1448|35.3|61.4||Jaedenar|
N|7115|Jaedenar Adept|B|1448|35.3|61.4||Jaedenar|
N|7153|Deadwood Warrior|B|1448|48.4|91.4||Deadwood Village|
N|7158|Deadwood Shaman|B|1448|62.3|9.2||Felpaw Village|
N|7273|Gahz'rilla|B|1446|38.7|20.1|Zul'Farrak||
N|7329|Withered Quilguard|B|1413|49.0|93.9|Razorfen Downs||
N|7357|Mordresh Fire Eye|B|1413|49.0|93.9|Razorfen Downs||
N|7376|Sky Shadow|B|1430|37.9|41.3||Deadwind Ravine|
N|7379|Deadwind Ogre Mage|B|1430|52.4|60.3||The Vice|
N|7438|Winterfall Ursa|B|1452|67.9|38.1||Winterfall Village|
N|7440|Winterfall Den Watcher|B|1452|67.4|35.2||Winterfall Village|
N|7441|Winterfall Totemic|B|1452|40.1|43.3||Timbermaw Post|
N|7443|Shardtooth Mauler|B|1452|68.3|32.5||Winterfall Village|
N|7851|Nethergarde Elite|A|1419|65.5|21.4||Nethergarde Keep|
N|7852|Pratt McGrubben|A|1444|30.6|42.6||Feathermoon Stronghold|
N|7854|Jangdor Swiftstrider|H|1444|74.5|42.9||Camp Mojache|
N|7866|Peter Galen|A|1447|37.6|65.4||Ruins of Eldarath|
N|7867|Thorkaf Dragoneye|H|1418|62.6|57.6||north of Camp Boff|
N|7868|Sarah Tanner|A|1427|63.6|75.8||Tanner Camp|
N|7869|Brumn Winterhoof|H|1417|28.2|44.9||west of Boulder'gor|
N|7870|Caryssia Moonhunter|A|1444|89.4|46.5||Thalanaar|
N|7871|Se'Jib|H|1434|36.6|34.1||east of The Savage Coast|
N|7885|Spitelash Battlemaster|B|1447|66.6|91.5||Ravencrest Monument|
N|8160|Nioma|A|1425|13.3|43.4||Wildhammer Keep|
N|8523|Scourge Soldier|B|1423|14.3|25.3||Terrordale|
N|8534|Putrid Gargoyle|B|1423|13.4|55.9||east of Thondroril River|
N|8580|Atal'alarion|B|1435|69.9|53.5|Sunken Temple||
N|8581|Blood Elf Defender|B|1447|59.5|31.4||Thalassian Base Camp|
N|8597|Plaguehound|B|1423|47.2|48.1||south of Blackwood Lake|
N|8718|Manahound|B|1419|36.5|53.2||The Tainted Scar|
N|8898|Anvilrage Marshal|B|1427|34.8|85.3|Blackrock Depths||
N|8903|Anvilrage Captain|B|1427|34.8|85.3|Blackrock Depths||
N|9237|War Master Voone|B|1427|34.8|85.3|Blackrock Spire||
N|9259|Firebrand Grunt|B|1427|34.8|85.3|Blackrock Spire||
N|9260|Firebrand Legionnaire|B|1427|34.8|85.3|Blackrock Spire||
N|9262|Firebrand Invoker|B|1427|34.8|85.3|Blackrock Spire||
N|9318|Incendosaur|B|1427|47.8|21.6||east of Thorium Point|
N|9477|Cloned Ooze|B|1449|59.0|63.0||The Marshlands|
N|9499|Plugger Spazzring|B|1427|34.8|85.3|Blackrock Depths||
N|9537|Hurley Blackbreath|B|1427|34.8|85.3|Blackrock Depths||
N|9543|Ribbly Screwspigot|B|1427|34.8|85.3|Blackrock Depths||
N|9777|Flamekin Sprite|B|1428|78.6|74.9||Blackrock Pass|
N|9878|Entropic Beast|B|1448|41.8|40.1||Shatter Scar Vale|
N|10318|Blackhand Assassin|B|1427|34.8|85.3|Blackrock Spire||
N|10363|General Drakkisath|B|1427|34.8|85.3|Upper Blackrock Spire||
N|10375|Spire Spiderling|B|1427|34.8|85.3|Lower Blackrock Spire||
N|10406|Ghoul Ravener|B|1423|26.5|10.4|Stratholme||
N|10425|Crimson Battle Mage|B|1423|26.5|10.4|Stratholme||
N|10432|Vectus|B|1422|69.7|73.2|Scholomance||
N|10464|Wailing Banshee|B|1423|26.5|10.4|Stratholme (Service Gate)||
N|10499|Spectral Researcher|B|1422|69.7|73.2|Scholomance||
N|10828|High General Abbendis|B|1423|70.9|73.3||Tyr's Hand|
N|10856|Argent Quartermaster Hasana|B|1420|83.2|68.2||The Bulwark|
N|10857|Argent Quartermaster Lightspark|B|1422|42.8|83.8||Chillwind Camp|
N|10899|Goraluk Anvilcrack|B|1427|34.8|85.3|Lower Blackrock Spire||
N|11189|Qia|B|1452|61.2|37.2||Everlook|
N|11278|Magnus Frostwake|B|1422|68.1|77.6||Caer Darrow|Ghost, needs the Spectral Essence
N|11291|Unliving Mossflayer|B|1423|23.0|73.0||The Undercroft|
N|11322|Searing Blade Cultist|B|1454|52.6|49.0|Ragefire Chasm||
N|11443|Gordok Ogre-Mage|B|1444|63.6|29.0||east of The Maul|
N|11462|Warpwood Treant|B|1444|64.8|30.1|Dire Maul||
N|11469|Eldreth Seether|B|1444|60.3|31.4|Dire Maul||
N|11517|Oggleflint|B|1454|52.6|49.0|Ragefire Chasm||
N|11518|Jergosh the Invoker|B|1454|52.6|49.0|Ragefire Chasm||
N|11519|Bazzalan|B|1454|52.6|49.0|Ragefire Chasm||
N|11520|Taragaman the Hungerer|B|1454|52.6|49.0|Ragefire Chasm||
N|11536|Quartermaster Miranda Breechlock|B|1423|71.7|50.2||Light's Hope Chapel|
N|11557|Meilosh|B|1450|31.5|92.0||northeast of Felpaw Village|
N|11582|Scholomance Dark Summoner|B|1422|69.7|73.2|Scholomance||
N|11874|Masat T'andr|B|1435|26.4|31.6||The Harborage|
N|12118|Lucifron|B|1427|34.8|85.3|Molten Core||
N|12245|Vendor-Tron 1000|B|1443|60.3|38.1||north of Kormek's Hut|
N|12259|Gehennas|B|1427|34.8|85.3|Molten Core||
N|12264|Shazzrah|B|1427|34.8|85.3|Molten Core||
N|12941|Jase Farlane|B|1423|70.8|48.1||Light's Hope Chapel|
N|12942|Leonard Porter|A|1422|43.0|84.3||Chillwind Camp|
N|12943|Werg Thickblade|H|1420|83.4|69.9||The Bulwark|
N|12944|Lokhtos Darkbargainer|B|1427|34.8|85.3|Blackrock Depths||
N|12956|Zannok Hidepiercer|B|1451|81.8|17.8||Valor's Rest|
N|12957|Blimo Gadgetspring|B|1447|45.2|90.8||The Ruined Reaches|
N|12958|Gigget Zipcoil|B|1425|34.4|38.6||north of Quel'Danil Lodge|
N|12959|Nergal|B|1449|43.3|7.9||Marshal's Refuge|
N|13282|Noxxion|B|1443|29.1|62.5|Maraudon||
N|13418|Kaymard Copperpinch|B|1454|53.4|66.9||Valley of Strength|Winter Veil only
N|13433|Wulmort Jinglepocket|B|1455|33.4|67.8|||Winter Veil only
N|14338|Knot Thimblejack|B|1444|62.6|24.9|Dire Maul (North)||
N|14392|Overlord Runthak|H|1411|46.2|6.8||northwest of Jaggedswine Farm|
N|14394|Major Mattingly|A|1453|67.2|85.5||Valley of Heroes|
N|14454|The Windreaver|B|1451|17.6|27.0||southwest of The Crystal Vale|
N|14457|Princess Tempestria|B|1452|54.6|42.6||Lake Kel'Theril|
N|14921|Rin'wosho the Trader|B|1434|15.1|16.0||Yojamba Isle|
N|15293|Aendel Windspear|B|1451|62.6|49.8||Southwind Village|
N|32287|Archmage Alvareaux|B|1416|14.0|63.3||Dalaran|
N|244511|Zet'gan|H|2482|13.9|54.8||Elderwild|
N|248201|Pawani|H|1413|49.6|29.7||west of The Crossroads|
N|250626|Skeletal Soldier|B|1458|72.4|11.4|Ruins of Lordaeron||
N|251918|Highlands Bandit|B|2521|47.9|37.2||Shen'dar Highlands|
N|253139|Gorhak|B|1443|66.3|79.5||Magram Village|
N|253140|Molkar|B|1443|35.7|92.1||Gelkis Village|
N|253166|Talra|B|1443|34.6|87.0||Gelkis Village|
N|253524|Bristleback Nomad|B|2652|69.0|25.0||Bristleback Retreat|
N|254151|Vayn Moongaze|B|2521|63.8|36.1||Shadowgale Forest|
N|256734|Daniel Stitchsong|A|1433|10.1|72.7||Three Corners|
N|256749|Rog'mar Trainee|B|2548|60.1|37.9||north of Rog'mar|
N|258306|Granny Finespindle|A|1455|39.3|33.9||The Great Forge|
N|258516|Blackmaw Druid|B|1447|38.6|33.2|Blackmaw Hold||
N|260152|Frost Elemental|B||||The Barrow Deeps||
N|263196|Profane Necromancer|B|1434|21.2|27.8|The Drowned City||
N|263399|Sam Sarsaparilla|A|1429|44.9|63.2||Goldshire|
N|263470|Bloodhound Runt|B||||Hall of Thanes||
N|263664|Raan Wildwind|B|2521|41.8|44.7||Shen'dar Village|
N|264078|Sutara Plainstalker|H|1412|34.5|22.9||Camp Gev'rek|
N|264797|Aisarra Nightmeadow|B|2482|71.0|51.0||Summit of Eternity|
N|265809|Brakk|H|1411|52.1|47.3||east of Razormane Grounds|
N|265810|Kaga Wildhoof|H|1412|46.2|67.2||Stonebull Lake|
N|265811|Lyreena Duskblade|A|1438|57.6|56.6||east of Dolanaar|
N|265812|Eleanor Shackleton|H|1420|57.2|55.5||east of Cold Hearth Manor|
N|265813|Eric Brighthammer|B|1426|46.7|53.9||Kharanos|
N|266901|Pexmit|B|2482|58.8|34.0||Dae'gun|
N|271418|Fel Imp|B||||The Barrow Deeps||
C|2149|Handstitched Leather Boots|1|40|55|70|2302|1|0|2318:2,2320:1|a
C|2152|Light Armor Kit|1|30|45|60|2304|1|0|2318:1|a
C|2153|Handstitched Leather Pants|15|45|60|75|2303|1|0|2318:4,2320:1|t50:75
C|2158|Fine Leather Boots|65|95|110|125|2307|1|2406|2318:7,2320:2|d113:1.6;d3117:1.3;d3129:1.2
C|2159|Fine Leather Cloak|50|70|85|100|2308|1|0|2318:10,2321:2|t250:150
C|2160|Embossed Leather Vest|35|65|80|95|2300|1|0|2318:8,2320:4|t100:75
C|2161|Embossed Leather Boots|50|80|95|110|2309|1|0|2318:8,2320:5|t100:75
C|2162|Embossed Leather Cloak|40|70|85|100|2310|1|0|2318:5,2320:2|t100:75
C|2163|White Leather Jerkin|40|70|85|100|2311|1|2407|2318:8,2320:2,2324:1|w7:19
C|2164|Fine Leather Gloves|50|80|95|110|2312|1|2408|4231:1,2318:4,2320:2|d11322:1;d251918:0.8
C|2165|Medium Armor Kit|75|90|97|105|2313|1|0|2319:4,2320:1|t250:150
C|2166|Toughened Leather Armor|95|120|132|145|2314|1|0|2319:10,4231:2,2321:2|t450:150
C|2167|Gray Leather Boots|75|100|112|125|2315|1|0|2319:4,2321:2,4340:1|t350:150
C|2168|Dark Leather Cloak|85|110|122|135|2316|1|0|2319:8,2321:1,4340:1|t350:150
C|2169|Dark Leather Tunic|75|100|112|125|2317|1|2409|2319:6,2321:1,4340:1|d3269:2.6;d3244:1.1
C|2881|Light Leather|1|20|30|40|2318|1|0|2934:3|a
C|3753|Handstitched Leather Belt|25|55|70|85|4237|1|0|2318:6,2320:1|t75:75
C|3756|Embossed Leather Gloves|40|70|85|100|4239|1|0|2318:3,2320:2|t150:75
C|3759|Embossed Leather Pants|50|80|95|110|4242|1|0|4231:1,2318:6,2320:2|t200:75
C|3760|Hillman's Cloak|125|145|155|165|3719|1|0|4234:5,2321:2|t600:150
C|3761|Fine Leather Tunic|60|90|105|120|4243|1|0|4231:3,2318:6,2320:4|t350:150
C|3762|Hillman's Leather Vest|75|100|112|125|4244|1|4293|4243:1,4231:2,2320:2|d250626:1.9
C|3763|Fine Leather Belt|55|85|100|115|4246|1|0|2318:6,2320:2|t300:150
C|3764|Hillman's Leather Gloves|120|145|157|170|4247|1|0|2319:14,2321:4|t500:150
C|3765|Dark Leather Gloves|95|140|152|165|4248|1|7360|2312:1,4233:1,2321:1,4340:1|w21:33
C|3766|Dark Leather Belt|100|125|137|150|4249|1|0|4246:1,4233:1,2321:2,4340:1|t400:150
C|3767|Hillman's Belt|95|125|137|150|4250|1|4294|2319:8,3383:1,2321:2|d1007:5
C|3768|Hillman's Shoulders|105|130|142|155|4251|1|0|4233:1,2319:4,2321:1|t500:150
C|3769|Dark Leather Shoulders|115|140|152|165|4252|1|4296|2319:12,3390:1,4340:1,2321:2|w22:33
C|3770|Toughened Leather Gloves|110|135|147|160|4253|1|0|2319:4,4233:2,3389:2,3182:2,2321:2|t500:150
C|3771|Barbaric Gloves|125|150|160|170|4254|1|4297|4234:6,5637:2,2321:1|d5761:3.5
C|3772|Green Leather Armor|130|150|160|170|4255|1|7613|4234:9,2605:2,2321:4|v2679;v2698;v12245
C|3773|Guardian Armor|150|170|180|190|4256|1|4299|4236:2,4234:12,3824:1,2321:2|d4436:0;w26:38
C|3774|Green Leather Belt|135|155|165|175|4257|1|0|4236:1,4234:5,2321:1,2605:1,7071:1|t1000:225
C|3775|Guardian Belt|145|165|175|185|4258|1|4298|4236:2,4234:4,2321:1,7071:1|w27:35
C|3776|Green Leather Bracers|155|175|185|195|4259|1|0|4236:2,4234:6,2605:1,2321:1|t1200:225
C|3777|Guardian Leather Bracers|170|190|200|210|4260|1|4300|4234:6,4236:2,4291:1|d2250:3.6;d4518:0
C|3778|Gem-studded Leather Belt|160|180|190|200|4262|1|14635|4236:4,5500:2,1529:2,3864:1,2321:1|v2699;l
C|3779|Barbaric Belt|175|195|205|215|4264|1|4301|4234:6,4236:2,4096:2,5633:1,4291:1,7071:1|w
C|3780|Heavy Armor Kit|125|145|155|165|4265|1|0|4234:5,2321:1|t750:150
C|3816|Cured Light Hide|30|50|60|70|4231|1|0|783:1,4289:1|t50:75
C|3817|Cured Medium Hide|75|90|97|105|4233|1|0|4232:1,4289:1|t200:150
C|3818|Cured Heavy Hide|125|135|140|145|4236|1|0|4235:1,4289:3|t500:150
C|4096|Raptor Hide Harness|140|160|170|180|4455|1|13287|4461:6,4234:4,2321:2|v2819;l
C|4097|Raptor Hide Belt|140|160|170|180|4456|1|13288|4461:4,4234:4,2321:2|v2816;l
C|5244|Kodo Hide Bag|35|65|80|95|5081|1|5083|5082:3,2318:4,2320:1|q769
C|6661|Barbaric Harness|165|185|195|205|5739|1|0|4234:14,2321:2,7071:1|t2000:225
C|6702|Murloc Scale Belt|65|95|110|125|5780|1|5786|5784:8,2318:6,2321:1|v843;v3556;v4186;d3385:0.7;d1732:1.03
C|6703|Murloc Scale Breastplate|70|100|115|130|5781|1|5787|5784:12,4231:1,2318:8,2321:1|v843;v3556;v4186;d657:2.5
C|6704|Thick Murloc Armor|145|165|175|185|5782|1|5788|5785:12,4236:1,4234:10,2321:3|v2381;v2393;v2846;d938:2.22;d1160:1
C|6705|Murloc Scale Bracers|165|185|195|205|5783|1|5789|5785:16,4236:1,4234:14,4291:1|v2846;v4897;d1561:1.98
C|7126|Handstitched Leather Vest|1|40|55|70|5957|1|0|2318:3,2320:1|a
C|7133|Fine Leather Pants|80|105|117|130|5958|1|5972|2319:8,2997:1,2321:1|d11520:7.1;d2053:6.7;d263470:5.6;w16:27
C|7135|Dark Leather Pants|90|115|127|140|5961|1|0|2319:12,4340:1,2321:1|t400:150
C|7147|Guardian Pants|135|155|165|175|5962|1|0|4234:12,4305:2,2321:2|t1000:225
C|7149|Barbaric Leggings|145|165|175|185|5963|1|5973|4234:10,2321:2,1206:1|v2810;v2821;v3958;v12245;v4877
C|7151|Barbaric Shoulders|150|170|180|190|5964|1|0|4234:8,4236:1,2321:2|t1200:225
C|7153|Guardian Cloak|160|180|190|200|5965|1|5974|4234:14,4305:2,4291:2|d7329:2.2
C|7156|Guardian Gloves|165|185|195|205|5966|1|0|4234:4,4236:1,4291:1|t2400:225
C|7953|Deviate Scale Cloak|65|95|110|125|6466|1|6474|6470:8,4231:1,2321:1|v5783;l
C|7954|Deviate Scale Gloves|80|105|117|130|6467|1|6475|6471:2,6470:6,2321:2|v5783;l
C|7955|Deviate Scale Belt|90|115|127|140|6468|1|6476|6471:10,6470:10,2321:2|q1487
C|8322|Moonglow Vest|65|90|105|120|6709|1|6710|2318:6,4231:1,2320:4,5498:1|q1582
C|9058|Handstitched Leather Cloak|1|40|55|70|7276|1|0|2318:2,2320:1|a
C|9059|Handstitched Leather Bracers|1|40|55|70|7277|1|0|2318:2,2320:3|a
C|9060|Light Leather Quiver|25|55|70|85|7278|1|0|2318:4,2320:2|t100:75
C|9062|Small Leather Ammo Pouch|25|55|70|85|7279|1|0|2318:3,2320:4|t100:75
C|9064|Rugged Leather Pants|30|60|75|90|7280|1|7288|2318:5,2320:5|w7:19
C|9065|Light Leather Bracers|45|75|90|105|7281|1|0|2318:6,2320:4|t150:75
C|9068|Light Leather Pants|70|100|115|130|7282|1|0|2318:10,4231:1,2321:1|t400:150
C|9070|Black Whelp Cloak|75|100|112|125|7283|1|7289|7286:12,2319:4,2321:1|v2697;d423:2.7;l
C|9072|Red Whelp Gloves|95|120|132|145|7284|1|7290|7287:6,2319:4,2321:1|v2679;l
C|9074|Nimble Leather Gloves|95|120|132|145|7285|1|0|2457:1,2319:6,2321:1|t500:150
C|9145|Fletcher's Gloves|100|125|137|150|7348|1|0|2319:8,5116:4,2321:2|t500:150
C|9146|Herbalist's Gloves|110|135|147|160|7349|1|7361|2319:8,3356:4,2321:2|v6731;d3783:0;l
C|9147|Earthen Leather Shoulders|110|135|147|160|7352|1|7362|2319:6,7067:1,2321:2|v3537
C|9148|Pilferer's Gloves|115|140|152|165|7358|1|7363|2319:10,5373:2,2321:2|w21:33
C|9149|Heavy Earthen Gloves|120|145|157|170|7359|1|7364|2319:12,7067:2,2997:2,2321:2|d3887:0
C|9193|Heavy Quiver|125|145|155|165|7371|1|0|4234:8,2321:2|t500:150
C|9194|Heavy Leather Ammo Pouch|125|145|155|165|7372|1|0|4234:8,2321:2|t500:150
C|9195|Dusky Leather Leggings|140|160|170|180|7373|1|7449|4234:10,2325:1,2321:2|d682:2.9
C|9196|Dusky Leather Armor|150|170|180|190|7374|1|0|4234:10,3824:1,2321:2|t1500:225
C|9197|Green Whelp Armor|150|170|180|190|7375|1|7450|7392:4,4234:10,2321:2|w26:38
C|9198|Frost Leather Cloak|155|175|185|195|7377|1|0|4234:6,7067:2,7070:2,2321:2|t2000:225
C|9201|Dusky Bracers|160|180|190|200|7378|1|0|4234:16,2325:1,4291:2|t2000:225
C|9202|Green Whelp Bracers|165|185|195|205|7386|1|7451|7392:6,4234:8,4291:2|v4225;v4589;v7852;v12245;v7854
C|9206|Dusky Belt|170|190|200|210|7387|1|0|4234:10,4305:2,2325:2,7071:1|t2500:225
C|9207|Dusky Boots|175|195|205|215|7390|1|7452|4234:8,7428:2,3824:1,4291:2|w
C|9208|Swift Boots|175|195|205|215|7391|1|7453|4234:10,2459:2,4337:2,4291:1|d6907:0;w32:44
C|10482|Cured Thick Hide|175|175|175|175|8172|1|0|8169:1,8150:1|t2000:225
C|10487|Thick Armor Kit|175|195|205|215|8173|1|0|4304:5,4291:1|t2000:225
C|10490|Comfortable Leather Hat|175|195|205|215|8174|1|8384|4234:12,4236:2,4291:2|w
C|10499|Nightscape Tunic|180|200|210|220|8175|1|0|4304:7,4291:2|t3000:225
C|10507|Nightscape Headband|180|200|210|220|8176|1|0|4304:5,4291:2|t3000:225
C|10509|Turtle Scale Gloves|180|200|210|220|8187|1|8385|4304:6,8167:8,8343:1|v7852;v7854
C|10511|Turtle Scale Breastplate|185|205|215|225|8189|1|0|4304:6,8167:12,8343:1|t3000:225
C|10516|Nightscape Shoulders|185|205|215|225|8192|1|8409|4304:8,4338:6,4291:3|v7854;v8160
C|10518|Turtle Scale Bracers|185|205|215|225|8198|1|0|4304:8,8167:12,8343:1|t3500:225
C|10520|Big Voodoo Robe|190|210|220|230|8200|1|8386|4304:10,8151:4,8343:1|w37:48
C|10525|Tough Scorpid Breastplate|195|215|225|235|8203|1|8395|4304:12,8154:12,4291:4|d5618:2.5
C|10529|Wild Leather Shoulders|200|215|225|235|8210|1|8403|4304:10,8153:1,8172:1|q2848;q2855
C|10531|Big Voodoo Mask|195|215|225|235|8201|1|8387|4304:8,8151:6,8343:1|d256749:2.7
C|10533|Tough Scorpid Bracers|195|215|225|235|8205|1|8397|4304:10,8154:4,4291:2|d5617:1.9
C|10542|Tough Scorpid Gloves|200|220|230|240|8204|1|8398|4304:6,8154:8,4291:2|d5616:6
C|10544|Wild Leather Vest|200|220|230|240|8211|1|8404|4304:12,8153:2,8172:1|q2849;q2856
C|10546|Wild Leather Helmet|200|220|230|240|8214|1|8405|4304:10,8153:2,8172:1|q2850;q2857
C|10548|Nightscape Pants|205|225|235|245|8193|1|0|4304:14,4291:4|t4000:300
C|10550|Nightscape Cloak|205|225|235|245|8195|1|8388|4304:12,4291:4|d253524:5.3
C|10552|Turtle Scale Helm|205|225|235|245|8191|1|0|4304:14,8167:24,8343:1|t4000:300
C|10554|Tough Scorpid Boots|210|230|240|250|8209|1|8399|4304:12,8154:12,4291:6|d5615:3.2
C|10556|Turtle Scale Leggings|210|230|240|250|8185|1|0|4304:14,8167:28,8343:1|t4500:300
C|10558|Nightscape Boots|210|230|240|250|8197|1|0|4304:16,8343:2|t4500:300
C|10560|Big Voodoo Pants|215|230|240|250|8202|1|8389|4304:10,8152:6,8343:2|w42:55
C|10562|Big Voodoo Cloak|215|235|245|255|8216|1|8390|4304:14,8152:4,8343:2|d263196:9.1;d5649:1.6
C|10564|Tough Scorpid Shoulders|215|235|245|255|8207|1|8400|4304:12,8154:16,8343:2|d5623:3.7
C|10566|Wild Leather Boots|220|240|250|260|8213|1|8406|4304:14,8153:4,8172:2|q2851;q2858
C|10568|Tough Scorpid Leggings|220|240|250|260|8206|1|8401|4304:14,8154:8,8343:2|d5615:5.4
C|10570|Tough Scorpid Helm|225|245|255|265|8208|1|8402|4304:10,8154:20,8343:2|d5623:1.9
C|10572|Wild Leather Leggings|225|245|255|265|8212|1|8407|4304:16,8153:2,8172:2|q2852;q2859
C|10574|Wild Leather Cloak|225|245|255|265|8215|1|8408|4304:16,8153:2,8172:2|q2853;q2860
C|10619|Dragonscale Gauntlets|220|220|230|240|8347|1|0|4304:24,8165:12,8343:4,8172:2|s7866:3;s7867:3
C|10621|Wolfshead Helm|220|220|230|240|8345|1|0|4304:18,8368:2,8146:8,8343:4,8172:2|s7870:5;s7871:5
C|10630|Gauntlets of the Sea|225|225|235|245|8346|1|0|4304:20,7079:8,7075:2,8172:1,8343:4|s7868:4;s7869:4
C|10632|Helm of Fire|245|245|255|265|8348|1|0|4304:40,7077:8,7075:4,8172:2,8343:4|s7868:4;s7869:4
C|10647|Feathered Breastplate|245|245|255|265|8349|1|0|4304:40,8168:40,7971:2,8172:4,8343:4|s7870:5;s7871:5
C|10650|Dragonscale Breastplate|250|250|260|270|8367|1|0|4304:40,8165:30,8343:4,8172:4|s7866:3;s7867:3
C|14930|Quickdraw Quiver|200|220|230|240|8217|1|0|4304:12,8172:1,8949:1,4291:4|t3600:225
C|14932|Thick Leather Ammo Pouch|200|220|230|240|8218|1|0|4304:10,8172:1,8951:1,4291:6|t3600:225
C|16650|Wildthorn Mail|245|265|275|285|12624|1|12691|8170:40,12810:2,12803:4,8153:4,12364:1,14341:1|d8718:1.16;d7851:0.96;z5
C|16661|Storm Gauntlets|270|290|300|310|12632|1|12703|8170:20,12810:4,7080:4,12361:4,14341:1|v11278;z4
C|16728|Helm of the Great Chief|290|290|300|310|12636|1|12716|8170:40,12810:4,8168:60,12799:6,12364:2,14341:1|w;z5
C|16746|Invulnerable Mail|295|295|302|310|12641|1|12728|249427:20,12810:30,12364:6,12800:6,249429:10,14341:2|d10899:0;z4
C|19047|Cured Rugged Hide|225|225|230|235|15407|2|0|8171:1,15409:1|t5000:300
C|19048|Heavy Scorpid Bracers|255|250|260|270|15077|1|15724|8170:4,15408:4,14341:1|v12956;l
C|19049|Wicked Leather Gauntlets|235|255|265|275|15083|1|15725|8170:8,2325:1,14341:1|v12942;v12943;l
C|19050|Green Dragonscale Breastplate|235|255|265|275|15045|1|15726|8170:20,15412:25,14341:2|v11874;d5259:4.2;z3;l
C|19051|Heavy Scorpid Vest|240|260|270|280|15076|1|15727|8170:6,15408:6,14341:1|d5981:10.768
C|19052|Wicked Leather Bracers|240|260|270|280|15084|1|15728|8170:8,2325:1,14341:1|d6201:3.86
C|19053|Chimeric Gloves|240|260|270|280|15074|1|15729|8170:6,15423:6,14341:1|v12957;z5;l
C|19054|Red Dragonscale Breastplate|290|310|320|330|15047|1|15730|8170:40,15414:30,14341:1|d10363:0;z3
C|19055|Runic Leather Gauntlets|245|265|275|285|15091|1|15731|8170:10,14047:6,14341:1|w47:58
C|19058|Rugged Armor Kit|225|225|235|245|15564|1|0|8170:5|t5000:300
C|19059|Volcanic Leggings|245|265|275|285|15054|1|15732|8170:6,7078:1,7075:1,14341:1|d7035:3.9;z4
C|19060|Green Dragonscale Leggings|245|265|275|285|15046|1|15733|8170:20,15412:25,14341:1|d5226:2;z3
C|19061|Living Shoulders|245|265|275|285|15061|1|15734|8170:12,12803:4,14341:1|v7852;v7854;z4;l
C|19062|Ironfeather Shoulders|245|265|275|285|15067|1|15735|8170:24,15420:80,1529:2,14341:1|v12958;z5;l
C|19063|Chimeric Boots|250|270|280|290|15073|1|15737|8170:4,15423:8,14341:1|d7851:1.92;w48:58;z5
C|19064|Heavy Scorpid Gauntlets|250|270|280|290|15078|1|15738|8170:6,15408:8,14341:1|d7025:3.74
C|19065|Runic Leather Bracers|250|270|280|290|15092|1|15739|8170:6,7971:1,14047:6,14341:1|d7112:4.2
C|19066|Frostsaber Boots|250|270|280|290|15071|1|15740|8170:4,15422:6,14341:1|v11189;z5
C|19067|Stormshroud Pants|250|270|280|290|15057|1|15741|8170:16,7080:2,7082:2,14341:1|v12942;v12943;z4;l
C|19068|Warbear Harness|250|270|280|290|15064|1|20253|8170:28,15419:12,14341:1|v11557;r576:3000;z5
C|19070|Heavy Scorpid Belt|255|275|285|295|15082|1|15743|8170:6,15408:8,14341:1|d10828:0.76
C|19071|Wicked Leather Headband|255|275|285|295|15086|1|15744|8170:12,2325:1,14341:1|d7107:1.94
C|19072|Runic Leather Belt|255|275|285|295|15093|1|15745|8170:12,14047:10,14341:1|d2643:4.8
C|19073|Chimeric Leggings|255|275|285|295|15072|1|15746|8170:8,15423:8,14341:1|d10375:0.65;z5
C|19074|Frostsaber Leggings|260|280|290|300|15069|1|15747|8170:6,15422:8,14341:1|d7440:3.2;z5
C|19075|Heavy Scorpid Leggings|260|280|290|300|15079|1|15748|8170:8,15408:12,14341:1|d7027:3.84
C|19076|Volcanic Breastplate|260|280|290|300|15053|1|15749|8170:8,7078:1,7076:1,14341:1|d9259:4.94;z4
C|19077|Blue Dragonscale Breastplate|260|280|290|300|15048|1|15751|8170:28,15415:30,15407:1,14341:1|v12957;z3;l
C|19078|Living Leggings|260|280|290|300|15060|1|15752|8170:16,12803:6,15407:1,14341:1|d7158:2.2;z4
C|19079|Stormshroud Armor|260|280|290|300|15056|1|15753|8170:16,7080:3,7082:3,15407:1,14341:1|d6138:2.06;z4
C|19080|Warbear Woolies|260|280|290|300|15065|1|20254|8170:24,15419:14,14341:1|v11557;r576:3000;z5
C|19081|Chimeric Vest|265|285|295|305|15075|1|15755|8170:10,15423:10,14341:1|d1841:1.4;z5
C|19082|Runic Leather Headband|265|285|295|305|15094|1|15756|8170:14,14047:10,14341:1|v12941
C|19083|Wicked Leather Pants|265|285|295|305|15087|1|15757|8170:16,15407:1,2325:3,14341:1|d10464:2
C|19084|Devilsaur Gauntlets|265|285|295|305|15063|1|15758|8170:30,15417:8,14341:1|v12959;z5;l
C|19085|Black Dragonscale Breastplate|265|285|295|305|15050|1|15759|8170:40,15416:60,15407:1,14341:2|v9499;d9537:0;z3;l
C|19086|Ironfeather Breastplate|265|285|295|305|15066|1|15760|8170:40,15420:120,1529:1,15407:1,14341:1|d2644:13.3;z5
C|19087|Frostsaber Gloves|270|290|300|310|15070|1|15761|8170:6,15422:10,14341:1|d7441:10;z5
C|19088|Heavy Scorpid Helm|270|290|300|310|15080|1|15762|8170:8,15408:12,15407:1,14341:1|v12956;l
C|19089|Blue Dragonscale Shoulders|270|290|300|310|15049|1|15763|8170:28,15415:30,12810:2,15407:1,14341:1|d6146:12.18;z3
C|19090|Stormshroud Shoulders|270|290|300|310|15058|1|15764|8170:12,7080:3,7082:3,12810:2,14341:1|d6144:5.09;z4
C|19091|Runic Leather Pants|275|295|305|315|15095|1|15765|8170:18,14047:12,12810:2,14341:1|d7443:7.1;d9237:5.6;d260152:4.3;w55:59
C|19092|Wicked Leather Belt|275|295|305|315|15088|1|15768|8170:14,2325:2,14341:2|d10406:2.1
C|19093|Onyxia Scale Cloak|320|320|330|340|15138|1|0|15410:1,14044:1,14341:1|q7493;q7497
C|19094|Black Dragonscale Shoulders|270|310|320|330|15051|1|15770|8170:44,15416:45,12810:2,15407:1,14341:1|d8898:3.9;z3
C|19095|Living Breastplate|290|310|320|330|15059|1|15771|8170:16,12803:8,14342:2,15407:1,14341:2|d1813:1.16;z4
C|19097|Devilsaur Leggings|290|310|320|330|15062|1|15772|8170:30,15417:14,15407:1,14341:1|d6559:1.08;d9477:1.02;d6557:1.02;z5
C|19098|Wicked Leather Armor|280|300|310|320|15085|1|15773|8170:20,15407:2,14256:6,2325:4,14341:2|d10499:7.2
C|19100|Heavy Scorpid Shoulders|280|300|310|320|15081|1|15774|8170:14,15408:14,15407:1,14341:2|d7029:0.97
C|19101|Volcanic Shoulders|280|300|310|320|15055|1|15775|8170:10,7078:1,7076:1,14341:2|d9260:22.82;z4
C|19102|Runic Leather Armor|285|305|315|325|15090|1|15776|8170:22,12810:4,14047:16,15407:1,14341:2|d11582:3.72
C|19103|Runic Leather Shoulders|285|305|315|325|15096|1|15777|8170:16,12810:4,14047:18,15407:1,14341:2|d10425:0.99
C|19104|Frostsaber Tunic|290|310|320|330|15068|1|15779|8170:12,15422:12,15407:1,14341:2|d7438:0.8;z5
C|19106|Onyxia Scale Breastplate|320|320|330|340|15141|1|0|8170:40,15410:12,15416:60,14341:2|x
C|19107|Black Dragonscale Leggings|290|310|320|330|15052|1|15781|8170:40,15416:60,12810:4,15407:1,14341:2|d8903:3.78;z3
C|20648|Medium Leather|75|75|80|85|2319|1|0|2318:4|t500:150
C|20649|Heavy Leather|125|125|130|135|4234|1|0|2319:5|t1000:150
C|20650|Thick Leather|175|175|177|180|4304|1|0|4234:6|t4000:225
C|20853|Corehound Boots|295|315|325|335|16982|1|17022|17012:20,17010:6,17011:2,14341:2|v12944;r59:3000;z5;l
C|20854|Molten Helm|300|320|330|340|16983|1|17023|17012:15,17010:3,17011:6,14341:2|v12944;r59:3000;z4;l
C|20855|Black Dragonscale Boots|300|320|330|340|16984|1|17025|12810:6,15416:30,17010:4,17011:3,14341:2|v12944;r59:9000;z3;l
C|21943|Gloves of the Greatfather|165|185|195|205|17721|1|17722|4234:8,7067:4,4291:1|q6984;q7045;q8769
C|22331|Rugged Leather|225|225|225|225|8170|1|0|4304:6|t5000:300
C|22711|Shadowskin Gloves|175|185|195|205|18238|1|18239|4304:6,7428:8,7971:2,4236:2,1210:4,8343:1|v2699;l
C|22727|Core Armor Kit|300|320|330|340|18251|1|18252|17012:3,14341:2|d12264:1.4;d12259:1.4;d12118:1.4
C|22815|Gordok Ogre Suit|285|285|290|295|18258|1|0|8170:4,14048:2,18240:1,14341:1|q5518
C|22921|Girdle of Insight|290|310|320|330|18504|1|18514|8170:12,12804:12,15407:2,14341:4|c179501
C|22922|Mongoose Boots|290|310|320|330|18506|1|18515|8170:12,7082:6,11754:4,15407:2,14341:4|c179501
C|22923|Swift Flight Bracers|290|310|320|330|18508|1|18516|8170:12,18512:8,15420:60,15407:4,14341:4|c179501
C|22926|Chromatic Cloak|300|320|330|340|18509|1|18517|8170:30,12607:12,15416:30,15414:30,15407:5,14341:8|d14338:0;z3
C|22927|Hide of the Wild|300|320|330|340|18510|1|18518|8170:30,12803:12,7080:10,18512:8,15407:3,14341:8|d14338:0;z5
C|22928|Shifting Cloak|300|320|330|340|18511|1|18519|8170:30,7082:12,12753:4,12809:8,15407:4,14341:8|d14338:0;z4
C|23190|Heavy Leather Ball|125|125|130|135|18662|1|18731|4234:2,2321:1|v3366;v5128
C|23399|Barbaric Bracers|130|155|165|175|18948|1|18949|4234:8,4236:2,5498:4,4461:1,5637:4|v4225;v4589;l
C|23628|Heavy Timbermaw Belt|265|285|295|305|19043|1|19202|8170:12,7076:3,12803:3,14341:1|r576:9000;v11557
C|23629|Heavy Timbermaw Boots|295|300|310|320|19048|1|19204|8170:20,7076:6,12803:6,14341:1|r576:21000;v11557
C|23703|Might of the Timbermaw|265|285|295|305|19044|1|19326|8170:30,12804:2,12803:4,15407:2,14341:2|r576:9000;v11557
C|23704|Timbermaw Brawlers|295|315|325|335|19049|1|19327|12810:8,12804:6,12803:6,15407:2,14227:2|r576:21000;v11557
C|23705|Dawn Treaders|265|285|295|305|19052|1|19328|8170:30,12809:2,7080:4,15407:2,14341:2|r529:9000;v10856;v10857;v11536
C|23706|Golden Mantle of the Dawn|295|315|325|335|19058|1|19329|12810:8,12803:4,12809:4,15407:2,14341:2|r529:21000;v10856;v10857;v11536
C|23707|Lava Belt|300|320|330|340|19149|1|19330|17011:5,15407:4,14227:4|v12944;r59:9000;l
C|23708|Chromatic Gauntlets|300|320|330|340|19157|1|19331|17010:5,17011:2,17012:4,12607:4,15407:4,14227:4|v12944;r59:21000;z3
C|23709|Corehound Belt|300|320|330|340|19162|1|19332|17010:8,17012:12,12810:10,15407:4,14227:4|v12944;r59:21000;z5
C|23710|Molten Belt|300|320|330|340|19163|1|19333|17010:2,17011:7,7076:6,15407:4,14227:4|v12944;r59:21000;z4
C|24121|Primal Batskin Jerkin|300|320|330|340|19685|1|19769|19767:14,15407:5,12803:4,14341:4|v14921;r270:21000
C|24122|Primal Batskin Gloves|300|320|330|340|19686|1|19770|19767:10,15407:4,12803:4,14341:3|v14921;r270:9000
C|24123|Primal Batskin Bracers|300|320|330|340|19687|1|19771|19767:8,15407:3,12803:4,14341:3|v14921;r270:3000
C|24124|Blood Tiger Breastplate|300|320|330|340|19688|1|19772|19768:35,19726:2,15407:3,14341:3|v14921;r270:21000
C|24125|Blood Tiger Shoulders|300|320|330|340|19689|1|19773|19768:25,19726:2,15407:3,14341:3|v14921;r270:9000
C|24654|Blue Dragonscale Leggings|310|310|320|330|20295|1|0|8170:28,15415:36,15407:2,14341:2|s7866:3;s7867:3
C|24655|Green Dragonscale Gauntlets|275|275|285|295|20296|1|0|8170:20,15412:30,15407:1,14341:2|s7866:3;s7867:3
C|24703|Dreamscale Breastplate|320|320|330|340|20380|1|0|12810:12,20381:6,12803:4,15407:4,14227:6|x
C|24846|Spitfire Bracers|310|310|320|330|20481|1|0|20500:1,20498:20,7078:2|x
C|24847|Spitfire Gauntlets|305|305|315|325|20480|1|0|20500:2,20498:30,7078:2,15407:1|x
C|24848|Spitfire Breastplate|310|310|320|330|20479|1|0|20500:3,20498:40,7078:2,15407:2|x
C|24849|Sandstalker Bracers|310|310|320|330|20476|1|0|20501:1,20498:20,18512:2|x
C|24850|Sandstalker Gauntlets|310|310|320|330|20477|1|0|20501:2,20498:30,18512:2,15407:1|x
C|24851|Sandstalker Breastplate|310|310|320|330|20478|1|0|20501:3,20498:40,18512:2,15407:2|x
C|24940|Black Whelp Tunic|75|100|112|125|20575|1|20576|2319:8,7286:8,4231:1,2321:2|v777;d441:1.1;l
C|26279|Stormshroud Gloves|290|310|320|330|21278|1|21548|12810:6,7080:4,7082:4,15407:2,14227:2|d14454:30.56;d14457:20.42;z4
C|28219|Polar Tunic|320|320|330|340|22661|1|0|22682:7,12810:16,7080:2,15407:4,14227:4|x
C|28220|Polar Gloves|320|320|330|340|22662|1|0|22682:5,12810:12,7080:2,15407:3,14227:4|x
C|28221|Polar Bracers|320|320|330|340|22663|1|0|22682:4,12810:12,7080:2,15407:2,14227:4|x
C|28222|Icy Scale Breastplate|320|320|330|340|22664|1|0|22682:7,15408:24,7080:2,15407:4,14227:4|x
C|28223|Icy Scale Gauntlets|320|320|330|340|22666|1|0|22682:5,15408:16,7080:2,15407:3,14227:4|x
C|28224|Icy Scale Bracers|320|320|330|340|22665|1|0|22682:4,15408:16,7080:2,15407:2,14227:4|x
C|28472|Bramblewood Helm|320|320|330|340|22759|1|0|12810:12,19726:2,12803:2,15407:2|x
C|28473|Bramblewood Boots|320|320|330|340|22760|1|0|12810:6,18512:2,12803:2,15407:2|x
C|28474|Bramblewood Belt|320|320|330|340|22761|1|0|12810:4,12803:2,15407:1|x
C|435819|Faintly Glowing Leather|200|200|210|220|213369|1|215367|8172:1,213370:5|x
C|439118|Turtle Scale Gloves|205|225|235|245|217270|1|217271|4304:6,8167:8,8343:1|x
C|1229432|Camp Tent|20|20|20|20|279978|1|0|2318:5|t100:75;q96031;q97906;q97922;q97934;q97946;q97958;q97969
C|1254965|Forceful Rugged Armor Kit|235|235|245|255|252488|1|252942|15564:1,11176:2,9206:2,249429:1,248824:1|v7854;v8160
C|1254966|Mystic Rugged Armor Kit|235|235|245|255|252487|1|252941|15564:1,11176:2,13444:2,249429:1,248824:1|v248201;v256734;r2586:9000;r2587:9000
C|1254967|Pristine Scorpid Leggings|300|320|330|340|252606|1|252940|8170:20,15408:40,12810:12,15407:4,249429:10,14341:2,248825:20|d10499:0
C|1254968|Black Dragonscale Helm|300|320|330|340|252605|1|252939|8170:20,15416:40,12810:12,15407:4,249429:10,14341:2,248825:20|d10318:0
C|1254969|Blue Dragonscale Helm|300|320|330|340|252604|1|252938|8170:20,15415:40,12810:12,15407:6,249429:10,14341:2,248825:20|x
C|1254970|Red Dragonscale Leggings|300|320|330|340|252603|1|252937|8170:20,15414:40,12810:12,15407:4,249429:10,14341:2,248825:20|d10425:0
C|1254971|Charged Scorpid Boots|280|300|310|320|252602|1|252936|8170:12,15408:14,14341:1,7069:2|d7379:0
C|1254972|Supple Scorpid Sabatons|280|300|310|320|252601|1|252935|8170:20,15408:10,14341:1|d8597:0
C|1254973|Charged Scorpid Leggings|270|290|300|310|252600|1|252934|8170:12,15408:14,14341:1,7069:2|d11291:0
C|1254974|Supple Scorpid Vest|270|290|300|310|252599|1|252933|8170:20,15408:10,14341:1|v266901;q90854
C|1254975|Charged Scorpid Vest|260|280|290|300|252598|1|252932|8170:6,15408:12,14341:1,7069:2|d6195:0
C|1254976|Supple Scorpid Helm|260|280|290|300|252597|1|252931|8170:11,15408:10,14341:1|d6006:0
C|1254977|Charged Scorpid Gauntlets|255|275|285|295|252596|1|252930|8170:4,15408:8,14341:1,7069:2|d1784:0
C|1254978|Supple Scorpid Belt|255|275|285|295|252595|1|252929|8170:9,15408:6,14341:1|d6198:0;d6199:0;d8581:0
C|1254979|Heavy Scorpid Boots|255|275|285|295|252594|1|252928|8170:6,15408:8,14341:1|d6004:0
C|1254980|Charged Scorpid Bracers|255|275|285|295|252593|1|252927|8170:2,15408:4,14341:1,7069:2|d6527:7.1
C|1254981|Supple Scorpid Shoulders|255|275|285|295|252592|1|252926|8170:9,15408:6,14341:1|d7115:0
C|1254982|Mender's Mail Belt|250|270|280|290|252591|1|252925|8170:12,8172:4,249428:10,8343:2,5500:8,249427:5|v248201;v256734;r2586:9000;r2587:9000
C|1254983|Skirmisher's Mail Belt|250|270|280|290|252590|1|252924|8170:12,8172:4,249428:10,8343:2,3864:8,249427:5|v248201;v256734;r2586:9000;r2587:9000
C|1254984|Skycaller's Mail Belt|250|270|280|290|252589|1|252923|8170:12,8172:4,249428:10,8343:2,7070:3,249427:5|v248201;v256734;r2586:9000;r2587:9000
C|1254985|Stalker's Mail Belt|250|270|280|290|252588|1|252922|8170:12,8172:4,249428:10,8343:2,7069:3,249427:5|v248201;v256734;r2586:9000;r2587:9000
C|1254986|Mender's Mail Gauntlets|250|255|255|255|252587|1|252921|4304:16,8172:2,5500:4|d7273:0
C|1254987|Skirmisher's Mail Gauntlets|250|255|255|255|252586|1|252920|4304:16,8172:2,3864:4|d2748:0
C|1254988|Skycaller's Mail Gauntlets|250|255|255|255|252585|1|252919|4304:16,8172:2,7070:2|i5
C|1254989|Stalker's Mail Gauntlets|250|255|255|255|252584|1|252918|4304:16,8172:2,7069:2|d9543:0
C|1254990|Charged Scorpid Shoulders|250|270|280|290|252583|1|252917|8170:4,15408:8,14341:1,7069:2|d950:0
C|1254991|Supple Scorpid Bracers|250|270|280|290|252582|1|252916|8170:7,15408:2,14341:1|d5262:0
C|1254992|Charged Scorpid Helm|240|260|270|280|252581|1|252915|8170:4,15408:6,14341:1,7069:2|d9318:0
C|1254993|Supple Scorpid Leggings|240|260|270|280|252580|1|252914|8170:9,15408:4,14341:1|d6505:0
C|1254994|Mender's Mail Sabatons|235|255|265|275|252579|1|252913|4304:16,8172:2,249428:8,8343:2,5500:6,249427:4|v248201;v256734;r2586:9000;r2587:9000
C|1254995|Skirmisher's Mail Sabatons|235|255|265|275|252578|1|252912|4304:16,8172:2,249428:8,8343:2,3864:6,249427:4|v248201;v256734;r2586:9000;r2587:9000
C|1254996|Skycaller's Mail Sabatons|235|255|265|275|252577|1|252911|4304:16,8172:2,249428:8,8343:2,7070:2,249427:4|v248201;v256734;r2586:9000;r2587:9000
C|1254997|Stalker's Mail Sabatons|235|255|265|275|252576|1|252910|4304:16,8172:2,249428:8,8343:2,7069:2,249427:4|v248201;v256734;r2586:9000;r2587:9000
C|1254998|Charged Scorpid Belt|230|250|260|270|252575|1|252909|8170:6,15408:6,14341:1|d5296:5
C|1254999|Supple Scorpid Boots|230|250|260|270|252574|1|252908|8170:12,15408:4,14341:1|d5471:0
C|1255000|Mender's Mail Bracers|225|220|230|240|252573|1|252907|4304:12,4236:4,249428:6,8343:2,5500:4,249427:3|v248201;v256734;r2586:9000;r2587:9000
C|1255001|Skirmisher's Mail Bracers|225|220|230|240|252572|1|252906|4304:12,4236:4,249428:6,8343:2,3864:4,249427:3|v248201;v256734;r2586:9000;r2587:9000
C|1255002|Skycaller's Mail Bracers|225|220|230|240|252571|1|252905|4304:12,4236:4,249428:6,8343:2,7070:1,249427:3|v248201;v256734;r2586:9000;r2587:9000
C|1255003|Stalker's Mail Bracers|225|220|230|240|252570|1|252904|4304:12,4236:4,249428:6,8343:2,7069:1,249427:3|v248201;v256734;r2586:9000;r2587:9000
C|1255004|Mender's Mail Shoulders|210|220|230|240|252569|1|252903|4304:10,4236:3,249428:4,4291:2,5500:3,249427:2|v248201;v256734;r2586:3000;r2587:3000
C|1255005|Skirmisher's Mail Shoulders|210|220|230|240|252568|1|252902|4304:10,4236:3,249428:4,4291:2,3864:3,249427:2|v248201;v256734;r2586:3000;r2587:3000
C|1255006|Skycaller's Mail Shoulders|210|220|230|240|252567|1|252901|4304:10,4236:3,249428:4,4291:2,7070:1,249427:2|v248201;v256734;r2586:3000;r2587:3000
C|1255007|Stalker's Mail Shoulders|210|220|230|240|252566|1|252900|4304:10,4236:3,249428:4,4291:2,7069:1,249427:2|v248201;v256734;r2586:3000;r2587:3000
C|1255008|Mender's Mail Boots|200|205|205|205|252565|1|252899|4234:8,4233:2,5500:2|i4
C|1255009|Skirmisher's Mail Boots|200|205|205|205|252564|1|252898|4234:8,4233:2,3864:2|d7357:0
C|1255010|Skycaller's Mail Boots|200|205|205|205|252563|1|252897|4234:8,4233:2,7070:2|i4
C|1255011|Stalker's Mail Boots|200|205|205|205|252562|1|252896|4234:8,4233:2,7069:2|i4
C|1255012|Ironfeather Leggings|300|320|330|340|252486|1|252895|8170:20,15420:120,1529:4,15407:2,14341:4,249429:10,248825:20|d9262:0
C|1255013|Warbear Helm|300|320|330|340|252485|1|252894|8170:20,15419:20,14341:4,15407:2,249429:10,248825:20|d11469:0
C|1255014|Timbermaw Tunic|300|320|330|340|252484|1|252893|12810:6,12804:20,12803:20,249429:10,15407:4,14341:10,248825:20|d258516:0
C|1255015|Dawn Armor|300|320|330|340|252483|1|252892|12810:6,12809:10,7080:20,249429:10,15407:4,14341:10,248825:20|d11443:0
C|1255016|Living Crown|300|320|330|340|252561|1|252891|8170:20,12803:20,7080:20,249429:10,15407:4,14341:10,248825:20|d11462:0
C|1255017|Blue Suede Hat|280|300|310|320|252482|1|252890|8170:16,14341:1,6260:4|d7440:1.1
C|1255018|Tooled Leather Pants|280|300|310|320|252560|1|252889|8170:18,14341:1,6261:1,15407:1|d7376:0
C|1255019|Blue Suede Bracers|275|295|305|315|252559|1|252888|8170:10,14341:1,6260:1|d7025:0
C|1255020|Tooled Leather Epaulets|275|295|305|315|252558|1|252887|8170:12,14341:1,6261:1,15407:1|d9777:0
C|1255021|Blue Suede Belt|270|290|300|310|252481|1|252886|8170:14,14341:1,6260:2|d7885:0
C|1255022|Tooled Leather Bracers|270|290|300|310|252557|1|252885|8170:10,14341:1,6261:1|d8534:0
C|1255023|Wicked Leather Shoulders|270|290|300|310|252556|1|252884|8170:12,14341:1,2325:1,15407:1|d8523:0
C|1255024|Blue Suede Armor|265|285|295|305|252480|1|252883|8170:14,15407:2,14341:2,6260:4,15415:6|q92817;d6005:0;r92:3000
C|1255025|Tooled Leather Crown|265|285|295|305|252555|1|252882|8170:14,14341:1,6261:1|d6520:0
C|1255026|Blue Suede Shoulders|260|280|290|300|252554|1|252881|8170:10,14341:1,6260:2|d1831:0
C|1255027|Tooled Leather Gauntlets|260|280|290|300|252553|1|252880|8170:10,14341:1,6261:1|d1809:0
C|1255028|Wicked Leather Boots|260|280|290|300|252479|1|252879|8170:10,14341:1,2325:1|d9878:0
C|1255029|Blue Suede Pants|255|275|285|295|252478|1|252878|8170:14,14341:1,6260:3,15407:1|d6557:0
C|1255030|Tooled Leather Armor|255|275|285|295|252552|1|252877|8170:16,14341:1,6261:3,15407:2,13423:6|v266901;q90854
C|1255031|Mender's Leather Waistguard|250|270|280|290|252477|1|252876|8170:12,8172:4,249428:10,8343:2,5500:8,249427:5|v248201;v256734;r2586:9000;r2587:9000
C|1255032|Skycaller's Leather Waistguard|250|270|280|290|252476|1|252875|8170:12,8172:4,249428:10,8343:2,7070:3,249427:5|v248201;v256734;r2586:9000;r2587:9000
C|1255033|Warden's Leather Waistguard|250|270|280|290|252475|1|252874|8170:12,8172:4,249428:10,8343:2,7067:3,249427:5|v248201;v256734;r2586:9000;r2587:9000
C|1255034|Skulker's Leather Waistguard|250|270|280|290|252474|1|252873|8170:12,8172:4,249428:10,8343:2,3182:8,249427:5|v248201;v256734;r2586:9000;r2587:9000
C|1255035|Prowler's Leather Waistguard|250|270|280|290|252473|1|252872|8170:12,8172:4,249428:10,8343:2,1529:8,249427:5|v248201;v256734;r2586:9000;r2587:9000
C|1255036|Mender's Leather Gauntlets|250|255|255|255|252551|1|252871|4304:16,8172:2,5500:4|i5
C|1255037|Skycaller's Leather Gauntlets|250|255|255|255|252550|1|252870|4304:16,8172:2,7070:2|d13282:0
C|1255038|Warden's Leather Gauntlets|250|255|255|255|252549|1|252869|4304:16,8172:2,7067:2|d8580:0
C|1255039|Skulker's Leather Gauntlets|250|255|255|255|252548|1|252868|4304:16,8172:2,3182:4|d5709:0
C|1255040|Prowler's Leather Gauntlets|250|255|255|255|252547|1|252867|4304:16,8172:2,1529:4|i5
C|1255041|Blue Suede Gloves|240|260|270|280|252546|1|252866|8170:8,14341:1,6260:1|d7153:2.9
C|1255042|Tooled Leather Boots|240|260|270|280|252545|1|252865|8170:8,14341:1,6261:1|d7158:0
C|1255043|Mender's Leather Boots|235|255|265|275|252472|1|252864|4304:16,8172:2,249428:8,8343:2,5500:6,249427:4|v248201;v256734;r2586:9000;r2587:9000
C|1255044|Skycaller's Leather Boots|235|255|265|275|252471|1|252863|4304:16,8172:2,249428:8,8343:2,7070:2,249427:4|v248201;v256734;r2586:9000;r2587:9000
C|1255045|Warden's Leather Boots|235|255|265|275|252470|1|252862|4304:16,8172:2,249428:8,8343:2,7067:2,249427:4|v248201;v256734;r2586:9000;r2587:9000
C|1255046|Skulker's Leather Boots|235|255|265|275|252469|1|252861|4304:16,8172:2,249428:8,8343:2,3182:6,249427:4|v248201;v256734;r2586:9000;r2587:9000
C|1255047|Prowler's Leather Boots|235|255|265|275|252468|1|252860|4304:16,8172:2,249428:8,8343:2,1529:6,249427:4|v248201;v256734;r2586:9000;r2587:9000
C|1255048|Blue Suede Shoes|235|255|265|275|252467|1|252859|8170:8,14341:1,6260:1|d5846:0
C|1255049|Tooled Leather Belt|235|255|265|275|252544|1|252858|8170:8,14341:1,6261:1|d6116:0
C|1255050|Mender's Leather Bracers|225|245|255|265|252543|1|252857|4304:12,4236:4,249428:6,8343:2,5500:4,249427:3|v248201;v256734;r2586:9000;r2587:9000
C|1255051|Skycaller's Leather Bracers|225|245|255|265|252542|1|252856|4304:12,4236:4,249428:6,8343:2,7070:2,249427:3|v248201;v256734;r2586:9000;r2587:9000
C|1255052|Warden's Leather Bracers|225|245|255|265|252541|1|252855|4304:12,4236:4,249428:6,8343:2,7067:2,249427:3|v248201;v256734;r2586:9000;r2587:9000
C|1255053|Skulker's Leather Bracers|225|245|255|265|252540|1|252854|4304:12,4236:4,249428:6,8343:2,3182:4,249427:3|v248201;v256734;r2586:9000;r2587:9000
C|1255054|Prowler's Leather Bracers|225|245|255|265|252539|1|252853|4304:12,4236:4,249428:6,8343:2,1529:4,249427:3|v248201;v256734;r2586:9000;r2587:9000
C|1255055|Mender's Leather Shoulders|210|230|240|250|252538|1|252852|4304:10,4236:3,249428:4,4291:2,5500:3,249427:2|v248201;v256734;r2586:3000;r2587:3000
C|1255056|Skycaller's Leather Shoulders|210|230|240|250|252537|1|252851|4304:10,4236:3,249428:4,4291:2,7070:1,249427:2|v248201;v256734;r2586:3000;r2587:3000
C|1255057|Warden's Leather Shoulders|210|230|240|250|252536|1|252850|4304:10,4236:3,249428:4,4291:2,7067:1,249427:2|v248201;v256734;r2586:3000;r2587:3000
C|1255058|Skulker's Leather Shoulders|210|230|240|250|252535|1|252849|4304:10,4236:3,249428:4,4291:2,3182:3,249427:2|v248201;v256734;r2586:3000;r2587:3000
C|1255059|Prowler's Leather Shoulders|210|230|240|250|252534|1|252848|4304:10,4236:3,249428:4,4291:2,1529:3,249427:2|v248201;v256734;r2586:3000;r2587:3000
C|1255060|Mender's Leather Shoes|200|205|205|205|252533|1|252847|4234:8,4233:2,5500:2|d4542:7.7
C|1255061|Skycaller's Leather Shoes|200|205|205|205|252532|1|252846|4234:8,4233:2,7070:2|d3977:8.3
C|1255062|Warden's Leather Shoes|200|205|205|205|252466|1|252845|4234:8,4233:2,7067:2|d6907:0;d3975:0;d3976:0
C|1255063|Skulker's Leather Shoes|200|205|205|205|252531|1|252844|4234:8,4233:2,3182:2|i4
C|1255064|Prowler's Leather Shoes|200|205|205|205|252465|1|252843|4234:8,4233:2,1529:2|d7357:0
C|1255065|Mender's Leather Gloves|175|195|205|215|252530|1|252842|4234:16,4236:2,249428:2,4291:2,5500:2,249427:1|v248201;v256734;r2586:3000;r2587:3000
C|1255066|Skycaller's Leather Gloves|175|195|205|215|252529|1|252841|4234:16,4236:2,249428:2,4291:2,7070:1,249427:1|v248201;v256734;r2586:3000;r2587:3000
C|1255067|Skirmisher's Leather Gloves|175|195|205|215|252528|1|252840|4234:16,4236:2,249428:2,4291:2,3864:2,249427:1|v248201;v256734;r2586:3000;r2587:3000
C|1255068|Warden's Leather Gloves|175|195|205|215|252527|1|252839|4234:16,4236:2,249428:2,4291:2,7067:1,249427:1|v248201;v256734;r2586:3000;r2587:3000
C|1255069|Stalker's Leather Gloves|175|195|205|215|252526|1|252838|4234:16,4236:2,249428:2,4291:2,7069:1,249427:1|v248201;v256734;r2586:3000;r2587:3000
C|1255070|Skulker's Leather Gloves|175|195|205|215|252525|1|252837|4234:16,4236:2,249428:2,4291:2,3182:2,249427:1|v248201;v256734;r2586:3000;r2587:3000
C|1255071|Prowler's Leather Gloves|175|195|205|215|252524|1|252836|4234:16,4236:2,249428:2,4291:2,1529:2,249427:1|v248201;v256734;r2586:3000;r2587:3000
C|1255073|Forceful Thick Armor Kit|185|205|215|225|252463|1|252834|8173:1,11137:2,3391:2|v248201;v256734;r2586:3000;r2587:3000
C|1255074|Mystic Thick Armor Kit|185|205|215|225|252462|1|252833|8173:1,11137:2,3827:2|v253139;v253140;q92817;r92:3000;d253139:0
C|1255075|Mender's Leather Belt|150|155|155|155|252523|1|252832|4234:8,4233:2,5500:1|t2000:150;v258306
C|1255076|Skycaller's Leather Belt|150|155|155|155|252522|1|252831|4234:8,4233:2,7070:1|t2000:150;v258306
C|1255077|Skirmisher's Leather Belt|150|155|155|155|252461|1|252830|4234:8,4233:2,3864:1|t2000:150;v258306
C|1255078|Warden's Leather Belt|150|155|155|155|252460|1|252829|4234:8,4233:2,7067:1|t2000:150;v258306
C|1255079|Stalker's Leather Belt|150|155|155|155|252521|1|252828|4234:8,4233:2,7069:1|t2000:150;v258306
C|1255080|Skulker's Leather Belt|150|155|155|155|252520|1|252827|4234:8,4233:2,3182:1|t2000:150;v258306
C|1255081|Prowler's Leather Belt|150|155|155|155|252459|1|252826|4234:8,4233:2,1529:1|t2000:150;v258306
C|1255082|Wisdom's Leather Leggings|125|150|160|170|252519|1|252825|2319:12,4233:4,249427:8,2321:3,5498:8|v248201;v256734;d1666:0
C|1255083|Stormrider's Leather Kilt|125|150|160|170|252518|1|252824|2319:12,4233:4,249427:8,2321:3,249409:1|v248201;v256734;d4829:0;d1716:0
C|1255084|Totemic Leather Leggings|125|150|160|170|252458|1|252823|2319:12,4233:4,249427:8,2321:3,249410:4|v248201;v256734;d4832:0
C|1255085|Defender's Leather Kilt|125|150|160|170|252457|1|252822|2319:12,4233:4,249427:8,2321:3,2458:8|v248201;v256734;d4832:0;d4543:0
C|1255086|Trapper's Leather Legguards|125|150|160|170|252517|1|252821|2319:12,4233:4,249427:8,2321:3,6470:8|v248201;v256734;d4420:0;d1663:0
C|1255087|Brawler's Leather Legguards|125|150|160|170|252516|1|252820|2319:12,4233:4,249427:8,2321:3,1210:8|v248201;v256734;d4424:0;d1663:0
C|1255088|Wisdom's Leather Helm|125|130|130|130|252515|1|252819|2319:12,4233:2,5498:3|i3
C|1255089|Stormrider's Leather Helm|125|130|130|130|252514|1|252818|2319:12,4233:2,249409:1|i3
C|1255090|Totemic Leather Helm|125|130|130|130|252456|1|252817|2319:12,4233:2,249410:3|i3
C|1255091|Defender's Leather Helm|125|130|130|130|252455|1|252816|2319:12,4233:2,2458:3|i3
C|1255092|Trapper's Leather Helm|125|130|130|130|252513|1|252815|2319:12,4233:2,6470:3|d4829:0
C|1255093|Brawler's Leather Helm|125|130|130|130|252512|1|252814|2319:12,4233:2,1210:3|i3
C|1255095|Forceful Heavy Armor Kit|135|155|165|175|252453|1|252812|4265:1,11083:2,6662:2|v3005;v4225;v7854
C|1255096|Mystic Heavy Armor Kit|135|155|165|175|252452|1|252811|4265:1,11083:2,3385:2|v3005;v4225;v7854
C|1255097|Wisdom's Leather Tunic|110|135|147|160|252511|1|252810|2319:10,4233:3,249427:6,2321:3,5498:6|v248201;v256734
C|1255098|Stormrider's Leather Tunic|110|135|147|160|252510|1|252809|2319:10,4233:3,249427:6,2321:3,249409:1|v248201;v256734
C|1255099|Totemic Leather Tunic|110|135|147|160|252451|1|252808|2319:10,4233:3,249427:6,2321:3,249410:3|v248201;v256734
C|1255100|Defender's Leather Tunic|110|135|147|160|252450|1|252807|2319:10,4233:3,249427:6,2321:3,2458:6|v248201;v256734
C|1255101|Trapper's Leather Tunic|110|135|147|160|252509|1|252806|2319:10,4233:3,249427:6,2321:3,6470:6|v248201;v256734
C|1255102|Brawler's Leather Tunic|110|135|147|160|252508|1|252805|2319:10,4233:3,249427:6,2321:3,1210:6|v248201;v256734
C|1255103|Hillman's Leather Boots|110|135|147|160|252449|1|252804|4233:1,2319:6,2321:1|x
C|1255104|Wisdom's Leather Hood|100|125|137|150|252507|1|252803|2319:8,4233:2,249427:4,2321:2,5498:4|v248201;v256734;d639:0
C|1255105|Stormrider's Leather Hood|100|125|137|150|252506|1|252802|2319:8,4233:2,249427:4,2321:2,249409:1|v248201;v256734
C|1255106|Totemic Leather Hood|100|125|137|150|252448|1|252801|2319:8,4233:2,249427:4,2321:2,249410:2|v248201;v256734;d4887:0;d639:0
C|1255107|Defender's Leather Hood|100|125|137|150|252447|1|252800|2319:8,4233:2,249427:4,2321:2,2458:4|v248201;v256734;d639:0
C|1255108|Trapper's Leather Hood|100|125|137|150|252505|1|252799|2319:8,4233:2,249427:4,2321:2,6470:4|v248201;v256734;d639:0
C|1255109|Brawler's Leather Hood|100|125|137|150|252504|1|252798|2319:8,4233:2,249427:4,2321:2,1210:4|v248201;v256734;d4831:0
C|1255110|Wisdom's Leather Pants|100|105|105|105|252503|1|252797|2319:8,4231:4,5498:2|i2
C|1255111|Stormrider's Leather Pants|100|105|105|105|252502|1|252796|2319:8,4231:4,249409:1|i2
C|1255112|Totemic Leather Pants|100|105|105|105|252446|1|252795|2319:8,4231:4,249410:2|i2
C|1255113|Defender's Leather Pants|100|105|105|105|252445|1|252794|2319:8,4231:4,2458:2|i2
C|1255114|Trapper's Leather Pants|100|105|105|105|252501|1|252793|2319:8,4231:4,6470:2|d639:0
C|1255115|Brawler's Leather Pants|100|105|105|105|252500|1|252792|2319:8,4231:4,1210:2|d3670:0
C|1255116|Wisdom's Leather Boots|85|110|122|135|252444|1|252791|2318:14,4231:4,249427:3,2321:1,5498:3|v248201;v256734
C|1255117|Stormrider's Leather Boots|85|110|122|135|252443|1|252790|2318:14,4231:4,249427:3,2321:1,249409:1|v248201;v256734
C|1255118|Totemic Leather Boots|85|110|122|135|252442|1|252789|2318:14,4231:4,249427:3,2321:1,249410:2|v248201;v256734
C|1255119|Defender's Leather Boots|85|110|122|135|252441|1|252788|2318:14,4231:4,249427:3,2321:1,2458:3|v248201;v256734
C|1255120|Trapper's Leather Boots|85|110|122|135|252440|1|252787|2318:14,4231:4,249427:3,2321:1,6470:3|v248201;v256734
C|1255121|Brawler's Leather Boots|85|110|122|135|252439|1|252786|2318:14,4231:4,249427:3,2321:1,1210:3|v248201;v256734
C|1255123|Forceful Medium Armor Kit|80|95|102|110|252437|1|252784|2313:1,10940:2,2454:2|v3005;v3366;v4225;v5565;v4589;v5128;v7854
C|1255124|Mystic Medium Armor Kit|80|95|102|110|252436|1|252783|2313:1,10940:2,2455:2|v3005;v3366;v4225;v5565;v4589;v5128;v7854
C|1255125|Wisdom's Leather Gloves|75|100|112|125|252499|1|252782|2318:12,4231:3,249427:2,2321:1,5498:2|v248201;v256734
C|1255126|Stormrider's Leather Gloves|75|100|112|125|252498|1|252781|2318:12,4231:3,249427:2,2321:1,249409:1|v248201;v256734;d11517:0;d5912:0;d646:0
C|1255127|Totemic Leather Gloves|75|100|112|125|252497|1|252780|2318:12,4231:3,249427:2,2321:1,249410:1|v248201;v256734;d11519:0
C|1255128|Defender's Leather Gloves|75|100|112|125|252496|1|252779|2318:12,4231:3,249427:2,2321:1,2458:2|v248201;v256734
C|1255129|Trapper's Leather Gloves|75|100|112|125|252495|1|252778|2318:12,4231:3,249427:2,2321:1,6470:2|v248201;v256734
C|1255130|Brawler's Leather Gloves|75|100|112|125|252494|1|252777|2318:12,4231:3,249427:2,2321:1,1210:2|v248201;v256734;d1763:0
C|1255131|Wisdom's Leather Armor|75|80|80|80|252493|1|252776|2318:16,4231:2,5498:1|d11517:8.3
C|1255132|Stormrider's Leather Armor|75|80|80|80|252492|1|252775|2318:16,4231:2,249409:1|d3864:0
C|1255133|Totemic Leather Armor|75|80|80|80|252435|1|252774|2318:16,4231:2,249410:1|d647:0
C|1255134|Defender's Leather Armor|75|80|80|80|252434|1|252773|2318:16,4231:2,2458:1|d11517:8.3
C|1255135|Trapper's Leather Armor|75|80|80|80|252491|1|252772|2318:16,4231:2,6470:1|d11518:8.3
C|1255136|Brawler's Leather Armor|75|80|80|80|252490|1|252771|2318:16,4231:2,1210:1|d11519:8.3
C|1255137|Wisdom's Leather Belt|60|90|105|120|252433|1|252770|2318:10,4231:2,249427:2,2320:1,5498:1|v248201;v256734
C|1255138|Stormrider's Leather Belt|60|90|105|120|252432|1|252769|2318:10,4231:2,249427:2,2320:1,249409:1|v248201;v256734
C|1255139|Totemic Leather Belt|60|90|105|120|252431|1|252768|2318:10,4231:2,249427:2,2320:1,249410:1|v248201;v256734
C|1255140|Defender's Leather Belt|60|90|105|120|252430|1|252767|2318:10,4231:2,249427:2,2320:1,2458:1|v248201;v256734
C|1255141|Trapper's Leather Belt|60|90|105|120|252429|1|252766|2318:10,4231:2,249427:2,2320:1,6470:1|v248201;v256734
C|1255142|Brawler's Leather Belt|60|90|105|120|252428|1|252765|2318:10,4231:2,249427:2,2320:1,1210:1|v248201;v256734
C|1255143|Moonglow Boots|35|40|40|40|252427|1|252764|2318:12,4231:2,5498:1|t500:75;v258306
C|1255144|Murloc Scale Shoes|35|40|40|40|252426|1|252763|2318:12,4231:2,5784:4|t500:75;v258306
C|1255145|Dark Leather Boots|35|40|40|40|252425|1|252762|2318:24,4231:2,4340:1|t500:75;v258306
C|1255146|Black Whelp Slippers|35|40|40|40|252424|1|252761|2318:12,4231:2,7286:2|t500:75;v258306
C|1263031|Tanning Rack|125|125|125|125|279941|1|273096|2319:5,2321:3,4470:2|d3886:0
C|1263079|Sewing Machine|300|300|300|300|279945|1|273121|273130:1,8170:5,14341:1|d10432:0
C|1277783|Drums of Glory|300|315|315|315|266149|1|266136|266142:1,15407:12,8170:48|x
C|1292920|Grovekeeper Trousers|300|320|325|330|273884|1|273952|274030:5,15407:4,248825:24,14341:8|v264797
C|1292921|Grovekeeper Grips|300|320|325|330|273885|1|273953|274030:3,15407:2,248825:18,14341:8|v264797
C|1292923|Grovekeeper Shoulderpads|300|320|325|330|273886|1|273954|274030:3,15407:2,248825:18,14341:8|v264797
C|1292924|Grovekeeper Stompers|300|320|325|330|273887|1|273955|274030:3,15407:2,248825:18,14341:8|v264797
C|1292925|Grovekeeper Kilt|300|320|325|330|273888|1|273956|274030:5,15407:4,248825:24,14341:8|v264797
C|1292926|Grovekeeper Mitts|300|320|325|330|273889|1|273957|274030:3,15407:2,248825:18,14341:8|v264797
C|1292927|Grovekeeper Mantle|300|320|325|330|273890|1|273958|274030:3,15407:2,248825:18,14341:8|v264797
C|1292928|Grovekeeper Sandals|300|320|325|330|273891|1|273959|274030:3,15407:2,248825:18,14341:8|v264797
C|1292929|Grovekeeper Legguards|300|320|325|330|273892|1|273960|274030:5,15407:4,248825:24,14341:8|v264797
C|1292930|Grovekeeper Handguards|300|320|325|330|273893|1|273961|274030:3,15407:2,248825:18,14341:8|v264797
C|1292931|Grovekeeper Pauldrons|300|320|325|330|273894|1|273962|274030:3,15407:2,248825:18,14341:8|v264797
C|1292932|Grovekeeper Boots|300|320|325|330|273895|1|273963|274030:3,15407:2,248825:18,14341:8|v264797
C|1292933|Grovekeeper Leggings|300|320|325|330|273896|1|273964|274030:5,15407:4,248825:24,14341:8|v264797
C|1292934|Grovekeeper Gauntlets|300|320|325|330|273897|1|273965|274030:3,15407:2,248825:18,14341:8|v264797
C|1292935|Grovekeeper Spaulders|300|320|325|330|273898|1|273966|274030:3,15407:2,248825:18,14341:8|v264797
C|1292936|Grovekeeper Treads|300|320|325|330|273899|1|273967|274030:3,15407:2,248825:18,14341:8|v264797
C|1292937|Wildstalker's Legguards|300|320|325|330|273900|1|273968|274030:5,15407:4,248825:24,14341:8|v264797
C|1292938|Wildstalker's Gauntlets|300|320|325|330|273901|1|273969|274030:3,15407:2,248825:18,14341:8|v264797
C|1292939|Wildstalker's Spaulders|300|320|325|330|273902|1|273970|274030:3,15407:2,248825:18,14341:8|v264797
C|1292940|Wildstalker's Greaves|300|320|325|330|273903|1|273971|274030:3,15407:2,248825:18,14341:8|v264797
C|1292965|Grimstitch Pants|300|320|325|330|273928|1|273996|274030:5,15407:4,248825:24,14341:8|v264797
C|1292966|Grimstitch Gloves|300|320|325|330|273929|1|273997|274030:3,15407:2,248825:18,14341:8|v264797
C|1292967|Grimstitch Spaulders|300|320|325|330|273930|1|273998|274030:3,15407:2,248825:18,14341:8|v264797
C|1292968|Grimstitch Boots|300|320|325|330|273931|1|273999|274030:3,15407:2,248825:18,14341:8|v264797
C|1292969|Spiritcaller Leggings|300|320|325|330|273932|1|274000|274030:5,15407:4,248825:24,14341:8|v264797
C|1292970|Spiritcaller Grips|300|320|325|330|273933|1|274001|274030:3,15407:2,248825:18,14341:8|v264797
C|1292971|Spiritcaller Spaulders|300|320|325|330|273934|1|274002|274030:3,15407:2,248825:18,14341:8|v264797
C|1292972|Spiritcaller Treads|300|320|325|330|273935|1|274003|274030:3,15407:2,248825:18,14341:8|v264797
C|1292973|Spiritcaller Pants|300|320|325|330|273936|1|274004|274030:5,15407:4,248825:24,14341:8|v264797
C|1292974|Spiritcaller Gauntlets|300|320|325|330|273937|1|274005|274030:3,15407:2,248825:18,14341:8|v264797
C|1292975|Spiritcaller Epaulets|300|320|325|330|273938|1|274006|274030:3,15407:2,248825:18,14341:8|v264797
C|1292976|Spiritcaller Greaves|300|320|325|330|273939|1|274007|274030:3,15407:2,248825:18,14341:8|v264797
C|1294289|Centaur Hoofwarmers|165|170|175|180|274490|1|274491|4304:12,8343:2|v253139;v253140;d253139:0
C|1297126|Bileblister Claws|285|290|292|295|275610|1|275586|8170:12,12810:3,7082:3,14341:6|r609:3000;v15293;d15293:0
C|1297127|Bileblister Girdle|290|295|297|300|275611|1|275587|8170:18,12810:3,7082:3,14341:6|r609:9000;v15293;d15293:0
C|1297128|Bileblister Boots|295|295|297|300|275612|1|275588|8170:15,12810:3,7082:3,14341:6|r609:9000;v15293;d15293:0
C|1297129|Hivethrasher's Claws|285|290|292|295|275613|1|275589|8170:12,12810:3,7076:3,14341:6|r609:3000;v15293;d15293:0
C|1297130|Hivethrasher's Girdle|290|295|297|300|275614|1|275590|8170:18,12810:3,7076:3,14341:6|r609:9000;v15293;d15293:0
C|1297131|Hivethrasher's Boots|295|295|297|300|275615|1|275591|8170:15,12810:3,7076:3,14341:6|r609:9000;v15293;d15293:0
C|1297132|Scalegut Clenchers|285|290|292|295|275616|1|275592|15408:5,12810:3,7078:3,14341:6|r609:3000;v15293;d15293:0
C|1297133|Scalegut Belt|290|295|297|300|275617|1|275593|15408:7,12810:3,7078:3,14341:6|r609:9000;v15293;d15293:0
C|1297134|Scalegut Treaders|295|295|297|300|275618|1|275594|15408:6,12810:3,7078:3,14341:6|r609:9000;v15293;d15293:0
C|1297135|Broodwatcher's Clenchers|285|290|292|295|275619|1|275595|15408:5,12810:3,7080:3,14341:6|r609:3000;v15293;d15293:0
C|1297136|Broodwatcher's Belt|290|295|297|300|275620|1|275596|15408:7,12810:3,7080:3,14341:6|r609:9000;v15293;d15293:0
C|1297137|Broodwatcher's Treaders|295|295|297|300|275621|1|275597|15408:6,12810:3,7080:3,14341:6|r609:9000;v15293;d15293:0
C|1299914|Spiritcaller Kilt|300|320|325|330|276538|1|276542|274030:5,15407:4,248825:24,14341:8|v264797
C|1299915|Spiritcaller Gloves|300|320|325|330|276539|1|276543|274030:3,15407:2,248825:18,14341:8|v264797
C|1299916|Spiritcaller Mantle|300|320|325|330|276540|1|276544|274030:3,15407:2,248825:18,14341:8|v264797
C|1299917|Spiritcaller Boots|300|320|325|330|276541|1|276545|274030:3,15407:2,248825:18,14341:8|v264797
C|1301427|Cloudy Gustwoven Harness|60|65|67|70|276998|1|276934|2318:7,4231:1,2320:2|r2758:9000;v254151
C|1301428|Cloudy Gustwoven Bracers|50|55|57|60|276999|1|276935|2318:4,2320:3|r2758:3000;v254151
C|1301429|Cloudy Gustwoven Gloves|55|60|62|65|277000|1|276936|2318:6,2320:4|r2758:3000;v254151
C|1301430|Cloudy Gustwoven Belt|50|55|57|60|277001|1|276937|2318:5,2320:3|r2758:3000;v254151
C|1301431|Cloudy Gustwoven Trousers|60|65|67|70|277002|1|276938|2318:7,2320:2|r2758:9000;v254151
C|1301432|Cloudy Gustwoven Boots|55|60|62|65|277003|1|276939|2318:6,2320:3|r2758:3000;v254151
C|1301433|Cloudy Windraveled Jerkin|60|65|67|70|277004|1|276940|2318:7,4231:1,2320:2|r2758:9000;v254151
C|1301434|Cloudy Windraveled Armguards|50|55|57|60|277005|1|276941|2318:4,2320:3|r2758:3000;v254151
C|1301435|Cloudy Windraveled Mitts|55|60|62|65|277006|1|276942|2318:6,2320:4|r2758:3000;v254151
C|1301436|Cloudy Windraveled Strap|50|55|57|60|277007|1|276943|2318:5,2320:3|r2758:3000;v254151
C|1301437|Cloudy Windraveled Pants|60|65|67|70|277008|1|276944|2318:7,2320:2|r2758:9000;v254151
C|1301438|Cloudy Windraveled Footwraps|55|60|62|65|277009|1|276945|2318:6,2320:3|r2758:3000;v254151
C|1301451|Azure Gustwoven Harness|60|65|67|70|277022|1|276958|2318:7,4231:1,2320:2|r2758:9000;v254151
C|1301452|Azure Gustwoven Bracers|50|55|57|60|277023|1|276959|2318:4,2320:3|r2758:3000;v254151
C|1301453|Azure Gustwoven Gloves|55|60|62|65|277024|1|276960|2318:6,2320:4|r2758:3000;v254151
C|1301454|Azure Gustwoven Belt|50|55|57|60|277025|1|276961|2318:5,2320:3|r2758:3000;v254151
C|1301455|Azure Gustwoven Trousers|60|65|67|70|277026|1|276962|2318:7,2320:2|r2758:9000;v254151
C|1301456|Azure Gustwoven Boots|55|60|62|65|277027|1|276963|2318:6,2320:3|r2758:3000;v254151
C|1301457|Azure Windraveled Jerkin|60|65|67|70|277028|1|276964|2318:7,4231:1,2320:2|r2758:9000;v254151
C|1301458|Azure Windraveled Armguards|50|55|57|60|277029|1|276965|2318:4,2320:3|r2758:3000;v254151
C|1301459|Azure Windraveled Mitts|55|60|62|65|277030|1|276966|2318:6,2320:4|r2758:3000;v254151
C|1301460|Azure Windraveled Strap|50|55|57|60|277031|1|276967|2318:5,2320:3|r2758:3000;v254151
C|1301461|Azure Windraveled Pants|60|65|67|70|277032|1|276968|2318:7,2320:2|r2758:9000;v254151
C|1301462|Azure Windraveled Footwraps|55|60|62|65|277033|1|276969|2318:6,2320:3|r2758:3000;v254151
C|1301528|Cloudy Gustwoven Hood|175|185|187|190|277042|1|276978|4234:15,4236:3,8343:1,2324:8|r2787:3000;v264078
C|1301529|Cloudy Gustwoven Spaulders|175|185|187|190|277043|1|276979|4234:12,4236:2,8343:1,2324:6|r2787:3000;v264078
C|1301530|Cloudy Windraveled Cover|175|185|187|190|277044|1|276980|4234:15,4236:3,8343:1,2324:8|r2787:3000;v264078
C|1301531|Cloudy Windraveled Drapes|175|185|187|190|277045|1|276981|4234:12,4236:2,8343:1,2324:6|r2787:3000;v264078
C|1301536|Azure Gustwoven Hood|175|185|187|190|277050|1|276986|4234:15,4236:3,8343:1,6260:4|r2740:3000;v32287;d32287:0
C|1301537|Azure Gustwoven Spaulders|175|185|187|190|277051|1|276987|4234:12,4236:2,8343:1,6260:3|r2740:3000;v32287;d32287:0
C|1301538|Azure Windraveled Cover|175|185|187|190|277052|1|276988|4234:15,4236:3,8343:1,6260:4|r2740:3000;v32287;d32287:0
C|1301539|Azure Windraveled Drapes|175|185|187|190|277053|1|276989|4234:12,4236:2,8343:1,6260:3|r2740:3000;v32287;d32287:0
C|1302604|Light Leather Reagent Bag|30|40|45|50|277715|1|277716|2318:8,4231:1,2320:3|v4225;q96875
C|1306526|Elderwild Waistcord|300|310|317|325|279252|1|279301|274030:2,248824:1,248825:12|d271418:0
C|1306527|Outlaw's Collar|300|310|317|325|279253|1|279302|274030:3,248824:2,248825:22|x
C|1306528|Elderwild Pants|300|310|317|325|279254|1|279303|274030:3,248824:2,248825:18|x
C|1306529|Eternity Pauldrons|300|310|317|325|279255|1|279304|274030:2,248824:1,248825:12|x
C|1306530|Tranquil Wristguards|300|310|317|325|279256|1|279305|274030:1,248824:1,248825:10|x
C|1306531|Mourning Handguards|300|310|317|325|279257|1|279306|274030:2,248824:1,248825:12|x
C|1306532|Wild Leather Armor Kit|300|310|317|325|279258|1|279307|248825:22,14341:3|x
A|1|15|2152|14
A|15|29|2152|14
A|29|43|2152|18
A|43|56|3816|14
A|56|66|3756|10
A|66|75|3756|10
A|75|86|3817|11
A|86|97|3817|14
A|97|108|2167|13
A|108|117|3768|9
A|117|125|3768|8
A|125|140|3818|17
A|140|150|3780|11
A|150|165|7151|15
A|165|180|7156|15
A|180|191|10507|11
A|191|202|10507|12
A|202|213|10507|19
A|213|225|10548|12
A|225|235|19058|14
A|235|245|10558|21
A|245|255|19049|10
A|255|265|19049|14
A|265|277|19082|12
A|277|289|19082|13
A|289|300|19082|22
H|1|15|2152|14
H|15|29|2152|14
H|29|43|2152|18
H|43|56|3816|14
H|56|66|3756|10
H|66|75|3756|10
H|75|86|3817|11
H|86|97|3817|14
H|97|108|2167|13
H|108|117|3768|9
H|117|125|3768|8
H|125|140|3818|17
H|140|150|3780|11
H|150|165|7151|15
H|165|180|7156|15
H|180|191|10507|11
H|191|202|10507|12
H|202|213|10507|19
H|213|225|10548|12
H|225|235|19058|14
H|235|250|19049|15
H|250|265|19049|19
H|265|277|19082|12
H|277|289|19082|13
H|289|300|19082|22
]==]
local N = NR.profNotes or { pack = ",", way = "", bound = "," }
NR.profNotes = N
N.way = N.way .. "\nI|22682|xLies on the ground/Inside Naxxramas"
N.bound = N.bound .. "5786,5787,5788,5789,15730,18252,18514,18515,18516,215367,252777,252780,252781,252798,252799,252800,252801,252803,252820,252821,252822,252823,252824,252825,252833,252883,266136,274491,275586,275587,275588,275589,275590,275591,275592,275593,275594,275595,275596,275597,276986,276987,276988,276989,279301,279302,279303,279304,279305,279306,279307,"
