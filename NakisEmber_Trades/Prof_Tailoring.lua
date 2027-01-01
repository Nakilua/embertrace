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
NR.profData[197] = [==[
R|1,75,Apprentice,0;50,150,Journeyman,10;125,225,Expert,20;200,300,Artisan,35
V|2320:10,2321:100,2324:25,2325:1000,2604:50,2605:100,4291:500,4340:350,4341:500,4342:2500,4470:38,6260:50,8343:2000,10290:2500,14341:5000
W|118=4;814=4;929=4;1210=5;1529=9;2455=4;2592=1.1;2842=5;2996=2;2997=3.3;3182=4;3383=4;3577=6;3824=4;3827=4;3829=4;3864=10;4234=1.3;4304=1.6;4305=4;4306=1.2;4337=4;4338=1.7;4339=4;4589=4;5498=5;5500=10;6037=7;6048=4;6261=4;6371=4;7067=4;7068=4;7069=4;7070=4;7071=4;7072=4;7076=14;7077=8;7078=14;7079=4;7080=14;7082=14;7910=14;7971=14;7972=4;8153=12;8170=2;9210=4;10285=4;10286=4;11040=4;11134=1.5;11137=1.4;11176=1.7;11178=9;12360=60;12364=12;12662=12;12800=12;12803=14;12804=4;12808=14;12809=12;12810=4;12811=12;12938=4;13468=60;13926=12;14047=2;14048=4;14227=4;14256=4;14342=40;14343=6;14344=10;15407=4;16203=4;17010=40;17011=40;17012=4;18240=12;19726=12;20520=12;22682=40;213378=12;249391=12;249409=12;249427=12;249428=12;249429=12;249430=12;249431=12;266143=90;273131=12;274030=90
I|118=Minor Healing Potion
I|814=Flask of Oil
I|929=Healing Potion
I|1210=Shadowgem
I|1529=Jade
I|2318=Light Leather
I|2319=Medium Leather
I|2320=Coarse Thread
I|2321=Fine Thread
I|2324=Bleach
I|2325=Black Dye
I|2455=Minor Mana Potion
I|2589=Linen Cloth
I|2592=Wool Cloth
I|2604=Red Dye
I|2605=Green Dye
I|2842=Silver Bar
I|2996=Bolt of Linen Cloth
I|2997=Bolt of Woolen Cloth
I|3182=Spider's Silk
I|3383=Elixir of Wisdom
I|3577=Gold Bar
I|3824=Shadow Oil
I|3827=Mana Potion
I|3829=Frost Oil
I|3864=Citrine
I|4234=Heavy Leather
I|4291=Silken Thread
I|4304=Thick Leather
I|4305=Bolt of Silk Cloth
I|4306=Silk Cloth
I|4337=Thick Spider's Silk
I|4338=Mageweave Cloth
I|4339=Bolt of Mageweave
I|4340=Gray Dye
I|4341=Yellow Dye
I|4342=Purple Dye
I|4470=Simple Wood
I|4589=Long Elegant Feather
I|4625=Firebloom
I|5498=Small Lustrous Pearl
I|5500=Iridescent Pearl
I|6037=Truesilver Bar
I|6048=Shadow Protection Potion
I|6260=Blue Dye
I|6261=Orange Dye
I|6371=Fire Oil
I|7067=Elemental Earth
I|7068=Elemental Fire
I|7069=Elemental Air
I|7070=Elemental Water
I|7071=Iron Buckle
I|7072=Naga Scale
I|7076=Essence of Earth
I|7077=Heart of Fire
I|7078=Essence of Fire
I|7079=Globe of Water
I|7080=Essence of Water
I|7082=Essence of Air
I|7910=Star Ruby
I|7971=Black Pearl
I|7972=Ichor of Undeath
I|8153=Wildvine
I|8170=Rugged Leather
I|8343=Heavy Silken Thread
I|8831=Purple Lotus
I|9210=Ghost Dye
I|10008=White Bandit Mask
I|10285=Shadow Silk
I|10286=Heart of the Wild
I|10290=Pink Dye
I|11040=Morrowgrain
I|11134=Lesser Mystic Essence
I|11137=Vision Dust
I|11176=Dream Dust
I|11178=Large Radiant Shard
I|12360=Arcanite Bar
I|12364=Huge Emerald
I|12662=Demonic Rune
I|12800=Azerothian Diamond
I|12803=Living Essence
I|12804=Powerful Mojo
I|12808=Essence of Undeath
I|12809=Guardian Stone
I|12810=Enchanted Leather
I|12811=Righteous Orb
I|12938=Blood of Heroes
I|13468=Black Lotus
I|13926=Golden Pearl
I|14047=Runecloth
I|14048=Bolt of Runecloth
I|14227=Ironweb Spider Silk
I|14256=Felcloth
I|14341=Rune Thread
I|14342=Mooncloth
I|14343=Small Brilliant Shard
I|14344=Large Brilliant Shard
I|15407=Cured Rugged Hide
I|16203=Greater Eternal Essence
I|17010=Fiery Core
I|17011=Lava Core
I|17012=Core Leather
I|18240=Ogre Tannin
I|19726=Bloodvine
I|20520=Dark Rune
I|21100=Coin of Ancestry
I|22682=Frozen Rune
I|213378=Unstable Microfilament
I|249391=Pyrite
I|249409=Cerulean Dye
I|249427=Pristine Leather
I|249428=Pristine Hide
I|249429=Pristine Scale
I|249430=Magenta Dye
I|249431=Viridian Dye
I|266143=Hexxed Cloth
I|273131=Bottled Screams
I|274030=Malleable Essence of Nature
Q|3402|The Undermarket|8439|50|B|40|3385=The Undermarket
Q|5518|The Gordok Ogre Suit|14338|60|B|56
Q|6032|Sacred Cloth|11557|55|B|50
Q|6984|A Smokywood Pastures' Thank You!|13418|60|H|feast
Q|7045|A Smokywood Pastures' Thank You!|13433|60|A|feast
Q|8769|A Ticking Present|o180748|40|B|feast
Q|8878|Festive Recipes|15909|0|B|feast
Q|92814|I Need a Tailor|253140|35|B|30|1370=Stealing Supplies
Q|95769|Threading a Solution|265788|57|H|54
Q|96057|Camping 101: Tailoring|265813|6|A|4|95998=The Great Outdoors
Q|96102|Camping 101: Tailoring|265809|6|H|4|95998=The Great Outdoors
Q|97925|Camping 101: Tailoring|263399|6|A|4|95998=The Great Outdoors
Q|97937|Camping 101: Tailoring|265810|6|H|4|95998=The Great Outdoors
Q|97950|Camping 101: Tailoring|265811|6|A|4|95998=The Great Outdoors
Q|97961|Camping 101: Tailoring|265812|6|H|4|95998=The Great Outdoors
Q|97972|Camping 101: Tailoring|263664|6|H|4|95998=The Great Outdoors
Q|97973|Camping 101: Tailoring|263664|6|A|4|95998=The Great Outdoors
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
F|2747|Barkskin Burrow|
F|2758|Nightclaw Druids|
F|2787|Earthen Ring|
O|179501|Knot Thimblejack's Cache|B|1444|62.6|24.9|Dire Maul|
O|180748|Ticking Present|B|1454|52.0|69.5|Orgrimmar or Ironforge|
T|0|a spinning wheel||x|3862,8770,12067,12070,12092,18422,18436,18440,18447,18448,18452,19435,22867,22868,22869,22870,22902,23662,23664,26086,1257419,1257420,1257421,1257422,1257423,1257424,1257426,1257427,1257428,1257429,1257430,1257431,1257436,1257437,1257438,1257439,1257440,1257441,1257444,1257445,1257446,1257447,1257448,1257449,1257450,1257451,1257452,1257453,1257454,1257455,1257456,1257457,1257458,1257459,1257460,1257461,1257466,1257467,1257468,1257469,1257470,1257471,1257473,1257474,1257475,1257476,1257477,1257478,1257479,1257480,1257481,1257482,1257483,1257484
T|0|a loom||x|18454,18455,18456,18457,18458,20849,22866,23663,23665,23666,23667,24901,24902,24903,1257495,1292941,1292942,1292943,1292944,1292957,1292958,1292959,1292960,1292961,1292962,1292963,1292964,1292977,1292978,1292979,1292980,1297120,1297121,1297122,1297123,1297124,1297125,1306540,1306541,1306542,1306543,1306544,1306545
T|0|a moonwell||-|18560
T|0|a cooking fire||-|428424
M|5518|14048:4,8170:8,14341:2,18240:1
M|6032|14342:2
M|8878|21100:5
M|92814|10008:1
N|66|Tharynn Bouden|A|1429|41.9|67.1||Goldshire|
N|429|Shadowhide Darkweaver|B|1433|74.9|49.9||Tower of Ilgalar|
N|450|Defias Renegade Mage|B|1436|37.1|82.0||The Dagger Hills|
N|531|Skeletal Fiend|B|1431|22.3|43.0||Raven Hill Cemetery|
N|590|Defias Looter|B|1436|43.7|69.3||Moonbrook|
N|604|Plague Spreader|B|1431|25.6|32.7||Raven Hill Cemetery|
N|639|Edwin VanCleef|B|1436|42.5|71.7|Deadmines||
N|643|Sneed|B|1436|42.5|71.7|Deadmines||
N|645|Cookie|B|1436|42.5|71.7|Deadmines||
N|687|Jungle Stalker|B|1434|28.2|45.0||Gurubashi Arena|
N|701|Bloodscalp Mystic|B|1434|25.1|11.3||Ruins of Zul'Kunda|
N|777|Amy Davenport|A|1433|24.0|47.6||Lakeshire|
N|843|Gina MacGregor|A|1436|57.6|54.0||Sentinel Hill|
N|873|Saltscale Oracle|B|1434|24.3|24.3||The Vile Reef|
N|879|Saltscale Hunter|B|1434|24.2|23.8||The Vile Reef|
N|910|Defias Enchanter|B|1431|21.5|73.0||Addle's Stead|
N|1103|Eldrin|A|1429|79.3|69.0||Eastvale Logging Camp|
N|1250|Drake Lindgren|A|1429|83.2|66.7||Eastvale Logging Camp|
N|1300|Lawrence Schneider|A|1453|53.5|81.6||Mage Quarter|
N|1318|Jessara Cordell|A|1453|53.0|74.1||The Canals|
N|1346|Georgio Bolero|A|1453|53.2|81.4||Mage Quarter|
N|1347|Alexandra Bolero|A|1453|53.4|81.7||Mage Quarter|
N|1454|Jennabink Powerseam|A|1437|8.1|56.0||Menethil Harbor|
N|1474|Rann Flamespinner|A|1432|36.0|46.0||Thelsamar|
N|1663|Dextren Ward|B|1453|52.4|70.0|Stormwind Stockades||
N|1672|Lohgan Eva|A|1431|75.7|44.7||Darkshire|
N|1696|Targorr the Dread|B|1453|52.4|70.0|Stormwind Stockades||
N|1716|Bazil Thredd|B|1453|52.4|70.0|Stormwind Stockades||
N|1763|Gilnid|B|1436|42.5|71.7|Deadmines||
N|1766|Mottled Worg|B|1421|57.8|10.0||Malden's Orchard|
N|1785|Skeletal Terror|B|1422|45.9|50.5||Dalson's Tears|
N|1795|Searing Ghoul|B|1422|42.1|68.9||Ruins of Andorhal|
N|1853|Darkmaster Gandling|B|1422|69.7|73.2|Scholomance||
N|1892|Moonrage Watcher|B|1421|46.7|72.8||Pyrewood Village|
N|1914|Dalaran Mage|A|1421|60.2|65.3||Ambermill|
N|2242|Syndicate Spy|B|1416|61.4|43.4||Strahnbrad|
N|2264|Hillsbrad Tailor|A|1424|35.4|43.6||Hillsbrad Fields|
N|2271|Dalaran Shield Guard|A|1416|18.8|86.1||Dalaran|
N|2381|Micha Yance|A|1424|49.0|55.1||Southshore|
N|2394|Mallen Swain|H|1424|62.0|21.0||Tarren Mill|
N|2399|Daryl Stack|H|1424|63.7|20.8||Tarren Mill|
N|2434|Shadowy Assassin|B|1424|48.2|59.3||Southshore|
N|2552|Witherbark Troll|B|1417|35.6|49.4||Boulder'gor|
N|2663|Narkk|B|1434|28.2|74.5||Booty Bay|
N|2668|Danielle Zipstitch|A|1431|75.8|45.4||Darkshire|
N|2669|Sheri Zipstitch|A|1431|75.6|45.4||Darkshire|
N|2670|Xizk Goodstitch|B|1434|28.7|76.9||Booty Bay|
N|2672|Cowardly Crosby|B|1434|27.0|82.6||Wild Shore|
N|2679|Wenna Silkbeard|A|1437|25.7|25.9||Sundown Marsh|
N|2706|Tor'gan|H|1417|74.6|36.3||Hammerfall|
N|2781|Caretaker Weston|A|1417|29.1|60.2||Stromgarde Keep|
N|2787|Zaruk|H|1417|74.5|35.6||Hammerfall|
N|2855|Snang|H|1454|62.8|49.6||The Drag|
N|2907|Dustbelcher Mystic|B|1418|66.7|23.3||Camp Kosh|
N|3005|Mahu|H|1456|43.7|44.8|||
N|3012|Nata Dawnstrider|H|1456|45.1|39.0|||
N|3096|Captured Servant of Azora|B|1433|69.4|79.3||Render's Valley|
N|3346|Kithas|H|1454|53.7|37.9||The Drag|
N|3363|Magar|H|1454|63.5|50.1||The Drag|
N|3364|Borya|H|1454|63.1|51.2||The Drag|
N|3485|Wrahk|H|1413|52.2|31.7||The Crossroads|
N|3499|Ranik|B|1413|62.0|38.7||Ratchet|
N|3522|Constance Brisboise|H|1420|52.5|55.7||Cold Hearth Manor|
N|3523|Bowen Brisboise|H|1420|52.5|55.6||Cold Hearth Manor|
N|3530|Pyrewood Tailor|A|1421|46.4|72.6||Pyrewood Village|
N|3531|Moonrage Tailor|B|1421|47.4|72.5||Pyrewood Village|
N|3537|Zixil|B|1424|55.6|34.8||southeast of Darrow Hill|Walks between Tarren Mill and Southshore
N|3556|Andrew Hilbert|H|1421|43.2|40.8||The Sepulcher|
N|3683|Kiknikle|B|1413|41.8|38.6||north of Agama'gor|
N|3704|Mahani|H|1413|44.9|59.4||Camp Taurajo|
N|3875|Haunted Servitor|B|1421|44.8|67.8|Shadowfang Keep||
N|3914|Rethilgore|B|1421|44.8|67.8|Shadowfang Keep||
N|3976|Scarlet Commander Mograine|B|1420|82.6|33.8|Scarlet Monastery||
N|3977|High Inquisitor Whitemane|B|1420|82.6|33.8|Scarlet Monastery - Cathedral||
N|3988|Venture Co. Operator|B|1442|74.3|54.9||Windshear Crag|
N|3989|Venture Co. Logger|B|1442|64.0|55.3||Windshear Crag|
N|4104|Screeching Windcaller|B|1441|26.6|53.4||north of The Shaper's Terrace|
N|4116|Gravelsnout Surveyor|B|1441|11.6|22.9||north of Highperch|
N|4150|Saltstone Gazer|B|1441|77.9|89.2||Tahonda Ruins|
N|4168|Elynna|A|1457|64.6|22.1||Craftsmen's Terrace|
N|4189|Valdaron|A|1439|38.1|40.6||Auberdine|
N|4228|Vaean|A|1457|58.6|14.7||Craftsmen's Terrace|
N|4295|Scarlet Myrmidon|B|1420|82.6|33.8|Scarlet Monastery - Graveyard||
N|4299|Scarlet Chaplain|B|1420|82.6|33.8|Scarlet Monastery - Library||
N|4334|Firemane Flamecaller|B|1445|56.5|75.7||Wyrmbog|
N|4359|Mirefin Murloc|B|1445|57.3|21.4||Witch Hill|
N|4467|Vilebranch Soothsayer|B|1425|47.6|66.5||The Altar of Zul|
N|4576|Josef Gregorian|H|1458|70.6|30.5||Magic Quarter|
N|4577|Millie Gregorian|H|1458|70.6|30.0||Magic Quarter|
N|4578|Josephine Lister|H|1458|86.7|22.1|||
N|4617|Thaddeus Webb|H|1458|62.0|60.7||The Apothecarium|
N|4658|Maraudine Stormer|B|1443|28.9|58.1||Valley of Spears|
N|4663|Burning Blade Augur|B|1443|56.6|23.5||Thunder Axe Fortress|
N|4719|Slitherblade Sea Witch|B|1443|29.2|11.2||Ranazjar Isle|
N|4813|Twilight Shadowmage|B|1440|14.5|14.2|Blackfathom Deeps||
N|4829|Aku'mai|B||||Blackfathom Deeps||
N|4831|Lady Sarevess|B|1440|14.5|14.2|Blackfathom Deeps||
N|4834|Theramore Infiltrator|A|1445|38.1|25.6||southeast of Darkmist Cavern|
N|4844|Shadowforge Surveyor|B|1418|43.9|10.7||The Maker's Terrace|
N|4887|Ghamoo-ra|B|1440|14.5|14.2|Blackfathom Deeps||
N|5154|Poranna Snowbraid|A|1455|43.5|28.7||The Great Forge|
N|5158|Tilli Thistlefuzz|A|1455|61.5|44.1||The Great Forge|
N|5297|Elder Rage Scar|B|1444|54.9|33.5||east of The Twin Colossals|
N|5333|Hatecrest Serpent Guard|B|1444|26.9|69.1||Isle of Dread|
N|5567|Sellandus|A|1453|52.3|83.4||Mage Quarter|
N|5757|Lilly|H|1421|43.1|50.9||northwest of Olsen's Farthing|
N|5758|Leo Sarn|H|1421|54.0|82.2||north of The Greymane Wall|
N|5852|Inferno Elemental|B|1427|39.8|58.3||The Cauldron|
N|5856|Glassweb Spider|B|1427|65.6|48.2||southeast of The Cauldron|
N|5861|Twilight Fire Guard|B|1427|22.0|36.6||Firewatch Ridge|
N|5864|Swinegart Spearhide|B|1413|41.4|45.6||Agama'gor|
N|5944|Yonada|H|1413|45.0|59.3||Camp Taurajo|
N|5978|Dreadmaul Warlock|B|1419|47.7|43.4||Dreadmaul Post|
N|6109|Azuregos|B|1447|56.8|78.7||south of Southridge Beach|
N|6126|Haldarr Trickster|B|1447|20.2|62.2||Haldarr Encampment|
N|6132|Razorfen Servitor|B|1413|43.0|90.4||Razorfen Kraul|
N|6207|Caverndeep Ambusher|B|1426|24.3|39.8|Gnomeregan||
N|6489|Ironspine|B|1420|82.6|33.8|Scarlet Monastery - Graveyard||
N|6567|Ghok'kah|H|1445|35.2|30.9||Brackenwall Village|
N|6568|Vizzklick|B|1446|51.0|27.3||Gadgetzan|
N|6574|Jun'ha|H|1417|72.8|36.6||Hammerfall|
N|6576|Brienna Starglow|A|1444|89.0|45.8||Thalanaar|
N|6652|Master Feardred|B|1447|61.7|25.4||Legashi Encampment|
N|6910|Revelosh|B|1418|44.6|12.1|Uldaman||
N|7037|Thaurissan Firewalker|B|1428|63.9|40.9||Ruins of Thaurissan|
N|7139|Irontree Stomper|B|1448|49.2|20.2||Irontree Woods|
N|7149|Withered Protector|B|1448|51.6|24.9||Irontree Woods|
N|7329|Withered Quilguard|B|1413|49.0|93.9|Razorfen Downs||
N|7361|Grubbis|B|1426|24.3|39.8|Gnomeregan||
N|7437|Cobalt Mageweaver|B|1452|58.3|51.2||Mazthoril|
N|7458|Ice Thistle Yeti|B|1452|67.0|44.2||Ice Thistle Hills|
N|7523|Suffering Highborne|B|1452|56.5|43.2||The Ruins of Kel'Theril|
N|7664|Razelikh the Defiler|B|1419|47.8|29.9||Rise of the Defiler|
N|7796|Nekrum Gutchewer|B|1446|38.7|20.1|Zul'Farrak||
N|7864|Lingering Highborne|B|1447|38.8|60.6||Ruins of Eldarath|
N|7940|Darnall|B|1450|51.6|33.2||Nighthaven|
N|8215|Grimungous|B|1425|62.8|55.0||south of Skulk Rock|
N|8439|Nilith Lokrav|B|1427|41.0|74.9||southwest of The Sea of Cinders|
N|8520|Plague Ravager|B|1423|53.2|68.6||Lake Mereldar|
N|8526|Dark Caster|B|1423|51.4|57.3||Corin's Crossing|
N|8538|Unseen Servant|B|1423|52.5|61.6||Corin's Crossing|
N|8551|Dark Summoner|B|1423|52.5|60.0||Corin's Crossing|
N|8681|Outfitter Eric|A|1455|43.0|29.2||The Great Forge|
N|8893|Anvilrage Soldier|B|1427|34.8|85.3|Blackrock Depths||
N|8905|Warbringer Construct|B|1427|34.8|85.3|Blackrock Depths||
N|9024|Pyromancer Loregrain|B|1427|34.8|85.3|Blackrock Depths||
N|9026|Overmaster Pyron|B|35|36.2|36.2|||
N|9056|Fineous Darkvire|B|1427|34.8|85.3|Blackrock Depths||
N|9198|Spirestone Mystic|B|1427|34.8|85.3|Lower Blackrock Spire||
N|9201|Spirestone Ogre Magus|B|1427|34.8|85.3|Lower Blackrock Spire||
N|9264|Firebrand Pyromancer|B|1427|34.8|85.3|Lower Blackrock Spire||
N|9537|Hurley Blackbreath|B|1427|34.8|85.3|Blackrock Depths||
N|9584|Jalane Ayrole|A|1453|40.3|84.5||The Slaughtered Lamb|
N|9636|Kireena|H|1443|51.0|53.4||Ghost Walker Post|
N|10082|Zerillis|B|1446|38.7|20.1|Zul'Farrak||
N|10184|Onyxia|B|1445|52.6|76.8|Onyxia's Lair||
N|10220|Halycon|B|1427|34.8|85.3|Blackrock Spire||
N|10317|Blackhand Elite|B|1427|34.8|85.3|Lower Blackrock Spire||
N|10384|Spectral Citizen|B|1423|26.5|10.4|Stratholme||
N|10390|Skeletal Guardian|B|1423|26.5|10.4|Stratholme (Main Gate)||
N|10398|Thuzadin Shadowcaster|B|1423|26.5|10.4|Stratholme (Service Gate)||
N|10399|Thuzadin Acolyte|B|1423|26.5|10.4|Stratholme (Service Gate)||
N|10417|Venom Belcher|B|1423|26.5|10.4|Stratholme (Service Gate)||
N|10436|Baroness Anastari|B|1423|26.5|10.4|Stratholme (Service Gate)||
N|10487|Risen Protector|B|1422|69.7|73.2|Scholomance||
N|10812|Grand Crusader Dathrohan|B|1423|26.5|10.4|Stratholme (Main Gate)||
N|10813|Balnazzar|B||||Stratholme (Main Gate)||
N|10823|Zul'Brin Warpbranch|B|1423|59.7|15.3||Zul'Mashar|
N|10856|Argent Quartermaster Hasana|B|1420|83.2|68.2||The Bulwark|
N|10857|Argent Quartermaster Lightspark|B|1422|42.8|83.8||Chillwind Camp|
N|11048|Victor Ward|H|1458|70.2|29.9||Magic Quarter|
N|11049|Rhiannon Davis|H|1458|70.2|30.2||Magic Quarter|
N|11189|Qia|B|1452|61.2|37.2||Everlook|
N|11452|Wildspawn Rogue|B|1444|64.8|30.1|Dire Maul||
N|11457|Wildspawn Hellcaller|B|1444|64.8|30.1|Dire Maul||
N|11487|Magister Kalendris|B|1444|60.3|31.4|Dire Maul (West)||
N|11518|Jergosh the Invoker|B|1454|52.6|49.0|Ragefire Chasm||
N|11519|Bazzalan|B|1454|52.6|49.0|Ragefire Chasm||
N|11520|Taragaman the Hungerer|B|1454|52.6|49.0|Ragefire Chasm||
N|11536|Quartermaster Miranda Breechlock|B|1423|71.7|50.2||Light's Hope Chapel|
N|11557|Meilosh|B|1450|31.5|92.0||northeast of Felpaw Village|
N|12022|Lorelae Wintersong|B|1450|48.2|40.0||Nighthaven|
N|12118|Lucifron|B|1427|34.8|85.3|Molten Core||
N|12156|Winterax Axe Thrower|B|1459|44.4|46.2||Snowfall Graveyard|
N|12178|Tortured Druid|B|1451|61.8|52.8||Southwind Village|
N|12237|Meshlok the Harvester|B|280|24.0|75.0|Maraudon||
N|12246|Super-Seller 680|B|1443|40.6|79.2||northeast of Gelkis Village|
N|12259|Gehennas|B|1427|34.8|85.3|Molten Core||
N|12264|Shazzrah|B|1427|34.8|85.3|Molten Core||
N|12339|Demetria|B|1423|51.6|30.9||northwest of Eastwall Tower|
N|12397|Lord Kazzak|B|1419|35.6|74.3||The Tainted Scar|
N|12944|Lokhtos Darkbargainer|B|1427|34.8|85.3|Blackrock Depths||
N|13418|Kaymard Copperpinch|B|1454|53.4|66.9||Valley of Strength|Winter Veil only
N|13420|Penney Copperpinch|B|1454|53.0|65.9||Valley of Strength|Winter Veil only
N|13429|Nardstrum Copperpinch|B|1458|68.4|39.8||Trade Quarter|Winter Veil only
N|13432|Seersa Copperpinch|B|1456|43.7|59.2|||Winter Veil only
N|13433|Wulmort Jinglepocket|B|1455|33.4|67.8|||Winter Veil only
N|13435|Khole Jinglepocket|B|1453|62.3|70.4||Trade District|Winter Veil only
N|14123|Steeljaw Snapper|B|1446|68.1|37.8||Wavestrider Beach|
N|14338|Knot Thimblejack|B|1444|62.6|24.9|Dire Maul (North)||
N|14371|Shen'dralar Provisioner|B|1444|60.3|31.4|Dire Maul||
N|14921|Rin'wosho the Trader|B|1434|15.1|16.0||Yojamba Isle|
N|15179|Mishta|B|1451|49.8|36.4||Cenarion Hold|
N|15419|Kania|B|1451|52.0|39.7||Cenarion Hold|
N|15909|Fariel Starsong|B|1450|53.8|35.3||Nighthaven|Lunar Festival only
N|32287|Archmage Alvareaux|B|1416|14.0|63.3||Dalaran|
N|242498|Reagent Bot|B|1440|15.2|15.2||The Zoram Strand|
N|246017|Unstable Sentinel|B|1421|69.2|45.4|City of Dalaran||
N|248202|Jim'bek|H|1413|49.6|29.5||west of The Crossroads|
N|252380|Othesia Evengale|B|2521|64.4|81.2||Valanaar|
N|253139|Gorhak|B|1443|66.3|79.5||Magram Village|
N|253140|Molkar|B|1443|35.7|92.1||Gelkis Village|
N|254151|Vayn Moongaze|B|2521|63.8|36.1||Shadowgale Forest|
N|254695|Repair Bot|B|1445|51.7|77.1||Wyrmbog|
N|255394|Blackmaw Champion|B|1447|36.2|28.0||northwest of Blackmaw Hold|
N|255851|Mature Paletusk|B|2548|68.3|28.2||south of Bolder'ok|
N|256575|Basket of Textile Supplies|H|1413|49.6|29.6||west of The Crossroads|
N|256629|Dala Fairmaw|B|2482|21.0|78.7||southwest of Malorne's Retreat|
N|256735|Mivin Shadowweave|A|1433|10.1|72.8||Three Corners|
N|258415|Angela Ward|H|1458|70.4|29.9||Magic Quarter|
N|258463|Darah|H|1454|63.5|50.5||The Drag|
N|258466|Boramu|H|1456|44.1|44.9|||
N|258568|Antonio Bolero|A|1453|53.6|81.9||Mage Quarter|
N|258572|Dani'ill|A|1457|63.9|21.3||Craftsmen's Terrace|
N|263399|Sam Sarsaparilla|A|1429|44.9|63.2||Goldshire|
N|263664|Raan Wildwind|B|2521|41.8|44.7||Shen'dar Village|
N|264078|Sutara Plainstalker|H|1412|34.5|22.9||Camp Gev'rek|
N|264797|Aisarra Nightmeadow|B|2482|71.0|51.0||Summit of Eternity|
N|265788|Kal'tinzan|H|2482|13.7|53.1||Elderwild|
N|265809|Brakk|H|1411|52.1|47.3||east of Razormane Grounds|
N|265810|Kaga Wildhoof|H|1412|46.2|67.2||Stonebull Lake|
N|265811|Lyreena Duskblade|A|1438|57.6|56.6||east of Dolanaar|
N|265812|Eleanor Shackleton|H|1420|57.2|55.5||east of Cold Hearth Manor|
N|265813|Eric Brighthammer|B|1426|46.7|53.9||Kharanos|
N|266901|Pexmit|B|2482|58.8|34.0||Dae'gun|
C|2385|Brown Linen Vest|10|45|57|70|2568|1|0|2996:1,2320:1|t50:75
C|2386|Linen Boots|40|65|82|100|2569|1|0|2996:3,2320:1,2318:1|t200:75
C|2387|Linen Cloak|1|35|47|60|2570|1|0|2996:1,2320:1|a
C|2389|Red Linen Robe|25|50|67|85|2572|1|2598|2996:3,2320:2,2604:2|w7:19
C|2392|Red Linen Shirt|25|50|67|85|2575|1|0|2996:2,2320:1,2604:1|t50:75
C|2393|White Linen Shirt|1|35|47|60|2576|1|0|2996:1,2320:1,2324:1|t25:75
C|2394|Blue Linen Shirt|25|50|67|85|2577|1|0|2996:2,2320:1,6260:1|t50:75
C|2395|Barbaric Linen Vest|40|65|82|100|2578|1|0|2996:4,2318:1,2321:1|t300:75
C|2396|Green Linen Shirt|40|65|82|100|2579|1|0|2996:3,2321:1,2605:1|t200:75
C|2397|Reinforced Linen Cape|35|60|77|95|2580|1|0|2996:2,2320:3|t200:75
C|2399|Green Woolen Vest|60|85|102|120|2582|1|0|2997:2,2321:2,2605:1|t300:150
C|2401|Woolen Boots|70|95|112|130|2583|1|0|2997:4,2321:2,2318:2|t300:150
C|2402|Woolen Cape|55|80|97|115|2584|1|0|2997:1,2321:1|t250:75
C|2403|Gray Woolen Robe|80|105|122|140|2585|1|2601|2997:4,2321:3,4340:1|w16:28
C|2406|Gray Woolen Shirt|80|90|100|110|2587|1|0|2997:2,2321:1,4340:1|t200:150
C|2963|Bolt of Linen Cloth|1|25|37|50|2996|1|0|2589:2|a
C|2964|Bolt of Woolen Cloth|55|70|77|85|2997|1|0|2592:3|t100:75
C|3755|Linen Bag|5|30|47|65|4238|1|0|2996:3,2320:3|t100:75
C|3757|Woolen Bag|50|75|92|110|4240|1|0|2997:3,2321:1|t200:150
C|3758|Green Woolen Bag|75|100|117|135|4241|1|4292|2997:5,2605:1,2321:1|d5864:0.54
C|3813|Small Silk Pack|125|145|160|175|4245|1|0|4305:3,4234:2,2321:3|t800:150
C|3839|Bolt of Silk Cloth|100|110|115|120|4305|1|0|4306:4|t500:150
C|3840|Heavy Linen Gloves|25|50|67|85|4307|1|0|2996:2,2320:1|t100:75
C|3841|Green Linen Bracers|35|60|77|95|4308|1|0|2996:3,2320:2,2605:1|t200:75
C|3842|Handstitched Linen Britches|45|70|87|105|4309|1|0|2996:4,2321:2|t300:75
C|3843|Heavy Woolen Gloves|60|85|102|120|4310|1|0|2997:3,2321:1|t400:150
C|3844|Heavy Woolen Cloak|80|105|122|140|4311|1|4346|2997:3,2321:2,5498:2|d1892:0
C|3845|Soft-soled Linen Boots|55|80|97|115|4312|1|0|2996:5,2318:2,2321:1|t300:150
C|3847|Red Woolen Boots|75|80|97|115|4313|1|4345|2997:4,2318:2,2321:1,2604:2|d1914:3.6;w12:24
C|3848|Double-stitched Woolen Shoulders|85|110|127|145|4314|1|0|2997:3,2321:2|t500:150
C|3849|Reinforced Woolen Shoulders|95|120|137|155|4315|1|4347|2997:6,2319:2,2321:2|w16:27
C|3850|Heavy Woolen Pants|85|110|127|145|4316|1|0|2997:5,2321:4|t500:150
C|3851|Phoenix Pants|100|125|142|160|4317|1|4349|2997:6,5500:1,2321:3|d3988:6.2;d3989:1.9;w16:27
C|3852|Gloves of Meditation|105|125|140|155|4318|1|0|2997:4,2321:3,3383:1|t750:150
C|3854|Azure Silk Gloves|120|140|155|170|4319|1|7114|4305:3,4234:2,6260:2,2321:2|v2679;v9636
C|3855|Spidersilk Boots|100|125|142|160|4320|1|0|4305:2,2319:4,3182:4,5500:1|t750:150
C|3856|Spider Silk Slippers|115|135|147|160|4321|1|4350|4305:3,3182:1,2321:2|d2706:37.9;d2787:27.9;w21:33
C|3857|Enchanter's Cowl|130|150|165|180|4322|1|14630|4305:3,2321:2,4337:2|v2670;v12246;l
C|3858|Shadow Hood|135|155|170|185|4323|1|4351|4305:4,4291:1,3824:1|w27:36
C|3859|Azure Silk Vest|125|145|160|175|4324|1|0|4305:5,6260:4|t750:150
C|3860|Boots of the Enchanter|140|160|175|190|4325|1|4352|4305:4,4291:1,4337:2|d3875:4;d6207:3.4;d604:1.4;w26:38
C|3861|Long Silken Cloak|150|170|185|200|4326|1|0|4305:4,3827:1,4291:1|t1000:225
C|3862|Icy Cloak|165|185|200|215|4327|1|4355|4339:3,4291:2,3829:1,4337:2|v2381;v6567;d4844:1.7;l
C|3863|Spider Belt|145|165|180|195|4328|1|4353|4305:4,4337:2,7071:1|w32:44
C|3864|Star Belt|165|185|200|215|4329|1|4356|4339:4,4234:4,3864:1,7071:1,4291:1|w
C|3865|Bolt of Mageweave|140|145|147|150|4339|1|0|4338:5|t1000:225
C|3866|Stylish Red Shirt|85|110|127|145|4330|1|0|2997:3,2604:2,2321:1|t250:150
C|3868|Phoenix Gloves|100|125|142|160|4331|1|4348|2997:4,5500:1,2321:4,2324:2|w16:27
C|3869|Bright Yellow Shirt|110|120|125|130|4332|1|14627|4305:1,4341:1,2321:1|v2668;l
C|3870|Dark Silk Shirt|120|130|135|140|4333|1|6401|4305:2,4340:2,2321:1|v2394;v2669;v12246
C|3871|Formal White Shirt|135|145|150|155|4334|1|0|4305:3,2324:2,2321:1|t500:225
C|3872|Rich Purple Silk Shirt|150|160|165|170|4335|1|4354|4305:4,4342:1,4291:1|w
C|3873|Black Swashbuckler's Shirt|165|175|180|185|4336|1|10728|4305:5,2325:1,4291:1|v2663
C|3914|Brown Linen Pants|25|50|67|85|4343|1|0|2996:2,2320:1|t50:75
C|3915|Brown Linen Shirt|1|35|47|60|4344|1|0|2996:1,2320:1|a
C|6521|Pearl-clasped Cloak|70|95|112|130|5542|1|0|2997:3,2321:2,5498:1|t400:150
C|6686|Red Linen Bag|50|75|92|110|5762|1|5771|2996:4,2321:1,2604:1|v843;v3005;v3556;v4189;d590:1.94;d3531:1.12;d3530:1.1
C|6688|Red Woolen Bag|90|115|132|150|5763|1|5772|2997:5,2604:1,2321:1|v777;v1454;v1474;v3005;v3364;v3485;v3537;v3683;v4189;v4577;v5944;d450:2.56;d2264:1.8
C|6690|Lesser Wizard's Robe|110|130|145|160|5766|1|0|4305:2,2321:2,3182:2|t1000:150
C|6692|Robes of Arcana|125|145|160|175|5770|1|5773|4305:4,2321:2,3182:2|d910:0
C|6693|Green Silk Pack|140|160|175|190|5764|1|5774|4305:5,4234:3,2321:3,2605:1|d4104:8.3;d4150:0
C|6695|Black Silk Pack|150|170|185|200|5765|1|5775|4305:6,2325:1,2321:4|d4834:0;d2242:2.16;d2434:1.82
C|7623|Brown Linen Robe|25|50|67|85|6238|1|0|2996:3,2320:1|t50:75
C|7624|White Linen Robe|25|50|67|85|6241|1|0|2996:3,2320:1,2324:1|t50:75
C|7629|Red Linen Vest|35|60|77|95|6239|1|6271|2996:3,2320:1,2604:1|d1766:1.1
C|7630|Blue Linen Vest|35|60|77|95|6240|1|6270|2996:3,2320:1,6260:1|v66;v3364;v3485;v3522;v4189
C|7633|Blue Linen Robe|45|70|87|105|6242|1|6272|2996:4,2320:2,6260:2|v1250;v3485;v3499;v3556;v4168
C|7636|Green Woolen Robe|90|90|107|125|6243|1|0|2997:3,2321:2,2605:1|x
C|7639|Blue Overalls|75|100|117|135|6263|1|6274|2997:4,2321:2,6260:2|v843;v1347;v2394;v3364;v5944
C|7643|Greater Adept's Robe|90|115|132|150|6264|1|6275|2997:5,2321:3,2604:3|v1454;v1474;v2669;v4168;v4577;v3499;d3499:0
C|7892|Stylish Blue Shirt|95|120|137|155|6384|1|6390|2997:4,6260:2,4340:1,2321:1|w16:28
C|7893|Stylish Green Shirt|95|120|137|155|6385|1|6391|2997:4,2605:2,4340:1,2321:1|w16:28
C|8465|Simple Dress|25|50|67|85|6786|1|0|2996:2,2320:1,6260:1,2324:1|t50:75
C|8467|White Woolen Dress|85|110|127|145|6787|1|0|2997:3,2324:4,2321:1|t250:150
C|8483|White Swashbuckler's Shirt|125|135|140|145|6795|1|0|4305:3,2324:2,4291:1|t500:225
C|8489|Red Swashbuckler's Shirt|140|150|155|160|6796|1|0|4305:3,2604:2,4291:1|t750:225
C|8758|Azure Silk Pants|115|135|150|165|7046|1|0|4305:4,6260:2,2321:3|t600:150
C|8760|Azure Silk Hood|120|130|135|140|7048|1|0|4305:2,6260:2,2321:1|t600:150
C|8762|Silk Headband|125|135|140|145|7050|1|0|4305:3,2321:2|t750:225
C|8764|Earthen Vest|135|155|170|185|7051|1|0|4305:3,7067:1,2321:2|t900:225
C|8766|Azure Silk Belt|140|160|175|190|7052|1|0|4305:4,7070:1,6260:2,2321:2,7071:1|t1000:225
C|8770|Robe of Power|155|175|190|205|7054|1|0|4339:2,7067:2,7070:2,7068:2,7069:2,4291:2|t1000:225
C|8772|Crimson Silk Belt|140|160|175|190|7055|1|0|4305:4,7071:1,2604:2,4291:1|t1000:225
C|8774|Green Silken Shoulders|145|165|180|195|7057|1|0|4305:5,4291:2|t1000:225
C|8776|Linen Belt|15|50|67|85|7026|1|0|2996:1,2320:1|t50:75
C|8778|Boots of Darkness|135|135|150|165|7027|1|0|4305:3,2319:2,6048:1,2321:2|x
C|8780|Hands of Darkness|120|140|155|170|7047|1|7092|4305:3,4234:2,6048:2,2321:2|d6132:0
C|8782|Truefaith Gloves|125|145|160|175|7049|1|7091|4305:3,4234:2,929:4,2321:1|d5864:0.54
C|8784|Green Silk Armor|130|150|165|180|7065|1|7090|4305:5,2605:2,4291:1|d4813:9.1
C|8786|Azure Silk Cloak|140|160|175|190|7053|1|7089|4305:3,6260:2,2321:2|v6574;v6576
C|8789|Crimson Silk Cloak|145|165|180|195|7056|1|7087|4305:5,2604:2,6371:2,4291:1|v2670;v12246;l
C|8791|Crimson Silk Vest|150|170|180|190|7058|1|0|4305:4,2604:2,2321:2|t2500:225
C|8793|Crimson Silk Shoulders|155|175|190|205|7059|1|7084|4305:5,6371:2,2604:2,4291:2|d255851:2.1
C|8795|Azure Shoulders|155|175|190|205|7060|1|7085|4305:6,7072:2,6260:2,4291:2|w32:44
C|8797|Earthen Silk Belt|160|180|195|210|7061|1|7086|4305:5,7067:4,4234:4,7071:1,4291:2|d4299:4.4;d2271:0.96;d879:0
C|8799|Crimson Silk Pantaloons|160|180|190|200|7062|1|0|4305:4,2604:2,4291:2|t3000:225
C|8802|Crimson Silk Robe|170|185|200|215|7063|1|7088|4305:8,7068:4,3827:2,2604:4,4291:1|v6568
C|8804|Crimson Silk Gloves|175|190|205|220|7064|1|0|4305:6,7068:2,6371:2,4304:2,2604:4,4291:2|t5000:225
C|12044|Simple Linen Pants|1|40|50|60|10045|1|0|2996:1,2320:1|a
C|12045|Simple Linen Boots|20|50|67|85|10046|1|0|2996:2,2318:1,2320:1|t50:75
C|12046|Simple Kilt|50|75|92|110|10047|1|0|2996:4,2321:1|t300:75
C|12047|Colorful Kilt|70|95|112|130|10048|1|10316|2997:5,2604:3,2321:1|w16:27
C|12048|Black Mageweave Vest|170|185|200|215|9998|1|0|4339:2,4291:3|t4000:225
C|12049|Black Mageweave Leggings|170|185|200|215|9999|1|0|4339:2,4291:3|t4000:225
C|12050|Black Mageweave Robe|175|190|205|220|10001|1|0|4339:3,8343:1|t4000:225
C|12052|Shadoweave Pants|190|190|205|220|10002|1|0|4339:3,10285:2,8343:1|s4578:0;s9584:0
C|12053|Black Mageweave Gloves|180|195|210|225|10003|1|0|4339:2,8343:2|t5000:225
C|12055|Shadoweave Robe|195|195|210|225|10004|1|0|4339:3,10285:2,8343:1|s4578:0;s9584:0
C|12056|Red Mageweave Vest|180|195|210|225|10007|1|10300|4339:3,2604:2,8343:1|d687:0.65
C|12059|White Bandit Mask|180|185|190|195|10008|1|10301|4339:1,2324:1,8343:1|d7329:2.2
C|12060|Red Mageweave Pants|180|195|210|225|10009|1|10302|4339:3,2604:2,8343:1|d14123:0.15
C|12061|Orange Mageweave Shirt|180|185|190|195|10056|1|0|4339:1,6261:1,8343:1|t2500:225
C|12062|Stormcloth Pants|185|200|215|230|10010|1|254681|4339:4,7079:2,8343:2|d4658:0
C|12063|Stormcloth Gloves|185|200|215|230|10011|1|254682|4339:3,7079:2,8343:2|v253139;v253140;q92814;r92:3000;d253139:0
C|12064|Orange Martial Shirt|185|190|195|200|10052|1|10311|4339:2,6261:2,8343:1|v3005;v4168
C|12065|Mageweave Bag|190|205|220|235|10050|1|0|4339:4,4291:2|t5000:225
C|12066|Red Mageweave Gloves|190|205|220|235|10018|1|10312|4339:3,2604:2,8343:2|d4295:1.9
C|12067|Dreamweave Gloves|190|205|220|235|10019|1|0|4339:4,8153:4,10286:2,8343:2|t5000:225
C|12068|Stormcloth Vest|190|205|220|235|10020|1|254683|4339:5,7079:3,8343:2|x
C|12069|Cindercloth Robe|190|205|220|235|10042|1|0|4339:5,7077:2,8343:2|t5000:225
C|12070|Dreamweave Vest|190|205|220|235|10021|1|0|4339:6,8153:6,10286:2,8343:2|t5000:225
C|12071|Shadoweave Gloves|205|205|220|235|10023|1|0|4339:5,10285:5,8343:2|s4578:0;s9584:0
C|12072|Black Mageweave Headband|190|205|220|235|10024|1|0|4339:3,8343:2|t5400:300
C|12073|Black Mageweave Boots|190|205|220|235|10026|1|0|4339:3,8343:2,4304:2|t5400:300
C|12074|Black Mageweave Shoulders|190|205|220|235|10027|1|0|4339:3,8343:2|t5400:300
C|12075|Lavender Mageweave Shirt|190|195|200|205|10054|1|10314|4339:2,4342:2,8343:2|v3364;v8681
C|12076|Shadoweave Shoulders|210|210|225|240|10028|1|0|4339:5,10285:4,8343:2|s4578:0;s9584:0
C|12077|Simple Black Dress|195|200|205|210|10053|1|0|4339:3,2325:1,8343:1,2324:1|t4500:300
C|12078|Red Mageweave Shoulders|195|210|225|240|10029|1|10315|4339:4,2604:2,8343:3|d2781:0.58;w42:54
C|12079|Red Mageweave Bag|195|210|225|240|10051|1|0|4339:5,2604:2,8343:2|t5850:300
C|12080|Pink Mageweave Shirt|195|200|205|210|10055|1|10317|4339:3,10290:1,8343:1|v3364;v8681
C|12081|Admiral's Hat|200|215|230|245|10030|1|10318|4339:3,4589:6,8343:2|v2672;l
C|12082|Shadoweave Boots|215|215|230|245|10031|1|0|4339:6,10285:6,8343:3,4304:2|s4578:0;s9584:0
C|12083|Stormcloth Headband|200|215|230|245|10032|1|254684|4339:4,7079:4,8343:2|d4334:0
C|12084|Red Mageweave Headband|200|215|230|245|10033|1|10320|4339:4,2604:2,8343:2|d8215:1
C|12085|Tuxedo Shirt|200|205|210|215|10034|1|10321|4339:4,8343:2|v4577;v8681
C|12086|Shadoweave Mask|200|215|230|245|10025|1|10463|4339:2,10285:8,8343:2|q3402
C|12087|Stormcloth Shoulders|200|215|230|245|10038|1|254685|4339:5,7079:6,8343:3|d5856:0
C|12088|Cindercloth Boots|200|215|230|245|10044|1|0|4339:5,7077:1,8343:3,4304:2|t6750:300
C|12089|Tuxedo Pants|140|205|210|215|10035|1|10323|4339:4,8343:3|v4577;v8681
C|12090|Stormcloth Boots|205|220|235|250|10039|1|254686|4339:6,7079:6,8343:3,4304:2|d5333:0
C|12091|White Wedding Dress|140|145|150|155|10040|1|10325|4339:5,8343:3,2324:1|v1347;v3005
C|12092|Dreamweave Circlet|205|220|235|250|10041|1|0|4339:8,8153:4,10286:2,8343:3,6037:1,1529:1|t6750:300
C|12093|Tuxedo Jacket|140|155|170|185|10036|1|10326|4339:5,8343:3|v4577;v8681
C|18401|Bolt of Runecloth|205|210|212|215|14048|1|0|14047:5|t9000:300
C|18402|Runecloth Belt|210|225|240|255|13856|1|0|14048:3,14341:1|t9000:300
C|18403|Frostweave Tunic|210|225|240|255|13869|1|14466|14048:5,7079:2,14341:1|d10184:0
C|18404|Frostweave Robe|210|225|240|255|13868|1|14467|14048:5,7079:2,14341:1|d6652:0.59
C|18405|Runecloth Bag|215|230|245|260|14046|1|14468|14048:5,8170:2,14341:1|v11189;d7458:1.9;l
C|18406|Runecloth Robe|215|230|245|260|13858|1|14469|14048:5,14227:1,14341:1|v7940
C|18407|Runecloth Tunic|215|230|245|260|13857|1|14470|14048:5,14227:1,14341:1|w48:58
C|18408|Cindercloth Vest|215|230|245|260|14042|1|14471|14048:5,7077:3,14341:1|d5861:2.04
C|18409|Runecloth Cloak|220|240|255|270|13860|1|14472|14048:4,14227:1,14341:1|v7940
C|18410|Ghostweave Belt|220|235|250|265|14143|1|14473|14048:3,9210:2,14227:1,14341:1|d7864:1.88
C|18411|Frostweave Gloves|215|230|245|260|13870|1|14474|14048:3,7080:1,14341:1|w48:58
C|18412|Cindercloth Gloves|225|240|255|270|14043|1|14476|14048:4,7077:3,14341:1|d5861:2.06
C|18413|Ghostweave Gloves|225|240|255|270|14142|1|14477|14048:4,9210:2,14227:1,14341:1|d7864:2.4;d8538:2.1
C|18414|Brightcloth Robe|225|240|255|270|14100|1|14478|14048:5,3577:2,14341:1|d10823:0.66
C|18415|Brightcloth Gloves|225|240|255|270|14101|1|14479|14048:4,3577:2,14341:1|w47:57
C|18416|Ghostweave Vest|225|240|255|270|14141|1|14480|14048:6,9210:4,14227:1,14341:1|d8538:1.96
C|18417|Runecloth Gloves|230|245|260|275|13863|1|14481|14048:4,8170:4,14341:1|v11189
C|18418|Cindercloth Cloak|230|245|260|275|14044|1|14482|14048:5,7078:1,14341:1|d7037:1.78
C|18419|Felcloth Pants|230|245|260|275|14107|1|14483|14048:5,14256:4,14341:1|v12022;l
C|18420|Brightcloth Cloak|230|245|260|275|14103|1|14484|14048:4,3577:2,14341:1|d12156:0.52
C|18421|Wizardweave Leggings|230|245|260|275|14132|1|14485|14048:6,11176:1,14341:1|d8551:2.1
C|18422|Cloak of Fire|235|250|265|280|14134|1|14486|14048:6,7078:4,7077:4,7068:4,14341:1|d9026:25
C|18423|Runecloth Boots|235|250|265|280|13864|1|14488|14048:4,14227:2,8170:4,14341:1|v7940
C|18424|Frostweave Pants|235|250|265|280|13871|1|14489|14048:6,7080:1,14341:1|w51:59
C|18434|Cindercloth Pants|235|250|265|280|14045|1|14490|14048:6,7078:1,14341:1|d7037:1.96
C|18436|Robe of Winter Night|245|260|275|290|14136|1|14493|14048:10,14256:12,12808:4,7080:4,14341:1|d7437:3
C|18437|Felcloth Boots|240|255|270|285|14108|1|14492|14048:6,14256:4,8170:4,14341:1|d7664:0.56;d12339:0.54
C|18438|Runecloth Pants|240|255|270|285|13865|1|14491|14048:6,14227:2,14341:1|d10487:3.1
C|18439|Brightcloth Pants|245|260|275|290|14104|1|14494|14048:6,3577:4,14227:1,14341:1|d8893:10;d255394:5;d9264:0
C|18440|Mooncloth Leggings|245|270|285|300|14137|1|14497|14048:6,14342:4,14341:1|w51:58
C|18441|Ghostweave Pants|245|260|275|290|14144|1|14495|14048:6,9210:4,14341:1|d10384:2.13
C|18442|Felcloth Hood|245|260|275|290|14111|1|14496|14048:5,14256:4,14341:1|w51:59
C|18444|Runecloth Headband|250|265|280|295|13866|1|14498|14048:4,14227:2,14341:1|d10398:1.6
C|18445|Mooncloth Bag|255|270|285|300|14155|1|14499|14048:4,14342:1,14341:1,249431:10,249430:2,249409:4|d11452:0
C|18446|Wizardweave Robe|255|270|285|300|14128|1|14500|14048:8,11176:2,14341:1|d8526:2.26
C|18447|Mooncloth Vest|270|285|300|315|14138|1|14501|14048:6,14342:4,14341:1|w53:58
C|18448|Mooncloth Shoulders|275|290|305|320|14139|1|14507|14048:5,14342:5,14341:1|w51:59
C|18449|Runecloth Shoulders|260|275|290|305|13867|1|14504|14048:7,14227:2,8170:4,14341:1|d9198:15.4;d8905:7.1;d10220:4.8;w55:59
C|18450|Wizardweave Turban|260|275|290|305|14130|1|14505|14048:6,11176:4,7910:1,14341:1|d8526:2.12
C|18451|Felcloth Robe|260|275|290|305|14106|1|14506|14048:8,14256:8,12662:4,14341:2|d9201:4.2
C|18452|Mooncloth Circlet|280|295|310|325|14140|1|14509|14048:4,14342:6,12800:1,12810:2,14341:2|d12397:3.75;d6109:3.75
C|18453|Felcloth Shoulders|265|280|295|310|14112|1|14508|14048:7,14256:6,12662:4,8170:4,14341:2|d10317:5;d10390:1.3;d10399:0.99;w55:59
C|18454|Gloves of Spell Mastery|295|310|325|340|14146|1|14511|14048:10,14342:8,9210:8,13926:4,12364:4,12810:6,14341:2,249431:10|d12397:3.75;d6109:3.75
C|18455|Bottomless Bag|300|315|330|345|14156|1|14510|14048:8,14342:12,14344:2,249429:5,249428:5,249431:8,14341:2|w
C|18456|Truefaith Vestments|295|310|325|340|14154|1|14512|14048:12,14342:8,12811:2,13926:2,9210:8,14341:2,249431:10|d10812:8.3;d10813:0
C|18457|Robe of the Archmage|295|310|325|340|14152|1|14513|14048:12,7078:8,7082:8,7076:8,7080:8,14341:2,249431:10|d9264:0
C|18458|Robe of the Void|295|310|325|340|14153|1|14514|14048:12,12662:20,14256:40,7078:8,12808:8,14341:2,249431:10|d1853:4.5
C|18560|Mooncloth|230|270|285|300|14342|1|14526|14256:2|v11189
C|19435|Mooncloth Boots|285|285|300|315|15802|1|0|14048:6,14342:4,7971:2,14341:1|q6032;r576:3000
C|20848|Flarecore Mantle|300|315|330|345|16980|1|17017|14048:12,17010:4,17011:4,12810:6,14341:2|v12944;r59:9000;l
C|20849|Flarecore Gloves|300|315|330|345|16979|1|17018|14048:8,17010:6,7078:4,12810:2,14341:2|v12944;r59:3000;l
C|21945|Green Holiday Shirt|155|165|170|175|17723|1|17724|4305:5,2605:4,4291:1|q6984;q7045;q8769
C|22759|Flarecore Wraps|300|320|335|350|18263|1|18265|14342:6,17010:8,7078:2,12810:6,14341:4|d12264:1.4;d12259:1.4;d12118:1.4
C|22813|Gordok Ogre Suit|285|285|290|295|18258|1|0|14048:2,8170:4,18240:1,14341:1|q5518
C|22866|Belt of the Archmage|295|310|325|340|18405|1|18414|14048:16,9210:8,14342:8,7080:10,7078:10,14344:4,14341:6,249431:10|c179501
C|22867|Felcloth Gloves|280|295|310|325|18407|1|18415|14048:12,14256:20,12662:6,12808:8,14341:2|c179501
C|22868|Inferno Gloves|280|295|310|325|18408|1|18416|14048:12,7078:10,7910:2,14341:2|c179501
C|22869|Mooncloth Gloves|280|295|310|325|18409|1|18417|14048:12,14342:6,13926:2,14341:2|c179501
C|22870|Cloak of Warding|280|295|310|325|18413|1|18418|14048:12,12809:4,12360:1,14341:2|c179501
C|22902|Mooncloth Robe|275|290|305|320|18486|1|18487|14048:6,14342:4,13926:2,14341:2|v14371;d11457:0;l
C|23662|Wisdom of the Timbermaw|255|270|285|300|19047|1|19215|14048:8,7076:3,12803:3,14227:2|r576:9000;v11557
C|23663|Mantle of the Timbermaw|290|305|319|334|19050|1|19218|14342:5,7076:5,12803:5,14227:2|r576:21000;v11557
C|23664|Argent Boots|255|270|285|300|19056|1|19216|14048:6,12810:4,13926:2,12809:2,14227:2|r529:9000;v10856;v10857;v11536
C|23665|Argent Shoulders|290|305|320|335|19059|1|19217|14342:5,12809:2,14227:2|r529:21000;v10856;v10857;v11536
C|23666|Flarecore Robe|300|315|330|345|19156|1|19219|14342:10,17010:2,17011:3,7078:6,14227:4|v12944;r59:9000;l
C|23667|Flarecore Leggings|300|315|330|345|19165|1|19220|14342:8,17010:5,17011:3,7078:10,14227:4|v12944;r59:21000
C|24091|Bloodvine Vest|300|315|330|345|19682|1|19764|14342:3,19726:5,12804:4,14048:4,14227:2|v14921;r270:21000
C|24092|Bloodvine Leggings|300|315|330|345|19683|1|19765|14342:4,19726:4,12804:4,14048:4,14227:2|v14921;r270:9000
C|24093|Bloodvine Boots|300|315|330|345|19684|1|19766|14342:3,19726:3,12810:4,14048:4,14227:4|v14921;r270:3000
C|24901|Runed Stygian Leggings|285|300|315|330|20538|1|20546|14048:6,20520:8,14256:6,14227:2|w
C|24902|Runed Stygian Belt|285|300|315|330|20539|1|20548|14048:2,20520:6,14256:2,12810:2,14227:2|x
C|24903|Runed Stygian Boots|285|300|315|330|20537|1|20547|14048:4,20520:6,14256:4,12810:2,14227:2|x
C|26085|Soul Pouch|215|230|245|260|21340|1|21358|14048:6,8170:4,7972:2,14341:1|v6568
C|26086|Felcloth Bag|285|260|275|290|21341|1|0|14256:12,12810:6,20520:2,14227:4|x
C|26087|Core Felcloth Bag|300|315|330|345|21342|1|21371|14256:20,17012:16,19726:8,7078:4,14227:4|d12264:1.4;d12259:1.4;d12118:1.4
C|26403|Festival Dress|205|220|235|250|21154|1|21722|14048:4,4625:2,2604:2,14341:1|q8878
C|26407|Festival Suit|205|220|235|250|21542|1|21723|14048:4,4625:2,2604:2,14341:1|q8878
C|27658|Enchanted Mageweave Pouch|190|205|220|235|22246|1|22307|4339:4,11137:4,8343:2|v1318;v3012;v3346;v4228;v4617;v5158;v5757;v5758;v15419
C|27659|Enchanted Runecloth Bag|230|245|260|275|22248|1|22308|14048:5,16203:2,14341:2|v15419
C|27660|Big Bag of Enchantment|255|270|285|300|22249|1|22309|14048:6,14344:4,12810:4,14227:4|d11487:0
C|27724|Cenarion Herb Bag|230|245|260|275|22251|1|22310|14048:5,8831:10,11040:8,14341:2|v15179;r609:3000
C|27725|Satchel of Cenarius|255|270|285|300|22252|1|22312|14048:6,14342:2,13468:1,14227:4|v15179;r609:21000
C|28205|Glacial Gloves|315|315|330|345|22654|1|0|22682:5,14048:4,7080:4,14227:4|x
C|28207|Glacial Vest|315|315|330|345|22652|1|0|22682:7,14048:8,7080:6,14227:8|x
C|28208|Glacial Cloak|315|315|330|345|22658|1|0|22682:5,14048:4,7080:2,14227:4|x
C|28209|Glacial Wrists|315|315|330|345|22655|1|0|22682:4,14048:2,7080:2,14227:4|x
C|28210|Gaea's Embrace|300|315|330|345|22660|1|22683|19726:1,14342:2,12803:4,14227:4|v15179;r609:21000
C|28480|Sylvan Vest|300|315|330|345|22756|1|22774|14048:4,19726:2,12803:2,14227:2|v15179;r609:21000
C|28481|Sylvan Crown|300|315|330|345|22757|1|22773|14048:4,14342:2,12803:2,14227:2|v15179;r609:9000
C|28482|Sylvan Shoulders|300|315|330|345|22758|1|22772|14048:2,12803:4,14227:2|v15179;r609:3000
C|44950|Green Winter Clothes|250|250|252|255|34087|1|34261|14048:4,2997:1,2605:2,14341:1|v13420;v13429;v13432
C|44958|Red Winter Clothes|250|250|252|255|34085|1|34319|14048:4,2997:1,2604:2,14341:1|v13433;v13435
C|428424|Phoenix Bindings|125|125|137|150|210781|1|211247|2997:6,814:2,2321:2|d4663:0
C|435827|Hyperconductive Arcano-Filament|200|200|210|220|213379|1|215368|4339:2,213378:5,8343:5|x
C|435841|Invoker's Cord|150|170|185|200|215366|1|215369|4305:3,1210:1,2321:1,4340:1|v3364;v4168;d531:0;l
C|435848|Invoker's Mantle|150|170|185|200|215365|1|215370|4305:4,4340:4,2321:1,6260:4|v3364;v4168;d429:0;l
C|461727|Leather-Reinforced Runecloth Bag|300|315|330|345|227844|1|228121|14048:5,8170:2,14341:1,15407:1|x
C|1227723|Crusader's Knapsack|250|260|262|265|239147|1|239149|12811:1,14048:14,2604:8,14227:3|x
C|1227724|Crimson Dawnwoven Bag|290|300|302|305|239148|1|239150|12938:1,14048:24,2604:4,12808:2,12811:2|x
C|1229504|Faction Banner|20|20|20|20|279972|1|0|2996:1,2320:1|s2399:0;s2855:0;s3363:0;s3523:0;s3704:0;s4576:0;s11048:0;s11049:0;p100;q96102;q97937;q97961;q97972
C|1257013|Linen Reagent Bag|5|30|47|65|253664|1|253665|2996:6,2320:6|v1347;v1454;v1672;v2394;v2672;v3005;v3096;v3364;v3485;v4168;v4577;v5154;v5944;v6567;v6568;v6574;v7940;v242498;v252380;v254695;v256575;v258415;v258463;v258466;v258568;v258572
C|1257017|Woolen Reagent Bag|70|75|92|110|253667|1|253668|2997:3,2321:1,249409:1|v1347;v1454;v1672;v2394;v2672;v3005;v3096;v3364;v3485;v4168;v4577;v5154;v5944;v6567;v6568;v6574;v7940;v242498;v252380;v254695;v256575;v258415;v258463;v258466;v258568;v258572
C|1257368|Novice Arcanist's Sash|35|55|55|55|253885|1|253886|2996:8,2321:2,2455:2|t500:75
C|1257369|Novice Ardent's Sash|35|55|55|55|253887|1|253888|2996:8,2321:2,118:2|t500:75
C|1257370|Pristine Boots|60|85|102|120|253889|1|253890|2997:8,2321:2,249409:2,249427:1|v248202;v256735
C|1257371|Silky Boots|60|85|102|120|253891|1|253892|2997:8,2321:2,249409:2,3182:1|v248202;v256735
C|1257372|Flame Boots|60|85|102|120|253893|1|253894|2997:8,2321:2,249409:2,6371:1|v248202;v256735
C|1257373|Shadow Boots|60|85|102|120|253895|1|253896|2997:8,2321:2,249409:2,1210:1|v248202;v256735
C|1257374|Pearly Boots|60|85|102|120|253897|1|253898|2997:8,2321:2,249409:2,5498:1|v248202;v256735
C|1257375|Shining Boots|60|85|102|120|253899|1|253900|2997:8,2321:2,249409:2,249391:1|v248202;v256735
C|1257376|Filigreed Pristine Gown|75|80|80|80|253901|1|253902|2997:8,2321:4,249409:1,249427:2|d643:0
C|1257377|Filigreed Silky Gown|75|80|80|80|253903|1|253904|2997:8,2321:4,249409:1,3182:2|d1763:0
C|1257378|Filigreed Flame Gown|75|80|80|80|253905|1|253906|2997:8,2321:4,249409:1,6371:2|d11518:8.3
C|1257379|Filigreed Shadow Gown|75|80|80|80|253907|1|253908|2997:8,2321:4,249409:1,1210:2|d11520:8.3
C|1257380|Filigreed Pearly Gown|75|80|80|80|253909|1|253910|2997:8,2321:4,249409:1,5498:2|d11519:8.3;d11518:7.1;d645:0
C|1257381|Filigreed Shining Gown|75|80|80|80|253911|1|253912|2997:8,2321:4,249409:1,249391:2|d3914:0
C|1257382|Pristine Gloves|75|100|117|135|253913|1|253914|2997:6,2321:4,249409:2,249427:2|v248202;v256735
C|1257383|Silky Gloves|75|100|117|135|253915|1|253916|2997:6,2321:4,249409:2,3182:2|v248202;v256735
C|1257384|Flame Gloves|75|100|117|135|253917|1|253918|2997:6,2321:4,249409:2,6371:2|v248202;v256735
C|1257385|Shadow Gloves|75|100|117|135|253919|1|253920|2997:6,2321:4,249409:2,1210:2|v248202;v256735
C|1257386|Pearly Gloves|75|100|117|135|253921|1|253922|2997:6,2321:4,249409:2,5498:2|v248202;v256735
C|1257387|Shining Gloves|75|100|117|135|253923|1|253924|2997:6,2321:4,249409:2,249391:2|v248202;v256735
C|1257388|Pristine Sash|85|110|127|145|253925|1|253926|4305:4,2321:4,249409:2,249427:3|v248202;v256735
C|1257389|Silky Sash|85|110|127|145|253927|1|253928|4305:4,2321:4,249409:2,3182:3|v248202;v256735
C|1257390|Flame Sash|85|110|127|145|253929|1|253930|4305:4,2321:4,249409:2,6371:3|v248202;v256735
C|1257391|Shadow Sash|85|110|127|145|253931|1|253932|4305:4,2321:4,249409:2,1210:3|v248202;v256735
C|1257392|Pearly Sash|85|110|127|145|253933|1|253934|4305:4,2321:4,249409:2,5498:3|v248202;v256735
C|1257393|Shining Sash|85|110|127|145|253935|1|253936|4305:4,2321:4,249409:2,249391:3|v248202;v256735
C|1257394|Filigreed Pristine Leggings|100|105|105|105|253937|1|253938|4305:8,2321:4,249409:1,249427:4|d4887:0
C|1257395|Filigreed Silky Leggings|100|105|105|105|253939|1|253940|4305:8,2321:4,249409:1,3182:4|d1696:0
C|1257396|Filigreed Flame Leggings|100|105|105|105|253941|1|253942|4305:8,2321:4,249409:1,6371:4|d4887:0;d1696:0
C|1257397|Filigreed Shadow Leggings|100|105|105|105|253943|1|253944|4305:8,2321:4,249409:1,1210:4|d4831:0
C|1257398|Filigreed Pearly Leggings|100|105|105|105|253945|1|253946|4305:8,2321:4,249409:1,5498:4|x
C|1257399|Filigreed Shining Leggings|100|105|105|105|253947|1|253948|4305:8,2321:4,249409:1,249391:4|d639:0
C|1257400|Pristine Circlet|100|125|142|160|253949|1|253950|4305:6,4291:2,249409:2,249427:4,2842:1|v248202;v256735
C|1257401|Silky Circlet|100|125|142|160|253951|1|253952|4305:6,4291:2,249409:2,3182:4,2842:1|v248202;v256735
C|1257402|Flame Circlet|100|125|142|160|253953|1|253954|4305:6,4291:2,249409:2,6371:4,2842:1|v248202;v256735
C|1257403|Shadow Circlet|100|125|142|160|253955|1|253956|4305:6,4291:2,249409:2,1210:4,2842:1|v248202;v256735
C|1257404|Pearly Circlet|100|125|142|160|253957|1|253958|4305:6,4291:2,249409:2,5498:4,2842:1|v248202;v256735
C|1257405|Shining Circlet|100|125|142|160|253959|1|253960|4305:6,4291:2,249409:2,249391:4,2842:1|v248202;v256735
C|1257406|Pristine Gown|110|130|145|160|253961|1|253962|4305:6,4291:2,249409:4,249427:6,2842:2|v248202;v256735
C|1257407|Silky Gown|110|130|145|160|253963|1|253964|4305:6,4291:2,249409:4,3182:6,2842:2|v248202;v256735
C|1257408|Flame Gown|110|130|145|160|253965|1|253966|4305:6,4291:2,249409:4,6371:6,2842:2|v248202;v256735
C|1257409|Shadow Gown|110|130|145|160|253967|1|253968|4305:6,4291:2,249409:4,1210:6,2842:2|v248202;v256735
C|1257410|Pearly Gown|110|130|145|160|253969|1|253970|4305:6,4291:2,249409:4,5498:6,2842:2|v248202;v256735
C|1257411|Shining Gown|110|130|145|160|253971|1|253972|4305:6,4291:2,249409:4,249391:6,2842:2|v248202;v256735
C|1257412|Silk Reagent Bag|125|135|137|140|253973|1|253974|4305:3,4234:2,2321:3,249409:3|v253139;v253140;q92814;r92:3000;d253139:0
C|1257413|Filigreed Pristine Circlet|125|130|130|130|253975|1|253976|4305:8,2321:4,249409:1,249427:6|d6489:0;d1716:0
C|1257414|Filigreed Silky Circlet|125|130|130|130|253977|1|253978|4305:8,2321:4,249409:1,3182:6|d1663:0
C|1257415|Filigreed Flame Circlet|125|130|130|130|253979|1|253980|4305:8,2321:4,249409:1,6371:6|x
C|1257416|Filigreed Shadow Circlet|125|130|130|130|253981|1|253982|4305:8,2321:4,249409:1,1210:6|d7361:0
C|1257417|Filigreed Pearly Circlet|125|130|130|130|253983|1|253984|4305:8,2321:4,249409:1,5498:6|d4829:0
C|1257418|Filigreed Shining Circlet|125|130|130|130|253985|1|253986|4305:8,2321:4,249409:1,249391:6|d1716:0
C|1257419|Pristine Leggings|125|145|160|175|253987|1|253988|4305:8,2321:3,249409:4,249427:8,2842:2|v248202;v256735
C|1257420|Silky Leggings|125|145|160|175|253989|1|253990|4305:8,2321:3,249409:4,3182:8,2842:2|v248202;v256735
C|1257421|Flame Leggings|125|145|160|175|253991|1|253992|4305:8,2321:3,249409:4,6371:8,2842:2|v248202;v256735
C|1257422|Shadow Leggings|125|145|160|175|253993|1|253994|4305:8,2321:3,249409:4,1210:8,2842:2|v248202;v256735
C|1257423|Pearly Leggings|125|145|160|175|253995|1|253996|4305:8,2321:3,249409:4,5498:8,2842:2|v248202;v256735
C|1257424|Shining Leggings|125|145|160|175|253997|1|253998|4305:8,2321:3,249409:4,249391:8,2842:2|v248202;v256735
C|1257425|Earthen Leggings|140|160|175|190|253999|1|254000|4305:4,7067:1,2321:2|d4116:0
C|1257426|Gilded Slippers|150|145|145|145|254001|1|254002|4339:8,8343:4,249430:1,249409:1,3577:1|t1450:150
C|1257427|Frothing Slippers|150|145|145|145|254003|1|254004|4339:8,8343:4,249430:1,249409:1,7079:1|t1450:150
C|1257428|Fiery Slippers|150|145|145|145|254005|1|254006|4339:8,8343:4,249430:2,249409:1,7077:2|t1450:150
C|1257429|Black Slippers|150|145|145|145|254007|1|254008|4339:8,8343:4,249430:1,249409:1,7971:2|t1450:150
C|1257430|Golden Slippers|150|145|145|145|254009|1|254010|4339:8,8343:4,249430:1,249409:1,13926:1|t1450:150
C|1257431|Radiant Slippers|150|145|145|145|254011|1|254012|4339:8,8343:4,249430:1,249409:1,11178:1|t1450:150
C|1257432|Earthen Silk Slippers|145|165|180|195|254013|1|254014|4305:4,7067:1,2321:2,4234:2|d2552:0
C|1257433|Earthen Silk Hood|150|170|185|200|254015|1|254016|4305:4,7067:2,2321:2|d4719:0
C|1257434|Earthen Silk Gloves|160|180|195|210|254017|1|254018|4305:5,7067:2,4291:2|d701:1.4
C|1257435|Earthen Silk Cuffs|165|185|200|215|254019|1|254020|4305:4,7067:1,4291:1|d4359:0
C|1257436|Gilded Handwraps|165|185|200|215|254021|1|254022|4339:6,8343:4,249430:2,249409:1,3577:4|d873:0
C|1257437|Frothing Handwraps|165|185|200|215|254023|1|254024|4339:6,8343:4,249430:2,249409:1,7079:2|v248202;v256735;r2586:3000;r2587:3000
C|1257438|Fiery Handwraps|165|185|200|215|254025|1|254026|4339:6,8343:4,249430:2,249409:1,7077:2|v248202;v256735;r2586:3000;r2587:3000
C|1257439|Black Handwraps|165|185|200|215|254027|1|254028|4339:6,8343:4,249430:2,249409:1,7971:2|v248202;v256735;r2586:3000;r2587:3000
C|1257440|Golden Handwraps|165|185|200|215|254029|1|254030|4339:6,8343:4,249430:2,249409:1,13926:1|v248202;v256735;r2586:3000;r2587:3000
C|1257441|Radiant Handwraps|165|185|200|215|254031|1|254032|4339:6,8343:4,249430:2,249409:1,11178:2|v248202;v256735;r2586:3000;r2587:3000
C|1257442|Earthen Silk Shoulders|170|185|200|215|254033|1|254034|4305:6,7067:2,4291:3|d2907:0
C|1257443|Mageweave Reagent Bag|190|205|210|215|254035|1|254036|4339:2,8343:2,249430:1,249409:1|v248202;v256735;r2586:3000;r2587:3000
C|1257444|Gilded Cord|190|195|195|195|254037|1|254038|4339:8,8343:4,249430:3,249409:2,3577:6|d10082:0
C|1257445|Frothing Cord|190|195|195|195|254039|1|254040|4339:8,8343:4,249430:3,249409:2,7079:6|i4
C|1257446|Fiery Cord|190|195|195|195|254041|1|254042|4339:8,8343:4,249430:3,249409:2,7077:6|d3976:10
C|1257447|Black Cord|190|195|195|195|254043|1|254044|4339:8,8343:4,249430:3,249409:2,7971:6|i4
C|1257448|Golden Cord|190|195|195|195|254045|1|254046|4339:8,8343:4,249430:3,249409:2,13926:1|d6910:0
C|1257449|Radiant Cord|190|195|195|195|254047|1|254048|4339:8,8343:4,249430:3,249409:2,11178:2|d3977:8.3
C|1257450|Nethergeld Shoulders|195|210|225|240|254049|1|254050|4339:8,8343:3,249430:2,249409:2,3577:4|v248202;v256735;r2586:3000;r2587:3000
C|1257451|Netherfroth Shoulders|195|210|225|240|254051|1|254052|4339:8,8343:3,249430:2,249409:2,7079:4|v248202;v256735;r2586:3000;r2587:3000
C|1257452|Netherflame Shoulders|195|210|225|240|254053|1|254054|4339:8,8343:3,249430:2,249409:2,7077:4|v248202;v256735;r2586:3000;r2587:3000
C|1257453|Netherpearl Shoulders|195|210|225|240|254055|1|254056|4339:8,8343:3,249430:2,249409:2,7971:4|v248202;v256735;r2586:3000;r2587:3000
C|1257454|Nethershine Shoulders|195|210|225|240|254057|1|254058|4339:8,8343:3,249430:2,249409:2,13926:1|v248202;v256735;r2586:3000;r2587:3000
C|1257455|Netherlight Shoulders|195|210|225|240|254059|1|254060|4339:8,8343:3,249430:2,249409:2,11178:2|v248202;v256735;r2586:3000;r2587:3000
C|1257456|Nethergeld Cuffs|205|220|235|250|254061|1|254062|4339:10,8343:3,249430:4,249409:2,3577:6|v248202;v256735;r2586:3000;r2587:3000
C|1257457|Netherfroth Cuffs|205|220|235|250|254063|1|254064|4339:10,8343:3,249430:4,249409:2,7079:6|v248202;v256735;r2586:3000;r2587:3000
C|1257458|Netherflame Cuffs|205|220|235|250|254065|1|254066|4339:10,8343:3,249430:4,249409:2,7077:6|v248202;v256735;r2586:3000;r2587:3000
C|1257459|Netherpearl Cuffs|205|220|235|250|254067|1|254068|4339:10,8343:3,249430:4,249409:2,7971:6|v248202;v256735;r2586:3000;r2587:3000
C|1257460|Nethershine Cuffs|205|220|235|250|254069|1|254070|4339:10,8343:3,249430:4,249409:2,13926:1|v248202;v256735;r2586:3000;r2587:3000
C|1257461|Netherlight Cuffs|205|220|235|250|254071|1|254072|4339:10,8343:3,249430:4,249409:2,11178:2|v248202;v256735;r2586:3000;r2587:3000
C|1257462|Ghostweave Cord|215|230|245|260|254073|1|254074|14048:4,9210:1,14227:1,14341:1|d6126:0
C|1257463|Earthenweave Gloves|215|230|245|260|254075|1|254076|14048:6,7076:1,14341:1|d5852:0
C|1257464|Earthenweave Cord|215|230|245|260|254077|1|254078|14048:4,7076:2,14341:1|d4467:8.6
C|1257465|Runecloth Reagent Bag|215|230|245|260|254079|1|254080|14048:4,8170:2,14341:1,249431:1|v248202;v256735;r2586:3000;r2587:3000
C|1257466|Gilded Waistcord|215|230|245|260|254081|1|254082|14048:4,8343:4,249430:4,249409:4,3577:6|v248202;v256735;r2586:3000;r2587:3000
C|1257467|Frothing Waistcord|215|230|245|260|254083|1|254084|14048:4,8343:4,249430:4,249409:4,7079:6|v248202;v256735;r2586:3000;r2587:3000
C|1257468|Fiery Waistcord|215|230|245|260|254085|1|254086|14048:4,8343:4,249430:4,249409:4,7077:6|v248202;v256735;r2586:3000;r2587:3000
C|1257469|Black Waistcord|215|230|245|260|254087|1|254088|14048:4,8343:4,249430:4,249409:4,7971:6|v248202;v256735;r2586:3000;r2587:3000
C|1257470|Golden Waistcord|215|230|245|260|254089|1|254090|14048:4,8343:4,249430:4,249409:4,13926:2|v248202;v256735;r2586:3000;r2587:3000
C|1257471|Radiant Waistcord|215|230|245|260|254091|1|254092|14048:4,8343:4,249430:4,249409:4,11178:2|v248202;v256735;r2586:3000;r2587:3000
C|1257472|Earthenweave Boots|225|240|255|270|254093|1|254094|14048:4,7076:2,8170:2,14341:1|d5297:0
C|1257473|Gilded Gloves|235|240|240|240|254095|1|254096|14048:8,8343:4,249430:2,249409:2,3577:2|d9537:0
C|1257474|Frothing Gloves|235|240|240|240|254097|1|254098|14048:8,8343:4,249430:2,249409:2,7079:2|d12237:0
C|1257475|Fiery Gloves|235|240|240|240|254099|1|254100|14048:8,8343:4,249430:2,249409:2,7077:4|d9024:0
C|1257476|Black Gloves|235|240|240|240|254101|1|254102|14048:8,8343:4,249430:2,249409:2,7971:4|d9056:0
C|1257477|Golden Gloves|235|240|240|240|254103|1|254104|14048:8,8343:4,249430:2,249409:2,13926:1|d7796:0
C|1257478|Radiant Gloves|235|240|240|240|254105|1|254106|14048:8,8343:4,249430:2,249409:2,11178:1|i5
C|1257479|Gilded Sandals|235|250|265|280|254107|1|254108|14048:6,8343:4,249430:6,249409:4,3577:6,249427:4|v248202;v256735;r2586:9000;r2587:9000
C|1257480|Frothing Sandals|235|250|265|280|254109|1|254110|14048:6,8343:4,249430:6,249409:4,7079:6,249427:4|v248202;v256735;r2586:9000;r2587:9000
C|1257481|Fiery Sandals|235|250|265|280|254111|1|254112|14048:6,8343:4,249430:6,249409:4,7077:6,249427:4|v248202;v256735;r2586:9000;r2587:9000
C|1257482|Black Sandals|235|250|265|280|254113|1|254114|14048:6,8343:4,249430:6,249409:4,7971:6,249427:4|v248202;v256735;r2586:9000;r2587:9000
C|1257483|Golden Sandals|235|250|265|280|254115|1|254116|14048:6,8343:4,249430:6,249409:4,13926:2,249427:4|v248202;v256735;r2586:9000;r2587:9000
C|1257484|Radiant Sandals|235|250|265|280|254117|1|254118|14048:6,8343:4,249430:6,249409:4,11178:2,249427:4|v248202;v256735;r2586:9000;r2587:9000
C|1257485|Earthenweave Mantle|240|255|270|285|254119|1|254120|14048:6,7076:1,14341:1|d1785:0
C|1257486|Earthenweave Vest|250|265|280|295|254121|1|254122|14048:8,7076:1,14341:1|d7523:0
C|1257487|Runecloth Cuffs|250|265|280|295|254123|1|254124|14048:5,14227:1,14341:1|v266901;q95769
C|1257488|Earthenweave Leggings|245|260|275|290|254125|1|254126|14048:6,7076:2,14341:1|d7139:0
C|1257489|Ghostweave Mantle|250|265|280|295|254127|1|254128|14048:5,9210:3,14227:1,14341:1|d5978:0
C|1257490|Ghostweave Boots|255|265|280|295|254129|1|254130|14048:4,9210:2,14227:1,8170:2,14341:1|d8520:0
C|1257491|Earthenweave Cuffs|255|270|285|300|254131|1|254132|14048:5,7076:1,14341:1|d12178:0
C|1257492|Mooncloth Reagent Bag|255|270|285|300|254133|1|254134|14048:4,14342:1,14341:1,249431:10,249430:1,249409:1|r2747:9000;v256629;d256629:0
C|1257493|Ghostweave Hood|260|275|290|305|254135|1|254136|14048:6,9210:3,14227:2,14341:1|d7149:0
C|1257494|Earthenweave Crown|260|275|290|305|254137|1|254138|14048:6,7076:3,14341:1|d1795:0
C|1257495|Bottomless Reagent Bag|300|315|330|345|254139|1|254140|14048:8,14342:4,14344:2,249427:5,14341:2,249428:5,249429:5|d10417:1.3
C|1263032|Spinning Wheel|140|140|140|140|279943|1|273099|4470:2,4305:5,2321:3|d246017:9.1
C|1263080|Loom|300|300|300|300|279959|1|273124|273131:1,14048:4,4470:4|d10436:13.8
C|1263425|Faction Banner|20|20|20|20|279973|1|0|2996:1,2320:1|s1103:0;s1300:0;s1346:0;s5567:0;s252380:0;p100;q96057;q97925;q97950;q97973
C|1277784|Shroud of Stars|300|315|315|315|266150|1|266137|266143:1,14342:12,14048:32|x
C|1292941|Manaflare Pants|300|320|325|330|273904|1|273972|274030:5,14342:3,14048:22,14341:8|v264797
C|1292942|Manaflare Gloves|300|320|325|330|273905|1|273973|274030:3,14342:2,14048:16,14341:8|v264797
C|1292943|Manaflare Mantle|300|320|325|330|273906|1|273974|274030:3,14342:2,14048:16,14341:8|v264797
C|1292944|Manaflare Boots|300|320|325|330|273907|1|273975|274030:3,14342:2,14048:16,14341:8|v264797
C|1292957|Pants of Conviction|300|320|325|330|273920|1|273988|274030:5,14342:3,14048:22,14341:8|v264797
C|1292958|Gloves of Conviction|300|320|325|330|273921|1|273989|274030:3,14342:2,14048:16,14341:8|v264797
C|1292959|Mantle of Conviction|300|320|325|330|273922|1|273990|274030:3,14342:2,14048:16,14341:8|v264797
C|1292960|Treads of Conviction|300|320|325|330|273923|1|273991|274030:3,14342:2,14048:16,14341:8|v264797
C|1292961|Leggings of Conviction|300|320|325|330|273924|1|273992|274030:5,14342:3,14048:22,14341:8|v264797
C|1292962|Handguards of Conviction|300|320|325|330|273925|1|273993|274030:3,14342:2,14048:16,14341:8|v264797
C|1292963|Pauldrons of Conviction|300|320|325|330|273926|1|273994|274030:3,14342:2,14048:16,14341:8|v264797
C|1292964|Boots of Conviction|300|320|325|330|273927|1|273995|274030:3,14342:2,14048:16,14341:8|v264797
C|1292977|Demonheart Leggings|300|320|325|330|273940|1|274008|274030:5,14342:3,14048:22,14341:8|v264797
C|1292978|Demonheart Gloves|300|320|325|330|273941|1|274009|274030:3,14342:2,14048:16,14341:8|v264797
C|1292979|Demonheart Spaulders|300|320|325|330|273942|1|274010|274030:3,14342:2,14048:16,14341:8|v264797
C|1292980|Demonheart Boots|300|320|325|330|273943|1|274011|274030:3,14342:2,14048:16,14341:8|v264797
C|1297120|Venomspew Gloves|285|290|292|295|275604|1|275580|14048:4,14343:1,7082:3,14341:6|r609:3000;v15179;d15179:0
C|1297121|Venomspew Cord|290|295|297|300|275605|1|275581|14048:6,14343:1,7082:3,14341:6|r609:9000;v15179;d15179:0
C|1297122|Venomspew Footpads|295|295|297|300|275606|1|275582|14048:5,14343:1,7082:3,14341:6|r609:9000;v15179;d15179:0
C|1297123|Swarmtender's Gloves|285|290|292|295|275607|1|275583|14048:4,14343:1,7080:3,14341:6|r609:3000;v15179;d15179:0
C|1297124|Swarmtender's Cord|290|295|297|300|275608|1|275584|14048:6,14343:1,7080:3,14341:6|r609:9000;v15179;d15179:0
C|1297125|Swarmtender's Footpads|295|295|297|300|275609|1|275585|14048:5,14343:1,7080:3,14341:6|r609:9000;v15179;d15179:0
C|1301439|Cloudy Stormsewn Vest|60|65|67|70|277010|1|276946|2996:5,2320:2|r2758:9000;v254151
C|1301440|Cloudy Stormsewn Cuffs|50|55|57|60|277011|1|276947|2996:3,2320:3|r2758:3000;v254151
C|1301441|Cloudy Stormsewn Handwraps|55|60|62|65|277012|1|276948|2996:4,2320:4|r2758:3000;v254151
C|1301442|Cloudy Stormsewn Cord|50|55|57|60|277013|1|276949|2996:3,2320:3|r2758:3000;v254151
C|1301443|Cloudy Stormsewn Leggings|60|65|67|70|277014|1|276950|2996:5,2320:2|r2758:9000;v254151
C|1301444|Cloudy Stormsewn Shoes|55|60|62|65|277015|1|276951|2996:4,2320:3|r2758:3000;v254151
C|1301463|Azure Stormsewn Vest|60|65|67|70|277034|1|276970|2996:5,2320:2|r2758:9000;v254151
C|1301464|Azure Stormsewn Cuffs|50|55|57|60|277035|1|276971|2996:3,2320:3|r2758:3000;v254151
C|1301465|Azure Stormsewn Handwraps|55|60|62|65|277036|1|276972|2996:4,2320:4|r2758:3000;v254151
C|1301466|Azure Stormsewn Cord|50|55|57|60|277037|1|276973|2996:3,2320:3|r2758:3000;v254151
C|1301468|Azure Stormsewn Leggings|60|65|67|70|277038|1|276974|2996:5,2320:2|r2758:9000;v254151
C|1301469|Azure Stormsewn Shoes|55|60|62|65|277039|1|276975|2996:4,2320:3|r2758:3000;v254151
C|1301532|Cloudy Stormsewn Cowl|175|185|187|190|277046|1|276982|4305:7,11134:2,8343:1,2324:8|r2787:3000;v264078
C|1301533|Cloudy Stormsewn Epaulets|175|185|187|190|277047|1|276983|4305:5,11134:1,8343:1,2324:6|r2787:3000;v264078
C|1301540|Azure Stormsewn Cowl|175|185|187|190|277054|1|276990|4305:7,11134:2,8343:1,6260:4|r2740:3000;v32287;d32287:0
C|1301541|Azure Stormsewn Epaulets|175|185|187|190|277055|1|276991|4305:5,11134:1,8343:1,6260:3|r2740:3000;v32287;d32287:0
C|1306540|Robes of Fiery Devastation|300|310|317|325|279266|1|279315|274030:3,14342:3,14048:9|x
C|1306541|Mana-infused Cord|300|310|317|325|279267|1|279316|274030:2,14342:2,14048:7|x
C|1306542|Rime-encrusted Boots|300|310|317|325|279268|1|279317|274030:2,14342:2,14048:7|x
C|1306543|Fel Cape|300|310|317|325|279269|1|279318|274030:1,14342:1,14048:5|x
C|1306544|Cloak of Earth and Sky|300|310|317|325|279270|1|279319|274030:1,14342:1,14048:5|x
C|1306545|Felblood Soul Bag|300|310|317|325|279271|1|279320|14256:8,14048:6|x
S|1|16|2963|15
S|16|31|2963|16
S|31|43|8776|12
S|43|55|8776|13
S|55|65|2964|10
S|65|75|2964|11
S|75|88|2402|14
S|88|100|2402|21
S|100|110|3839|10
S|110|120|3839|30
S|120|130|8760|10
S|130|140|3813|10
S|140|150|8489|10
S|150|160|8791|10
S|160|170|8791|10
S|170|185|8799|16
S|185|198|12053|14
S|198|210|12053|18
S|210|225|12072|27
S|225|235|18402|12
S|235|245|18402|21
S|245|254|18423|10
S|254|262|18423|11
S|262|275|1257487|15
S|275|288|1257487|31
S|288|300|18449|35
]==]
local N = NR.profNotes or { pack = ",", way = "", bound = "," }
NR.profNotes = N
N.way = N.way .. "\nI|22682|xLies on the ground/Inside Naxxramas"
N.bound = N.bound .. "14486,14493,18415,18416,18417,18418,211247,215368,239149,239150,253974,254134,254682,266137,275580,275581,275582,275583,275584,275585,276990,276991,279315,279316,279317,279318,279319,279320,"
