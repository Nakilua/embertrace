-- Made by route/build_fishing.py. Do not edit by hand.
-- Everything you can fish up, what is made of it and what is inside it. From: data from Efficient Games
-- (https://efficient.games), licensed under CC BY 4.0, changed: counted and rounded; AllTheThings (MIT); QuestieDB's Forever
-- traces (GPL-3); cMaNGOS classic-db (GPL-3); forever-db (GPL-3); foreverdata's professions.json; the client's own tables
-- (wago.tools). Prices are a snapshot of many realms: Know.lua asks your own auction house first.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local J = NR.fishing.j

-- id|name|quality|section|icon|vendor copper|usual copper|w open water, p pools, f a fountain, r eaten raw, s seen in Forever,
-- n new in Forever|when it bites (w winter, s summer, d day, n night)|tip|the wish on a coin. In the album's own order
J.data.fish = [==[
6289|Raw Longjaw Mud Snapper|1|fish|133918|1|4|wrs
6291|Raw Brilliant Smallfish|1|fish|133894|1|84|wrs
6299|Sickly Looking Fish|1|fish|133914|1|5|wrs
6303|Raw Slitherskin Mackerel|1|fish|133910|1|43|wrs
6308|Raw Bristle Whisker Catfish|1|fish|133916|2|23|wrs
6317|Raw Loch Frenzy|1|fish|133889|2|87|wr
6358|Oily Blackmouth|1|fish|134302|4|124|wps
6361|Raw Rainbow Fin Albacore|1|fish|133911|2|17|wrs
6458|Oil Covered Fish|1|fish|134300|1|90|wr
6522|Deviate Fish|1|fish|134299|4|533|wps||Bites in the three oases of the Barrens, best from the schools.
12238|Darkshore Grouper|1|fish|133912|2|63|wrs
6359|Firefin Snapper|1|fish|134299|5|59|wps
21071|Raw Sagefish|1|fish|133906|25|139|prs||Hardly ever alone: look for its schools in lakes and rivers.
21153|Raw Greater Sagefish|1|fish|133907|125|205|prs||Hardly ever alone: look for its schools in lakes and rivers.
251524|Whimsyfin|1|fish|237319|4|1087|psn||New in Forever. It belongs to Redridge, but nobody has written down where its schools come up.
4603|Raw Spotted Yellowtail|1|fish|133887|4|38|wrs
6362|Raw Rockscale Cod|1|fish|133890|4|5|wrs
8365|Raw Mithril Head Trout|1|fish|133888|4|112|wrs
13422|Stonescale Eel|1|fish|133897|10|161|wps
13754|Raw Glossy Mightfish|1|fish|134301|6|70|wrs
13755|Raw Winter Squid|1|fish|133899|7|159|wrs|w|Bites in the open sea in the cold half of the year.
13756|Raw Summer Bass|1|fish|133889|9||wr|s|Bites in the open sea in the warm half of the year.
13757|Lightning Eel|1|fish|133898|10||w
13758|Raw Redgill|1|fish|133892|4|14|wrs
13759|Raw Nightfin Snapper|1|fish|133909|10|95|wr|n|A night fish. It stops biting at noon.
13760|Raw Sunscale Salmon|1|fish|133905|10|256|wrs|d|A day fish. It sleeps when the sun is down.
13888|Darkclaw Lobster|1|fish|133900|12|691|wr
13889|Raw Whitescale Salmon|1|fish|133906|5|664|wr
13890|Raw Plated Armorfish|1|fish|133890|70||w
13893|Large Raw Mightfish|1|fish|134300|15|1350|wr
6292|10 Pound Mud Snapper|1|record|133919|1000||ws
6294|12 Pound Mud Snapper|1|record|133919|1200|1214|ws
6295|15 Pound Mud Snapper|1|record|133919|1500|1914|w
6309|17 Pound Catfish|1|record|133916|1700||w
6310|19 Pound Catfish|1|record|133916|1900||ws
6311|22 Pound Catfish|1|record|133916|2200||w
6363|26 Pound Catfish|1|record|133916|2600||w
6364|32 Pound Catfish|1|record|133916|3200||w
13901|15 Pound Salmon|1|record|133888|1500|2173|w
13902|18 Pound Salmon|1|record|133888|1800|2660|w
13903|22 Pound Salmon|1|record|133888|2200|3230|w
13904|25 Pound Salmon|1|record|133888|2500|7600|w
13905|29 Pound Salmon|1|record|133888|2900||w
13906|32 Pound Salmon|1|record|133888|3200||w||It is in Forever, but we don't know where it bites yet.
13876|40 Pound Yellowtail|1|record|133892|4000|4274|w
13877|47 Pound Yellowtail|1|record|133892|4700||w
13878|53 Pound Yellowtail|1|record|133892|5300|5546|w
13879|59 Pound Yellowtail|1|record|133892|5900||w
13880|68 Pound Yellowtail|1|record|133892|6800||w
13885|34 Pound Redgill|1|record|133892|3400|3609|w
13886|37 Pound Redgill|1|record|133892|3700|3827|w
13882|42 Pound Redgill|1|record|133892|4200|4275|w
13883|45 Pound Redgill|1|record|133892|4500||w
13884|49 Pound Redgill|1|record|133892|4900||w
13887|52 Pound Redgill|1|record|133892|5200||w
13907|7 Pound Lobster|1|record|133900|700|1040|w
13908|9 Pound Lobster|1|record|133900|900|1307|w
13909|12 Pound Lobster|1|record|133900|1200|1979|w
13910|15 Pound Lobster|1|record|133900|1500|1993|w
13911|19 Pound Lobster|1|record|133900|1900|4280|w
13912|21 Pound Lobster|1|record|133900|2100||w
13913|22 Pound Lobster|1|record|133900|2200||w
13914|70 Pound Mightfish|1|record|134300|7000|8744|w
13915|85 Pound Mightfish|1|record|134300|8500||w
13916|92 Pound Mightfish|1|record|134300|9200||w
13917|103 Pound Mightfish|1|record|134300|10300||w
6307|Message in a Bottle|1|wreck|132799|1||ws||A letter from someone, washed ashore.
6351|Dented Crate|1|wreck|132765|1||w
6352|Waterlogged Crate|1|wreck|132766|1||w
6353|Small Chest|1|wreck|132594|1||ws
6354|Small Locked Chest|1|wreck|132596|1||w
6355|Sturdy Locked Chest|1|wreck|132594|1||ws
6356|Battered Chest|1|wreck|132594|1||ws
6357|Sealed Crate|1|wreck|132763|1||w
13874|Heavy Crate|1|wreck|132763|1||w
13875|Ironbound Locked Chest|1|wreck|132594|1||w
13918|Reinforced Locked Chest|1|wreck|132594|1||w
20708|Tightly Sealed Trunk|1|wreck|132594|2||ps
21113|Watertight Trunk|1|wreck|132594|2||ps
21150|Iron Bound Trunk|1|wreck|132594|2||ps
21228|Mithril Bound Trunk|1|wreck|132595|2||ps
3820|Stranglekelp|1|wreck|134191|100|179|ps||Comes up with most schools and wrecks. Herbalists pick it from the sea floor.
7070|Elemental Water|1|wreck|134714|400|741|p||From the patches of elemental water off Azshara.
7079|Globe of Water|1|wreck|134333|400|403|p||From the patches of elemental water off Azshara.
7080|Essence of Water|2|wreck|136007|400|32672|p||From the patches of elemental water off Azshara. Worth more than any fish.
20709|Rumsey Rum Light|1|wreck|132795|50|59|ps
21114|Rumsey Rum Dark|1|wreck|132791|50|517|ps
21151|Rumsey Rum Black Label|1|wreck|132791|50|1320|ps
6643|Bloated Brilliant Smallfish|2|full|133894|6||ws
6644|Bloated Mackerel|1|full|133910|6||w||It is in Forever, but we don't know where it bites yet.
6645|Bloated Mud Snapper|2|full|133917|25||w
6646|Bloated Albacore|1|full|133913|31||w||It is in Forever, but we don't know where it bites yet.
6647|Bloated Bristle Whisker Catfish|2|full|133916|40||w
7973|Big-mouth Clam|1|full|134433|46||w
8366|Bloated Mithril Head Trout|2|full|133888|100||ws
13881|Bloated Redgill|2|full|133892|100||w
13891|Bloated Whitescale Salmon|2|full|133906|100||w
21162|Bloated Oily Blackmouth|2|full|134302|25||w||It is in Forever, but we don't know where it bites yet.
21163|Bloated Firefin Snapper|2|full|134299|40||w||It is in Forever, but we don't know where it bites yet.
21164|Bloated Rockscale Cod|2|full|133890|100||ws||Fished up once in Stranglethorn Vale.
21243|Bloated Glossy Mightfish|2|full|134301|100||w||It is in Forever, but we don't know where it bites yet.
118|Minor Healing Potion|1|odd|134829|5||w
858|Lesser Healing Potion|1|odd|134830|25||ws
929|Healing Potion|1|odd|134831|75|92|w
1710|Greater Healing Potion|1|odd|134832|125|319|ws
2455|Minor Mana Potion|1|odd|134850|10|14|ws
2962|Burnt Leather Breeches|2|odd|134586|120|569|ws||Fished up once on Zephras Isle.
3385|Lesser Mana Potion|1|odd|134851|30|34|ws
3827|Mana Potion|1|odd|134852|120|142|ws
3857|Coal|1|odd|134579|125|429|w||Out of the lava on Fire Plume Ridge in Un'Goro.
3928|Superior Healing Potion|1|odd|134833|250|287|w
6149|Greater Mana Potion|1|odd|134853|120|216|w
6297|Old Skull|0|odd|133731|7|80|ws
6301|Old Teamster's Skull|0|odd|133728|20||w
6360|Steelscale Crushfish|2|odd|133890|2581||w||A fish you can hit people with. Very rare, off the coasts of Hillsbrad, Wetlands and Ashenvale.
6455|Old Wagonwheel|0|odd|134955|4||w
6456|Acidic Slime|0|odd|134437|3|95|w
6457|Rusted Engineering Parts|0|odd|134064|4|89|w
6519|Pioneer Bracers|1|odd|132611|36|190|ws||Fished up once on Zephras Isle.
6577|Defender Gauntlets|2|odd|132945|649|930|ws||Fished up once in Stonetalon.
6651|Broken Wine Bottle|1|odd|132797|234||w||Somebody had a good evening by the Sludge Fen.
8350|The 1 Ring|2|odd|133345|1130|128250|w||One cast in two thousand in the old game, in cities and old rivers.
13443|Superior Mana Potion|1|odd|134854|400|3010|w
13446|Major Healing Potion|1|odd|134834|1000|2422|w
19975|Zulian Mudskunk|1|odd|133891|||p||Only in the muddy pools inside Zul'Gurub, to call up what lives there.
288206|Recipe: Draught of Water Walking|1|odd|134939||100698|wsn||Seen once in Forever, and nobody wrote down where.
286304|A Footman's Copper Coin|0|coin|237283|1||fsn||Out of the fountain in the City of Dalaran.|Wish I had that cousin of mine's duty to do nothing more than lug wood around carelessly...
286306|Vargoth's Copper Coin|0|coin|237283|1||fsn||Out of the fountain in the City of Dalaran.|I wish Captain Sanders would hurry up with my shipment of wine.
286307|Ansirem's Copper Coin|0|coin|237283|1||fsn||Out of the fountain in the City of Dalaran.|I wish for happiness and acceptance for my daughter. She feels so out of place here...
286308|Attumen's Copper Coin|0|coin|237283|1||fsn||Out of the fountain in the City of Dalaran.|Can I have a more comfortable saddle? My hindquarters ache.
286309|Danath's Copper Coin|0|coin|237283|1||fsn||Out of the fountain in the City of Dalaran.|I hope a troll dies, right... NOW.
286310|Elling Trias' Copper Coin|0|coin|237283|1||fsn||Out of the fountain in the City of Dalaran.|Being a rogue is hard work. Someday I hope to pursue my life's one true passion...
286311|Falstad Wildhammer's Copper Coin|0|coin|237283|1||fsn||Out of the fountain in the City of Dalaran.|I hope I end up in another book eventually.
286312|Inigo's Copper Coin|0|coin|237283|1||fsn||Out of the fountain in the City of Dalaran.|I wish I had my father back...
286313|Landro Longshot's Copper Coin|0|coin|237283|1||fsn||Out of the fountain in the City of Dalaran.|I wish I'd kept that coin...
286314|Squire Rowan's Copper Coin|0|coin|237283|1||fsn||Out of the fountain in the City of Dalaran.|I wish people would stop knocking my toys off the shelf.
286315|Rath'mael's Copper Coin|0|coin|237283|1||fsn||Out of the fountain in the City of Dalaran.|I could have used this copper for something productive. Perhaps something with string and a machine.
286316|Mason's Copper Coin|0|coin|237283|1||fsn||Out of the fountain in the City of Dalaran.|It's not even magical here.
286317|Ofalo's Copper Coin|0|coin|237283|1||fsn||Out of the fountain in the City of Dalaran.|How does a tavern run out of ale!
286318|Sair's Copper Coin|0|coin|237283|1||fsn||Out of the fountain in the City of Dalaran.|I miss my sword and shield. I feel so naked without my sword and shield.
286263|Muradin Bronzebeard's Silver Coin|0|coin|237282|3||fsn||Out of the fountain in the City of Dalaran.|May the Holy Light protect us on our expedition to the frozen north.
286264|Aegwynn's Silver Coin|0|coin|237282|3||fsn||Out of the fountain in the City of Dalaran.|I really wish you mages would get your heads out from inside your own... books.
286265|Alleria's Silver Coin|0|coin|237282|3||fsn||Out of the fountain in the City of Dalaran.|May my sisters realize their full potential, the name Windrunner known as a result of their deeds.
286266|Antonidas' Silver Coin|0|coin|237282|3||fsn||Out of the fountain in the City of Dalaran.|Grant me the strength to accept the things that I cannot change, the courage to change the things I can, and the wisdom to know the difference.
286267|Arcanist Doan's Silver Coin|0|coin|237282|3||fsn||Out of the fountain in the City of Dalaran.|Oh, why won't you notice me? Abbendis, I would follow you anywhere. I wish you would notice me...
286268|Fandral Staghelm's Silver Coin|0|coin|237282|3||fsn||Out of the fountain in the City of Dalaran.|I pray that when the time comes, I will have the strength to thwart the forces beyond the gate.
286270|High Tinker Mekkatorque's Silver Coin|0|coin|237282|3||fsn||Out of the fountain in the City of Dalaran.|How does this fountain even work? I wonder if I could make one.
286271|Khadgar's Silver Coin|0|coin|237282|3||fsn||Out of the fountain in the City of Dalaran.|Turalyon and Alleria, wherever you are, may you be well.
286272|King Terenas Menethil's Silver Coin|0|coin|237282|3||fsn||Out of the fountain in the City of Dalaran.|May my son Arthas always act in the best interest of his people.
286273|Maiev Shadowsong's Silver Coin|0|coin|237282|3||fsn||Out of the fountain in the City of Dalaran.|Where's Illidan?
286274|Medivh's Silver Coin|0|coin|237282|3||fsn||Out of the fountain in the City of Dalaran.|<You sense the ringing of three tones in your head, the third barely audible under the others' din.>
286275|Prince Magni Bronzebeard's Silver Coin|0|coin|237282|3||fsn||Out of the fountain in the City of Dalaran.|I hope that my father and brothers outlive me. I'll not make much of a king.
286328|Elaadrin Evengale's Silver Coin|0|coin|237282|3||fsn||Out of the fountain in the City of Dalaran.|How do I prove they copied us with this fountain?
286279|Anduin Wrynn's Gold Coin|0|coin|237281|4||fn||Out of the fountain in the City of Dalaran.|I wish I would grow up, it feels like I've been 10 for years.
286280|Uther Lightbringer's Gold Coin|0|coin|237281|4||fsn||Out of the fountain in the City of Dalaran.|Young Arthas must learn patience to temper his power. I will pray that he one day learns how to lead with care rather than force.
286281|Arthas' Gold Coin|0|coin|237281|4||fn||Out of the fountain in the City of Dalaran.|Already, I've a kingdom in my prospects, a land to rule. What to ask for? Perhaps a frozen scone...
286283|Arugal's Gold Coin|0|coin|237281|4||fsn||Out of the fountain in the City of Dalaran.|I wish someday to retire to my own tidy little estate, with a bunch of pet dogs to keep me company.
286284|Brann Bronzebeard's Gold Coin|0|coin|237281|4||fsn||Out of the fountain in the City of Dalaran.|Brann Bronzebeard was here.
286287|Kel'Thuzad's Gold Coin|0|coin|237281|4||fn||Out of the fountain in the City of Dalaran.|Sometimes... I wish someone would come along and just give me a big, long hug.
286288|Lady Jaina Proudmoore's Gold Coin|0|coin|237281|4||fn||Out of the fountain in the City of Dalaran.|Arthas, my love, please come back to me.
286290|Lady Katrana Prestor's Gold Coin|0|coin|237281|4||fn||Out of the fountain in the City of Dalaran.|Listen, little wishing fountain. You'll give me all your power if you know what's good for you.
286291|Sylvanas Windrunner's Gold Coin|0|coin|237281|4||fsn||Out of the fountain in the City of Dalaran.|I hope my sisters and I can grow up and get married together. This coin appears to be very old.
286292|Tirion Fordring's Gold Coin|0|coin|237281|4||fsn||Out of the fountain in the City of Dalaran.|It is my wish that my dear Taelan will grow strong enough to defend the people he cares for.
286293|Archimonde's Gold Coin|0|coin|237281|4||fn||Out of the fountain in the City of Dalaran.|I wish to know how you survived my wrath, little fountain.
286294|Valdrus Blackthorne's Gold Coin|0|coin|237281|4||fn||Out of the fountain in the City of Dalaran.|Explain my dreams, little fountain. Why must I always be viewing my kin from above and moving them like pawns?
286298|Umbrinoth's Gold Coin|0|coin|237281|4||fn||Out of the fountain in the City of Dalaran.|It seems my moonlighting days as a postal worker are coming to an end.
286299|Thrall's Gold Coin|0|coin|237281|4||fsn||Out of the fountain in the City of Dalaran.|Grom, may you rest well, old friend.
286300|Sonya Darkhallow's Gold Coin|0|coin|237281|4||fn||Out of the fountain in the City of Dalaran.|This doesn't make sense. Why am I putting a coin in a fountain?
286302|Zarla Ober's Gold Coin|0|coin|237281|4||fsn||Out of the fountain in the City of Dalaran.|The amount of coins shining in the pool. Maybe no one will notice if I take just one.
286327|Rhonin's Gold Coin|0|coin|237281|4||fn||Out of the fountain in the City of Dalaran.|Here you go, Nozdormu. What was I supposed to do after this?
1467|Spotted Sunfish|1|quest|133888|||w||For Selling Fish, in Redridge.
6717|Gaffer Jack|1|quest|132996|||w||For Gaffer Jacks, in Darkshore.
6718|Electropeller|1|quest|134065|||w||For Electropellers, in Darkshore.
16967|Feralas Ahi|1|quest|134300|||ws||One of the four Nat Pagle asks for.
16968|Sar'theris Striker|1|quest|133918|||ws||One of the four Nat Pagle asks for.
16969|Savage Coast Blue Sailfin|1|quest|133894|||ws||One of the four Nat Pagle asks for.
16970|Misty Reed Mahi Mahi|1|quest|133907|||ws||One of the four Nat Pagle asks for.
19803|Brownell's Blue Striped Racer|2|contest|133896|||p||Fishbot 5000 gives you boots for it.
19805|Keefer's Angelfish|2|contest|133894|||p||Fishbot 5000 gives you a hat for it.
19806|Dezian Queenfish|2|contest|133895|||p||Fishbot 5000 gives you a fishing line for it.
19807|Speckled Tastyfish|1|contest|133907|||p||Bring 40 to Riggle Bassbait before anyone else and the contest is yours.
19808|Rockhide Strongfish|2|contest|133913|15556||p||A fish you can hit people with. One in a thousand from the contest schools.
]==]

-- catch|skill|spell|name|learned at|yellow,green,grey|how many it takes|other things item:n,...|makes item|how many|learned from (s known from
-- the start, t trainer, v vendor, q quest, d drop, w world drop, r reputation, f lies somewhere, u nobody knows)|recipe item|who sells or drops it|quest.
-- "id#n": this many recipes take it, the best paid are here
J.data.recipes = [==[
6289|185|7753|Longjaw Mud Snapper|50|90,110,130|1||4592||v|6328|66,1684,3027,4574,257006
6291|185|7751|Brilliant Smallfish|1|45,65,85|1||6290||v|6325|66,1684,3029,3550
6291|356|1229745|Fish Bowl|20|20,20,20|1|3371:1|279967||q|||Camping 101: Fishing
6303|185|7752|Slitherskin Mackerel|1|45,65,85|1||787||v|6326|3550,5162,5942,10118,257006
6308|185|7755|Bristle Whisker Catfish|100|140,160,180|1||4593||v|6330|2383,2397,3027,3497,5494,260487
6317|185|7754|Loch Frenzy Delight|50|90,110,130|1|2678:1|6316||v|6329|1684
6358|171|7836|Blackmouth Oil|80|80,90,100|2|3371:1|6370||t
6361|185|7827|Rainbow Fin Albacore|50|90,110,130|1||5095||v|6368|3178,3333,3497,4307,4553,260487
6522|185|8238|Savory Deviate Delight|85|125,145,165|1|2678:1|6657||d|6661|3381,3256
6522|171|8240|Elixir of Giant Growth|90|120,140,160|1|2449:1,3371:1|6662||d|6663|3238
6359|171|7837|Fire Oil|130|150,160,170|2|3371:1|6371|2|t
21071|185|25704|Smoked Sagefish|80|120,140,160|1|2678:1|21072||v|21099|2381,2397,2664,3027,3085,251905,257006,259962
21153|185|25954|Sagefish Delight|175|215,235,255|1|2692:1|21217||v|21219|2381,2397,2664,3027,3085,251905,257006,259962
251524|185|1252566|Savory Whimsyfin Delight|85|125,145,165|1|2678:1|251525||d|251526|1083,334
4603|185|18238|Spotted Yellowtail|225|265,285,305|1||6887||v|13939|8137
4603|185|1225762|Specklefin Feast|280|290,300,310|12|12184:4,6362:3,239017:1|238641||u|238649
6362|185|7828|Rockscale Cod|175|190,210,230|1||4594||v|6369|2383,2664,3178,3333,4574
6362|185|1225762|Specklefin Feast|280|290,300,310|3|4603:12,12184:4,239017:1|238641||u|238649
8365|356|1262990|Fishing Rack|140|140,140,140|2|4470:2,8925:1|279965||d|273141|6243
8365|185|20916|Mithril Headed Trout|175|215,235,255|1||8364||v|17062|2383,2664,3178,3333,4574
13422|171|17551|Stonescale Oil|250|250,255,260|1|3372:1|13423|2|t
13754|185|18239|Cooked Glossy Mightfish|225|265,285,305|1|3713:1|13927||v|13940|2664
13755|185|18240|Grilled Squid|240|280,300,320|1|3713:1|13928||v|13942|8137
13756|185|18242|Hot Smoked Bass|240|280,300,320|1|2692:2|13929||v|13943|2664
13758|185|18241|Filet of Redgill|225|265,285,305|1||13930||v|13941|2664
13758|185|470370|Smoked Redgill|300|325,345,365|1||232438||u|232443
13759|185|18243|Nightfin Soup|250|290,310,330|1|159:1|13931||v|13945|8137
13760|185|18244|Poached Sunscale Salmon|250|290,310,330|1||13932||v|13946|8137
13888|185|18245|Lobster Stew|275|315,335,355|1|159:1|13933||v|13947|7947,8145
13888|185|1225763|Grand Lobster Banquet|280|290,300,310|12|3712:4,3404:3,239017:1|238642||u|238650
13889|185|18247|Baked Salmon|275|315,335,355|1|3713:1|13935||v|13949|7947,8145
13890|185|1319313|Plated Armorfish|225|245,250,255|1|3713:1|286152||f|286153|694054
13893|185|18246|Mightfish Steak|275|315,335,355|1|2692:1,3713:1|13934||v|13948|7947,8145
3820|171|7179|Draught of Water Breathing|90|120,140,160|1|6370:2,3371:1|5996||t
3820|171|3173|Lesser Mana Potion|120|145,165,185|1|785:1,3371:1|3385||t
3820|171|3177|Elixir of Lesser Defense|130|155,175,195|1|3355:1,3372:1|3389||t
3820|171|6624|Free Action Potion|150|175,195,215|1|6370:2,3372:1|5634||v|5642|3348,4226,5178
3820|171|3452|Mana Potion|160|180,200,220|1|3356:1,3372:1|3827||t
3820|171|11449|Elixir of Agility|185|205,225,245|1|3821:1,3372:1|8949||t
3820|171|7259|Nature Protection Potion|190|210,230,250|1|3357:1,3372:1|6052||v|6057|2848,5594,8157,8158
3820|171|426607|Elixir of Coalesced Regret|90|90,100,110|5|3372:1,3369:5,11083:1|210708||u|210709
7070#20
7070|197|8766|Azure Silk Belt|140|160,175,190|1|4305:4,6260:2,2321:2,7071:1|7052||t
7070|165|1255076|Skycaller's Leather Belt|150|155,155,155|1|4234:8,4233:2|252522||t|252831
7070|197|8770|Robe of Power|155|175,190,205|2|4339:2,7067:2,7068:2,7069:2,4291:2|7054||t
7070|165|9198|Frost Leather Cloak|155|175,185,195|2|4234:6,7067:2,2321:2|7377||t
7070|164|21913|Edge of Winter|165|190,202,215|2|3859:10,3829:1,7069:2,4234:2|17704||q|17706||A Smokywood Pastures' Thank You!
7070|165|1255066|Skycaller's Leather Gloves|175|195,205,215|1|4234:16,4236:2,249428:2,4291:2,249427:1|252529||r|252841
7070|165|1255010|Skycaller's Mail Boots|200|205,205,205|2|4234:8,4233:2|252563||d|252897|10080,10081,6906,7604
7070|165|1255061|Skycaller's Leather Shoes|200|205,205,205|2|4234:8,4233:2|252532||d|252846|3977
7070|129|1259344|Superior Poultice|210|225,255,285|1|2692:1,2596:1|255718|3|d|255727|2243
7070|171|17575|Greater Frost Protection Potion|290|305,325,345|1|13463:1,8925:1|13456||d|13495|7428
7079#28
7079|164|1252309|Justicar's Belt|150|155,155,155|2|3575:6,3486:2|250560||t|251412
7079|197|1257427|Frothing Slippers|150|145,145,145|1|4339:8,8343:4,249430:1,249409:1|254003||t|254004
7079|197|1257437|Frothing Handwraps|165|185,200,215|2|4339:6,8343:4,249430:2,249409:1|254023||r|254024
7079|197|12062|Stormcloth Pants|185|200,215,230|2|4339:4,8343:2|10010||d|254681|4658
7079|197|12063|Stormcloth Gloves|185|200,215,230|2|4339:3,8343:2|10011||v|254682|253139,253140
7079|197|12083|Stormcloth Headband|200|215,230,245|4|4339:4,8343:2|10032||d|254684|4334
7079|197|12087|Stormcloth Shoulders|200|215,230,245|6|4339:5,8343:3|10038||d|254685|5856
7079|197|12090|Stormcloth Boots|205|220,235,250|6|4339:6,8343:3,4304:2|10039||d|254686|5333
7079|197|18403|Frostweave Tunic|210|225,240,255|2|14048:5,14341:1|13869||d|14466|10184
7079|202|26011|Tranquil Mechanical Yeti|320|320,330,340|2|15407:1,15994:4,18631:2,10558:1|21277||q|||A Yeti of Your Own
7080#53
7080|165|23705|Dawn Treaders|265|285,295,305|4|8170:30,12809:2,15407:2,14341:2|19052||r|19328
7080|165|16661|Storm Gauntlets|270|290,300,310|4|8170:20,12810:4,12361:4,14341:1|12632||v|12703|11278
7080|197|22866|Belt of the Archmage|295|310,325,340|10|14048:16,9210:8,14342:8,7078:10,14344:4,14341:6,249431:10|18405||d|18414|14338
7080|197|1297125|Swarmtender's Footpads|295|295,297,300|3|14048:5,14343:1,14341:6|275609||r|275585
7080|165|1297137|Broodwatcher's Treaders|295|295,297,300|3|15408:6,12810:3,14341:6|275621||r|275597
7080|164|16744|Enchanted Thorium Leggings|300|320,330,340|6|12360:10,12655:20,12361:2,12364:1|12619||q|12726||Enchanted Thorium Platemail: Volume II
7080|164|16745|Enchanted Thorium Breastplate|300|320,330,340|4|12360:8,12655:24,7076:4,12364:2,12800:2|12618||q|12727||Enchanted Thorium Platemail: Volume I
7080|165|22927|Hide of the Wild|300|320,330,340|10|8170:30,12803:12,18512:8,15407:3,14341:8|18510||d|18518|14338
7080|165|1255015|Dawn Armor|300|320,330,340|20|12810:6,12809:10,249429:10,15407:4,14341:10,248825:20|252483||d|252892|11443
7080|165|1255016|Living Crown|300|320,330,340|20|8170:20,12803:20,249429:10,15407:4,14341:10,248825:20|252561||d|252891|11462
118|197|1257369|Novice Ardent's Sash|35|55,55,55|2|2996:8,2321:2|253887||t|253888
929|197|8782|Truefaith Gloves|125|145,160,175|4|4305:3,4234:2,2321:1|7049||d|7091|14269,14457
2455|197|1257368|Novice Arcanist's Sash|35|55,55,55|2|2996:8,2321:2|253885||t|253886
2455|165|1255124|Mystic Medium Armor Kit|80|95,102,110|2|2313:1,10940:2|252436||v|252783|3005,3366,4225,5128
3385|165|1255096|Mystic Heavy Armor Kit|135|155,165,175|2|4265:1,11083:2|252452||v|252811|3005,4225,7854
3827|197|3861|Long Silken Cloak|150|170,185,200|1|4305:4,4291:1|4326||t
3827|197|8802|Crimson Silk Robe|170|185,200,215|2|4305:8,7068:4,2604:4,4291:1|7063||v|7088|6568
3827|165|1255074|Mystic Thick Armor Kit|185|205,215,225|2|8173:1,11137:2|252462||v|252833|253139,253140
3857|186|3569|Smelt Steel|165|165,165,165|1|3575:1|3859||t
3857|186|1249637|Smelt Azerothium|275|275,275,275|1|249426:2|249726||t
]==]

-- item|average copper inside, at the auction house|at a vendor|times opened in Forever|other things that can be in it|item:percent,... (the
-- original game's) or item:=times, where what players found in Forever is not what the old game gave
J.data.boxes = [==[
6307|218|62|1|47|954:11,955:11,1181:11,3012:11,3013:11,6304:10,1180:5,1478:5,1712:5,6305:5,6306:2.5
6351|318|31|||4364:47,4359:29,4363:17,4361:7.2,2318:4.6
6352|1189|776|1||4377:37,4363:28,4364:15,4371:11,4382:9.8,6304:1.2,18683:1.2
6353|250|74|1|8|2318:31,2996:18,2319:15,2997:8,1793:3.4,1505:2.3,3376:2.3,1499:1.1,1501:1.1,1731:1.1,1738:1.1,1740:1.1,1769:1.1,1770:1.1
6354|479|219||34|2319:38,2997:28,4234:9.2,1805:2.6,4305:2.6,1746:1.3,1758:1.3,1772:1.3,1774:1.3,1783:1.3,1784:1.3,1785:1.3,1800:1.3,2222:1.3
6355|528|310||14|2319:30,2997:27,4234:16,4305:16,3816:1.4
6356|112|52|3|9|2996:38,2318:34,1415:17,2212:2.6,2642:2.1,1422:1.5,1429:1.5,2213:1.5,2643:1.5,2644:1.5,2648:1.5,3370:1.5,1419:1,1423:1
6357|632|286|||4377:60,4387:25,4382:11,4389:4.3
13874|1660|516|||10505:61,10561:31,7974:9.1,9060:4.2,9061:3.8
13875|2247|1498||26|4234:33,4305:31,3961:17,4304:13,4339:13,3967:2,5503:1.7,2997:1.2,3943:1
13918|2802|1617||6|4339:52,4304:28,8170:14,4234:4.8,4414:4.8,8256:4.8
20708|478|190|12|26|2996:51,2318:50,2319:30,2997:30,2455:20,858:20
21113|1233|610|5|35|2997:41,2319:38,4305:31,4234:29,929:21,3385:18
21150|2507|1509|50|14|4305:41,4234:40,4304:30,4339:29,1710:20,3827:20,1725:1.2
21228|5183|2928|14|22|4304:40,4339:40,14048:30,8170:29,6149:20,3928:20
6643|||1||774:=1,6291:=1
6645|||1||6289:=1
6647|893|509||22|1206:47,1705:30,1529:12,1210:8
7973|390|316|319||7974:100,7971:4,5500:3,5498:2,13926:2
8366|||3||7073:=3,8365:=3
13881|3007|2695||22|7909:40,7910:30,3864:20,12799:7
13891|16598|7768||20|7910:19,12361:19,12364:19,12799:19,12800:19
21162|||3||6358:=3,7073:=3
21163|||3||4874:=3,6359:=2
21164|||2||1529:=2,6362:=2
21243|||2||5567:=2,13754:=2
]==]
