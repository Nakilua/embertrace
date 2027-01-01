# Embertrace

Embertrace is an in-depth but calming, personalized guide for your journey throughout Azeroth, in World of Warcraft: Forever. Routes from 1 to 60 for Horde and Alliance, plus dungeons, professions, gear, farming, fishing, an endgame guide and more, all in one addon.

I started building Embertrace because I feel that everyone deserves to have a genuinely free leveling guide that covers not just leveling, but most of the aspects of the game that would revolve around a typical player's journey.

## Install

**From CurseForge:** search for Embertrace (by Nakisong) in the app and press Install.

**By hand**
1. Close the game.
2. On this page, click the green Code button, then Download ZIP.
3. Unzip it and open the folder inside. Copy every folder that starts with NakisEmber into `World of Warcraft\_forever_\Interface\AddOns`, so that you see AddOns\NakisEmber. Take all of them: together they are one addon.
4. Start the game and log in. A small welcome shows you around. Later, `/ember` opens the book.

## What it does

- Leveling routes for both sides, 1 to 60, at three paces: Speed, Balanced and Do everything
- An arrow that goes round mountains and walls, along roads and over bridges, across zones, and on inside caves, houses and towers
- Dungeon and raid guides, professions, gear, farming, a level 60 page and a fishing journal
- Embers: little rewards you earn just by playing, spent on looks for your card and arrow, and on pets that sleep on your card
- Splits: how fast each level went, and when you'll reach 60
- Brand new: a Guild page, where guildmates who have Embertrace too can ask each other for herbs, a bag or a helping hand, and trade or mail what was asked for

**You play, it helps.** It never moves or fights for you. When you talk to someone, it picks up the quests on your route and hands in the ones you've finished. You choose the reward. Hold Shift to do it yourself, or switch it off in Settings.

**Nothing goes to me.** Your progress and settings stay on your computer. In a group, players who have Embertrace too see each other's level, title, version and quests. Don't want that? Switch off "Notes about your group's quests" in Settings, and it sends nothing. On the Guild page, guildmates who have Embertrace too see the errands you pin or take, and your answers to theirs. Don't want that? Switch off "Errands with my guild" in Settings, and it sends nothing. It writes in party chat only if you switch that on.

It speaks only English, quest names too. In other game languages the route still works, but some of the extras stay quiet. More languages are on my list.

## Something wrong?

This is a beta, and it's not perfect yet. The arrow can still point the wrong way here and there, like on steep slopes, and a few of Forever's new quests have gaps. Open an issue and tell me:
- the quest or step, and what should have happened
- your level, side and class
- what `/ember selftest` says (a screenshot is fine, it names your version too)

## The code

The addon folders are here as they ship. Empty stretches in the Lua files keep the line numbers the same as in my own copy, so an error you send me points at the right line. The scripts behind the big tables are in [source](source).

## Licence

- **Code and data:** GNU GPL v3. Use it, change it, share it, and keep it open.
- **Artwork and the name Embertrace:** all rights reserved. If you publish a changed version, take out the art and give it another name.

The full text is in [LICENSE](LICENSE).

## Thank you

I couldn't have done this without other people's open work. Big thank you to AllTheThings, pfQuest, Questie, forever-db, Efficient Games, cMaNGOS, VMaNGOS, Shortest Path Forever, Forever Dungeon Routes, TinyDB, Polestar's open quest tables, Drop Tables and others. Every source and its licence is in [THIRD_PARTY.md](THIRD_PARTY.md).

I'm Naki (Nakisong on CurseForge), and I make Embertrace together with [Claude](https://claude.com), an AI by Anthropic. Claude writes most of the code and the art. Muse, an AI by Meta, painted the sleeping pets, the small dragon that walks your route and the paper lanterns. I play it, test it and decide what goes in.

Embertrace is not affiliated with or endorsed by Blizzard Entertainment.
