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
NR.profData[129] = [==[
R|1,75,Apprentice,0;50,150,Journeyman,0;125,225,Expert,0;200,300,Artisan,35
V|159:5,2321:100,2594:1500,2596:120,2678:2,2686:50,2692:40,2723:50,3371:4,3372:40,3713:160,4291:500,4470:38,8343:2000,8925:500
W|1288=4;1475=4;2592=1.1;4304=1.6;4306=1.2;4338=1.7;6452=1.3;6453=1.3;7070=4;7080=14;8170=2;8544=1.7;14047=2;14530=4;19441=4;23567=4;255645=4
K|225|b|16084|2805,13476
K|300|q|0|12939,12920
I|159=Refreshing Spring Water
I|1251=Linen Bandage
I|1288=Large Venom Sac
I|1468=Murloc Fin
I|1475=Small Venom Sac
I|2321=Fine Thread
I|2447=Peacebloom
I|2450=Briarthorn
I|2453=Bruiseweed
I|2589=Linen Cloth
I|2592=Wool Cloth
I|2594=Flagon of Dwarven Honeymead
I|2596=Skin of Dwarven Stout
I|2678=Mild Spices
I|2686=Thunder Ale
I|2692=Hot Spices
I|2723=Bottle of Dalaran Noir
I|3174=Spider Ichor
I|3357=Liferoot
I|3371=Empty Vial
I|3372=Leaded Vial
I|3713=Soothing Spices
I|4291=Silken Thread
I|4304=Thick Leather
I|4306=Silk Cloth
I|4338=Mageweave Cloth
I|4470=Simple Wood
I|6452=Anti-Venom
I|6453=Strong Anti-Venom
I|7070=Elemental Water
I|7080=Essence of Water
I|8170=Rugged Leather
I|8343=Heavy Silken Thread
I|8544=Mageweave Bandage
I|8838=Sungrass
I|8925=Crystal Vial
I|13464=Golden Sansam
I|14047=Runecloth
I|14530=Heavy Runecloth Bandage
I|19441=Huge Venom Sac
I|255645=Swollen Venom Sac
Q|86812|Transmuted Tincture|235906|53|B|47|86927=Running Firewater
Q|96047|Camping 101: First Aid|265813|6|A|4|95998=The Great Outdoors
Q|96622|A Rest Without Pain|244512|57|H|54|96616=Herbs for the Bruised and Weary
Q|97903|Camping 101: First Aid|265809|6|H|4|95998=The Great Outdoors
Q|97919|Camping 101: First Aid|263399|6|A|4|95998=The Great Outdoors
Q|97931|Camping 101: First Aid|265810|6|H|4|95998=The Great Outdoors
Q|97942|Camping 101: First Aid|265811|6|A|4|95998=The Great Outdoors
Q|97955|Camping 101: First Aid|265812|6|H|4|95998=The Great Outdoors
Q|97965|Camping 101: First Aid|263664|6|B|4|95998=The Great Outdoors
F|529|Argent Dawn|
N|760|Lost One Muckdweller|B|1435|61.2|25.3||Fallow Sanctuary|
N|910|Defias Enchanter|B|1431|21.5|73.0||Addle's Stead|
N|2243|Syndicate Sentry|B|1416|57.3|31.0||The Uplands|
N|2261|Syndicate Watchman|B|1424|78.2|43.2||Durnholde Keep|
N|2589|Syndicate Mercenary|B|1417|32.5|26.7||Northfold Manor|
N|2739|Shadowforge Tunneler|B|1418|52.6|32.0||Hammertoe's Digsite|
N|2805|Deneb Walker|A|1417|27.0|58.8||Stromgarde Keep|
N|4278|Commander Springvale|B|1421|44.8|67.8|Shadowfang Keep||
N|5236|Gordunni Shaman|B|1444|59.6|68.7||Ruins of Isildien|
N|6575|Scarlet Trainee|B|1420|82.6|33.8|Scarlet Monastery||
N|10856|Argent Quartermaster Hasana|B|1420|83.2|68.2||The Bulwark|
N|10857|Argent Quartermaster Lightspark|B|1422|42.8|83.8||Chillwind Camp|
N|11261|Doctor Theolen Krastinov|B|1422|69.7|73.2|Scholomance||
N|11536|Quartermaster Miranda Breechlock|B|1423|71.7|50.2||Light's Hope Chapel|
N|12920|Doctor Gregory Victor|H|1417|73.4|36.8||Hammerfall|
N|12939|Doctor Gustaf VanHowzen|A|1445|67.6|48.8||Theramore Isle|
N|13476|Balai Lok'Wein|H|1445|36.5|30.4||Brackenwall Village|
N|235906|Elder Bramblesnap|B|1447|41.7|19.5||Ursolan|
N|244512|Ortak Lomgok|H|2482|13.0|52.9||Elderwild|
N|263399|Sam Sarsaparilla|A|1429|44.9|63.2||Goldshire|
N|263664|Raan Wildwind|B|2521|41.8|44.7||Shen'dar Village|
N|265809|Brakk|H|1411|52.1|47.3||east of Razormane Grounds|
N|265810|Kaga Wildhoof|H|1412|46.2|67.2||Stonebull Lake|
N|265811|Lyreena Duskblade|A|1438|57.6|56.6||east of Dolanaar|
N|265812|Eleanor Shackleton|H|1420|57.2|55.5||east of Cold Hearth Manor|
N|265813|Eric Brighthammer|B|1426|46.7|53.9||Kharanos|
N|266901|Pexmit|B|2482|58.8|34.0||Dae'gun|
C|3275|Linen Bandage|1|30|45|60|1251|1|0|2589:1|a
C|3276|Heavy Linen Bandage|40|50|75|100|2581|1|0|2589:2|t100:150
C|3277|Wool Bandage|80|80|115|150|3530|1|0|2592:1|t250:150
C|3278|Heavy Wool Bandage|115|115|150|185|3531|1|0|2592:2|t1000:150
C|7928|Silk Bandage|150|150|180|210|6450|1|0|4306:1|t5000:150
C|7929|Heavy Silk Bandage|180|180|210|240|6451|1|16112|4306:2|v2805;v13476
C|7934|Anti-Venom|80|80|115|150|6452|3|0|1475:1|t250:150
C|7935|Strong Anti-Venom|130|130|165|200|6453|3|6454|1288:1|d2261:1.3
C|10840|Mageweave Bandage|210|210|240|270|8544|1|16113|4338:1|v2805;v13476
C|10841|Heavy Mageweave Bandage|240|240|270|300|8545|1|0|4338:2|t
C|18629|Runecloth Bandage|260|260|290|320|14529|1|0|14047:1|t
C|18630|Heavy Runecloth Bandage|290|290|320|350|14530|1|0|14047:2|t
C|23787|Powerful Anti-Venom|300|300|330|360|19440|3|19442|19441:1|r529:9000;v10856;v10857;v11536
C|470349|Dense Runecloth Bandage|300|315|327|340|232433|1|232434|14530:2|x
C|1230117|First Aid Kit|20|20|20|20|279968|1|0|1251:3,159:1|t100:150;q96047;q97903;q97919;q97931;q97942;q97955;q97965
C|1244431|Minor Healing Potion|1|55|75|95|118|1|0|3371:1,2678:1,2447:1|t100:150
C|1244432|Lesser Healing Potion|55|85|105|125|858|1|0|3371:1,2678:2,2450:1|t150:150
C|1244433|Healing Potion|110|135|155|175|929|1|0|3372:1,2692:1,2453:1|t800:150
C|1244434|Greater Healing Potion|155|175|195|215|1710|1|255723|3372:1,2692:3,3357:1|d2589:8.5
C|1244435|Superior Healing Potion|215|230|250|270|3928|1|255725|8925:1,3713:1,8838:1|d5236:0
C|1244436|Major Healing Potion|275|290|310|330|13446|1|255729|8925:1,3713:3,13464:1|v266901;q96622
C|1259341|Potent Anti-Venom|215|230|260|290|255715|3|255728|255645:1|d760:0
C|1259342|Simple Poultice|90|90|125|160|255716|3|0|3174:1,2678:1,2723:1|t250:150
C|1259343|Clever Poultice|140|160|190|220|255717|3|255724|1468:1,3713:1,2686:1|d910:0
C|1259344|Superior Poultice|210|225|255|285|255718|3|255727|7070:1,2692:1,2596:1|d2243:0
C|1259345|Powerful Poultice|280|295|325|355|255719|3|255731|7080:1,2692:1,2594:1|q86812
C|1259347|Woolen Tourniquet|120|120|155|190|255720|1|0|2592:2,2321:2|t1200:150
C|1259348|Leather Tourniquet|200|220|250|280|255721|1|255726|4304:2,4291:2|d2739:0
C|1259349|Surgical Tourniquet|265|280|310|340|255722|1|255730|8170:2,14047:2,8343:2|d6575:0
C|1262996|Toxin Study|140|140|140|140|279940|1|273105|6452:1,8544:2,4470:2|d4278:0
C|1263001|Plague Doctor's Laboratory|300|300|300|300|279951|1|273118|4470:2,6453:2,14530:5|d11261:9.1
S|1|14|3275|13
S|14|27|3275|13
S|27|40|3275|15
S|40|52|3276|13
S|52|64|3276|15
S|64|75|3276|18
S|75|80|3276|11
S|80|92|3277|14
S|92|104|3277|17
S|104|115|3277|19
S|115|127|3278|14
S|127|139|3278|17
S|139|150|3278|19
S|150|165|7928|18
S|165|180|7928|24
S|180|195|7929|18
S|195|210|7929|24
S|210|225|10840|18
S|225|237|10840|19
S|237|249|10840|27
S|249|260|10840|43
S|260|274|18629|16
S|274|288|18629|22
S|288|300|18629|28
]==]
local N = NR.profNotes or { pack = ",", way = "", bound = "," }
NR.profNotes = N
N.pack = N.pack .. "159=5,2678=5,3371=5,3372=5,8925=5,"
