-- Made by route/build_fishing.py. Do not edit by hand.
-- Rods, lures and all that makes you a better fisher, who sells and teaches it, and the quests about fishing. From: data from
-- Efficient Games (https://efficient.games), licensed under CC BY 4.0, changed: sorted and shortened; AllTheThings (MIT); pfQuest
-- (MIT); cMaNGOS classic-db (GPL-3) and its server code (GPL-2, how skill rises); forever-db (GPL-3); the client's own tables
-- (wago.tools).
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local J = NR.fishing.j

-- group|item|name|icon|Fishing it adds|skill it wants|level|slot or kind|minutes it lasts|Fishing when used|quality|side|map,x,y|price|s sold in
-- shops, n new in Forever, u nobody knows from where, o only once|how you get it|a line about it
J.data.tackle = [==[
rod|6256|Fishing Pole|132932|0|||rod|||q1|||23|s|Shops that sell fishing gear have it|Every fisher starts here. No bonus, but you cannot cast without a pole.
rod|12225|Blump Family Fishing Pole|132932|3|1||rod|||q1|A|1439,36.1,44.9|||From the quest The Family and the Fishing Pole|A gift from Gubber Blump in Auberdine for six Darkshore Grouper.
rod|6365|Strong Fishing Pole|132932|5|10|5|rod|||q1|||901|s|Fishing shops sell it, one or two at a time|Only one on the shelf at a time. If it is gone, come back later.
rod|285094|Ravaged Fishing Pole|132932||50|20|rod|||q1||1445,57.8,61.6||n|Lord Angler in Dustwallow Marsh carries it|Lord Angler, a rare mob in Dustwallow Marsh, carries it.
rod|19022|Nat Pagle's Extreme Angler FC-5000|132931|25|100||rod|||q2|H|1425,80.2,81.4|||From the quest Snapjaws, Mon!|Kill 15 Saltwater Snapjaws for Katoom in Revantusk Village.
rod|6367|Big Iron Fishing Pole|132931|20|100|25|rod|||q1||1443,20,73.6|||Out of a Shellfish Trap|Found in the Shellfish Traps in the sea off Shadowprey Village. The traps only open while you are on Fish in a Bucket, and you can only take that one while you are on Catch of the Day. So do not hand in Catch of the Day until you have the pole. It is not soulbound, so a Horde fisher can sell it on.
rod|19970|Arcanite Fishing Pole|132931|35|300||rod|||q3||1434,27.4,76.9|||A prize of the Stranglethorn contest|For the winner of the Stranglethorn contest, once a week. The best pole there is.
lure|6529|Shiny Bauble|134335|25|||lure|10||q1|||50|s|Shops that sell fishing gear have it|The first lure, and any fisher can use it. Most trade shops and fishing shops have it.
lure|268880|"Secret" Bait|4554362|25|||lure|10||q1||||nu|Nobody has said yet where it comes from|Works just like a Shiny Bauble. None of our sources says where it comes from.
lure|6530|Nightcrawlers|134324|50|50||lure|10||q1|||100|s|Shops that sell fishing gear have it|Sold with the fishing gear. Ghouls carry them too.
lure|6811|Aquadynamic Fish Lens|134440|50|50||lure|10||q1|A|1439,37,44|||From the quest Electropellers|Twenty of them for finding the Electropellers in Darkshore.
lure|291005|Camper's Lure|134895|60|50||lure|5||q1||1428,65.4,24.6||n|Out of a Fishing Rack|Take some from a Fishing Rack or a Fishing Hut at a camp. You can hold five.
lure|6532|Bright Baubles|134139|75|100||lure|10||q1|||250|s|Shops that sell fishing gear have it|The strongest lure you can always buy. It lasts 10 minutes.
lure|7307|Flesh Eating Worm|134324|75|100||lure|10||q1||1431,25,35.8|||Rotted One in Duskwood carries it|The Rotted One in Duskwood carries them.
lure|6533|Aquadynamic Fish Attractor|133982|100|100||lure|5||q1|||250|s|Fishing shops sell it, one or two at a time|The strongest lure. Fishing shops keep only one or two at a time. Engineers make three at once.
gear|7996|Worn Fishing Hat|133133|5|1|15|head|||q1||||u|Nobody has said yet where it comes from|It is in the game files, but none of our sources says how to get it.
gear|19972|Lucky Fishing Hat|133152|5|1||head|||q2||1434,27.4,76.9|||A prize of the Stranglethorn contest|Give Fishbot 5000 a Keefer's Angelfish during the contest.
gear|259846|Wide-Brimmed Fishing Hat|5221394|0|1||head|10|25|q2||||nu|Nobody has said yet where it comes from|No bonus just for wearing it. Use it for a free lure on your pole: +25 for 10 minutes, every 10 minutes.
gear|11152|Enchant Gloves - Fishing||2|||hands||||||||Any enchanter who knows it can put it on|Any enchanter who knows it can put it on the gloves you wear.
gear|19969|Nat Pagle's Extreme Anglin' Boots|132543|5|1||feet|||q2||1434,27.4,76.9|||A prize of the Stranglethorn contest|Give Fishbot 5000 a Brownell's Blue Striped Racer during the contest.
gear|19971|High Test Eternium Fishing Line|132893|5|150||line|||q2||1434,27.4,76.9|||A prize of the Stranglethorn contest|Give Fishbot 5000 a Dezian Queenfish during the contest. It stays on the pole for good.
charm|6316|Loch Frenzy Delight|134712|3||5|food|15||q1|||||Cook it from Raw Loch Frenzy, once your Cooking is 50|Sit and eat it for ten seconds. One food at a time.
charm|5476|Fillet of Frenzy|133891|5||5|food|15||q1|||||Cook it from Soft Frenzy Flesh, once your Cooking is 50|Sit and eat it for ten seconds. One food at a time.
charm|4593|Bristle Whisker Catfish|133916|8||15|food|15||q1|||||Cook it from Raw Bristle Whisker Catfish, once your Cooking is 100|Sit and eat it for ten seconds. One food at a time.
charm|4594|Rockscale Cod|133890|12||25|food|15||q1|||||Cook it from Raw Rockscale Cod, once your Cooking is 175|Sit and eat it for ten seconds. One food at a time.
charm|13930|Filet of Redgill|133892|18||35|food|15||q1|||||Cook it from Raw Redgill, once your Cooking is 225|Sit and eat it for ten seconds. One food at a time.
charm|8957|Spinefin Halibut|133908|18||45|food|15||q1|||||Cook it from Raw Spinefin Halibut|Sit and eat it for ten seconds. We don't know yet where the recipe comes from.
charm|286732|Shiny Silver Coin|237282|30|||coin|30|||A|1429,47.5,62.3||no|From the quest Bottles and Baubles|Toss it in the water. One coin from Lee Brown in Elwynn Forest, so save it for a hard spot.
charm|279967|Fish Bowl|4777763||20||camp|||||||n|Any fishing trainer teaches it for 1 silver, once your Fishing is 20|Sit by it and all your stats go up 8% for an hour. It does not add to Blessing of Kings.
charm|279965|Fishing Rack|1053359||140||camp|||||||n|Blueprint: Fishing Rack, from Gelihast in Blackfathom Deeps|Take Camper's Lures from it, sit by it, and for an hour your fishing brings up extra things. It does what the Fish Bowl does too.
charm|279966|Fishing Hut|132930||300||camp|||||||n|Blueprint: Fishing Hut, from Jammal'an the Prophet in the Sunken Temple|Take Camper's Lures from it, sit by it, and for an hour your fishing brings up better extra things. It does what the Fish Bowl does too.
charm|19979|Hook of the Master Angler|||||toy|||||1434,27.4,76.8|||Jang in Booty Bay trades it for the contest winner's coin|A trinket that turns you into a fish: you breathe water and swim faster.
charm|276274|Surfer Shoes|||||toy|||||1434,27.4,76.8||n|Jang in Booty Bay trades it for the contest winner's coin|Use them to walk on water for 5 minutes, once an hour. Being hit ends it.
charm|259890|Deep-Sea Waders|||||toy||||H|1447,21.8,52||n|From the quest Winter Frontier Fishery|Use them to walk on water for a minute, every half hour.
charm|276273|Empty Fish Bucket|||||toy|||||1434,27.4,76.8||n|Jang in Booty Bay trades it for the contest winner's coin|To carry in your other hand, for looks.
charm|276272|Master Angler's Fishing Hat|||||toy|||||1434,27.4,76.8||n|Jang in Booty Bay trades it for the contest winner's coin|For looks. It has no Fishing on it.
]==]

-- who (see people)|what of ours they sell, * = one or two at a time
J.data.shops = [==[
66|6256,6529
777|6256,6529,6530
843|6256,6529,6530
960|6530,6532
989|6256,6530,6532
1148|6256,6530,6532
1250|6256,6529
1286|6256,6529,6530,6532
1456|6530,6532
1465|6256,6529,6530
1678|6256,6365,6529,6530,6532,6533*
1684|6256,6365,6529,6530,6532,6533*
1692|6256,6529
2118|6256,6529
2381|6530,6532
2383|6256,6365,6529,6530,6532,6533
2393|6530,6532
2626|6256,6365,6529,6530,6532,6533*,16083
2810|6256,6530,6532
2821|6256,6530,6532
3029|6256,6365,6529,6530,6532,6533*
3081|6256,6529
3168|6256,6529
3178|6256,6365,6529,6530,6532,6533*
3187|6256,6529
3333|6256,6365,6529,6530,6532,6533*
3367|6256,6529,6530,6532
3482|6256,6529,6530
3497|6256,6365*,6529,6530,6532,6533*
3499|6256,6529,6530
3550|6256,6365*,6529,6530,6532,6533*
3556|6256,6529,6530
3572|6256,6365,6529,6530,6532,6533*
3614|6256,6529
3779|6256,6530,6532
3954|6256,6530,6532
3955|6256,6530,6532
4194|6256,6529,6530
4222|6256,6365,6529,6530,6532,6533*
4229|6256,6530,6532
4561|6256,6529,6530,6532
4574|6256,6365,6529,6530,6532,6533*
4775|6256,6529,6530,6532
4877|6530,6532
4897|6256,6530,6532
5100|6530,6532
5162|6256,6365,6529,6530,6532,6533
5163|6530,6532
5494|6256,6365,6529,6530,6532,6533
5817|6256,6529,6530,6532
5940|6256,6365,6529,6530,6532,6533*
5942|6256,6365,6529,6530,6532,6533
6301|6256,6529,6530,6532
7945|6256,6365,6529,6530,6532,6533
7947|6256,6530,6532
8145|6256,6530,6532
8363|6256,6529,6530,6532
8508|6256,6365,6529,6530,6532,6533
8934|6256,6529,6530,6532
9636|6530,6532
10118|6256,6365,6529,6530,6532,6533*
10216|6256,6529
11189|6256,6530,6532
12022|6256,6530,6532
12028|6256,6529,6530,6532
12031|6256,6365,6529,6530,6532,6533
12043|6256,6529,6530
12245|6256,6530,6532
12941|6256,6530,6532
12957|6256,6530,6532
12958|6256,6530,6532
12962|6256,6365,6529,6530,6532,6533*
14740|6256,6365*,6529,6530,6532,6533*
15179|6256,6530,6532
251992|6256
252449|6256,6529,6530
254360|6256,6529,6530
255701|6256,6530,6532
256629|6530,6532
257008|6256,6365*,6529,6530,6532,6533*
260487|6256,6529,6530,6532
260559|6256,6530,6532
]==]

-- who teaches Fishing (see people)
J.data.trainers = [==[
1651,1680,1683,1700,2367,2834,3028,3179,3332,3607,4156,4573,5161,5493,5690,5938,5941,7946,12032,12961,14740,251992,255877,257008,260558
]==]

-- up to|name|level|skill|price|book|who|how
J.data.ranks = [==[
75|Apprentice|1||100|||Any fishing trainer. Buy a Fishing Pole too, you cannot cast without one.
150|Journeyman|10|50|500|||Back to any fishing trainer, once your Fishing is 50.
225|Expert|20|125|10000|16083|2626|Buy the book from Old Man Heming in Booty Bay and read it.
300|Artisan|35|225|||12919|Nat Pagle fishes on a small island off Dustwallow Marsh. Catch him four rare fish. They only bite while you are on his quest.
]==]

-- id|name|kind|side|level|from level|skill|giver|map,x,y|bring item:n,...|a line about it
J.data.quests = [==[
6607|Nat Pagle, Angler Extreme|rank||45|35|225|Nat Pagle|1445,58.6,60|16967:1,16970:1,16968:1,16969:1|Catch four rare fish, each in its own water, and Nat Pagle teaches you Artisan Fishing.
6608|You Too Good.|rank|H|45|35|225|Lumak|1454,69.6,28.9||Lumak sends you to Nat Pagle. You can also go straight to Nat.
6609|I Got Nothin' Left!|rank|A|45|35|225|Grimnur Stonebrand|1455,48.2,6.6||Grimnur sends you to Nat Pagle. You can also go straight to Nat.
1141|The Family and the Fishing Pole|gear|A|14|10|1|Gubber Blump|1439,36.1,44.9|12238:6|Catch 6 Darkshore Grouper in the sea off Darkshore for Gubber Blump.
7815|Snapjaws, Mon!|gear|H|50|44||Katoom the Angler|1425,80.2,81.4||Kill 15 Saltwater Snapjaws along the shore for Katoom.
1579|Gaffer Jacks|catch|A|12|10|30|Wizbang Cranktoggle|1439,37,44|6717:8|Fish 8 Gaffer Jacks out of the sea by Auberdine.
1580|Electropellers|gear|A|12|10|1|Wizbang Cranktoggle|1439,37,44|6718:12|Fish 12 Electropellers out of the lakes and streams of Darkshore. Do Gaffer Jacks first.
127|Selling Fish|catch|A|21|16||Dockmaster Baren|1433,22.6,47.4|1467:10|Bring 10 Spotted Sunfish to Lakeshire. Fish them out of Lake Everstill, or take them off the murlocs.
89228|Winter Frontier Fishery|catch|A|48|45||Berdun Cliffbrew|1447,12.6,77.2|13755:10|Bring 10 Raw Winter Squid. They bite on the coast of Azshara from late September to mid March. Bought ones count too.
91610|Winter Frontier Fishery|catch|H|48|45||Kurll|1447,21.8,52|13755:10|Bring 10 Raw Winter Squid. They bite on the coast of Azshara from late September to mid March. Bought ones count too.
96050|Camping 101: Fishing|camp|A|6|4|1|Eric Brighthammer|1426,46.7,53.9||Raise your Fishing to 20, then learn to make a Fish Bowl.
97920|Camping 101: Fishing|camp|A|6|4|1|Sam Sarsaparilla|1429,44.9,63.3||Raise your Fishing to 20, then learn to make a Fish Bowl.
97943|Camping 101: Fishing|camp|A|6|4|1|Lyreena Duskblade|1438,57.6,56.6||Raise your Fishing to 20, then learn to make a Fish Bowl.
97904|Camping 101: Fishing|camp|H|6|4|1|Brakk|1411,52,47.4||Raise your Fishing to 20, then learn to make a Fish Bowl.
97932|Camping 101: Fishing|camp|H|6|4|1|Kaga Wildhoof|1412,46.2,67.2||Raise your Fishing to 20, then learn to make a Fish Bowl.
97956|Camping 101: Fishing|camp|H|6|4|1|Eleanor Shackleton|1420,57.2,55.6||Raise your Fishing to 20, then learn to make a Fish Bowl.
97967|Camping 101: Fishing|camp||6|4|1|Raan Wildwind|2521,41.6,44.8||Raise your Fishing to 20, then learn to make a Fish Bowl.
99143|Bottles and Baubles|gear|A|7|4||Lee Brown|1429,47.5,62.3|286209:6|Take 6 pieces of Shiny Junk from the murloc camp nearby for Lee Brown.
5421|Fish in a Bucket|gear|H|25|32||Jinar'Zillen|1443,22.4,73|13545:5|Empty the Shellfish Traps in the sea for 5 Shellfish. Swap them for a Bloodbelly Fish. You can only take it while you are on Catch of the Day.
8193|Master Angler|contest||60|1|1|Riggle Bassbait|1434,27.4,76.9|19807:40|Be the first to bring Riggle Bassbait 40 Speckled Tastyfish.
8194|Apprentice Angler|contest||60|1|1|Jang|1434,27.4,76.9|19807:5|Bring Jang 5 Speckled Tastyfish, as often as you like.
8221|Rare Fish - Keefer's Angelfish|contest||60|1|1|Fishbot 5000|1434,27.4,76.9|19805:1|Bring Fishbot 5000 one Keefer's Angelfish.
8224|Rare Fish - Dezian Queenfish|contest||60|1|1|Fishbot 5000|1434,27.4,76.9|19806:1|Bring Fishbot 5000 one Dezian Queenfish.
8225|Rare Fish - Brownell's Blue Striped Racer|contest||60|1|1|Fishbot 5000|1434,27.4,76.9|19803:1|Bring Fishbot 5000 one Brownell's Blue Striped Racer.
97065|Tip the Scales - Keefer's Angelfish|contest||60|1|1|"Flipfin"|1434,27.7,76.9|19805:1|Swap a Keefer's Angelfish for 3 Speckled Tastyfish at "Flipfin".
97066|Tip the Scales - Brownell's Blue Striped Racer|contest||60|1|1|"Flipfin"|1434,27.7,76.9|19803:1|Swap a Brownell's Blue Striped Racer for 3 Speckled Tastyfish at "Flipfin".
97067|Tip the Scales - Dezian Queenfish|contest||60|1|1|"Flipfin"|1434,27.7,76.9|19806:1|Swap a Dezian Queenfish for 3 Speckled Tastyfish at "Flipfin".
]==]

-- name|day|starts|hours|map,x,y|the rod for the winner|rare fish:what it buys,...
J.data.contest = [==[
Stranglethorn Fishing Extravaganza|Sunday|14:00|2|1434,27.4,76.9|19970|19805:19972,19806:19971,19803:19969
]==]

-- up to this skill:good catches a point takes, by the original game's server code (cMaNGOS, its writers' own guess)
J.data.speed = [==[
87:1,131:1,175:2.1,219:3.3,263:4.3,299:5.2
]==]

