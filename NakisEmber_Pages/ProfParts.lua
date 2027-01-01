-- Made by route/build_places.py. Do not edit by hand. Where to get every part a recipe takes (ProfWhere.lua reads one line at a time).
-- From our Farming page's data (FarmDrops.lua), cMaNGOS classic-db (GPL-3) and the client's own terrain and tables; see THIRD_PARTY.md.
--   U|key|name|side|from level|to level|map|x|y|place   I|item|ways: v<keys> sold by, n<map>:<how many>:<spots> grows or lies there,
--   w<lo>-<hi> many mobs of those levels, s<key>:<%> skinned, d<key>:<%> dropped, f<map>:<%>:<spots> fished, e<lo>-<hi> disenchanted from gear,
--   m<skill line>:<learned at> made, q<key>:<title> a quest gives it, c<name> found inside that, x<how>/<more> in words,
--   b<key>:<%>:<name> inside that, which a mob drops. A place that starts with @ is a dungeon, and the spot is its door
--   B|bound|,<items that can't be traded>,
local NR = EmbertracePagesHost
if not NR then return end
NR.profParts = [==[

B|bound|,10543,12662,12735,12753,12938,13180,18240,213370,213373,213378,213381,266138,266139,266140,266141,266142,266143,
U|1|Bloodfeather Wind Witch|B|9|10|1438|32.9|30|The Oracle Glade
U|2|Windfury Matriarch|B|10|11|1412|31.7|26.6|south of Skywatcher Plateau
U|3|Razormane Scout|B|7|8|1411|47.6|48|Razormane Grounds
U|4|High Order Apprentice|B|5|5|2521|45.6|38.7|Windsong Standing Stones
U|5|Makrura Shellhide|B|6|7|1411|60.3|73.5|Darkspear Strand
U|6|Darkeye Bonecaster|B|7|8|1420|47.1|32.4|Agamand Mills
U|7|Scarlet Warrior|B|6|7|1420|32.1|47.4|northwest of Solliden Farmstead
U|8|Rockjaw Skullthumper|B|8|9|1426|71.6|51.8|west of Helm's Bed Lake
U|9|Venture Co. Worker|B|8|9|1412|61.2|37.3|west of Agama'gor
U|10|Bloodfeather Fury|B|9|10|1438|32.9|30|The Oracle Glade
U|11|Riverpaw Outrunner|B|9|10|1429|27.5|89.6|Forest's Edge
U|12|Kobold Miner|B|6|7|1429|41|79.9|Fargodeep Mine
U|13|Brog Hamfist|A|10|10|1429|43.9|66|Goldshire
U|14|Brother Danil|A|5|5|1429|47.5|41.7|Northshire Valley
U|15|Mabel Solaj|A|26|26|1431|74.1|44.9|Darkshire
U|16|Joshua Maclure|A|5|5|1429|42.3|89.3|The Maclure Vineyards
U|17|Barkeep Hann|A|26|26|1431|73.9|44.2|Darkshire
U|18|Innkeeper Farley|A|30|30|1429|43.8|65.9|Goldshire
U|19|Barkeep Dobbins|A|10|10|1429|43.9|65.8|Goldshire
U|20|Quartermaster Lewis|A|20|20|1436|56.9|47.2|Sentinel Hill
U|21|Corporal Bluth|A|40|40|1434|38|3.1|Rebel Camp
U|22|Lindsay Ashlock|A|20|20|1433|23.6|47.5|Lakeshire
U|23|Adlin Pridedrift|A|5|5|1426|30|71.4|Coldridge Valley
U|24|Sergeant De Vries|A|10|10|1429|24.1|73.2|Westbrook Garrison
U|25|Thultash|H|45|45|1435|46.4|54.2|Stonard
U|26|Uthok|H|40|40|1434|31.6|28|Grom'gol Base Camp
U|27|Kazan Mogosh|A|8|8|1426|68.6|54.8|Gol'Bolar Quarry
U|28|Innkeeper Belm|A|30|30|1426|47.3|52.5|Kharanos
U|29|Drake Lindgren|A|10|10|1429|83.2|66.7|Eastvale Logging Camp
U|30|Thurman Mullby|A|30|30|1453|64.6|72|Trade District
U|31|Elly Langston|A|60|60|1453|76.5|54.3|Old Town
U|32|Neal Allen|A|20|20|1437|10.7|56.8|Menethil Harbor
U|33|Gruham Rumdnul|A|25|25|1437|12|57.9|Menethil Harbor
U|34|Innkeeper Helbrek|A|30|30|1437|10.7|60.9|Menethil Harbor
U|35|Yanni Stoutheart|A|15|15|1432|34.8|48.7|Thelsamar
U|36|Xandar Goodbeard|A|15|15|1432|82.6|63.2|The Farstrider Lodge
U|37|Kreg Bilmn|A|10|10|1426|47.2|52.4|Kharanos
U|38|Keeg Gibn|A|10|10|1426|30.4|45.9|Brewnall Village
U|39|Natheril Raincaller|A|57|57|1452|51.4|30.8|Starfall Village
U|40|Joshua Kien|H|5|5|1420|32.3|65.5|Deathknell
U|41|Mrs. Winters|H|10|10|1420|61.1|52.7|Brill
U|42|Edwin Harly|H|18|20|1421|44|39.9|The Sepulcher
U|43|Lyranne Feathersong|A|56|56|1452|52|29.2|Starfall Village
U|44|Innkeeper Anderson|A|30|30|1424|51.1|58.9|Southshore
U|45|Neema|A|33|33|1424|51.1|59.2|Southshore
U|46|Barkeep Kelly|A|40|40|1424|51.5|58.7|Southshore
U|47|Micha Yance|A|40|40|1424|49|55.1|Southshore
U|48|Innkeeper Shay|H|30|30|1424|62.7|19.1|Tarren Mill
U|49|Derak Nightfall|H|32|32|1424|63.1|19.5|Tarren Mill
U|50|Kayren Soothallow|H|30|30|1424|62.5|19.9|Tarren Mill
U|51|Kelsey Yance|B|43|43|1434|28.2|74.4|Booty Bay
U|52|Malygen|A|55|55|1448|62.2|25.6|Talonbranch Glade
U|53|Bale|H|55|55|1448|34.8|53.2|Bloodvenom Post
U|54|Vikki Lonsav|A|36|36|1417|46.4|47.6|Refuge Pointe
U|55|Graud|H|31|31|1417|74.1|32.4|Hammerfall
U|56|Nixxrax Fillamug|B|38|38|1434|27|77.2|Booty Bay
U|57|Grawl|H|44|44|1418|3.1|46.1|Kargath
U|58|Naal Mistrunner|H|40|40|1456|51|53|
U|59|Kawnie Softbreeze|H|8|8|1412|44.8|77|Camp Narache
U|60|Moorat Longstride|H|12|12|1412|45.3|61.4|Bloodhoof Village
U|61|Gloria Femmel|A|20|20|1433|21.6|43.6|Lakeshire
U|62|Gretchen Vogel|A|20|20|1433|17.7|44.4|Lakeshire
U|63|Duokna|H|10|10|1411|42.6|67.4|Valley of Trials
U|64|Jark|H|14|14|1411|54.4|42.2|Razor Hill
U|65|K'waii|H|11|11|1411|56.3|73.5|Sen'jin Village
U|66|Gabrielle Chase|A|53|53|1428|84.2|67.8|Morgan's Vigil
U|67|Trak'gen|H|30|30|1454|48.1|80.2|Valley of Strength
U|68|Asoran|H|30|30|1454|46|40.3|Valley of Wisdom
U|69|Xen'to|H|30|30|1454|57.5|53.3|The Drag
U|70|Denni'ka|H|25|25|1442|73.6|95.4|Malaka'jin
U|71|Barg|H|14|14|1413|51.6|30|The Crossroads
U|72|Jazzik|B|22|22|1413|61.9|38.8|Ratchet
U|73|Sarah Raycroft|A|40|40|1424|49.1|55.2|Southshore
U|74|Bernie Heisten|A|45|45|1419|63.5|17|Nethergarde Keep
U|75|Lyrai|A|9|9|1438|59.4|41|Aldrassil
U|76|Aldia|A|17|17|1438|55.5|57.2|Dolanaar
U|77|Kurll|H|50|50|1447|21.9|52.1|Valormok
U|78|Rarck|H|55|55|1459|49.9|82.1|@Alterac Valley
U|79|Laer Stepperunner|H|42|42|1441|21.1|31.9|Whitereach Post
U|80|Gruna|H|52|52|1428|65.6|24|Flame Crest
U|81|Grimtak|H|14|14|1411|51.2|42.6|Razor Hill
U|82|Zlagk|H|9|9|1411|42.7|67.3|Valley of Trials
U|83|Moodan Sungrain|H|11|11|1412|44.4|78.2|Camp Narache
U|84|Jhawna Oatwind|H|13|13|1412|46.7|64.5|Bloodhoof Village
U|85|Innkeeper Boorand Plainswind|H|30|30|1413|52|29.9|The Crossroads
U|86|Kira Songshine|A|12|12|1429|45.1|69|Goldshire
U|87|Nantar|A|21|21|1440|37.1|49.9|Astranaar
U|88|Maliynn|A|19|19|1440|36.6|49.9|Astranaar
U|89|Haljan Oakheart|A|26|26|1440|34.9|51|Astranaar
U|90|Grawnal|H|32|32|1442|46|58.7|Sun Rock Retreat
U|91|Chylina|A|24|24|1442|35.4|6.2|Stonetalon Peak
U|92|Dendrythis|A|30|30|1457|39.8|20.6|
U|93|Jaeana|A|30|30|1457|62.1|59.6|
U|94|Ellandrieth|A|30|30|1457|64.5|53|Tradesmen's Terrace
U|95|Fyrenna|A|30|30|1457|69.7|44.9|
U|96|Dalmond|A|17|17|1439|37.5|40.6|Auberdine
U|97|Kyndri|A|13|13|1439|36.9|44.6|Auberdine
U|98|Allyndia|A|15|15|1439|37.1|43.7|Auberdine
U|99|Taldan|A|16|16|1439|36.9|43.9|Auberdine
U|100|Tiyani|A|15|15|1439|43.7|76.6|Grove of the Ancients
U|101|Fyldan|A|30|30|1457|48.8|21.4|Craftsmen's Terrace
U|102|Mydrannul|A|30|30|1457|70.7|45.1|
U|103|Brogus Thunderbrew|A|55|55|1459|43|17.6|@Alterac Valley
U|104|Nyoma|A|20|20|1438|57.2|61.2|Dolanaar
U|105|Danlyia|A|17|17|1438|55.4|57.1|Dolanaar
U|106|Ronald Burch|H|30|30|1458|62.4|43.5|Trade Quarter
U|107|Tawny Grisette|H|30|30|1458|63.3|48|Trade Quarter
U|108|Eleanor Rusk|H|30|30|1458|68.8|48.6|
U|109|Morley Bates|H|30|30|1458|78.7|24.6|Magic Quarter
U|110|Truk Wildbeard|A|50|50|1425|14.4|42.3|Wildhammer Keep
U|111|Turhaw|H|40|40|1441|45.5|51.1|Freewind Post
U|112|Jawn Highmesa|H|35|35|1441|46|51.4|Freewind Post
U|113|Ogg'marr|H|40|40|1445|36.6|31|Brackenwall Village
U|114|Bartender Lillian|A|45|45|1445|66.7|45.2|Theramore Isle
U|115|Charity Mipsy|A|35|35|1445|67.5|51.7|Theramore Isle
U|116|Ben Trias|A|25|25|1453|66.3|73.6|Trade District
U|117|Bryllia Ironbrand|A|30|30|1455|39|74|
U|118|Innkeeper Firebrew|A|30|30|1455|18.7|51.5|
U|119|Gwenna Firebrew|A|30|30|1455|19|51.4|
U|120|Jonivera Farmountain|A|55|55|1459|43.1|17.5|@Alterac Valley
U|121|Edris Barleybeard|A|30|30|1455|72.2|75.8|The Military Ward
U|122|Emrul Riknussun|A|30|30|1455|60.6|38.2|The Great Forge
U|123|Erika Tate|A|30|30|1453|78.5|53.1|Old Town
U|124|Barkeep Morag|H|13|13|1454|54.5|68|Valley of Strength
U|125|Bartender Wental|A|21|21|1433|21.7|44.1|Lakeshire
U|126|Innkeeper Renee|H|30|30|1420|61.7|52.1|Brill
U|127|Innkeeper Thulbek|H|30|30|1434|31.4|29.7|Grom'gol Base Camp
U|128|Larhka|H|18|18|1413|52|29.7|The Crossroads
U|129|Dellylah|A|9|9|1438|59.6|40.8|Aldrassil
U|130|Innkeeper Janene|A|30|30|1445|66.5|45.3|Theramore Isle
U|131|Riznek|B|35|35|1441|79.8|75.8|Mirage Raceway
U|132|Innkeeper Brianna|A|30|30|1433|21.9|44.9|Lakeshire
U|133|Innkeeper Hearthstove|A|30|30|1432|35.5|48.4|Thelsamar
U|134|Innkeeper Saelienne|A|30|30|1457|67.2|15.8|
U|135|Innkeeper Keldamyr|A|30|30|1438|55.7|59.8|Dolanaar
U|136|Innkeeper Shaussiy|A|30|30|1439|37|44.1|Auberdine
U|137|Innkeeper Kimlya|A|30|30|1440|37|49.2|Astranaar
U|138|Innkeeper Bates|H|30|30|1421|43.2|41.3|The Sepulcher
U|139|Innkeeper Allison|A|30|30|1453|60.4|75.2|Trade District
U|140|Innkeeper Norman|H|30|30|1458|67.6|38.4|Trade Quarter
U|141|Innkeeper Pala|H|30|30|1456|45.8|64.4|
U|142|Innkeeper Kauth|H|30|30|1412|46|64.1|Bloodhoof Village
U|143|Innkeeper Trelayne|A|30|30|1431|74|44.5|Darkshire
U|144|Innkeeper Wiley|B|35|35|1413|62.1|39.4|Ratchet
U|145|Innkeeper Skindle|B|46|46|1434|27|77.3|Booty Bay
U|146|Innkeeper Grosk|H|30|30|1411|51.6|41.7|Razor Hill
U|147|Innkeeper Gryshka|H|30|30|1454|54.1|68.6|Valley of Strength
U|148|Innkeeper Karakul|H|30|30|1435|45.1|56.6|Stonard
U|149|Nargatt|H|40|40|1434|32.2|29.2|Grom'gol Base Camp
U|150|Innkeeper Byula|H|30|30|1413|45.5|59|Camp Taurajo
U|151|Innkeeper Jayka|H|30|30|1442|47.5|62.1|Sun Rock Retreat
U|152|Innkeeper Fizzgrimble|B|30|30|1446|52.5|28|Gadgetzan
U|153|Innkeeper Shyria|A|30|30|1444|31|43.5|Feathermoon Stronghold
U|154|Innkeeper Greul|H|30|30|1444|74.8|45.1|Camp Mojache
U|155|Innkeeper Thulfram|A|30|30|1425|13.6|41.8|Wildhammer Keep
U|156|Mardrack Greenwell|A|54|54|1444|31.1|43.1|Feathermoon Stronghold
U|157|Faralorn|A|53|53|1444|30.7|43.4|Feathermoon Stronghold
U|158|Harklane|A|49|49|1444|31|46.3|Feathermoon Stronghold
U|159|Dirge Quikcleave|B|43|43|1446|52.6|28.1|Gadgetzan
U|160|Gikkix|B|40|40|1446|66.6|22.2|Steamwheedle Port
U|161|Jabbey|B|40|40|1446|67|22.1|Steamwheedle Port
U|162|Loorana|H|49|49|1444|75.5|43.8|Camp Mojache
U|163|Janet Hommers|A|40|40|1443|66.2|6.6|Nijel's Point
U|164|Harnor|H|40|40|1443|51.2|53.3|Ghost Walker Post
U|165|Tarban Hearthgrain|H|22|22|1413|55.2|32|south of Thorn Hill
U|166|Kuruk|H|30|30|1456|39|64.1|
U|167|Innkeeper Heather|A|30|30|1436|52.9|53.7|Sentinel Hill
U|168|Innkeeper Shul'kar|H|30|30|1418|2.9|46|Kargath
U|169|Innkeeper Adegwa|H|30|30|1417|73.8|32.6|Hammerfall
U|170|Shrye Ragefist|H|55|55|1459|48.5|80.5|@Alterac Valley
U|171|Caretaker Alen|B|52|52|1423|69.8|53.8|Light's Hope Chapel
U|172|Innkeeper Lyshaerya|A|30|30|1443|66.3|6.6|Nijel's Point
U|173|Innkeeper Sikewa|H|30|30|1443|24.1|68.3|Shadowprey Village
U|174|Innkeeper Abeqwa|H|30|30|1441|46.1|51.5|Freewind Post
U|175|Innkeeper Vizzie|B|30|30|1452|61.3|38.8|Everlook
U|176|Himmik|B|60|60|1452|61.3|39.1|Everlook
U|177|Baker Masterson|B|37|37|1422|69.5|79.5|Caer Darrow
U|178|Gorn One Eye|B|55|55|1448|65.2|2.6|northeast of Felpaw Village
U|179|Dargon|B|51|51|1450|48.7|39.1|Nighthaven
U|180|Daeolyn Summerleaf|B|51|51|1450|45.1|34.6|Nighthaven
U|181|My'lanna|B|51|51|1450|44.4|34.1|Nighthaven
U|182|Tukk|H|30|30|1443|25|71.8|Shadowprey Village
U|183|Wulan|H|30|30|1443|26.2|69.7|Shadowprey Village
U|184|Innkeeper Kaylisk|H|30|30|1440|73.9|60.7|Splintertree Post
U|185|Super-Seller 680|B|36|36|1443|40.6|79.2|northeast of Gelkis Village
U|186|Stone Guard Zarg|H|55|55|1454|37|67.2|Valley of Strength
U|187|Nergal|B|52|52|1449|43.3|7.9|Marshal's Refuge
U|188|Christi Galvanis|A|40|40|1443|66.6|6.9|Nijel's Point
U|189|Shen'dralar Provisioner|B|52|52e|1444|60.3|31.4|@Dire Maul
U|190|Lard|H|48|48|1425|78.2|81.3|Revantusk Village
U|191|Otho Moji'ko|H|48|48|1425|79.3|79.1|Revantusk Village
U|192|Calandrath|B|54|54|1451|51.9|39.1|Cenarion Hold
U|193|Jessica Chambers|B|52|52|1423|71.8|48.5|Light's Hope Chapel
U|194|Innkeeper Faralia|A|30|30|1442|35.8|5.7|Stonetalon Peak
U|195|Reagent Bot|B|25|25|1440|15.2|15.2|The Zoram Strand
U|196|Sebelia|B|60|60|2482|70.9|51.5|Summit of Eternity
U|197|Ortak Lomgok|H|60|60|2482|13|52.9|Elderwild
U|198|Aza'bek|H|60|60|1413|49.7|29.4|west of The Crossroads
U|199|Uualia Suncrest|B|5|5|2521|42.8|24.5|Thendal Village
U|200|Zerril Softbreeze|B|20|20|2521|43.8|43.9|Shen'dar Village
U|201|Antelariaa Cloudgaze|B|10|10|2521|63|77.8|Valanaar
U|202|Coriella Calmbreeze|B|10|10|2521|43|43.2|Shen'dar Village
U|203|Veena Vericloud|B|10|10|2521|44.7|45.5|Shen'dar Village
U|204|Repair Bot|B|25|25|1445|51.7|77.1|Wyrmbog
U|205|Innkeeper Zizplink|B|40|40|2548|78.8|54|Powderfuse Port
U|206|Grizzek|B|42|42|2548|76.7|53.1|Powderfuse Port
U|207|Friz Frazzlespark|B|41|41|2548|77.1|52.8|Powderfuse Port
U|208|Donaal Downbreeze|B|10|10|2521|62.2|72.6|Valanaar
U|209|Innkeeper Toka|H|38|38|2548|58|45.1|Rog'mar
U|210|Kalsey Sanden|A|60|60|1433|10.8|72.8|Three Corners
U|211|Nyalah Brightfire|B|10|10|2521|60.6|72.8|Valanaar
U|212|Barracks Master Harlan|A|38|38|2548|64.6|84.1|Farholde Keep
U|213|Martha Wellsworth|A|35|35|2548|64.2|84.1|Farholde Keep
U|214|Cassandra Wheeler|A|40|40|2548|64.6|82.9|Farholde Keep
U|215|Fimbo Greasemitz|B|40|40|2548|79|54.2|Powderfuse Port
U|216|Maka|H|38|38|2548|58.2|45.9|Rog'mar
U|217|Naluk|H|36|36|2548|57.9|45.8|Rog'mar
U|218|Qujo|H|48|48|1425|77.9|78|Revantusk Village
U|219|Burt Lazlo|A|38|38|2548|64.5|84.2|Farholde Keep
U|220|Gabbi Goodwhistle|B|60|60|1411|46|13.8|northeast of Rocktusk Farm
U|221|Kobold Laborer|B|3|4|1429|48.6|29.1|Echo Ridge Mine
U|222|Vile Familiar|B|3|4|1411|44.6|56.1|Valley of Trials
U|223|Al'Aketh Brute|B|4|4|2521|36.5|33|Thendal Grove
U|224|Kobold Worker|B|3|3|1429|49.4|34.7|Northshire Valley
U|225|Al'Aketh Neophyte|B|4|4|2521|36.7|33.1|Thendal Grove
U|226|Wretched Zombie|B|1|2|1420|32.8|63.5|Deathknell
U|227|Gnarlpine Avenger|B|9|10|1438|40.3|79.4|Gnarlpine Hold
U|228|Venture Co. Supervisor|B|9|10|1412|60.7|37|west of Agama'gor
U|229|Vile Fin Attacker|B|9|9|1420|17.3|60.8|Whispering Forest
U|230|Frostmane Seer|B|8|9|1426|41.8|35.2|Shimmer Ridge
U|231|Great Goretusk|B|16|17|1433|31.3|72|Lakeridge Highway
U|232|Goretusk|B|14|15|1436|46.3|51.8|north of Stendel's Pond
U|233|Young Goretusk|B|12|13|1436|54.3|42.4|north of Sentinel Hill
U|234|Bellygrub|B|24|24|1433|16|49.3|Lake Everstill
U|235|Fleshripper|B|13|14|1436|39.8|68.2|Moonbrook
U|236|Young Fleshripper|B|10|11|1436|61|29.3|west of Forest's Edge
U|237|Salt Flats Vulture|B|32|34|1441|83.2|73.3|Mirage Raceway
U|238|Salt Flats Scavenger|B|30|32|1441|87.9|65.3|The Shimmering Flats
U|239|Bluegill Raider|B|28|29|1437|9.5|69|Baradin Bay
U|240|Murloc Netter|B|14|15|1436|33.9|18.7|Longshore
U|241|Murloc Oracle|B|17|18|1436|27.1|72.7|Longshore
U|242|Vile Fin Lakestalker|B|18|19|1421|73.9|17.4|The Dawning Isles
U|243|Bluegill Murloc|B|20|21|1437|14|40.5|Bluegill Marsh
U|244|Greymist Coastrunner|B|12|13|1439|39.3|27.8|Mist's Edge
U|245|Vile Fin Tidehunter|B|13|14|1421|59.1|18.1|The Shining Strand
U|246|Greymist Oracle|B|18|19|1439|31.2|85.8|Twilight Shore
U|247|Murloc Flesheater|B|18|19|1433|42.5|50.5|Lake Everstill
U|248|Murloc Scout|B|19|20|1433|40.5|49|Lake Everstill
U|249|Saltspittle Puddlejumper|B|19|20|1440|21.1|43.1|Lake Falathim
U|250|Saltspittle Warrior|B|19|20|1440|21.1|43.1|Lake Falathim
U|251|Maria Lumere|A|30|30|1453|55.6|85.6|Mage Quarter
U|252|Hula'mahi|H|30|30|1413|51.4|30.2|The Crossroads
U|253|Selina Weston|H|12|12|1420|61.8|49.9|Brill
U|254|Timberling|B|5|6|1438|60.8|67.8|Lake Al'Ameth
U|255|Riverpaw Herbalist|B|14|15|1436|30.2|49.9|Alexston Farmstead
U|256|Shadethicket Wood Shaper|B|23|24|1440|33.3|68.2|The Ruins of Stardust
U|257|Shadethicket Raincaller|B|22|23|1440|33.3|68.2|The Ruins of Stardust
U|258|Fen Dweller|B|20|21|1437|21.1|45.3|Black Channel Marsh
U|259|Bloodpetal Lasher|B|48|49|1449|68.4|30.1|southeast of Lakkari Tar Pits
U|260|Tangled Horror|B|40|41|1435|10.1|32.3|Misty Valley
U|261|Bloodpetal Thresher|B|49|50|1449|68.4|30.1|southeast of Lakkari Tar Pits
U|262|Timberling Bark Ripper|B|7|8|1438|52.6|72.2|Lake Al'Ameth
U|263|Fen Creeper|B|24|25|1437|22.5|30|Sundown Marsh
U|264|Warpwood Moss Flayer|B|52|53|1448|58.1|20.4|Irontree Woods
U|265|Irontree Stomper|B|52|53|1448|49.2|20.2|Irontree Woods
U|266|Dire Mottled Boar|B|6|7|1411|47.2|38.3|east of Razormane Grounds
U|267|Mangy Mountain Boar|B|14|15|1432|62.6|60.3|Ironband's Excavation Site
U|268|Mountain Boar|B|10|11|1432|35.5|34|south of Silver Stream Mine
U|269|Rockhide Boar|B|7|8|1429|59.1|76.5|south of Crystal Lake
U|270|Elder Mottled Boar|B|8|9|1411|47.1|20.2|northwest of Razorwind Canyon
U|271|Stonetusk Boar|B|5|6|1429|32.2|83.9|The Stonefield Farm
U|272|Large Crag Boar|B|6|7|1426|36.3|52.2|Chill Breeze Valley
U|273|Mature Paletusk|B|38|38|2548|69.8|64.4|Eastwind Shore
U|274|Crag Boar|B|5|6|1426|46.2|63.8|southeast of The Grizzled Den
U|275|Scarlet Friar|B|9|10|1420|79.4|56.2|Crusader Outpost
U|276|Murloc Forager|B|9|10|1429|79.5|47.2|Stone Cairn Lake
U|277|Bandit Highwayman|B|8|8|2521|44.7|73.9|Gustberry Lowlands
U|278|Murloc|B|6|7|1429|54.6|66.9|Crystal Lake
U|279|Bloodtalon Taillasher|B|6|8|1411|68.9|71.2|Echo Isles
U|280|Windfury Sorceress|B|9|10|1412|31.6|22.8|Skywatcher Plateau
U|281|Windfury Harpy|B|7|8|1412|32.4|42.2|
U|282|Vampiric Duskbat|B|8|9|1420|81.3|66.5|west of The Bulwark
U|283|Leper Gnome|B|8|10|1426|25.7|43|Gnomeregan
U|284|Elder Crag Boar|B|7|8|1426|57.3|56.7|The Tundrid Hills
U|285|Moonrage Whitescalp|B|10|11|1421|54.9|21.7|The Shining Strand
U|286|Sunscale Scytheclaw|B|16|18|1413|57.6|54.1|Raptor Grounds
U|287|Mangy Duskbat|B|3|4|1420|35.7|61.5|Deathknell
U|288|Bristleback Battleboar|B|4|5|1412|63.7|78.4|Brambleblade Ravine
U|289|Raging Cliff Stormer|B|18|19|1442|48.7|34.9|Mirkfallon Lake
U|290|Foreststrider Fledgling|B|11|13|1439|43.2|68.1|Twilight Vale
U|291|Wild Buck|B|18|19|1440|21.8|33.2|northeast of Lake Falathim
U|292|Grizzled Black Bear|B|13|14|1432|65.9|74.2|Ironband's Excavation Site
U|293|Barrens Giraffe|B|15|16|1413|56.4|40.3|The Stagnant Oasis
U|294|Thunderhead|B|20|21|1413|48.8|60.5|Southern Barrens
U|295|Thistle Bear|B|11|12|1439|44.3|31|northeast of Mist's Edge
U|296|Antonio Perelli|A|35|35|1429|42.6|66.6|Goldshire
U|297|Montarr|H|36|36|1441|45.2|50.7|Freewind Post
U|298|Kixxle|B|25|25|1437|50.2|37.8|west of The Green Belt
U|299|Lhara|B|35|35|1412|37.4|44.9|southwest of Hunter Rise|Darkmoon Faire only
U|300|Carnivorous Weed|B|36|36|1434|34|29.2|Grom'gol Base Camp
U|301|Bloodpetal Flayer|B|51|52|1449|53.1|62.5|southwest of Fire Plume Ridge
U|302|Warpwood Shredder|B|53|54|1448|58.1|20.4|Irontree Woods
U|303|Lake Skulker|B|15|16|1421|71.5|36.2|Fenris Isle
U|304|Harvest Golem|B|11|12|1436|56.8|35.7|Saldean's Farm
U|305|Harvest Watcher|B|14|15|1436|39.1|52.1|Alexston Farmstead
U|306|Black Ooze|B|23|24|1437|44.9|26.6|Ironbeard's Tomb
U|307|Venture Co. Overseer|B|17|18|1413|59.9|3.7|west of Boulder Lode Mine
U|308|Black Slime|B|20|21|1437|66.2|61.4|Mosshide Fen
U|309|Venture Co. Engineer|B|20|21|1442|64.1|39.5|Cragpool Lake
U|310|Venture Co. Machine Smith|B|21|22|1442|63.4|40|Cragpool Lake
U|311|Boss Copperplug|B|19|19|1413|60|4.1|west of Boulder Lode Mine
U|312|Savannah Huntress|B|11|12|1413|54.8|30.5|south of Thorn Hill
U|313|Tunnel Rat Geomancer|B|12|13|1432|35.5|23.9|Silver Stream Mine
U|314|Razormane Geomancer|B|12|13|1413|56.9|25.1|Thorn Hill
U|315|Hexed Troll|B|8|9|1411|67.7|83.5|Echo Isles
U|316|Searing Blade Cultist|B|13|15e|1454|52.6|49|@Ragefire Chasm
U|317|Tide Crawler|B|12|14|1439|42.1|24.8|Mist's Edge
U|318|Ragefire Trogg|B|13|15e|1454|52.6|49|@Ragefire Chasm
U|319|Defias Trapper|B|12|13|1436|44.9|22.7|Jangolode Mine
U|320|Bloodfeather Matriarch|B|11|11|1438|32.9|30|The Oracle Glade
U|321|Stonesplinter Skullthumper|B|13|14|1432|34.7|84.9|Stonesplinter Valley
U|322|Charys Yserian|A|50|50|1453|44.8|86.4|Mage Quarter
U|323|Dewin Shimmerdawn|A|25|25|1437|8|56.4|Menethil Harbor
U|324|Samor Festivus|A|25|25|1437|10.5|60.1|Menethil Harbor
U|325|Bliztik|B|36|36|1431|18|54.4|Raven Hill
U|326|Deneb Walker|A|45|45|1417|27|58.8|Stromgarde Keep
U|327|Kzixx|B|25|25|1431|81.8|19.9|south of The Darkened Bank
U|328|Wallace the Blind|B|19|19|1421|43.9|84.6|The Greymane Wall
U|329|Harklan Moongrove|A|24|24|1440|50.8|67|Silverwind Refuge
U|330|Balai Lok'Wein|H|43|43|1445|36.5|30.4|Brackenwall Village
U|331|Nightbane Shadow Weaver|B|27|28|1431|66.1|70.9|The Rotting Orchard
U|332|Bloodfury Harpy|B|23|24|1442|31.2|63.9|The Charred Vale
U|333|Blackrock Tracker|B|23|24|1433|35.9|10.8|Render's Camp
U|334|Bloodfury Windcaller|B|24|25|1442|31.2|63.9|The Charred Vale
U|335|Grimtotem Geomancer|B|25|27|1441|34.1|38|Darkcloud Pinnacle
U|336|Bluegill Muckdweller|B|23|24|1437|21.9|37.7|Bluegill Marsh
U|337|Thistlefur Avenger|B|23|24|1440|36.8|35.2|Thistlefur Village
U|338|Dragonmaw Bonewarder|B|27|28|1437|47.6|46.9|Angerfang Encampment
U|339|Syndicate Shadow Mage|B|21|22|1424|79.6|41.8|Durnholde Keep
U|340|Razormane Stalker|B|22|23|1413|43.5|82.8|Blackthorn Ridge
U|341|Venture Co. Drone|B|22|22|1436|70.7|73|east of The Dust Plains
U|342|Galak Wrangler|B|25|26|1441|41.9|38.4|Splithoof Crag
U|343|Ghostpaw Alpha|B|27|28|1440|66.6|70.1|Nightsong Woods
U|344|Young Black Ravager|B|23|24|1431|54.6|63.7|northwest of The Yorgen Farmstead
U|345|Ghostpaw Howler|B|23|24|1440|58.4|67.6|south of Greenpaw Village
U|346|Rabid Dire Wolf|B|20|21|1431|19.2|27.8|The Darkened Bank
U|347|Slavering Worg|B|18|19e|1421|44.8|67.8|@Shadowfang Keep
U|348|Bleak Worg|B|18|19e|1421|44.8|67.8|@Shadowfang Keep
U|349|Dire Condor|B|18|19|1433|59.8|76.1|west of Render's Valley
U|350|Giant Plains Creeper|B|35|36|1417|58.8|64.6|Go'Shek Farm
U|351|Plains Creeper|B|32|33|1417|70.5|46.7|southwest of Hammerfall
U|352|Wildthorn Lurker|B|28|29|1440|90.1|67.5|Nightsong Woods
U|353|Giant Moss Creeper|B|24|25|1424|36.8|55.9|northeast of Azurelode Mine
U|354|Elder Moss Creeper|B|26|27|1424|65.8|70.9|Dun Garok
U|355|Black Widow Hatchling|B|24|25|1431|32.4|54.7|northeast of Addle's Stead
U|356|Wildthorn Venomspitter|B|24|25|1440|56.3|71.6|east of Mystral Lake
U|357|Deepmoss Webspinner|B|19|20|1442|75.5|44.5|Windshear Crag
U|358|Venom Web Spider|B|19|20|1431|15|68.1|Addle's Stead
U|359|Deepmoss Creeper|B|16|17|1442|54.6|75.2|Sishir Canyon
U|360|Leech Stalker|B|21|22|1437|55.3|63.7|Thelgen Rock
U|361|Tarantula|B|15|16|1433|11.2|79.6|Three Corners
U|362|Dalaran Brewmaster|A|15|16|1421|62.6|65.1|Ambermill
U|363|Murloc Hunter|B|16|17|1436|25.9|50.1|Longshore
U|364|Riverpaw Scout|B|12|13|1436|42.3|19.9|Jangolode Mine
U|365|Venture Co. Logger|B|18|19|1442|65.4|50.5|Windshear Crag
U|366|Venture Co. Drudger|B|14|15|1413|56.4|8.2|The Sludge Fen
U|367|Grimtotem Sorcerer|B|15|16|1442|77.8|86.3|Grimtotem Post
U|368|Tunnel Rat Kobold|B|11|12|1432|37.5|16.3|Silver Stream Mine
U|369|Blackrock Grunt|B|19|20|1433|73.9|78.3|Render's Valley
U|370|Stonesplinter Seer|B|13|14|1432|34.7|84.9|Stonesplinter Valley
U|371|Moonkin|B|12|13|1439|43|49.3|north of Ameth'Aran
U|372|Blackwood Warrior|B|16|17|1439|52|33.9|Cliffspring River
U|373|Gapp Jinglepocket|B|30|30|1440|62.1|82.8|Silverwing Grove
U|374|Hecht Copperpinch|B|30|30|1413|46.7|8.3|Mor'shan Base Camp
U|375|Targot Jinglepocket|B|30|30|1417|46.5|45.3|Refuge Pointe
U|376|Kosco Copperpinch|B|30|30|1417|74.2|29.3|Hammerfall
U|377|Wrathtail Priestess|B|20|21|1440|7.3|14.4|The Zoram Strand
U|378|Foulweald Warrior|B|23|24|1440|55.2|63|Greenpaw Village
U|379|Plague Spreader|B|27|28|1431|24.6|30.6|Raven Hill Cemetery
U|380|Nightbane Dark Runner|B|28|29|1431|66|73.9|The Rotting Orchard
U|381|Cursed Marine|B|27|28|1437|14.6|23.8|The Lost Fleet
U|382|Torn Fin Coastrunner|B|29|30|1424|30.3|73.3|Western Strand
U|383|Galak Mauler|B|27|28|1441|43.3|33.6|west of Razorfen Downs
U|384|Torn Fin Muckdweller|B|28|29|1424|32.5|72.8|Western Strand
U|385|Crimson Whelp|B|25|26|1437|65.1|43.5|Dragonmaw Retreat
U|386|Bristleback Geomancer|B|19|20|1413|53.3|53.2|Bramblescar
U|387|Lost Whelp|B|24|25|1437|66.9|49.3|Dragonmaw Retreat
U|388|Blackfathom Sea Witch|B|23|24e|1440|14.5|14.2|@Blackfathom Deeps
U|389|Blackrock Sentry|B|21|22e|1433|65.8|54.1|Galardell Valley
U|390|Blackrock Shadowcaster|B|22|23e|1433|68.3|56.3|Galardell Valley
U|391|Agam'ar|B|24|25e|1413|42.9|90.2|@Razorfen Kraul
U|392|Haunted Servitor|B|20|21e|1421|44.8|67.8|@Shadowfang Keep
U|393|Mo'grosh Enforcer|B|18|19e|1432|69.5|22.6|Mo'grosh Stronghold
U|394|Mo'grosh Shaman|B|18|19e|1432|69.5|22.6|Mo'grosh Stronghold
U|395|Stonesplinter Geomancer|B|17|18|1432|70.9|64.3|Ironband's Excavation Site
U|396|Black Dragon Whelp|B|17|18|1433|34.5|73.1|Lakeridge Highway
U|397|Riverpaw Mystic|B|18|19|1436|63.1|76.5|The Dust Plains
U|398|Felmusk Shadowstalker|B|26|27|1440|67.3|55.6|Night Run
U|399|Dust Devil|B|18|19|1436|35.4|34.9|north of Gold Coast Quarry
U|400|Scorpashi Snapper|B|30|31|1443|65.7|26.8|west of Sargeron
U|401|Scorpid Reaver|B|31|32|1441|72.4|57.5|The Shimmering Flats
U|402|Scorpid Terror|B|33|34|1441|71.6|74.5|The Shimmering Flats
U|403|Cave Stalker|B|21|22|1437|49.3|60.4|Excavation Site: Wetlands
U|404|Green Recluse|B|21|22|1431|68.1|22.7|Brightwood Grove
U|405|Giant Moss Creeper|B|24|25|1416|23.4|77.7|Dalaran
U|406|Bluegill Raider|B|28|29|1417|21.6|96.9|The Drowned Reef
U|407|Deepmoss Venomspitter|B|17|18|1442|53|74.5|Sishir Canyon
U|408|Pygmy Venom Web Spider|B|18|19|1431|10.6|55.5|The Hushed Bank
U|409|Gloomrise Soldier|B|28|28|1412|34.4|10.3|Gloomrise
U|410|Forest Lurker|B|10|11|1432|29.7|18.5|Silver Stream Mine
U|411|Greater Tarantula|B|19|20|1433|51.9|41.2|Alther's Mill
U|412|Gloomrise Spinner|B|28|28|1412|33.1|10|Gloomrise
U|413|Mist Creeper|B|13|14|1421|35.1|9.9|north of The Skittering Dark
U|414|Vicious Night Web Spider|B|9|10|1420|86|52.5|Venomweb Vale
U|415|Cliff Lurker|B|13|14|1432|64.7|53.3|north of Ironband's Excavation Site
U|416|Whirlwind Shredder|B|32|34|1443|61.3|76.9|east of Mannoroc Coven
U|417|Wrathtail Sea Witch|B|19|20|1440|10.9|28.6|The Zoram Strand
U|418|Whirlwind Ripper|B|32|34|1443|48.6|33.4|west of Thunder Axe Fortress
U|419|Swirling Vortex|B|33|34|1441|71.6|90.5|The Shimmering Flats
U|420|Dark Iron Shadowcaster|B|31|32|1417|48.2|88.1|northeast of Thandol Span
U|421|Kurzen War Panther|B|32|33|1434|45.7|9.7|Kurzen's Compound
U|422|Scarlet Tracking Hound|B|33|34e|1420|82.6|33.8|@Scarlet Monastery
U|423|Greater Kraul Bat|B|32|32e|1413|42.9|90.2|@Razorfen Kraul
U|424|Withered Warrior|B|34|35e|1413|49.8|92.5|Razorfen Downs
U|425|Vicious Owlbeast|B|42|43|1425|26.2|63.9|Bogen's Ledge
U|426|Bloodsail Elder Magus|B|44|45|1434|30.5|89.7|Wild Shore
U|427|Northspring Roguefeather|B|48|49|1444|39.1|13.1|Ruins of Ravenwind
U|428|Gordunni Warlock|B|43|44|1444|61.1|56.5|Ruins of Isildien
U|429|Dunemaul Ogre|B|45|46|1446|40.1|72.7|Southmoon Ruins
U|430|Spitelash Screamer|B|47|48|1447|33.9|59.5|Ruins of Eldarath
U|431|Timbermaw Pathfinder|B|46|47|1447|33|44.1|Bear's Head
U|432|Jadefire Felsworn|B|50|51|1448|37|68.1|Ruins of Constellas
U|433|Skullsplitter Hunter|B|41|42|1434|45.6|42.2|Ruins of Zul'Mamwe
U|434|Southsea Pirate|B|44|45|1446|73|47.2|Lost Rigger Cove
U|435|Murloc Oracle|B|38|39|2548|71.7|63.2|Eastwind Shore
U|436|Murloc Warrior|B|40|41|2548|70.9|65.2|Eastwind Shore
U|437|Flamesnorting Whelp|B|26|27|1437|66.6|42.9|The Green Belt
U|438|Scarlet Magician|B|29|30e|1420|83.7|35|Whispering Gardens
U|439|Diathorus the Seeker|B|34|34|1413|54|2.9|south of Demon Fall Ridge
U|440|Caedakar the Vicious|B|24|24|1440|29|15|southeast of Twilight Vale
U|441|Mechano-Tank|B|29|30e|1426|24.3|39.8|@Gnomeregan
U|442|Arnak Grimtotem|B|29|29|1441|38.1|26.9|Darkcloud Pinnacle
U|443|Caverndeep Looter|B|26|26e|1426|18.7|38.7|west of Gnomeregan
U|444|Prospector Ryedol|A|35|35|1418|53.4|43.5|south of Hammertoe's Digsite
U|445|Shadowforge Warrior|B|38|39|1418|42.7|29.6|Angor Fortress
U|446|Kolkar Windchaser|B|31|32|1443|73|47.9|Kolkar Village
U|447|Kurzen Medicine Man|B|32|33|1434|44.5|10|Kurzen's Compound
U|448|Witherbark Headhunter|B|34|35|1417|68.2|79.5|Witherbark Village
U|449|Bloodscalp Scout|B|34|35|1434|25.2|11.3|Ruins of Zul'Kunda
U|450|Syndicate Spy|B|35|36|1416|61|43.5|Strahnbrad
U|451|Hatefury Betrayer|B|32|33|1443|76.5|23.9|Sargeron
U|452|Mirefin Muckdweller|B|36|37|1445|57.4|15.3|Dreadmurk Shore
U|453|Crushridge Ogre|B|34|35|1416|52.6|42.1|Crushridge Hold
U|454|Mirefin Warrior|B|37|38|1445|63.6|28|Dreadmurk Shore
U|455|Witherbark Axe Thrower|B|32|33|1417|61.6|72.1|Witherbark Village
U|456|Outcast Necromancer|B|39|40|2652|28.3|26.5|Valley of Bones
U|457|Wildthorn Stalker|B|20|21|1440|22.9|48.5|The Shrine of Aessina
U|458|Professor Thaddeus Paleo|B|35|35|1429|41.3|70.1|Goldshire|Darkmoon Faire only
U|459|Highland Thrasher|B|33|34|1417|40.1|67.1|southeast of Circle of Inner Binding
U|460|Nightbane Vile Fang|B|29|30|1431|72.9|72.2|west of Tranquil Gardens Cemetery
U|461|Ghostpaw Runner|B|19|20|1440|31.3|49.8|Astranaar
U|462|Elder Darkshore Thresher|B|16|18|1439|49.4|11.3|Mist's Edge
U|463|Ornery Plainstrider|B|16|17|1413|54.6|50.4|Southern Barrens
U|464|Zhevra Charger|B|17|18|1413|56.6|47.5|southeast of The Stagnant Oasis
U|465|Starving Dire Wolf|B|19|20|1431|33.6|24.5|The Darkened Bank
U|466|Giant Foreststrider|B|17|19|1439|38|91.4|Twilight Vale
U|467|Bloodsnout Worg|B|16|17|1421|49.8|77.7|northeast of The Greymane Wall
U|468|Raging Thunder Lizard|B|33|34|1443|66.4|58.4|east of Scrabblescrew's Camp
U|469|Savannah Matriarch|B|17|18|1413|62.2|33|north of Ratchet
U|470|Sparkleshell Tortoise|B|30|31|1441|82.7|54.4|The Shimmering Flats
U|471|Silithid Grub|B|20|20|1413|43.3|70.1|Field of Giants
U|472|Needles Cougar|B|27|28|1441|64|48.5|east of Windbreak Canyon
U|473|Highland Strider|B|30|31|1417|24.9|36.8|south of Circle of West Binding
U|474|Snapjaw|B|30|31|1416|29.7|37.1|Misty Shore
U|475|Nightbane Worgen|B|26|27|1431|61.2|30.3|Brightwood Grove
U|476|Young Stranglethorn Tiger|B|30|31|1434|33|9.7|northwest of Nesingwary's Expedition
U|477|Young Panther|B|30|31|1434|41.8|12.7|northeast of Lake Nazferiti
U|478|Elder Shadowhorn Stag|B|26|27|1440|68.6|69|Nightsong Woods
U|479|Highland Razormaw|B|27|28|1437|68.1|32.9|Raptor Ridge
U|480|Tharynn Bouden|A|10|10|1429|41.9|67.1|Goldshire
U|481|Amy Davenport|A|20|20|1433|24|47.6|Lakeshire
U|482|Gina MacGregor|A|15|15|1436|57.6|54|Sentinel Hill
U|483|Gunder Thornbush|A|30|30|1431|73.8|45.1|Darkshire
U|484|Banalash|H|50|50|1435|44.6|56.8|Stonard
U|485|Nerrist|H|40|40|1434|32.7|29.2|Grom'gol Base Camp
U|486|Edna Mullby|A|30|30|1453|64.7|71.5|Trade District
U|487|Alexandra Bolero|A|30|30|1453|53.4|81.7|Mage Quarter
U|488|Jennabink Powerseam|A|25|25|1437|8.1|56|Menethil Harbor
U|489|Kersok Prond|A|25|25|1437|10.4|60.7|Menethil Harbor
U|490|Drac Roughcut|A|15|15|1432|35.6|49|Thelsamar
U|491|Rann Flamespinner|A|15|15|1432|36|46|Thelsamar
U|492|Lohgan Eva|A|5|5|1431|75.7|44.7|Darkshire
U|493|Golorn Frostbeard|A|10|10|1426|46.8|53.7|Kharanos
U|494|Abigail Shiel|H|9|9|1420|61|52.4|Brill
U|495|Zora Guthrek|H|55|55|1459|50.1|82.1|@Alterac Valley
U|496|Christoph Jeffcoat|H|32|32|1424|62.3|19.2|Tarren Mill
U|497|Mallen Swain|H|32|32|1424|62|21|Tarren Mill
U|498|Danielle Zipstitch|A|27|27|1431|75.8|45.4|Darkshire
U|499|Sheri Zipstitch|A|31|31|1431|75.6|45.4|Darkshire
U|500|Xizk Goodstitch|B|43|43|1434|28.7|76.9|Booty Bay
U|501|Cowardly Crosby|B|40|40|1434|27|82.6|Wild Shore
U|502|Clyde Ranthal|A|31|31|1433|83.9|70.9|east of Render's Valley
U|503|George Candarte|H|31|31|1424|92|38.6|Thoradin's Wall
U|504|Rikqiz|B|43|43|1434|28.4|76|Booty Bay
U|505|Hammon Karwn|A|35|35|1417|46.4|47.4|Refuge Pointe
U|506|Androd Fadran|A|37|37|1417|45|46.9|Refuge Pointe
U|507|Tunkk|H|34|34|1417|74.8|34.6|Hammerfall
U|508|Keena|H|33|33|1417|74|32.7|Hammerfall
U|509|Blixrez Goodstitch|B|43|43|1434|28.2|77.5|Booty Bay
U|510|Mahu|H|30|30|1456|43.7|44.8|
U|511|Wunna Darkmane|H|10|10|1412|45.5|61.8|Bloodhoof Village
U|512|Franklin Hamar|A|26|26|1433|22.1|45.6|Lakeshire
U|513|Captured Servant of Azora|B|22|22|1433|69.4|79.3|Render's Valley
U|514|Flakk|H|15|15|1411|52.9|42|Razor Hill
U|515|Tai'tasi|H|12|12|1411|56.3|73.8|Sen'jin Village
U|516|Borya|H|30|30|1454|63.1|51.2|The Drag
U|517|Tamar|H|30|30|1454|63|45.4|The Drag
U|518|Felika|H|30|30|1454|59.8|55.1|The Drag
U|519|Tari'qa|H|14|14|1413|51.7|30.1|The Crossroads
U|520|Wrahk|H|18|18|1413|52.2|31.7|The Crossroads
U|521|Ranik|B|22|22|1413|62|38.7|Ratchet
U|522|Andrew Hilbert|H|18|20|1421|43.2|40.8|The Sepulcher
U|523|Nadyia Maneweaver|A|30|30|1438|41.8|49.5|south of Wellspring Lake
U|524|Narret Shadowgrove|A|16|16|1438|55.3|57.1|Dolanaar
U|525|Syurana|A|55|55|1452|51.6|29.8|Starfall Village
U|526|Dalria|A|24|24|1440|35.1|52|Astranaar
U|527|Shandrina|A|24|24|1440|49.5|67.1|Silverwind Refuge
U|528|Lardan|A|25|25|1440|34.8|49.8|Astranaar
U|529|Elynna|A|30|30|1457|64.6|22.1|Craftsmen's Terrace
U|530|Valdaron|A|14|14|1439|38.1|40.6|Auberdine
U|531|Ullanna|A|15|15|1439|43.8|76.4|Grove of the Ancients
U|532|Saenorion|A|30|30|1457|63.6|22.6|Craftsmen's Terrace
U|533|Mythrin'dir|A|30|30|1457|61|17.7|Craftsmen's Terrace
U|534|Daniel Bartlett|H|30|30|1458|64.3|37.8|Trade Quarter
U|535|Millie Gregorian|H|30|30|1458|70.6|30|Magic Quarter
U|536|Joseph Moore|H|30|30|1458|70.5|58.8|Rogues' Quarter
U|537|Felicia Doan|H|30|30|1458|64.3|50.1|Trade Quarter
U|538|Jandia|H|37|37|1441|46.2|51.5|Freewind Post
U|539|Helenia Olden|A|34|34|1445|66.4|51.5|Theramore Isle
U|540|Fillius Fizzlespinner|A|30|30|1455|38.5|73.7|
U|541|Bombus Finespindle|A|30|30|1455|39.6|34.2|The Great Forge
U|542|Svalbrad Farmountain|A|55|55|1459|42.8|16.9|@Alterac Valley
U|543|Poranna Snowbraid|A|30|30|1455|43.5|28.7|The Great Forge
U|544|Burbik Gearspanner|A|30|30|1455|46.6|27.3|The Great Forge
U|545|Jillian Tanner|A|30|30|1453|71.7|62.7|Old Town
U|546|Kalldan Felmoon|B|27|27|1413|45.9|35.6|north of Lushwater Oasis
U|547|Shimra|H|30|30|1454|48|80.2|Valley of Strength
U|548|Yonada|H|25|25|1413|45|59.3|Camp Taurajo
U|549|Gorbold Steelhand|A|30|30|1439|38.1|41.2|Auberdine
U|550|Ghok'kah|H|43|43|1445|35.2|30.9|Brackenwall Village
U|551|Vizzklick|B|50|50|1446|51|27.3|Gadgetzan
U|552|Jun'ha|H|31|31|1417|72.8|36.6|Hammerfall
U|553|Brienna Starglow|A|40|40|1444|89|45.8|Thalanaar
U|554|Harlown Darkweave|A|27|27|1440|18.2|60|The Shrine of Aessina
U|555|Pratt McGrubben|A|55|55|1444|30.6|42.6|Feathermoon Stronghold
U|556|Jangdor Swiftstrider|H|49|49|1444|74.5|42.9|Camp Mojache
U|557|Darnall|B|53|53|1450|51.6|33.2|Nighthaven
U|558|Vivianna|A|52|52|1444|31.2|43.4|Feathermoon Stronghold
U|559|Sheendra Tallgrass|H|50|50|1444|74.5|42.8|Camp Mojache
U|560|Nioma|A|50|50|1425|13.3|43.4|Wildhammer Keep
U|561|Shadi Mistrunner|H|30|30|1456|40.5|63.4|
U|562|Outfitter Eric|A|35|35|1455|43|29.2|The Great Forge
U|563|Christopher Hewen|A|30|30|1436|52.3|52.9|Sentinel Hill
U|564|Kireena|H|41|41|1443|51|53.4|Ghost Walker Post
U|565|Qia|B|51|51|1452|61.2|37.2|Everlook
U|566|Meilosh|B|55|55|1450|31.5|92|northeast of Felpaw Village
U|567|Masat T'andr|B|44|44|1435|26.4|31.6|The Harborage
U|568|Lorelae Wintersong|B|51|51|1450|48.2|40|Nighthaven
U|569|Lah'Mawhani|H|30|30|1443|23.1|71.8|Shadowprey Village
U|570|Kulwia|H|32|32|1442|45.4|59.4|Sun Rock Retreat
U|571|Vendor-Tron 1000|B|38|38|1443|60.3|38.1|north of Kormek's Hut
U|572|Jase Farlane|B|56|56|1423|70.8|48.1|Light's Hope Chapel
U|573|Leonard Porter|A|55|55|1422|43|84.3|Chillwind Camp
U|574|Werg Thickblade|H|55|55|1420|83.4|69.9|The Bulwark
U|575|Zannok Hidepiercer|B|59|59|1451|81.8|17.8|Valor's Rest
U|576|Blimo Gadgetspring|B|55|55|1447|45.2|90.8|The Ruined Reaches
U|577|Gigget Zipcoil|B|52|52|1425|34.4|38.6|north of Quel'Danil Lodge
U|578|Haughty Modiste|B|51|51|1446|66.5|22.3|Steamwheedle Port
U|579|Mishta|B|58|58|1451|49.8|36.4|Cenarion Hold
U|580|Riley Peltskinner|A|60|60|1429|47|39.9|Northshire Valley
U|581|Indari Sunseam|B|5|5|2521|44.7|44.5|Shen'dar Village
U|582|Othesia Evengale|B|10|10|2521|64.4|81.2|Valanaar
U|583|Iallion Featherfall|B|10|10|2521|59|75.5|Valanaar
U|584|Belandiel Farflight|B|10|10|2521|44.8|45|Shen'dar Village
U|585|Basket of Textile Supplies|H|60|60|1413|49.6|29.6|west of The Crossroads
U|586|Dala Fairmaw|B|61|61|2482|21|78.7|southwest of Malorne's Retreat
U|587|Ishlee Breezewhisper|B|10|10|2521|59.6|76.1|Valanaar
U|588|Mendalass Tattermend|B|10|10|2521|43.3|43.4|Shen'dar Village
U|589|Gilliwigs|B|41|41|2548|79.3|54.7|Powderfuse Port
U|590|Kagil|H|10|10|1411|40.8|67.9|Valley of Trials
U|591|Terunne Bearshaper|A|11|11|1438|59.4|38.6|Aldrassil
U|592|Elder Lake Creeper|B|18|19|1421|76.2|22.5|The Dawning Isles
U|593|Jeeda|H|24|24|1442|47.6|61.7|Sun Rock Retreat
U|594|Shadethicket Bark Ripper|B|26|27|1440|66.2|82.1|Fallen Sky Lake
U|595|Elder Timberling|B|10|11|1438|43.9|27|Wellspring River
U|596|Wenikee Boltbucket|B|19|19|1413|49.1|11.2|east of Gold Road
U|597|Dark Strand Enforcer|B|20|21|1440|31.6|31.2|The Ruins of Ordil'Aran
U|598|Shadethicket Stone Mover|B|25|26|1440|66.2|82.1|Fallen Sky Lake
U|599|Tainted Shrubbery|B|55|56|2482|63.3|68.4|Tainted Foothills
U|600|Rotting Behemoth|B|55|56|1422|62.4|35.4|west of The Weeping Cave
U|601|Constrictor Vine|B|45|46e|1443|29.1|62.5|@Maraudon
U|602|Dawn Brightstar|A|35|35|1429|64.9|69.2|Tower of Azora
U|603|Lizzarik|B|19|19|1413|52.6|31|The Crossroads
U|604|Witchwing Slayer|B|16|17|1413|38.9|14.3|The Dry Hills
U|605|Redridge Mystic|B|18|19|1433|24.8|31.7|Redridge Canyons
U|606|Defias Pillager|B|14|15|1436|43.9|68.1|Moonbrook
U|607|Riverpaw Bandit|B|16|17|1436|57.2|73|The Dust Plains
U|608|Reef Frenzy|B|14|15|1421|34.2|47.8|South Tide's Run
U|609|Vile Fin Oracle|B|19|20|1421|72|18.3|Fenris Isle
U|610|Tunnel Rat Forager|B|11|12|1432|37.5|16.3|Silver Stream Mine
U|611|Wild Grell|B|11|12|1439|46.5|38.7|Bashal'Aran
U|612|Redridge Basher|B|19|20|1433|32.4|29.2|Redridge Canyons
U|613|Riverpaw Gnoll|B|11|12|1436|43.9|16.5|Jangolode Mine
U|614|Grimtotem Mercenary|B|14|15|1442|81.7|87.6|Greatwood Vale
U|615|Stonesplinter Trogg|B|11|12|1432|32|74.9|Stonesplinter Valley
U|616|Southsea Brigand|B|12|13|1413|63.9|44.8|The Merchant Coast
U|617|Ravenclaw Slave|B|11|12|1421|52.7|14.6|The Ivar Patch
U|618|Witchwing Harpy|B|14|15|1413|40.8|16.2|The Dry Hills
U|619|Defias Rogue Wizard|B|9|10|1429|74.1|51.8|Heroes' Vigil
U|620|Scarlet Missionary|B|7|8|1420|51.7|66.7|west of Ruins of Lordaeron
U|621|Bloodfury Ambusher|B|23|24|1442|31.2|63.9|The Charred Vale
U|622|Bloodfury Slayer|B|25|26|1442|28.3|70.2|The Charred Vale
U|623|Syndicate Watchman|B|20|21|1424|78.2|43.2|Durnholde Keep
U|624|Foulweald Totemic|B|23|24|1440|55.2|63|Greenpaw Village
U|625|Mosshide Gnoll|B|20|21|1437|61.8|71.6|south of Mosshide Fen
U|626|Skeletal Horror|B|23|24|1431|80.6|59.3|north of Tranquil Gardens Cemetery
U|627|Blackrock Champion|B|24|25|1433|29.6|11.2|Render's Camp
U|628|Mosshide Brute|B|24|25|1437|38.6|29.7|south of Saltspray Glen
U|629|Defias Digger|B|15|16|1436|42.7|75.7|Moonbrook
U|630|Witchwing Windcaller|B|17|18|1413|38.8|12.9|The Dry Hills
U|631|Roberto Pupellyverbos|A|30|30|1453|60|77.1|The Canals
U|632|Julia Gallina|A|30|30|1453|59.8|77.4|The Canals
U|633|Jarel Moor|A|30|30|1453|41.9|82.5|The Slaughtered Lamb
U|634|Joachim Brenlow|A|30|30|1453|51.5|93.8|Mage Quarter
U|635|Mikhail|A|30|30|1437|10.6|60.7|Menethil Harbor
U|636|Bruuk Barleybeard|A|50|50|1455|72.5|76.9|The Military Ward
U|637|Malgin Barleybrew|A|25|25r|1413|49.4|84.4|Bael Modan
U|638|Malgin Barleybrew|A|25|25r|1413|49.4|84.4|Bael Modan
U|639|Ravenous Darkhound|B|9|10|1420|88.2|46.4|Venomweb Vale
U|640|Prowler|B|9|10|1429|80.6|78.8|Ridgepoint Tower
U|641|Mottled Worg|B|11|12|1421|57.8|10|Malden's Orchard
U|642|Gray Forest Wolf|B|7|8|1429|61.3|66.8|Tower of Azora
U|643|Worg|B|10|11|1421|66.6|6.3|northwest of The Shining Strand
U|644|Prairie Stalker|B|7|8|1412|52.6|44.4|The Golden Plains
U|645|Prairie Wolf Alpha|B|9|10|1412|62.3|58.7|north of Galak Camp
U|646|Winter Wolf|B|7|8|1426|34|42.2|Iceflow Lake
U|647|Decrepit Darkhound|B|5|6|1420|38.6|41.8|east of Whispering Shore
U|648|Vuldren|B|6|6|2521|43.3|38.8|Shen'dar Highlands
U|649|Snow Tracker Wolf|B|6|7|1426|44.6|47.1|northwest of Kharanos
U|650|Juvenile Vuldren|B|1|1|2521|44.8|26.8|Thendal Grove
U|651|Coyote Packleader|B|11|12|1436|39.7|26.5|west of Jangolode Mine
U|652|Coyote|B|10|11|1436|58.4|14.7|The Jansen Stead
U|653|Spined Crawler|B|20|21|1440|9.8|32.6|The Zoram Strand
U|654|Shore Crawler|B|17|18|1436|25.7|65.5|Longshore
U|655|Raging Reef Crawler|B|20|21|1439|30.6|90.5|Twilight Shore
U|656|Clattering Crawler|B|19|20|1440|12.4|28.4|The Zoram Strand
U|657|Sand Crawler|B|13|14|1436|47.9|10.3|Longshore
U|658|Enraged Reef Crawler|B|30|32|1443|24.8|39.5|Sar'theris Strand
U|659|Windsong Crawler|B|8|8|2521|53.9|58.6|Windsong Lake
U|660|Raging Agam'ar|B|25|26e|1413|42.9|90.2|@Razorfen Kraul
U|661|Venture Co. Strip Miner|B|40|41|1434|41.6|43.5|northeast of The Cape of Stranglethorn
U|662|Defias Worker|B|16|17|1436|40.8|78.9|The Dagger Hills
U|663|Ridge Huntress|B|38|39|1418|32.2|49.9|The Dustbowl
U|664|Ridge Stalker Patriarch|B|40|41|1418|16.2|53.8|The Dustbowl
U|665|Gravelsnout Surveyor|B|29|30|1441|67.5|58.5|west of The Shimmering Flats
U|666|Venture Co. Miner|B|34|35|1434|28.2|8|east of Ruins of Zul'Kunda
U|667|Apothecary Faustin|H|40|40|1431|87.5|35.2|Beggar's Haunt
U|668|Whirlwind Stormwalker|B|35|37|1443|41.9|52|west of Kodo Graveyard
U|669|Gravelsnout Digger|B|28|29|1441|67.5|58.5|west of The Shimmering Flats
U|670|Boulderfist Magus|B|36|37|1417|54.2|77.7|Boulderfist Hall
U|671|Cliff Stormer|B|15|17|1442|72.8|88.2|Grimtotem Post
U|672|Malformed Defias Drone|B|23|23|1436|69.5|74|east of The Dust Plains
U|673|Brawler|B|16|16|1432|34.6|90.6|Stonesplinter Valley
U|674|Goblin Craftsman|B|18|19e|1436|42.5|71.7|@The Deadmines
U|675|Kobold Tunneler|B|5|6|1429|38.9|81.5|Fargodeep Mine
U|676|Venture Co. Laborer|B|6|7|1412|53.7|47.7|The Golden Plains
U|677|Kobold Digger|B|12|13|1436|45.3|20.5|Jangolode Mine
U|678|Fen Lord|B|25|26|1437|29.6|28.2|Sundown Marsh
U|679|Venture Co. Worker|B|8|9|1413|38.8|48.5|Agama'gor
U|680|Cracked Golem|B|18|19|1439|35.5|85.1|Remtravel's Excavation
U|681|Stone Behemoth|B|19|20|1439|35.7|85.6|Remtravel's Excavation
U|682|Enraged Stone Spirit|B|24|25|1442|30.4|66|The Charred Vale
U|683|Furious Stone Spirit|B|26|27|1442|32|73.3|The Charred Vale
U|684|Sickly Refugee|A|19|20|1421|45.2|84.8|The Greymane Wall
U|685|Berserk Trogg|B|19|20|1432|70.9|64.3|Ironband's Excavation Site
U|686|Molten Elemental|B|13|15e||||Ragefire Chasm
U|687|Stonesplinter Digger|B|18|19|1432|70.9|64.3|Ironband's Excavation Site
U|688|Searing Infernal|B|29|30|1440|83.2|69.9|Felfire Hill
U|689|Thundering Boulderkin|B|28|29|1441|10.3|16.3|east of Thalanaar
U|690|Searing Infernal|B|29|30|1413|53.7|2.5|south of Demon Fall Ridge
U|691|Elemental Slave|A|33|34|1416|20.8|60.5|Dalaran
U|692|Karm Ironquill|A|16|16|1432|37|47.3|Thelsamar
U|693|Karen Taylor|A|22|22|1433|24.8|47.5|Lakeshire
U|694|Thrawn Boltar|A|29|29|1426|45.3|51.5|Kharanos
U|695|Loslor Rudge|A|10|10|1426|50.1|49.4|Steelgrill's Depot
U|696|Fradd Swiftgear|A|24|24|1437|26.4|25.8|Sundown Marsh
U|697|Namdo Bizzfizzle|A|24|24|1426|21.9|31.9|northwest of Gnomeregan
U|698|Rizz Loosebolt|B|31|31|1416|47.3|35.2|Slaughter Hollow
U|699|Mazk Snipeshot|B|36|36|1434|28.4|75.1|Booty Bay
U|700|Gnaz Blunderflame|B|42|42|1434|51|35.2|west of Zul'Gurub
U|701|Ruppo Zipcoil|B|52|52|1425|34.2|37.8|north of Quel'Danil Lodge
U|702|Hurklor|B|46|46|1434|29|75|Booty Bay
U|703|Jansen Underwood|B|49|49|1434|29|75.5|Booty Bay
U|704|Taur Stonehoof|H|30|30|1456|39.9|55.5|
U|705|Kurm Stonehoof|H|40|40|1456|34.5|56.8|
U|706|Herble Baubbletump|A|30|30|1431|78|48.3|Darkshire
U|707|Wuark|H|16|16|1411|51.9|41.2|Razor Hill
U|708|Grelkor|H|55|55|1459|49.7|82.5|@Alterac Valley
U|709|Sumi|H|30|30|1454|82.4|23.8|Valley of Honor
U|710|Gorina|H|30|30|1454|73.1|26.7|Valley of Honor
U|711|Sovik|H|30|30|1454|75.6|25.2|Valley of Honor
U|712|Hraq|H|18|18|1413|51.1|29|The Crossroads
U|713|Gagsprocket|B|20|20|1413|62.7|36.3|Ratchet
U|714|Dalaran Miner|A|15|16|1421|62.5|62.7|Ambermill
U|715|Golnir Bouldertoe|A|30|30|1455|51.1|26.1|The Great Forge
U|716|Lana Thunderbrew|A|55|55|1459|43.4|15.6|@Alterac Valley
U|717|Thurgrum Deepforge|A|30|30|1455|51.8|42.7|The Great Forge
U|718|Wizzle Brassbolts|B|31|31|1441|78.1|77|Mirage Raceway
U|719|Elizabeth Van Talen|H|30|30|1458|75.7|74.4|Rogues' Quarter
U|720|Samuel Van Brunt|H|30|30|1458|61.2|29.5|War Quarter
U|721|Sarah Killian|H|30|30|1458|56.6|37.3|War Quarter
U|722|Gearcutter Cogspinner|A|30|30|1455|67.9|43.3|Tinker Town
U|723|Krinkle Goodsteel|B|40|40|1446|51.5|28.8|Gadgetzan
U|724|Kaita Deepforge|A|30|30|1453|63.3|37.6|Dwarven District
U|725|Brooke Stonebraid|A|30|30|1453|59.3|37.7|Dwarven District
U|726|Billibub Cogspinner|A|30|30|1453|62.4|30.2|Dwarven District
U|727|Thelgrum Stonehammer|A|30|30|1439|38.2|41.2|Auberdine
U|728|Elisa Steelhand|A|30|30|1439|38.1|41.2|Auberdine
U|729|Jinky Twizzlefixxit|B|30|30|1441|77.7|77.9|Mirage Raceway
U|730|Zan Shivsproket|B|60|60|1416|86|80|Ravenholdt Manor
U|731|Harggan|A|49|49|1425|13.4|44.1|Wildhammer Keep
U|732|Gharash|H|45|45|1435|45.5|51.5|Stonard
U|733|Jubie Gadgetspring|B|55|55|1447|45.2|90.8|The Ruined Reaches
U|734|Knaz Blunderflame|B|42|42|1434|51|35.2|west of Zul'Gurub
U|735|Jazzrik|B|38|38|1418|42.5|52.7|Valley of Fangs
U|736|Yuka Screwspigot|B|53|53|1428|66|22.1|north of Flame Crest
U|737|Tink Sprocketwhistle|A|24|24|1426|24.3|39.8|@Gnomeregan
U|738|Xizzer Fizzbolt|B|57|57|1452|60.8|38.6|Everlook
U|739|Lunnix Sprocketslip|B|54|54|1452|61.8|38.6|Everlook
U|740|Master Smith Burninate|B|52|52|1427|38.7|28.4|Thorium Point
U|741|Zorbin Fandazzle|B|40|40|1444|44.8|43.4|The Forgotten Coast
U|742|Smith Slagtree|H|47|47|1425|77.4|80.1|Revantusk Village
U|743|Vargus|B|57|57|1451|51.1|38.7|Cenarion Hold
U|744|Craftsman Wilhelm|B|57|57|1423|71.2|49.9|Light's Hope Chapel
U|745|Toron Rockhoof|B|60|60|2482|68.9|47.3|Summit of Eternity
U|746|Aedi Thriceforged|B|20|20|2521|44.8|44.4|Shen'dar Village
U|747|Daeann Steelwind|B|10|10|2521|65.5|80.3|Valanaar
U|748|Messana Crestwind|B|10|10|2521|44.7|44.6|Shen'dar Village
U|749|Mika Darby|B|44|44|2548|77.8|52|Powderfuse Port
U|750|Kor'gar|B|41|41|2548|77.6|50.9|Powderfuse Port
U|751|Dalaran Miner|A|15|16|1421|62.5|62.7|Ambermill
U|752|Scarred Crag Boar|B|9|10|1426|82.7|35.5|North Gate Outpost
U|753|Loch Crocolisk|B|14|15|1432|56.1|37.8|west of The Loch
U|754|Deviate Crocolisk|B|18|19|1413|46|36.5|@Wailing Caverns
U|755|Elder Saltwater Crocolisk|B|38|38e|1434|33.4|32.5|The Savage Coast
U|756|Giant Wetlands Crocolisk|B|25|26|1437|17|26.9|Bluegill Marsh
U|757|Moonstalker Runt|B|10|11|1439|45|57.2|Ameth'Aran
U|758|Ornery Galestrider|B|8|8|2521|49.7|81.8|Windfield Orchard
U|759|Ursera Scavenger|B|4|4|2521|36.9|24.6|northwest of Thendal Grove
U|760|Timber Wolf|B|2|2|1429|51|44.4|Northshire Valley
U|761|Young Wolf|B|1|1|1429|47.3|39.6|Northshire Valley
U|762|Small Crag Boar|B|3|3|1426|21.4|71.3|Coldridge Valley
U|763|Duskbat|B|1|2|1420|29.7|64.1|Deathknell
U|764|Plainstrider|B|1|2|1412|45.3|85.5|Red Cloud Mesa
U|765|Mountain Cougar|B|3|3|1412|52.3|90.8|Red Cloud Mesa
U|766|Mottled Boar|B|1|2|1411|44.5|64.1|Valley of Trials
U|767|Scorpid Worker|B|3|3|1411|40.8|64.1|Valley of Trials
U|768|Young Thistle Boar|B|1|2|1438|56.7|44.3|Shadowglen
U|769|Sickly Deer|B|5|5|1439|46|41.4|Bashal'Aran
U|770|Sickly Gazelle|B|3|3|1413|51|19.5|west of Gold Road
U|771|Thistle Boar|B|2|3|1438|60.5|34.3|Shadowglen
U|772|Adair Gilroy|A|60|60|1453|51.8|74.8|The Canals
U|773|Salazar Bloch|H|30|30|1458|77.3|38.6|Magic Quarter
U|774|Al'Aketh Guardian|B|10|10|2521|61.1|51.8|Shrine of Akir
U|775|Highlands Bandit|B|7|7|2521|48.4|36.4|Shen'dar Highlands
U|776|Dustwind Pillager|B|7|8|1411|47.4|30.6|Razorwind Canyon
U|777|Palemane Skinner|B|6|7|1412|48.2|72.1|northwest of Red Cloud Mesa
U|778|Venture Co. Supervisor|B|9|10|1413|37.9|48.3|Agama'gor
U|779|Avette Fellwood|A|24|24|1431|73.2|44.8|Darkshire
U|780|Kimberly Hiett|A|20|20|1433|21.9|45.7|Lakeshire
U|781|Marda Weller|A|30|30|1453|64|68.7|Trade District
U|782|Lina Stover|A|30|30|1453|58.7|69|Trade District
U|783|Frederick Stover|A|30|30|1453|58.5|69.1|Trade District
U|784|Edwina Monzor|A|25|25|1437|11.1|58.3|Menethil Harbor
U|785|Haren Kanmae|B|41|41|1434|28.3|74.6|Booty Bay
U|786|Kuna Thunderhorn|H|30|30|1456|46.6|45.7|
U|787|Jin'sora|H|30|30|1454|77.9|38.5|Valley of Honor
U|788|Benijah Fenner|H|30|30|1458|58.4|32.6|
U|789|Abigail Sawyer|H|30|30|1458|54.8|38.1|War Quarter
U|790|Thalgus Thunderfist|A|30|30|1455|61.8|90|The Military Ward
U|791|Starn|H|37|37|1441|45|50.6|Freewind Post
U|792|Mu'uta|H|35|35|1417|72.6|33.4|Hammerfall
U|793|Narianna|B|51|51|1450|53.2|42.7|Nighthaven
U|794|Rabid Thistle Bear|B|13|14|1439|52.8|27.7|Cliffspring River
U|795|Ferocious Grizzled Bear|B|11|12|1421|49.4|17.4|southwest of The Ivar Patch
U|796|Black Bear Patriarch|B|16|17|1432|71.7|40.3|south of Mo'grosh Stronghold
U|797|Giant Grizzled Bear|B|12|13|1421|37.7|16.6|The Skittering Dark
U|798|Giant Ashenvale Bear|B|29|30|1440|82.9|48.4|Satyrnaar
U|799|Mangeclaw|B|11|11|1426|78.3|37.8|North Gate Outpost
U|800|Forest Moss Creeper|B|20|21|1424|60.9|38.2|south of Tarren Mill
U|801|Keeper Albagorm|A|30|30|1442|37.1|8.1|Stonetalon Peak
U|802|Galak Mauler|B|27|28|1413|49.5|97.3|Razorfen Downs
U|803|Charred Ancient|B|25|26|1442|32.7|72.8|The Charred Vale
U|804|Blackened Ancient|B|27|28|1442|30.9|64.7|The Charred Vale
U|805|Bloodpetal Trapper|B|52|53|1449|40.3|23.3|southwest of Lakkari Tar Pits
U|806|Swampwalker|B|38|39|1435|14.9|38.7|Misty Valley
U|807|Thistleshrub Dew Collector|B|47|48|1446|29.4|66.3|Thistleshrub Valley
U|808|Thistleshrub Rootshaper|B|49|50|1446|29.7|66.4|Thistleshrub Valley
U|809|Whip Lasher|B|54|54|1444|64.8|30.1|@Dire Maul
U|810|Monstrous Ooze|B|25|26|1437|44|24.7|Ironbeard's Tomb
U|811|Carrion Horror|B|35|37|1443|50|59|Kodo Graveyard
U|812|Hagg Taurenbane|B|26|26r|1413|43.2|83.2|Blackthorn Ridge
U|813|Thultazor|H|45|45|1435|45.9|53.1|Stonard
U|814|Keldric Boucher|A|30|30|1453|63|74.9|Trade District
U|815|Jasper Fel|A|30|30|1453|80.2|70|SI:7
U|816|Sloan McCoy|A|25|25|1453|78.7|70.9|SI:7
U|817|Nandar Branson|A|34|34|1424|50.9|57.1|Southshore
U|818|Bro'kin|B|49|49|1416|38|38|Ruins of Alterac
U|819|Sly Garrett|B|46|46|1434|28.4|76.9|Booty Bay
U|820|Drovnar Strongbrew|A|38|40|1417|46.4|47|Refuge Pointe
U|821|Glyx Brewright|B|45|45|1434|28.1|78|Booty Bay
U|822|Mani Winterhoof|H|30|30|1456|47.2|34.1|
U|823|Nida Winterhoof|H|30|30|1456|49.4|39.5|
U|824|Gerald Crawley|A|25|25|1433|20|41.2|Lakeshire
U|825|Malissa|A|24|24|1431|79.4|44.3|Darkshire
U|826|Rekkul|H|30|30|1454|44|58.4|Valley of Strength
U|827|Kor'geld|H|30|30|1454|56.1|34.4|The Drag
U|828|Zeal'aya|H|30|30|1454|55|39.6|The Drag
U|829|Jaysin Lanyda|A|40|40|1424|50.8|59|Southshore
U|830|Patrice Dwyer|H|20|20|1421|43|41.9|The Sepulcher
U|831|Kyrai|A|30|30|1457|38.8|35.4|
U|832|Fahran Silentblade|A|28|28|1440|36.5|49.5|Astranaar
U|833|Chardryn|A|30|30|1457|48.3|69.2|The Temple Gardens
U|834|Ulthir|A|30|30|1457|55.8|24.7|Craftsmen's Terrace
U|835|Ezekiel Graves|H|30|30|1458|75.5|51.6|
U|836|Algernon|H|30|30|1458|51.7|74.7|The Apothecarium
U|837|Katrina Alliestar|H|30|30|1458|54.8|49.6|The Apothecarium
U|838|Uma Bartulm|A|37|37|1445|64|47.6|Theramore Isle
U|839|Gwina Stonebranch|A|30|30|1455|55.2|58.8|The Great Forge
U|840|Kurdrum Barleybeard|A|55|55|1459|42.8|16.6|@Alterac Valley
U|841|Tynnus Venomsprout|A|30|30|1455|53|13.7|The Forlorn Cavern
U|842|Soolie Berryfizz|A|30|30|1455|66.6|54.4|Tinker Town
U|843|Eldraeith|A|30|30|1453|55.7|85.3|Mage Quarter
U|844|Alchemist Pestlezugg|B|45|45|1446|50.9|27|Gadgetzan
U|845|Smudge Thunderwood|B|45|45|1416|86|79.6|Ravenholdt Manor
U|846|Logannas|A|52|52|1444|32.6|44|Feathermoon Stronghold
U|847|Bronk|H|49|49|1444|76|43.4|Camp Mojache
U|848|Rartar|H|45|45|1435|45.4|57|Stonard
U|849|Nina Lightbrew|A|49|49|1419|66.8|18.6|Nethergarde Keep
U|850|Yaelika Farclaw|H|55|55|1459|48.4|80.3|@Alterac Valley
U|851|Evie Whirlbrew|B|58|58|1452|60.8|37.8|Everlook
U|852|Khur Hornstriker|B|57|57|1451|48.8|37|Cenarion Hold
U|853|Iaadaria Bitterwind|A|10|10|2521|66.3|79.5|Valanaar
U|854|Valiena Swiftgale|B|10|10|2521|59.2|76.3|Valanaar
U|855|Krikshank|B|39|39|2548|76.8|51.2|Powderfuse Port
U|856|Tuu'li|H|20|20|1442|71.5|99.8|west of Malaka'jin
U|857|Burning Blade Felsworn|B|31|32|1443|54.5|27.5|Thunder Axe Fortress
U|858|Bleakheart Shadowstalker|B|27|28|1440|81.5|50|Satyrnaar
U|859|Dragonmaw Raider|B|26|27|1437|45.8|45.4|Angerfang Encampment
U|860|Mosshide Fenrunner|B|22|23|1437|45.3|34.1|south of Ironbeard's Tomb
U|861|Bloodscalp Shaman|B|33|34|1434|29.7|19.6|Bal'lal Ruins
U|862|Maraudine Wrangler|B|37|38|1443|34.5|56.7|Valley of Spears
U|863|Ferocious Yeti|B|31|32|1416|40.1|91.7|The Headland
U|864|Bloodscalp Hunter|B|34|35|1434|25.2|11.3|Ruins of Zul'Kunda
U|865|Galak Stormer|B|26|27|1441|43.3|33.6|west of Razorfen Downs
U|866|Fire Roc|B|43|45|1446|44.1|39.5|Abyssal Sands
U|867|Dread Swoop|B|32|33|1443|69.1|62.2|north of Magram Village
U|868|Dread Flyer|B|36|37|1443|42.8|47.7|northwest of Kodo Graveyard
U|869|Searing Roc|B|47|49|1446|40.9|63.2|Southmoon Ruins
U|870|Low Plains Buzzard|B|37|37|2548|67.7|51.3|west of Powderfuse Port
U|871|Black Slayer|B|46|48|1419|61|26.8|Serpent's Coil
U|872|Giant Buzzard|B|39|41|1418|16|58.7|Apocryphan's Rest
U|873|Sky Shadow|B|55|56|1430|37.9|41.3|Deadwind Ravine
U|874|Mesa Buzzard|B|34|35|1417|36.5|66.3|south of Circle of Inner Binding
U|875|Young Mesa Buzzard|B|31|32|1417|69.3|52.4|north of Witherbark Village
U|876|Buzzard|B|37|39|1418|50.3|60|north of Agmond's End
U|877|Carrion Vulture|B|50|52|1422|32.3|62.4|The Bulwark
U|878|Drywallow Snapper|B|37|38|1445|36.2|59.5|The Quagmire
U|879|Mottled Drywallow Crocolisk|B|38|39|1445|46.2|60.9|The Dragonmurk
U|880|Wetlands Crocolisk|B|23|24|1437|34.6|29|Sundown Marsh
U|881|Sawtooth Snapper|B|41|42|1435|79.4|26.7|north of Sorrowmurk
U|882|Sawtooth Crocolisk|B|38|39|1435|56.5|52.3|west of Pool of Tears
U|883|Snapjaw Crocolisk|B|35|36|1434|39.5|28.7|east of Mizjah Ruins
U|884|Young Wetlands Crocolisk|B|21|22|1437|52.2|36.2|The Green Belt
U|885|Saltwater Crocolisk|B|35|36|1434|21.6|17.7|The Savage Coast
U|886|Mottled Raptor|B|22|23|1437|24.2|48.3|Black Channel Marsh
U|887|Lashtail Raptor|B|35|36|1434|32.1|23.8|west of Kal'ai Ruins
U|888|Highland Raptor|B|23|24|1437|54.7|28|north of The Green Belt
U|889|Stranglethorn Raptor|B|33|34|1434|24.8|16.1|north of The Savage Coast
U|890|Mudrock Tortoise|B|36|37|1445|62.2|28.8|Dreadmurk Shore
U|891|Steeljaw Snapper|B|42|43|1446|68.1|37.8|Wavestrider Beach
U|892|Coralshell Lurker|B|53|54|1447|86.2|29.4|The Shattered Strand
U|893|Saltwater Snapjaw|B|49|50|1425|83|52.9|The Overlook Cliffs
U|894|Surf Glider|B|48|50|1446|66|61.9|Southbreak Shore
U|895|Mudrock Spikeshell|B|37|38|1445|60.9|7.6|Dreadmurk Shore
U|896|Child of Tortolla|B|57|58|2482|35.4|47.7|Cradle of Tranquility
U|897|Sparkleshell Snapper|B|34|35|1441|82.7|54.4|The Shimmering Flats
U|898|Coralshell Tortoise|B|50|52|1447|84.8|12.7|Jagged Reef
U|899|Stolid Snapjaw|B|46|47|1443|29.1|62.5|@Maraudon
U|900|Maddened Rotclaw|B|25|25|1437|64.4|53.7|Mosshide Fen
U|901|Elder Gray Bear|B|25|26|1424|26.5|52.4|Azurelode Mine
U|902|Vicious Gray Bear|B|22|23|1424|40.9|39.5|east of Hillsbrad Fields
U|903|Elder Ashenvale Bear|B|25|26|1440|71.2|49.8|Night Run
U|904|Ashenvale Bear|B|21|22|1440|40.6|66.6|north of The Talondeep Path
U|905|Elder Gray Bear|B|25|26|1416|15.4|83.2|Dalaran
U|906|Mountain Lion|B|32|33|1416|32.1|82.9|Gavin's Naze
U|907|Hulking Mountain Lion|B|33|34|1416|53.6|31.6|The Uplands
U|908|Feral Mountain Lion|B|27|28|1424|63.6|68|Nethander Stead
U|909|Starving Mountain Lion|B|23|24|1424|52.8|32.2|Darrow Hill
U|910|Barbed Lasher|B|44|45e|1443|29.1|62.5|@Maraudon
U|911|Tar Lurker|B|52|54|1449|45.5|18.2|Lakkari Tar Pits
U|912|Lake Frenzy|B|15|16|1421|73.1|12.7|Lordamere Lake
U|913|Wandering Forest Walker|B|44|46|1444|57.4|73.3|Ruins of Isildien
U|914|Sha'ni Proudtusk|H|56|56|1428|80|45.4|Dreadmaul Rock
U|915|Dorb|H|41|41|2548|63.9|17|Bolder'ok
U|916|Murkgill Warrior|B|35|36|1434|34.6|23.4|Kal'ai Ruins
U|917|Kurzen Jungle Fighter|B|32|33|1434|44.5|10|Kurzen's Compound
U|918|Daggerspine Raider|B|38|39|1417|22.6|86.8|The Drowned Reef
U|919|Syndicate Thief|B|33|34|1416|58.4|67.7|Sofera's Naze
U|920|Syndicate Highwayman|B|30|31|1417|33.8|30.8|Northfold Manor
U|921|Drysnap Crawler|B|33|34|1443|24.1|81.9|Sar'theris Strand
U|922|Galak Windchaser|B|24|25|1441|41.9|38.4|Splithoof Crag
U|923|Tar Creeper|B|51|52|1449|46.6|33.4|Lakkari Tar Pits
U|924|Deadwood Gardener|B|48|49|1448|48.8|90.4|Deadwood Village
U|925|Vilebranch Witch Doctor|B|46|47|1425|67.3|68.7|Jintha'Alor
U|926|Rumbling Exile|B|38|39|1417|35.7|58.8|Circle of Inner Binding
U|927|Harvest Reaper|B|17|18|1436|63.6|61.4|The Dead Acre
U|928|Shrike Bat|B|38|39e|1418|44.6|12.1|@Uldaman
U|929|Living Storm|B|47|49|1446|30.4|77.6|west of Valley of the Watchers
U|930|Skeletal Summoner|B|39|40e|1413|49|93.9|@Razorfen Downs
U|931|Shadowforge Geologist|B|40|41e|1418|44.6|12.1|@Uldaman
U|932|Ambershard Crusher|B|40|41e|1443|32.4|65.4|Valley of Spears
U|933|Witherbark Berserker|B|36|37e|1417|24|65.2|Stromgarde Keep
U|934|Saltscale Tide Lord|B|37|37e|1434|24.9|24.8|The Vile Reef
U|935|Crushridge Plunderer|B|36|37e|1416|37.2|54.6|Ruins of Alterac
U|936|Jungle Thunderer|B|37|38|1434|41.9|27.6|west of Venture Co. Base Camp
U|937|Elder Mistvale Gorilla|B|40|41|1434|33.5|65.4|Mistvale Valley
U|938|Groddoc Ape|B|42|43|1444|59.6|60.5|Ruins of Isildien
U|939|Un'Goro Gorilla|B|50|51|1449|67.1|15.3|east of Fungal Rock
U|940|Groddoc Thunderer|B|49|50|1444|43.2|23.1|The Twin Colossals
U|941|Hecklefang Stalker|B|22|23|1413|45.4|76|Southern Barrens
U|942|Gray Bear|B|21|22|1424|64.4|34|south of Tarren Mill
U|943|Bloodfen Raptor|B|35|36|1445|41.4|17.7|Bluefen
U|944|Hulking Gritjaw Basilisk|B|35|36|1443|56.8|46.9|north of Ghost Walker Post
U|945|Elder Stranglethorn Tiger|B|34|35|1434|32.1|19|east of Bal'lal Ruins
U|946|Elder Thunder Lizard|B|37|38|1443|61.7|73.7|northwest of Magram Village
U|947|Elder Crag Coyote|B|39|40|1418|30.7|62.3|Mirage Flats
U|948|Stranglethorn Tigress|B|37|38|1434|36.5|36.1|east of The Savage Coast
U|949|Swamp Jaguar|B|36|37|1435|40.1|41|The Shifting Mire
U|950|Highland Fleshstalker|B|36|37|1417|51.1|68.7|north of Boulderfist Hall
U|951|Plains Prowler|B|39|40|2548|70.6|37.2|Windstead
U|952|Firemane Scalebane|B|43|44|1445|52.1|83.5|Wyrmbog
U|953|Firemane Scout|B|41|42|1445|39|66.1|The Den of Flame
U|954|Longtooth Howler|B|43|44|1444|71.3|60.1|Woodpaw Hills
U|955|Longtooth Runner|B|40|41|1444|26.5|46.1|Sardor Isle
U|956|Silvermane Wolf|B|43|44|1425|35.7|52.6|southeast of Quel'Danil Lodge
U|957|Mangy Silvermane|B|41|42|1425|18.8|49.1|southeast of Aerie Peak
U|958|Crag Coyote|B|35|36|1418|49.8|41.5|northeast of Valley of Fangs
U|959|Scorpid Hunter|B|40|41|1446|48.3|29.9|southwest of Gadgetzan
U|960|Pterrordax|B|50|52|1449|57.5|90.5|east of The Slithering Scar
U|961|Ironfur Bear|B|41|42|1444|70.4|42.7|southeast of Grimtotem Compound
U|962|Razzashi Cobra|B|60|60e|1434|53.9|17.6|@Zul'Gurub
U|963|Wild Gryphon|B|40|40|1424|87.3|41.7|Durnholde Keep
U|964|Ravasaur Hunter|B|49|50|1449|65.8|49.1|The Marshlands
U|965|Ravasaur Runner|B|49|50|1449|60.6|78.1|west of The Marshlands
U|966|Ironfur Patriarch|B|48|49|1444|49.8|29.6|The Twin Colossals
U|967|Thunderhead Skystormer|B|50|52|1447|60.1|19.5|Legashi Encampment
U|968|Thunderhead Stagwing|B|48|50|1447|44.8|35.2|Ursolan
U|969|Glasshide Petrifier|B|48|49|1446|30|56.1|southwest of The Noxious Lair
U|970|Starving Snickerfang|B|45|46|1419|47|21.5|Dreadmaul Hold
U|971|Silvermane Stalker|B|47|48|1425|70.5|58|southwest of Shaol'watha
U|972|Bristleback Skullcrusher|B|42|42|2652|67|23.2|Bristleback Retreat
U|973|Redridge Scout|B|35|36|2548|30.7|61.4|Bristle Hills
U|974|Magram Necromancer|B|42|42|2652|35.6|25.2|Valley of Bones
U|975|Twilight Neophyte|B|37|37|2548|46.9|47.9|Sunnyglade
U|976|Witherbark Witch Doctor|B|33|34|1417|71.6|67.1|Witherbark Village
U|977|Crushridge Brute|B|35|36|1416|50.7|45.3|Crushridge Hold
U|978|Hatefury Shadowstalker|B|32|33|1443|76.5|23.9|Sargeron
U|979|Searing Lava Spider|B|45|47|1427|53.4|70.4|The Sea of Cinders
U|980|Crypt Slayer|B|58|59|1423|39.9|51.4|northwest of The Infectis Scar
U|981|Venom Mist Lurker|B|50|51|1422|34.1|64.5|southeast of The Bulwark
U|982|Timberweb Recluse|B|47|48|1447|30.4|48.3|Bear's Head
U|983|Deathstrike Tarantula|B|40|41|1435|59.3|63.6|southwest of Pool of Tears
U|984|Plague Lurker|B|54|55|1422|55|50.7|north of The Writhing Haunt
U|985|Sand Skitterer|B|55|56|1451|64.7|31.3|southwest of Staghelm Point
U|986|Rock Stalker|B|57|58|1451|34.3|77.5|southeast of Hive'Zora
U|987|Witherbark Broodguard|B|44|45|1425|32|71.4|Shadra'Alor
U|988|Crypt Walker|B|55|56|1423|13.2|33.4|Plaguewood
U|989|Sorrow Spinner|B|36|37|1435|37.5|32.1|The Shifting Mire
U|990|Greater Lava Spider|B|47|49|1427|26.4|75.4|east of Blackchar Cave
U|991|Dunemaul Warlock|B|47|48|1446|39.6|53.8|Dunemaul Compound
U|992|Timbermaw Warrior|B|47|48|1447|33|44.1|Bear's Head
U|993|Timbermaw Shaman|B|50|51|1447|45.3|26.2|Ursolan
U|994|Jadefire Satyr|B|49|50|1448|41.6|85.7|Jadefire Glen
U|995|Dark Iron Slaver|B|45|46|1427|44.5|31|east of Thorium Point
U|996|Northspring Slayer|B|49|50|1444|39.1|13.1|Ruins of Ravenwind
U|997|Dark Iron Taskmaster|B|47|48|1427|44.5|31|east of Thorium Point
U|998|Vilebranch Scalper|B|46|47|1425|71.9|48.5|north of Shaol'watha
U|999|Vilebranch Soothsayer|B|46|47|1425|47.6|66.5|The Altar of Zul
U|1000|Venture Co. Builder|B|20|21|1442|64.1|39.5|Cragpool Lake
U|1001|Tinkerer Sniggles|B|16|16|1413|52.8|10.4|
U|1002|Mechanized Sentry|B|28|29e|1426|24.3|39.8|@Gnomeregan
U|1003|Warsong Shredder|H|27|28|1440|85.3|62.2|Warsong Lumber Camp
U|1004|Mobile Alert System|B|25|25||||Gnomeregan
U|1005|Goblin Engineer|B|18|19e|1436|42.5|71.7|@The Deadmines
U|1006|XT:4|B|23|23|1442|64.1|46.4|Windshear Crag
U|1007|Scarlet Paladin|B|55|56e|1422|42.8|16.3|Hearthglen
U|1008|Venture Co. Mechanic|B|34|35|1434|42.6|18.6|Venture Co. Operations Center
U|1009|Venture Co. Tinkerer|B|40|41|1434|42|44.7|northeast of The Cape of Stranglethorn
U|1010|XT:9|B|23|23|1442|64.1|56.6|Windshear Crag
U|1011|Searing Hatchling|B|41|42|1445|42.2|78.3|Wyrmbog
U|1012|Searing Whelp|B|42|43|1445|42.2|78.3|Wyrmbog
U|1013|Scalding Whelp|B|41|43|1418|82.4|34.6|Lethlor Ravine
U|1014|Cinderscale Whelp|B|39|40|2548|29.7|70.9|Bristle Hills
U|1015|Red Whelp|B|23|24|1437|63.4|48.8|south of Dragonmaw Retreat
U|1016|Sprite Dragon|B|47|50|1444|43.5|22.5|The Twin Colossals
U|1017|Dreaming Whelp|B|35|36|1435|11.5|62.9|Itharius's Cave
U|1018|Scorched Guardian|B|43|45e|1418|81.9|51.8|Lethlor Ravine
U|1019|Eldreth Darter|B|58|59e|1444|60.3|31.4|@Dire Maul
U|1020|Adolescent Whelp|B|34|35|1435|14.3|61.3|Itharius's Cave
U|1021|Blink Dragon|B|26|27|1440|61.9|51.2|Raynewood Retreat
U|1022|Bloodfen Scytheclaw|B|37|38|1445|49.6|59.5|The Quagmire
U|1023|Jungle Stalker|B|40|41|1434|30.9|42.6|Gurubashi Arena
U|1024|Sarltooth|B|29|29|1437|33.2|51.5|Whelgar's Excavation Site
U|1025|Jessara Cordell|A|30|30|1453|53|74.1|The Canals
U|1026|Terry Palin|A|11|11|1429|82.9|63.4|Eastvale Logging Camp
U|1027|Nata Dawnstrider|H|30|30|1456|45.1|39|
U|1028|Kithas|H|35|35|1454|53.7|37.9|The Drag
U|1029|Vaean|A|30|30|1457|58.6|14.7|Craftsmen's Terrace
U|1030|Thaddeus Webb|H|30|30|1458|62|60.7|The Apothecarium
U|1031|Tilli Thistlefuzz|A|30|30|1455|61.5|44.1|The Great Forge
U|1032|Vance Undergloom|H|31|31|1420|61.7|51.7|Brill
U|1033|Lilly|H|19|19|1421|43.1|50.9|northwest of Olsen's Farthing
U|1034|Leo Sarn|H|18|18|1421|54|82.2|north of The Greymane Wall
U|1035|Kania|B|54|54|1451|52|39.7|Cenarion Hold
U|1036|Eaysaa Brightgust|B|10|10|2521|59.2|76.4|Valanaar
U|1037|Homer Stonefield|A|5|5|1429|33.7|82.9|The Stonefield Farm
U|1038|Lamar Veisilli|A|25|25|1433|16|46.3|Lakeshire
U|1039|Nan Mistrunner|H|30|30|1456|47.4|42.1|
U|1040|Shan'ti|H|35|35|1454|37.6|52.4|
U|1041|Dwane Wertle|A|28|28|1445|68.2|47.3|Theramore Isle
U|1042|Bimble Longberry|A|30|30|1455|32.4|21.2|The Mystic Ward
U|1043|Applebough|A|35|35|1416|14.3|66|Dalaran
U|1044|Penny Pinderton|A|35|35|2548|62.1|81.2|Farholde Keep
U|1045|Kobold Vermin|B|1|2|1429|49|36.3|Northshire Valley
U|1046|Tirisfal Farmer|B|6|7|1420|36.5|51.6|Solliden Farmstead
U|1047|Bristleback Quilboar|B|3|4|1412|60.1|78.1|Brambleblade Ravine
U|1048|Razormane Battleguard|B|9|10|1411|43.1|38.9|Razormane Grounds
U|1049|Bristleback Shaman|B|3|4|1412|60.1|76|Brambleblade Ravine
U|1050|Gnarlpine Augur|B|8|9|1438|45.5|58.9|Ban'ethil Hollow
U|1051|Delmanis the Hated|B|17|17|1439|56.8|27.5|Tower of Althalaxx
U|1052|Thunderhead Hippogryph|B|46|48|1447|18.1|53.7|northwest of Haldarr Encampment
U|1053|Frayfeather Hippogryph|B|43|44|1444|55.7|62.8|High Wilderness
U|1054|Witherbark Hideskinner|B|42|43|1425|30.6|57.7|Hiri'watha
U|1055|Trained Razorbeak|A|40|42|1425|16.2|50.8|south of Aerie Peak
U|1056|Vernon Hale|A|10|10|1433|22.3|48|Lake Everstill
U|1057|Khara Deepwater|A|15|15|1432|40.3|39.4|The Loch
U|1058|Wigcik|B|43|43|1434|28|77|Booty Bay
U|1059|Stuart Fleming|A|25|25|1437|8.1|58.4|Menethil Harbor
U|1060|Kilxx|B|24|24|1413|62.8|38.2|Ratchet
U|1061|Hal McAllister|A|40|40|1424|50.8|62.7|Southshore
U|1062|Laird|A|14|14|1439|36.8|44.4|Auberdine
U|1063|Talaelar|A|30|30|1457|47.2|56.9|
U|1064|Heldan Galesong|A|25|25|1439|37|56.4|Twilight Shore
U|1065|Wik'Tar|H|30|30|1440|11.8|34.1|Zoram'gar Outpost
U|1066|Gritta Chumwater|B|44|44|2548|78.4|55|Powderfuse Port
U|1067|Naga Explorer|B|43|44|1434|27|62.5|The Cape of Stranglethorn
U|1068|Spitelash Warrior|B|46|47|1447|33.9|59.5|Ruins of Eldarath
U|1069|Spitelash Myrmidon|B|50|51|1447|46.1|55|Southridge Beach
U|1070|Hatecrest Siren|B|42|43|1444|27.7|53.7|Ruins of Solarsal
U|1071|Mudrock Snapjaw|B|41|42|1445|60.7|54.2|Dustwallow Bay
U|1072|Zanzil Naga|B|44|44|1434|39.5|58.3|Ruins of Aboraz
U|1073|Marsh Inkspewer|B|42|43|1435|83.5|90.9|Misty Reed Strand
U|1074|Mudrock Borer|B|42|43|1445|60.1|63.9|Tidefury Cove
U|1075|Kor'jus|H|30|30|1454|49.1|54|Valley of Strength
U|1076|Jason Lemieux|H|40|40|1424|60.2|21.1|Tarren Mill
U|1077|Hamlin Atkins|H|10|10|1420|58.9|51.6|Brill
U|1078|Gwyn Farrow|H|16|16|1421|44.1|39.8|The Sepulcher
U|1079|Augustus the Touched|B|55|55|1423|11.4|26.5|Terrordale
U|1080|Deviate Lasher|B|19|20|1413|46|36.5|@Wailing Caverns
U|1081|Rot Hide Plague Weaver|B|17|18|1421|66.8|26.4|Fenris Isle
U|1082|Wailing Highborne|B|12|13|1439|43.3|60.9|Ameth'Aran
U|1083|Cursed Highborne|B|10|11|1439|42.2|57.8|Ameth'Aran
U|1084|Deviate Shambler|B|19|20e|1413|46|36.5|@Wailing Caverns
U|1085|Shadowforge Commander|B|40|40r|1418|40.9|29.1|Angor Fortress
U|1086|Saltscale Hunter|B|35|36e|1434|24.2|23.8|The Vile Reef
U|1087|Dig Rat|B|1|1|1413|49.3|84.2|Bael Modan
U|1088|Lost Barrens Kodo|B|14|15|1413|41.5|21.5|southeast of The Dry Hills
U|1089|Kodo Calf|B|7|8|1412|57.5|31.2|Red Rocks
U|1090|Kodo Matriarch|B|11|12|1412|47.9|38.8|The Golden Plains
U|1091|Barrens Kodo|B|19|20|1413|47.3|66.3|Southern Barrens
U|1092|Roving Tallstrider|B|37|37|2548|67.8|52.8|northwest of Eastwind Shore
U|1093|Bloodfury Storm Witch|B|26|27|1442|28.3|70.2|The Charred Vale
U|1094|Wormwing Harpy|B|57|58|2482|49.8|57.7|Shrine of Aviana
U|1095|Venture Co. Lookout|B|23|23|1413|54.8|5.8|northwest of The Sludge Fen
U|1096|Webwood Venomfang|B|7|8|1438|60.2|75|southeast of Lake Al'Ameth
U|1097|Webwood Lurker|B|5|6|1438|60.2|59.5|east of Dolanaar
U|1098|Moss Stalker|B|12|13|1421|35.7|14.9|The Skittering Dark
U|1099|Ridgeshade Creeper|B|5|5|1411|51.8|60.9|east of Valley of Trials
U|1100|Forest Spider|B|5|6|1429|38.8|73.3|southwest of Goldshire
U|1101|Ridgeshade Lurker|B|5|5|1411|51.4|62.7|east of Valley of Trials
U|1102|Mine Spider|B|8|9|1429|61.1|47.3|Northshire Valley
U|1103|Armored Scorpid|B|7|8|1411|56.1|22.8|east of Drygulch Ravine
U|1104|Clattering Scorpid|B|5|6|1411|58.5|44.6|west of Scuttle Coast
U|1105|Coastal Frenzy|B|14|16|1439|33|63.9|Twilight Shore
U|1106|Lake Frenzy|B|15|16|1416|28.3|34.6|Lordamere Lake
U|1107|Lake Frenzy|B|15|16|1458|51.5|88.5|Royal Quarter
U|1108|Galestrider|B|5|5|2521|40.7|41.7|Shen'dar Highlands
U|1109|Foreststrider|B|14|16|1439|48.8|29.1|west of Cliffspring River
U|1110|Greater Plainstrider|B|11|12|1413|48.8|23.6|south of Dreadmist Peak
U|1111|Stormsnout|B|18|19|1413|48.7|56.7|Southern Barrens
U|1112|Hyjal Stag|B|56|56|2482|74.8|76.1|southeast of Tainted Foothills
U|1113|Mosshoof Runner|B|45|47|1447|21.8|55.2|Haldarr Encampment
U|1114|Predatory Hyjal Stag|B|57|58|2482|33.6|43.8|Cradle of Tranquility
U|1115|Mosshoof Courser|B|52|53|1447|50.2|26.4|Ursolan
U|1116|Antlered Courser|B|22|23|1442|44.9|22.6|southeast of Stonetalon Peak
U|1117|Great Courser|B|24|25|1442|40|12.2|Stonetalon Peak
U|1118|Southsea Cannoneer|B|13|14|1413|64.2|46.8|The Merchant Coast
U|1119|Warsong Runner|H|29|29|1440|12.2|34.2|Zoram'gar Outpost
U|1120|Deep Sea Threshadon|B|23|25|1439|59.1|4.4|Mist's Edge
U|1121|Warsong Scout|H|28|28|1440|71|68.4|Splintertree Post
U|1122|Young Threshadon|B|19|20|1432|58.9|46.9|The Loch
U|1123|Darkshore Thresher|B|12|14|1439|33.6|35.7|Mist's Edge
U|1124|Oasis Snapjaw|B|15|16|1413|46.6|39.8|Lushwater Oasis
U|1125|Murloc Tidehunter|B|18|19|1436|26.8|72.1|Longshore
U|1126|Slimeshell Makrura|B|18|19|1413|64.8|37|The Merchant Coast
U|1127|Vile Fin Tidecaller|B|17|18|1421|79.3|30.3|The Dawning Isles
U|1128|Torn Fin Tidehunter|B|31|32|1424|42.7|70.7|Western Strand
U|1129|Blackfathom Myrmidon|B|22|23e|1440|14.5|14.2|@Blackfathom Deeps
U|1130|Isha Awak|B|27|27|1413|63.5|53.9|Northwatch Hold
U|1131|Blackfathom Oracle|B|21|22e|1439|31.8|92.4|Twilight Shore
U|1132|Murk Thresher|B|41|43|1445|59.2|63.2|Tidefury Cove
U|1133|Elder Murk Thresher|B|43|45|1445|70.8|62.3|southeast of Theramore Isle
U|1134|Great Wavethrasher|B|53|54|1447|63.4|97.6|The Ruined Reaches
U|1135|Monstrous Crawler|B|43|44|1435|93.4|35.7|Misty Reed Strand
U|1136|Southern Sand Crawler|B|40|41|1434|29.9|87.3|Wild Shore
U|1137|Silt Crawler|B|40|41|1435|81.8|9.6|Misty Reed Strand
U|1138|Hatecrest Serpent Guard|B|44|45|1444|27.4|69.1|Isle of Dread
U|1139|Coast Crawl Deepseer|B|43|44|1444|35.9|53|Sardor Isle
U|1140|Tink Sprocketwhistle|A|24|24|1426|24.3|39.8|@Gnomeregan
U|1141|Cranky Benj|B|32|32r|1416|37.3|19.8|Dandred's Fold
U|1142|Tonga Runetotem|H|22|22|1413|52.3|31.9|The Crossroads
U|1143|Murloc Nightcrawler|B|21|22|1433|81.2|59.6|Stonewatch Falls
U|1144|Kanati Greycloud|H|30|30|1441|21.3|32.1|Whitereach Post
U|1145|Torn Fin Oracle|B|30|31|1424|45.1|67.3|Western Strand
U|1146|Snapping Crustacean|B|23|24e|1440|14.5|14.2|@Blackfathom Deeps
U|1147|Tor'gan|H|40|40|1417|74.7|36.3|Hammerfall
U|1148|Zaruk|H|60|60|1417|74.5|35.6|Hammerfall
U|1149|Pesterhide Snarler|B|28|29|1441|65.3|51.3|west of The Shimmering Flats
U|1150|Legion Hound|B|29|30|1440|78.9|80|Demon Fall Ridge
U|1151|Elder Razormaw|B|29|29|1437|69.3|29.8|north of Raptor Ridge
U|1152|Hecklefang Snarler|B|18|19|1413|43.9|45.9|Agama'gor
U|1153|Venomweb Spitter|B|37|38|2548|38.7|59.8|Turner's Logging Camp
U|1154|Bloodfen Lashtail|B|40|41|1445|32.6|65.4|Bloodfen Burrow
U|1155|Gritjaw Basilisk|B|31|32|1443|77.4|35.5|south of Sargeron
U|1156|Wildplains Huntress|B|38|38|2548|59.4|53.6|south of Rog'mar
U|1157|Greymist Tidehunter|B|19|20|1439|31.2|85.8|Twilight Shore
U|1158|Murloc Warrior|B|15|16|1436|28.3|29.4|Longshore
U|1159|Mirefin Coastrunner|B|36|37|1445|57.6|15.7|Dreadmurk Shore
U|1160|Murkgill Forager|B|35|36|1434|34.6|23.4|Kal'ai Ruins
U|1161|Murkgill Hunter|B|35|36|1434|34.6|23.4|Kal'ai Ruins
U|1162|Greymist Seer|B|13|14|1439|39.3|27.8|Mist's Edge
U|1163|Stormscale Myrmidon|B|18|19|1439|58.2|22.6|Ruins of Mathystra
U|1164|Vile Fin Shredder|B|12|13|1421|65.1|11.6|The Shining Strand
U|1165|Murloc Minor Tidecaller|B|17|18|1433|48.7|69.4|Lakeridge Highway
U|1166|Vile Fin Puddlejumper|B|7|8|1420|58.6|28.1|The North Coast
U|1167|Vile Fin Minor Oracle|B|8|9|1420|60.1|28.4|The North Coast
U|1168|Makrura Clacker|B|6|7|1411|65.2|51.5|Scuttle Coast
U|1169|Sharptooth Frenzy|B|31|32|1434|41.3|17.5|Lake Nazferiti
U|1170|Wrathtail Myrmidon|B|20|21|1440|7.3|14.4|The Zoram Strand
U|1171|Wrathtail Wave Rider|B|18|19|1440|14.1|20.9|The Zoram Strand
U|1172|Loch Frenzy|B|12|13|1432|51.4|17.8|The Loch
U|1173|Sand Shark|B|12|13e|1411|72.2|90.6|Echo Isles
U|1174|Deviate Lurker|B|16|17e|1413|48.3|33.5|south of Shrine of the Fallen Warrior
U|1175|Jumbo Crawfish|B|38|38|2548|53.8|81.3|south of Wheeler's Grange
U|1176|Drysnap Pincer|B|34|35|1443|31.5|33.5|Sar'theris Strand
U|1177|Daggerspine Sorceress|B|39|40|1417|22.5|84.4|The Drowned Reef
U|1178|Sparkleshell Borer|B|32|33|1441|84.2|84.5|Mirage Raceway
U|1179|Basking Shark|B|41|42e||||an instance
U|1180|Deviate Creeper|B|15|16e|1413|46.2|34.3|north of Lushwater Oasis
U|1181|Deviate Python|B|18|19|1413|46|36.5|@Wailing Caverns
U|1182|Deviate Slayer|B|16|17e|1413|47.9|32.6|south of Shrine of the Fallen Warrior
U|1183|Lindea Rabonne|A|29|29|1424|50|62.7|Southshore
U|1184|Old Man Heming|B|43|43|1434|27.4|77.1|Booty Bay
U|1185|Sewa Mistrunner|H|40|40|1456|55.8|47.3|
U|1186|Shankys|H|30|30|1454|69.9|29.9|Valley of Honor
U|1187|Martine Tramblay|H|15|15|1420|65.8|59.7|northeast of Ruins of Lordaeron
U|1188|Zizzek|B|22|22|1413|62|39.1|Ratchet
U|1189|Voloren|A|30|30|1457|46.9|56.6|
U|1190|Lizbeth Cromwell|H|30|30|1458|81|31.1|Magic Quarter
U|1191|Tansy Puddlefizz|A|30|30|1455|47.8|6.6|The Forlorn Cavern
U|1192|Catherine Leland|A|30|30|1453|55.1|69.7|
U|1193|Harn Longcast|H|9|9|1412|46.7|59.2|Bloodhoof Village
U|1194|Zansoa|H|14|14|1411|56.1|73.4|Sen'jin Village
U|1195|Savanne|A|49|49|1444|31.1|46.1|Feathermoon Stronghold
U|1196|Gretta Ganter|A|10|10|1426|31.5|44.7|Iceflow Lake
U|1197|Nessa Shadowsong|A|25|25|1438|56.3|92.4|Rut'theran Village
U|1198|Mai'Lahii|H|30|30|1443|22.7|72.1|Shadowprey Village
U|1199|Katoom the Angler|H|42|42|1425|80.4|81.4|Revantusk Village
U|1200|Baelann Swiftcurrent|B|10|10|2521|63.3|75.7|Valanaar
U|1201|Freezing Ghoul|B|55|56|1422|53.3|66.2|The Writhing Haunt
U|1202|Zanzil Zombie|B|43|44|1434|39.5|58.3|Ruins of Aboraz
U|1203|Blighted Zombie|B|52|53|1422|46.5|52.4|Dalson's Tears
U|1204|Brain Eater|B|28|29|1431|22.5|28.2|The Darkened Bank
U|1205|Forgotten Soldier|B|57|57|2482|23.2|50.2|Mourning's Rest
U|1206|Cannibal Ghoul|B|54|55|1423|17.5|31.8|Plaguewood
U|1207|Zanzil Hunter|B|43|44|1434|39.5|58.3|Ruins of Aboraz
U|1208|Diseased Flayer|B|58|59|1423|76.5|50.8|west of New Avalon
U|1209|Fleshflay Ravener|B|57|57|2482|23.2|53|Mourning's Rest
U|1210|Boneflayer Ghoul|B|38|39e|1413|49|93.9|@Razorfen Downs
U|1211|Anguished Dead|B|31|33e|1420|82.6|33.8|@Scarlet Monastery
U|1212|Mountain Buzzard|B|15|16|1432|77|74|The Farstrider Lodge
U|1213|Strigid Screecher|B|7|8|1438|39.7|53.7|west of Ban'ethil Hollow
U|1214|Strigid Owl|B|5|6|1438|53.7|59.4|west of Dolanaar
U|1215|Raging Moonkin|B|12|14|1439|46|47.5|south of Bashal'Aran
U|1216|Swoop|B|7|9|1412|49.8|44.4|The Golden Plains
U|1217|Taloned Swoop|B|8|10|1412|55.5|32.4|Red Rocks
U|1218|Hippogryph Protector|B|6|6|2521|36.1|54.4|Shen'dar Highlands
U|1219|Desert Rumbler|B|56|58|1451|21.8|15.8|The Crystal Vale
U|1220|Rock Elemental|B|39|40|1418|43|82.1|south of Mirage Flats
U|1221|Lesser Rock Elemental|B|37|39|1418|20.1|43.2|The Dustbowl
U|1222|Greater Obsidian Elemental|B|55|57|1428|44.1|43.6|southeast of Blackrock Stronghold
U|1223|Obsidian Elemental|B|51|53|1428|79.2|37.4|Dreadmaul Rock
U|1224|Land Rager|B|45|47|1446|44.5|58.7|Eastmoon Ruins
U|1225|Ground Pounder|B|41|43|1446|51|32.3|south of Gadgetzan
U|1226|Molten Giant|B|62|62e|1427|34.8|85.3|@Molten Core
U|1227|Lava Surger|B|61|62e|1427|34.8|85.3|@Molten Core
U|1228|Entropic Beast|B|51|52|1448|41.8|40.1|Shatter Scar Vale
U|1229|Scorching Elemental|B|53|54|1449|50.9|47.1|Fire Plume Ridge
U|1230|Burning Exile|B|38|39|1417|25.8|30.7|Circle of West Binding
U|1231|Living Blaze|B|54|55|1449|50.9|47.1|Fire Plume Ridge
U|1232|Magma Elemental|B|46|48|1427|52.2|50.4|The Cauldron
U|1233|Entropic Horror|B|53|54|1448|40.3|41.2|Shatter Scar Vale
U|1234|Blazing Elemental|B|45|47|1427|57.6|45|The Cauldron
U|1235|Flamekin Rager|B|54|56|1428|36.8|60.7|southeast of Blackrock Mountain
U|1236|Burning Destroyer|B|26|27|1442|31.1|73.8|The Charred Vale
U|1237|Rogue Flame Spirit|B|23|24|1442|36.5|51.4|north of The Charred Vale
U|1238|Flamekin Sprite|B|51|53|1428|78.5|50.4|Dreadmaul Rock
U|1239|Dust Stormer|B|55|57|1451|20.5|23.1|southwest of The Crystal Vale
U|1240|Thundering Exile|B|38|39|1417|51.9|50.4|Circle of Outer Binding
U|1241|Gusting Vortex|B|43|45|1446|36.1|64.1|southwest of Dunemaul Compound
U|1242|Cyclone Warrior|B|57|59|1451|32.1|83.2|northeast of The Scarab Wall
U|1243|Cresting Exile|B|38|39|1417|66.5|30|Circle of East Binding
U|1244|Lesser Water Elemental|B|36|37|1434|21|23.2|The Savage Coast
U|1245|Sea Elemental|B|48|49|1444|36.3|34.6|The Forgotten Coast
U|1246|Sea Spray|B|47|48|1444|46.8|55.3|The Forgotten Coast
U|1247|Plague Ravager|B|55|56|1423|60.2|79.3|south of Scarlet Base Camp
U|1248|Toxic Horror|B|53|54|1448|48.8|24.6|Irontree Woods
U|1249|Blighted Surge|B|54|55|1423|62.9|80.6|south of Scarlet Base Camp
U|1250|Muck Splash|B|47|49|1427|16|36.8|west of Firewatch Ridge
U|1251|Boiling Elemental|B|27|28|1441|36.7|36.9|Darkcloud Pinnacle
U|1252|Scalding Elemental|B|28|29|1441|35.2|34.8|Darkcloud Pinnacle
U|1253|Befouled Water Elemental|B|23|25|1440|50.7|71.6|Mystral Lake
U|1254|Slitherblade Myrmidon|B|34|35|1443|32.2|6.6|Sar'theris Strand
U|1255|Slitherblade Sea Witch|B|35|36|1443|29.2|11.2|Ranazjar Isle
U|1256|Daggerspine Siren|B|31|32|1424|57.2|68.3|Eastern Strand
U|1257|Daggerspine Shorestalker|B|28|29|1424|65.9|83.6|Eastern Strand
U|1258|Greater Rock Elemental|B|42|44|1418|4.1|80.1|Camp Cagg
U|1259|Desert Rager|B|58|59|1451|24.2|90|The Scarab Wall
U|1260|Lava Elemental|B|61|62e|1427|34.8|85.3|@Molten Core
U|1261|Theradrim Guardian|B|47|48e|1443|29.1|62.5|@Maraudon
U|1262|Enraged Rock Elemental|B|42|43|1418|53.7|84.1|southeast of Agmond's End
U|1263|Stone Guardian|B|60|61e|1449|52.9|37.5|Lakkari Tar Pits
U|1264|Inferno Elemental|B|47|49|1427|39.8|58.3|The Cauldron
U|1265|Fireguard Destroyer|B|54|56e|1427|34.8|85.3|@Blackrock Depths
U|1266|Blighted Horror|B|56|57|1423|50.7|49.7|north of Corin's Crossing
U|1267|Venture Co. Shredder|B|37|37|1434|44|22.8|Venture Co. Base Camp
U|1268|Peacekeeper Security Suit|B|30|31e|1426|24.3|39.8|@Gnomeregan
U|1269|Shadowmaw Panther|B|37|38|1434|36.5|36.1|east of The Savage Coast
U|1270|Shadow Panther|B|39|40|1435|70.6|11|southwest of Misty Reed Strand
U|1271|Elder Shadowmaw Panther|B|42|43|1434|36.1|56.8|The Cape of Stranglethorn
U|1272|Shadowhide Darkweaver|B|25|26|1433|80|49.8|Galardell Valley
U|1273|Doomguard Commander|B|61|61e|1419|44.3|75.3|The Tainted Scar
U|1274|Ancient Core Hound|B|62|62e|1427|34.8|85.3|@Molten Core
U|1275|Jademir Tree Warder|B|60|60e|1444|51.3|16|Oneiros
U|1276|Cobalt Broodling|B|55|56|1452|59|50.6|Mazthoril
U|1277|Cobalt Whelp|B|54|55|1452|60.2|50.1|Mazthoril
U|1278|Scalebane Captain|B|43|44|1435|77.1|65.3|Pool of Tears
U|1279|Dreadlord|B|62|62e|1419|37.2|71.1|The Tainted Scar
U|1280|Verdantine Oracle|B|61|61e|1425|66.4|28.1|Seradane
U|1281|Scalebane Royal Guard|B|61|62e|1437|84.4|69.1|Dragonmaw Gates
U|1282|Manahound|B|60|60e|1419|42.3|62.8|The Tainted Scar
U|1283|Plagued Deathhound|B|61|61e|1423|34.2|19.4|@Naxxramas
U|1284|Jademir Boughguard|B|62|62e|1444|51.3|16|Oneiros
U|1285|Verdantine Boughguard|B|62|62e|1425|66.4|28.1|Seradane
U|1286|Scalding Broodling|B|53|54|1428|59.2|32.3|Ruins of Thaurissan
U|1287|Subterranean Diemetradon|B|46|48e|1443|29.1|62.5|@Maraudon
U|1288|Plagued Hatchling|B|57|59|1422|69.7|73.2|@Scholomance
U|1289|War Reaver|B|53|55|1428|65.9|36.5|Ruins of Thaurissan
U|1290|Heavy War Golem|B|47|49|1427|35.1|45.2|north of The Cauldron
U|1291|Lesser Infernal|B|36|37|1443|54.2|80.9|Mannoroc Coven
U|1292|Demon Portal Guardian|B|38|38|1443|53|80|Mannoroc Coven
U|1293|Tempered War Golem|B|45|47|1427|62.2|59.6|Grimesilt Dig Site
U|1294|Zapped Land Walker|B|48|49|1444|38|23.6|The Twin Colossals
U|1295|Cliff Walker|B|52|53e|1447|46.2|79.9|east of Lake Mennar
U|1296|Hungering Wraith|B|56|58|1422|63.7|58.5|Gahrron's Withering
U|1297|Searing Ghoul|B|55|56|1422|43.5|71.6|Ruins of Andorhal
U|1298|Scourge Champion|B|59|60|1423|77|52.3|New Avalon
U|1299|Suffering Highborne|B|54|55|1452|53.1|41.2|Lake Kel'Theril
U|1300|Highborne Lichling|B|46|47|1447|17.2|68.7|northeast of Shadowsong Shrine
U|1301|Anguished Highborne|B|55|56|1452|53.1|41.2|Lake Kel'Theril
U|1302|Highborne Apparition|B|45|46|1447|17.2|68.7|northeast of Shadowsong Shrine
U|1303|Skeletal Highborne|B|57|58|1444|60.3|31.4|@Dire Maul
U|1304|Frostsaber Cub|B|55|56|1452|49.6|8.8|Frostsaber Rock
U|1305|Hyjal Bear|B|55|55|2482|79.3|69.6|east of Tainted Foothills
U|1306|Thunderhead Consort|B|52|54|1447|73.6|30.4|Bitter Reaches
U|1307|Shardtooth Bear|B|53|54|1452|48.1|45.7|west of The Ruins of Kel'Theril
U|1308|Putrid Gargoyle|B|54|56|1423|22.7|18.9|Plaguewood
U|1309|Monstrous Plaguebat|B|56|58|1423|20.6|38|Plaguewood
U|1310|Mountain Squallclimber|B|58|58|2482|69.2|23.2|Summit of Eternity
U|1311|Angerclaw Grizzly|B|51|52|1448|55.6|23.4|Irontree Woods
U|1312|Diseased Grizzly|B|55|56|1422|59|51.6|north of Gahrron's Withering
U|1313|Venomhide Ravasaur|B|50|51|1449|65.8|49.1|The Marshlands
U|1314|Cliff Thunderer|B|53|54e|1447|54.1|81.1|north of The Ruined Reaches
U|1315|Zapped Cliff Giant|B|49|50|1444|38.8|21.9|The Twin Colossals
U|1316|Cliff Breaker|B|54|55e|1447|74.4|18.5|Bitter Reaches
U|1317|Skullsplitter Axe Thrower|B|39|40|1434|42.8|35.1|Ziata'jai Ruins
U|1318|Skullsplitter Mystic|B|39|40|1434|42.8|35.1|Ziata'jai Ruins
U|1319|Sandfury Hideskinner|B|42|43e|1446|37.2|25.5|Sandsorrow Watch
U|1320|Sandfury Firecaller|B|43|44e|1446|37.2|25.5|Sandsorrow Watch
U|1321|Zanzil Witch Doctor|B|44|44|1434|39.5|58.3|Ruins of Aboraz
U|1322|Vilebranch Blood Drinker|B|49|50e|1425|65.2|82.1|Jintha'Alor
U|1323|Vilebranch Aman'zasi Guard|B|50|51e|1425|57.6|80.7|Jintha'Alor
U|1324|Atal'ai Witch Doctor|B|49|50e|1435|69.9|53.5|@Sunken Temple
U|1325|Mummified Atal'ai|B|46|47e|1435|78.6|41.5|Pool of Tears
U|1326|Vilebranch Aman'zasi Guard|B|50|51e|1417|79.9|24.1|southwest of Jintha'Alor
U|1327|Ana'thek the Cruel|B|45|45|1434|44.3|45|Ruins of Zul'Mamwe
U|1328|Skullsplitter Scout|B|41|42|1434|45.6|42.2|Ruins of Zul'Mamwe
U|1329|Scorpid Dunestalker|B|46|47|1446|43.5|58.7|Dunemaul Compound
U|1330|Scorpok Stinger|B|50|51|1419|47|21.5|Dreadmaul Hold
U|1331|Scorpid Tail Lasher|B|43|44|1446|47.3|40|Abyssal Sands
U|1332|Venomtip Scorpid|B|52|53|1428|89.1|31.3|Terror Wing Path
U|1333|Deathlash Scorpid|B|54|55|1428|54.2|67|south of The Pillar of Ash
U|1334|Deadly Cleft Scorpid|B|42|43|1418|44.6|12.1|@Uldaman
U|1335|Jademir Oracle|B|61|61e|1444|51.3|16|Oneiros
U|1336|Black Broodling|B|51|52|1428|86.9|30.5|Terror Wing Path
U|1337|Draconic Mageweaver|B|51|52e|1447|42.2|76.4|Lake Mennar
U|1338|Nightmare Wyrmkin|B|50|51e|1435|69.9|53.5|@Sunken Temple
U|1339|Sawfin Frenzy|B|38|40|1435|73.9|56.3|Pool of Tears
U|1340|Stonelash Pincer|B|56|56|1451|35.9|57.9|east of Hive'Zora
U|1341|Rabid Longtooth|B|47|48|1444|44.1|12.9|The Twin Colossals
U|1342|Stonelash Flayer|B|57|58|1451|34.3|77.5|southeast of Hive'Zora
U|1343|Scarab|B|44|46|1446|38.7|20.1|@Zul'Farrak
U|1344|Deep Borer|B|46|48|1443|29.1|62.5|@Maraudon
U|1345|Rustleaf Fox|B|56|56|2482|34.3|46.8|Cradle of Tranquility
U|1346|Frenzied Pterrordax|B|52|54|1449|21.4|40.2|north of Golakka Hot Springs
U|1347|Stonelash Scorpid|B|54|55|1451|64.7|31.3|southwest of Staghelm Point
U|1348|Frenzied Plaguehound|B|57|58|1423|50.9|38.2|east of Blackwood Lake
U|1349|Ice Thistle Matriarch|B|56|57|1452|70.8|38.8|east of Winterfall Village
U|1350|Ice Thistle Patriarch|B|57|58|1452|70.8|38.8|east of Winterfall Village
U|1351|Dredge Striker|B|55|56|1451|56.7|22.3|east of Hive'Ashi
U|1352|Dredge Crusher|B|57|58|1451|38.7|54.2|south of Twilight Base Camp
U|1353|Angerclaw Mauler|B|49|50|1448|43.7|65.2|east of Ruins of Constellas
U|1354|Angerclaw Bear|B|47|48|1448|45.7|73.5|east of Ruins of Constellas
U|1355|Elder Diemetradon|B|54|55|1449|41.9|70.6|Terror Run
U|1356|Gordok Hyena|B|52|54|1444|61.1|30.5|southwest of The Maul
U|1357|Rabid Shardtooth|B|59|60|1452|57.6|70.8|Frostwhisper Gorge
U|1358|Frostsaber Stalker|B|59|60|1452|55.7|15.2|Frostsaber Rock
U|1359|Carrion Swarmer|B|57|58|1444|62.6|24.9|@Dire Maul
U|1360|Felpaw Wolf|B|47|48|1448|53.8|84.1|Morlos'Aran
U|1361|Felpaw Scavenger|B|49|50|1448|44.9|69.4|east of Ruins of Constellas
U|1362|Shadetooth|B|0|0|1437|47.8|56.2|@Excavation Site: Wetlands
U|1363|Diseased Wolf|B|53|54|1422|45.8|46|Dalson's Tears
U|1364|Silvermane Howler|B|45|46|1425|47.8|59|north of The Altar of Zul
U|1365|Blackrock Worg|B|54|55|1428|49.2|58.5|southwest of The Pillar of Ash
U|1366|Rabid Crag Coyote|B|42|43|1418|70.3|33.7|Dustwind Gulch
U|1367|Ember Worg|B|51|52|1428|89.9|51.7|Terror Wing Path
U|1368|Bloodhound|B|49|50|1427|34.8|85.3|@Blackrock Depths
U|1369|Bloodaxe Worg|B|56|57|1427|34.8|85.3|@Blackrock Spire
U|1370|Dillord Copperpinch|B|30|30|1416|62.1|58.7|northeast of Sofera's Naze
U|1371|Skeletal Sorcerer|B|51|52|1422|37.4|56.3|Felstone Field
U|1372|Rogue Ice Thistle|B|53|55|1452|47.5|43.9|east of Timbermaw Post
U|1373|Legashi Rogue|B|51|53|1447|66.6|17.6|Legashi Stronghold
U|1374|Jadefire Betrayer|B|52|53|1448|42.4|17.1|Jadefire Run
U|1375|Cursed Mage|B|54|55|1423|17.9|32.6|Plaguewood
U|1376|Blackthorne Adept|B|60|60|2482|80|34.2|Summit of Eternity
U|1377|Moontouched Owlbeast|B|57|58|1452|65.7|20.8|southeast of The Hidden Grove
U|1378|Mossflayer Shadowhunter|B|58|59|1423|72.8|14.9|east of Northdale
U|1379|Wailing Spectre|B|58|60|1430|52.9|78.1|Karazhan
U|1380|Elder Torntusk|H|48|48|1425|59.7|77.8|Jintha'Alor
U|1381|Mire Lord|B|42|42|1435|5.5|31.4|Misty Valley
U|1382|Mistwing Rogue|B|49|50|1447|36.6|83.3|Lake Mennar
U|1383|Petrified Treant|B|57|59e|1444|60.3|31.4|@Dire Maul
U|1384|Apothecary Quinard|H|55|55|1451|50.7|69.7|west of Hive'Regal
U|1385|General Kirika|H|60|60|1451|50.8|69.5|west of Hive'Regal
U|1386|Watcher Biggs|A|33|33|1435|26.7|59.8|southeast of Splinterspear Junction
U|1387|Cavern Shambler|B|46|47e|1443|29.1|62.5|@Maraudon
U|1388|Decaying Horror|B|56|57|1422|61.6|36.2|west of The Weeping Cave
U|1389|Vi'el|B|60|60|1452|58.9|78.4|Darkwhisper Gorge
U|1390|Wavethrasher|B|52|53|1447|91.5|37.3|Tower of Eldara
U|1391|Strashaz Hydra|B|59|61e|1445|70.6|20.5|Alcaz Island
U|1392|Tortured Druid|B|55|56|1451|62.7|50.9|Southwind Village
U|1393|Southsea Freebooter|B|44|45|1446|72.9|46.5|Lost Rigger Cove
U|1394|Vilebranch Soul Eater|B|49|50e|1425|60|71.5|Jintha'Alor
U|1395|Stomper Kreeg|B|59|59e|1444|62.6|24.9|@Dire Maul
U|1396|Bloodsail Deckhand|B|43|44|1434|29.5|89.4|Wild Shore
U|1397|Hazzali Swarmer|B|49|50|1446|56.4|64.7|The Gaping Chasm
U|1398|Hazzali Worker|B|47|48|1446|56.9|69.9|The Gaping Chasm
U|1399|Dustbelcher Ogre Mage|B|43|44|1418|7.7|89.5|Dustbelch Grotto
U|1400|Carrion Lurker|B|52|53|1422|46.5|42.5|north of Dalson's Tears
U|1401|Crypt Horror|B|57|58|1423|10|35.3|Plaguewood
U|1402|Glassweb Spider|B|43|45|1427|65.6|48.2|southeast of The Cauldron
U|1403|Giant Darkfang Spider|B|40|41|1445|52.7|61.6|Beezil's Wreck
U|1404|Darkfang Venomspitter|B|37|38|1445|38.2|55.7|The Quagmire
U|1405|Tar Lord|B|53|54|1449|45.5|18.2|Lakkari Tar Pits
U|1406|Colossal Anubisath Warbringer|B|61|62e|1451|39|77.7|north of Bronzebeard Encampment
U|1407|Imperial Qiraji Destroyer|B|62|62e|1451|29.5|91.8|The Scarab Wall
U|1408|Skullsplitter Speaker|B|61|61|1434|53.9|17.6|@Zul'Gurub
U|1409|Death Talon Hatcher|B|61|61e|1427|34.8|85.3|@Blackwing Lair
U|1410|Death Talon Overseer|B|62|62e|1427|34.8|85.3|@Blackwing Lair
U|1411|Mor'vek|H|60|60|1449|71.6|73.9|The Marshlands
U|1412|Molten Destroyer|B|63|63e|1427|34.8|85.3|@Molten Core
U|1413|Firegut Brute|B|52|53|1428|81.4|44.1|Dreadmaul Rock
U|1414|Weapon Technician|B|54|56|1427|34.8|85.3|@Blackrock Depths
U|1415|Doomforge Craftsman|B|52|54|1427|34.8|85.3|@Blackrock Depths
U|1416|Anvilrage Overseer|B|48|49e|1428|25.6|21.6|@Blackrock Depths
U|1417|Scorpashi Lasher|B|34|35|1443|70.5|58.2|southwest of Kolkar Village
U|1418|Drywallow Crocolisk|B|35|36|1445|41.4|21.4|Bluefen
U|1419|Bloodfen Razormaw|B|39|40|1445|32.6|64.9|Bloodfen Burrow
U|1420|Ravasaur|B|48|49|1449|60.6|78.1|west of The Marshlands
U|1421|Ridge Stalker|B|36|37|1418|43.6|38.3|Angor Fortress
U|1422|Stranglethorn Tiger|B|32|33|1434|46.6|16.1|north of Venture Co. Base Camp
U|1423|Frostsaber|B|56|57|1452|54.9|13.7|Frostsaber Rock
U|1424|Nightsaber Guardian|B|57|57|2482|72.4|42.3|Summit of Eternity
U|1425|Plaguehound Runt|B|53|54|1423|40.8|66.7|southwest of The Infectis Scar
U|1426|Feral Crag Coyote|B|37|38|1418|56.2|59|northwest of Camp Boff
U|1427|Dying Kodo|B|35|36|1443|49.6|58.3|Kodo Graveyard
U|1428|Aged Kodo|B|34|35|1443|52.6|57.4|Kodo Graveyard
U|1429|Darkfang Creeper|B|38|39|1445|40.1|54.7|The Quagmire
U|1430|Sand Crawler|B|36|36|2548|70.9|66.9|Eastwind Shore
U|1431|Shore Crawler|B|39|40|2548|82.8|46.7|Eastwind Shore
U|1432|Hyjal Owl|B|56|56|2482|26.6|76.9|south of Malorne's Retreat
U|1433|Ragged Owlbeast|B|53|55|1452|38.5|37.6|Frostfire Hot Springs
U|1434|Winterspring Screecher|B|57|59|1452|60.1|59.9|Dun Mandarr
U|1435|Ironbeak Hunter|B|50|51|1448|38.5|55.1|Jaedenar
U|1436|Primitive Owlbeast|B|44|45|1425|41.2|46|west of Agol'watha
U|1437|Ironbeak Screecher|B|52|53|1448|55.6|23.3|Irontree Woods
U|1438|Plaguehound|B|55|56|1423|55.2|58.7|Corin's Crossing
U|1439|Rabid Blisterpaw|B|47|48|1446|41.6|63.4|Southmoon Ruins
U|1440|Blisterpaw Hyena|B|44|45|1446|49.3|52.8|southeast of Abyssal Sands
U|1441|Greater Duskbat|B|6|7|1420|55.1|64|northwest of Ruins of Lordaeron
U|1442|Hive'Regal Hive Lord|B|59|61e|1451|60.9|88.8|Hive'Regal
U|1443|Hive'Ashi Defender|B|58|59e|1451|38.9|15.4|Hive'Ashi
U|1444|Skeletal Terror|B|52|54|1422|46.5|51.5|Dalson's Tears
U|1445|Hive'Regal Ambusher|B|59|60e|1451|65.3|75.5|Hive'Regal
U|1446|Hive'Ashi Worker|B|57|58e|1451|49.1|23.9|Hive'Ashi
U|1447|Chromatic Elite Guard|B|59|60e|1427|34.8|85.3|@Blackrock Spire
U|1448|Chromatic Whelp|B|57|58|1427|34.8|85.3|@Blackrock Spire
U|1449|Chromaggus|B|63|63e||||Blackwing Lair
U|1450|Jadefire Rogue|B|50|51|1448|37|68.1|Ruins of Constellas
U|1451|Felguard Elite|B|61|61e|1419|41|59.1|The Tainted Scar
U|1452|Hederine Initiate|B|59|60e|1452|55.7|80|Darkwhisper Gorge
U|1453|Mad Servant|B|61|61e|1434|53.9|17.6|@Zul'Gurub
U|1454|Hederine Slayer|B|59|60e|1452|60.6|78.5|Darkwhisper Gorge
U|1455|Felguard Sentry|B|54|55|1419|57.7|50.6|The Dark Portal
U|1456|Wildspawn Imp|B|56|56|1444|64.8|30.1|@Dire Maul
U|1457|Wildspawn Satyr|B|55|56e|1444|64.8|30.1|@Dire Maul
U|1458|Venom Belcher|B|60|61e|1423|26.5|10.4|@Stratholme
U|1459|Bile Spewer|B|59|60e|1423|26.5|10.4|@Stratholme
U|1460|Risen Construct|B|58|61e|1422|69.7|73.2|@Scholomance
U|1461|Risen Bonewarder|B|58|59e|1422|69.7|73.2|@Scholomance
U|1462|Anubisath Guardian|B|62|62e|1451|28.6|92.3|@Ruins of Ahn'Qiraj
U|1463|Death Lash|B|57|58e|1444|64.8|30.1|@Dire Maul
U|1464|Mossflayer Cannibal|B|57|59|1423|69.2|15.5|north of Northdale
U|1465|Gurubashi Champion|B|61|61e|1434|53.9|17.6|@Zul'Gurub
U|1466|Gurubashi Axe Thrower|B|60|60e|1434|53.9|17.6|@Zul'Gurub
U|1467|Smolderthorn Shadow Priest|B|55|56e|1427|34.8|85.3|@Blackrock Spire
U|1468|Smolderthorn Berserker|B|57|58e|1427|34.8|85.3|@Blackrock Spire
U|1469|Withered Mistress|B|60|60e|1434|53.9|17.6|@Zul'Gurub
U|1470|Eldreth Sorcerer|B|58|59e|1444|60.3|31.4|@Dire Maul
U|1471|Ravaged Cadaver|B|56|57e|1423|26.5|10.4|@Stratholme
U|1472|Plague Ghoul|B|57|58e|1423|26.5|10.4|@Stratholme
U|1473|Diseased Ghoul|B|58|59e|1422|69.7|73.2|@Scholomance
U|1474|Eldreth Spirit|B|57|58e|1444|60.3|31.4|@Dire Maul
U|1475|Risen Guard|B|57|59e|1422|69.7|73.2|@Scholomance
U|1476|Crimson Guardsman|B|57|58e|1423|26.5|10.4|@Stratholme
U|1477|Crimson Gallant|B|59|60e|1423|26.5|10.4|@Stratholme
U|1478|Blackrock Slayer|B|56|57|1428|41.2|33.5|Blackrock Stronghold
U|1479|Dread Weaver|B|58|59|1423|77|52.3|New Avalon
U|1480|Berserk Owlbeast|B|58|59|1452|65.7|20.8|southeast of The Hidden Grove
U|1481|Unliving Resident|B|59|60|1430|44.4|78.6|Karazhan
U|1482|Haunting Vision|B|57|58|1422|63.7|58.5|Gahrron's Withering
U|1483|Warpwood Crusher|B|56|56e|1444|64.8|30.1|@Dire Maul
U|1484|Putrid Shrieker|B|56|58|1423|63.8|30.1|Northdale
U|1485|Petrified Guardian|B|57|59e|1444|60.3|31.4|@Dire Maul
U|1486|Frostmaul Preserver|B|59|60e|1452|62.9|68.7|Frostwhisper Gorge
U|1487|Mushgog|B|60|60r|1444|62.5|30|The Maul
U|1488|Abomination|B|59|60|1423|37|56.7|north of Crown Guard Tower
U|1489|Twilight Overlord|B|60|61|1451|65.8|19|Staghelm Point
U|1490|Blackthorne Cultist|B|60|60|2482|73.8|42.4|Summit of Eternity
U|1491|Twilight Geolord|B|59|60|1451|26.4|34.1|Twilight Post
U|1492|Scarlet Hunter|B|52|53|1422|40.8|52.3|Felstone Field
U|1493|Shadowsworn Thug|B|52|53|1419|66.6|31.6|Serpent's Coil
U|1494|Jaedenar Warlock|B|53|54|1448|37.1|53.2|Jaedenar
U|1495|Jaedenar Adept|B|51|52|1448|37.7|61.3|Jaedenar
U|1496|Winterfall Shaman|B|56|57|1452|66.7|37|Winterfall Village
U|1497|Carrion Spinner|B|61|61e|1423|34.2|19.4|@Naxxramas
U|1498|Dread Creeper|B|61|61e|1423|34.2|19.4|@Naxxramas
U|1499|Razzashi Skitterer|B|56|58e|1434|53.9|17.6|@Zul'Gurub
U|1500|Razzashi Broodwidow|B|61|61e|1434|53.9|17.6|@Zul'Gurub
U|1501|Felguard Sentinel|B|58|58|2482|58|36.1|Dae'gun
U|1502|Jadefire Trickster|B|52|53|1448|42.4|17.1|Jadefire Run
U|1503|Legashi Satyr|B|51|52|1447|66.6|17.6|Legashi Stronghold
U|1504|Firetail Scorpid|B|56|57|1428|27.8|57.8|Draco'dar
U|1505|Onyxia|B|63|63e|1445|52.6|76.8|@Onyxia's Lair
U|1506|Nightmare Whelp|B|49|50|1435|69.9|53.5|@Sunken Temple
U|1507|Emeraldon Tree Warder|B|60|60e|1440|91.6|38.9|Bough Shadow
U|1508|Emeraldon Boughguard|B|62|62e|1440|91.6|38.9|Bough Shadow
U|1509|Green Scalebane|B|42|43|1435|62.2|41.7|northwest of Pool of Tears
U|1510|Chromie|B|63|63|1422|39.5|66.8|Ruins of Andorhal
U|1511|Idol Oven Fire Target|B|1|1||||Razorfen Downs
U|1512|Tortured Drake|B|40|40e||||Blackwing Lair
U|1513|Wyrmkin Firebrand|B|61|62e|1437|88.8|58.2|Dragonmaw Gates
U|1514|Cobalt Scalebane|B|56|57e|1452|55.2|50.5|Mazthoril
U|1515|Cobalt Mageweaver|B|57|58e|1452|55.2|50.5|Mazthoril
U|1516|Blue Dragonspawn|B|50|51e|1447|37.1|74.5|Lake Mennar
U|1517|Flamescale Wyrmkin|B|57|58e|1428|32.5|62.4|east of Draco'dar
U|1518|Death Talon Seether|B|62|62e|1427|34.8|85.3|@Blackwing Lair
U|1519|Black Dragonspawn|B|52|53e|1428|88.9|37.7|Terror Wing Path
U|1520|Flamescale Dragonspawn|B|56|57e|1428|32.5|62.4|east of Draco'dar
U|1521|Rage Talon Dragonspawn|B|58|59e|1427|34.8|85.3|@Blackrock Spire
U|1522|Devilsaur|B|54|55e|1449|57.4|62|west of The Marshlands
U|1523|Tyrant Devilsaur|B|54|55e|1449|57.4|62|west of The Marshlands
U|1524|Elder Shardtooth|B|57|58|1452|58.7|15.2|east of Frostsaber Rock
U|1525|Diseased Black Bear|B|51|52|1422|37.9|63.2|Ruins of Andorhal
U|1526|Thunderhead Patriarch|B|52|54|1447|68|27.3|Thalassian Vanguard Camp
U|1527|Winterspring Owl|B|54|56|1452|62.6|33|north of Everlook
U|1528|Frostsaber Huntress|B|58|59|1452|51.6|15.8|Frostsaber Rock
U|1529|Chillwind Chimaera|B|55|57|1452|66.5|51.2|Ice Thistle Hills
U|1530|Chillwind Ravager|B|57|59|1452|59.5|23.1|southwest of The Hidden Grove
U|1531|Mistwing Ravager|B|52|53|1447|77.4|28|Bitter Reaches
U|1532|Larion|H|51|51|1449|45.5|8.7|Marshal's Refuge
U|1533|Gordok Warlock|B|59|60e|1444|62.6|24.9|@Dire Maul
U|1534|Anvilrage Marshal|B|54|55e|1427|34.8|85.3|@Blackrock Depths
U|1535|Wildspawn Shadowstalker|B|56|56e|1444|64.8|30.1|@Dire Maul
U|1536|Kyra Boucher|A|30|30|1453|63.1|74.8|Trade District
U|1537|Owen Vaughn|A|30|30|1453|47.8|82.4|Mage Quarter
U|1538|Brother Cassius|A|30|30|1453|53.2|45.3|Cathedral of Light
U|1539|Falkan Armonis|A|25|25|1437|8.3|56.5|Menethil Harbor
U|1540|Alyssa Eva|A|7|7|1431|76|45.3|Darkshire
U|1541|Horthus|H|30|30|1454|45.6|56.9|Valley of Strength
U|1542|Hagrus|H|30|30|1454|46|46.1|Cleft of Shadow
U|1543|Magenius|H|30|30|1454|45.9|40.5|Valley of Wisdom
U|1544|Tarhus|H|52|52|1444|74.6|44.9|Camp Mojache
U|1545|Alaindia|A|30|30|1457|38.8|68.7|
U|1546|Jadenvis Seawatcher|A|51|51|1444|30.9|42.1|Feathermoon Stronghold
U|1547|Llana|A|25|25|1440|35|48.5|Astranaar
U|1548|Cyroen|A|30|30|1457|34|9.6|Cenarion Enclave
U|1549|Thomas Mordan|H|30|30|1458|69.4|39.4|Trade Quarter
U|1550|Hannah Akeley|H|30|30|1458|82.5|16.3|Magic Quarter
U|1551|Barim Jurgenstaad|A|30|30|1455|19.2|56.1|
U|1552|Ginny Longberry|A|30|30|1455|31.3|27.8|The Mystic Ward
U|1553|Chepi|H|30|30|1456|36.7|56.3|
U|1554|Stormpike Quartermaster|A|55|55|1459|43.1|17.6|@Alterac Valley
U|1555|First Sergeant Hola'mahi|H|55|55|1454|38|64.4|Hall of Legends
U|1556|Mystic Yayo'jin|H|48|48|1425|78.8|78.4|Revantusk Village
U|1557|Hagatha Moorehead|A|26|26|1416|14|63.4|Dalaran
U|1558|Marla Bell|A|38|38|2548|62.2|86|Farholde Keep
U|1559|Firewalker|B|61|62e|1427|34.8|85.3|@Molten Core
U|1560|Flameguard|B|61|62e|1427|34.8|85.3|@Molten Core
U|1561|Elder Cloud Serpent|B|27|29|1441|56.2|48.8|Windbreak Canyon
U|1562|Penney Copperpinch|B|30|30|1454|53|65.9|Valley of Strength|Winter Veil only
U|1563|Nardstrum Copperpinch|B|30|30|1458|68.4|39.8|Trade Quarter|Winter Veil only
U|1564|Seersa Copperpinch|B|30|30|1456|43.7|59.2||Winter Veil only
U|1565|Wulmort Jinglepocket|B|30|30|1455|33.4|67.8||Winter Veil only
U|1566|Khole Jinglepocket|B|30|30|1453|62.3|70.4|Trade District|Winter Veil only
U|1567|Giant Yeti|B|33|34|1416|39.4|65.3|Growless Cave
U|1568|Crushridge Enforcer|B|38|39e|1416|38.2|52.5|Ruins of Alterac
U|1569|Golemagg the Incinerator|B|63|63e|1427|34.8|85.3|@Molten Core
U|1570|Gordok Reaver|B|58|59e|1444|62.6|24.9|@Dire Maul
U|1571|Phase Lasher|B|54|55e|1444|64.8|30.1|@Dire Maul
U|1572|Carrion Devourer|B|56|57|1423|66|28.8|Northdale
U|1573|Carrion Grub|B|54|55|1423|55.6|78.8|south of Lake Mereldar
U|1574|Silicate Feeder|B|55|55|1451|28.6|92.3|@Ruins of Ahn'Qiraj
U|1575|Spitting Scarab|B|60|60e|1451|28.6|92.3|@Ruins of Ahn'Qiraj
U|1576|Shrieker Scarab|B|60|60e|1451|28.6|92.3|@Ruins of Ahn'Qiraj
U|1577|Razzashi Venombrood|B|60|60e|1434|53.9|17.6|@Zul'Gurub
U|1578|Spire Spider|B|57|58e|1427|34.8|85.3|@Blackrock Spire
U|1579|Hakkari Priest|B|54|55e|1434|51.6|18.4|@Zul'Gurub
U|1580|High Priestess Jeklik|B|63|63e|1434|53.9|17.6|@Zul'Gurub
U|1581|Bloodseeker Bat|B|60|60|1434|53.9|17.6|@Zul'Gurub
U|1582|High Priest Thekal|B|63|63e|1434|53.9|17.6|@Zul'Gurub
U|1583|Zulian Tiger|B|60|60e|1434|53.9|17.6|@Zul'Gurub
U|1584|Zulian Cub|B|60|60|1434|53.9|17.6|@Zul'Gurub
U|1585|Gurubashi Bat Rider|B|61|61e|1434|53.9|17.6|@Zul'Gurub
U|1586|Gurubashi Headhunter|B|60|60e|1434|53.9|17.6|@Zul'Gurub
U|1587|Hakkar|B|63|63e|1434|53.9|17.6|@Zul'Gurub
U|1588|Jin'do the Hexxer|B|63|63e|1434|53.9|17.6|@Zul'Gurub
U|1589|Ysondre|B|63|63e|1425|62.4|23.9|Seradane
U|1590|Lethon|B|63|63e|1444|51.2|10.9|Dream Bough
U|1591|Emeriss|B|63|63e|1431|45.4|39.6|Twilight Grove
U|1592|Taerar|B|63|63e|1440|94.2|35.7|Bough Shadow
U|1593|Hive'Zara Wasp|B|61|61e|1451|28.6|92.3|@Ruins of Ahn'Qiraj
U|1594|Hive'Zara Sandstalker|B|61|61e|1451|28.6|92.3|@Ruins of Ahn'Qiraj
U|1595|Hive'Zara Stinger|B|61|61e|1451|28.6|92.3|@Ruins of Ahn'Qiraj
U|1596|Hive'Zara Soldier|B|61|61e|1451|28.6|92.3|@Ruins of Ahn'Qiraj
U|1597|Scholomance Necromancer|B|58|59e|1422|69.7|73.2|@Scholomance
U|1598|Scholomance Dark Summoner|B|58|59e|1422|69.7|73.2|@Scholomance
U|1599|Arcane Chimaerok|B|60|62e|1444|29.6|78.8|Isle of Dread
U|1600|Chimaerok Devourer|B|61|62e|1444|29.1|79.5|Isle of Dread
U|1601|Anubisath Sentinel|B|61|61e|1451|28.6|92.3|@Temple of Ahn'Qiraj
U|1602|Anubisath Warder|B|63|63e|1451|28.6|92.3|@Temple of Ahn'Qiraj
U|1603|Mister Graphed|B|60|60|2548|78.2|51.9|Powderfuse Port
U|1604|Wildbreath Chimaerok|B|58|58|2482|80.3|29.7|Summit of Eternity
U|1605|Deadwood Totemic|B|56|57|2482|35.8|68|Malorne's Retreat
U|1606|Ras Frostwhisper|B|62|62e|1422|69.7|73.2|@Scholomance
U|1607|Golem Lord Argelmach|B|57|57e|1427|34.8|85.3|@Blackrock Depths
U|1608|Nanaya|B|0|0|1449|48|6|@The Shaper's Terrace
U|1609|Fras Siabi|B|61|61e|1423|26.5|10.4|Stratholme
U|1610|Vectus|B|60|60e|1422|69.7|73.2|@Scholomance
U|1611|Baroness Anastari|B|59|59e|1423|26.5|10.4|@Stratholme
U|1612|Great Goretusk|B|16|17|1436|60.2|50.5|east of Sentinel Hill
U|1613|Greater Fleshripper|B|16|17|1436|58.7|60.4|The Dead Acre
U|1614|Longsnout|B|10|11|1429|24.4|83.7|Forest's Edge
U|1615|Elder Mountain Boar|B|16|17|1432|63|39.9|northeast of The Loch
U|1616|Moonstalker Matriarch|B|19|20|1439|61|11.9|east of Mist's Edge
U|1617|Moonrage Bloodhowler|B|15|16|1421|50.8|77|southeast of Pyrewood Village
U|1618|Rusty Harvest Golem|B|9|10|1436|57.5|19.8|The Jansen Stead
U|1619|Black Ravager|B|24|25|1431|67.4|31.8|Brightwood Grove
U|1620|Wood Lurker|B|17|18|1432|75.6|35.9|south of Mo'grosh Stronghold
U|1621|Adult Plainstrider|B|6|7|1412|37|60.5|north of Palemane Rock
U|1622|Elder Plainstrider|B|8|9|1412|50.9|40.4|The Golden Plains
U|1623|Cursed Darkhound|B|7|8|1420|68.1|37|Brightwater Lake
U|1624|Nightsaber Stalker|B|7|8|1438|62.6|72.8|southeast of Lake Al'Ameth
U|1625|Elder Nightsaber|B|8|9|1438|35.3|29.8|The Oracle Glade
U|1626|Moonstalker|B|14|15|1439|43.5|67.8|Twilight Vale
U|1627|Dreadmaw Crocolisk|B|9|11|1413|63.1|15.3|Southfury River
U|1628|Kul Tiras Sailor|A|5|6|1411|57.1|57.2|Tiragarde Keep
U|1629|Palemane Tanner|B|5|6|1412|34.6|65.1|Palemane Rock
U|1630|Rotting Dead|B|5|6|1420|53|51.7|east of Stillwater Pond
U|1631|Scarlet Zealot|B|8|9|1420|50.6|68|east of Nightmare Vale
U|1632|Dark Neophyte|B|11|11|1420|69.3|64.8|east of Ruins of Lordaeron
U|1633|Frostmane Troll|B|7|8|1426|26.1|51.5|Frostmane Hold
U|1634|Rockjaw Backbreaker|B|11|12|1426|79.5|55.7|Helm's Bed Lake
U|1635|Defias Cutpurse|B|5|6|1429|41.8|53.8|southwest of Northshire Valley
U|1636|Gnarlpine Gardener|B|5|6|1438|66.1|60.4|Starbreeze Village
U|1637|Gnarlpine Defender|B|7|8|1438|44.2|59.4|Ban'ethil Hollow
U|1638|Bloodfeather Harpy|B|8|9|1438|35.4|37.7|The Oracle Glade
U|1639|Tunnel Rat Vermin|B|10|11|1432|38.4|16.1|Silver Stream Mine
U|1640|Stonesplinter Shaman|B|15|16|1432|52.7|25|southwest of The Loch
U|1641|Vile Sprite|B|10|11|1439|45.1|37.9|Bashal'Aran
U|1642|Blackwood Totemic|B|17|18|1439|52.3|33.9|Cliffspring River
U|1643|Blackwood Shaman|B|19|20|1439|44|84.8|Blackwood Den
U|1644|Al'Aketh Blademaster|B|10|10|2521|59.8|51.2|Shrine of Akir
U|1645|Redridge Thrasher|B|14|15|1433|10.2|63.9|Three Corners
U|1646|Dalaran Mage|A|15|16|1421|60.2|65.3|Ambermill
U|1647|Dalaran Wizard|A|19|20|1421|63.5|58.1|Ambermill
U|1648|Razormane Thornweaver|B|10|11|1413|54.2|25.1|Thorn Hill
U|1649|Theramore Marine|A|15|16|1413|61.5|53.4|Northwatch Hold
U|1650|Venture Co. Operator|B|19|20|1442|74.3|54.9|Windshear Crag
U|1651|Redridge Mongrel|B|15|16|1433|25.4|81.2|Lakeridge Highway
U|1652|Cursed Paladin|B|30|31|1424|18.4|76.5|Purgation Isle
U|1653|Rot Hide Brute|B|16|17|1421|66.2|25.8|Fenris Isle
U|1654|Razormane Warfrenzy|B|24|25|1413|41.8|81.3|Blackthorn Ridge
U|1655|Screeching Windcaller|B|30|30|1441|26.5|52.3|north of The Shaper's Terrace
U|1656|Prairie Wolf|B|5|6|1412|39.3|65.8|east of Palemane Rock
U|1657|Mangy Wolf|B|5|6|1429|35|70|southeast of Mirror Lake Orchard
U|1658|Pygmy Tide Crawler|B|9|10|1439|35.9|48.3|The Long Wash
U|1659|Encrusted Tide Crawler|B|18|20|1439|52.8|19.5|Mist's Edge
U|1660|Sheep|B|3|3|1432|19.3|82.4|Valley of Kings
U|1661|Elder Black Bear|B|11|12|1432|34.1|29.8|Silver Stream Mine
U|1662|Grizzled Thistle Bear|B|16|17|1439|39.3|81.4|Twilight Vale
U|1663|River Crocolisk|B|30|31|1434|41.2|14.1|north of Lake Nazferiti
U|1664|Mistvale Gorilla|B|32|33|1434|37.5|16.8|west of Lake Nazferiti
U|1665|Shardtooth Mauler|B|55|56|1452|68.3|32.5|Winterfall Village
U|1666|Twilight Raider|B|39|39|2548|52.2|45|Elbrim's Farm
U|1667|Galak Marauder|B|26|27|1441|18.5|21.2|Camp E'thok
U|1668|Eastsea Musketeer|B|42|43|2548|83.5|42.7|Eastwind Shore
U|1669|Gordunni Brute|B|42|43|1444|75.4|33.9|Gordunni Outpost
U|1670|Dread Ripper|B|39|40|1443|61.2|77.9|east of Mannoroc Coven
U|1671|Webwood Silkspinner|B|8|9|1438|43.2|45.5|Wellspring Lake
U|1672|Venomtail Scorpid|B|9|10|1411|43.9|18.4|Rocktusk Farm
U|1673|Bluegill Warrior|B|24|25|1437|12.5|25.4|The Lost Fleet
U|1674|Murloc Coastrunner|B|12|13|1436|43.7|9.2|Longshore
U|1675|Stormscale Sorceress|B|19|20|1439|59.8|23.5|Ruins of Mathystra
U|1676|Makrura Snapclaw|B|8|9|1411|60.4|18.5|Bladefist Bay
U|1677|Wiry Swoop|B|5|7|1412|39.6|58|northwest of Stonebull Lake
U|1678|Strigid Hunter|B|8|9|1438|39.3|46.1|west of Wellspring Lake
U|1679|Torn Screamer|B|53|55|1423|19.3|19.4|Plaguewood
U|1680|Redstone Basilisk|B|47|48|1419|56.9|30.6|west of Serpent's Coil
U|1681|Feral Scar Yeti|B|43|44|1444|55|56.3|Feral Scar Vale
U|1682|Grizzled Ironfur Bear|B|44|45|1444|70.1|62.9|Woodpaw Hills
U|1683|Shatterspear Troll|H|52|58|1439|69|21.6|
U|1684|Dustwind Storm Witch|B|10|11|1411|51.6|21.6|Drygulch Ravine
U|1685|Greater Thunderhawk|B|23|24|1413|44.5|75.9|Southern Barrens
U|1686|Screeching Roguefeather|B|29|30|1441|27.3|51|The Screeching Canyon
U|1687|Saltstone Crystalhide|B|32|33|1441|78.5|89|Tahonda Ruins
I|118|d1:4.87;d2:4.5;d3:4.15;d4:15.2;d5:4.25;d6:3.35;d7:3.2;d8:2.75;d9:2.78;d10:2.2;d11:2.13;d12:2.1;f1426:0.4:;f1429:0.4:;f1420:0.4:;f1421:0.4:;f1438:0.4:;f1412:0.4:;f1411:0.4:Sen'jin Village/Southfury River/Tor'kren Farm;m129:1
I|159|v13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63,64,65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95,96,97,98,99,100,101,102,103,104,105,106,107,108,109,110,111,112,113,114,115,116,117,118,119,120,121,122,123,124,125,126,127,128,129,130,131,132,133,134,135,136,137,138,139,140,141,142,143,144,145,146,147,148,149,150,151,152,153,154,155,156,157,158l,159,160,161,162,163,164,165,166,167,168,169,170,171,172,173,174,175,176,177,178,179,180,181,182,183,184,185,186,187,188,189,190,191,192,193,194,195,196,197,198,199,200,201,202,203,204,205,206,207,208,209,210,211,212,213,214,215,216,217,218,219,220;d221:10.5;d222:8.1;d223:26.4;d224:7.3;d225:26.1;d226:7.11;d227:6.61;d228:6.33;d229:7.43;d230:6.38;d2:4.41;d8:4.4
I|723|d231:34.7;d232:33.8;d233:31.2;d234:37.7;d1612:34.7
I|729|d235:33.9;d236:28.3;d237:47;d238:42.7;d1613:33.2
I|730|d239:44.5;d240:42.5;d241:38.1;d242:37;d243:36.6;d244:35.2;d245:35.1;d246:32.8;d247:33.5;d248:34.9;d249:40.2;d250:38.5;d1157:30.1;d609:38.4
I|731|d232:42.8;d233:36.4
I|765|v251l,252l,253l;n1420:101:Nightmare Vale/Stillwater Pond/Brill;n1438:87:The Oracle Glade/Wellspring River/Lake Al'Ameth;n1429:86:Forest's Edge/Crystal Lake/Stone Cairn Lake;n1426:83:The Tundrid Hills/The Grizzled Den/Helm's Bed Lake;n1412:82:The Golden Plains/Galak Camp/The Rolling Plains;n1411:75:Razormane Grounds/Echo Isles/Rocktusk Farm;n1413:74:Lushwater Oasis/The Dry Hills/Thorn Hill;n1421:57:North Tide's Hollow/Malden's Orchard/The Shining Strand;n1432:37:Stonesplinter Valley/Grizzlepaw Ridge/Silver Stream Mine;n1436:35:The Dagger Hills/Jangolode Mine/The Jansen Stead;n1439:34:Twilight Vale/Tower of Althalaxx/Mist's Edge;d254:2.12;d255:1.92;d256:1.91;d257:1.84;d258:2.62;d259:1.75;d260:1.51;d261:1.3;d262:2.48;d263:1.56;d264:1;d265:0.98
I|769|d266:88.5;d267:81;d268:76.4;d269:75.9;d231:70.8;d232:70.7;d270:66.7;d233:64.7;d271:61.6;d272:45.3;d273:42;d274:41.5;d752:36.5;d1614:80;d1615:76.5
I|774|n1413:259:Thorn Hill/Agama'gor/Blackthorn Ridge;n1411:162:;n1426:139:;n1429:122:;n1420:113:;n1439:112:;n1436:108:;n1412:104:;n1432:102:;n1421:75:;n1433:62:Redridge Canyons;n1440:62:;n1442:44:;n1431:32:;n1441:31:;n1424:30:;n1437:27:;n1443:20:;d275:2.72;d276:2.38;d277:2.93;d278:1.95;d3:2.14;d279:1.77;d280:1.75;d281:1.7;d282:1.59;d283:1.3;d284:1.24;d10:1.22
I|783|z12-24;s287:13.5;s288:13;s289:5.97;s290:5.91;s291:5.71;s292:5.83;s232:5.46;s293:5.42;s285:5.32;s294:5.32;s295:5.29;s233:5.12;d285:0.78;d286:0.34;s796:0;s1122:0;s462:0;s1616:0;s396:0;s465:0;s608:0;s1617:0;s1088:0;s904:0
I|785|v251l,252l,253l,296l,297l,298l,299l;n1413:157:Southern Barrens/Lushwater Oasis/The Stagnant Oasis;n1436:58:Longshore/Stendel's Pond/Saldean's Farm;n1421:57:The Shining Strand/The Decrepit Ferry/Valgan's Field;n1439:53:Mist's Edge/Ruins of Mathystra/Twilight Vale;n1432:46:The Loch/Ironband's Excavation Site/Thelsamar;n1437:40:Sundown Marsh/Whelgar's Excavation Site/The Green Belt;n1433:29:Redridge Canyons/Lakeridge Highway/Alther's Mill;n1440:28:Lake Falathim/The Dor'Danil Barrow Den/Nightsong Woods;n1438:22:Lake Al'Ameth/Pools of Arlithrien/Gnarlpine Hold;n1431:22:The Darkened Bank/The Yorgen Farmstead/Vul'Gol Ogre Mound;n1442:18:Greatwood Vale/Stonetalon Peak/Windshear Crag;n1411:17:Thunder Ridge/Drygulch Ravine/Razormane Grounds;d259:3.09;d300:5.07;d255:2.11;d301:2.03;d256:1.84;d257:1.79;d263:2.28;d258:2.4;d260:1.54;d262:2.23;d302:0.98;d303:2.01
I|814|d304:31.4;d305:28.9;d306:24.7;d307:22.6;d308:19.6;d309:21.1;d310:22.1;d311:23.5;d1618:30.2;d927:38.8;d810:23.9
I|818|n1413:259:Thorn Hill/Agama'gor/Blackthorn Ridge;n1411:162:;n1426:139:;n1429:122:;n1420:113:;n1439:112:;n1436:108:;n1412:104:;n1432:102:;n1421:75:;n1433:62:Redridge Canyons;n1440:62:;n1442:44:;n1431:32:;n1441:31:;n1424:30:;n1437:27:;n1443:20:;w8-20;d312:1.56;d313:2.29;d314:2.11;d315:1.98;d316:3.02;d244:0.74;d317:0.74;d318:2.84;d305:0.68;d319:0.68;d320:0.66;d321:0.64
I|929|v297l,298l,322l,323l,324l,325l,326l,327l,328l,329l,330l;d331:2.95;d332:2.85;d333:3.5;d334:2.63;d335:2.48;d336:2.55;d337:2.63;d338:2.61;d339:2.05;d340:2.21;d341:25;d342:1.94;f1437:0.5:;f1433:0.5:;f1424:0.5:;f1440:0.5:;f1442:0.5:;f1431:0.5:;m129:110
I|1015|d343:61.9;d344:60.6;d345:58.7;d346:49.7;d347:47.8;d348:47.5;d1619:51.7
I|1080|d349:34.5
I|1081|d350:47.8;d351:47.5;d352:43.1;d353:42.5;d354:41;d355:39.8;d356:39.7;d357:39.6;d358:38.2;d359:40.4;d360:36.8;d361:40.4;d410:34.6;d415:31.2;d1620:30.8
I|1179|v15,16,17,18,19,20,21,22,24,25,27,28,30,31,32,33,34,35,36,38,42,43,44,45,46,48,50,52,53,56,62,66,67,70,71,72,73,74,77,79,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95,96,97,98,99,100,103,105,107,108,109,110,111,112,113,114,116,118,119,121,124,125,126,127,128,129,130,131,132,133,134,135,136,137,138,139,140,141,142,143,144,145,146,147,148,149,150,151,152,153,154,155,156,157,158l,159,160,161,162,163,164,166,167,168,169,170,171,172,173,174,175,176,177,179,180,181,182,184,186,187,188,189,190,192,193,194,196,201,202,203,205,206,208,209,212,213,214,217,219,220,362;d363:4.66;d364:4.39;d365:4.2;d366:4.17;d367:3.88;d368:3.64;d369:3.9;d370:3.3;d242:3.24;d371:3.16;d247:3.28;d372:2.75
I|1205|v15,16,17,18,19,21,22,24,25,26,27,28,30,31,32,33,34,38,39,43,44,45,46,48,50,52,53,54,55,56,57,62,66,67,68,70,72,73,74,77,78,79,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95,97,98,99,100,102,103,105,107,108,109,110,111,112,113,114,115,116,117,118,119,120,121,124,125,126,127,128,129,130,131,132,133,134,135,136,137,138,139,140,141,142,143,144,145,146,147,148,149,150,151,152,153,154,155,156,157,158l,159,160,161,162,163,164,166,167,168,169,170,171,172,173,174,175,176,177,178,179,180,181,182,184,185,186,187,188,189,190,192,193,194,196,202,205,206,207,208,209,212,213,214,216,217,219,220,362,373,374,375,376;d377:3.79;d378:3.76;d342:3.71;d379:3.68;d380:3.6;d336:3.87;d381:3.68;d382:3.37;d340:3.35;d332:3.03;d383:2.97;d384:2.88
I|1206|n1440:161:Nightsong Woods/Demon Fall Canyon/Felfire Hill;n1441:146:;n1424:138:Azurelode Mine;n1413:136:Lushwater Oasis/The Stagnant Oasis/The Dry Hills;n1417:136:The Drowned Reef;n1416:128:;n1443:105:;n1434:104:;n1437:81:;n1431:75:;n1442:73:;n1433:64:;n1421:59:;n1418:54:;n1439:52:Mist's Edge;n1445:50:;n1432:44:;n1436:37:;n1435:36:;n1446:28:;n1444:21:;n1428:20:;d291:1.27;d385:0.62;d386:0.52;d387:0.6;d341:4.26;d388:1.04;d389:0.96;d390:1.06;d391:1.26;d392:0.86;d393:0.6;d394:0.6
I|1210|n1413:136:Bramblescar/Blackthorn Ridge/The Dry Hills;n1440:113:Nightsong Woods/Falfarren River/Iris Lake;n1424:92:;n1433:64:Redridge Canyons;n1421:59:;n1437:59:;n1442:59:;n1441:57:;n1439:52:;n1416:48:;n1431:46:;n1443:41:;n1436:37:;n1432:36:;n1417:32:;d386:1.41;d383:1.28;d395:0.92;d396:0.8;d314:1.02;d313:0.96;d397:0.58;d359:0.56;d246:0.5;d398:0.98;d369:0.5;d399:0.58
I|1251|m129:1
I|1288|d400:17.2;d401:9.88;d352:9.84;d402:13.5;d355:8.09;d354:8.06;d356:7.64;d353:7.11;d360:6.83;d403:7.26;d404:4.03;d405:7.11
I|1468|d239:35.2;d336:33.6;d247:31.3;d248:29;d249:33.8;d250:31.6;d240:5.22;d406:35.2
I|1475|d358:11.5;d357:11.3;d407:10.3;d361:9.08;d408:6.71;d409:18;d410:6.22;d411:9.57;d412:13.8;d413:5.81;d414:4.04;d415:5.88;d1620:7.36
I|1529|w26-40;n1417:272:Witherbark Village/Boulder'gor/Boulderfist Hall;n1416:246:Crushridge Hold/Ruins of Alterac/The Headland;n1443:244:Valley of Spears/Kolkar Village/Kodo Graveyard;n1441:234:Highperch/Splithoof Crag/Windbreak Canyon;n1413:158:Bael Modan/Southern Barrens/Razorfen Downs;n1434:229:The Cape of Stranglethorn/Mosh'Ogg Ogre Mound/Kurzen's Compound;n1440:222:Nightsong Woods/Demon Fall Canyon/Falfarren River;n1424:202:Durnholde Keep/Eastern Strand/Hillsbrad Fields;n1418:159:Mirage Flats/The Dustbowl/Camp Cagg;n1446:115:Waterspring Field/The Gaping Chasm/The Noxious Lair;n1425:114:Jintha'Alor/Skulk Rock/The Altar of Zul;n1445:110:The Dragonmurk/Wyrmbog/Beezil's Wreck;n1435:100:;n1431:104:;n1437:105:Baradin Bay/Menethil Bay;d416:0.76;d417:0.65;d418:0.57;d419:1.21;d420:0.52;d421:0.72;d422:0.68;d423:0.609;d424:0.552
I|1645|v16,17,18,19,21,24,25,26,27,28,30,31,34,38,39,43,44,45,46,48,50,52,53,54,55,56,57,62,66,67,68,70,73,74,77,78,79,80,81,82,83,84,85,86,87,88,92,93,95,97,98,99,100,102,103,105,107,108,109,110,111,113,114,115,116,117,118,119,120,121,124,125,126,127,128,129,130,131,132,133,134,135,136,137,138,139,140,141,142,143,144,145,146,147,148,149,150,151,152,153,154,155,156,157,158l,159,160,161,162,163,164,166,167,168,169,170,171,172,173,174,175,176,177,178,179,180,181,182,184,185,186,187,188,189,190,192,193,194,196,202,205,206,207,208,209,212,213,214,216,217,219,220,362,373,374,375,376;d425:4.27;d426:4.22;d427:3.94;d428:3.9;d429:3.83;d430:3.78;d431:4.16;d432:3.48;d433:3.38;d434:3.33;d435:3.01;d436:2.8
I|1705|n1413:136:Bramblescar/Blackthorn Ridge/The Dry Hills;n1440:113:Nightsong Woods/Falfarren River/Iris Lake;n1424:92:;n1433:64:Redridge Canyons;n1421:59:;n1437:59:;n1442:59:;n1441:57:;n1439:52:;n1416:48:;n1431:46:;n1443:41:;n1436:37:;n1432:36:;n1417:32:;w20-36;d385:1.42;d416:0.89;d417:0.5;d437:0.51;d438:0.549;d419:0.5;d439:2.92;d440:1.32;d441:0.633;d421:0.532;d442:0.5;d443:0.98
I|1708|v16,17,18,19,21,24,25,26,27,28,30,31,34,38,39,43,44,45,46,48,50,52,53,54,55,56,57,62,66,67,68,70,73,74,77,78,79,80,81,82,83,84,85,86,87,88,92,93,95,97,98,99,100,102,103,105,107,108,109,110,111,113,114,115,116,117,118,119,120,121,124,125,126,127,128,129,130,131,132,133,134,135,136,137,138,139,140,141,142,143,144,145,146,147,148,149,150,151,152,153,154,155,156,157,158l,159,160,161,162,163,164,166,167,168,169,170,171,172,173,174,175,176,177,178,179,180,181,182,184,185,186,187,188,189,190,192,193,194,196,202,205,206,207,208,209,212,213,214,216,217,219,220,362,373,374,375,376,444;d445:4.81;d446:3.9;d447:3.44;d448:3.14;d449:3.01;d450:2.97;d451:2.94;d452:2.65;d453:2.6;d454:2.57;d455:2.47;d456:2.51
I|2251|d350:43.5;d351:43.1;d354:39.9;d352:39.5;d404:35.1;d353:34.7;d360:33.9;d408:32.8;d457:31.6;d403:31.5;d405:34.7
I|2289|v185l,458l;w27-40;d459:0.87;d380:0.125;d460:0.125
I|2312|m165:50
I|2313|m165:75
I|2318|z6-24;s462:75.9;s463:73.8;s231:73.5;s464:73.5;s346:73.3;s465:73;s291:72.9;s461:72.6;s289:72.4;s466:70.6;s467:77.3;s287:80;d272:7.58;d461:7;m165:1;s266:0;s270:0;s1621:0;s1622:0;s1090:0;s1623:0;s639:0;s272:0;s752:0;s269:0;s640:0;s1624:0;s1625:0;s652:0;s232:0;s796:0;s1122:0;s757:0;s1626:0;s1616:0;s643:0;s641:0;s1627:0;s1088:0;s294:0
I|2319|v299l;z18-34;s470:77.9;s471:80;s472:74.1;s343:73.7;s473:73.6;s474:73.4;s475:73.1;s380:72.9;s476:72.8;s477:72.7;s478:72.4;s479:71.8;d468:3.87;d469:3.6;m165:75;s346:0;s904:0
I|2320|v29,47,195,204,480,481,482,483,484,485,486,487,488,489,490,491,492,493,494,495,496,497,498,499,500,501,502,503,504,505,506,507,508,509,510,511,512,513,514,515,516,517,518,519,520,521,522,523,524,525,526,527,528,529,530,531,532,533,534,535,536,537,538,539,540,541,542,543,544,545,546,547,548,549,550,551,552,553,554,555,556,557,558,559,560,561,562,563,564,565,566,567,568,569,570,571,572,573,574,575,576,577,578,579,580,581,582,583,584,585,586,587,588,589,590,591
I|2321|v47,195,204,481,482,483,484,485,486,487,488,489,490,491,492,495,496,497,498,499,500,501,502,503,504,505,506,507,508,509,510,512,513,516,517,518,519,520,521,522,525,526,527,528,529,530,531,532,533,534,535,536,537,538,539,540,541,542,543,544,545,546,547,548,549,550,551,552,553,554,555,556,557,558,559,560,561,562,563,564,565,566,567,568,569,570,571,572,573,574,575,576,577,578,579,581,582,583,584,585,586,589
I|2324|v29,47,195,204,480,481,482,483,484,486,487,488,489,490,491,492,493,494,495,496,497,498,499,500,501,510,511,512,513,514,515,516,518,519,520,521,522,524,529,530,531,534,535,537,538,540,542,543,544,547,548,549,550,551,552,553,557,558,559,561,562,563,564,566,568,569,570,578,582,583,584,585
I|2325|v195,204,484,485,486,487,488,491,492,495,497,498,499,500,501,502,503,504,505,506,507,508,509,510,512,513,516,517,518,520,525,526,527,528,529,530,532,533,534,535,536,539,541,542,543,545,546,547,548,549,550,551,552,553,554,555,556,557,558,559,560,561,562,563,565,566,567,568,569,571,572,573,574,575,576,577,578,579,581,582,585,589
I|2447|v251l,252l,253l;n1413:88:Southern Barrens/Thorn Hill/Agama'gor;n1420:77:Stillwater Pond/Agamand Mills/Nightmare Vale;n1438:76:Lake Al'Ameth/The Oracle Glade/Wellspring Lake;n1411:75:Razormane Grounds/Echo Isles/Tiragarde Keep;n1412:74:The Golden Plains/The Rolling Plains/Windfury Ridge;n1426:71:The Tundrid Hills/The Grizzled Den/Helm's Bed Lake;n1429:48:Forest's Edge/Brackwell Pumpkin Patch/Tower of Azora;n1421:35:The Shining Strand/Ambermill/North Tide's Hollow;n1432:25:Silver Stream Mine/Grizzlepaw Ridge/Ironband's Excavation Site;n1439:23:Twilight Vale/Ruins of Mathystra/Bashal'Aran;n1436:23:The Dust Plains/Furlbrow's Pumpkin Farm/Stendel's Pond;d257:2.14;d255:2.01;d263:2.54;d256:1.78;d259:1.75;d258:2.38;d303:3.06;d260:1.44;d592:2.2;d261:1.22;d302:0.92;d265:0.92
I|2449|v251l,252l,296l,297l,298l,299l,593l;n1413:73:The Merchant Coast/Honor's Stand/The Dry Hills;n1420:54:Agamand Mills/Scarlet Watch Post/Nightmare Vale;n1438:48:The Oracle Glade/Pools of Arlithrien/Lake Al'Ameth;n1426:47:Gol'Bolar Quarry/The Tundrid Hills/Amberstill Ranch;n1412:45:The Golden Plains/Red Rocks/Bael'dun Digsite;n1411:43:Thunder Ridge/Razormane Grounds/Scuttle Coast;n1429:41:Stone Cairn Lake/Ridgepoint Tower/Tower of Azora;n1433:36:Lakeridge Highway/Galardell Valley/Stonewatch;n1436:34:Longshore/The Molsen Farm/Gold Coast Quarry;n1439:27:Twilight Vale/Twilight Shore/Wildbend River;n1421:22:Ambermill/Deep Elem Mine/Valgan's Field;d594:3.12;d257:2.39;d255:1.99;d258:2.58;d595:4.09;d260:1.46;d263:1.61;d261:1.22;d259:1.2;d262:2.2;d264:0.96;d302:0.96
I|2450|n1413:138:Southern Barrens/The Dry Hills/Agama'gor;n1436:63:Moonbrook/The Dust Plains/The Dagger Hills;n1421:61:Ambermill/Beren's Peril/Olsen's Farthing;n1437:55:The Green Belt/Bluegill Marsh/Sundown Marsh;n1431:54:Brightwood Grove/Raven Hill Cemetery/Addle's Stead;n1424:54:Azurelode Mine/Durnholde Keep/Nethander Stead;n1440:48:Nightsong Woods/Iris Lake/The Ruins of Stardust;n1442:43:Webwinder Path/Mirkfallon Lake/The Charred Vale;n1439:42:Twilight Vale/Bashal'Aran/Ameth'Aran;n1433:42:Three Corners/Lakeridge Highway/Galardell Valley;n1432:37:;d257:2.3;d255:2.05;d256:2.05;d258:2.56;d596:41.7;d260:1.44;d301:1.34;d261:1.3;d341:12.8;d265:0.96;d592:1.57;d264:0.94
I|2452|n1413:295:Southern Barrens/Lushwater Oasis/The Dry Hills;n1436:121:Longshore/Moonbrook/The Dagger Hills;n1421:118:The Shining Strand/The Decrepit Ferry/Valgan's Field;n1439:95:Twilight Vale/Mist's Edge/Ruins of Mathystra;n1437:95:The Green Belt/Sundown Marsh/Mosshide Fen;n1432:83:Ironband's Excavation Site/The Loch/The Farstrider Lodge;n1440:76:Lake Falathim/Nightsong Woods/The Ruins of Stardust;n1431:76:Brightwood Grove/Raven Hill Cemetery/Vul'Gol Ogre Mound;n1433:71:Three Corners/Lakeridge Highway/Redridge Canyons;n1442:61:Webwinder Path/Windshear Crag/Stonetalon Peak;n1438:22:Lake Al'Ameth/Pools of Arlithrien/Gnarlpine Hold;n1411:17:Thunder Ridge/Drygulch Ravine/Razormane Grounds;d597:15;d598:3.05;d596:41.7;d259:1.38;d260:1.34;d599:1.28;d301:1.24;d263:1.29;d592:1.63;d255:0.96;d265:0.96;d302:0.92
I|2453|v251l,252l,296l,298l,299l,593l;n1413:91:Field of Giants/Blackthorn Ridge/The Dry Hills;n1442:67:Greatwood Vale/The Charred Vale/Windshear Crag;n1440:58:Greenpaw Village/Demon Fall Canyon/Satyrnaar;n1424:52:Hillsbrad Fields/Nethander Stead/Durnholde Keep;n1436:50:Alexston Farmstead/Jangolode Mine/Saldean's Farm;n1437:43:Dun Modr/Ironbeard's Tomb/Menethil Bay;n1433:42:Galardell Valley/Render's Valley/Lakeridge Highway;n1431:36:The Rotting Orchard/Addle's Stead/Vul'Gol Ogre Mound;n1441:34:The Shimmering Flats/Splithoof Crag/The Rustmaul Dig Site;n1443:31:Valley of Spears/Sargeron/Mannoroc Coven;n1439:24:Bashal'Aran/Ameth'Aran/Ruins of Mathystra;n1421:24:Ambermill/Shadowfang Keep/Olsen's Farthing;n1416:24:;d257:2.3;d256:1.89;d258:2.28;d260:1.48;d259:1.32;d301:1.24;d592:1.7;d302:0.92;d265:0.92;d263:1.19;d600:0.98;d601:2.24
I|2454|m171:15
I|2455|v602l,603l;d365:2.02;d307:1.7;d604:1.36;d605:1.33;d606:1.3;d607:1.19;d608:1.81;d609:1.35;d395:0.8;d610:0.78;d611:0.83;d612:0.74;f1426:0.4:;f1429:0.4:;f1420:0.4:;f1421:0.4:;f1438:0.4:;f1412:0.4:;f1411:0.4:Sen'jin Village/Southfury River/Tor'kren Farm;m171:25
I|2457|m171:50
I|2458|m171:50
I|2459|m171:60
I|2589|d367:42.1;d613:41.4;d364:40.8;d614:37.7;d370:37.2;d615:36.5;d616:37.9;d617:34.9;d618:34.6;d619:34;d620:31.1;d611:33.8;d1628:29.3;d776:29.6;d1048:30.8;d1629:28.5;d281:24.4;d2:26.4;d1630:29.9;d1631:30.1;d1632:28.8;d1633:32.6;d8:24.8;d1634:28;d1635:30.1;d12:27.2;d1636:29;d1637:28.2;d1638:26.5;d320:27.5;d1639:32.7;d1640:35.1;d1641:30.9;d1642:18.8;d1643:21.5;d223:25.3;d775:27.2;d1644:24.2;d1645:16.9;d1646:38.6;d1647:18;d1648:34.1;d1649:38.4;d1650:16.8
I|2592|d339:26.4;d621:26.4;d622:26.1;d623:25.1;d624:24.7;d625:24.4;d626:24.3;d627:23.8;d628:23.1;d629:22.9;d372:22.9;d630:24;d685:17.2;d1643:18.4;d1645:15.5;d1651:21.4;d1652:20;d1653:17.5;d1647:21.3;d386:13.9;d1654:22.7;d365:19.3;d1655:12.1
I|2594|v16,19,24,31,34,38,56,118,119,121,124,186,631,632,633,634,635,636,637;d638:75
I|2596|v16,19,24,31,38,56,118,119,121,124,186,631,632,633,634,635,636,637;d638:75
I|2604|v29,195,204,480,482,484,485,486,487,488,490,491,492,493,494,495,497,498,499,500,501,502,503,504,505,506,507,508,509,510,511,512,513,514,515,516,517,518,519,520,524,525,526,527,528,529,530,531,532,533,534,535,536,537,539,541,542,543,545,546,547,548,549,550,551,552,553,554,555,556,557,558,559,560,561,562,563,565,566,567,568,569,571,572,573,574,575,576,577,578,579,581,582,583,584,585,589
I|2605|v195,204,482,486,487,488,490,491,492,495,497,498,499,500,501,502,503,504,506,507,509,510,512,513,516,517,518,519,520,528,529,530,531,532,534,535,536,537,541,542,543,545,546,547,548,549,550,551,552,553,554,555,556,557,560,561,562,563,566,567,573,574,575,578,581,582,583,584,585
I|2672|d639:84.7;d640:82.2;d641:79.6;d642:76.4;d643:74;d644:70.7;d645:68.9;d646:73.2;d647:65.8;d648:36.5;d649:80.7;d650:21.2;d1656:63.3;d1623:63.2;d1657:70.7
I|2673|d651:56;d652:49
I|2674|d317:39.5;d653:37.8;d654:37.7;d655:34.1;d656:31.9;d657:42.6;d658:28.7;d1658:32.5;d1659:41.8
I|2675|d653:41.4;d655:40.2;d317:36.1;d656:34.6;d654:38.2;d659:33.6;d657:44.4;d658:35.2;d1658:30.6;d1659:34.8
I|2677|d267:30.6;d268:29.4;d232:28.1;d231:27.3;d233:26.8;d660:44.6;d391:42.6;d234:31.7;d1615:34.1
I|2678|v29,47,49,51,58,61,69,101,104,106,122,123,165,183,191,195,198,200,204,210,211,215,218,480,481,482,483,484,485,486,489,490,493,494,495,496,505,508,511,514,515,518,519,521,522,524,525,526,527,531,533,534,537,538,539,540,542,544,547,549,558,559,561,563,564,565,568,569,570,571,572,576,577,579,583,584,586,589
I|2686|v28,35,155
I|2692|v47,49,51,58,61,69,101,104,106,122,123,165,183,191,195,198,200,204,210,211,215,218,481,482,483,484,485,486,489,490,495,496,505,508,518,519,521,522,525,526,527,531,533,534,537,538,539,540,542,544,547,549,558,559,561,563,564,565,568,569,570,571,572,576,577,579,583,584,589
I|2723|v16,19,24,31,38,56,118,119,121,124,186,631,632,633,634,635,636,637;d638:75
I|2772|n1417:104:Witherbark Village/Boulder'gor/Boulderfist Hall;n1416:91:Crushridge Hold/Ruins of Alterac/Growless Cave;n1434:89:The Cape of Stranglethorn/Mosh'Ogg Ogre Mound/Kurzen's Compound;n1441:80:Highperch/The Screeching Canyon/Splithoof Crag;n1443:65:Valley of Spears/Kolkar Village/Mannoroc Coven;n1440:56:Nightsong Woods/Demon Fall Canyon/Felfire Hill;n1424:56:Durnholde Keep/Eastern Strand/Dun Garok;n1418:54:Mirage Flats/The Dustbowl/Valley of Fangs;n1413:11:Southern Barrens/Razorfen Downs;n1445:36:Dustwallow Bay/Dreadmurk Shore/The Den of Flame;n1435:36:Misty Valley/Stagalbog/Itharius's Cave;n1446:26:Waterspring Field/The Gaping Chasm/The Noxious Lair;n1431:29:;n1437:22:Baradin Bay/Menethil Bay;d661:1.1;d629:0.94;d662:0.88;d663:0.86;d664:0.71;d665:2.48;d666:1.11;d667:93.3;d668:0.6;d669:1.12;d417:0.6;d670:0.62
I|2775|n1440:161:Nightsong Woods/Demon Fall Canyon/Falfarren River;n1441:146:The Rustmaul Dig Site/Weazel's Crater/Highperch;n1424:138:Durnholde Keep/Azurelode Mine/Hillsbrad Fields;n1417:136:Witherbark Village/Boulder'gor/Boulderfist Hall;n1413:136:Bael Modan/Southern Barrens/Lushwater Oasis;n1416:128:Crushridge Hold/Ruins of Alterac/Growless Cave;n1443:105:Kolkar Village/Sargeron/Valley of Spears;n1434:104:The Cape of Stranglethorn/Mosh'Ogg Ogre Mound/Kurzen's Compound;n1437:81:Raptor Ridge/Excavation Site: Wetlands/Angerfang Encampment;n1431:75:Brightwood Grove/Vul'Gol Ogre Mound/Addle's Stead;n1442:73:The Charred Vale/Stonetalon Peak/Windshear Crag;n1439:52:Twilight Shore/Ruins of Mathystra;n1433:64:;n1421:59:;n1418:54:;n1445:50:;n1432:44:;n1436:37:;n1435:36:;n1446:28:;n1444:21:;n1428:20:;w16-38;d417:0.51;d671:0.24;d672:1.56;d673:0.62
I|2835|n1413:259:Bael Modan/Agama'gor/The Merchant Coast;n1411:162:Thunder Ridge/Razormane Grounds/Drygulch Ravine;n1426:139:Chill Breeze Valley/Gol'Bolar Quarry/The Tundrid Hills;n1429:122:Fargodeep Mine/Jasperlode Mine/Stone Cairn Lake;n1420:113:Nightmare Vale/Venomweb Vale/Whispering Shore;n1439:112:Twilight Shore/Mist's Edge/Twilight Vale;n1436:108:Jangolode Mine/The Dagger Hills/Longshore;n1412:104:Windfury Ridge/The Rolling Plains/The Golden Plains;n1432:102:The Loch/Stonesplinter Valley/Silver Stream Mine;n1421:75:The Skittering Dark/Deep Elem Mine/Beren's Peril;n1440:62:Astranaar/Satyrnaar/Iris Lake;n1442:44:Webwinder Path/Windshear Crag/Mirkfallon Lake;n1433:62:Redridge Canyons;n1431:32:;n1441:31:;n1424:30:;n1437:27:;n1443:20:;d674:45.9;d675:3.65;d9:3.44;d676:3.1;d12:1.71;d398:2;d383:0.95;d677:2.16;d417:0.95;d678:4.22;d679:3.44;d671:0.5
I|2836|n1413:136:Bael Modan/Southern Barrens/The Dry Hills;n1440:113:The Zoram Strand/Thistlefur Village/Maestra's Post;n1424:92:Durnholde Keep/Azurelode Mine/Hillsbrad Fields;n1433:64:Redridge Canyons/Galardell Valley/Lakeridge Highway;n1442:59:Stonetalon Peak/Grimtotem Post/Windshear Crag;n1437:59:Excavation Site: Wetlands/Raptor Ridge/Whelgar's Excavation Site;n1421:59:The Skittering Dark/Deep Elem Mine/Beren's Peril;n1441:57:Splithoof Crag/Windbreak Canyon/The Shimmering Flats;n1439:52:Ruins of Mathystra/Twilight Shore/Mist's Edge;n1416:48:The Headland/Lordamere Lake;n1431:46:Brightwood Grove/Vul'Gol Ogre Mound/Addle's Stead;n1443:41:Kodo Graveyard/Sar'theris Strand/Sargeron;n1436:37:;n1432:36:;n1417:32:;d680:20.8;d681:26.8;d682:42.5;d662:2.85;d629:1.94;d683:42.5;d661:1.09;d684:45.1;d685:1;d686:37.9;d687:0.74;d665:2.66
I|2838|n1417:104:Witherbark Village/Boulder'gor/Boulderfist Hall;n1416:91:Crushridge Hold/Ruins of Alterac/Growless Cave;n1434:89:The Cape of Stranglethorn/Mosh'Ogg Ogre Mound/Kurzen's Compound;n1441:80:Highperch/The Screeching Canyon/Splithoof Crag;n1443:65:Valley of Spears/Kolkar Village/Mannoroc Coven;n1440:56:Nightsong Woods/Demon Fall Canyon/Felfire Hill;n1424:56:Durnholde Keep/Eastern Strand/Dun Garok;n1418:54:Mirage Flats/The Dustbowl/Valley of Fangs;n1413:11:Southern Barrens/Razorfen Downs;n1445:36:Dustwallow Bay/Dreadmurk Shore/The Den of Flame;n1435:36:Misty Valley/Stagalbog/Itharius's Cave;n1446:26:Waterspring Field/The Gaping Chasm/The Noxious Lair;n1431:29:;n1437:22:Baradin Bay/Menethil Bay;d688:27.4;d689:29.5;d690:27.4;d691:31.7;d662:1.47;d661:1.44;d629:1.04;d687:0.92;d685:0.84;d665:2.58
I|2840|m186:1
I|2841|m186:65
I|2842|m186:75
I|2863|m164:40
I|2880|v29,32,47,195,204,480,481,482,483,484,485,486,489,490,493,494,495,496,505,508,511,514,515,518,519,521,522,524,525,526,527,531,533,534,537,538,539,540,542,544,547,549,558,559,561,563,564,565,568,569,570,571,572,576,577,579,583,584,589,692,693,694,695,696,697,698,699,700,701,702,703,704,705,706,707,708,709,710,711,712,713,714,715,716,717,718,719,720,721,722,723,724,725,726,727,728,729,730,731,732,733,734,735,736,737,738,739,740,741,742,743,744,745,746,747,748,749,750;d751:100
I|2886|d274:55.8;d752:46;d272:43.1
I|2894|v28,35,155
I|2924|d753:35.5;d754:29.9;d755:60.6;d756:2.45
I|2934|z2-14;s760:100;s761:100;s762:100;s763:100;s764:100;s765:100;s766:100;s767:100;s768:100;s769:90.2;s770:89;s771:100;d757:7.77;d269:6.08;d279:3.75;d758:1.65;d759:0.88;s266:0;s270:0;s1621:0;s1622:0;s1090:0;s1623:0;s639:0;s272:0;s752:0;s269:0;s640:0;s1624:0;s1625:0;s1660:0;s652:0;s1661:0;s757:0;s295:0;s643:0;s641:0;s1627:0;s1110:0
I|2996|m197:1
I|2997|m197:55
I|3013|v458l,602l,772l,773l;d774:6.03;d775:6.72;d675:2.2;d7:1.52;d278:1.5;d228:1.5;d6:1.46;d776:1.38;d3:1.56;d777:1.52;d778:1.5
I|3030|v15,21,26,30,32,33,39,50,52,53,54,55,57,67,68,73,78,89,94,102,108,112,115,117,120,157,161,166,171,178,180,182,185,187,188,192,206,207,213,216,779,780,781,782,783,784,785,786,787,788,789,790,791,792,793
I|3172|d267:34.6;d231:33.1;d268:32.5;d232:31.2;d233:26.6;d660:49.2;d391:48.8;d234:37.3;d1615:31.4
I|3173|d292:43.5;d794:41;d795:40;d796:44.7;d295:37.1;d797:36.7;d798:71.4;d799:31.1;d1662:36.9
I|3174|d352:49.8;d356:48.3;d355:47.2;d408:46.8;d357:46.1;d407:43;d360:40.5;d361:41.5;d410:34.1;d403:44.8;d411:49;d413:31.2;d415:34.2;d1620:35.4
I|3182|d352:13.3;d351:11;d350:10.8;d357:10.5;d356:9.21;d353:7.77;d355:7.63;d403:11.1;d404:5.85;d407:5.51;d800:4.89;d412:9.54;d408:5.75
I|3355|v251l,296l,297l,298l,299l,593l;n1434:64:The Cape of Stranglethorn/Ruins of Zul'Kunda/Nek'mani Wellspring;n1442:58:Stonetalon Peak/The Charred Vale/Windshear Crag;n1417:51:Drywhisker Gorge/Witherbark Village/Boulder'gor;n1413:34:Blackthorn Ridge/Southern Barrens/Razorfen Downs;n1437:32:Raptor Ridge/Angerfang Encampment/Dun Modr;n1441:31:Highperch/The Shimmering Flats/Camp E'thok;n1424:29:Durnholde Keep/Eastern Strand/Dun Garok;n1431:19:Vul'Gol Ogre Mound/Brightwood Grove/Addle's Stead;n1440:16:Nightsong Woods/Iris Lake/The Shrine of Aessina;n1418:16:Camp Cagg/Dustwind Gulch/The Dustbowl;n1443:11:Kolkar Village/Tethris Aran/Sar'theris Strand;d383:1.42;d417:0.87;d801:20;d802:1.42
I|3356|v251l,296l,297l,298l,299l,593l;n1434:87:Venture Co. Base Camp/The Cape of Stranglethorn/Gurubashi Arena;n1424:66:Azurelode Mine/Hillsbrad Fields/Durnholde Keep;n1437:62:Sundown Marsh/Bluegill Marsh/The Green Belt;n1440:59:Nightsong Woods/Lake Falathim/The Ruins of Ordil'Aran;n1413:53:Southern Barrens/Field of Giants/Blackthorn Ridge;n1442:52:The Charred Vale/Stonetalon Peak/Greatwood Vale;n1416:42:Corrahn's Dagger/Gavin's Naze/Dalaran;n1417:37:Boulder'gor/Go'Shek Farm/Witherbark Village;n1441:32:Mirage Raceway/The Shimmering Flats/The Screeching Canyon;n1431:30:Brightwood Grove/The Rotting Orchard/Addle's Stead;n1445:27:Wyrmbog/The Quagmire/Bluefen;n1443:26:Sar'theris Strand/Scrabblescrew's Camp/Thunder Axe Fortress;n1418:27:;n1435:23:;d447:2.92;d257:2.34;d256:1.86;d258:2.28;d263:0.51;d803:2.72;d804:2.4
I|3357|v251l,296l,297l,298l,299l;n1434:70:Southern Savage Coast/Kal'ai Ruins/Lake Nazferiti;n1445:61:The Quagmire/The Dragonmurk/Wyrmbog;n1437:43:Mosshide Fen/The Green Belt/Sundown Marsh;n1435:39:The Shifting Mire/Itharius's Cave/Sorrowmurk;n1416:26:The Uplands/Chillwind Point/Dalaran;n1440:25:Falfarren River/Nightsong Woods/Southfury River;n1443:23:Magram Village/Mannoroc Coven;n1444:20:The Forgotten Coast/Jademir Lake/The Twin Colossals;n1417:19:Witherbark Village;n1424:15:Tarren Mill;d447:6.37;d260:1.57;d805:1.36;d261:1.32;d383:1.28;d594:1.18;d265:0.98;d302:0.94;d417:1.13;d601:2.36;d806:1.33;d600:0.88
I|3358|v299l;n1434:82:The Cape of Stranglethorn/Southern Savage Coast/Balia'mah Ruins;n1444:58:Lower Wilds/The Forgotten Coast/Ruins of Isildien;n1445:45:The Quagmire/The Dragonmurk/Wyrmbog;n1417:37:Witherbark Village/Dabyrie's Farmstead/Thoradin's Wall;n1435:33:The Shifting Mire/Pool of Tears/Sorrowmurk;n1416:27:The Uplands/Strahnbrad/Dandred's Fold;n1447:18:Bitter Reaches/Bear's Head/Ruins of Eldarath;n1418:16:Camp Wurg/Apocryphan's Rest/The Dustbowl;n1425:12:Agol'watha/Shaol'watha/Skulk Rock;d447:3.35;d260:1.54;d259:1.34;d261:1.24;d265:1;d264:0.92;d807:1.47;d806:1.32;d601:2.18;d600:0.86;d808:0.94;d809:1.82
I|3369|n1443:21:Kodo Graveyard/Kolkar Village;n1431:16:Raven Hill Cemetery/Tranquil Gardens Cemetery/Forlorn Rowe;n1437:9:Ironbeard's Tomb/Dragonmaw Gates;n2652:7:;d810:0.18;d811:0.16;d812:0.56
I|3371|v29,47,207,251,252,253,296,298,323,324,325,329,458,480,481,482,483,484,485,486,489,490,493,494,495,496,505,508,511,514,515,518,519,521,522,524,525,526,527,531,533,534,537,538,539,540,542,544,547,549,558,559,561,563,564,565,568,569,570,571,572,576,577,579,583,584,586,589,602,813,814,815,816,817,818,819,820,821,822,823,824,825,826,827,828,829,830,831,832,833,834,835,836,837,838,839,840,841,842,843,844,845,846,847,848,849,850,851,852,853,854,855,856
I|3372|v47,207,251,252,253,296,298,323,324,325,329,458,481,483,484,485,486,489,495,496,505,508,518,521,522,525,526,527,533,534,537,538,539,540,542,544,547,549,558,559,561,563,564,565,568,569,570,571,572,576,577,579,586,589,602,813,814,815,816,817,818,819,820,821,822,823,824,825,826,827,828,829,830,831,832,833,834,835,836,837,838,839,840,841,842,843,844,845,846,847,848,849,850,851,852,853,854,855
I|3383|m171:90
I|3385|v322l,325l,326l,327l,329l,330l,458l,593l,817l,818l,820l,846l,848l,849l;d857:2.58;d858:2.78;d859:1.73;d860:1.5;d861:1.38;d862:0.98;d863:1.45;d378:0.87;d864:0.82;d455:0.82;d865:0.8;d383:0.78;f1436:0.5:;f1413:0.5:The Sludge Fen/The Forgotten Pools/Lushwater Oasis;f1439:0.5:Ruins of Mathystra/Cliffspring Falls/Grove of the Ancients;f1442:0.5:Cragpool Lake/Blackwolf River;f1453:0.5:;f1454:0.5:;f1456:0.5:;f1457:0.5:;m171:120
I|3389|m171:130
I|3390|m171:140
I|3391|m171:150
I|3404|d866:38.8;d867:37.3;d868:37.2;d869:42.7;d870:26.4;d871:36.7;d872:33.5;d873:42.2;d874:35.5;d875:27.5;d876:32.7;d877:40.7
I|3466|v32,47,195,204,483,484,485,486,489,495,496,505,508,518,525,526,527,533,534,537,538,539,540,542,544,547,549,558,559,561,563,564,565,568,569,571,572,576,577,579,589,692,693,694,695,696,697,698,699,700,701,702,703,704,705,706,707,708,709,710,711,712,713,714,715,716,717,718,719,720,721,722,723,724,725,726,727,728,729,730,731,732,733,734,735,736,737,738,739,740,741,742,743,744,745,746,747,748,749,750;d751:100
I|3470|m164:25
I|3478|m164:50
I|3486|m164:100
I|3575|m186:125
I|3577|m186:155
I|3667|d878:65.9;d879:62;d880:58;d881:54.2;d882:46.8;d883:44.3;d884:42.2;d885:51.7;d756:37.3;d1663:44.2
I|3685|d886:50.5;d887:49.7;d888:54.8;d459:44.6;d473:39.8;d889:45.9;d479:47.4
I|3712|d890:44.1;d891:42.5;d892:42.3;d893:42.1;d894:36;d895:31.4;d474:27.2;d896:42;d897:25.7;d470:24.5;d898:46.7;d899:39.4
I|3713|v47,49,51,58,61,69,101,104,106,122,123,165,183,191,195,198,200,204,210,211,215,218,483,484,485,486,489,495,496,505,508,518,525,526,527,533,534,537,538,539,540,542,544,547,549,558,559,561,563,564,565,568,569,571,572,576,577,579,586,589
I|3730|d900:40.5;d901:40.3;d902:38;d903:35.4;d904:33.6;d905:40.3
I|3731|d906:60.5;d907:55.2;d908:50.2;d909:33.3
I|3818|n1445:34:The Dragonmurk/The Quagmire/Witch Hill;n1434:27:The Cape of Stranglethorn/Mistvale Valley/Crystalvein Mine;n1417:23:Circle of East Binding/Circle of Inner Binding/Northfold Manor;n1416:20:Dandred's Fold/The Uplands/Strahnbrad;n1435:18:The Shifting Mire/Itharius's Cave/Misty Valley;n1418:12:Dustwind Gulch/Valley of Fangs/Camp Boff;n1425:11:Valorwind Lake/Skulk Rock/Shadra'Alor;d447:7.59;d806:3.9;d260:1.33;d259:1.18;d261:1.18;d264:0.98;d265:0.9;d808:1.08;d600:0.91;d601:2.12;d807:0.94;d809:1.8
I|3819|n1416:25:Ruins of Alterac/Growless Cave/Crushridge Hold;d260:1.57;d301:1.32;d261:1.3;d264:0.94;d265:0.92;d806:1.51;d600:0.98;d601:2.1;d808:1;d807:0.84;d809:1.76;d910:1.92
I|3820|n1434:94:Wild Shore/Southern Savage Coast/The Vile Reef;n1437:82:Baradin Bay/Menethil Bay/The Lost Fleet;n1439:69:Mist's Edge/Twilight Shore/The Long Wash;n1440:53:The Zoram Strand/Nightsong Woods/Falfarren River;n1424:46:Eastern Strand/Western Strand/Purgation Isle;n1413:46:The Merchant Coast/Fray Island/Ratchet;n1436:43:Longshore/Westfall Lighthouse;n1443:36:Sar'theris Strand/Ethel Rethor/Shadowprey Village;n1425:27:The Overlook Cliffs/Revantusk Village;n1421:26:North Tide's Run/Lordamere Lake/The Dawning Isles;n1444:21:The Forgotten Coast/Isle of Dread/Ruins of Solarsal;n1445:17:Dreadmurk Shore/Dustwallow Bay/Tidefury Cove;n1435:23:;d608:2.43;d911:1.37;d259:1.24;d264:0.92;d302:0.92;d600:0.98;d808:1.04;d601:2.16;d809:1.86;d807:0.83;d910:2.32;d912:0.58
I|3821|n1434:98:The Cape of Stranglethorn/Ruins of Zul'Mamwe/Gurubashi Arena;n1444:81:The Twin Colossals/Ruins of Isildien/Gordunni Outpost;n1417:50:Hammerfall/Thoradin's Wall/Drywhisker Gorge;n1445:46:Beezil's Wreck/The Quagmire/Dreadmurk Shore;n1416:38:Ruins of Alterac/The Uplands/Gallows' Corner;n1435:35:Stagalbog/Itharius's Cave/Misty Valley;n1425:28:The Overlook Cliffs/Shadra'Alor/The Altar of Zul;n1418:16:Camp Cagg/The Dustbowl/Valley of Fangs;n1447:8:Southfury River/Haldarr Encampment;d301:1.32;d259:1.18;d265:0.98;d264:0.9;d600:0.95;d601:2.12;d807:0.9;d808:0.92;d809:1.74;d910:2.06;d913:1.6;d914:27.3
I|3823|m171:165
I|3824|m171:165
I|3827|v571l,817l,818l,820l,821l,838l,915l;d260:0.98;d450:0.81;d452:0.81;d916:0.87;d454:0.8;d917:0.76;d918:0.74;d919:0.77;d920:0.8;d417:1.31;d921:0.72;d922:0.71;f1435:0.7:;f1445:0.7:;f1434:0.7:;f1417:0.7:;f1443:0.7:;f1416:0.7:;f1441:0.7:;f1437:0.5:;f1433:0.5:;f1424:0.5:;m171:160
I|3829|d923:0.00617;d924:0.00585;d925:0.0127;m171:200
I|3858|n1425:87:Jintha'Alor/Skulk Rock/The Overlook Cliffs;n1443:73:Valley of Spears/Mannoroc Coven/Magram Village;n1446:63:The Noxious Lair/The Gaping Chasm/Sandsorrow Watch;n1418:51:Camp Cagg/Mirage Flats/Camp Boff;n1444:50:The Writhing Deep/Isle of Dread/The Twin Colossals;n1427:42:Firewatch Ridge/The Cauldron/The Sea of Cinders;n1447:39:Bitter Reaches/Bear's Head/The Shattered Strand;n1434:37:The Cape of Stranglethorn/Ruins of Zul'Mamwe/Wild Shore;n1428:35:Dreadmaul Rock/Terror Wing Path/Ruins of Thaurissan;n1435:33:Pool of Tears/The Shifting Mire/Stagalbog;n1445:24:Wyrmbog/The Dragonmurk/The Den of Flame;n1449:23:Lakkari Tar Pits/The Marshlands/Terror Run;n1417:33:;n1422:31:Hearthglen;n1448:31:;n1419:29:;n1416:27:;n1452:20:
I|3859|m186:165
I|3860|m186:175
I|3864|n1443:138:Valley of Spears/Sar'theris Strand/Mannoroc Coven;n1417:136:;n1434:126:The Cape of Stranglethorn/Ruins of Zul'Mamwe/Gurubashi Arena;n1416:107:;n1418:105:;n1425:100:;n1441:97:;n1446:89:;n1444:69:The Writhing Deep;n1435:64:;n1445:60:;n1413:11:;n1424:54:;n1440:53:;n1427:47:;n1447:39:Ruins of Eldarath/Ursolan/Ravencrest Monument;n1428:38:;n1422:37:;n1448:32:Irontree Woods/Talonbranch Glade/Morlos'Aran;n1419:30:;n1431:29:;n1442:28:;n1437:24:;n1449:23:;n1452:20:;d926:0.52;d668:0.5;d927:0.63;d419:0.5;d928:0.589;d929:0.52;d930:0.596;d931:1.14;d932:0.811;d933:0.527;d934:0.671;d935:0.565
I|4096|d936:43.2;d937:41.4;d938:34.5;d939:15.7;d940:14.8;d1664:18.6
I|4231|m165:30
I|4232|z18-34;s471:20;s479:5.94;s888:6.54;s941:5.57;s942:5.41;s909:5.09;s475:5.04;s477:5.03;s345:5.01;s476:5.01;s903:4.97;s331:4.95;d476:1.2;d401:0.88;s401:0
I|4233|m165:75
I|4234|v299l;z28-44;s350:100;s946:78.1;s878:78;s879:78;s882:77;s947:76.9;s663:76.9;s937:76.9;s948:76.8;s949:76.7;s944:75.6;s950:77.1;d943:7.62;d944:4.79;d273:2.28;d945:3.72;m165:125;s1422:0;s401:0;s1011:0
I|4235|z28-44;s951:8.7;s952:5;s953:5;s954:4.45;s955:4.09;s956:3.79;s459:3.62;s468:3.48;s957:3.84;s958:3.21;s959:3.21;s944:3.21
I|4236|m165:125
I|4243|m165:60
I|4246|m165:55
I|4255|m165:130
I|4265|m165:125
I|4289|v29,47,195,204,299,480,481,482,483,484,485,486,489,490,493,494,495,496,502,503,504,505,506,507,508,509,510,511,514,515,517,518,519,521,522,523,524,525,526,527,528,531,532,533,534,536,537,538,539,540,541,542,544,545,546,547,548,549,554,555,556,558,559,560,561,563,564,565,567,568,569,570,571,572,573,574,575,576,577,579,580,581,583,584,585,586,587,588,589,590,591
I|4291|v47,195,204,483,484,485,486,487,488,489,491,492,495,496,497,498,499,500,501,502,503,504,505,506,507,508,509,510,512,513,516,517,518,520,525,526,527,528,529,530,532,533,534,535,536,537,538,539,540,541,542,543,544,545,546,547,548,549,550,551,552,553,554,555,556,557,558,559,560,561,562,563,564,565,566,567,568,569,571,572,573,574,575,576,577,578,579,581,582,585,586,589
I|4304|v299l;z38-60;s964:77.8;s965:77.2;s893:77;s966:76.8;s894:76.8;s967:76.6;s968:75.9;s969:75.7;s940:75.5;s970:71.7;s971:70.8;s871:100;d938:2.53;d960:2.53;d961:2.5;d962:37.5;d963:1.02;m165:175;s1023:0;s1312:0;s1011:0;s1665:0
I|4305|m197:100
I|4306|d862:37.3;d972:36.7;d447:33.4;d973:32.2;d455:31.9;d974:31.1;d449:30.8;d975:30.6;d445:33.1;d976:30;d977:30;d978:29.8;d859:26;d1666:30.5;d1667:29.4
I|4337|d979:23.2;d980:18.9;d981:19;d982:16.6;d983:15.7;d984:15.6;d985:15.2;d986:14.5;d987:16.5;d988:22.4;d989:12.5;d990:12.1;d1404:10.2;d1403:9.81
I|4338|d427:41.7;d991:38;d432:37;d992:36.8;d993:35.6;d994:35;d995:35;d996:34.8;d429:32.4;d997:31.2;d998:31.6;d999:31.9;d1668:24.5;d1669:29
I|4339|m197:140
I|4340|v195,204,484,485,486,487,488,491,492,495,497,498,499,500,501,502,503,504,505,506,507,508,509,510,512,513,516,517,518,520,525,526,527,528,529,530,532,533,534,535,536,539,541,542,543,545,546,547,548,549,550,551,552,553,554,555,556,557,558,559,560,561,562,563,565,566,567,568,569,571,572,573,574,575,576,577,578,579,581,582,585,589
I|4341|v195,204,484,485,486,487,488,491,492,495,497,498,499,500,501,502,503,504,505,506,507,508,509,510,512,513,516,517,518,520,525,526,527,528,529,530,532,533,534,535,536,539,541,542,543,545,546,547,548,549,550,551,552,553,554,555,556,557,558,559,560,561,562,563,565,566,567,568,569,571,572,573,574,575,576,577,578,579,581,582,585,589
I|4342|v195,204,484,485,486,487,488,491,492,495,497,498,499,500,501,502,503,504,505,506,507,508,509,510,512,513,516,517,518,520,525,526,527,528,529,530,532,533,534,535,536,539,541,542,543,545,546,547,548,549,550,551,552,553,554,555,556,557,558,559,560,561,562,563,565,566,567,568,569,571,572,573,574,575,576,577,578,579,581,582,585,589
I|4357|v32l,195l,204l,695l,696l,697l,698l,699l,700l,701l,706l,711l,713l,718l,719l,722l,726l,729l,730l,733l,734l,736l,738l,741l,750l;m202:1
I|4359|d305:3.56;d304:2.12;d1000:5.22;d309:2.09;d1001:3.3;m202:30;d1618:2.1;d927:2.69
I|4360|m202:30
I|4361|v695l,697l,698l,700l,701l,711l,718l,719l,726l,729l,730l,733l,734l,736l,738l,741l;d305:5.16;d927:3.6;d1000:1.52;d309:1.28;d1001:1.62;m202:50;d1618:2.12
I|4363|v32l,695l,696l,697l,698l,700l,701l,711l,718l,726l,729l,730l,733l,734l,736l,741l;d305:2.26;d304:1.42;d1002:2.13;d1000:1.75;d309:1.25;d1001:2.18;d441:2.32;d1003:2.58;d1004:2.9;m202:65
I|4364|v32l,195l,204l,695l,696l,697l,698l,699l,700l,701l,706l,711l,713l,718l,719l,722l,726l,729l,730l,733l,734l,736l,738l,741l,750l;d1000:6.89;d309:3.31;d674:5.09;d1002:2.24;d1001:4.13;d1005:5.26;d441:4.06;d1004:6.3;d1003:4.22;m202:75
I|4368|m202:100
I|4371|v695l,697l,698l,700l,701l,713l,718l,726l,729l,730l,733l,734l,736l,738l,741l;d1002:1.8;d441:1.98;d310:0.87;d1006:1.68;d1003:1.72;m202:105
I|4375|d333:0.0137;d1007:0.0105;m202:125
I|4377|d1008:5.17;d1009:3.79;d1002:4.18;d310:4.39;d441:4.29;d1006:4.24;d1003:4.65;m202:125
I|4380|m202:140
I|4382|v695l,697l,698l,700l,701l,711l,718l,719l,722l,726l,730l,733l,734l,736l,738l,741l;d1002:1.03;d1009:0.71;d1008:0.75;d310:0.829;d441:1.27;d1010:1.84;d1003:1.36;m202:145
I|4385|m202:150
I|4387|d1008:2.75;d1009:1.69;m202:160
I|4389|v695l,697l,698l,700l,701l,711l,718l,726l,729l,730l,733l,734l,736l,741l;d1008:0.189;d1009:0.158;m202:170
I|4394|m202:190
I|4397|m202:200
I|4399|v32,47,195,204,483,484,485,486,489,495,496,505,508,518,525,526,527,533,534,537,538,539,540,542,544,547,549,558,559,561,563,564,565,568,569,571,572,576,577,579,586,589,695,696,697,698,699,700,701,706,711,713,718,719,722,726,729,730,733,734,736,737,738,741,750
I|4400|v32,47,195,204,483,484,485,486,489,495,496,505,508,518,525,526,527,533,534,537,538,539,540,542,544,547,549,558,559,561,563,564,565,568,569,571,572,576,577,579,586,589,695,696,697,698,699,700,701,706,711,713,718,719,722,726,729,730,733,734,736,737,738,741,750
I|4402|d1011:14.4;d1012:12.9;d1013:7.28;d1014:13.2;d385:4.42;d1015:5.43;d1016:10.4;d1017:6.06;d1018:12.6;d1019:15.3;d1020:3.57;d1021:5.63
I|4404|v32l,695l,697l,698l,700l,701l,718l,726l,729l,730l,733l,734l,736l,741l;m202:90
I|4405|d363:0.02;d240:0.02;d1004:0.48;m202:60
I|4407|m202:180
I|4461|d1022:52.3;d943:51.6;d1023:38.7;d887:38.1;d459:36.9;d473:31.7;d1024:31.9;d1154:45.5
I|4470|v13,15,20,21,22,26,29,30,32,33,35,36,37,39,41,42,47,49,50,51,52,53,54,55,57,58,60,61,64,65,67,68,69,71,72,73,76,78,89,90,91,94,96,101,102,104,106,108,112,115,117,120,123,157,161,165,166,171,178,180,182,183,185,187,188,191,192,195,197,198,200,201,203,204,206,207,210,211,213,215,216,218,1025,1026,1027,1028,1029,1030,1031,1032,1033,1034,1035,1036
I|4536|v21,47,49,51,58,61,69,85,88,98,100,101,103,104,106,123,127,134,150,153l,165,183,186,191,195,198,200,204,210,211,214,215,218,480,486,494,514,515,518,524,534,537,547,561,563,583,584,1037,1038,1039,1040,1041,1042,1043,1044;d1045:12.5;d224:12.1;d1046:30.2;d1047:10.8;d3:8.76;d1048:7.59;d1049:11.5;d1050:6.02;d227:5.98;d1051:8.38
I|4589|d1052:32.9;d1053:21.9;d1054:8.36;d963:42.9;d1055:40.2
I|4603|v127l,132l,144l,145l,160l,167l,176l,190l,209l,212l,220l,1056l,1057l,1058l,1059l,1060l,1061l,1062l,1063l,1064l,1065l,1066l;d894:11.5;d891:10.6;d893:10.3;d1067:8.47;d1068:6.51;d1069:6.23;d1070:5.17;d1071:10.6;d435:5.02;d1072:4.64;d1073:4.46;d1074:9.98;f1446:25.3:;f1447:25.3:Temple of Arkkoran/The Shattered Strand/Tower of Eldara;f1434:20:Booty Bay/Wild Shore/The Vile Reef;f1417:20:Faldir's Cove/The Drowned Reef;f1445:20:Theramore Isle/Dustwallow Bay/Tidefury Cove;f1435:20:Stagalbog/The Forbidding Sea;f1443:20:The Veiled Sea/Ethel Rethor/Ranazjar Isle
I|4605|v52,107,109,126,138,140,163,164,170,171,186,202,208,1075,1076,1077,1078,1079;d1080:30.3;d1081:6.73;d1082:6.7;d1083:6.85;d617:3.46;d1084:5.06;d417:1.89
I|4611|n1434:73:The Vile Reef
I|4625|n1446:79:Abyssal Sands/Waterspring Field/Sandsorrow Watch;n1427:70:The Cauldron/Firewatch Ridge/The Sea of Cinders;n1419:20:The Dark Portal/Serpent's Coil/Dreadmaul Hold;n1418:17:The Dustbowl/Mirage Flats/Camp Wurg;d261:1.32;d805:1.24;d264:0.94;d265:0.92;d807:1.06;d600:0.96;d601:2.16;d808:1.02;d809:1.7;d910:2.38;d913:1.72;d914:18.2
I|4655|n1434:73:The Vile Reef;d1085:18.9;d1086:0.0761
I|5051|d1087:50
I|5082|d1088:44.1;d1089:44.2;d1090:54.6;d1091:55.7
I|5116|d1092:29.9;d872:25;d874:27.2;d811:23.9;d334:11.9;d875:16.2;d1093:11.5;d868:11.4;d237:24;d876:26.1;d238:21.9;d1094:4.98;d1670:28.3
I|5373|d1095:12.1
I|5465|d410:60.6;d1096:50.6;d413:66.3;d1097:48.3;d415:63.3;d1098:64;d414:34.8;d1099:43.9;d1100:47;d1101:37.5;d1102:52.5;d409:39.3;d1671:60.8;d1620:68.8
I|5466|d1103:62.3;d1104:58.3;d1672:49.1
I|5467|d1088:32.3;d1089:46.5;d1090:42;d1091:45.4
I|5468|d1105:43.5;d912:53.4;d608:45.6;d1106:53.4;d1107:53.4
I|5469|d1108:57.1;d290:41.2;d1109:40.3;d463:38;d1110:36.3;d466:31
I|5470|d289:56.7;d294:50.2;d1111:44.1;d671:58.1
I|5471|d1112:55.4;d291:46.3;d478:44.5;d1113:42.5;d1114:45.5;d1115:37.7;d1116:33.8;d1117:35.6
I|5498|d616:2.98;d1118:2.91;d1119:42.5;d1120:0.74;d1121:24.1;b462:2.48:Small Barnacled Clam;b1122:2.79:Small Barnacled Clam;b1123:2.18:Small Barnacled Clam;b656:2.12:Small Barnacled Clam;b653:2.12:Small Barnacled Clam;b1124:2.03:Small Barnacled Clam;b474:2.24:Thick-shelled Clam;b382:2.19:Thick-shelled Clam;b239:1.87:Thick-shelled Clam;b1128:2.01:Thick-shelled Clam;b336:1.65:Thick-shelled Clam;b1120:1.52:Thick-shelled Clam;b1132:1.05:Big-mouth Clam;b1133:0.972:Big-mouth Clam;b1134:0.952:Big-mouth Clam;b892:0.839:Big-mouth Clam;b893:0.805:Big-mouth Clam;b894:0.773:Big-mouth Clam
I|5500|d1139:0.32;d417:0.248;d1140:25;d1141:2.38;d1085:1.57;b474:1.34:Thick-shelled Clam;b382:1.31:Thick-shelled Clam;b239:1.12:Thick-shelled Clam;b1128:1.21:Thick-shelled Clam;b336:0.991:Thick-shelled Clam;b1120:0.913:Thick-shelled Clam;b1132:1.58:Big-mouth Clam;b1133:1.46:Big-mouth Clam;b1134:1.43:Big-mouth Clam;b892:1.26:Big-mouth Clam;b893:1.21:Big-mouth Clam;b894:1.16:Big-mouth Clam
I|5503|n1439:41:Twilight Shore/Mist's Edge/The Long Wash;d654:2.88;d317:2.52;d655:2.54;d657:1.92;d656:1.21;d653:1.06;d1142:74.3;d1143:2.36;d596:8.3;d1144:63.1;b462:49.6:Small Barnacled Clam;b1122:55.7:Small Barnacled Clam;b1123:43.6:Small Barnacled Clam;b656:42.4:Small Barnacled Clam;b653:42.4:Small Barnacled Clam;b1124:40.6:Small Barnacled Clam
I|5504|n1437:23:Baradin Bay/Menethil Bay/The Lost Fleet;d474:2.22;d239:1.88;d243:1.42;d1145:1.76;d1128:1.66;d1120:3.68;d1146:3.62;d1129:1.54;d1147:24.9;d1130:1.3;d1148:34.9;d1131:1.04;b474:44.8:Thick-shelled Clam;b382:43.8:Thick-shelled Clam;b239:37.3:Thick-shelled Clam;b1128:40.2:Thick-shelled Clam;b336:33:Thick-shelled Clam;b1120:30.4:Thick-shelled Clam
I|5507|m202:135
I|5633|m171:175
I|5635|d344:9.81;d472:9.15;d1149:8.8;d1150:13.2;d1093:7.24;d1151:7.9;d343:6.53;d908:8.8;d941:6.33;d888:7.17;d1152:5.84;d901:5.73;d345:6.22
I|5637|d1153:28.7;d949:11.9;d936:9.92;d1132:9.68;d663:8.77;d1154:7.97;d989:7.08;d958:6.49;d937:6.05;d1155:4.91;d1156:6.24;d938:4.47
I|5784|d336:21.8;d243:18.2;d247:18.2;d246:16.5;d242:16.4;d1157:15.7;d1127:14.7;d241:14.4;d1158:13.5;d248:16.6;d249:21.8;d250:20.5;d1673:19.3;d609:17.4
I|5785|d1159:13.7;d454:13.2;d1160:10.4;d1161:8.43;d382:4.93;d384:4.29
I|5966|m165:165
I|6037|m186:230
I|6048|m171:135
I|6217|v29,47,480,481,482,483,484,485,486,489,490,493,494,495,496,505,508,511,514,515,518,519,521,522,524,525,526,527,531,533,534,537,538,539,540,542,544,547,549,558,559,561,563,564,565,568,569,570,571,572,576,577,579,583,584,589,839,1025,1027,1028,1029,1030,1031,1032,1033,1034,1035,1036;m164:1
I|6260|v29,195,204,480,482,486,487,488,490,491,492,493,494,495,497,498,499,500,501,502,503,504,506,507,509,510,511,512,513,514,515,516,517,518,519,520,524,528,529,530,531,532,534,535,536,537,541,542,543,545,546,547,548,549,550,551,552,553,554,555,556,557,560,561,562,563,566,567,573,574,575,578,581,582,583,584,585
I|6261|v195,204,487,488,491,492,497,498,499,500,501,502,503,504,506,507,509,510,512,513,516,517,520,528,529,530,532,535,536,541,543,545,546,548,550,551,552,553,554,555,556,557,560,562,566,567,573,574,575,578,581,582,585
I|6289|v127l,132l,144l,145l,160l,167l,176l,190l,209l,212l,220l,1056l,1057l,1058l,1059l,1060l,1061l,1062l,1063l,1064l,1065l,1066l;d245:7.23;d1162:6.96;d363:6.48;d1163:6.16;d1164:5.79;d241:5.37;d1165:5.16;d248:3.75;d1126:2.9;f1436:50:;f1453:50:;f1454:50:;f1456:50:;f1457:50:;f1413:50:Dreadmist Peak/Southfury River/Southern Barrens;f1426:40:;f1429:40:;f1438:40:;f1412:40:;d1674:4.21;d1675:3.58;d609:2.97
I|6291|f1426:58.8:;f1429:58.8:;f1438:58.8:;f1412:58.8:;f1411:58.8:Sen'jin Village/Southfury River/Tor'kren Farm;f1436:18:;f1439:18:Ruins of Mathystra/Cliffspring Falls/Grove of the Ancients;f1453:18:;f1454:18:;f1456:18:
I|6303|v127l,132l,144l,145l,160l,167l,176l,190l,209l,212l,220l,1056l,1057l,1058l,1059l,1060l,1062l,1063l,1064l,1065l,1066l;d1166:9.29;d1167:8.12;d5:8.03;d278:6.53;d1168:5.69;d276:5.63;f1411:98:;f1420:98:The North Coast/Whispering Shore;f1438:98:Rut'theran Village;f1413:33.5:;f1436:33.5:Longshore/Westfall Lighthouse;f1421:33.5:The Skittering Dark/North Tide's Run/South Tide's Run;f1439:18.5:;d1676:7.61
I|6308|v127l,132l,144l,145l,160l,167l,176l,190l,209l,212l,220l,1056l,1057l,1058l,1059l,1060l,1062l,1063l,1064l,1065l,1066l;d470:13;d1169:15.5;d474:10.1;d239:6.42;d1120:17.4;d1170:5.27;d1171:4.67;d336:4.31;d1145:4.43;d1128:3.36;d1130:11.8;d1131:4.36;f1437:63.4:;f1433:63.4:;f1424:63.4:;f1440:63.4:;f1442:63.4:Cragpool Lake/Blackwolf River;f1431:63.4:;f1435:40:;f1445:40:;f1434:40:;f1417:40:
I|6317|d1172:49.4;f1432:25:
I|6338|m164:75
I|6358|n1434:73:The Savage Coast/Southern Savage Coast/Wild Shore;n1439:46:Mist's Edge/Twilight Shore/The Long Wash;n1421:35:North Tide's Run/Lordamere Lake/The Shining Strand;n1446:27:Steamwheedle Port/Lost Rigger Cove/Wavestrider Beach;n1437:26:Baradin Bay/Menethil Harbor/The Lost Fleet;n1413:26:The Merchant Coast/Northwatch Hold/Ratchet;n1445:25:Dreadmurk Shore;n1444:24:The Forgotten Coast;n1424:24:Eastern Strand/Western Strand/Southshore;n1436:22:Longshore/Westfall Lighthouse;n1443:21:Sar'theris Strand/Ethel Rethor/Shadowprey Village;n1417:5:Faldir's Cove;f1437:25:Menethil Harbor/Baradin Bay/Menethil Bay;f1424:25:Southshore/Eastern Strand/Western Strand;f1440:25:The Zoram Strand;f1413:15:;f1436:15:Longshore/Westfall Lighthouse;f1421:15:The Skittering Dark/North Tide's Run/South Tide's Run;f1434:12:Booty Bay/Wild Shore/The Vile Reef;f1417:12:Faldir's Cove/The Drowned Reef;f1445:12:Theramore Isle/Dustwallow Bay/Tidefury Cove;f1435:12:Stagalbog/The Forbidding Sea
I|6359|n1434:73:The Savage Coast/Southern Savage Coast/Wild Shore;n1446:27:Steamwheedle Port/Lost Rigger Cove/Wavestrider Beach;n1437:26:Baradin Bay/Menethil Harbor/The Lost Fleet;n1445:25:Dreadmurk Shore;n1444:24:The Forgotten Coast;n1424:24:Eastern Strand/Western Strand/Southshore;n1443:21:Sar'theris Strand/Ethel Rethor/Shadowprey Village;n1447:17:Southridge Beach/The Shattered Strand/Bay of Storms;n1442:14:Blackwolf River/Cragpool Lake;n1417:5:Faldir's Cove;f1437:15:Menethil Harbor/Baradin Bay/Menethil Bay;f1424:15:Southshore/Eastern Strand/Western Strand;f1440:15:The Zoram Strand;f1434:12:Booty Bay/Wild Shore/The Vile Reef;f1417:12:Faldir's Cove/The Drowned Reef;f1445:12:Theramore Isle/Dustwallow Bay/Tidefury Cove;f1435:12:Stagalbog/The Forbidding Sea;f1443:12:The Veiled Sea/Ethel Rethor/Ranazjar Isle;f1446:10:;f1447:10:Temple of Arkkoran/The Shattered Strand/Tower of Eldara
I|6361|d1172:14.8;d1105:14.7;d1123:14.6;d1122:15.8;d1124:8.35;d608:12.8;d912:11.6;d1106:11.6;d1173:23.1;d1107:11.6;d1174:7.71;f1437:58.8:Menethil Harbor/Baradin Bay/Menethil Bay;f1424:58.8:Southshore/Eastern Strand/Western Strand;f1440:58.8:The Zoram Strand;f1413:50:;f1436:50:Longshore/Westfall Lighthouse;f1421:50:The Skittering Dark/North Tide's Run/South Tide's Run;f1439:40:;d462:11.9
I|6362|v127l,132l,144l,145l,160l,167l,176l,190l,209l,212l,220l,1056l,1057l,1058l,1059l,1060l,1062l,1063l,1064l,1065l,1066l;d1133:19.5;d1132:16.8;d897:10.1;d1161:8.5;d1175:6.2;d918:4.62;d1176:5.19;d921:3.77;d916:3.77;d1177:6.09;d1178:9.25;d1179:33.3;f1434:55.2:Booty Bay/Wild Shore/The Vile Reef;f1417:55.2:Faldir's Cove/The Drowned Reef;f1445:55.2:Theramore Isle/Dustwallow Bay/Tidefury Cove;f1435:55.2:Stagalbog/The Forbidding Sea;f1443:55.2:The Veiled Sea/Ethel Rethor/Ranazjar Isle;f1446:10:;f1447:10:Temple of Arkkoran/The Shattered Strand/Tower of Eldara
I|6370|m171:80
I|6371|m171:130
I|6452|m129:80
I|6453|m129:130
I|6470|s1180:11.2;s1181:9.08;d1084:7.29;d754:7.05
I|6471|s1182:4.19;s1181:4.88;d1084:1.9;d754:1.84
I|6522|n1413:16:Lushwater Oasis/The Stagnant Oasis/The Forgotten Pools;f1413:30:The Forgotten Pools/Lushwater Oasis/The Stagnant Oasis
I|6530|v47,195,204,481,482,483,484,485,486,489,490,495,496,505,508,518,519,521,522,525,526,527,531,533,534,537,538,539,540,542,544,547,549,558,559,561,563,564,565,568,569,570,571,572,576,577,579,583,584,586,589,1056,1057,1059,1060,1065,1066,1183,1184,1185,1186,1187,1188,1189,1190,1191,1192,1193,1194,1195,1196,1197,1198,1199,1200;d1201:30.6;d1202:30.1;d1203:26.3;d1204:29.5;d1205:26;d1206:23.7;d1207:23.4;d1208:21.8;d379:18;d1209:17.2;d1210:44;d1211:41.8
I|6662|m171:90
I|6889|d1212:66.3;d1213:59.1;d235:58.5;d371:56.7;d1214:55.8;d349:60.8;d236:49.3;d1215:54.9;d1216:47.4;d1217:59;d1218:35.8;d1108:11.7;d1677:50.2;d1678:60.1
I|7067|d1219:9.06;d1220:8.43;d926:10.7;d1221:8.9;d689:7.65;d1222:6.32;d1223:6.93;d1224:4.54;d1225:6.5;d691:7.76;d1226:5.2;d1227:4.53
I|7068|d1228:16.9;d1229:9.65;d1230:16.6;d1231:8.39;d1232:6.19;d1233:11.7;d1234:10;d1235:1.74;d1236:5.92;d1237:3.61;d1238:2.68;m171:300
I|7069|d668:67;d416:64;d1239:29.2;d419:67.5;d1240:17;d1241:15.8;d1242:10.4;d399:2.91;d929:22.2
I|7070|n1447:6:Bay of Storms/Hetaera's Clutch/The Shattered Strand;d1243:20.5;d1244:10.8;d1245:9.7;d1246:8;d1247:11.4;d1248:8.82;d1249:11.6;d1250:10.6;d1251:7.38;d1252:7.85;d1253:2.75
I|7071|m164:125
I|7072|d918:85.4;d1254:8.01;d1177:12.2;d1255:7.41;d1256:5.26;d1257:4.53
I|7075|d1219:6.8;d1222:7.17;d1258:2.11;d1223:6.25;d1259:6.38;d1227:4.69;d1260:3.77;d1224:2.04;d1225:2.65;d1261:4.25;d1262:0.61
I|7076|d1219:3.08;d1222:7.45;d1227:8.71;d1226:6.56;d1263:9.04;d1223:1.64;d1259:3.09;m171:275
I|7077|d1231:11.1;d1229:10.7;d1228:16.3;d1233:11.1;d1264:9.71;d1234:5.37
I|7078|d1229:2.82;d1231:2.53;d1265:6.78;d1228:2.16;d1226:5.74;d1233:1.99;m171:275
I|7079|n1447:6:Bay of Storms/Hetaera's Clutch/The Shattered Strand;d1246:7.13;d1247:14.5;d1249:16.8;d1250:15.5;d1248:9.9;d1245:4.55
I|7080|n1447:6:Bay of Storms/Hetaera's Clutch/The Shattered Strand;d1248:5.81;d1249:6.07;d1266:8.4;m171:275
I|7081|d1239:19.9;d1241:81;d929:66.7;d1242:11.5
I|7082|d1239:9.7;d1242:15.1;m171:275
I|7191|d1267:8.61;d1268:2.64
I|7286|s396:31.6;d396:0.6
I|7287|s385:9.99;s387:9.87
I|7387|m165:170
I|7392|s1017:19;s1020:16.2
I|7428|s1269:14.9;s1270:16;s1271:19.2
I|7909|n1451:111:Hive'Ashi/Hive'Zora/Hive'Regal;n1425:96:Skulk Rock/Seradane/The Overlook Cliffs;n1428:94:;n1449:91:;n1452:86:;n1446:78:;n1443:73:;n1423:72:;n1447:66:;n1444:64:;n1448:63:;n1422:61:;n1427:60:;n1418:52:;n1419:51:;n1435:49:;n1434:36:;n1417:34:;n1416:27:;n1445:24:;d1272:1.36;d1273:6.67;d1133:0.73;d1274:4.44;d1275:2.63;d1276:0.66;d1277:0.72;d1278:0.76;d1279:5;d1280:1.1;d1223:0.78;d1281:1.15
I|7910|n1451:111:Hive'Ashi/Hive'Zora/Hive'Regal;n1425:96:Skulk Rock/Seradane/The Overlook Cliffs;n1428:94:;n1449:91:;n1452:86:;n1446:78:;n1443:73:;n1423:72:;n1447:66:;n1444:64:;n1448:63:;n1422:61:;n1427:60:;n1418:52:;n1419:51:;n1435:49:;n1434:36:;n1417:34:;n1416:27:;n1445:24:;d1273:6.67;d1282:5.26;d1276:0.68;d1283:2.13;d1277:0.7;d1284:1.96;d1274:3.25;d1285:1.89;d929:5.56;d1286:0.66;d1287:0.739;d1288:0.798
I|7912|n1425:87:Jintha'Alor/Skulk Rock/The Overlook Cliffs;n1443:73:Valley of Spears/Mannoroc Coven/Magram Village;n1446:63:The Noxious Lair/The Gaping Chasm/Sandsorrow Watch;n1418:51:Camp Cagg/Mirage Flats/Camp Boff;n1444:50:The Writhing Deep/Isle of Dread/The Twin Colossals;n1427:42:Firewatch Ridge/The Cauldron/The Sea of Cinders;n1447:39:Bitter Reaches/Bear's Head/The Shattered Strand;n1434:37:The Cape of Stranglethorn/Ruins of Zul'Mamwe/Wild Shore;n1428:35:Dreadmaul Rock/Terror Wing Path/Ruins of Thaurissan;n1435:33:Pool of Tears/The Shifting Mire/Stagalbog;n1445:24:Wyrmbog/The Dragonmurk/The Den of Flame;n1449:23:Lakkari Tar Pits/The Marshlands/Terror Run;n1417:33:;n1422:31:Hearthglen;n1448:31:;n1419:29:;n1416:27:;n1452:20:;d1258:31.5;d1219:30;d1220:27.8;d1289:27.8;d1290:23.2;d1291:29.6;d926:26.3;d1292:28;d1223:34.6;d1293:32.5;d1294:29;d1295:30.7
I|7966|m164:175
I|7971|b1132:2.11:Big-mouth Clam;b1133:1.94:Big-mouth Clam;b1134:1.9:Big-mouth Clam;b892:1.68:Big-mouth Clam;b893:1.61:Big-mouth Clam;b894:1.55:Big-mouth Clam
I|7972|d1209:8.6;d1296:7.37;d1206:7.05;d1297:6.9;d1298:6.87;d1207:5.73;d1299:5.44;d1300:6.46;d1205:5.52;d1301:5.03;d1302:4.45;d1303:7.07;d1679:6.33
I|7974|s1134:0.791;b1132:52.7:Big-mouth Clam;b1133:48.6:Big-mouth Clam;b1134:47.6:Big-mouth Clam;b892:41.9:Big-mouth Clam;b893:40.3:Big-mouth Clam;b894:38.6:Big-mouth Clam
I|8146|d1304:13.1;d1305:9.69;d1306:9.48;d960:9.25;d1307:8.81;d1308:8.79;d1309:8.74;d1310:8.4;d1311:8.37;d1312:7.73;d967:7.55;d1313:7.09;d663:5.27;d664:5.27;d1680:9.61;d1525:7.04;d1681:5.36;d969:5.65;d1358:8.1
I|8150|d1258:20.9;d1219:19.1;d1220:16.8;d1289:16.6;d1290:14.8;d926:18.7;d1223:24.1;d1314:21.2;d1294:18.8;d1315:20.1;d1316:19.8;d1293:15.7;d1222:18.4
I|8151|d998:12.7;d1317:10.9;d1318:10.1;d1054:11.1;d1319:12;d1320:11;d933:10.6
I|8152|d1321:11.1;d1322:8.99;d1323:11.2;d1324:9.63;d1325:9.23;d1326:11.2;d1327:9.38
I|8153|d998:9.61;d1321:8.53;d1328:7.09;d999:7.73;d1326:9.46
I|8154|s1329:42.4;s1330:41.1;s1331:40.1;s1332:21;s1333:16.8;s1334:39.6
I|8165|z42-62;s952:5;s953:5;s1276:5.26;s1285:14.3;s1277:4.85;s1286:5.11;s1284:13;s1275:12;s1013:2.92;s1336:5.1;s1337:9.86;s1278:4.7;d1335:2.44;d1280:2;d1285:1.89;s971:0;s1312:0;s1682:0;s940:0;s1358:0
I|8167|s894:55.9;s1074:61.8;s895:25;s891:14.7;s899:44.2;s892:9.85;s898:11.5;s893:2.24;d891:14.7;d892:9.85;d898:11.5;d899:12.3;d893:2.24
I|8168|d871:64.2
I|8169|z42-54;s1339:20;s1340:5.27;s1341:5.06;s1342:5.02;s952:5;s953:5;s1343:20;s1344:20;s970:4.98;s971:4.84;s938:4.46;s881:4.23;d1338:3.64;s1525:0;s940:0
I|8170|v299l;z48-61;s1309:81.1;s1348:80.1;s1349:80;s1350:80;s1351:80;s1352:80;s1312:65.4;s1353:52.5;s1354:51.6;s1355:51.1;s939:50.8;s1356:52.8;d1345:3.85;d1346:0.98;d1347:0.67;d896:0.67;m165:225;s1525:0
I|8171|z51-62;s1351:20;s1352:20;s873:20;s1357:6.4;s1358:5.36;s1348:5.11;s1309:5.02;s1359:20;s1346:4.45;s1312:4.45;s1360:4.21;s1361:4.14;s1363:0
I|8172|m165:175
I|8173|m165:175
I|8343|v195,204,484,485,486,487,488,491,492,495,497,498,499,500,501,502,503,504,505,506,507,508,509,510,512,513,516,517,518,520,525,526,527,528,529,530,532,533,534,535,536,539,541,542,543,545,546,547,548,549,550,551,552,553,554,555,556,557,558,559,560,561,562,563,565,566,567,568,569,571,572,573,574,575,576,577,578,579,581,582,585,589
I|8365|d1362:0;f1435:58.4:;f1445:58.4:;f1434:58.4:;f1417:58.4:;f1443:58.4:;f1416:58.4:;f1441:58.4:;f1444:58.4:;f1447:10:;f1422:10:
I|8368|z42-56;s1363:4.33;s971:3.28;s970:3.04;s1341:2.81;s1356:2.89;s1364:3.37;s1282:12;s1365:5.08;s1366:3.81;s1367:3.21;s1368:2.81;s1369:4.3
I|8544|m129:210
I|8766|v16,17,18,19,21,24,25,27,28,31,34,38,43,44,45,46,48,52,56,62,66,70,74,77,79,80,81,82,83,84,85,86,87,88,92,93,95,97,98,99,100,103,105,107,108,109,110,111,113,114,116,118,119,121,124,125,126,127,128,129,130,131,132,133,134,135,136,137,138,139,140,141,142,143,144,145,146,147,148,149,150,151,152,153,154,155,156,158,159,160,162,163,164,167,168,169,170,171,172,173,174,175,176,177,179,181,184,186,187,189,190,192,193,194,196,202,205,208,209,212,214,217,219,220,362,373,374,375,376,1370;d599:6.06;d1296:4.08;d1371:4.04;d1372:4.03;d1373:3.68;d1374:3.78;d1375:3.59;d1376:3.46;d1377:3.45;d1378:3.45;d1379:4.5;d264:3.26
I|8831|n1447:57:Ruins of Eldarath/Haldarr Encampment/Shadowsong Shrine;n1444:57:Ruins of Isildien/Ruins of Ravenwind/Oneiros;n1425:57:Jintha'Alor/Shadra'Alor/The Altar of Zul;n1446:43:Broken Pillar/Eastmoon Ruins/Noonshade Ruins;n1434:28:Ruins of Zul'Mamwe/Ruins of Zul'Kunda/Balia'mah Ruins;n1440:12:The Zoram Strand/Thistlefur Village/Satyrnaar;d261:1.3;d259:1.18;d264:1;d265:0.96;d807:1;d808:1;d600:0.86;d601:1.92;d809:1.72;d910:1.84;d913:1.44;d1380:40
I|8836|n1422:39:Ruins of Andorhal/Sorrow Hill/The Bulwark;n1423:36:The Marris Stead/Plaguewood/Crown Guard Tower;n1448:19:Jaedenar/Jadefire Run/Shatter Scar Vale;d259:1.75;d805:1.38;d265:1;d264:0.94;d808:1.02;d807:0.94;d601:1.96;d600:0.76;d809:1.78;d910:1.98;d913:1.66;d1381:1.64
I|8838|n1444:89:High Wilderness/Dire Maul/Lower Wilds;n1425:53:Skulk Rock/Zun'watha/The Altar of Zul;n1447:48:Lake Mennar/Haldarr Encampment/Ravencrest Monument;n1449:37:Terror Run/Lakkari Tar Pits/The Marshlands;n1422:24:Ruins of Andorhal/Hearthglen/Northridge Lumber Camp;n1423:21:Corin's Crossing/Plaguewood/Terrordale;n1419:20:The Dark Portal/Serpent's Coil/Dreadmaul Hold;n1428:12:Terror Wing Path/Ruins of Thaurissan/Dreadmaul Rock;n1451:11:Staghelm Point/Southwind Village/Hive'Ashi;n1448:11:Irontree Woods/Jaedenar/Jadefire Run;d259:1.32;d261:1.3;d265:0.96;d302:0.88;d807:1;d808:0.94;d600:0.78;d809:1.76;d1382:0.64;d1383:0.8;d1384:31.5;d1385:31.5
I|8839|n1435:91:The Shifting Mire/Sorrowmurk/Fallow Sanctuary;n1449:11:Lakkari Tar Pits;d259:1.28;d301:1.26;d264:0.92;d265:0.9;d807:1;d808:1.02;d600:0.86;d809:1.72;d1383:0.84;d1386:40;d1387:1.62
I|8845|v299l;n1425:25:Skulk Rock/Jintha'Alor;n1443:13:Valley of Spears;n1417:11:;d301:2.03;d805:1.32;d302:0.96;d264:0.94;d807:0.98;d600:0.86;d808:0.96;d809:1.72;d1383:0.78;d1387:1.42;d1388:0.557
I|8846|v1389l;n1419:32:The Dark Portal/Altar of Storms/Dreadmaul Post;n1448:31:Ruins of Constellas/Jadefire Run/Jaedenar;n1443:17:Mannoroc Coven;n1440:10:Demon Fall Canyon/Felfire Hill/Demon Fall Ridge;d805:2.33;d911:1.39;d265:0.92;d264:0.88;d808:1.11;d807:0.92;d600:0.8;d809:1.76;d1383:0.62;d1387:1.2
I|8925|v207,251,252,253,296,298,323,324,325,329,458,484,485,486,495,505,508,525,526,527,533,539,542,558,559,565,568,571,572,576,577,579,589,602,813,814,815,816,817,818,819,820,821,822,823,824,825,826,827,828,829,830,831,832,833,834,835,836,837,838,839,840,841,842,843,844,845,846,847,848,849,850,851,852,853,854,855
I|8949|m171:185
I|8951|m171:195
I|8959|v127l,132l,144l,145l,160l,167l,176l,190l,209l,212l,220l,1056l,1057l,1058l,1059l,1060l,1061l,1062l,1063l,1064l,1065l,1066l;d1134:14.7;d1390:15.7;d896:8.01;d1391:10
I|9060|m164:200
I|9061|d1392:0.00671;m171:210
I|9206|d1330:0.0084;d1393:0.00255;d924:0.00585;m171:245
I|9210|m171:245
I|9224|d1330:0.0084;d1348:0.00532;d1394:0.0167;m171:250
I|9260|v1395l;d434:8.3;d426:8.19;d1393:7.28;d1396:7.37
I|9262|n1428:158:Dreadmaul Rock/Ruins of Thaurissan/Terror Wing Path;n1427:116:Firewatch Ridge/The Cauldron/Blackchar Cave;n1425:97:Jintha'Alor/Skulk Rock/The Overlook Cliffs;n1446:80:The Noxious Lair/The Gaping Chasm/Thistleshrub Valley;n1449:76:The Slithering Scar/The Marshlands/Lakkari Tar Pits;n1443:73:Valley of Spears/Mannoroc Coven/Magram Village;n1448:63:Jaedenar;n1444:62:The Writhing Deep/Isle of Dread/Ruins of Isildien;n1451:54:Hive'Ashi/Southwind Village/Hive'Regal;n1422:54:Ruins of Andorhal/The Writhing Haunt/Sorrow Hill;n1419:52:Serpent's Coil/The Dark Portal/Dreadmaul Hold;n1418:51:Camp Cagg/Mirage Flats/Camp Boff;d1397:0.0179;d1398:0.0175;d1399:0.0123
I|10026|m197:190
I|10284|v47,49,51,58,61,69,101,104,106,123,165,183,191,195,198,200,204,210,211,215,218
I|10285|d980:21.3;d986:19.6;d984:17.6;d1400:17.6;d985:16.2;d979:12.5;d1401:21.8;d987:12.3;d1402:12.3;d1403:9.54;d989:9.41;d1404:7.26
I|10286|d1405:18.9;d301:18.6;d264:17.3;d302:14.9;d599:14.7;d600:12.2;d809:27.3;d808:10.3;d260:3.71;d807:6.59;d601:10.4;d1383:9.88
I|10290|v195,204,487,488,491,492,497,498,499,500,501,502,503,504,506,507,509,510,512,513,516,517,520,528,529,530,532,535,536,541,543,545,546,548,550,551,552,553,554,555,556,557,560,562,566,567,573,574,575,578,581,582,585
I|10308|v458l;d1406:12.5;d1407:12.5;d1408:16.7;d1409:1.2;d1410:1.18
I|10500|m202:205
I|10502|m202:225
I|10505|d891:0.0143;m202:175
I|10507|m202:175
I|10518|m202:225
I|10543|m202:205
I|10546|m202:210
I|10558|m202:150
I|10559|m202:195
I|10560|m202:200
I|10561|m202:215
I|10576|m202:250
I|10586|m202:205
I|10592|d1393:0.00255;d985:0.00379;m171:200
I|10620|n1451:94:Hive'Ashi/Hive'Regal/Hive'Zora;n1449:68:The Slithering Scar/Terror Run/The Marshlands;n1452:66:Darkwhisper Gorge/Winterfall Village/Frostsaber Rock;n1423:62:Plaguewood/Pestilent Scar/The Infectis Scar;n1428:59:Dreadmaul Rock/Ruins of Thaurissan/Draco'dar;n1448:32:Jaedenar;n1422:23:Hearthglen/Northridge Lumber Camp/The Weeping Cave;n1447:27:Ruins of Eldarath/Thalassian Base Camp/Bitter Reaches;n1419:23:Serpent's Coil/Dreadmaul Hold/The Dark Portal;n1446:17:The Gaping Chasm/The Noxious Lair/Thistleshrub Valley;n1435:12:Stonard;n1427:16:Firewatch Ridge/Thorium Point/Blackchar Cave
I|10647|v32,195,204,695,696,697,698,699,700,701,706,711,713,718,719,722,726,729,730,733,734,736,737,738,741,750,772,773
I|10648|v32,195,204,695,696,697,698,699,700,701,706,711,713,718,719,722,726,729,730,733,734,736,737,738,741,750,772,773
I|10938|v1025l,1027l,1028l,1029l,1030l,1031l,1032l,1033l,1034l,1035l,1036l;e5-15
I|10939|e16-20
I|10940|v1025l,1027l,1028l,1029l,1030l,1031l,1032l,1033l,1034l,1035l,1036l;e5-25
I|10978|e16-25
I|10998|e21-25
I|11040|cEvergreen Herb Casing
I|11082|e26-30
I|11083|e26-35
I|11084|e26-30
I|11128|m164:125
I|11134|e31-35
I|11135|e36-40
I|11137|e36-45
I|11138|e31-35
I|11139|e36-40
I|11144|m164:175
I|11174|e41-45
I|11175|e46-50
I|11176|e46-55
I|11177|e40-45
I|11178|e46-50
I|11184|n1449:37:The Marshlands/Lakkari Tar Pits/Golakka Hot Springs;d301:0.12;d1411:25.6
I|11185|n1449:40:The Marshlands/Terror Run/Lakkari Tar Pits;d1411:30.8;d960:0.12
I|11186|n1449:24:The Marshlands/Lakkari Tar Pits/Terror Run;d1411:46.2;d960:0.1
I|11188|n1449:39:The Marshlands/Golakka Hot Springs/Terror Run;d1411:66.7;d261:0.1
I|11291|v15,21,22,26,30,32,33,47,49,50,51,54,55,57,58,61,67,68,69,72,73,89,90,94,101,104,106,108,112,115,117,123,157,161,165,166,171,180,182,183,188,191,195,198,200,204,206,207,210,211,213,215,216,218,1025,1026,1027,1028,1029,1030,1031,1033,1034,1035
I|11371|m186:230
I|11382|d1412:7.13;d1413:0.02;d1289:0.02
I|11754|d1414:9.24;d1415:3.55;d1416:3.12
I|12037|d1329:48.6;d1356:47.4;d959:44.4;d868:44;d1340:43.5;d1417:43.3;d1418:42.9;d970:39.9;d1330:39.5;d1342:38.7;d883:38;d870:37.1;d875:36;d872:35.4;d1333:50.4;d400:35.8
I|12184|d1022:53.4;d1419:52.8;d964:45.5;d1420:44.6;d1023:43.1;d887:41.5;d459:30.4;d473:28.6
I|12202|d1421:58.9;d663:56.8;d948:55.7;d1422:54.9;d1358:45.4;d1423:47.6;d1424:19.4;d664:59.3
I|12203|d956:53;d1363:51.8;d1341:48.5;d1425:47.5;d957:53.9;d951:59.1;d1426:47.3;d958:46.7;d955:46.7;d1361:46.1;d1348:46;d1360:43.8;d971:47.4
I|12204|d1427:50.3;d1428:38.6
I|12205|d982:60.2;d979:52.6;d984:50.9;d990:48.2;d1400:48;d1403:45.8;d986:43.5;d1429:42;d989:41.4;d983:40.3;d985:40.3;d987:49.6
I|12206|d1137:36.5;d1430:35.1;d1136:35.3;d1431:32.6;d1135:33.4
I|12207|d1432:44;d866:40.7;d1433:40.1;d1434:38.5;d1435:45.3;d425:29.8;d869:40;d1436:28.4;d1437:46.8;d871:30.8;d873:36;d877:40.2
I|12208|d1438:51.4;d1348:48.1;d971:46.6;d1363:45.8;d956:45.4;d1360:43.8;d1341:41.2;d954:40.8;d1361:40.1;d1439:38;d970:35.8;d1440:29.2
I|12223|d282:38.7;d1441:33.8
I|12359|m186:250
I|12360|m171:275
I|12361|w50-60;n1451:94:Hive'Ashi/Hive'Regal/Hive'Zora;n1449:68:The Slithering Scar/Terror Run/The Marshlands;n1452:66:Darkwhisper Gorge/Winterfall Village/Frostsaber Rock;n1423:62:Plaguewood/Pestilent Scar/The Infectis Scar;n1428:59:Dreadmaul Rock/Ruins of Thaurissan/Draco'dar;n1448:32:Jaedenar;n1422:23:Hearthglen/Northridge Lumber Camp/The Weeping Cave;n1447:27:Ruins of Eldarath/Thalassian Base Camp/Bitter Reaches;n1419:23:Serpent's Coil/Dreadmaul Hold/The Dark Portal;n1446:17:The Gaping Chasm/The Noxious Lair/Thistleshrub Valley;n1435:12:Stonard;n1427:16:Firewatch Ridge/Thorium Point/Blackchar Cave;d1442:0.074;d1443:0.054;d1444:0.02
I|12363|n1451:94:Hive'Ashi/Hive'Regal/Hive'Zora;n1449:68:The Slithering Scar/Terror Run/The Marshlands;n1452:66:Darkwhisper Gorge/Winterfall Village/Frostsaber Rock;n1423:62:Plaguewood/Pestilent Scar/The Infectis Scar;n1428:59:Dreadmaul Rock/Ruins of Thaurissan/Draco'dar;n1448:32:Jaedenar;n1422:23:Hearthglen/Northridge Lumber Camp/The Weeping Cave;n1447:27:Ruins of Eldarath/Thalassian Base Camp/Bitter Reaches;n1419:23:Serpent's Coil/Dreadmaul Hold/The Dark Portal;n1446:17:The Gaping Chasm/The Noxious Lair/Thistleshrub Valley;n1435:12:Stonard;n1427:16:Firewatch Ridge/Thorium Point/Blackchar Cave
I|12364|w52-60;n1451:94:Hive'Ashi/Hive'Regal/Hive'Zora;n1449:68:The Slithering Scar/Terror Run/The Marshlands;n1452:66:Darkwhisper Gorge/Winterfall Village/Frostsaber Rock;n1423:62:Plaguewood/Pestilent Scar/The Infectis Scar;n1428:59:Dreadmaul Rock/Ruins of Thaurissan/Draco'dar;n1448:32:Jaedenar;n1422:23:Hearthglen/Northridge Lumber Camp/The Weeping Cave;n1447:27:Ruins of Eldarath/Thalassian Base Camp/Bitter Reaches;n1419:23:Serpent's Coil/Dreadmaul Hold/The Dark Portal;n1446:17:The Gaping Chasm/The Noxious Lair/Thistleshrub Valley;n1435:12:Stonard;n1427:16:Firewatch Ridge/Thorium Point/Blackchar Cave;d1445:0.07;d1446:0.126
I|12365|n1451:94:Hive'Ashi/Hive'Regal/Hive'Zora;n1449:68:The Slithering Scar/Terror Run/The Marshlands;n1452:66:Darkwhisper Gorge/Winterfall Village/Frostsaber Rock;n1423:62:Plaguewood/Pestilent Scar/The Infectis Scar;n1428:59:Dreadmaul Rock/Ruins of Thaurissan/Draco'dar;n1448:32:Jaedenar;n1422:23:Hearthglen/Northridge Lumber Camp/The Weeping Cave;n1447:27:Ruins of Eldarath/Thalassian Base Camp/Bitter Reaches;n1419:23:Serpent's Coil/Dreadmaul Hold/The Dark Portal;n1446:17:The Gaping Chasm/The Noxious Lair/Thistleshrub Valley;n1435:12:Stonard;n1427:16:Firewatch Ridge/Thorium Point/Blackchar Cave
I|12607|s1449:100;d1447:12.3;d1448:6.63
I|12644|m164:225
I|12655|m333:250
I|12662|d1374:5.22;d1450:4.37;d1451:17.1;d1452:14;d1453:16.3;d1454:12.4;d1455:6.89;d1456:6.68;d1457:7.87
I|12735|d1458:15;d1459:15
I|12753|d1460:17;d1461:17
I|12799|n1451:94:Hive'Ashi/Hive'Regal/Hive'Zora;n1449:68:The Slithering Scar/Terror Run/The Marshlands;n1452:66:Darkwhisper Gorge/Winterfall Village/Frostsaber Rock;n1423:62:Plaguewood/Pestilent Scar/The Infectis Scar;n1428:59:Dreadmaul Rock/Ruins of Thaurissan/Draco'dar;n1448:32:Jaedenar;n1422:23:Hearthglen/Northridge Lumber Camp/The Weeping Cave;n1447:27:Ruins of Eldarath/Thalassian Base Camp/Bitter Reaches;n1419:23:Serpent's Coil/Dreadmaul Hold/The Dark Portal;n1446:17:The Gaping Chasm/The Noxious Lair/Thistleshrub Valley;n1435:12:Stonard;n1427:16:Firewatch Ridge/Thorium Point/Blackchar Cave
I|12800|n1451:94:Hive'Ashi/Hive'Regal/Hive'Zora;n1449:68:The Slithering Scar/Terror Run/The Marshlands;n1452:66:Darkwhisper Gorge/Winterfall Village/Frostsaber Rock;n1423:62:Plaguewood/Pestilent Scar/The Infectis Scar;n1428:59:Dreadmaul Rock/Ruins of Thaurissan/Draco'dar;n1448:32:Jaedenar;n1422:23:Hearthglen/Northridge Lumber Camp/The Weeping Cave;n1447:27:Ruins of Eldarath/Thalassian Base Camp/Bitter Reaches;n1419:23:Serpent's Coil/Dreadmaul Hold/The Dark Portal;n1446:17:The Gaping Chasm/The Noxious Lair/Thistleshrub Valley;n1435:12:Stonard;n1427:16:Firewatch Ridge/Thorium Point/Blackchar Cave;d1316:0.373;d1462:0.2
I|12803|d302:4.69;d1405:4.46;d599:3.19;d911:2.48;d600:1.95;d264:1.16;d1463:9.49;d1383:4.59;d1388:1.99;m171:275
I|12804|d1378:4.97;d1464:4.67;d1465:5.31;d1466:4.31;d1467:3.13;d1468:4.81
I|12808|d1469:5.38;d1470:4.09;d1471:2.85;d1472:2.73;d1473:2.47;d1474:2.96;d1475:2.84;m171:275
I|12809|d1263:32.9
I|12810|v299l;m333:250
I|12811|d1476:9;d1477:7.01
I|12938|n1423:98:Plaguewood/Lake Mereldar/Corin's Crossing;n1422:56:Ruins of Andorhal/Gahrron's Withering/Felstone Field
I|13180|xSupply crates/Inside Stratholme
I|13422|n1434:46:Southern Savage Coast/Wild Shore/Bloodsail Compound;n1446:27:Steamwheedle Port/Lost Rigger Cove/Wavestrider Beach;n1444:24:The Forgotten Coast;n1447:17:Southridge Beach/The Shattered Strand/Bay of Storms;f1447:18:Hetaera's Clutch/Bay of Storms/Temple of Arkkoran;f1446:15:
I|13423|m171:250
I|13444|d1406:30;d1407:30;d599:2.23;d1478:1.98;d1377:1.52;d1479:1.46;d1298:1.46;d1480:1.42;d1481:1.34;d1379:1.34;d1296:0.95;d1482:0.78;m171:295
I|13458|m171:290
I|13463|v299l;n1449:48:The Marshlands/Lakkari Tar Pits/Golakka Hot Springs;n1447:46:Bitter Reaches/Lake Mennar/Bear's Head;n1423:41:Plaguewood/Lake Mereldar/Blackwood Lake;n1448:31:Irontree Woods/Jadefire Run/Jaedenar;n1422:25:The Weeping Cave/Felstone Field/Dalson's Tears;n1428:22:Draco'dar/Ruins of Thaurissan/Terror Wing Path;n1451:20:Hive'Zora/Hive'Regal/Hive'Ashi;d805:1;d265:0.78;d264:0.76;d911:0.74;d600:0.94;d809:1.74;d1383:0.72
I|13464|v299l;n1447:50:Ruins of Eldarath/Ursolan/Bear's Head;n1449:40:The Marshlands/Lakkari Tar Pits/Golakka Hot Springs;n1423:19:Tyr's Hand/Zul'Mashar/Corin's Crossing;n1425:18:The Overlook Cliffs/The Altar of Zul/Valorwind Lake;n1451:17:Hive'Ashi/Hive'Regal/Twilight Base Camp;n1448:17:Irontree Woods/Felpaw Village/Talonbranch Glade;n1428:16:Blackrock Mountain/Terror Wing Path/The Pillar of Ash;n1444:12:Lower Wilds/Dire Maul/The Twin Colossals;d805:0.94;d301:0.84;d265:0.78;d264:0.74;d600:0.78;d809:1.78;d1383:0.78;d1388:0.65
I|13465|n1452:59:Timbermaw Post/Winterfall Village/Frostfire Hot Springs;n1449:42:Fire Plume Ridge/The Marshlands/Terror Run;n1423:35:The Fungal Vale/Light's Hope Chapel/Browman Mill;n1447:34:Bitter Reaches/Blackmaw Hold/Ursolan;n1428:28:Dreadmaul Rock/Terror Wing Path/Blackrock Stronghold;n1448:21:Felpaw Village/Irontree Woods/Jadefire Run;n1451:20:Hive'Regal/Hive'Zora/Southwind Village;n1422:13:Gahrron's Withering/Hearthglen/Felstone Field;n2482:9:;d1383:0.88;d1483:0.76;d1388:0.44
I|13466|n1423:125:Plaguewood/The Fungal Vale/The Noxious Glade;n1422:84:Dalson's Tears/Gahrron's Withering/The Writhing Haunt;n1448:45:Irontree Woods/Shatter Scar Vale/Ruins of Constellas;w50-58;d1401:0.32;d1383:0.78;d1463:0.88;d1484:0.22
I|13467|n1452:124:Frostwhisper Gorge/Mazthoril/Dun Mandarr;d1307:0.36;d1383:0.6;d1485:0.96;d1486:0.26
I|13468|n1428:15:Ruins of Thaurissan/Dreadmaul Rock/Blackrock Mountain;n1423:12:Plaguewood/Browman Mill/Corin's Crossing;n1451:11:Hive'Regal/Twilight Outpost/Hive'Ashi;n1452:10:Lake Kel'Theril/Frostsaber Rock/Ice Thistle Hills;d1487:1.2
I|13510|m171:300
I|13511|m171:300
I|13512|m171:300
I|13754|f1446:15:;f1447:15:Temple of Arkkoran/The Shattered Strand/Tower of Eldara
I|13755|f1447:10:Hetaera's Clutch/Bay of Storms;f1434:10:Jaguero Isle;f1425:10:The Overlook Cliffs/Revantusk Village;f1446:10:;f1444:10:The Forgotten Coast/Feathermoon Stronghold/Ruins of Solarsal
I|13756|f1447:28:Hetaera's Clutch/Bay of Storms/Temple of Arkkoran;f1446:23.5:;f1434:10:Jaguero Isle;f1425:10:The Overlook Cliffs/Revantusk Village;f1444:10:The Forgotten Coast/Feathermoon Stronghold/Ruins of Solarsal
I|13758|f1447:35.4:;f1422:35.4:;f1425:35.4:;f1448:35.4:;f1449:35.4:;f1450:35.4:;f1423:5:;f1452:5:;f1428:5:;f1444:5:Jademir Lake
I|13759|f1447:18:;f1422:18:;f1425:18:;f1448:18:;f1449:18:;f1450:18:;f1423:17:;f1452:17:;f1428:17:;f1444:17:Jademir Lake
I|13760|f1447:18:;f1422:18:;f1425:18:;f1448:18:;f1449:18:;f1450:18:;f1423:17:;f1452:17:;f1428:17:;f1444:17:Jademir Lake
I|13888|f1447:39.9:Hetaera's Clutch/Bay of Storms
I|13889|f1423:30.5:;f1452:30.5:;f1428:30.5:;f1444:30.5:Jademir Lake;f1451:30.5:
I|13890|f1423:17:;f1452:17:;f1428:17:;f1444:17:Jademir Lake;f1451:17:
I|13893|f1447:5:Hetaera's Clutch/Bay of Storms
I|13926|b1132:1.05:Big-mouth Clam;b1133:0.972:Big-mouth Clam;b1134:0.952:Big-mouth Clam;b892:0.839:Big-mouth Clam;b893:0.805:Big-mouth Clam;b894:0.773:Big-mouth Clam
I|14044|m197:230
I|14047|d1482:39.4;d1298:38.7;d1488:37.3;d1489:37.7;d1490:35.3;d1491:35.3;d1209:35.2;d1492:34.1;d1493:31.9;d1494:31;d1495:31.4;d1496:37.2;d1683:26
I|14048|m197:205
I|14227|d985:12.9;d1400:12.3;d984:11.9;d986:11.9;d990:9.62;d979:6.81;d982:5.22;d1497:9.13;d1498:9.21;d1499:11.9;d1500:8.79
I|14256|v1389l;d1501:5.59;d1502:5.26;d1503:5.17;d1374:5.15;d1373:2.99;d1273:8.56;d1451:4.42;d1457:6.52;d1454:5.11;d1452:4.93;d1456:3.74;d1453:5.04;d1455:5.01
I|14341|v195,204,484,487,488,491,492,495,497,498,499,500,501,502,503,504,506,507,509,510,512,513,516,517,520,525,528,529,530,532,533,535,536,541,542,543,545,546,548,550,551,552,553,554,555,556,557,560,562,566,567,568,573,574,575,576,577,578,579,581,582,585
I|14342|m197:230
I|14343|e51-55
I|14344|e56-70
I|14530|m129:290
I|15407|m165:225
I|15408|s1347:42.9;s1340:42.9;s1333:31.2;s1504:39.8
I|15409|xMade with a Salt Shaker/From Deeprock Salt
I|15410|s1505:100
I|15412|z45-63;s1335:60;s1280:60;s1284:39.1;s1507:47.4;s1278:14.8;s1285:23.8;s1508:26;s1509:14;s1510:35;s1511:35;s1512:35;d1506:1;s971:0;s1525:0;s1312:0;s969:0;s940:0;s1665:0;s1358:0
I|15414|s1281:25.1;s1513:30.3;s1447:7.99
I|15415|z52-62;s1514:24.3;s1515:24.1;s1337:13.9;s1516:16.6;s1447:7.16;s1312:0;s1665:0;s1358:0
I|15416|z54-63;s1520:25.9;s1517:22.8;s1521:24.2;s1409:36.5;d1517:0.2;d1518:0.8;d1519:0.1;s1348:0;s1524:0;s1358:0
I|15417|s1522:100;s1523:100
I|15419|s1524:21.7;s1312:20.7;s1357:19.2;s1311:9.84;s1525:9.41
I|15420|d1432:59.1;d1526:55.7;d1434:54.2;d967:52.3;d1527:51.6;d1310:43.9;d1435:46;d1437:49.9;d873:49.2;d877:38
I|15422|s1528:34.3;s1358:33.9
I|15423|s1530:41.1;s1529:39.4;s1531:26.5;s1382:24.1;d1529:0.99
I|15564|d1532:10;d1439:0.00893;d1229:0.00538;m165:225
I|15992|m202:250
I|15994|d1533:0.0141;d1534:0.0147;d1535:0.0143;m202:260
I|16000|m202:275
I|16005|m202:285
I|16006|m202:285
I|16202|e51-55
I|16203|e56-65
I|16204|e56-65
I|16206|m164:250
I|16583|v195,204,252,297,322,326,330,593,602,813,814,829,840,850,852,1389,1536,1537,1538,1539,1540,1541,1542,1543,1544,1545,1546,1547,1548,1549,1550,1551,1552,1553,1554,1555,1556,1557,1558
I|17010|d1559:42.2;d1560:34.7
I|17011|d1260:23.8;d1412:15.4
I|17012|s1274:100
I|17034|v195,204,252,297,322,326,330,593,602,813,814,829,840,850,852,1389,1536,1537,1538,1539,1540,1541,1542,1543,1544,1545,1546,1547,1548,1549,1550,1551,1552,1553,1554,1555,1556,1557,1558
I|17035|v195,204,252,297,322,326,330,593,602,813,814,829,840,850,852,1389,1536,1537,1538,1539,1540,1541,1542,1543,1544,1545,1546,1547,1548,1549,1550,1551,1552,1553,1555,1556,1557,1558
I|17056|d290:44.3;d1561:47.7;d1110:37;d1109:35;d618:30.3;d332:30.1;d2:30;d621:29.8;d235:29.4;d1212:28.3;d320:25;d349:28.9;d1684:24.6;d236:23.6;d466:28.8;d463:29.7;d1685:38.8;d1686:24.9
I|17194|v1562,1563,1564,1565,1566
I|17196|v1562,1563,1564,1565,1566
I|17202|v1562,1563,1564,1565,1566;d1567:0.0994;d1568:0.13
I|17203|d1569:37
I|18240|d1533:0.549;d1570:0.101
I|18255|d1483:0.84;d1571:0.36
I|18256|v251,253,296,298,323,325,329,458,484l,486l,495,505l,525l,526l,527l,533,539l,542,544l,549l,558l,563l,568,576,577,579,602,813,814,817,818,820,821,822,823,827,834,836,838,842,844,846,847,848,849,851,853,854
I|18512|d1572:12;d1573:9.4;d1574:23
I|18567|v195,204,693,694,702,703,704,708,709,712,716,717,720,723,724,728,731,732,735,740,742,743,744,745,746,749
I|18631|d1533:0.0141;d1534:0.0147;d1535:0.0143;m202:260
I|18984|m202:285
I|18986|m202:285
I|19441|d1575:16;d1576:15.4;d1504:5.95;d980:1.67;d1401:2.56;d1330:1.16;d1400:1.14;d1333:1.7;d984:0.73;d1577:1.42;d1499:3.33;d1578:3.53;d985:3.34
I|19726|d1579:2.14;d1466:1.94;xHerbs inside Zul'Gurub/You need a Blood Scythe in your bags
I|19767|s1581:9.85;d1580:24
I|19768|s1583:20.1;s1584:17.8;d1582:24
I|19774|d1585:0.18;d1586:0.1;xHakkari Thorium Veins inside Zul'Gurub/No other thorium vein has it
I|19943|d1587:100;d1588:9
I|20381|s1589:100;s1590:100;s1591:100;s1592:100
I|20424|d1352:34.9;d1351:34.2
I|20498|s1593:33.5;s1594:50
I|20500|s1593:6.69;s1595:5.08
I|20501|s1594:16.7;s1596:9.09
I|20520|d1597:20;d1598:20
I|20725|e56-92
I|21024|d1599:48.7;d1600:47.4
I|21071|n1421:35:North Tide's Run/Lordamere Lake/The Shining Strand;n1432:28:The Loch/Stonewrought Dam;n1440:25:Astranaar/Mystral Lake/Nightsong Woods;n1424:17:;n1442:6:Mirkfallon Lake
I|21153|n1434:32:Lake Nazferiti/Nesingwary's Expedition/Venture Co. Base Camp;n1416:20:The Uplands/Dandred's Fold/Misty Shore
I|22202|d1462:2.7;d1601:2.2
I|22203|d1462:0.415;d1602:0.41
I|247786|v1025,1027,1028,1030,1031,1032,1033,1036;m333:1
I|248819|v1603
I|248824|s1345:4;s896:3.1
I|248825|s1424:53.9;s1310:50.9;d1345:3.85
I|249274|n1452:59:Timbermaw Post/Winterfall Village/Frostfire Hot Springs;n1449:42:Fire Plume Ridge/The Marshlands/Terror Run;n1423:35:The Fungal Vale/Light's Hope Chapel/Browman Mill;n1447:34:Bitter Reaches/Blackmaw Hold/Ursolan;n1428:28:Dreadmaul Rock/Terror Wing Path/Blackrock Stronghold;n1448:21:Felpaw Village/Irontree Woods/Jadefire Run;n1451:20:Hive'Regal/Hive'Zora/Southwind Village;n1422:13:Gahrron's Withering/Hearthglen/Felstone Field;n2482:9:
I|249391|n1413:270:Bael Modan/Agama'gor/The Merchant Coast;n1411:162:Thunder Ridge/Razormane Grounds/Drygulch Ravine;n1426:139:Chill Breeze Valley/Gol'Bolar Quarry/The Tundrid Hills;n1429:122:Fargodeep Mine/Jasperlode Mine/Stone Cairn Lake;n1440:118:Nightsong Woods/Demon Fall Canyon/Felfire Hill;n1420:113:Nightmare Vale/Venomweb Vale/Whispering Shore;n1439:112:Twilight Shore/Mist's Edge/Twilight Vale;n1441:111:Highperch/Darkcloud Pinnacle/The Screeching Canyon;n1432:110:Stonesplinter Valley/The Loch/Silver Stream Mine;n1436:108:Jangolode Mine/The Dagger Hills/Longshore;n1417:104:Witherbark Village/Boulder'gor/Boulderfist Hall;n1412:104:Windfury Ridge/The Rolling Plains/The Golden Plains
I|249399|n1413:126:The Merchant Coast/Southern Barrens/Honor's Stand;n1434:87:Venture Co. Base Camp/The Cape of Stranglethorn/Gurubashi Arena;n1424:66:Azurelode Mine/Hillsbrad Fields/Durnholde Keep;n1437:62:Sundown Marsh/Bluegill Marsh/The Green Belt;n1440:59:Nightsong Woods/Lake Falathim/The Ruins of Ordil'Aran;n1420:54:Agamand Mills/Scarlet Watch Post/Nightmare Vale;n1442:52:The Charred Vale/Stonetalon Peak/Greatwood Vale;n1438:48:The Oracle Glade/Pools of Arlithrien/Lake Al'Ameth;n1426:47:Gol'Bolar Quarry/The Tundrid Hills/Amberstill Ranch;n1412:45:The Golden Plains/Red Rocks/Bael'dun Digsite;n1411:43:Thunder Ridge/Razormane Grounds/Scuttle Coast;n1416:42:Corrahn's Dagger/Gavin's Naze/Dalaran
I|249409|m171:40
I|249410|m171:40
I|249424|n1434:125:The Cape of Stranglethorn/Ruins of Zul'Mamwe/Mistvale Valley;n1444:81:The Twin Colossals/Ruins of Isildien/Gordunni Outpost;n1445:80:The Quagmire/The Dragonmurk/Witch Hill;n1417:73:Hammerfall/Circle of East Binding/Thoradin's Wall;n1416:58:Ruins of Alterac/The Uplands/Dandred's Fold;n1435:53:The Shifting Mire/Itharius's Cave/Stagalbog;n1425:39:Shadra'Alor/The Overlook Cliffs/Skulk Rock;n1418:28:Camp Cagg/The Dustbowl/Valley of Fangs;n1447:8:Southfury River/Haldarr Encampment
I|249425|n1425:87:Jintha'Alor/Skulk Rock/The Overlook Cliffs;n1443:73:Valley of Spears/Mannoroc Coven/Magram Village;n1446:63:The Noxious Lair/The Gaping Chasm/Sandsorrow Watch;n1418:51:Camp Cagg/Mirage Flats/Camp Boff;n1444:50:Isle of Dread/The Twin Colossals/High Wilderness;n1427:42:Firewatch Ridge/The Cauldron/The Sea of Cinders;n1447:39:Bitter Reaches/Bear's Head/The Shattered Strand;n1434:37:The Cape of Stranglethorn/Ruins of Zul'Mamwe/Wild Shore;n1428:35:Dreadmaul Rock/Terror Wing Path/Ruins of Thaurissan;n1435:33:Pool of Tears/The Shifting Mire/Stagalbog;n1445:24:Wyrmbog/The Dragonmurk/The Den of Flame;n1449:23:Lakkari Tar Pits/The Marshlands/Terror Run
I|249426|n1452:38:Darkwhisper Gorge/Frostsaber Rock/Winterfall Village;n1423:36:Pestilent Scar/The Infectis Scar/The Noxious Glade;n1447:27:Ruins of Eldarath/Thalassian Base Camp/Bitter Reaches;n1428:24:Ruins of Thaurissan/Draco'dar/Blackrock Stronghold;n1449:15:Terror Run/Fire Plume Ridge/Golakka Hot Springs
I|249427|z12-24;s888:4.11;s904:3.16;s232:0;s796:0;s1122:0;s1626:0;s462:0;s1616:0;s396:0;s608:0;s1617:0;s1088:0;s1111:0;s294:0;s291:0
I|249428|z30-58;s1604:7.46;s1439:6.25;s1422:0;s1269:0;s1023:0;s971:0;s1525:0;s1312:0;s1687:0;s897:0;s1011:0;s940:0
I|249429|z49-60;s894:5.26;s1332:4.38;s1312:0;s1134:0;s1665:0
I|249430|m171:120
I|249431|m171:215
I|249432|m202:120
I|249726|m186:275
I|249796|d1305:18.5;d1605:6.53
I|251290|m171:275
I|251291|m186:300
I|255007|d304:33.7;d305:28.5
I|255645|d1332:4.44;d959:1.83;d1331:1.02
I|260784|m202:25
I|260794|m202:100
I|260796|m202:145
I|260799|m202:175
I|260801|m202:190
I|260804|m202:215
I|260808|m202:240
I|260813|m202:275
I|260815|m202:285
I|260823|m202:300
I|272941|v47,49,51,58,61,69,101,104,106,123,165,183,191,195,198,200,204,210,211,215,218,1026
I|273125|d1606:0
I|273127|d1607:0
I|273128|d1608:0
I|273129|d1609:0
I|273130|d1610:0
I|273131|d1611:95.9
]==]
