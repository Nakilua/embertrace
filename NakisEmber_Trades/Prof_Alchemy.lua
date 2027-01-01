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
NR.profData[171] = [==[
R|1,75,Apprentice,0;50,150,Journeyman,10;125,225,Expert,20;200,300,Artisan,35
V|3371:4,3372:40,4342:2500,8925:500,18256:6000
W|730=4;1288=4;3575=1.3;3824=4;3858=1.6;3860=1.6;4402=4;5635=4;5637=4;6358=1.6;6359=1.6;6370=3.4;6371=1.7;6522=4;7067=4;7068=4;7069=4;7070=4;7076=14;7077=8;7078=14;7080=14;7082=14;7972=4;8153=12;9260=4;9262=4;10286=4;10620=2;11083=1.2;11176=1.7;12359=2;12363=40;12803=14;12804=4;12808=14;12938=4;13422=1.6;13423=0.9;13468=60;15410=40;19943=4;248819=12;248821=4;248822=12;248823=4;249274=12;249391=12;249399=12;249424=12;251291=12;266138=90;273125=12
I|730=Murloc Eye
I|765=Silverleaf
I|785=Mageroyal
I|929=Healing Potion
I|1288=Large Venom Sac
I|2447=Peacebloom
I|2449=Earthroot
I|2450=Briarthorn
I|2452=Swiftthistle
I|2453=Bruiseweed
I|3355=Wild Steelbloom
I|3356=Kingsblood
I|3357=Liferoot
I|3358=Khadgar's Whisker
I|3369=Grave Moss
I|3371=Empty Vial
I|3372=Leaded Vial
I|3575=Iron Bar
I|3818=Fadeleaf
I|3819=Wintersbite
I|3820=Stranglekelp
I|3821=Goldthorn
I|3823=Lesser Invisibility Potion
I|3824=Shadow Oil
I|3858=Mithril Ore
I|3860=Mithril Bar
I|4342=Purple Dye
I|4402=Small Flame Sac
I|4625=Firebloom
I|5635=Sharp Claw
I|5637=Large Fang
I|6358=Oily Blackmouth
I|6359=Firefin Snapper
I|6370=Blackmouth Oil
I|6371=Fire Oil
I|6522=Deviate Fish
I|7067=Elemental Earth
I|7068=Elemental Fire
I|7069=Elemental Air
I|7070=Elemental Water
I|7076=Essence of Earth
I|7077=Heart of Fire
I|7078=Essence of Fire
I|7080=Essence of Water
I|7082=Essence of Air
I|7972=Ichor of Undeath
I|8153=Wildvine
I|8831=Purple Lotus
I|8836=Arthas' Tears
I|8838=Sungrass
I|8839=Blindweed
I|8845=Ghost Mushroom
I|8846=Gromsblood
I|8925=Crystal Vial
I|9260=Volatile Rum
I|9262=Black Vitriol
I|10286=Heart of the Wild
I|10620=Thorium Ore
I|11083=Soul Dust
I|11176=Dream Dust
I|11315=Bloodpetal Sprout
I|12359=Thorium Bar
I|12363=Arcane Crystal
I|12803=Living Essence
I|12804=Powerful Mojo
I|12808=Essence of Undeath
I|12938=Blood of Heroes
I|13422=Stonescale Eel
I|13423=Stonescale Oil
I|13459=Greater Shadow Protection Potion
I|13463=Dreamfoil
I|13464=Golden Sansam
I|13465=Mountain Silversage
I|13466=Plaguebloom
I|13467=Icecap
I|13468=Black Lotus
I|15410=Scale of Onyxia
I|18256=Imbued Vial
I|19943=Massive Mojo
I|248819=Fel Crystal
I|248821=Demonsage
I|248822=Death Lotus
I|248823=Marefoil
I|249274=Stranglevine
I|249391=Pyrite
I|249399=Frilled Lichen
I|249424=Rosecap
I|251291=Heavy Thorium Bar
I|266138=Peculiar Fungus
I|273125=Lich's Index Finger
Q|715|Liquid Stone|2920|37|B|35|714=Gyro... What?
Q|2203|Badlands Reagent Run II|6868|44|H|40|2202=Uldaman Reagent Run
Q|2501|Badlands Reagent Run II|1470|44|A|40|2500=Badlands Reagent Run
Q|5150|Dadanga is Hungry!|9274|55|B|47
Q|6984|A Smokywood Pastures' Thank You!|13418|60|H|feast
Q|7045|A Smokywood Pastures' Thank You!|13433|60|A|feast
Q|8769|A Ticking Present|o180748|40|B|feast
Q|86927|Running Firewater|o506307|53|B|47|86926=Felfire Burn, Cauldron Bubble
Q|89013|Gettin' Buzzed|240482|48|A|45|89001=Home on the Range
Q|91608|Gettin' Buzzed|3621|48|H|45|89001=Home on the Range
Q|91920|Wild Eyes|1951|11|H|10|430=Return to Quinn
Q|92110|My First Real Potion|249713|10|A|10|92109=My First Alchemy Set
Q|92754|A New Need for Shadow Protection|253097|35|B|30|1369=Broken Tears
Q|96045|Camping 101: Alchemy|1246|6|A|4|95998=The Great Outdoors
Q|96404|A Useful Concoction|264797|60|B|60
Q|97899|Camping 101: Alchemy|265809|6|H|4|95998=The Great Outdoors
Q|97915|Camping 101: Alchemy|263399|6|A|4|95998=The Great Outdoors
Q|97927|Camping 101: Alchemy|265810|6|H|4|95998=The Great Outdoors
Q|97938|Camping 101: Alchemy|265811|6|A|4|95998=The Great Outdoors
Q|97951|Camping 101: Alchemy|265812|6|H|4|95998=The Great Outdoors
Q|97963|Camping 101: Alchemy|263664|6|B|4|95998=The Great Outdoors
F|59|Thorium Brotherhood|
F|93|Magram Clan Centaur|
F|270|Zandalar Tribe|
F|529|Argent Dawn|
F|576|Timbermaw Hold|
F|2586|Azeroth Commerce Authority|A
F|2587|Durotar Supply and Logistics|H
F|2765|Guardians of Hyjal|
O|180748|Ticking Present|B|1454|52.0|69.5|Orgrimmar or Ironforge|
O|506307|Legashi Cauldron|B|1447|57.7|21.0||Legashi Encampment
T|9149|Philosopher's Stone|13503|m11459|11479,11480,17187,17559,17560,17561,17562,17563,17564,17565,17566,17634,22430,25146,1317279
T|0|a fermenter||x|3449,3454,11456,11473,1249632
T|0|an alchemy lab||x|17632,17634,17635,17636,17637,17638,1293559,1293560,1293561,1293562
T|0|the corrupt moonwell in Jaedenar||x|1277779
M|715|929:1,3823:1
M|5150|11315:15
M|91920|730:3
M|92110|730:3
M|92754|13459:3
N|448|Hogger|B|1429|25.8|89.8||Forest's Edge|
N|674|Venture Co. Strip Miner|B|1434|41.0|43.6||north of The Cape of Stranglethorn|
N|1246|Vosur Brakthel|A|1455|66.4|55.2||Tinker Town|
N|1313|Maria Lumere|A|1453|55.6|85.6||Mage Quarter|
N|1386|Rogvar|H|1435|48.4|55.7||Stonard|
N|1470|Ghak Healtouch|A|1432|37.1|49.2||Thelsamar|
N|1669|Defias Profiteer|B|1436|43.5|66.9||Moonbrook|
N|1685|Xandar Goodbeard|A|1432|82.6|63.2||The Farstrider Lodge|
N|1708|Defias Inmate|B|1453|52.4|70.0|Stormwind Stockades||
N|1783|Skeletal Flayer|B|1422|37.6|56.5||Felstone Field|
N|1791|Slavering Ghoul|B|1422|49.9|78.0||Sorrow Hill|
N|1812|Rotting Behemoth|B|1422|62.4|35.4||west of The Weeping Cave|
N|1813|Decaying Horror|B|1422|61.6|36.2||west of The Weeping Cave|
N|1853|Darkmaster Gandling|B|1422|69.7|73.2|Scholomance||
N|1951|Quinn Yorick|H|1421|53.4|12.7||The Ivar Patch|
N|2132|Carolai Anise|H|1420|59.5|52.2||Brill|
N|2380|Nandar Branson|A|1424|50.9|57.1||Southshore|
N|2384|Starving Mountain Lion|B|1424|52.7|31.9||Darrow Hill|
N|2391|Serge Hinott|H|1424|61.5|19.2||Tarren Mill|
N|2393|Christoph Jeffcoat|H|1424|62.3|19.2||Tarren Mill|
N|2480|Bro'kin|B|1416|38.0|38.0||Ruins of Alterac|
N|2481|Bliztik|B|1431|18.0|54.4||Raven Hill|
N|2640|Vilebranch Witch Doctor|B|1425|67.3|68.7||Jintha'Alor|
N|2812|Drovnar Strongbrew|A|1417|46.4|47.0||Refuge Pointe|
N|2848|Glyx Brewright|B|1434|28.1|78.0||Booty Bay|
N|2920|Lucien Tosselwrench|B|1418|25.9|44.5||The Dustbowl|
N|2963|Windfury Wind Witch|B|1412|34.6|48.4||north of Bael'dun Digsite|
N|3128|Kul Tiras Sailor|A|1411|57.1|57.2||Tiragarde Keep|
N|3134|Kzixx|B|1431|81.8|19.9||south of The Darkened Bank|
N|3184|Miao'zan|H|1411|55.5|74.0||Sen'jin Village|
N|3238|Stormhide|B|1413|48.1|76.4||Southern Barrens|
N|3258|Bristleback Hunter|B|1413|43.5|47.7||Agama'gor|
N|3335|Hagrus|H|1454|46.0|46.1||Cleft of Shadow|
N|3347|Yelmak|H|1454|56.6|33.5||The Drag|
N|3348|Kor'geld|H|1454|56.1|34.4||The Drag|
N|3490|Hula'mahi|H|1413|51.4|30.2||The Crossroads|
N|3499|Ranik|B|1413|62.0|38.7||Ratchet|
N|3603|Cyndra Kindwhisper|A|1438|57.6|60.7||Dolanaar|
N|3621|Kurll|H|1447|21.9|52.1||Valormok|
N|3757|Xavian Hellcaller|B|1440|77.9|44.4||Xavian|
N|3931|Shadethicket Oracle|B|1440|66.7|82.2||Fallen Sky Lake|
N|3956|Harklan Moongrove|A|1440|50.8|67.0||Silverwind Refuge|
N|4022|Bloodfury Harpy|B|1442|31.3|61.4||The Charred Vale|
N|4083|Jeeda|H|1442|47.6|61.7||Sun Rock Retreat|
N|4095|Galak Mauler|B|1441|43.3|33.6||west of Razorfen Downs|
N|4160|Ainethil|A|1457|55.0|24.3||Craftsmen's Terrace|
N|4226|Ulthir|A|1457|55.8|24.7||Craftsmen's Terrace|
N|4466|Vilebranch Scalper|B|1425|71.9|48.5||north of Shaol'watha|
N|4467|Vilebranch Soothsayer|B|1425|47.6|66.5||The Altar of Zul|
N|4609|Doctor Marsh|H|1458|51.3|74.7||The Apothecarium|
N|4610|Algernon|H|1458|51.7|74.7||The Apothecarium|
N|4611|Doctor Herbert Halsey|H|1458|47.7|73.2||The Apothecarium|
N|4632|Kolkar Centaur|B|1443|69.3|48.9||Kolkar Village|
N|4684|Nether Sorceress|B|1443|52.0|83.9||Mannoroc Coven|
N|4812|Twilight Loreseeker|B|1440|14.5|14.2|Blackfathom Deeps||
N|4878|Montarr|H|1441|45.2|50.7||Freewind Post|
N|5178|Soolie Berryfizz|A|1455|66.6|54.4||Tinker Town|
N|5228|Saturated Ooze|B|1435|69.9|53.5|Sunken Temple||
N|5312|Lethlas|B|1444|50.4|12.1||Dream Bough|
N|5363|Northspring Roguefeather|B|1444|39.1|13.1||Ruins of Ravenwind|
N|5499|Lilyssia Nightbreeze|A|1453|55.6|85.7||Mage Quarter|
N|5500|Tel'Athir|A|1453|55.6|85.5||Mage Quarter|
N|5594|Alchemist Pestlezugg|B|1446|50.9|27.0||Gadgetzan|
N|5844|Dark Iron Slaver|B|1427|44.4|31.0||east of Thorium Point|
N|5846|Dark Iron Taskmaster|B|1427|44.4|31.0||east of Thorium Point|
N|6109|Azuregos|B|1447|56.8|78.7||south of Southridge Beach|
N|6193|Spitelash Screamer|B|1447|33.1|57.6||Ruins of Eldarath|
N|6201|Legashi Rogue|B|1447|57.0|21.0||Legashi Encampment|
N|6519|Tar Lord|B|1449|45.5|18.2||Lakkari Tar Pits|
N|6551|Gorishi Wasp|B|1449|45.5|81.0||The Slithering Scar|
N|6868|Jarkal Mossmeld|H|1418|2.6|46.2||Kargath|
N|7027|Blackrock Slayer|B|1428|42.4|35.7||Blackrock Stronghold|
N|7106|Jadefire Rogue|B|1448|37.0|68.1||Ruins of Constellas|
N|7428|Frostmaul Giant|B|1452|61.1|67.3||Frostwhisper Gorge|
N|7437|Cobalt Mageweaver|B|1452|58.3|51.2||Mazthoril|
N|8157|Logannas|A|1444|32.6|44.0||Feathermoon Stronghold|
N|8158|Bronk|H|1444|76.0|43.4||Camp Mojache|
N|8177|Rartar|H|1435|45.4|57.0||Stonard|
N|8178|Nina Lightbrew|A|1419|66.8|18.6||Nethergarde Keep|
N|8546|Dark Adept|B|1423|34.3|42.5||The Fungal Vale|
N|8550|Shadowmage|B|1423|34.3|42.5||The Fungal Vale|
N|8637|Dark Iron Watchman|B|1427|63.1|59.6||Grimesilt Dig Site|
N|9262|Firebrand Invoker|B|1427|34.8|85.3|Blackrock Spire||
N|9264|Firebrand Pyromancer|B|1427|34.8|85.3|Lower Blackrock Spire||
N|9274|Dadanga|B|1449|43.6|7.3||Marshal's Refuge|
N|9449|Scarlet Cleric|B|1423|74.1|67.8||Tyr's Hand|
N|9450|Scarlet Curate|B|1423|76.3|71.0||Tyr's Hand|
N|9452|Scarlet Enchanter|B|1423|72.6|70.1||Tyr's Hand|
N|9499|Plugger Spazzring|B|1427|34.8|85.3|Blackrock Depths||
N|9537|Hurley Blackbreath|B|1427|34.8|85.3|Blackrock Depths||
N|10339|Gyth|B|1427|34.8|85.3|Upper Blackrock Spire||
N|10363|General Drakkisath|B|1427|34.8|85.3|Upper Blackrock Spire||
N|10508|Ras Frostwhisper|B|1422|69.7|73.2|Scholomance||
N|10813|Balnazzar|B||||Stratholme (Main Gate)||
N|10856|Argent Quartermaster Hasana|B|1420|83.2|68.2||The Bulwark|
N|10857|Argent Quartermaster Lightspark|B|1422|42.8|83.8||Chillwind Camp|
N|11042|Sylvanna Forestmoon|A|1457|56.2|24.3||Craftsmen's Terrace|
N|11044|Doctor Martin Felben|H|1458|46.6|74.5||The Apothecarium|
N|11046|Whuut|H|1454|55.9|33.3||The Drag|
N|11047|Kray|H|1456|47.0|34.7|||
N|11278|Magnus Frostwake|B|1422|68.1|77.6||Caer Darrow|Ghost, needs the Spectral Essence
N|11465|Warpwood Stomper|B|1444|64.8|30.1|Dire Maul||
N|11536|Quartermaster Miranda Breechlock|B|1423|71.7|50.2||Light's Hope Chapel|
N|11557|Meilosh|B|1450|31.5|92.0||northeast of Felpaw Village|
N|12156|Winterax Axe Thrower|B|1459|44.4|46.2||Snowfall Graveyard|
N|12245|Vendor-Tron 1000|B|1443|60.3|38.1||north of Kormek's Hut|
N|12397|Lord Kazzak|B|1419|35.6|74.3||The Tainted Scar|
N|12944|Lokhtos Darkbargainer|B|1427|34.8|85.3|Blackrock Depths||
N|13418|Kaymard Copperpinch|B|1454|53.4|66.9||Valley of Strength|Winter Veil only
N|13433|Wulmort Jinglepocket|B|1455|33.4|67.8|||Winter Veil only
N|14890|Taerar|B|1440|94.2|35.7||Bough Shadow|
N|14921|Rin'wosho the Trader|B|1434|15.1|16.0||Yojamba Isle|
N|240482|Berdun Cliffbrew|A|1447|12.6|77.4||Talrendis Point|
N|248196|Apothecary Durelle|H|1413|49.9|29.6||west of The Crossroads|
N|249229|Felguard Sentinel|B|2482|55.3|36.7||Dae'gun|
N|249713|Odd Child|B|1436|42.8|72.8||Moonbrook|
N|250657|Rath'mael|B|1458|72.4|11.4|Ruins of Lordaeron||
N|252457|Mazzogore|B|2482|49.4|39.0||Dae'gun|
N|253004|Iaadaria Bitterwind|A|2521|66.3|79.5||Valanaar|
N|253097|Mirda|B|1443|70.5|70.4||Magram Village|
N|253139|Gorhak|B|1443|66.3|79.5||Magram Village|
N|253140|Molkar|B|1443|35.7|92.1||Gelkis Village|
N|256629|Dala Fairmaw|B|2482|21.0|78.7||southwest of Malorne's Retreat|
N|256729|Nina Surefire|A|1433|10.8|72.6||Three Corners|
N|257019|Nyassa Swiftdraught|B|2521|43.7|43.5||Shen'dar Village|
N|259585|Master Mycologist Shurome|B|1448|51.5|82.0||Emerald Sanctuary|
N|260152|Frost Elemental|B||||The Barrow Deeps||
N|260968|Twilight Mauler|B|2548|75.5|27.2||Twilight Hollow|
N|263399|Sam Sarsaparilla|A|1429|44.9|63.2||Goldshire|
N|263664|Raan Wildwind|B|2521|41.8|44.7||Shen'dar Village|
N|264797|Aisarra Nightmeadow|B|2482|71.0|51.0||Summit of Eternity|
N|265809|Brakk|H|1411|52.1|47.3||east of Razormane Grounds|
N|265810|Kaga Wildhoof|H|1412|46.2|67.2||Stonebull Lake|
N|265811|Lyreena Duskblade|A|1438|57.6|56.6||east of Dolanaar|
N|265812|Eleanor Shackleton|H|1420|57.2|55.5||east of Cold Hearth Manor|
C|2329|Elixir of Minor Strength|15|55|75|95|2454|1|0|2449:1,765:1,3371:1|s1386:0;s1470:0;s2132:0;s2391:0;s3184:0;s3347:0;s3603:0;s4160:0;s4609:0;s4611:0;s5499:0;s5500:0;s11042:0;s11044:0;s11046:0;s11047:0;s253004:0;s257019:0;s259585:0;p50
C|2331|Minor Mana Potion|25|65|85|105|2455|1|0|785:1,2447:1,3371:1|s1386:0;s1470:0;s2132:0;s2391:0;s3184:0;s3347:0;s3603:0;s4160:0;s4609:0;s4611:0;s5499:0;s5500:0;s11042:0;s11044:0;s11046:0;s11047:0;s253004:0;s257019:0;s259585:0;p100
C|2332|Minor Rejuvenation Potion|40|70|90|110|2456|1|0|785:2,2447:1,3371:1|s1386:0;s1470:0;s2132:0;s2391:0;s3184:0;s3347:0;s3603:0;s4160:0;s4609:0;s4611:0;s5499:0;s5500:0;s11042:0;s11044:0;s11046:0;s11047:0;s253004:0;s257019:0;s259585:0;p150
C|2333|Elixir of Lesser Agility|140|165|185|205|3390|1|3396|3355:1,2452:1,3372:1|d4812:0
C|2334|Elixir of Minor Fortitude|50|80|100|120|2458|1|2554|2449:2,2447:1,3371:1|s1386:0;s1470:0;s2132:0;s2391:0;s3184:0;s3347:0;s3603:0;s4160:0;s4609:0;s4611:0;s5499:0;s5500:0;s11042:0;s11044:0;s11046:0;s11047:0;s253004:0;s257019:0;s259585:0;p250
C|2335|Swiftness Potion|60|90|110|130|2459|1|2555|2452:1,2450:1,3371:1|d448:0
C|3170|Minor Troll's Blood Elixir|15|60|80|100|3382|1|0|2447:1,2449:2,3371:1|s1386:0;s1470:0;s2132:0;s2391:0;s3184:0;s3347:0;s3603:0;s4160:0;s4609:0;s4611:0;s5499:0;s5500:0;s11042:0;s11044:0;s11046:0;s11047:0;s253004:0;s257019:0;s259585:0;p50
C|3171|Elixir of Wisdom|90|120|140|160|3383|1|0|785:1,2450:2,3371:1|t500:150
C|3172|Minor Magic Resistance Potion|110|135|155|175|3384|1|3393|785:3,3355:1,3371:1|d3258:1.4;d2384:0.98
C|3173|Lesser Mana Potion|120|145|165|185|3385|1|0|785:1,3820:1,3371:1|t1500:150
C|3174|Potion of Poison Cleansing|120|145|165|185|3386|1|3394|1288:1,2453:1,3372:1|w16:28
C|3175|Limited Invulnerability Potion|250|275|295|315|3387|1|3395|8839:2,8845:1,8925:1|d674:5
C|3176|Lesser Troll's Blood Elixir|125|150|170|190|3388|1|0|2453:2,2450:2,3372:1|t1500:150
C|3177|Elixir of Lesser Defense|130|155|175|195|3389|1|0|3355:1,3820:1,3372:1|t2000:150
C|3188|Elixir of Ogre Strength|150|175|195|215|3391|1|6211|2449:1,3356:1,3372:1|d1708:2.3
C|3230|Elixir of Minor Agility|50|80|100|120|2457|1|2553|2452:1,765:1,3371:1|w7:19
C|3448|Lesser Invisibility Potion|165|185|205|225|3823|1|0|3818:1,3355:1,3372:1|t5000:225
C|3449|Shadow Oil|165|190|210|230|3824|2|6068|3818:4,3369:4,3372:1|v2481;v4878;v12245
C|3450|Elixir of Lesser Fortitude|175|195|215|235|3825|1|3830|3355:1,3821:1,3372:1|t6000:225
C|3451|Troll's Blood Elixir|180|200|220|240|3826|1|3831|3357:1,2453:1,3372:1|w32:44
C|3452|Mana Potion|160|180|200|220|3827|1|0|3820:1,3356:1,3372:1|t5000:225
C|3453|Draught of Detect Lesser Invisibility|195|215|235|255|3828|1|3832|3358:1,3818:1,3372:1|w31:43
C|3454|Frost Oil|200|220|240|260|3829|2|14634|3358:4,3819:2,3372:1|v2480;l
C|4508|Minor Discolored Healing Potion|50|55|75|95|4596|1|4597|3371:1,2447:1,730:1|q91920;q92110
C|4942|Lesser Stoneshield Potion|215|230|250|270|4623|1|4624|3858:1,3821:1,3372:1|q715
C|6617|Rage Potion|60|90|110|130|5631|1|5640|5635:1,2450:1,3371:1|v1669;v1685;v3335;v3499;l
C|6618|Great Rage Potion|175|195|215|235|5633|1|5643|5637:1,3356:1,3372:1|v3335;v4226;v12245
C|6624|Free Action Potion|150|175|195|215|5634|1|5642|6370:2,3820:1,3372:1|v3348;v4226;v5178;v12245
C|7179|Draught of Water Breathing|90|120|140|160|5996|1|0|3820:1,6370:2,3371:1|t450:150
C|7183|Elixir of Minor Defense|1|55|75|95|5997|1|0|765:1,2447:1,3371:1|a
C|7255|Holy Protection Potion|100|130|150|170|6051|1|6053|2453:1,2452:1,3371:1|v1685;v3134;v3490
C|7256|Shadow Protection Potion|135|160|180|200|6048|1|6054|3369:1,3356:1,3372:1|v2393;v3956
C|7257|Fire Protection Potion|165|210|230|250|6049|1|6055|4402:1,6371:1,3372:1|v2380;v4083
C|7258|Frost Protection Potion|190|205|225|245|6050|1|6056|3819:1,3821:1,3372:1|v2812;v2848
C|7259|Nature Protection Potion|190|210|230|250|6052|1|6057|3357:1,3820:1,3372:1|v2848;v5594;v8157;v8158
C|7836|Blackmouth Oil|80|80|90|100|6370|1|0|6358:2,3371:1|t250:150
C|7837|Fire Oil|130|150|160|170|6371|2|0|6359:2,3371:1|t1000:150
C|7841|Swim Speed Potion|100|130|150|170|6372|1|0|2452:1,6370:1,3371:1|t1000:150
C|7845|Elixir of Fire Power|140|165|185|205|6373|1|0|6371:2,3356:1,3372:1|t3000:150
C|8240|Elixir of Giant Growth|90|120|140|160|6662|1|6663|6522:1,2449:1,3371:1|d3238:1.9
C|11447|Draught of Water Walking|190|190|210|230|8827|1|288206|6370:1,3357:1,3372:1|x
C|11448|Greater Mana Potion|205|220|240|260|6149|1|0|3358:1,3821:1,3372:1|t9000:225
C|11449|Elixir of Agility|185|205|225|245|8949|1|0|3820:1,3821:1,3372:1|t6500:225
C|11450|Elixir of Defense|195|215|235|255|8951|1|0|3355:1,3821:1,3372:1|t7500:225
C|11451|Oil of Immolation|205|220|240|260|8956|1|0|4625:1,3821:1,8925:1|t8000:225
C|11452|Restorative Potion|225|225|245|265|9030|1|0|7067:1,3821:1,8925:1|x
C|11453|Magic Resistance Potion|210|225|245|265|9036|1|9293|3358:1,8831:1,8925:1|w36:48
C|11456|Goblin Rocket Fuel|210|225|245|265|9061|2|10644|4625:1,9260:1,3372:1|x
C|11458|Wildvine Potion|225|225|237|250|9144|1|9294|8153:1,8831:1,8925:1|d4467:2.9;d4466:1.3
C|11459|Philosopher's Stone|225|240|260|280|9149|1|9303|3575:4,9262:1,8831:4,4625:4|v5594
C|11460|Draught of Detect Undead|230|245|265|285|9154|1|0|8836:1,8925:1|t5000:300
C|11461|Arcane Elixir|235|250|270|290|9155|1|0|8839:1,3821:1,8925:1|t10000:300
C|11464|Invisibility Potion|235|250|270|290|9172|1|9295|8845:1,8838:1,8925:1|d260968:2.6;d5228:0
C|11465|Elixir of Greater Intellect|235|250|270|290|9179|1|0|8839:1,3358:1,8925:1|t12000:300
C|11466|Gift of Arthas|240|255|275|295|9088|1|9296|8836:1,8839:1,8925:1|d1791:0.92;d1783:0.9
C|11467|Elixir of Greater Agility|240|255|275|295|9187|1|0|8838:1,3821:1,8925:1|t12000:300
C|11468|Draught of Dream Vision|240|255|275|295|9197|1|9297|8831:3,8925:1|d12397:2.46;d6109:2.46;d14890:1.65
C|11472|Elixir of Greater Strength|245|260|280|300|9206|1|9298|8838:1,8846:1,8925:1|w42:54
C|11473|Ghost Dye|245|260|280|300|9210|2|9302|8845:2,4342:1,8925:1|v8157;v8158
C|11476|Elixir of Shadow Power|250|265|285|305|9264|1|9301|8845:2,8925:1|v1313;v4610
C|11477|Potion of Demon Slaying|250|265|285|305|9224|1|9300|8846:1,8845:1,8925:1|v8177;v8178;l
C|11478|Draught of Detect Demon|250|265|285|305|9233|1|0|8846:2,8925:1|t14000:300
C|11479|Transmute: Iron to Gold|225|240|260|280|3577|1|9304|3575:1|v5594
C|11480|Transmute: Mithril to Truesilver|225|240|260|280|6037|1|9305|3860:1|v5594
C|12609|Catseye Draught|200|220|240|260|10592|1|0|3821:1,3818:1,3372:1|t8000:225
C|15833|Dreamless Sleep Potion|230|245|265|285|12190|1|0|8831:3,8925:1|t10000:300
C|17187|Transmute: Arcanite|275|275|282|290|12360|1|12958|12359:1,12363:1|v5594
C|17551|Stonescale Oil|250|250|255|260|13423|2|0|13422:1,3372:1|t15000:300
C|17552|Mighty Rage Potion|255|270|290|310|13442|1|13476|8846:2,8925:1|d7027:3.78
C|17553|Superior Mana Potion|260|275|295|315|13443|1|13477|8838:1,8839:1,8925:1|v4226;v4610
C|17554|Elixir of Greater Defense|265|280|300|320|13445|1|13478|13423:2,8838:1,8925:1|v3348;v5178
C|17555|Elixir of the Sages|270|285|305|325|13447|1|13479|13463:1,13466:2,8925:1|d9450:2.44;d9452:2.14;d9449:2.12
C|17557|Elixir of Brute Force|275|290|310|330|13453|1|13481|8846:2,13466:2,8925:1|q5150
C|17559|Transmute: Air to Fire|275|275|282|290|7078|1|13482|7082:1|r529:9000;v10856;v10857;v11536
C|17560|Transmute: Fire to Earth|275|275|282|290|7076|1|13483|7078:1|d9537:0;v9499;l
C|17561|Transmute: Earth to Water|275|275|282|290|7080|1|13484|7076:1|r576:3000;v11557;l
C|17562|Transmute: Water to Air|275|275|282|290|7082|1|13485|7080:1|v11278
C|17563|Transmute: Undeath to Water|275|275|282|290|7080|1|13486|12808:1|d12397:2.46;d6109:2.46;d14890:1.65
C|17564|Transmute: Water to Undeath|275|275|282|290|12808|1|13487|7080:1|d12397:2.46;d6109:2.46;d14890:1.65
C|17565|Transmute: Life to Earth|275|275|282|290|7076|1|13488|12803:1|d12397:2.46;d6109:2.46;d14890:1.65
C|17566|Transmute: Earth to Life|275|275|282|290|12803|1|13489|7076:1|d12397:2.46;d6109:2.46;d14890:1.65
C|17570|Greater Stoneshield Potion|280|295|315|335|13455|1|13490|13423:3,10620:1,8925:1|d6551:6.2;d6519:2.3
C|17571|Elixir of the Mongoose|280|295|315|335|13452|1|13491|13465:2,13466:2,8925:1|d7106:4;d6201:3.64
C|17572|Purification Potion|285|300|320|340|13462|1|13492|13467:2,13466:2,8925:1|d5312:0.62;d12156:0.52;d11465:0.52
C|17573|Greater Arcane Elixir|285|300|320|340|13454|1|13493|13463:2,13465:1,8925:1|w52:58
C|17574|Greater Fire Protection Potion|290|305|325|345|13457|1|13494|7068:1,13463:1,8925:1|d9262:4.36;d9264:4.24
C|17575|Greater Frost Protection Potion|290|305|325|345|13456|1|13495|7070:1,13463:1,8925:1|d7428:4.04
C|17576|Greater Nature Protection Potion|290|305|325|345|13458|1|13496|7067:1,13463:1,8925:1|d1812:1.9;d1813:0.98
C|17577|Greater Arcane Protection Potion|290|305|325|345|13461|1|13497|11176:1,13463:1,8925:1|d7437:3.46
C|17578|Greater Shadow Protection Potion|290|305|325|345|13459|1|13499|3824:1,13463:1,8925:1|d8550:1.9;d8546:1.88
C|17579|Greater Holy Protection Potion|290|305|325|345|13460|1|13500|7069:1,13463:1,8925:1|x
C|17580|Major Mana Potion|295|310|330|350|13444|1|13501|13463:2,13467:1,8925:1|v11278;d1853:22.7
C|17632|Alchemist's Stone|275|315|322|330|13503|1|13517|7078:8,7076:8,7082:8,7080:8,12803:8,9262:2,13468:4|v256629
C|17634|Flask of Petrification|300|315|322|330|13506|1|13518|13423:30,13465:10,13468:1,8925:1|w54:59
C|17635|Flask of the Titans|300|315|322|330|13510|1|13519|8846:20,13423:6,13468:1,8925:1|d10363:9.1
C|17636|Flask of Distilled Wisdom|300|315|322|330|13511|1|13520|13463:20,13467:6,13468:1,8925:1|d10813:0
C|17637|Flask of Supreme Power|300|315|322|330|13512|1|13521|13463:20,13465:6,13468:1,8925:1|d10508:5.3
C|17638|Flask of Chromatic Resistance|300|315|322|330|13513|1|13522|13467:20,13465:6,13468:1,8925:1|d10339:13.3
C|21923|Elixir of Frost Power|190|210|230|250|17708|1|17709|3819:2,3358:1,3372:1|q6984;q7045;q8769
C|22430|Refined Scale of Onyxia|315|315|322|330|17967|1|0|15410:1|x
C|22732|Major Rejuvenation Potion|300|310|320|330|18253|1|18257|10286:1,13464:4,13463:4,18256:1|d260152:0
C|22808|Draught of Greater Water Breathing|215|230|250|270|18294|1|0|7972:1,8831:2,8925:1|t10000:225
C|24266|Gurubashi Mojo Madness|315|315|322|330|19931|3|0|12938:1,19943:1,12804:6,13468:1|x
C|24365|Mageblood Elixir|275|290|310|330|20007|1|20011|13463:1,13466:2,8925:1|v14921;r270:21000
C|24366|Greater Dreamless Sleep Potion|275|290|310|330|20002|1|20012|13463:2,13464:1,8925:1|v14921;r270:3000
C|24367|Living Action Potion|285|300|320|340|20008|1|20013|13467:2,13465:2,10286:2,8925:1|v14921;r270:42000
C|24368|Major Troll's Blood Elixir|290|305|325|345|20004|1|20014|8846:1,13466:2,8925:1|v14921;r270:9000
C|25146|Transmute: Elemental Fire|300|301|305|310|7068|3|20761|7077:1|v12944;r59:3000;l
C|26277|Elixir of Holy Power|250|265|285|305|21546|1|21547|6371:3,4625:3,8925:1|d8637:1.2;d5844:1.1;d5846:1
C|426607|Elixir of Coalesced Regret|90|90|100|110|210708|1|210709|3820:5,3372:1,3369:5,11083:1|x
C|439960|Lesser Arcane Elixir|190|210|212|215|217398|1|217399|3356:1,3821:1,8925:1|x
C|1230564|Mana Well|20|20|20|20|279956|1|0|2447:1,3371:1|s1386:0;s1470:0;s2132:0;s2391:0;s3184:0;s3347:0;s3603:0;s4160:0;s4609:0;s4611:0;s5499:0;s5500:0;s11042:0;s11044:0;s11046:0;s11047:0;s253004:0;s257019:0;s259585:0;p100;q96045;q97899;q97915;q97927;q97938;q97951;q97963
C|1231583|Major Discolored Healing Potion|250|290|310|330|241650|1|241651|8925:1,13466:1,730:1|v249713
C|1244421|Distilled Firewater|250|260|265|270|246948|1|236754|3819:4,8846:1,3372:1|q86927
C|1244645|Lesser Discolored Healing Potion|85|85|105|125|247239|1|0|3371:1,2450:1,730:1|x
C|1244646|Discolored Healing Potion|135|135|155|175|247240|1|0|3372:1,2453:1,730:1|x
C|1244647|Greater Discolored Healing Potion|175|175|195|215|247241|1|0|3372:1,3356:1,730:1|x
C|1244648|Superior Discolored Healing Potion|230|230|250|270|247242|1|0|8925:1,8838:1,730:1|t
C|1245246|Minor Arcane Elixir|1|10|12|15|247754|1|0|2447:1,3371:1|a
C|1245250|Elixir of Minor Force|1|10|12|15|247755|1|0|765:1,3371:1|a
C|1249630|Cerulean Dye|40|50|70|90|249409|1|0|249399:2,3371:1|s1386:0;s1470:0;s2132:0;s2391:0;s3184:0;s3347:0;s3603:0;s4160:0;s4609:0;s4611:0;s5499:0;s5500:0;s11042:0;s11044:0;s11046:0;s11047:0;s253004:0;s257019:0;s259585:0;p150
C|1249631|Magenta Dye|120|130|142|155|249430|1|0|249424:2,3372:1|t1500:150
C|1249632|Viridian Dye|215|230|250|270|249431|1|0|249274:2,8925:1|t10000:225
C|1249633|Sulfuric Acid|40|50|70|90|249410|1|0|249391:2,3371:1|s1386:0;s1470:0;s2132:0;s2391:0;s3184:0;s3347:0;s3603:0;s4160:0;s4609:0;s4611:0;s5499:0;s5500:0;s11042:0;s11044:0;s11046:0;s11047:0;s253004:0;s257019:0;s259585:0;p150
C|1250776|Potion of Predatory Senses|195|200|202|205|250327|1|250363|3818:2,3821:2,3372:1|d4684:0
C|1250777|Elixir of Cunning|275|280|282|285|250328|1|250364|13463:3,8846:1,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1250778|Elixir of the Phalanx|250|255|257|260|250329|1|250365|13464:2,8838:2,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1250779|Minor Cleric's Elixir|45|50|52|55|250330|1|250366|785:2,2453:1,3371:1|x
C|1250780|Lesser Cleric's Elixir|95|100|102|105|250331|1|250367|3356:2,3357:2,3372:1|v248196;v256729
C|1250781|Cleric's Elixir|145|150|152|155|250332|1|250368|3819:2,4625:2,3372:1|d3757:0
C|1250782|Greater Cleric's Elixir|195|200|202|205|250333|1|250369|8836:2,8831:1,8925:1|v248196;v256729;r2586:3000;r2587:3000
C|1250783|Elixir of Fortitude|150|155|157|160|250334|1|250370|3821:4,3372:1|d4632:0
C|1250784|Elixir of Greater Fortitude|200|205|207|210|250335|1|250371|8838:3,8925:1|v248196;v256729;r2586:3000;r2587:3000
C|1250785|Elixir of Wicked Regeneration|285|290|292|295|250336|1|250372|13464:3,13463:1,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1250786|Elixir of the Owl|280|285|287|290|250337|1|250373|13463:3,13465:2,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1250787|Elixir of Sages|275|280|282|285|250338|1|250374|13463:3,13464:2,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1250788|Minor Mageblood Elixir|25|30|32|35|250339|1|250375|785:2,3371:1|x
C|1250789|Lesser Mageblood Elixir|75|80|82|85|250340|1|250376|3356:3,3371:1|v248196;v256729
C|1250790|Greater Mageblood Elixir|175|180|182|185|250341|1|250377|8839:2,8836:1,8925:1|v248196;v256729;r2586:3000;r2587:3000
C|1250791|Lesser Arcane Elixir|120|125|127|130|250342|1|250378|3356:4,3372:1|v248196;v256729
C|1250792|Elixir of Nature Power|285|290|292|295|250343|1|250379|13464:3,8838:1,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1250793|Elixir of Minor Spirit|15|20|22|25|250344|1|250380|2449:2,2447:1,3371:1|d3128:0.94
C|1250794|Elixir of Lesser Spirit|65|70|72|75|250345|1|250381|3355:2,785:1,3371:1|v248196;v256729
C|1250795|Elixir of Spirit|115|120|122|125|250346|1|250382|3358:3,3356:1,3372:1|d4022:4.5
C|1250796|Elixir of Greater Spirit|165|170|172|175|250347|1|250383|8836:2,8831:2,8925:1|v248196;v256729;r2586:3000;r2587:3000
C|1250797|Elixir of the Whale|275|280|282|285|250348|1|250384|13463:2,8846:1,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1250798|Elixir of Strength|150|155|157|160|250349|1|250385|3355:3,3821:1,3372:1|d3931:0
C|1250799|Elixir of Ferocity|275|280|282|285|250350|1|250386|8846:2,8845:1,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1250800|Elixir of the Grizzly|300|305|307|310|250351|1|250387|8846:2,8839:1,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1250801|Elixir of Lesser Intellect|95|100|102|105|250353|1|250388|3356:3,3372:1|v248196;v256729
C|1250802|Elixir of Intellect|135|140|142|145|250354|1|250389|3358:3,3372:1|d4095:0
C|1251729|Minor Spellblasting Potion|35|40|42|45|250932|1|250976|765:1,2447:1,3371:1|x
C|1251730|Lesser Spellblasting Potion|85|90|92|95|250933|1|250977|785:1,765:2,3371:1|x
C|1251731|Spellblasting Potion|135|140|142|145|250934|1|250978|3355:1,3369:1,3371:1|v248196;v256729
C|1251732|Greater Spellblasting Potion|185|190|192|195|250935|1|250979|3356:2,3818:1,3372:1|v253139;v253140;q92754;r93:3000;d253139:0
C|1251733|Superior Spellblasting Potion|235|240|242|245|250936|1|250980|3819:2,3358:2,3372:1|d6193:0
C|1251734|Major Spellblasting Potion|285|290|292|295|250937|1|250981|13463:2,13465:1,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1251735|Minor Frenzy Potion|40|45|47|50|250938|1|250982|2449:1,765:1,3371:1|d2963:4.8
C|1251736|Lesser Frenzy Potion|90|95|97|100|250939|1|250983|2450:1,2449:2,3371:1|x
C|1251737|Frenzy Potion|140|145|147|150|250940|1|250984|3818:2,2450:2,3372:1|v248196;v256729
C|1251738|Greater Frenzy Potion|190|195|197|200|250941|1|250985|4625:3,3818:2,3372:1|v253139;v253140;q92754;r93:3000;d253139:0
C|1251739|Superior Frenzy Potion|240|245|247|250|250942|1|250986|8839:3,4625:2,8925:1|d5363:0
C|1251740|Major Frenzy Potion|290|295|297|300|250943|1|250987|13466:2,8839:2,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1251741|Minor Mender's Potion|30|35|37|40|250944|1|250988|785:2,2453:1,3371:1|x
C|1251742|Lesser Mender's Potion|80|85|87|90|250945|1|250989|3356:2,3357:2,3372:1|x
C|1251743|Mender's Potion|130|135|137|140|250946|1|250990|3819:2,4625:2,3372:1|v248196;v256729
C|1251744|Greater Mender's Potion|180|185|187|190|250947|1|250991|8836:2,8831:1,8925:1|q2203;q2501
C|1251745|Superior Mender's Potion|230|235|237|240|250948|1|250992|8838:2,8836:1,8925:1|d2640:0
C|1251747|Major Mender's Potion|280|285|287|290|250949|1|250993|13463:2,8838:1,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1251748|Potion of Venomous Blood|275|280|282|285|250950|1|250994|8846:3,13466:2,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1251749|Caustic Smog Potion|265|270|272|275|250951|1|250995|8845:2,3369:2,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1251751|Dragonfire Potion|245|250|252|255|250953|1|250997|13465:2,4625:2,8925:1|v248196;v256729;r2586:3000;r2587:3000
C|1251752|Potion of Elemental Purging|280|285|287|290|250954|1|250998|4625:2,3819:2,8925:1|v248196;v256729;r2586:9000;r2587:9000
C|1251753|Potion of Beast Slaying|280|285|287|290|250955|1|250999|8846:2,13466:2,18256:1|q89013;q91608
C|1263005|Fermenter|140|140|140|140|279970|1|273085|3372:1,3356:1,2452:1|d250657:0
C|1263078|Alchemy Laboratory|300|300|300|300|279990|1|273112|273125:1,8925:1,13463:2|d10508:0
C|1277779|Blessed Moonwell Water|300|315|315|315|266144|1|266132|266138:1,13468:12,13463:32|x
C|1293559|Flask of Natural Accuracy|300|320|325|330|274273|1|274277|248822:1,248821:12,13464:9,18256:1|q96404;r2765:3000
C|1293560|Flask of Natural Aggression|300|320|325|330|274274|1|274278|248822:1,248821:18,13465:6,18256:1|q96404;r2765:3000
C|1293561|Flask of Natural Precision|300|320|325|330|274275|1|274279|248822:1,248823:12,13463:9,18256:1|q96404;r2765:3000
C|1293562|Flask of Natural Swiftness|300|320|325|330|274276|1|274280|248822:1,248823:18,13467:6,18256:1|q96404;r2765:3000
C|1317279|Transmute: Legionite|275|275|282|290|251290|1|284871|251291:1,248819:1|d249229:0;d252457:0
S|1|12|1245246|12
S|12|25|7183|13
S|25|38|2331|13
S|38|51|2331|13
S|51|64|2331|13
S|64|75|2331|13
S|75|90|2334|17
S|90|105|3171|15
S|105|120|3171|15
S|120|130|3173|10
S|130|140|3177|10
S|140|150|3177|10
S|150|160|3177|11
S|160|175|3452|15
S|175|188|3450|13
S|188|200|3450|13
S|200|213|12609|13
S|213|225|12609|13
S|225|235|12609|14
S|235|248|11460|14
S|248|260|11460|16
S|260|274|17553|14
S|274|288|17553|17
S|288|300|17553|23
]==]
local N = NR.profNotes or { pack = ",", way = "", bound = "," }
NR.profNotes = N
N.pack = N.pack .. "3371=5,3372=5,8925=5,18256=5,"
N.way = N.way .. "\nI|248821|xA herb/In Mount Hyjal, level 55 to 60"
N.bound = N.bound .. "13483,13501,217399,250979,250985,266132,"
