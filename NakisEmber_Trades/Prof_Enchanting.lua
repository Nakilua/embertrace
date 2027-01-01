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
NR.profData[333] = [==[
R|1,75,Apprentice,0;50,150,Journeyman,10;125,225,Expert,20;200,300,Artisan,35
V|3371:4,3372:40,4470:38,6217:124,8925:500,11291:4500,17034:200,17035:400,18256:6000,247786:10
W|1210=5;2289=4;2772=1.3;2775=5;3013=4;3829=4;4605=4;5500=10;5637=4;6037=7;6048=4;6338=4;6370=4;6371=4;7067=4;7068=4;7075=4;7076=14;7077=8;7078=14;7079=4;7080=14;7081=4;7082=14;7392=4;7909=10;7971=14;7972=4;8151=4;8152=4;8153=12;8170=2;9224=4;10308=4;10938=1.5;10939=3;10978=5;10998=1.5;11082=3;11083=1.2;11084=7;11128=4;11134=1.5;11135=3;11137=1.4;11138=5;11139=8;11144=4;11174=1.5;11175=3;11176=1.7;11177=5;11178=9;11382=12;11754=12;12359=2;12361=12;12363=40;12735=12;12753=12;12803=14;12808=14;12809=12;12811=12;12938=4;13180=4;13458=4;13468=60;13926=12;14343=6;14344=10;15407=4;16202=2;16203=4;16204=2;16206=4;18512=4;20725=60;234010=3;234011=3;248819=12;248820=12;248822=12;249274=12;249391=12;249399=12;249409=12;249410=12;249424=12;249425=12;249430=12;249431=12;249432=12;249726=12;266140=90;273128=12;274030=90
I|1210=Shadowgem
I|2289=Scroll of Strength II
I|2772=Iron Ore
I|2775=Silver Ore
I|3013=Scroll of Protection
I|3356=Kingsblood
I|3371=Empty Vial
I|3372=Leaded Vial
I|3819=Wintersbite
I|3829=Frost Oil
I|4470=Simple Wood
I|4605=Red-speckled Mushroom
I|4625=Firebloom
I|5500=Iridescent Pearl
I|5637=Large Fang
I|6037=Truesilver Bar
I|6048=Shadow Protection Potion
I|6217=Copper Rod
I|6338=Silver Rod
I|6370=Blackmouth Oil
I|6371=Fire Oil
I|7067=Elemental Earth
I|7068=Elemental Fire
I|7075=Core of Earth
I|7076=Essence of Earth
I|7077=Heart of Fire
I|7078=Essence of Fire
I|7079=Globe of Water
I|7080=Essence of Water
I|7081=Breath of Wind
I|7082=Essence of Air
I|7392=Green Whelp Scale
I|7909=Aquamarine
I|7971=Black Pearl
I|7972=Ichor of Undeath
I|8151=Flask of Mojo
I|8152=Flask of Big Mojo
I|8153=Wildvine
I|8170=Rugged Leather
I|8831=Purple Lotus
I|8838=Sungrass
I|8925=Crystal Vial
I|9224=Potion of Demon Slaying
I|10308=Scroll of Intellect IV
I|10938=Lesser Magic Essence
I|10939=Greater Magic Essence
I|10940=Strange Dust
I|10978=Small Glimmering Shard
I|10998=Lesser Astral Essence
I|11082=Greater Astral Essence
I|11083=Soul Dust
I|11084=Large Glimmering Shard
I|11128=Golden Rod
I|11134=Lesser Mystic Essence
I|11135=Greater Mystic Essence
I|11137=Vision Dust
I|11138=Small Glowing Shard
I|11139=Large Glowing Shard
I|11144=Truesilver Rod
I|11174=Lesser Nether Essence
I|11175=Greater Nether Essence
I|11176=Dream Dust
I|11177=Small Radiant Shard
I|11178=Large Radiant Shard
I|11291=Star Wood
I|11382=Blood of the Mountain
I|11754=Black Diamond
I|12359=Thorium Bar
I|12361=Blue Sapphire
I|12363=Arcane Crystal
I|12735=Frayed Abomination Stitching
I|12753=Skin of Shadow
I|12803=Living Essence
I|12808=Essence of Undeath
I|12809=Guardian Stone
I|12811=Righteous Orb
I|12938=Blood of Heroes
I|13180=Stratholme Holy Water
I|13467=Icecap
I|13468=Black Lotus
I|13926=Golden Pearl
I|14343=Small Brilliant Shard
I|14344=Large Brilliant Shard
I|15407=Cured Rugged Hide
I|16202=Lesser Eternal Essence
I|16203=Greater Eternal Essence
I|16204=Illusion Dust
I|16206=Arcanite Rod
I|17034=Maple Seed
I|17035=Stranglethorn Seed
I|18256=Imbued Vial
I|18512=Larval Acid
I|20725=Nexus Crystal
I|247786=Mote of Magic
I|248819=Fel Crystal
I|248820=Torbernite
I|248822=Death Lotus
I|249274=Stranglevine
I|249391=Pyrite
I|249399=Frilled Lichen
I|249409=Cerulean Dye
I|249410=Sulfuric Acid
I|249424=Rosecap
I|249425=Bauxite
I|249430=Magenta Dye
I|249431=Viridian Dye
I|249432=Sandpaper
I|249726=Azerothium Bar
I|266140=Scholomance Ritual Candle
I|273128=Maker's Spark
I|274030=Malleable Essence of Nature
Q|6984|A Smokywood Pastures' Thank You!|13418|60|H|feast
Q|7045|A Smokywood Pastures' Thank You!|13433|60|A|feast
Q|8769|A Ticking Present|o180748|40|B|feast
Q|92755|Mysterious Mysticism|253096|35|A|30|1370=Stealing Supplies
Q|96059|Camping 101: Enchanting|11065|6|A|4|95998=The Great Outdoors
Q|96422|Dust to Dust|264797|60|B|60
Q|97901|Camping 101: Enchanting|265809|6|H|4|95998=The Great Outdoors
Q|97917|Camping 101: Enchanting|263399|6|A|4|95998=The Great Outdoors
Q|97929|Camping 101: Enchanting|265810|6|H|4|95998=The Great Outdoors
Q|97940|Camping 101: Enchanting|265811|6|A|4|95998=The Great Outdoors
Q|97953|Camping 101: Enchanting|265812|6|H|4|95998=The Great Outdoors
Q|98284|Camping 101: Enchanting|263664|6|H|4|95998=The Great Outdoors
Q|98286|Camping 101: Enchanting|263664|6|A|4|95998=The Great Outdoors
F|59|Thorium Brotherhood|
F|92|Gelkis Clan Centaur|
F|270|Zandalar Tribe|
F|529|Argent Dawn|
F|576|Timbermaw Hold|
F|609|Cenarion Circle|
F|749|Hydraxian Waterlords|
F|2586|Azeroth Commerce Authority|A
F|2587|Durotar Supply and Logistics|H
F|2747|Barkskin Burrow|
F|2765|Guardians of Hyjal|
O|180748|Ticking Present|B|1454|52.0|69.5|Orgrimmar or Ironforge|
T|6218|Runed Copper Rod|6339,11130,11145,16207|m7421|7418,7420,7426,7428,7443,7454,7457,7745,7748,7766,7771,7776,7779,7782,7786,7788,7793,13378,13380,13421,14293,14807,25124,1245320,1245321,1248458,1248459
T|6339|Runed Silver Rod|11130,11145,16207|m7795|7857,7859,7861,7863,7867,13419,13464,13485,13501,13503,13522,13529,13536,13538,13607,13612,13617,13620,13622,13626,25125,448624,1248460,1248703,1248739,1248745,1248748,1248752,1248754,1248755,1248757,1248760,1248805,1248974,1249006,1249015,1249061,1249064,1249069,1249070,1249071
T|11130|Runed Golden Rod|11145,16207|m13628|13631,13635,13637,13640,13642,13644,13646,13648,13653,13655,13657,13659,13661,13663,13687,13689,13693,13695,13698,13700,14809,14810,21931,25126,435481,435903,439134,439156,1248461,1248497,1263056
T|11145|Runed Truesilver Rod|16207|m13702|13746,13794,13815,13817,13822,13836,13841,13846,13858,13868,13882,13887,13890,13898,13905,13915,13917,13931,13933,13935,13937,13939,13941,13943,13945,13947,13948,17180,17181,20008,20009,20010,20011,20012,20013,20014,20015,20016,20017,20020,20023,20024,20026,20028,20029,25127,25128,463866,463869,1248498,1248500,1248505,1248509,1248510,1248511,1248515,1248528,1248599,1248661,1248665,1249019,1249057,1249058,1249059,1249060,1328948
T|16207|Runed Arcanite Rod||m20051|20025,20030,20031,20032,20033,20034,20035,20036,22749,22750,23799,23800,23801,23802,23803,23804,25072,25073,25074,25078,25079,25080,25081,25082,25083,25084,25086,25129,25130,27837,463871,471400,1213622,1213626,1217189,1217203,1219577,1219578,1219579,1219580,1219581,1219587,1220623,1220624,1231128,1231139,1231164,1232172,1248607,1248636,1248640,1248645,1248650,1248668,1249128,1249152,1249154,1294054
T|0|the Black Forge||x|15596,1249107,1249112,1249114
T|0|an arcane forge||x|1248650,1249128,1249152,1249154,1306520,1306521,1306522,1306523,1306524,1306525
T|0|the Sacred Moonstone||x|1277781
M|92755|11135:3
N|674|Venture Co. Strip Miner|B|1434|41.0|43.6||north of The Cape of Stranglethorn|
N|764|Swampwalker|B|1435|14.9|38.7||Misty Valley|
N|765|Swampwalker Elder|B|1435|10.1|32.3||Misty Valley|
N|785|Skeletal Warder|B|1431|16.3|32.7||Forlorn Rowe|
N|989|Banalash|H|1435|44.6|56.8||Stonard|
N|1051|Dark Iron Dwarf|B|1437|48.2|17.3||Dun Modr|
N|1052|Dark Iron Saboteur|B|1437|46.8|16.4||Dun Modr|
N|1053|Dark Iron Tunneler|B|1437|46.0|16.9||Dun Modr|
N|1190|Mountain Boar|B|1432|35.5|34.0||south of Silver Stream Mine|
N|1318|Jessara Cordell|A|1453|53.0|74.1||The Canals|
N|2069|Moonstalker|B|1439|43.5|67.8||Twilight Vale|
N|2246|Syndicate Assassin|B|1416|39.2|19.2||Dandred's Fold|
N|2376|Torn Fin Oracle|B|1424|45.1|67.3||Western Strand|
N|2381|Micha Yance|A|1424|49.0|55.1||Southshore|
N|2556|Witherbark Headhunter|B|1417|68.3|80.1||Witherbark Village|
N|2557|Witherbark Shadow Hunter|B|1417|67.6|81.0||Witherbark Village|
N|2558|Witherbark Berserker|B|1417|24.0|65.2||Stromgarde Keep|
N|2567|Boulderfist Magus|B|1417|54.2|77.7||Boulderfist Hall|
N|2587|Syndicate Pathstalker|B|1417|31.5|28.3||Northfold Manor|
N|2642|Vilebranch Shadowcaster|B|1425|65.7|72.0||Jintha'Alor|
N|2720|Dustbelcher Ogre Mage|B|1418|8.1|90.9||Dustbelch Grotto|
N|2736|Greater Rock Elemental|B|1418|4.1|80.1||Camp Cagg|
N|2821|Keena|H|1417|74.0|32.7||Hammerfall|
N|2893|Stonevault Bonesnapper|B|1418|50.0|67.3||Agmond's End|
N|3012|Nata Dawnstrider|H|1456|45.1|39.0|||
N|3240|Stormsnout|B|1413|52.8|56.6||Bramblescar|
N|3269|Razormane Geomancer|B|1413|59.1|24.2||Thorn Hill|
N|3283|Venture Co. Enforcer|B|1413|60.5|3.8||Boulder Lode Mine|
N|3346|Kithas|H|1454|53.7|37.9||The Drag|
N|3381|Southsea Brigand|B|1413|63.6|44.4||The Merchant Coast|
N|3537|Zixil|B|1424|55.6|34.8||southeast of Darrow Hill|Walks between Tarren Mill and Southshore
N|3715|Wrathtail Sea Witch|B|1440|10.9|28.6||The Zoram Strand|
N|3725|Dark Strand Cultist|B|1440|31.1|30.3||The Ruins of Ordil'Aran|
N|3834|Crazed Ancient|B|1440|57.3|31.4||Nightsong Woods|
N|3840|Druid of the Fang|B|1413|46.0|36.5|Wailing Caverns||
N|3919|Withered Ancient|B|1440|54.7|34.4||Nightsong Woods|
N|3923|Thistlefur Den Watcher|B|1440|41.6|33.6||Thistlefur Village|
N|3954|Dalria|A|1440|35.1|52.0||Astranaar|
N|4029|Blackened Ancient|B|1442|30.9|64.7||The Charred Vale|
N|4228|Vaean|A|1457|58.6|14.7||Craftsmen's Terrace|
N|4229|Mythrin'dir|A|1457|61.0|17.7||Craftsmen's Terrace|
N|4329|Firemane Scout|B|1445|38.3|66.4||The Den of Flame|
N|4421|Charlga Razorflank|B|1413|42.9|90.2|Razorfen Kraul||
N|4494|Scarlet Spellbinder|B|1422|54.9|23.6||east of Northridge Lumber Camp|
N|4511|Agam'ar|B|1413|42.9|90.2|Razorfen Kraul||
N|4561|Daniel Bartlett|H|1458|64.3|37.8||Trade Quarter|
N|4617|Thaddeus Webb|H|1458|62.0|60.7||The Apothecarium|
N|4681|Mage Hunter|B|1443|56.7|75.6||Mannoroc Coven|
N|5158|Tilli Thistlefuzz|A|1455|61.5|44.1||The Great Forge|
N|5254|Woodpaw Mystic|B|1444|68.6|55.1||Woodpaw Hills|
N|5259|Atal'ai Witch Doctor|B|1435|69.9|53.5|Sunken Temple||
N|5336|Hatecrest Sorceress|B|1444|26.9|69.1||Isle of Dread|
N|5623|Wastewander Assassin|B|1446|64.2|39.3||Waterspring Field|
N|5695|Vance Undergloom|H|1420|61.7|51.7||Brill|
N|5757|Lilly|H|1421|43.1|50.9||northwest of Olsen's Farthing|
N|5758|Leo Sarn|H|1421|54.0|82.2||north of The Greymane Wall|
N|6109|Azuregos|B|1447|56.8|78.7||south of Southridge Beach|
N|6196|Spitelash Myrmidon|B|1447|48.3|48.3||The Shattered Strand|
N|6201|Legashi Rogue|B|1447|57.0|21.0||Legashi Encampment|
N|6206|Caverndeep Burrower|B|1426|24.3|39.8|Gnomeregan||
N|6556|Muculent Ooze|B|1449|72.6|68.1||The Marshlands|
N|7154|Deadwood Gardener|B|1448|48.8|90.4||Deadwood Village|
N|7372|Deadwind Warlock|B|1419|34.7|26.2||east of The Vice|
N|7524|Anguished Highborne|B|1452|56.5|43.2||The Ruins of Kel'Theril|
N|8976|Hematos|B|1428|16.6|56.2||Draco'dar|
N|9024|Pyromancer Loregrain|B|1427|34.8|85.3|Blackrock Depths||
N|9025|Lord Roccor|B|1427|34.8|85.3|Blackrock Depths||
N|9198|Spirestone Mystic|B|1427|34.8|85.3|Lower Blackrock Spire||
N|9438|Dark Keeper Bethek|B|1427|34.8|85.3|Blackrock Depths||
N|9447|Scarlet Warder|B|1423|71.6|71.2||Tyr's Hand|
N|9452|Scarlet Enchanter|B|1423|72.6|70.1||Tyr's Hand|
N|9816|Pyroguard Emberseer|B|1427|34.8|85.3|Lower Blackrock Spire||
N|10317|Blackhand Elite|B|1427|34.8|85.3|Lower Blackrock Spire||
N|10398|Thuzadin Shadowcaster|B|1423|26.5|10.4|Stratholme (Service Gate)||
N|10399|Thuzadin Acolyte|B|1423|26.5|10.4|Stratholme (Service Gate)||
N|10421|Crimson Defender|B|1423|26.5|10.4|Stratholme (Main Gate)||
N|10422|Crimson Sorcerer|B|1423|26.5|10.4|Stratholme||
N|10424|Crimson Gallant|B|1423|26.5|10.4|Stratholme (Main Gate)||
N|10469|Scholomance Adept|B|1422|69.7|73.2|Scholomance||
N|10498|Spectral Tutor|B|1422|69.7|73.2|Scholomance||
N|10499|Spectral Researcher|B|1422|69.7|73.2|Scholomance||
N|10596|Mother Smolderweb|B|1427|34.8|85.3|Lower Blackrock Spire||
N|10856|Argent Quartermaster Hasana|B|1420|83.2|68.2||The Bulwark|
N|10857|Argent Quartermaster Lightspark|B|1422|42.8|83.8||Chillwind Camp|
N|11065|Thonys Pillarstone|A|1455|59.0|45.2||The Great Forge|
N|11189|Qia|B|1452|61.2|37.2||Everlook|
N|11536|Quartermaster Miranda Breechlock|B|1423|71.7|50.2||Light's Hope Chapel|
N|11557|Meilosh|B|1450|31.5|92.0||northeast of Felpaw Village|
N|12022|Lorelae Wintersong|B|1450|48.2|40.0||Nighthaven|
N|12043|Kulwia|H|1442|45.4|59.4||Sun Rock Retreat|
N|12118|Lucifron|B|1427|34.8|85.3|Molten Core||
N|12259|Gehennas|B|1427|34.8|85.3|Molten Core||
N|12264|Shazzrah|B|1427|34.8|85.3|Molten Core||
N|12397|Lord Kazzak|B|1419|35.6|74.3||The Tainted Scar|
N|12944|Lokhtos Darkbargainer|B|1427|34.8|85.3|Blackrock Depths||
N|13089|Coldmine Guard|H|1459|45.3|71.2|Alterac Valley||
N|13418|Kaymard Copperpinch|B|1454|53.4|66.9||Valley of Strength|Winter Veil only
N|13433|Wulmort Jinglepocket|B|1455|33.4|67.8|||Winter Veil only
N|14448|Molt Thorn|B|1435|22.8|46.0||east of Splinterspear Junction|
N|14476|Krellack|B|1451|59.8|19.6||west of Staghelm Point|
N|14890|Taerar|B|1440|94.2|35.7||Bough Shadow|
N|14921|Rin'wosho the Trader|B|1434|15.1|16.0||Yojamba Isle|
N|15275|Emperor Vek'nilash|B|1451|28.6|92.3|Temple of Ahn'Qiraj||
N|15276|Emperor Vek'lor|B|1451|28.6|92.3|Temple of Ahn'Qiraj||
N|15339|Ossirian the Unscarred|B|1451|28.6|92.3|Ruins of Ahn'Qiraj||
N|15369|Ayamiss the Hunter|B|1451|28.6|92.3|Ruins of Ahn'Qiraj||
N|15370|Buru the Gorger|B|1451|28.6|92.3|Ruins of Ahn'Qiraj||
N|15419|Kania|B|1451|52.0|39.7||Cenarion Hold|
N|16080|Mor Grayhoof|B|1427|34.8|85.3|Upper Blackrock Spire||
N|248199|Beneris|H|1413|49.7|29.8||west of The Crossroads|
N|250023|Blackmaw Thrall|B|1452|66.1|85.6||Darkwhisper Gorge|
N|250626|Skeletal Soldier|B|1458|72.4|11.4|Ruins of Lordaeron||
N|253096|Halea|B|1443|35.5|92.2||Gelkis Village|
N|253139|Gorhak|B|1443|66.3|79.5||Magram Village|
N|253140|Molkar|B|1443|35.7|92.1||Gelkis Village|
N|256503|Elder Nightsaber|B||||Hyjal Summit||
N|256629|Dala Fairmaw|B|2482|21.0|78.7||southwest of Malorne's Retreat|
N|256732|Alynsia|A|1433|11.2|71.6||Three Corners|
N|257004|Eaysaa Brightgust|B|2521|59.2|76.4||Valanaar|
N|261809|Nanaya|B|1449|48.0|6.0|The Shaper's Terrace||
N|262684|Seeping Slime|B|1449|48.0|6.0|The Shaper's Terrace||
N|263396|Dark Iron Looter|B||||Hall of Thanes||
N|263399|Sam Sarsaparilla|A|1429|44.9|63.2||Goldshire|
N|263664|Raan Wildwind|B|2521|41.8|44.7||Shen'dar Village|
N|264797|Aisarra Nightmeadow|B|2482|71.0|51.0||Summit of Eternity|
N|265809|Brakk|H|1411|52.1|47.3||east of Razormane Grounds|
N|265810|Kaga Wildhoof|H|1412|46.2|67.2||Stonebull Lake|
N|265811|Lyreena Duskblade|A|1438|57.6|56.6||east of Dolanaar|
N|265812|Eleanor Shackleton|H|1420|57.2|55.5||east of Cold Hearth Manor|
C|7418|Enchant Bracer - Inferior Stamina|1|20|22|25|0|1|0|247786:1|a
C|7420|Enchant Chest - Inferior Stamina|15|70|90|110|0|1|0|10940:1|t50:75
C|7421|Runed Copper Rod|1|5|7|10|6218|1|0|6217:1,247786:1|a
C|7426|Enchant Chest - Minor Absorption|40|90|110|130|0|1|0|10938:1|t100:75
C|7428|Enchant Bracer - Minor Deflect|1|80|100|120|0|1|0|10938:1|a
C|7443|Enchant Chest - Minor Intellect|20|80|100|120|0|1|6342|10938:1|v1318;v3012;v3346;v257004;v5695;v4228;v4617;v5158;v5757;v5758;v15419
C|7454|Enchant Cloak - Minor Resistance|45|95|115|135|0|1|0|10940:1,10938:1|t100:75
C|7457|Enchant Bracer - Minor Stamina|50|100|120|140|0|1|0|10940:2|t250:75
C|7745|Enchant 2H Weapon - Minor Impact|100|130|150|170|0|1|0|10940:1,10978:1|t500:150
C|7748|Enchant Chest - Lesser Stamina|60|105|125|145|0|1|0|10940:1,10938:1|t250:75
C|7766|Enchant Bracer - Minor Spirit|60|105|125|145|0|1|6344|10938:1|d263396:2.9;d250626:1.9
C|7771|Enchant Cloak - Minor Protection|70|110|130|150|0|1|6345|10940:2|t200:75
C|7776|Enchant Chest - Lesser Intellect|80|115|135|155|0|1|6346|10938:2|v3346;v5757;d3715:0;l
C|7779|Enchant Bracer - Minor Agility|80|115|135|155|0|1|0|10940:1,10938:2|t400:150
C|7782|Enchant Bracer - Minor Strength|80|115|135|155|0|1|6347|10940:3|d1190:8.3;d2069:3.7
C|7786|Enchant Weapon - Minor Beastslayer|90|120|140|160|0|1|6348|10940:2,10939:1|d3269:2.6;d3381:1.1
C|7788|Enchant Weapon - Minor Striking|90|120|140|160|0|1|0|10940:1,10938:1,10978:1|t500:150
C|7793|Enchant 2H Weapon - Lesser Intellect|100|130|150|170|0|1|6349|10938:4|v3012;v3346;v5158;v5758
C|7795|Runed Silver Rod|100|130|150|170|6339|1|0|6338:1,10940:3,10938:4,1210:1|t1000:150
C|7857|Enchant Chest - Stamina|120|145|165|185|0|1|0|10940:2,10998:1|t1000:150
C|7859|Enchant Bracer - Lesser Spirit|120|145|165|185|0|1|6375|10998:1|w16:27
C|7861|Enchant Cloak - Lesser Fire Resistance|125|150|170|190|0|1|0|6371:1,10998:1|t1250:150
C|7863|Enchant Boots - Minor Stamina|125|150|170|190|0|1|6376|10940:4|t1400:150
C|7867|Enchant Boots - Minor Agility|125|150|170|190|0|1|6377|10940:3,10998:1|v3012;v3537
C|13378|Enchant Shield - Minor Stamina|105|130|150|170|0|1|0|10998:1,10940:1|t600:150
C|13380|Enchant 2H Weapon - Lesser Spirit|110|135|155|175|0|1|11038|10998:1,10940:3|w16:28
C|13419|Enchant Cloak - Minor Agility|110|135|155|175|0|1|11039|10998:1|v3954;v12043;d3240:7.7;d3840:0.97
C|13421|Enchant Cloak - Lesser Protection|115|140|160|180|0|1|0|10940:3,10978:1|t800:150
C|13464|Enchant Shield - Lesser Protection|115|140|160|180|0|1|11081|10940:1,10978:1|d3283:3.6
C|13485|Enchant Shield - Lesser Spirit|130|155|175|195|0|1|0|10998:1,10940:2|t1500:150
C|13501|Enchant Bracer - Lesser Stamina|130|155|175|195|0|1|0|11083:1|t1500:150
C|13503|Enchant Weapon - Lesser Striking|140|165|185|205|0|1|0|11083:1,11084:1|t2000:150
C|13522|Enchant Cloak - Lesser Shadow Resistance|135|160|180|200|0|1|11098|10998:1,6048:1|d4511:5.3
C|13529|Enchant 2H Weapon - Lesser Impact|145|170|190|210|0|1|0|11083:1,11084:1|t2400:150
C|13536|Enchant Bracer - Lesser Strength|140|165|185|205|0|1|11101|11083:1|v3954;v12043
C|13538|Enchant Chest - Lesser Absorption|140|165|185|205|0|1|0|10940:1,10998:1,11084:1|t2500:150
C|13607|Enchant Chest - Intellect|145|170|190|210|0|1|0|11082:1|t2400:150
C|13612|Enchant Gloves - Mining|145|170|190|210|0|1|11150|11083:1,2772:1|d1052:2.5;d1053:2.44;d1051:2.34
C|13617|Enchant Gloves - Herbalism|145|170|190|210|0|1|11151|11083:1,3356:1|d4029:2.44;d3919:2.16;d3834:1.86
C|13620|Enchant Gloves - Fishing|145|170|190|210|0|1|11152|11083:1,6370:1|d2376:2
C|13622|Enchant Bracer - Lesser Intellect|150|175|195|215|0|1|0|11082:1|t2500:150
C|13626|Enchant Chest - Minor Stats|150|175|195|215|0|1|0|10998:1,11083:1,11084:1|t2500:150
C|13628|Runed Golden Rod|150|175|195|215|11130|1|0|11128:1,5500:1,11082:1,11083:1|t2500:150
C|13631|Enchant Shield - Lesser Stamina|155|175|195|215|0|1|0|11134:1|t2600:225
C|13635|Enchant Cloak - Defense|155|175|195|215|0|1|0|11138:1,11083:1|t2600:225
C|13637|Enchant Boots - Lesser Agility|160|180|200|220|0|1|0|11083:1|t2800:225
C|13640|Enchant Chest - Greater Stamina|160|180|200|220|0|1|0|11083:2|t2700:225
C|13642|Enchant Bracer - Spirit|165|185|205|225|0|1|0|11134:1|t2800:225
C|13644|Enchant Boots - Lesser Stamina|170|190|210|230|0|1|0|11083:2|t2800:225
C|13646|Enchant Bracer - Lesser Deflection|170|190|210|230|0|1|11163|11134:1,11083:1|v2381;v2821
C|13648|Enchant Bracer - Stamina|170|190|210|230|0|1|0|11083:3|t2800:225
C|13653|Enchant Weapon - Lesser Beastslayer|175|195|215|235|0|1|11164|5637:1,11138:1|d785:4.8;d3923:0
C|13655|Enchant Weapon - Lesser Elemental Slayer|175|195|215|235|0|1|11165|7067:1,11138:1|d6206:7.7
C|13657|Enchant Cloak - Fire Resistance|175|195|215|235|0|1|0|11134:1,7068:1|t3000:225
C|13659|Enchant Shield - Spirit|180|200|220|240|0|1|0|11134:1,11137:1|t3200:225
C|13661|Enchant Bracer - Strength|180|200|220|240|0|1|0|11137:1|t3600:225
C|13663|Enchant Chest - Greater Intellect|185|205|225|245|0|1|0|11134:1|t3800:225
C|13687|Enchant Boots - Lesser Spirit|190|210|230|250|0|1|11167|11134:2|w32:44
C|13689|Enchant Shield - Lesser Block|195|215|235|255|0|1|11168|11135:1,11137:1,11139:1|w
C|13693|Enchant Weapon - Striking|195|215|235|255|0|1|0|11135:1,11139:1|t4000:225
C|13695|Enchant 2H Weapon - Impact|200|220|240|260|0|1|0|11137:2,11139:1|t4000:225
C|13698|Enchant Gloves - Skinning|200|220|240|260|0|1|11166|11137:1,7392:1|d2556:2.12;d2557:2.06;d2558:1.7
C|13700|Enchant Chest - Lesser Stats|200|220|240|260|0|1|0|11135:1,11137:1,11139:1|t4000:225
C|13702|Runed Truesilver Rod|200|220|240|260|11145|1|0|11144:1,7971:1,11135:1,11137:1|t4000:225
C|13746|Enchant Cloak - Greater Defense|205|225|245|265|0|1|0|11137:1|t4200:225
C|13794|Enchant Cloak - Resistance|205|225|245|265|0|1|0|11174:1|t4200:225
C|13815|Enchant Gloves - Agility|210|230|250|270|0|1|0|11137:1|t4400:225
C|13817|Enchant Shield - Stamina|210|230|250|270|0|1|11202|11137:2|d2587:2.3
C|13822|Enchant Bracer - Intellect|210|230|250|270|0|1|0|11174:1|t4400:225
C|13836|Enchant Boots - Stamina|215|235|255|275|0|1|0|11137:2|t4600:225
C|13841|Enchant Gloves - Advanced Mining|215|235|255|275|0|1|11203|11137:2,6037:1|d674:12.5
C|13846|Enchant Bracer - Greater Spirit|220|240|260|280|0|1|11204|11174:1,11137:1|d2893:2
C|13858|Enchant Chest - Superior Stamina|220|240|260|280|0|1|0|11137:3|t4800:225
C|13868|Enchant Gloves - Advanced Herbalism|225|245|265|285|0|1|11205|11137:2,8838:1|d764:2.08;d14448:1.9;d765:1.84
C|13882|Enchant Cloak - Lesser Agility|225|245|265|285|0|1|11206|11174:1|d2246:2;d5623:1.98
C|13887|Enchant Gloves - Strength|225|245|265|285|0|1|0|11174:1,11137:2|t5000:225
C|13890|Enchant Boots - Minor Speed|225|245|265|285|0|1|0|11177:1,7909:1,11174:1|t5000:225
C|13898|Enchant Weapon - Fiery Weapon|265|285|305|325|0|1|11207|11177:2,7078:1|d9024:0
C|13905|Enchant Shield - Greater Spirit|250|250|270|290|0|1|0|11174:2,11176:1|t
C|13915|Enchant Weapon - Demonslaying|230|250|270|290|0|1|11208|11177:1,11176:1,9224:1|w42:54
C|13917|Enchant Chest - Superior Intellect|250|250|270|290|0|1|0|11175:1|t
C|13931|Enchant Bracer - Deflection|235|255|275|295|0|1|11223|11174:2,11176:1|v989;v4229;l
C|13933|Enchant Shield - Frost Resistance|235|255|275|295|0|1|11224|11178:1,3829:1|d12397:2.46;d6109:2.46;d14890:1.65
C|13935|Enchant Boots - Agility|255|255|275|295|0|1|0|11175:1|t
C|13937|Enchant 2H Weapon - Greater Impact|260|260|280|300|0|1|0|11178:1,11176:1|t
C|13939|Enchant Bracer - Greater Strength|260|260|280|300|0|1|0|11176:1,11174:2|t
C|13941|Enchant Chest - Stats|265|265|285|305|0|1|0|11178:1,11176:1,11175:1|t
C|13943|Enchant Weapon - Greater Striking|265|265|285|305|0|1|0|11178:1,11175:1|t
C|13945|Enchant Bracer - Greater Stamina|245|265|285|305|0|1|11225|11176:3|d2736:1.6;d5254:0
C|13947|Enchant Gloves - Riding Skill|250|270|290|310|0|1|11226|11178:1,11176:2|d12397:2.46;d6109:2.46;d14890:1.65
C|13948|Enchant Gloves - Minor Haste|270|270|290|310|0|1|0|11178:1,8153:1|t
C|14293|Lesser Magic Wand|10|75|95|115|11287|1|0|4470:1,10938:1|t50:75
C|14807|Greater Magic Wand|70|110|130|150|11288|1|0|4470:1,10938:2|t200:75
C|14809|Lesser Mystic Wand|155|175|195|215|11289|1|0|11291:1,11134:1|t2600:225
C|14810|Greater Mystic Wand|175|195|215|235|217287|1|0|11291:1,11134:1,11137:1|t3000:225
C|15596|Smoking Heart of the Mountain|265|285|305|325|11811|1|11813|11382:1,7078:1,14343:3|d9025:0
C|17180|Enchanted Thorium|250|250|255|260|12655|1|0|12359:1,11176:3|t
C|17181|Enchanted Leather|250|250|255|260|12810|1|0|8170:1,16202:1|t
C|20008|Enchant Bracer - Greater Intellect|255|275|295|315|0|1|16214|16202:2|d2642:1.96
C|20009|Enchant Bracer - Superior Spirit|270|290|310|330|0|1|16218|16202:2,11176:7|w47:57
C|20010|Enchant Bracer - Superior Strength|295|315|335|355|0|1|16246|16204:6,16203:6|d7372:0.9
C|20011|Enchant Bracer - Superior Stamina|300|320|340|360|0|1|16251|16204:15|d262684:13.3;d10424:4.4;d10421:4.3;w55:59
C|20012|Enchant Gloves - Greater Agility|270|290|310|330|0|1|16219|16202:2,16204:2|d6201:0.9
C|20013|Enchant Gloves - Greater Strength|295|315|335|355|0|1|16244|16203:4,16204:4|d9198:10.14
C|20014|Enchant Cloak - Greater Resistance|265|285|305|325|0|1|16216|16202:1,7077:1,7075:1,7079:1,7081:1,7972:1|d5259:4.2
C|20015|Enchant Cloak - Superior Defense|285|305|325|345|0|1|16224|16204:8|v12022;l
C|20016|Enchant Shield - Superior Spirit|280|300|320|340|0|1|16222|16203:2,16204:4|d9447:0.44
C|20017|Enchant Shield - Greater Stamina|265|285|305|325|0|1|16217|11176:6|v4229;v4561
C|20020|Enchant Boots - Greater Stamina|260|280|300|320|0|1|16215|11176:6|d14476:1.02
C|20023|Enchant Boots - Greater Agility|295|315|335|355|0|1|16245|16203:8|d250023:3.2
C|20024|Enchant Boots - Spirit|275|295|315|335|0|1|16220|16203:2,16202:1|d13089:3.6;d8976:0.74;d9438:0.52
C|20025|Enchant Chest - Greater Stats|300|320|340|360|0|1|16253|14344:4,16204:15,16203:10|d12397:2.46;d6109:2.46;d14890:1.65
C|20026|Enchant Chest - Major Stamina|275|295|315|335|0|1|16221|16204:6,14343:1|v11189;l
C|20028|Enchant Chest - Major Intellect|290|310|330|350|0|1|16242|16203:3,14343:1|d9452:1.02
C|20029|Enchant Weapon - Icy Chill|285|305|325|345|0|1|16223|14343:4,7080:1,7082:1,13467:1|d7524:0.92
C|20030|Enchant 2H Weapon - Superior Impact|295|315|335|355|0|1|16247|14344:4,16204:10|d10317:5
C|20031|Enchant Weapon - Superior Striking|300|320|340|360|0|1|16250|14344:2,16203:10|w
C|20032|Enchant Weapon - Lifestealing|300|320|340|360|0|1|16254|14344:6,12808:6,12803:6|d10499:0.88
C|20033|Enchant Weapon - Unholy Weapon|295|315|335|355|0|1|16248|14344:4,12808:4|d10398:0.88
C|20034|Enchant Weapon - Crusader|300|320|340|360|0|1|16252|14344:4,12811:2|d4494:0.75
C|20035|Enchant 2H Weapon - Major Spirit|300|320|340|360|0|1|16255|16203:12,14344:2|d10469:2.24
C|20036|Enchant 2H Weapon - Major Intellect|300|320|340|360|0|1|16249|16203:12,14344:2|d10422:2.26
C|20051|Runed Arcanite Rod|290|310|330|350|16207|1|16243|16206:1,13926:1,16204:10,16203:4,14343:4,14344:2|v12022;l
C|21931|Enchant Weapon - Winter's Might|190|210|230|250|0|1|17725|11135:1,11137:1,11139:1,3819:1|q6984;q7045;q8769
C|22749|Enchant Weapon - Spell Power|300|320|340|360|0|1|18259|14344:4,16203:12,7078:4,7080:4,7082:4,13926:2|d12264:1.4;d12259:1.4;d12118:1.4
C|22750|Enchant Weapon - Healing Power|300|320|340|360|0|1|18260|14344:4,16203:8,12803:6,7080:6,12811:1|d12264:1.4;d12259:1.4;d12118:1.4
C|23799|Enchant Weapon - Strength|290|310|330|350|0|1|19444|14344:6,16203:6,16204:4,7076:2|v12944;r59:3000;l
C|23800|Enchant Weapon - Agility|290|310|330|350|0|1|19445|14344:6,16203:6,16204:4,7082:2|r576:9000;v11557
C|23801|Enchant Bracer - Mana Regeneration|290|310|330|350|0|1|19446|16204:16,16203:4,7080:2|r529:9000;v10856;v10857;v11536
C|23802|Enchant Bracer - Healing Power|300|320|340|360|0|1|19447|14344:2,16204:20,16203:4,12803:6|r529:21000;v10856;v10857;v11536
C|23803|Enchant Weapon - Mighty Spirit|300|320|340|360|0|1|19448|14344:10,16203:8,16204:15|v12944;r59:9000;l
C|23804|Enchant Weapon - Mighty Intellect|300|320|340|360|0|1|19449|14344:15,16203:12,16204:20|v12944;r59:21000;l
C|25072|Enchant Gloves - Threat|300|320|340|360|0|1|20726|20725:4,14344:6,18512:8|d15275:10
C|25073|Enchant Gloves - Shadow Power|300|320|340|360|0|1|20727|20725:3,14344:10,12808:6|d15339:37.48;d15370:27.06;d15369:27.06
C|25074|Enchant Gloves - Frost Power|300|320|340|360|0|1|20728|20725:3,14344:10,7080:4|d15339:37.48;d15370:27.06;d15369:27.06
C|25078|Enchant Gloves - Fire Power|300|320|340|360|0|1|20729|20725:2,14344:10,7078:4|d15339:37.48;d15370:27.06;d15369:27.06
C|25079|Enchant Gloves - Healing Power|300|320|340|360|0|1|20730|20725:3,14344:8,12811:1|d15339:37.48;d15370:27.06;d15369:27.06
C|25080|Enchant Gloves - Superior Agility|300|320|340|360|0|1|20731|20725:3,14344:8,7082:4|d15339:37.48;d15370:27.06;d15369:27.06
C|25081|Enchant Cloak - Greater Fire Resistance|300|320|340|360|0|1|20732|20725:3,14344:8,7078:4|r609:3000;v15419
C|25082|Enchant Cloak - Greater Nature Resistance|300|320|340|360|0|1|20733|20725:2,14344:8,12803:4|r609:9000;v15419
C|25083|Enchant Cloak - Stealth|300|320|340|360|0|1|20734|20725:3,14344:8,13468:2|d15339:37.48;d15370:27.06;d15369:27.06
C|25084|Enchant Cloak - Subtlety|300|320|340|360|0|1|20735|20725:4,14344:6,11754:2|d15276:10
C|25086|Enchant Cloak - Dodge|300|320|340|360|0|1|20736|20725:3,14344:8,12809:8|d15339:37.48;d15370:27.06;d15369:27.06
C|25124|Minor Wizard Oil|5|30|47|65|20744|1|20758|10940:1,17034:1,3371:1|v1318;v3012;v3346;v4228;v4617;v5158;v5757;v5758;v15419
C|25125|Minor Mana Oil|150|160|170|180|20745|1|20752|11083:1,17034:2,3372:1|v1318;v3012;v3346;v4228;v4617;v5158;v5757;v5758;v15419
C|25126|Lesser Wizard Oil|200|210|220|230|20746|1|20753|11137:1,17035:2,3372:1|v1318;v3012;v3346;v4228;v4617;v5158;v5757;v5758;v15419
C|25127|Lesser Mana Oil|250|260|270|280|20747|1|20754|11176:1,8831:1,8925:1|v15419
C|25128|Wizard Oil|275|285|295|305|20750|1|20755|16204:3,4625:2,8925:1|v15419
C|25129|Brilliant Wizard Oil|300|310|320|330|20749|1|20756|14344:2,4625:3,18256:1|v14921;r270:9000
C|25130|Brilliant Mana Oil|300|310|320|330|20748|1|20757|14344:2,8831:3,18256:1|v14921;r270:3000
C|27837|Enchant 2H Weapon - Agility|290|310|330|350|0|1|22392|14344:10,16203:6,16204:14,7082:4|r576:3000;v11557
C|435481|Enchant Weapon - Dismantle|225|200|217|235|0|1|215129|11174:4,5637:2,11177:2|x
C|435903|Enchant Chest - Retricutioner|225|200|220|240|0|1|215138|11177:1,11176:2|x
C|439134|Greater Mystic Wand|195|195|215|235|217287|1|0|11291:1,11135:1,11137:1|t
C|439156|Sigil of Innovation|225|225|227|230|217308|1|215141|11137:5|x
C|448624|Scroll of Spatial Mending|120|120|140|160|220792|1|223163|4470:1,10940:4|x
C|463866|Sigil of Flowing Waters|290|305|312|320|228978|1|228979|16204:1|x;r749:21000
C|463869|Conductive Shield Coating|275|285|295|305|228980|1|228981|16204:2,4625:1,8925:1|x
C|463871|Enchant Shield - Law of Nature|300|320|340|360|0|1|228982|14344:4,16203:12,7078:4,7080:4,7076:1,12811:1|x;r576:21000
C|471400|Magnificent Trollshine|300|310|320|330|232611|1|232610|8151:3,8152:3,14344:2,18256:1|x;r270:9000
C|1213622|Enchant Gloves - Holy Power|300|320|340|360|0|1|249536|20725:2,14344:5,13180:2,12735:1|v248199;v256732;r2586:9000;r2587:9000
C|1213626|Enchant Gloves - Arcane Power|300|320|340|360|0|1|249534|20725:2,14344:5,12753:1|v248199;v256732;r2586:9000;r2587:9000
C|1217189|Enchant Bracer - Spell Power|320|320|340|360|0|1|0|14344:2,16204:20,16203:4,7080:2,7078:2,7082:2|x
C|1217203|Enchant Bracer - Agility|320|320|340|360|0|1|0|20725:2,16204:10,16203:2,7082:2|x
C|1219577|Enchant Off-Hand - Superior Intellect|300|320|340|360|0|1|274391|20725:2,16204:18,7082:2|q96422;r2765:3000
C|1219578|Enchant Off-Hand - Excellent Spirit|300|320|340|360|0|1|274392|20725:2,16204:18,7080:2|q96422;r2765:3000
C|1219579|Enchant Off-Hand - Wisdom|300|320|340|360|0|1|274393|14344:6,16204:18,7082:1,7080:1|v248199;v256732;r2586:9000;r2587:9000
C|1219580|Enchant 2H Weapon - Spellblasting|300|320|340|360|0|1|274394|20725:3,16204:24,12938:1,8831:6|v248199;v256732;r2586:9000;r2587:9000
C|1219581|Enchant Shield - Excellent Stamina|300|320|340|360|0|1|274395|14344:6,16204:18,7076:2|q96422;r2765:3000
C|1219587|Enchant Cloak - Agility|300|320|340|360|0|1|274399|16203:3,16204:9,7078:1|v248199;v256732;r2586:9000;r2587:9000
C|1220623|Enchant Shield - Critical Strike|300|320|340|360|0|1|274400|14344:5,16204:15,12938:1|q96422;r2765:3000
C|1220624|Enchant Bracer - Greater Spellpower|300|320|340|360|0|1|274401|16203:3,16204:9,12808:12,8831:2|v248199;v256732;r2586:9000;r2587:9000
C|1230643|Enchanted Lute|20|20|20|20|279976|1|0|4470:1,10940:1|t100:75;q96059;q97901;q97917;q97929;q97940;q97953;q98284;q98286
C|1231128|Enchant Weapon - Grand Crusader|280|305|307|310|0|1|241191|14344:5,12811:2,20725:2,12938:1|x
C|1231139|Enchant 2H Weapon - Grand Arcanist|280|305|307|310|0|1|241195|14344:10,12811:4,20725:4,12938:1|x
C|1231164|Enchant Weapon - Grand Sorcerer|280|305|307|310|0|1|241201|14344:6,12811:3,20725:2,12938:1|x
C|1232172|Enchant 2H Weapon - Grand Inquisitor|280|305|307|310|0|1|242361|14344:10,12811:6,20725:4,12938:1|x
C|1245320|Dust to Motes|1|10|12|15|247786|3|0|10940:1|a
C|1245321|Novice's Practice Wand|1|10|12|15|247789|1|0|4470:1,247786:1|a
C|1248458|Enchant Bracer - Minor Intellect|70|110|130|150|0|1|249474|10938:1|x
C|1248459|Enchant Bracer - Minor Healing Power|90|120|140|160|0|1|249475|10938:2|d3725:0
C|1248460|Enchant Bracer - Lesser Agility|140|165|185|205|0|1|249486|11134:1|v253139;v253140;q92755;r92:3000;d253139:0
C|1248461|Twisted Nether Wand|185|205|225|245|249144|1|249487|11174:1,11176:1,11291:1|d2567:0
C|1248497|Enchant Bracer - Agility|190|225|245|265|0|1|249488|11137:1|d4681:0
C|1248498|Enchant Bracer - Lesser Healing Power|205|225|245|265|0|1|249489|11134:2|v253139;v253140;q92755;r92:3000;d253139:0
C|1248500|Enchant Bracer - Greater Agility|240|260|280|300|0|1|249514|11176:3,11174:1|d7154:0
C|1248505|Lesser Eternal Wand|245|265|285|305|249232|1|249515|16202:1,11176:1,11291:1|d6556:0
C|1248509|Dreambough Wand|215|235|255|275|249234|1|249512|11174:2,11137:1,11291:1|d2720:0
C|1248510|Enchant 2H Weapon - Lesser Agility|210|230|250|270|0|1|249511|11137:2,11139:1,11174:1|d4329:0
C|1248511|Enchant 2H Weapon - Lesser Strength|220|240|260|280|0|1|249513|11137:1,11139:1,11174:2|d5336:0
C|1248515|Greater Eternal Wand|275|285|295|305|249237|1|249522|16203:2,16204:1,11291:1|x
C|1248528|Enchant Gloves - Advanced Skinning|250|270|290|310|0|1|249516|11176:2,15407:1|d6196:0
C|1248599|Enchant Bracer - Superior Agility|295|315|335|355|0|1|249524|16204:3,16203:3,14344:1|d10399:4
C|1248607|Enchant 2H Weapon - Mighty Spell Power|300|320|340|360|0|1|249525|248819:2,16203:6,7076:4,12808:4,20725:2,248820:2|v248199;v256732;r2586:9000;r2587:9000
C|1248636|Enchant 2H Weapon - Mighty Healing Power|300|320|340|360|0|1|249526|248819:4,16203:6,249726:4,249274:4,20725:4,248820:4|v248199;v256732;r2586:9000;r2587:9000
C|1248640|Enchant Gloves - Superior Strength|300|320|340|360|0|1|274398|20725:4,16203:8,7076:2|v248199;v256732;r2586:9000;r2587:9000
C|1248645|Enchant Gloves - Natural Power|300|320|340|360|0|1|249535|20725:2,14344:5,248822:4|v248199;v256732;r2586:9000;r2587:9000
C|1248650|Brilliant Wand|275|320|340|360|249385|1|249537|16203:1,16204:3,14344:2,11291:1|v248199;v256732;r2586:9000;r2587:9000
C|1248661|Enchant Bracer - Superior Intellect|300|320|340|360|0|1|249538|16203:10|v248199;v256732;r2586:9000;r2587:9000
C|1248665|Enchant Bracer - Superior Deflection|300|320|340|360|0|1|249539|14344:3|v248199;v256732;r2586:9000;r2587:9000
C|1248668|Enchant 2H Weapon - Strength|290|295|297|300|0|1|249523|14344:8,16203:10,16204:8,12363:4|d10498:0
C|1248703|Glimmering Staff|140|140|160|180|249392|1|249482|11084:4,10978:2,11291:4,11082:1,10940:5,249391:3|v248199;v256732
C|1248739|Soulstaff|140|140|160|180|249393|1|249483|11084:2,10978:1,11291:4,11082:1,11083:6,1210:2|v248199;v256732
C|1248745|Orb of Mystic Insight|140|140|160|180|249394|1|249484|10978:2,11082:2,10940:5|v248199;v256732
C|1248748|Orb of Souls|140|140|160|180|249395|1|249485|10978:2,11082:2,11083:2|v248199;v256732
C|1248752|Mystic Mushroom|130|140|160|180|249396|1|249476|10978:1,10939:2,10940:5,4605:1|v248199;v256732
C|1248754|Tenets of the Silver Hand|130|140|160|180|249397|1|249477|11084:1,10939:1,10940:2,3013:5|v248199;v256732
C|1248755|Polished Driftwood Icon|130|140|160|180|249398|1|249478|11084:1,10939:2,10940:3,4470:1|v248199;v256732
C|1248757|Enchant Weapon - Insight|140|140|160|180|0|1|249479|10940:10,11084:4,11082:4,249391:4,249399:4|v248199;v256732
C|1248760|Enchant Weapon - Recovery|140|140|160|180|0|1|249480|11083:6,11084:4,11082:6,249391:4,2775:4|v248199;v256732
C|1248805|Enchant Weapon - Revelation|140|140|160|180|0|1|249481|11083:8,11084:6,11082:2,249409:2,249410:4|v248199;v256732
C|1248974|Talons of Wrath|210|225|245|265|249441|1|249493|11178:2,11175:4,11176:6,249430:2,249409:1,11291:1|v248199;v256732;r2586:3000;r2587:3000
C|1249006|Libram of Invocation|210|225|245|265|249442|1|249494|11178:2,11175:3,11176:4,249430:2,249409:1,2289:4|v248199;v256732;r2586:3000;r2587:3000
C|1249015|Totem of Ancestral Protection|210|225|245|265|249443|1|249495|11178:2,11175:2,11176:2,249432:4,249410:2,11291:2|v248199;v256732;r2586:3000;r2587:3000
C|1249019|Enchant Necklace - Strength|210|225|245|265|0|1|249496|11175:4,11178:2,11176:10,249410:4,249425:4|v248199;v256732;r2586:3000;r2587:3000
C|1249057|Enchant Necklace - Spell Power|210|225|245|265|0|1|249502|11175:5,11178:2,11176:8,249409:2,249430:2|v248199;v256732;r2586:3000;r2587:3000
C|1249058|Enchant Necklace - Healing Power|210|225|245|265|0|1|249503|11175:3,11178:2,11176:4,249391:4,249424:4|v248199;v256732;r2586:3000;r2587:3000
C|1249059|Enchant Necklace - Agility|210|225|245|265|0|1|249504|11175:2,11178:2,11176:6,249410:4,249430:2|v248199;v256732;r2586:3000;r2587:3000
C|1249060|Enchant Necklace - Deflection|210|225|245|265|0|1|249505|11175:8,11178:2,11176:2,249409:2,249430:2|v248199;v256732;r2586:3000;r2587:3000
C|1249061|Radiant Staff|220|225|245|265|249453|1|249506|11178:4,11177:2,11291:4,11175:4,11176:6,249409:2,249430:2|v248199;v256732;r2586:3000;r2587:3000
C|1249064|Dreamstaff|220|225|245|265|249454|1|249507|11178:4,11177:2,11291:4,11175:6,11176:8,249409:2,249430:2|v248199;v256732;r2586:3000;r2587:3000
C|1249069|Truesilver Conduit|220|225|245|265|249455|1|249508|11178:3,11177:2,11291:2,11175:2,11176:3,249409:1,249430:2|v248199;v256732;r2586:3000;r2587:3000
C|1249070|Twisting Essence Jar|220|225|245|265|249456|1|249509|6037:4,11175:12,11135:12,249409:1,249430:2|v248199;v256732;r2586:3000;r2587:3000
C|1249071|Enchant Chest - Absorption|220|225|245|265|0|1|249510|11176:10,11175:4,11178:2|v248199;v256732;r2586:3000;r2587:3000
C|1249107|Frozen Heart of the Mountain|265|285|305|325|249469|1|249519|11382:1,12808:1,14343:3|d16080:0
C|1249112|Molten Heart of the Mountain|265|285|305|325|249470|1|249520|11382:1,7076:1,14343:3|d9816:11.8
C|1249114|Dormant Heart of the Mountain|265|285|305|325|249473|1|249521|11382:1,7080:1,14343:3|d10596:18.8
C|1249128|Idol of the Dream|300|320|340|360|220606|1|249529|14344:2,16203:4,16204:6,249431:4,249430:2,249409:2,11291:4|v248199;v256732;r2586:9000;r2587:9000
C|1249152|Libram of Holy Alacrity|300|320|340|360|228175|1|249530|14344:4,16203:3,16204:4,249431:4,249430:2,249409:2,10308:4|v248199;v256732;r2586:9000;r2587:9000
C|1249154|Totem of Thunder|300|320|340|360|228176|1|249532|14344:1,16203:8,16204:10,249431:4,249430:2,249409:2,11291:4|v248199;v256732;r2586:9000;r2587:9000
C|1263056|Arcane Salvager|140|140|140|140|279985|1|273103|11137:2,11174:1|d4421:0
C|1263082|Arcane Forge|300|300|300|300|279987|1|273116|273128:1,14344:2,16203:4|d261809:0
C|1277781|Wisplight Lantern|300|315|315|315|266146|1|266134|266140:1,20725:12,16203:8|x
C|1294054|Enchant Gloves - Lotus Claw|295|295|297|300|0|1|274424|248822:1,14343:2,16204:12,16202:4|r2747:9000;v256629;d256629:0
C|1306520|Torch of Light|300|310|317|325|279246|1|279295|274030:2,20725:1,14344:6,16202:5|x
C|1306521|Steadfast Libram|300|310|317|325|279247|1|279296|274030:1,20725:1,16203:2,16204:12|x
C|1306522|Libram of Infusion|300|310|317|325|279248|1|279297|274030:1,20725:1,16203:2,16204:12|d256503:0
C|1306523|Totem of Urgency|300|310|317|325|279249|1|279298|274030:1,20725:1,16203:2,16204:12|x
C|1306524|Idol of Swiftness|300|310|317|325|279250|1|279299|274030:1,20725:1,16203:2,16204:12|x
C|1306525|Idol of the Ursine Twins|300|310|317|325|279251|1|279300|274030:1,20725:1,16203:2,16204:12|x
C|1328948|Enchant Boots - Speed|280|280|290|300|0|1|289560|11178:2,11176:8,11175:2,12361:1|v248199;v256732;r2586:9000;r2587:9000
S|1|12|7418|11
S|12|23|7418|12
S|23|36|7420|13
S|36|49|7420|13
S|49|62|7420|13
S|62|75|7420|14
S|75|87|7426|12
S|87|98|7426|12
S|98|108|7771|10
S|108|117|7771|10
S|117|130|13378|13
S|130|140|13501|10
S|140|150|13501|10
S|150|160|13501|11
S|160|172|13637|12
S|172|184|13637|13
S|184|197|13661|13
S|197|210|13661|15
S|210|225|13815|15
S|225|239|13815|16
S|239|253|13815|24
S|253|265|13815|47
S|265|277|20017|12
S|277|289|20017|13
S|289|300|20017|15
]==]
local N = NR.profNotes or { pack = ",", way = "", bound = "," }
NR.profNotes = N
N.pack = N.pack .. "3371=5,3372=5,8925=5,18256=5,"
N.bound = N.bound .. "11039,18259,18260,20726,20727,20728,20729,20730,20731,20734,20735,20736,215129,215138,215141,228979,228981,228982,232610,241191,241195,241201,242361,249474,249475,249486,249487,249489,249511,249512,249513,249514,249515,249516,249519,249520,249521,249522,249523,249524,266134,274424,279295,279296,279297,279298,279299,279300,"