-- id|name|side|map|x|y: everyone the book sends you to (EG Link, pfQuest)
J.data.people = [==[
66|Tharynn Bouden|A|1429|41.9|67.1
334|Gath'Ilzogg||1433|64.5|55.8
777|Amy Davenport|A|1433|24.1|47.3
843|Gina MacGregor|A|1436|57.6|53.9
960|Gunder Thornbush|A|1431|73.8|45.1
989|Banalash|H|1435|44.6|56.8
1083|Murloc Shorestriker||1433|43.7|70.1
1148|Nerrist|H|1434|32.7|29.2
1250|Drake Lindgren|A|1429|83.2|66.7
1286|Edna Mullby|A|1453|64.8|71.4
1456|Kersok Prond|A|1437|10.4|60.7
1465|Drac Roughcut|A|1432|35.6|49
1651|Lee Brown|A|1429|47.5|62.3
1678|Vernon Hale|A|1433|22.3|48
1680|Matthew Hooper|A|1433|21.2|50.9
1683|Warg Deepwater|A|1432|40.6|39.5
1684|Khara Deepwater|A|1432|40.3|39.4
1692|Golorn Frostbeard|A|1426|46.8|53.7
1700|Paxton Ganter|A|1426|35.4|40.2
2118|Abigail Shiel|H|1420|61|52.5
2243|Syndicate Sentry||1416|57.5|29.4
2367|Donald Rabonne|A|1424|50.4|64.2
2381|Micha Yance|A|1424|49|55.1
2383|Lindea Rabonne|A|1424|50|62.7
2393|Christoph Jeffcoat|H|1424|62.4|19.1
2397|Derak Nightfall|H|1424|63.1|19.5
2626|Old Man Heming||1434|27.5|77.1
2664|Kelsey Yance||1434|28.2|74.4
2810|Hammon Karwn|A|1417|46.4|47.4
2821|Keena|H|1417|74|32.7
2834|Myizz Luckycatch||1434|27.5|77.1
2848|Glyx Brewright||1434|28.1|78
3005|Mahu|H|1456|43.7|44.8
3027|Naal Mistrunner|H|1456|51|53
3028|Kah Mistrunner|H|1456|56.1|46.9
3029|Sewa Mistrunner|H|1456|55.8|47.3
3081|Wunna Darkmane|H|1412|45.5|61.8
3085|Gloria Femmel|A|1433|21.6|43.6
3168|Flakk|H|1411|52.9|42
3178|Stuart Fleming|A|1437|8.1|58.4
3179|Harold Riggs|A|1437|8.1|58.6
3187|Tai'tasi|H|1411|56.3|73.8
3238|Stormhide||1413|46.5|79.1
3256|Sunscale Scytheclaw||1413|57|54.5
3332|Lumak|H|1454|69.6|28.9
3333|Shankys|H|1454|69.9|29.9
3348|Kor'geld|H|1454|56.1|34.4
3366|Tamar|H|1454|63|45.4
3367|Felika|H|1454|57.8|57.9
3381|Southsea Brigand||1413|62.9|50.2
3482|Tari'qa|H|1413|51.7|30.1
3497|Kilxx||1413|62.8|38.2
3499|Ranik||1413|61.9|38.7
3550|Martine Tramblay|H|1420|65.8|59.7
3556|Andrew Hilbert|H|1421|43.2|40.7
3572|Zizzek||1413|62|39.1
3607|Androl Oakhand|A|1438|55.9|93.5
3614|Narret Shadowgrove|A|1438|55.3|57.1
3779|Syurana|A|1452|51.6|29.8
3954|Dalria|A|1440|35.1|52
3955|Shandrina|A|1440|49.5|67.1
3977|High Inquisitor Whitemane||1420|82.6|33.8
4156|Astaia|A|1457|47.6|56.6
4194|Ullanna|A|1439|43.8|76.4
4222|Voloren|A|1457|46.9|56.6
4225|Saenorion|A|1457|63.6|22.6
4226|Ulthir|A|1457|55.8|24.7
4229|Mythrin'dir|A|1457|61|17.7
4307|Heldan Galesong|A|1439|37|56.4
4334|Firemane Flamecaller||1445|50.4|79.6
4553|Ronald Burch|H|1458|62.4|43.5
4561|Daniel Bartlett|H|1458|64.4|37.9
4573|Armand Cromwell|H|1458|80.6|31.8
4574|Lizbeth Cromwell|H|1458|81|31.1
4658|Maraudine Stormer||1443|28.8|60.8
4775|Felicia Doan|H|1458|64.4|50.4
4877|Jandia|H|1441|46.1|51.5
4897|Helenia Olden|A|1445|66.4|51.4
5100|Fillius Fizzlespinner|A|1455|38.5|73.7
5128|Bombus Finespindle|A|1455|39.6|34.2
5161|Grimnur Stonebrand|A|1455|48.2|6.6
5162|Tansy Puddlefizz|A|1455|47.8|6.6
5163|Burbik Gearspanner|A|1455|46.6|27.4
5178|Soolie Berryfizz|A|1455|66.6|54.4
5333|Hatecrest Serpent Guard||1444|25.2|72.7
5493|Arnold Leland|A|1453|55|69.6
5494|Catherine Leland|A|1453|55.1|69.7
5594|Alchemist Pestlezugg||1446|50.9|27
5690|Clyde Kellen|H|1420|67.2|51
5817|Shimra|H|1454|47.9|80.3
5856|Glassweb Spider||1427|64.6|75.3
5938|Uthan Stillwater|H|1412|44.2|63.8
5940|Harn Longcast|H|1412|46.8|59.1
5941|Lau'Tiki|H|1411|53.2|81.6
5942|Zansoa|H|1411|56.1|73.4
6243|Gelihast||1440|14.5|14.2
6301|Gorbold Steelhand|A|1439|38.1|41.2
6568|Vizzklick||1446|51|27.3
6906|Baelog|A|1418|44.6|12.1
7428|Frostmaul Giant||1452|61.9|73
7604|Sergeant Bly||1446|38.7|20.1
7854|Jangdor Swiftstrider|H|1444|74.5|42.9
7945|Savanne|A|1444|31.1|46.1
7946|Brannock|A|1444|32.3|41.6
7947|Vivianna|A|1444|31.2|43.4
8137|Gikkix||1446|66.6|22.2
8145|Sheendra Tallgrass|H|1444|74.5|42.8
8157|Logannas|A|1444|32.6|44
8158|Bronk|H|1444|76|43.4
8363|Shadi Mistrunner|H|1456|40.5|63.5
8508|Gretta Ganter|A|1426|31.5|44.7
8934|Christopher Hewen|A|1436|52.2|52.9
9636|Kireena|H|1443|51|53.4
10080|Sandarr Dunereaver||1446|38.7|20.1
10081|Dustwraith||1446|38.7|20.1
10118|Nessa Shadowsong|A|1438|56.3|92.4
10184|Onyxia||1445|52.6|76.8
10216|Gubber Blump|A|1439|36.1|45
11189|Qia||1452|61.2|37.2
11278|Magnus Frostwake||1422|68.1|77.6
11443|Gordok Ogre-Mage||1444|62.6|45.6
11462|Warpwood Treant||1444|64.8|30.1
12022|Lorelae Wintersong||1450|48.2|40
12028|Lah'Mawhani|H|1443|23.1|71.8
12031|Mai'Lahii|H|1443|22.7|72.1
12032|Lui'Mala|H|1443|22.7|72.3
12043|Kulwia|H|1442|45.4|59.4
12245|Vendor-Tron 1000||1443|60.3|38.1
12919|Nat Pagle||1445|58.6|60
12941|Jase Farlane||1423|70.9|48.2
12957|Blimo Gadgetspring||1447|45.2|90.8
12958|Gigget Zipcoil||1425|34.4|38.6
12961|Kil'Hiwana|H|1440|10.8|33.7
12962|Wik'Tar|H|1440|11.8|34.2
14269|Seeker Aqualon||1433|28.2|58.2
14338|Knot Thimblejack||1444|62.6|24.9
14457|Princess Tempestria||1452|54.6|42.6
14740|Katoom the Angler|H|1425|80.4|81.4
15179|Mishta||1451|49.8|36.4
251905|Zerril Softbreeze||2521|43.8|43.9
251992|Fenn Fairweather||2521|45|48.4
252449|Iallion Featherfall||2521|58.9|75.6
253139|Gorhak||1443|66.3|79.5
253140|Molkar||1443|35.7|92.1
254360|Belandiel Farflight||2521|44.8|45.1
255701|Maralus||2652|42.9|78.8
255877|Hunter Moore|A|1424|54.1|80.3
256629|Dala Fairmaw||2482|21|78.7
257006|Nyalah Brightfire||2521|60.6|72.8
257008|Baelann Swiftcurrent||2521|63.2|75.7
259962|Fimbo Greasemitz||2548|79|54.3
260487|Gritta Chumwater||2548|78.4|55
260558|Krix||2548|79.3|54.7
260559|Gilliwigs||2548|79.3|54.7
694054|Plated Armorfish||1430|52.4|34.5
]==]

