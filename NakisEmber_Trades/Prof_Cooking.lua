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
NR.profData[185] = [==[
R|1,75,Apprentice,0;50,150,Journeyman,0;125,225,Expert,0;200,300,Artisan,35
V|159:5,1179:25,1645:400,2596:120,2678:2,2692:40,2894:50,3713:160,4470:38,4536:5,8932:800,11291:4500,17194:2,17196:50
W|730=4;1081=4;1205=4;1475=4;1708=4;2672=1.2;2673=2.2;2886=4;2924=4;3172=4;3404=4;4402=4;4603=1.6;5051=4;5637=4;6289=1.6;6291=1.6;6303=1.6;6308=1.6;6317=1.6;6361=1.6;6362=1.6;6522=4;7974=1.6;8146=4;8150=4;8365=1.6;8766=4;8959=4;9061=4;10284=4;13754=1.6;13755=1.6;13756=1.6;13758=1.6;13759=1.6;13760=1.6;13888=1.6;13889=1.6;13890=4;13893=1.6;18255=4;20424=4;21024=4;21071=4;21153=4;227813=4;239016=4;239017=12;249796=4;251524=4;272941=4
K|225|b|16072|3955,12033
K|300|q|6610|8125
I|159=Refreshing Spring Water
I|723=Goretusk Liver
I|729=Stringy Vulture Meat
I|730=Murloc Eye
I|731=Goretusk Snout
I|732=Okra
I|769=Chunk of Boar Meat
I|785=Mageroyal
I|1015=Lean Wolf Flank
I|1080=Tough Condor Meat
I|1081=Crisp Spider Meat
I|1179=Ice Cold Milk
I|1205=Melon Juice
I|1468=Murloc Fin
I|1475=Small Venom Sac
I|1645=Moonberry Juice
I|1708=Sweet Nectar
I|2251=Gooey Spider Leg
I|2296=Great Goretusk Snout
I|2447=Peacebloom
I|2452=Swiftthistle
I|2596=Skin of Dwarven Stout
I|2672=Stringy Wolf Meat
I|2673=Coyote Meat
I|2674=Crawler Meat
I|2675=Crawler Claw
I|2677=Boar Ribs
I|2678=Mild Spices
I|2692=Hot Spices
I|2886=Crag Boar Rib
I|2894=Rhapsody Malt
I|2924=Crocolisk Meat
I|3172=Boar Intestines
I|3173=Bear Meat
I|3174=Spider Ichor
I|3357=Liferoot
I|3404=Buzzard Wing
I|3667=Tender Crocolisk Meat
I|3685=Raptor Egg
I|3712=Turtle Meat
I|3713=Soothing Spices
I|3730=Big Bear Meat
I|3731=Lion Meat
I|3818=Fadeleaf
I|3821=Goldthorn
I|4402=Small Flame Sac
I|4470=Simple Wood
I|4536=Shiny Red Apple
I|4603=Raw Spotted Yellowtail
I|4655=Giant Clam Meat
I|5051=Dig Rat
I|5465=Small Spider Leg
I|5466=Scorpid Stinger
I|5467=Kodo Meat
I|5468=Soft Frenzy Flesh
I|5469=Strider Meat
I|5470=Thunder Lizard Tail
I|5471=Stag Meat
I|5503=Clam Meat
I|5504=Tangy Clam Meat
I|5637=Large Fang
I|6289=Raw Longjaw Mud Snapper
I|6291=Raw Brilliant Smallfish
I|6303=Raw Slitherskin Mackerel
I|6308=Raw Bristle Whisker Catfish
I|6317=Raw Loch Frenzy
I|6361=Raw Rainbow Fin Albacore
I|6362=Raw Rockscale Cod
I|6522=Deviate Fish
I|6889=Small Egg
I|7974=Zesty Clam Meat
I|8146=Wicked Claw
I|8150=Deeprock Salt
I|8365=Raw Mithril Head Trout
I|8766=Morning Glory Dew
I|8838=Sungrass
I|8932=Alterac Swiss
I|8959=Raw Spinefin Halibut
I|9061=Goblin Rocket Fuel
I|10284=Simple Flour
I|11291=Star Wood
I|12037=Mystery Meat
I|12184=Raptor Flesh
I|12202=Tiger Meat
I|12203=Red Wolf Meat
I|12204=Heavy Kodo Meat
I|12205=White Spider Meat
I|12206=Tender Crab Meat
I|12207=Giant Egg
I|12208=Tender Wolf Meat
I|12223=Meaty Bat Wing
I|13465=Mountain Silversage
I|13754=Raw Glossy Mightfish
I|13755=Raw Winter Squid
I|13756=Raw Summer Bass
I|13758=Raw Redgill
I|13759=Raw Nightfin Snapper
I|13760=Raw Sunscale Salmon
I|13888=Darkclaw Lobster
I|13889=Raw Whitescale Salmon
I|13890=Raw Plated Armorfish
I|13893=Large Raw Mightfish
I|17194=Holiday Spices
I|17196=Holiday Spirits
I|18255=Runn Tum Tuber
I|20424=Sandworm Meat
I|21024=Chimaerok Tenderloin
I|21071=Raw Sagefish
I|21153=Raw Greater Sagefish
I|239016=Holy Salts
I|239017=Exquisite Spices
I|249796=Hyjal Berries
I|251524=Whimsyfin
I|272941=Thick Logs
Q|22|Goretusk Liver Pie|235|12|A|9
Q|38|Westfall Stew|235|13|A|9|36=Westfall Stew
Q|90|Seasoned Wolf Kabobs|272|25|A|18
Q|92|Redridge Goulash|343|18|A|15
Q|93|Dusky Crab Cakes|272|20|A|17|5=Jitters' Growling Gut
Q|127|Selling Fish|381|21|A|16
Q|296|Ormer's Revenge|1078|29|A|22|295=Ormer's Revenge
Q|384|Beer Basted Boar Ribs|1267|7|A|5
Q|385|Crocolisk Hunting|1154|15|A|10
Q|418|Thelsamar Blood Sausages|1963|11|A|7
Q|471|Apprentice's Duties|2094|26|A|18|484=Young Crocolisk Skins
Q|498|The Rescue|2229|22|H|17
Q|501|Elixir of Pain|2216|24|H|21
Q|555|Soothing Turtle Bisque|2430|31|A|28
Q|564|Costly Menace|2382|34|A|30
Q|703|Barbecued Buzzard Wings|2817|40|B|33
Q|862|Dig Rat Stew|3443|23|H|15
Q|2178|Easy Strider Living|3702|12|A|9
Q|2359|Klaven's Tower|7024|24|A|20|2360=Mathias and the Defias
Q|2478|Mission: Possible But Not Probable|7233|24|H|20|2458=Deep Cover
Q|4161|Recipe of the Kaldorei|6286|7|A|
Q|7321|Soothing Turtle Bisque|2393|31|H|28
Q|8313|Sharing the Knowledge|o180503|57|B|54|8307=Desert Recipe
Q|92433|Now We're Cooking|249968|57|A|54
Q|92553|Restocking the Larders|251905|6|B|4|92514=Welcome to Shen'dar Village
Q|93317|Crab Season|257006|9|B|4
Q|95121|A Taste of the Sea|259962|40|B|36
Q|95162|Paletusk Harvesting|256728|41|H|38
Q|95697|Changing Tastes|3368|31|H|24
Q|97119|Now We're Cooking|244512|57|H|54
F|2586|Azeroth Commerce Authority|A
F|2587|Durotar Supply and Logistics|H
F|2747|Barkskin Burrow|
O|180503|Sandy Cookbook|B|1451|37.9|45.3||Twilight Base Camp
O|694054|Recipe: Raw Plated Armorfish|B|1430|52.4|34.5||Ariden's Camp
T|0|a cooking fire||-|2538,2539,2540,2541,2542,2543,2544,2545,2546,2547,2548,2549,2795,3370,3371,3372,3373,3376,3377,3397,3398,3399,3400,4094,6412,6413,6414,6415,6416,6417,6418,6419,6499,6500,6501,7213,7751,7752,7753,7754,7755,7827,7828,8238,8604,8607,9513,13028,15853,15855,15856,15861,15863,15865,15906,15910,15915,15933,15935,18238,18239,18241,18243,20626,20916,21143,21144,21175,22480,22761,24418,25704,25954,470370,1225758,1225759,1225760,1225762,1225763,1247741,1249957,1249958,1249959,1249960,1249961,1249962,1249963,1249964,1249965,1249966,1249967,1249968,1250142,1250150,1250151,1250153,1250154,1250155,1250156,1250157,1252566,1270633,1270635,1295805,1295834,1319313
T|0|an iron oven||-|18240,18242,18244,18245,18246,18247,24801,25659,1250143,1250144,1250145,1250146,1250147,1250148,1250149,1250152,1250158,1294014
M|22|723:8
M|38|731:3,730:3,729:3,732:3
M|90|1015:10
M|92|2296:5,1080:5,1081:5
M|93|2251:6
M|385|2924:5
M|418|3172:3,3173:3,3174:3
M|555|3712:10,3713:1
M|703|3404:4
M|862|5051:8
M|2178|5469:5
M|4161|5465:7
M|6610|12207:12,7974:10,8932:20
M|7321|3712:10,3713:1
M|95162|769:10
N|66|Tharynn Bouden|A|1429|41.9|67.1||Goldshire|
N|114|Harvest Watcher|B|1436|38.1|50.7||Alexston Farmstead|
N|235|Salma Saldean|A|1436|56.3|30.6||Saldean's Farm|
N|272|Chef Grual|A|1431|73.8|43.6||Darkshire|
N|334|Gath'Ilzogg|B|1433|64.5|55.8||Stonewatch|
N|340|Kendor Kabonka|A|1453|77.4|52.9||Old Town|
N|343|Chef Breanna|A|1433|17.6|43.9||Lakeshire|
N|381|Dockmaster Baren|A|1433|22.7|47.3||Lakeshire|
N|422|Murloc Flesheater|B|1433|37.4|50.6||Lake Everstill|
N|428|Dire Condor|B|1433|54.7|76.1||east of Lakeridge Highway|
N|454|Young Goretusk|B|1436|54.3|42.4||north of Sentinel Hill|
N|645|Cookie|B|1436|42.5|71.7|Deadmines||
N|734|Corporal Bluth|A|1434|38.0|3.1||Rebel Camp|
N|752|Marsh Oracle|B|1435|63.2|84.9||Stagalbog|
N|855|Young Stranglethorn Raptor|B|1434|24.2|16.3||north of The Savage Coast|
N|989|Banalash|H|1435|44.6|56.8||Stonard|
N|1020|Mottled Raptor|B|1437|24.2|48.3||Black Channel Marsh|
N|1078|Ormer Ironbraid|A|1437|38.1|51.1||Whelgar's Excavation Site|
N|1083|Murloc Shorestriker|B|1433|43.7|70.1||Lake Everstill|
N|1106|Lost One Cook|B|1435|66.4|20.4||east of Fallow Sanctuary|
N|1148|Nerrist|H|1434|32.7|29.2||Grom'gol Base Camp|
N|1149|Uthok|H|1434|31.6|28.0||Grom'gol Base Camp|
N|1154|Marek Ironheart|A|1432|81.8|61.7||The Farstrider Lodge|
N|1267|Ragnar Thunderbrew|A|1426|46.8|52.4||Kharanos|
N|1397|Frostmane Seer|B|1426|41.9|35.8||Shimmer Ridge|
N|1465|Drac Roughcut|A|1432|35.6|49.0||Thelsamar|
N|1684|Khara Deepwater|A|1432|40.3|39.4||The Loch|
N|1963|Vidra Hearthstove|A|1432|34.9|49.1||Thelsamar|
N|2094|James Halloran|A|1437|8.5|55.8||Menethil Harbor|
N|2118|Abigail Shiel|H|1420|61.0|52.4||Brill|
N|2216|Apothecary Lydon|H|1424|61.5|19.1||Tarren Mill|
N|2229|Krusk|H|1424|63.2|20.7||Tarren Mill|
N|2376|Torn Fin Oracle|B|1424|45.1|67.3||Western Strand|
N|2381|Micha Yance|A|1424|49.0|55.1||Southshore|
N|2382|Darren Malvew|A|1424|52.4|56.1||Southshore|
N|2383|Lindea Rabonne|A|1424|50.0|62.7||Southshore|
N|2393|Christoph Jeffcoat|H|1424|62.3|19.2||Tarren Mill|
N|2397|Derak Nightfall|H|1424|63.1|19.5||Tarren Mill|
N|2430|Chef Jessen|A|1424|51.8|58.7||Southshore|
N|2664|Kelsey Yance|B|1434|28.2|74.4||Booty Bay|
N|2803|Malygen|A|1448|62.2|25.6||Talonbranch Glade|
N|2806|Bale|H|1448|34.8|53.2||Bloodvenom Post|
N|2810|Hammon Karwn|A|1417|46.4|47.4||Refuge Pointe|
N|2814|Narj Deepslice|A|1417|45.6|47.4||Refuge Pointe|
N|2817|Rigglefuzz|B|1418|42.3|53.0||Valley of Fangs|
N|2818|Slagg|H|1417|74.0|33.8||Hammerfall|
N|2821|Keena|H|1417|74.0|32.7||Hammerfall|
N|3027|Naal Mistrunner|H|1456|51.0|53.0|||
N|3029|Sewa Mistrunner|H|1456|55.8|47.3|||
N|3081|Wunna Darkmane|H|1412|45.5|61.8||Bloodhoof Village|
N|3085|Gloria Femmel|A|1433|21.6|43.6||Lakeshire|
N|3178|Stuart Fleming|A|1437|8.1|58.4||Menethil Harbor|
N|3255|Sunscale Screecher|B|1413|59.3|46.4||northeast of Northwatch Hold|
N|3256|Sunscale Scytheclaw|B|1413|57.6|54.1||Raptor Grounds|
N|3333|Shankys|H|1454|69.9|29.9||Valley of Honor|
N|3368|Borstan|H|1454|57.5|53.4||The Drag|
N|3381|Southsea Brigand|B|1413|63.6|44.4||The Merchant Coast|
N|3400|Xen'to|H|1454|57.5|53.3||The Drag|
N|3443|Grub|H|1413|55.3|31.8||south of Thorn Hill|
N|3482|Tari'qa|H|1413|51.7|30.1||The Crossroads|
N|3489|Zargh|H|1413|52.6|29.9||The Crossroads|
N|3497|Kilxx|B|1413|62.8|38.2||Ratchet|
N|3550|Martine Tramblay|H|1420|65.8|59.7||northeast of Ruins of Lordaeron|
N|3556|Andrew Hilbert|H|1421|43.2|40.8||The Sepulcher|
N|3673|Lord Serpentis|B|1413|46.0|36.5|Wailing Caverns||
N|3702|Alanndarian Nightsong|A|1439|37.7|40.7||Auberdine|
N|3809|Ashenvale Bear|B|1440|55.0|53.8||west of Raynewood Retreat|
N|3881|Grimtak|H|1411|51.2|42.6||Razor Hill|
N|3955|Shandrina|A|1440|49.5|67.1||Silverwind Refuge|
N|3960|Ulthaan|A|1440|50.0|66.6||Silverwind Refuge|
N|4003|Windshear Geomancer|B|1442|74.1|59.4||Windshear Crag|
N|4200|Laird|A|1439|36.8|44.4||Auberdine|
N|4223|Fyldan|A|1457|48.8|21.4||Craftsmen's Terrace|
N|4265|Nyoma|A|1438|57.2|61.2||Dolanaar|
N|4305|Kriggon Talsone|A|1436|36.2|90.2||Longshore|
N|4307|Heldan Galesong|A|1439|37.0|56.4||Twilight Shore|
N|4323|Searing Hatchling|B|1445|41.0|74.2||The Dragonmurk|
N|4357|Bloodfen Lashtail|B|1445|32.7|66.2||Bloodfen Burrow|
N|4553|Ronald Burch|H|1458|62.4|43.5||Trade Quarter|
N|4574|Lizbeth Cromwell|H|1458|81.0|31.1||Magic Quarter|
N|4782|Truk Wildbeard|A|1425|14.4|42.3||Wildhammer Keep|
N|4879|Ogg'marr|H|1445|36.6|31.0||Brackenwall Village|
N|4897|Helenia Olden|A|1445|66.4|51.5||Theramore Isle|
N|5160|Emrul Riknussun|A|1455|60.6|38.2||The Great Forge|
N|5162|Tansy Puddlefizz|A|1455|47.8|6.6||The Forlorn Cavern|
N|5254|Woodpaw Mystic|B|1444|68.6|55.1||Woodpaw Hills|
N|5483|Erika Tate|A|1453|78.5|53.1||Old Town|
N|5494|Catherine Leland|A|1453|55.1|69.7|||
N|5748|Killian Sanatha|H|1421|33.0|17.8||North Tide's Run|
N|5940|Harn Longcast|H|1412|46.7|59.2||Bloodhoof Village|
N|5942|Zansoa|H|1411|56.1|73.4||Sen'jin Village|
N|6286|Zarrin|A|1438|57.1|61.4||Dolanaar|
N|6508|Venomhide Ravasaur|B|1449|65.8|49.1||The Marshlands|
N|6779|Smudge Thunderwood|B|1416|86.0|79.6||Ravenholdt Manor|
N|7024|Agent Kearnen|A|1436|68.5|70.0||The Dust Plains|
N|7233|Taskmaster Fizzule|B|1413|55.4|5.6||north of The Sludge Fen|
N|7379|Deadwind Ogre Mage|B|1430|52.4|60.3||The Vice|
N|7434|Frostsaber Pride Watcher|B|1452|50.7|8.8||Frostsaber Rock|
N|7446|Rabid Shardtooth|B|1452|57.6|70.8||Frostwhisper Gorge|
N|7733|Innkeeper Fizzgrimble|B|1446|52.5|28.0||Gadgetzan|
N|7886|Spitelash Enchantress|B|1447|66.6|91.5||Ravencrest Monument|
N|7947|Vivianna|A|1444|31.2|43.4||Feathermoon Stronghold|
N|8125|Dirge Quikcleave|B|1446|52.6|28.1||Gadgetzan|
N|8137|Gikkix|B|1446|66.6|22.2||Steamwheedle Port|
N|8139|Jabbey|B|1446|67.0|22.1||Steamwheedle Port|
N|8145|Sheendra Tallgrass|H|1444|74.5|42.8||Camp Mojache|
N|8150|Janet Hommers|A|1443|66.2|6.6||Nijel's Point|
N|8307|Tarban Hearthgrain|H|1413|55.2|32.0||south of Thorn Hill|
N|8508|Gretta Ganter|A|1426|31.5|44.7||Iceflow Lake|
N|8602|Monstrous Plaguebat|B|1423|56.3|21.7||south of Zul'Mashar|
N|9636|Kireena|H|1443|51.0|53.4||Ghost Walker Post|
N|9736|Quartermaster Zigris|B|1427|34.8|85.3|Lower Blackrock Spire||
N|10118|Nessa Shadowsong|A|1438|56.3|92.4||Rut'theran Village|
N|11187|Himmik|B|1452|61.3|39.1||Everlook|
N|11189|Qia|B|1452|61.2|37.2||Everlook|
N|12033|Wulan|H|1443|26.2|69.7||Shadowprey Village|
N|12245|Vendor-Tron 1000|B|1443|60.3|38.1||north of Kormek's Hut|
N|12246|Super-Seller 680|B|1443|40.6|79.2||northeast of Gelkis Village|
N|12962|Wik'Tar|H|1440|11.8|34.1||Zoram'gar Outpost|
N|13420|Penney Copperpinch|B|1454|53.0|65.9||Valley of Strength|Winter Veil only
N|13429|Nardstrum Copperpinch|B|1458|68.4|39.8||Trade Quarter|Winter Veil only
N|13432|Seersa Copperpinch|B|1456|43.7|59.2|||Winter Veil only
N|13433|Wulmort Jinglepocket|B|1455|33.4|67.8|||Winter Veil only
N|13435|Khole Jinglepocket|B|1453|62.3|70.4||Trade District|Winter Veil only
N|14354|Pusillin|B|1444|64.8|30.1|Dire Maul (East)||
N|14738|Otho Moji'ko|H|1425|79.3|79.1||Revantusk Village|
N|242498|Reagent Bot|B|1440|15.2|15.2||The Zoram Strand|
N|244512|Ortak Lomgok|H|2482|13.0|52.9||Elderwild|
N|248198|Aza'bek|H|1413|49.7|29.4||west of The Crossroads|
N|249224|Child of Tortolla|B|2482|33.3|44.3||Cradle of Tranquility|
N|249225|Ghostfang Alpha|B|2482|26.5|42.7||Cradle of Tranquility|
N|249968|Hnaz Blunderflame|A|2482|15.6|50.0||Elderwild|
N|251905|Zerril Softbreeze|B|2521|43.8|43.9||Shen'dar Village|
N|253214|Ravasaur Hunter|B|1449|48.0|6.0|The Shaper's Terrace||
N|253215|Ravasaur Matriarch|B|1449|48.0|6.0|The Shaper's Terrace||
N|254695|Repair Bot|B|1445|51.7|77.1||Wyrmbog|
N|255894|Innkeeper Zizplink|B|2548|78.8|54.0||Powderfuse Port|
N|255895|Grizzek|B|2548|76.7|53.1||Powderfuse Port|
N|256629|Dala Fairmaw|B|2482|21.0|78.7||southwest of Malorne's Retreat|
N|256728|Na'zok|H|2548|70.7|28.1||northwest of Windstead|
N|256731|Kalsey Sanden|A|1433|10.8|72.8||Three Corners|
N|257006|Nyalah Brightfire|B|2521|60.6|72.8||Valanaar|
N|258966|Slavecrusher Grox|B||||Krol'dok Stronghold||
N|259860|Martha Wellsworth|A|2548|64.2|84.1||Farholde Keep|
N|259962|Fimbo Greasemitz|B|2548|79.0|54.2||Powderfuse Port|
N|260487|Gritta Chumwater|B|2548|78.4|55.0||Powderfuse Port|
N|261313|Naluk|H|2548|57.9|45.8||Rog'mar|
N|262696|Ravasaur Juvenile|B|1449|48.0|6.0|The Shaper's Terrace||
N|270780|Qujo|H|1425|77.9|78.0||Revantusk Village|
C|2538|Charred Wolf Meat|1|45|65|85|2679|1|0|2672:1|a
C|2539|Spiced Wolf Meat|10|50|70|90|2680|1|0|2672:1,2678:1|t50:150
C|2540|Roasted Boar Meat|1|45|65|85|2681|1|0|769:1|a
C|2541|Coyote Steak|50|90|110|130|2684|1|0|2673:1|t100:150
C|2542|Goretusk Liver Pie|50|90|110|130|724|1|2697|723:1,2678:1|v340;q22
C|2543|Westfall Stew|75|115|135|155|733|1|728|729:1,730:1,731:1|v340;q38
C|2544|Crab Cake|75|115|135|155|2683|1|0|2674:1,2678:1|t200:150
C|2545|Cooked Crab Claw|85|125|145|165|2682|1|2698|2675:1,2678:1|v340;d114:1.7;d454:1.4
C|2546|Dry Pork Ribs|80|120|140|160|2687|1|0|2677:1,2678:1|t150:150
C|2547|Redridge Goulash|100|135|155|175|1082|1|2699|1081:1,1080:1|v340;q92
C|2548|Succulent Pork Ribs|110|130|150|170|2685|1|2700|2677:2,2692:1|v340
C|2549|Seasoned Wolf Kabob|100|140|160|180|1017|3|2701|1015:2,2678:1|v340;q90
C|2795|Beer Basted Boar Ribs|25|60|80|100|2888|1|2889|2886:1,2894:1|v340;q384
C|3370|Crocolisk Steak|80|120|140|160|3662|1|3678|2924:1,2678:1|v340;q385
C|3371|Blood Sausage|60|100|120|140|3220|2|3679|3173:1,3172:1,3174:1|v340;q418
C|3372|Murloc Fin Soup|90|130|150|170|3663|1|3680|1468:2,2692:1|v340;q127
C|3373|Crocolisk Gumbo|120|160|180|200|3664|1|3681|3667:1,2692:1|v340;q471
C|3376|Curiously Tasty Omelet|130|170|190|210|3665|1|3682|3685:1,2692:1|v340;v1148;v2821;q296
C|3377|Gooey Spider Cake|110|150|170|190|3666|1|3683|2251:2,2692:1|v340;q93
C|3397|Big Bear Steak|110|150|170|190|3726|1|3734|3730:1,2692:1|v3960;v12246;q498
C|3398|Hot Lion Chops|125|175|195|215|3727|1|3735|3731:1,2692:1|v3489;v12245;q501
C|3399|Tasty Lion Steak|150|190|210|230|3728|1|3736|3731:2,3713:1|q564
C|3400|Soothing Turtle Bisque|175|215|235|255|3729|1|3737|3712:1,3713:1|q555;q7321
C|4094|Barbecued Buzzard Wing|175|215|235|255|4457|1|4609|3404:1,2692:1|s2818:0;p450;v2814;v12246;q703
C|6412|Kaldorei Spider Kabob|10|50|70|90|5472|1|5482|5465:1|q4161
C|6413|Scorpid Surprise|20|60|80|100|5473|1|5483|5466:1|v3881;v261313
C|6414|Roasted Kodo Meat|35|75|95|115|5474|2|5484|5467:1,2678:1|v3081
C|6415|Fillet of Frenzy|50|90|110|130|5476|2|5485|5468:1,2678:1|v4200
C|6416|Strider Stew|50|90|110|130|5477|2|5486|5469:1,4536:1|v3482;q2178
C|6417|Dig Rat Stew|90|130|150|170|5478|2|5487|5051:1|q862
C|6418|Crispy Lizard Tail|100|140|160|180|5479|2|5488|5470:1,2692:1|v3482
C|6419|Lean Venison|110|150|170|190|5480|2|5489|5471:1,2678:4|v3960;v12245
C|6499|Boiled Clams|50|90|110|130|5525|1|0|5503:1,159:1|t100:150
C|6500|Goblin Deviled Clams|125|165|185|205|5527|1|0|5504:1,2692:1|t300:150
C|6501|Clam Chowder|90|130|150|170|5526|1|5528|5503:1,1179:1,2678:1|v4305;v4307
C|7213|Giant Clam Scorcho|175|215|235|255|6038|1|6039|4655:1,2692:1|v2664
C|7751|Brilliant Smallfish|1|45|65|85|6290|1|6325|6291:1|v66;v1684;v3029;v257006;v3550;v4265;v4574;v5494;v5940;v8508
C|7752|Slitherskin Mackerel|1|45|65|85|787|1|6326|6303:1|v3550;v4305;v5162;v10118;v257006;v5942
C|7753|Longjaw Mud Snapper|50|90|110|130|4592|1|6328|6289:1|v66;v1684;v3027;v257006;v4265;v4574;v5162;v5748;v5940
C|7754|Loch Frenzy Delight|50|90|110|130|6316|1|6329|6317:1,2678:1|v1684
C|7755|Bristle Whisker Catfish|100|140|160|180|4593|1|6330|6308:1|v2397;v3027;v3029;v2383;v3497;v4553;v5494;v260487
C|7827|Rainbow Fin Albacore|50|90|110|130|5095|1|6368|6361:1|v3178;v3333;v3497;v4307;v4553;v5494;v5748;v5942;v10118;v260487
C|7828|Rockscale Cod|175|190|210|230|4594|1|6369|6362:1|v2383;v2664;v3178;v12033;v12962;v3333;v4307;v4574;v5162
C|8238|Savory Deviate Delight|85|125|145|165|6657|1|6661|6522:1,2678:1|d3381:1.1;d3256:0.96
C|8604|Herb Baked Egg|1|45|65|85|6888|1|0|6889:1,2678:1|a
C|8607|Smoked Bear Meat|40|80|100|120|6890|1|6892|3173:1|v1465;v3556
C|9513|Thistle Tea|60|100|120|140|7676|1|18160|2452:1,159:1|v6779;q2359;q2478
C|13028|Goldthorn Tea|215|215|235|255|10841|4|0|3821:1,159:1|x
C|15853|Lean Wolf Steak|125|165|185|205|12209|1|12227|1015:1,2678:1|v12246;l
C|15855|Roast Raptor|175|215|235|255|12210|1|12228|12184:1,2692:1|v734;v1148;v2810;v12245;v2821;v4879;v4897
C|15856|Hot Wolf Ribs|175|215|235|255|13851|1|12229|12203:1,2692:1|v7947;v8145;v12246
C|15861|Jungle Stew|175|215|235|255|12212|2|12231|12202:1,159:1,4536:2|v734;v1148;v12245
C|15863|Carrion Surprise|175|215|235|255|12213|1|12232|12037:1,2692:1|v989;v4879;v9636;v12245
C|15865|Mystery Stew|175|215|235|255|12214|1|12233|12037:1,2596:1|v4897;v8150;v12246
C|15906|Dragonbreath Chili|200|240|260|280|12217|1|12239|12037:1,4402:1,2692:1|v12246;d4323:0;l
C|15910|Heavy Kodo Stew|200|240|260|280|12215|2|12240|12204:2,3713:1,159:1|v8150;v9636;v12245
C|15915|Spiced Chili Crab|225|265|285|305|12216|1|16111|12206:1,2692:2|v989;v1149;v4305
C|15933|Monster Omelet|225|265|285|305|12218|1|16110|12207:1,3713:2|v2803;v2806;v11187
C|15935|Crispy Bat Wing|1|45|65|85|12224|1|12226|12223:1,2678:1|v2118
C|18238|Spotted Yellowtail|225|265|285|305|6887|1|13939|4603:1|v8137
C|18239|Cooked Glossy Mightfish|225|265|285|305|13927|1|13940|13754:1,3713:1|v2664
C|18240|Grilled Squid|240|280|300|320|13928|1|13942|13755:1,3713:1|v8137
C|18241|Filet of Redgill|225|265|285|305|13930|1|13941|13758:1|v2664
C|18242|Hot Smoked Bass|240|280|300|320|13929|1|13943|13756:1,2692:2|v2664
C|18243|Nightfin Soup|250|290|310|330|13931|1|13945|13759:1,159:1|v8137
C|18244|Poached Sunscale Salmon|250|290|310|330|13932|1|13946|13760:1|v8137
C|18245|Lobster Stew|275|315|335|355|13933|1|13947|13888:1,159:1|v7947;v8145
C|18246|Mightfish Steak|275|315|335|355|13934|1|13948|13893:1,2692:1,3713:1|v7947;v8145
C|18247|Baked Salmon|275|315|335|355|13935|1|13949|13889:1,3713:1|v7947;v8145
C|20626|Undermine Clam Chowder|225|265|285|305|16766|2|16767|7974:2,2692:1,1179:1|v8139;v255895
C|20916|Mithril Headed Trout|175|215|235|255|8364|1|17062|8365:1|v2383;v2664;v3178;v12033;v12962;v3333;v4307;v4574;v5162
C|21143|Gingerbread Cookie|1|45|65|85|17197|1|17200|6889:1,17194:1|v13420;v13433;v13435;v13429;v13432
C|21144|Egg Nog|35|75|95|115|17198|1|17201|6889:1,1179:1,17196:1,17194:1|v13420;v13433;v13435;v13429;v13432
C|21175|Spider Sausage|200|240|260|280|17222|1|0|12205:2|t4000:150
C|22480|Tender Wolf Steak|225|265|285|305|18045|1|18046|12208:1,3713:1|v4782;v7733;v8125;v255894
C|22761|Runn Tum Tuber Surprise|275|315|335|355|18254|1|18267|18255:1,3713:1|d14354:0
C|24418|Heavy Crocolisk Stew|150|160|180|200|20074|1|20075|3667:2,3713:1|v4879
C|24801|Smoked Desert Dumplings|325|325|345|365|20452|1|0|20424:1,3713:1|q8313
C|25659|Dirge's Kickin' Chimaerok Chops|300|325|345|365|21023|5|21025|2692:1,9061:1,8150:1,21024:1|x
C|25704|Smoked Sagefish|80|120|140|160|21072|1|21099|21071:1,2678:1|v2381;v2397;v2664;v3027;v3085;v3400;v4223;v4265;v4553;v5160;v5483;v8307;v12033;v14738;v242498;v248198;v251905;v254695;v256731;v257006;v259962;v270780
C|25954|Sagefish Delight|175|215|235|255|21217|1|21219|21153:1,2692:1|v2381;v2397;v2664;v3027;v3085;v3400;v4223;v4265;v4553;v5160;v5483;v8307;v12033;v14738;v242498;v248198;v251905;v254695;v256731;v257006;v259962;v270780
C|470370|Smoked Redgill|300|325|345|365|232438|1|232443|13758:1|x
C|1225758|Prowler Steak|250|260|270|280|238637|2|238645|12202:2,239016:1|x
C|1225759|Filet o' Flank|250|260|270|280|238638|2|238646|12203:2,239016:1|x
C|1225760|Sunrise Omelette|250|260|270|280|238639|2|238647|12207:2,239016:1|x
C|1225762|Specklefin Feast|280|290|300|310|238641|1|238649|4603:12,12184:4,6362:3,239017:1|x
C|1225763|Grand Lobster Banquet|280|290|300|310|238642|1|238650|13888:12,3712:4,3404:3,239017:1|x
C|1229737|Basic Campfire|20|1|3|5|279981|1|0|4470:1|t100:150
C|1247741|Spinefin Halibut|210|210|215|220|8957|1|0|8959:1|x
C|1249957|Peace Tea|25|30|37|45|249865|1|249879|159:1,2447:2|d1397:0
C|1249958|Royal Tea|100|105|115|125|249866|1|249880|1179:1,785:2|d4003:0
C|1249959|Root Tea|125|155|170|185|249867|1|249881|1205:1,3357:2|d2376:2
C|1249960|Triage Tea|180|195|215|235|249868|1|249882|1708:1,3818:2|d5254:0
C|1249961|Sunny Tea|200|220|235|250|249869|1|249883|1645:1,8838:2|d752:0
C|1249962|Sage's Tea|250|260|275|290|249870|1|249884|8766:1,13465:2|d7379:0
C|1249963|Venomous Smoothie|25|30|37|45|249871|1|249885|159:1,2678:1,1475:1|v248198;v256731
C|1249964|Slimy Smoothie|100|105|112|120|249872|1|249886|1179:1,2678:2,3174:1|v248198;v256731
C|1249965|Mrrggl Smrrthle|125|135|140|145|249873|1|249887|1205:1,2692:2,1468:1|v248198;v256731
C|1249966|Calcified Smoothie|180|185|190|195|249874|1|249888|1708:1,2692:3,5637:1|v248198;v256731;r2586:3000;r2587:3000
C|1249967|Spicy Smoothie|200|215|220|225|249875|1|249889|1645:1,3713:3,4402:1|v248198;v256731;r2586:3000;r2587:3000
C|1249968|Wicked Smoothie|250|255|262|270|249876|1|249890|8766:1,3713:4,8146:1|v248198;v256731;r2586:9000;r2587:9000
C|1250142|Savory Stag Sliders|225|230|237|245|250065|1|250173|5471:2,2692:3|v11189;d11189:0
C|1250143|Soaring Pamplona|275|280|295|310|250066|1|250174|3404:3,3713:3|x
C|1250144|Bat Hachee|275|280|295|310|250067|1|250175|12223:3,3713:2|d8602:0
C|1250145|Savory Turtle Stew|275|280|295|310|250068|1|250176|3712:3,3713:3|d249224:0
C|1250146|Flank au Poivre|275|285|300|315|250069|1|250177|12203:3,3713:3|d249225:0
C|1250147|Bear Bruscitti|275|280|295|310|250070|1|250178|3730:3,3713:3|d7446:0
C|1250148|Steaming Stag Steak|275|280|295|310|250071|1|250179|5471:3,3713:4|q92433;q97119
C|1250149|Swiftstrike Steak|275|280|295|310|250072|1|250180|12202:3,3713:2|d7434:0
C|1250150|Raging Raptor Ribs|180|280|295|310|250073|1|250181|12184:2,2692:3|d6508:0
C|1250151|Bear Brisket|175|200|210|220|250074|1|250182|3730:2,2692:3|d3809:4.8
C|1250152|Prehistoric Pulled Raptor|275|280|295|310|250075|1|250183|12184:3,3713:4|d253214:0;d253215:0;d262696:0
C|1250153|Raptor Rouladen|225|230|237|245|250076|1|250184|12184:2,2692:4|d4357:0
C|1250154|Twice-Spiced Raptor Slice|75|115|132|150|250077|1|250185|12184:1,2678:2|q95697;d855:0
C|1250155|Giant Scrambled Eggs|175|195|207|220|250078|1|250186|12207:2,2692:4|d1106:0
C|1250156|Tasty Raptor Bites|25|35|55|75|250079|1|250187|3685:1,2678:4|d3255:2.1;d1020:0
C|1250157|Breakfast Omelette|75|80|87|95|250080|1|250188|6889:1,2678:4|d428:6.8
C|1250158|Clam Linguine|275|280|295|310|250081|1|250189|7974:3,3713:4|d7886:0
C|1252566|Savory Whimsyfin Delight|85|125|145|165|251525|1|251526|251524:1,2678:1|d1083:0;d334:0;d422:0
C|1262978|Cookie's Feast|140|145|145|145|279957|1|273102|12037:2,12204:1,3713:1|d645:0
C|1263067|Iron Oven|300|300|300|300|279982|1|273115|10284:10,159:5,3713:4|d9736:13.3
C|1270633|Skywall Souffle|25|30|37|45|263509|1|263511|6889:1,2678:1|q92553
C|1270635|Pincer Bites|35|40|47|55|263512|1|263513|2675:1,2678:1|q93317
C|1283400|Journeyman Campfire|90|95|95|95|279961|1|273087|11291:1|d3673:0
C|1291341|Expert Campfire|200|205|205|205|279974|1|273101|272941:1|d258966:0
C|1294014|Sweetpaw Jam|275|280|282|285|267341|1|274415|249796:3,3713:1|r2747:3000;v256629;d256629:0
C|1295805|Briny Seafood Stew|200|220|230|240|274971|1|274972|730:2,12206:1,2692:1|q95121
C|1295834|Plain Ol' Paletusk|185|200|215|230|274976|1|274977|769:2,2678:1|v259860;q95162
C|1319313|Plated Armorfish|225|245|250|255|286152|1|286153|13890:1,3713:1|c694054
A|1|14|2540|13
A|14|27|2540|13
A|27|40|2540|13
A|40|50|2540|11
A|50|63|6499|13
A|63|75|6499|12
A|75|85|6499|10
A|85|99|2546|14
A|99|113|2546|14
A|113|125|2546|13
A|125|138|6500|13
A|138|150|6500|12
A|150|163|6500|13
A|163|175|6500|14
A|175|188|7213|13
A|188|201|7213|13
A|201|214|7213|13
A|214|225|7213|13
A|225|238|22480|13
A|238|251|22480|13
A|251|264|22480|13
A|264|274|22480|12
A|274|287|18243|13
A|287|300|18243|15
H|1|14|2540|13
H|14|27|2540|13
H|27|40|2540|13
H|40|50|2540|11
H|50|63|6499|13
H|63|75|6499|12
H|75|90|6499|15
H|90|102|2544|12
H|102|114|2544|12
H|114|125|2544|13
H|125|138|6500|13
H|138|150|6500|12
H|150|163|6500|13
H|163|175|6500|14
H|175|188|7213|13
H|188|201|7213|13
H|201|214|7213|13
H|214|225|7213|13
H|225|238|22480|13
H|238|251|22480|13
H|251|264|22480|13
H|264|274|22480|12
H|274|287|18243|13
H|287|300|18243|15
]==]
local N = NR.profNotes or { pack = ",", way = "", bound = "," }
NR.profNotes = N
N.pack = N.pack .. "159=5,1179=5,1645=5,2678=5,4536=5,8932=5,17194=5,"
N.way = N.way .. "\nI|8932|v900295,900465,900483,901237,902352,902364,906746,906930,909501,911106,911116\nU|900295|Innkeeper Farley|A|30|30|1429|43.8|65.9|Goldshire\nU|900465|Barkeep Dobbins|A|30|30|1429|43.9|65.8|Goldshire\nU|900483|Elaine Trias|A|30|30|1453|66.4|73.5|\nU|901237|Kazan Mogosh|A|30|30|1426|68.6|54.8|Gol'Bolar Quarry\nU|902352|Innkeeper Anderson|A|30|30|1424|51.1|58.9|Southshore\nU|902364|Neema|A|30|30|1424|51.1|59.2|Southshore\nU|906746|Innkeeper Pala|H|30|30|1456|45.8|64.4|\nU|906930|Innkeeper Karakul|H|30|30|1435|45.1|56.6|Stonard\nU|909501|Innkeeper Adegwa|H|30|30|1417|73.8|32.6|Hammerfall\nU|911106|Innkeeper Sikewa|H|30|30|1443|24.1|68.3|Shadowprey Village\nU|911116|Innkeeper Abeqwa|H|30|30|1441|46.1|51.5|Freewind Post"
N.bound = N.bound .. "18267,238645,238646,238647,238649,238650,249879,249880,249881,249882,249883,249884,250173,250181,250182,250184,250185,250186,250187,250188,274415,286153,"
