-- Made by route/build_camps.py: do not edit by hand.
-- Foes worth fighting for XP: side, level, map, x, y, name. One text, read only when it is asked for.
local _, NR = ...
NR.camps = [[
H,2,1411,44.6,63.8,Mottled Boar
H,5,1411,51.5,58.3,Ridgeshade Creeper
H,6,1411,57.7,56.4,Kul Tiras Sailor
H,8,1411,67.4,85.1,Hexed Troll
H,8,1411,48.9,48.8,Razormane Scout
H,10,1411,52,9.8,Burning Blade Apprentice
H,10,1411,53.2,23.5,Dustwind Savage
H,10,1411,43.2,39,Razormane Battleguard
H,2,1412,46.1,80.8,Plainstrider
H,3,1412,52.5,89.7,Mountain Cougar
H,4,1412,53.1,81.4,Battleboar
H,4,1412,60.1,78.5,Bristleback Quilboar
H,6,1412,35.2,64.8,Palemane Tanner
H,6,1412,42.6,62.5,Prairie Wolf
H,8,1412,58.8,51.4,Venture Co. Worker
H,10,1412,58.3,31.1,Bristleback Interloper
H,28,1412,33.3,10.5,Gloomrise Soldier
H,10,1413,54,25.3,Razormane Water Seeker
H,12,1413,44.1,24.4,Kolkar Wrangler
H,12,1413,58.6,25.9,Razormane Defender
H,12,1413,62.6,49.7,Southsea Brigand
H,14,1413,44.9,22.5,Kolkar Stormer
H,14,1413,63.8,47,Southsea Cannoneer
H,14,1413,62,44.7,Southsea Cutthroat
H,14,1413,47.8,25.5,Sunscale Screecher
H,14,1413,56.2,7.9,Venture Co. Drudger
H,16,1413,55.6,42.7,Hecklefang Hyena
H,16,1413,47.7,39.4,Oasis Snapjaw
H,16,1413,49.6,51.7,Razormane Raider
H,16,1413,61.8,54.7,Theramore Marine
H,16,1413,62,4.6,Venture Co. Enforcer
H,16,1413,39.8,16.2,Witchwing Slayer
H,17,1413,60.9,32.7,Sunscale Scytheclaw
H,18,1413,51.1,54.5,Bristleback Hunter
H,18,1413,49.1,54.5,Bristleback Thornweaver
H,22,1413,47,77.9,Hecklefang Stalker
H,22,1413,44.3,71.1,Silithid Swarmer
H,24,1413,43.3,81.3,Razormane Seer
A,32,1416,38.3,88.3,Mountain Lion
A,32,1416,47.7,81.5,Syndicate Footpad
H,34,1416,25.6,58,Dalaran Summoner
H,34,1416,23.1,56.5,Elemental Slave
B,30,1417,32.9,30,Syndicate Highwayman
H,32,1417,34.3,44.9,Boulderfist Ogre
H,32,1417,70.7,61.9,Witherbark Axe Thrower
H,34,1417,69.2,70.7,Witherbark Headhunter
H,36,1417,52.9,77,Boulderfist Brute
B,36,1417,80.8,40,Drywhisker Digger
H,36,1417,40.8,33.3,Giant Plains Creeper
B,38,1417,22.2,87.2,Daggerspine Raider
A,40,1418,49.6,66.2,Stonevault Bonesnapper
H,2,1420,32.7,61.4,Rattlecage Skeleton
H,2,1420,32.4,63.5,Wretched Zombie
H,2,1420,28.7,57.5,Young Night Web Spider
H,6,1420,55.6,42.1,Rot Hide Graverobber
H,6,1420,32.7,48.2,Scarlet Warrior
H,8,1420,58.8,33.1,Rot Hide Mongrel
H,8,1420,51.2,67.8,Scarlet Missionary
H,10,1420,75.5,61.2,Bleeding Horror
H,10,1420,52.5,28.5,Rotting Ancestor
H,10,1420,78.8,56.1,Scarlet Friar
H,11,1420,68.5,64.9,Dark Neophyte
H,30,1420,42,54.6,Gordo
H,10,1421,50.7,38.9,Moonrage Whitescalp
H,12,1421,49.4,45,Ferocious Grizzled Bear
H,12,1421,44.5,21.1,Giant Grizzled Bear
H,12,1421,52.8,28.5,Moonrage Darkrunner
H,12,1421,40.7,27.8,Moonrage Glutton
H,12,1421,56.3,13.1,Mottled Worg
A,50,1422,50,79.8,Skeletal Flayer
B,53,1422,40.3,52.9,Scarlet Medic
B,54,1422,46.7,44,Diseased Wolf
B,54,1422,52.4,38.3,Scarlet Knight
B,56,1422,63.3,51,Diseased Grizzly
B,56,1422,48,65.2,Temporal Parasite
B,1,1423,24.1,17.1,Scourge Structure
B,54,1423,30.6,60.3,Plaguebat
B,54,1423,30.6,60.3,Plaguehound Runt
H,55,1423,43.3,52.3,Noxious Plaguebat
B,56,1423,62,56.9,Plaguehound
H,57,1423,44.7,31.1,Monstrous Plaguebat
B,58,1423,50.2,27.3,Frenzied Plaguehound
H,60,1423,46.2,12.4,Ranger
H,20,1424,79.1,43.8,Syndicate Watchman
H,24,1424,32.8,36.2,Hillsbrad Farmer
H,24,1424,33.1,43.8,Hillsbrad Peasant
H,26,1424,29.7,41.6,Hillsbrad Councilman
H,26,1424,64.5,61.6,Mudsnout Gnoll
A,30,1424,38.2,68.8,Torn Fin Oracle
A,32,1424,57.2,70,Daggerspine Siren
A,46,1425,47.2,44.8,Green Sludge
H,46,1425,32.3,48.9,Highvale Marksman
H,46,1425,57.9,50.3,Savage Owlbeast
H,46,1425,47.7,58.4,Silvermane Howler
H,46,1425,47.7,65.2,Vilebranch Soothsayer
A,48,1425,57.7,42.3,Jade Ooze
H,48,1425,70.5,58.2,Silvermane Stalker
H,50,1425,82.8,51.1,Saltwater Snapjaw
A,2,1426,26.6,75.3,Burly Rockjaw Trogg
A,3,1426,22.6,72.2,Small Crag Boar
A,4,1426,26.1,79.6,Frostmane Troll Whelp
A,7,1426,54.6,44.7,Minor Ice Elemental
A,8,1426,22.9,52,Frostmane Headhunter
A,8,1426,31.7,45.4,Ice Claw Bear
A,8,1426,70.4,55.4,Rockjaw Skullthumper
A,8,1426,59.9,58,Snow Leopard
B,44,1427,63.1,60.3,Dark Iron Geologist
B,46,1427,43.4,33.7,Dark Iron Slaver
B,48,1427,26.4,75.6,Greater Lava Spider
B,48,1427,37.5,44.8,Heavy War Golem
B,48,1427,47.6,25.2,Incendosaur
A,50,1428,80.2,44,Firegut Ogre
A,2,1429,49.3,36.3,Kobold Vermin
A,2,1429,48,39,Timber Wolf
A,3,1429,48.1,34.7,Kobold Worker
A,4,1429,53.2,48.5,Defias Thug
A,4,1429,47.6,31.9,Kobold Laborer
A,6,1429,41.5,80.2,Kobold Tunneler
A,6,1429,54.4,65.7,Murloc Streamrunner
A,6,1429,39.4,75.4,Stonetusk Boar
A,8,1429,62.5,55.5,Kobold Geomancer
A,10,1429,74,52.6,Defias Rogue Wizard
A,10,1429,78.8,61.9,Prowler
A,18,1431,8.5,44.7,Pygmy Venom Web Spider
A,20,1431,14.3,26.6,Rabid Dire Wolf
A,22,1431,80,68.7,Skeletal Warrior
A,24,1431,16,44.2,Skeletal Fiend
A,24,1431,80.3,59.4,Skeletal Horror
A,24,1431,52.2,63.7,Young Black Ravager
A,26,1431,22.3,72.3,Defias Night Blade
A,28,1431,63.9,46.7,Nightbane Dark Runner
A,28,1431,62.8,48.1,Nightbane Shadow Weaver
A,28,1431,17,34,Plague Spreader
A,28,1431,16.1,36,Skeletal Raider
A,30,1431,73.6,77.4,Nightbane Tainted One
A,30,1431,73,67.7,Nightbane Vile Fang
A,30,1431,35.2,77.5,Splinter Fist Warrior
A,12,1432,32.6,74.1,Stonesplinter Trogg
A,14,1432,32,84.6,Stonesplinter Skullthumper
A,16,1432,63.9,38.7,Elder Mountain Boar
A,16,1432,75.1,73.1,Mountain Buzzard
A,16,1432,36.8,89.2,Stonesplinter Bonesnapper
A,16,1433,10.8,64.3,Redridge Mongrel
A,16,1433,24.9,81,Redridge Poacher
A,18,1433,46.6,41,Greater Tarantula
A,18,1433,32.8,32.8,Redridge Mystic
A,20,1433,14,19.1,Redridge Drudger
A,24,1433,25.7,11.1,Blackrock Champion
B,30,1434,38.4,12.2,River Crocolisk
B,30,1434,41.3,11.8,Young Panther
B,30,1434,35,11.9,Young Stranglethorn Tiger
A,32,1434,44.7,10,Kurzen Jungle Fighter
B,32,1434,29,12.3,Panther
B,32,1434,45.3,14.7,Stranglethorn Tiger
B,34,1434,30,19,Bloodscalp Mystic
B,34,1434,32.8,18.6,Elder Stranglethorn Tiger
A,34,1434,46.4,7.7,Kurzen Commando
B,34,1434,26.7,15.5,Stranglethorn Raptor
B,36,1434,25,12.7,Bloodscalp Headhunter
H,36,1434,23.6,27.3,Brinescale Skirmisher
H,36,1434,33.6,29.3,Carnivorous Weed
B,36,1434,35.5,25.5,Lashtail Raptor
H,36,1434,36.8,31.1,Mosh'Ogg Witch Doctor
B,36,1434,40.8,21.8,Snapjaw Crocolisk
B,36,1434,44.8,19.2,Venture Co. Geologist
B,38,1434,36.5,35.4,Shadowmaw Panther
B,40,1434,36.6,41.6,Cold Eye Basilisk
B,40,1434,33.8,65,Elder Mistvale Gorilla
B,40,1434,27.7,46.4,Jungle Stalker
B,40,1434,47.6,39.5,Skullsplitter Warrior
B,40,1434,41.6,43.5,Venture Co. Strip Miner
B,42,1434,29.8,84.1,Bloodsail Swashbuckler
B,42,1434,30.5,79.1,Bloodsail Warlock
H,42,1434,45.5,42,Skullsplitter Hunter
H,44,1434,26.1,61.8,Naga Explorer
B,36,1435,63.4,23.9,Lost One Muckdweller
A,36,1435,24.8,59.4,Sorrow Spinner
A,36,1435,40.8,42.9,Swamp Jaguar
A,36,1435,29.8,37.3,Young Sawtooth Crocolisk
H,42,1435,85.9,85.2,Marsh Inkspewer
H,44,1435,63.5,82.6,Marsh Oracle
A,12,1436,45.3,39.7,Defias Trapper
A,12,1436,46.5,9.7,Murloc Coastrunner
A,14,1436,44.5,68.3,Defias Looter
A,14,1436,33.7,52.1,Defias Pillager
A,14,1436,44.9,35.9,Harvest Watcher
A,14,1436,29.9,47.6,Riverpaw Miner
A,16,1436,29.4,30.5,Murloc Warrior
A,18,1436,51.3,76.7,Defias Highwayman
A,18,1436,27.2,73.1,Murloc Oracle
A,20,1437,15.5,40.3,Bluegill Murloc
A,20,1437,49.1,77.5,Dragonmaw Scout
A,20,1437,59.3,72.7,Mosshide Gnoll
A,22,1437,62.6,64.1,Mosshide Mongrel
A,22,1437,24.7,48.3,Mottled Raptor
A,24,1437,23.4,31.8,Fen Creeper
A,26,1437,34.1,48.2,Mottled Scytheclaw
A,28,1437,13.7,30.3,Cursed Marine
A,29,1437,60.2,45.2,Dragonmaw Reclaimer
A,34,1437,76.7,45.8,Subdued Dragonspawn
A,2,1438,61.1,38.9,Thistle Boar
A,2,1438,60.2,44.2,Young Thistle Boar
A,4,1438,56.8,32,Webwood Spider
A,6,1438,47,53.8,Gnarlpine Ambusher
A,10,1438,48,49.3,Befouled Webwood
A,14,1439,49,28.9,Rabid Thistle Bear
A,18,1439,58.8,21.4,Stormscale Myrmidon
H,18,1440,12.7,25.2,Wrathtail Wave Rider
A,24,1440,53.4,61.5,Foulweald Warrior
H,24,1440,35.5,36.3,Thistlefur Shaman
H,24,1440,41.1,33.6,Thistlefur Totemic
A,28,1440,78.5,46,Xavian Betrayer
H,24,1441,44,39.2,Galak Windchaser
H,26,1441,31.8,32.6,Grimtotem Bandit
H,26,1441,33.8,40,Pesterhide Hyena
H,28,1441,34.6,33.7,Boiling Elemental
H,28,1441,54.3,52.8,Elder Cloud Serpent
H,28,1441,12.2,36.7,Highperch Wyvern
B,30,1441,74.8,62.4,Saltstone Basilisk
H,30,1441,27.2,51.5,Screeching Roguefeather
B,30,1441,76.7,56,Sparkleshell Tortoise
B,32,1441,80.3,68.3,Saltstone Crystalhide
B,32,1441,73.1,59,Scorpid Reaver
B,34,1441,76.9,87.8,Saltstone Gazer
H,34,1441,69.7,84.3,Silithid Hive Drone
H,14,1442,82.5,87.1,Grimtotem Ruffian
H,16,1442,57.6,77,Deepmoss Creeper
H,16,1442,73.6,86.1,Grimtotem Brute
B,18,1442,65,54.6,Venture Co. Logger
B,24,1442,31.9,62.5,Bloodfury Harpy
H,26,1442,29,69,Bloodfury Roguefeather
A,32,1443,55.3,26.5,Burning Blade Felsworn
H,32,1443,75.1,20.7,Hatefury Felsworn
H,32,1443,73.2,20.1,Hatefury Shadowstalker
A,32,1443,69.2,46.8,Kolkar Mauler
B,32,1443,33.1,28.5,Slitherblade Naga
H,34,1443,33.4,27.9,Drysnap Crawler
H,34,1443,70.3,75.6,Magram Wrangler
A,38,1443,59.9,89.8,Undead Ravager
B,42,1444,75.4,30,Gordunni Brute
A,42,1444,68.1,40.8,Grimtotem Raider
B,44,1444,60.5,68.4,Gordunni Shaman
A,44,1444,67.7,47.5,Sprite Darter
H,44,1444,71.5,56.1,Woodpaw Alpha
H,48,1444,39.3,13.6,Northspring Harpy
B,36,1445,56.3,17.2,Mirefin Murloc
H,40,1445,34.7,68.1,Bloodfen Lashtail
B,42,1445,43.9,70.7,Searing Hatchling
B,40,1446,62.8,29.7,Wastewander Thief
H,42,1446,52.6,26.3,Starving Blisterpaw
B,42,1446,62.1,37.2,Wastewander Shadow Mage
B,44,1446,71.9,45.3,Southsea Freebooter
B,44,1446,73.5,46.8,Southsea Pirate
B,44,1446,72.2,46.8,Southsea Swashbuckler
B,46,1446,41,55.2,Dunemaul Enforcer
B,48,1446,34.8,41.3,Centipaar Wasp
B,50,1446,28.9,65.3,Thistleshrub Rootshaper
B,46,1447,19.9,62,Haldarr Satyr
B,46,1447,16.5,70.1,Highborne Apparition
A,48,1447,30.7,55.2,Spitelash Screamer
H,52,1447,56.9,28.4,Blood Elf Surveyor
B,52,1447,57.7,21.5,Legashi Satyr
B,54,1447,64.9,19.1,Legashi Hellraiser
A,54,1447,68.6,87.6,Spitelash Battlemaster
B,48,1448,48,91.2,Deadwood Warrior
A,50,1448,41.5,85.3,Jadefire Felsworn
A,50,1448,35.7,67.5,Jadefire Rogue
H,52,1448,55.2,21,Angerclaw Grizzly
B,52,1448,41.5,40.8,Entropic Beast
A,52,1448,41.2,18.9,Jadefire Trickster
B,52,1448,37.2,60.6,Jaedenar Cultist
B,54,1448,62.4,8.2,Deadwood Den Watcher
H,48,1449,63.3,35.8,Bloodpetal Lasher
B,51,1449,57.2,89.8,Pterrordax
H,52,1449,53.6,15,Bloodpetal Flayer
H,52,1449,28.3,42,Bloodpetal Trapper
B,53,1449,25.1,59.9,Frenzied Pterrordax
B,56,1451,67.5,40.6,Dredge Striker
B,56,1451,62.2,52.8,Tortured Sentinel
B,58,1451,38.5,55.7,Dredge Crusher
B,60,1451,26.6,34.2,Twilight Geolord
H,54,1452,37.2,39.4,Ragged Owlbeast
B,54,1452,32,36.5,Winterfall Pathfinder
H,55,1452,58.5,30.9,Raging Owlbeast
B,56,1452,31.8,36.7,Winterfall Den Watcher
B,56,1452,67.1,37.2,Winterfall Shaman
H,58,1452,65.2,21.1,Berserk Owlbeast
H,58,1452,58.4,20.6,Chillwind Ravager
H,58,1452,59,20.9,Elder Shardtooth
H,58,1452,65.2,21.1,Moontouched Owlbeast
B,56,2482,48.5,72.1,Ashen Acolyte
B,56,2482,35.3,69.2,Deadwood Den Guardian
B,56,2482,36.9,67.8,Deadwood Fel-Tender
B,56,2482,65.4,69.3,Tainted Shrubbery
B,57,2482,22.9,46,Eternal Sentry
A,57,2482,23.1,52.2,Fleshflay Ravener
B,58,2482,56.8,27.6,Felguard Sentinel
B,58,2482,34.6,44.5,Predatory Hyjal Stag
B,60,2482,72.5,41.7,Blackthorne Adept
B,60,2482,80.4,38.8,Blackthorne Courier
B,1,2521,44.6,26.9,Juvenile Vuldren
B,1,2521,45.1,27.2,Pesky Cirrusfly
B,3,2521,39.7,27.3,Scrawny Ursera
B,5,2521,34.9,52.4,Galestrider
B,5,2521,43.1,39.6,Prideclaw
A,5,2521,39.1,46.7,Windshaper Novice Seer
B,6,2521,38.6,54.2,Hippogryph Youth
B,7,2521,48.9,37.3,Highlands Bandit
B,8,2521,66,67.3,Al'Aketh Brawler
H,8,2521,65.6,64.4,Al'Aketh Preacher
B,8,2521,45.3,75.7,Bandit Highwayman
B,8,2521,47.6,83.4,Hungry Bandit
B,8,2521,55,71,Ornery Galestrider
B,8,2521,53.1,74.8,Windsong Crawler
B,10,2521,61.4,52.4,Al'Aketh Blademaster
B,10,2521,63.8,37.8,Al'Aketh Stormchaser
B,10,2521,61.1,37.9,Shadowgale Shriekling
H,10,2521,58,32.1,Wind Hollow
A,36,2548,50.9,77.9,Mudfin Oracle
B,36,2548,73.2,63.4,Sand Crawler
H,37,2548,66,54.4,Low Plains Buzzard
B,37,2548,30.7,59.4,Redridge Brute
A,37,2548,62.1,57.9,Roving Tallstrider
A,37,2548,48.4,49.3,Twilight Neophyte
A,38,2548,58.1,60,Rog'mar Poacher
A,38,2548,61.6,36.4,Rog'mar Trainee
H,38,2548,39.3,60.7,Turner's Mill Lumberjack
B,39,2548,49.5,46.4,Twilight Raider
H,39,2548,47.7,47.3,Twilight Shadowmancer
A,40,2548,29.9,72.3,Cinderscale Whelp
B,40,2548,73.1,65,Murloc Warrior
A,40,2548,47.7,49.5,Twilight Ritualist
A,42,2548,30.1,73.3,Cinderscale Warrior
B,42,2548,84.7,41,Eastsea Buccaneer
H,42,2548,76,27.6,Twilight Mauler
B,43,2548,74.1,25.5,Eastsea Bombardier
B,44,2548,28.2,41.5,Twilight Champion
B,40,2652,45.9,30.2,Gelkis Captive
B,42,2652,59.1,19.8,Bristleback Nomad
B,42,2652,68.7,28,Bristleback Thornweaver
B,42,2652,66.5,66.5,Malevolent Marigold
B,42,2652,30.4,71.8,Outcast Marauder
B,42,2652,36.9,75.1,Outcast Scout
B,42,2652,64.9,74.3,Terrible Tulip
B,43,2652,45.6,31.5,Haggard Bones
B,43,2652,50.4,65.8,Nascent Pylon Protector
]]