-- id|name|vendor copper|usual copper: things you do not fish up yourself
J.data.goods = [==[
159|Refreshing Spring Water
774|Malachite|15
785|Mageroyal
787|Slitherskin Mackerel|1|28
954|Scroll of Strength|50
955|Scroll of Intellect|37
1180|Scroll of Stamina|37
1181|Scroll of Spirit|25
1206|Moss Agate|400
1210|Shadowgem|250
1415|Carpenter's Mallet|72
1419|Worn Leather Boots|19
1422|Worn Leather Gloves|6
1423|Worn Leather Pants|18
1429|Patchwork Cloak|7
1478|Scroll of Protection II|62
1499|Calico Pants|51
1501|Calico Tunic|80
1505|Warped Cloak|48
1529|Jade|700
1705|Lesser Moonstone|600
1712|Scroll of Spirit II|62
1725|Large Knapsack|5000
1731|Worn Mail Boots|92
1738|Laced Mail Belt|147
1740|Laced Mail Bracers|97
1746|Linked Chain Belt|332
1758|Reinforced Chain Gloves|534
1769|Canvas Shoulderpads|163
1770|Canvas Vest|143
1772|Brocade Shoes|247
1774|Brocade Cloak|281
1783|Cross-stitched Gloves|247
1784|Cross-stitched Pants|546
1785|Cross-stitched Shoulderpads|464
1793|Patched Leather Shoulderpads|207
1800|Rawhide Pants|479
1805|Tough Leather Bracers|351
2212|Cracked Buckler|16
2213|Worn Large Shield|24
2222|Tower Shield|1005
2313|Medium Armor Kit
2318|Light Leather|15
2319|Medium Leather|50
2321|Fine Thread
2449|Earthroot
2596|Skin of Dwarven Stout
2604|Red Dye
2642|Loose Chain Boots|33
2643|Loose Chain Bracers|28
2644|Loose Chain Cloak|11
2648|Loose Chain Vest|58
2678|Mild Spices
2692|Hot Spices
2996|Bolt of Linen Cloth|40
2997|Bolt of Woolen Cloth|100
3012|Scroll of Agility|50
3013|Scroll of Protection|25
3355|Wild Steelbloom
3356|Kingsblood
3357|Liferoot
3369|Grave Moss
3370|Patchwork Belt|10
3371|Empty Vial
3372|Leaded Vial
3376|Canvas Belt|86
3389|Elixir of Lesser Defense|40|469
3404|Buzzard Wing
3486|Heavy Grinding Stone
3575|Iron Bar
3712|Turtle Meat
3713|Soothing Spices
3816|Reflective Heater|2102
3821|Goldthorn
3829|Frost Oil
3859|Steel Bar|60|950
3864|Citrine|800
3943|Crochet Vest|2244
3961|Thick Leather Belt|1503
3967|Thick Leather Shoulderpads|2903
4233|Cured Medium Hide
4234|Heavy Leather|150
4236|Cured Heavy Hide
4265|Heavy Armor Kit
4291|Silken Thread
4304|Thick Leather|300
4305|Bolt of Silk Cloth|600
4326|Long Silken Cloak|2496|2468
4339|Bolt of Mageweave|1250
4359|Handful of Copper Bolts|12
4361|Copper Tube|120
4363|Copper Modulator|50
4364|Coarse Blasting Powder|12
4371|Bronze Tube|200
4377|Heavy Blasting Powder|150
4382|Bronze Framework|600
4387|Iron Strut|400
4389|Gyrochronatom|750
4414|Schematic: Portable Bronze Mortar|462
4470|Simple Wood
4592|Longjaw Mud Snapper|1|18
4593|Bristle Whisker Catfish|4|10
4594|Rockscale Cod|6|11
4874|Clean Fishbones|46
5095|Rainbow Fin Albacore|3|39
5498|Small Lustrous Pearl|200
5500|Iridescent Pearl|750
5503|Clam Meat|16
5567|Silver Hook|196
5634|Free Action Potion|75|860
5996|Draught of Water Breathing|95|709
6052|Nature Protection Potion|300|304
6260|Blue Dye
6290|Brilliant Smallfish|1|24
6304|Damp Diary Page (Day 4)|25
6305|Damp Diary Page (Day 87)|25
6306|Damp Diary Page (Day 512)|25
6316|Loch Frenzy Delight|3|113
6370|Blackmouth Oil|10|357
6371|Fire Oil|12|106
6657|Savory Deviate Delight|5|545
6662|Elixir of Giant Growth|95|984
6887|Spotted Yellowtail|5|53
7049|Truefaith Gloves|914|2802
7052|Azure Silk Belt|1488|3203
7054|Robe of Power|4700
7063|Crimson Silk Robe|4741|24461
7067|Elemental Earth
7068|Elemental Fire
7069|Elemental Air
7071|Iron Buckle
7073|Broken Fang|6
7076|Essence of Earth
7078|Essence of Fire
7377|Frost Leather Cloak|2269|3758
7909|Aquamarine|1000
7910|Star Ruby|5000
7971|Black Pearl|1000
7974|Zesty Clam Meat|50
8170|Rugged Leather|500
8173|Thick Armor Kit
8256|Serpentskin Boots|10261
8343|Heavy Silken Thread
8364|Mithril Head Trout|6|100
8925|Crystal Vial
8949|Elixir of Agility|200|788
9060|Inlaid Mithril Cylinder|1000
9061|Goblin Rocket Fuel|250
9210|Ghost Dye
10010|Stormcloth Pants|5729|22834
10011|Stormcloth Gloves|2875|12966
10032|Stormcloth Headband|6052|16145
10038|Stormcloth Shoulders|6620|19000
10039|Stormcloth Boots|7110|27998
10505|Solid Blasting Powder|250
10558|Gold Power Core
10561|Mithril Casing|1000
10940|Strange Dust
11083|Soul Dust
11137|Vision Dust
12184|Raptor Flesh
12360|Arcanite Bar
12361|Blue Sapphire|7000
12364|Huge Emerald|10000
12618|Enchanted Thorium Breastplate|23972
12619|Enchanted Thorium Leggings|24058
12632|Storm Gauntlets|14099
12655|Enchanted Thorium Bar
12799|Large Opal|7000
12800|Azerothian Diamond|10000
12803|Living Essence
12809|Guardian Stone
12810|Enchanted Leather
13423|Stonescale Oil|125|197
13456|Greater Frost Protection Potion|750|4702
13463|Dreamfoil
13545|Shellfish
13869|Frostweave Tunic|9702|16530
13926|Golden Pearl|10000
13927|Cooked Glossy Mightfish|8|282
13928|Grilled Squid|8|301
13929|Hot Smoked Bass|10
13930|Filet of Redgill|5|39
13931|Nightfin Soup|12|138
13932|Poached Sunscale Salmon|12|347
13933|Lobster Stew|14|693
13934|Mightfish Steak|18|1360
13935|Baked Salmon|10|781
14048|Bolt of Runecloth|2000
14341|Rune Thread
14342|Mooncloth
14343|Small Brilliant Shard
14344|Large Brilliant Shard
15407|Cured Rugged Hide
15408|Heavy Scorpid Scale
15994|Thorium Widget
17704|Edge of Winter|9178|41466
18405|Belt of the Archmage|14744|4452151
18510|Hide of the Wild|20889|1654330
18512|Larval Acid
18631|Truesilver Transformer
18683|Hammer of the Vesper|51100
19052|Dawn Treaders|17621|531810
21072|Smoked Sagefish|40|223
21217|Sagefish Delight|125|236
21277|Tranquil Mechanical Yeti|1250|271627
210708|Elixir of Coalesced Regret|40
232438|Smoked Redgill|5
238641|Specklefin Feast|250
238642|Grand Lobster Banquet|250
239017|Exquisite Spices
248825|Fel Leather
249409|Cerulean Dye
249426|Pitchblende
249427|Pristine Leather
249428|Pristine Hide
249429|Pristine Scale
249430|Magenta Dye
249431|Viridian Dye
249726|Azerothium Bar|3000|3317
250560|Justicar's Belt|1365
251525|Savory Whimsyfin Delight|5|1075
252436|Mystic Medium Armor Kit|0|1210
252452|Mystic Heavy Armor Kit|0|1339
252462|Mystic Thick Armor Kit|0|5981
252483|Dawn Armor|0|1866747
252522|Skycaller's Leather Belt|1084
252529|Skycaller's Leather Gloves|0
252532|Skycaller's Leather Shoes|3684
252561|Living Crown|0|2566594
252563|Skycaller's Mail Boots|4387
253885|Novice Arcanist's Sash|174
253887|Novice Ardent's Sash|176
254003|Frothing Slippers|1365
254023|Frothing Handwraps|2773
255718|Superior Poultice|125|169
273295|Seasonal Fish Steaks
275609|Swarmtender's Footpads|13774|1140000
275621|Broodwatcher's Treaders|20152|522500
279965|Fishing Rack|0|1021
279967|Fish Bowl|0|197
286152|Plated Armorfish|8|194
286209|Shiny Junk
]==]
