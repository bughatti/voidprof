# VoidProf Changelog

## 2.0.0 (2026-12-27)
- VoidProf is now the **Professions** part of VoidBags. Install VoidBags and tick Professions in its settings (the gear on the bag window, or /vb). Your VoidProf data carries over. This addon is only a hand-over stub now.

## 1.8.9 — 2026-12-20
- The Void window shows the server time and your local time on its start page.

- **Fixed: an error when the profession window opened during a fight.**

## 1.8.8 — 2026-12-11

- **Fixed: a new profession showed only after a /reload.** Drop one profession and learn another (Herbalism for Engineering, say) and VoidProf's window now shows the new profession's tab the next time you open it, or within a second if it's already open. Out of combat only.

## 1.8.7 — 2026-12-10

- **New Profit tab: craft for profit.** Your professions are maxed, so what's worth crafting today? The Profit tab lists every recipe you know, best profit a craft first: what it sells for on the Auction House after the cut, minus what its materials cost. Prices come from your own VoidAH scans, a sale price is never counted above what the item was actually seen selling for, and vendor goods count at the vendor's price.
- **Consumables first:** with raids open, the "Consumables" button shows flasks, elixirs, potions, oils, sharpening stones, buff food, explosives and bandages (yellow in the list). "Everything" shows all of them, and a button picks one profession.
- **Honest numbers:** a material or product with no price seen says "no price seen" and goes to the bottom, never a guess. Each row shows how fast it sells (only what VoidAH's scans saw selling) and how old its prices are (orange after a day). Hover a row for every material, where it's bought, what it sold for and the profit.
- Only recipes your character knows, in professions it still has. Open each profession window once so VoidProf knows them.

## 1.8.6 — 2026-12-06

- **WoW Forever, rogues: poison mats in one click.** At the poison vendor a new button buys exactly the mats to bring Instant, Deadly, Wound and Crippling Poison up to one full stack each (20), at the best rank you know, minus what you already carry. A click shows exactly what it will buy and the total and asks first; it buys one item at a time, stays locked until everything is in your bags, and says what arrived. The tooltip lists what to make. Right-click it to add Mind-numbing or drop one you never use. No more working out how many Deathweed and vials to buy.

## 1.8.5 — 2026-12-05

- **VoidHub window, calendar pages (with VoidCalendar):** with "My time" on, events sit on their date in your time (a 12 AM raid showed a day late). The month view's "+N more" no longer hides under the third event. The Start page's next event shows its time, skips events that already started, and says "Running now" for holidays under way.

## 1.8.4 — 2026-12-03

- **WoW Forever, where a recipe drops:** what Void players have seen drop now comes first, before the dungeon data (its chance for WoW Forever's own items isn't known). The hint for boss drops points to VoidMap now (VoidDungeon moved into VoidMap 0.4.0).
- **VoidHub window:** VoidDungeon is listed as part of VoidMap now (it moved into VoidMap 0.4.0).
- **VoidHub window:** the PvP rank page marks your next rank on its bar; with VoidHonor installed, its voidscout.io sharing switches show there too; a new VoidLayer picture.

## 1.8.3 — 2026-11-30

- Retail, Knowledge tab: redraws when a knowledge book's name it's waiting for arrives, not whenever any item loads.
- **VoidHub window (WoW Forever): no more redrawing over and over.** Its pages redraw only when something they're waiting for arrives. The Quest Book page used to redraw whenever any item loaded anywhere in the game (tooltips, the Auction House), and the gear upgrade pages could redraw every second with a short pause.

## 1.8.2 — 2026-11-29

- **Money marks show the listing deposit:** hover a recipe's dot to see what the Auction House holds back a craft for a 48-hour listing (you get it back when it sells), worked out from your own listings in VoidAH. If it barely sells (under 14 in 14 days), it's in orange as a risk, with what a craft loses if it expires and you vendor it instead.
- **Fixed:** a material the game hadn't loaded yet showed as "?" in the dot's tooltip (Shiny Red Apple for Jungle Stew). It now shows its name.

## 1.8.1 — 2026-11-29

- **VoidHub window, Start page:** the weather where you are, next to your zone, with an animated sky behind your name: rain, snow, a sandstorm, the sun by day, or the moon and stars on a clear night.
- **VoidHub window:** new pictures for VoidHonor (the battleground box with its capture timers) and VoidChat (the Trade board) on the pages of Void addons you don't have yet.

## 1.8.0 — 2026-11-29

- **New: money marks in the game's own profession window (WoW Forever, with VoidAH).** Every recipe you know gets a dot: green = it makes money, or costs no more per skill point than VoidProf's pick; orange = a skill point that costs more than that pick; red = no skill point and it loses money. Hover the dot for the numbers: each material and who sells it, what the craft brings back (and how many it makes), and the gold per point. **Add mats to list** in the recipe box puts Auction House materials on VoidAH's shopping list with amounts and vendor goods on VoidGPS's errands. A **Money marks** checkbox turns the dots off.
- **What sells, not what's listed.** With VoidAH's scans, what you make counts at the price it actually sold for, and only as many as sold in the last 14 days. Listed but never sold = the vendor's price.
- **Every step shows its money:** buy cost, your own materials used, what selling brings back, the gold per skill point, and the recipe it beat.
- **Buy now, not later:** the shopping list stops at your first recipe still to learn (or your next rank); the rest is greyed and priced again when you get there.
- **Plans to your current cap.** At the cap, it says what to train first and plans the next rank after it.
- **Learn skills from trainer windows:** recipes now ask for the skill the trainer really needs (92 corrected). Recipes no trainer you've opened teaches are left out (Rough Bronze Bracers no longer sends you to a trainer who doesn't have it).
- Two recipes you craft in turns show as one line. Vendors who walk a route are marked "walks around".
- The VoidProf window is taller, so the steps show without scrolling.

## 1.7.3 — 2026-11-26

- **No more hitch while crafting.** Every item you made rebuilt the whole recipe list (every recipe's reagents looked up again) and, with the VoidProf window open, redrew every profession tab and rebuilt each one's leveling plan: the screen froze for a moment on each craft, worst with Blacksmithing and Engineering. Now known recipes keep their reagents, the update waits until a craft is done, only the tab on screen is redrawn, and with Create All the plan updates once when you stop.

## 1.7.2 — 2026-11-25

- **VoidHub window (WoW Forever):** right-click the VoidHub minimap button (or type /vhub) for every Void addon in one window: quests, layers, gear, gold, professions, combat, dungeons and more, each drawn from its own addon, with a Start page for what to do right now. Addons you don't have show a screenshot and how to get them. Shift + right-click opens Copy settings from another character. It comes inside every Void addon: nothing extra to install.

## 1.7.1 — 2026-11-25

- The "Synced" time in a profession's header reads in minutes, hours or days ("Synced 21 days ago" instead of "Synced 30782m ago").

## 1.7.0 — 2026-11-21

- **WoW Forever: crafting orders explained when they drop.** A Craftsman's Writ (a daily crafting order) brings up a small card: the item it wants and which profession makes it, whether you know the recipe, what it costs to buy and what its materials cost (Auction House prices from VoidAH), and what it pays (a Coin Pouch and trade reputation). Opening a sealed writ shows the order inside the same way. The writ's tooltip says it too, with "in your quest log" or "done today".
- **Sealed writs:** the card says it opens into a random order of its tier, and what it sells for sealed.
- **Mage scrolls** ("Scroll: UPDOG" and the like): the card says they're for mages and which Comprehension skill they need, or what they fetch if you're not a mage.
- The card can be dragged and stays where you put it; it fades after a few seconds unless your mouse is on it.

## 1.6.0 — 2026-11-17

- **WoW Forever: a Poisons tab for rogues.** It shows your skill and cap (the cap goes up 5 with every level, 300 at 60) and a leveling plan from Forever's own 21 poison recipes: which poison to make at each skill, how many, the reagents, and which new poison to learn from your rogue trainer (named, with the fee). Before, the tab was empty.
- **WoW Forever: a Lockpicking tab for rogues.** A route from 1 to 300, from the strongboxes south of Ratchet and the lockboxes at Alther's Mill to the high-level footlockers. Each line has what to pick, the skill it needs, when to move on and where. Lines that give you points now are green, and a click sets a waypoint. The skill each box needs is checked against WoW Forever's own lock data, and the tab notes where your own skill-ups happen.
- **Every leveling step now walks you through it** (all crafting professions): what the step takes in all, how much comes from your bags (counted down step by step), and the nearest vendor that sells the rest. When one vendor sells everything a step needs, the step sends you to that one stop. Click the vendor line for the way there (with VoidGPS). "Still to buy" names the vendor too.
- Reagents a vendor sells are priced at that vendor first (Essence of Pain used to show no vendor).
- The window widens to fit the extra tabs.
- Recipe data updated for WoW Forever's latest patch: 24 recipes changed the skill where they turn yellow or grey, and 118 item prices changed.

## 1.5.1 — 2026-11-15

- **Camping tab: level-3 blueprint sources.** Expert Campfire drops from Slavecrusher Grox. The other level-3 blueprints show their reported source in grey ("reported, not confirmed: may drop from Golem Lord Argelmach, Blackrock Depths"), with the way there; once one drops for a Void player, the recorded dungeon and boss replace the report.

## 1.5.0 — 2026-11-15

- **WoW Forever: a Skinning guide.** The Skinning tab now steps you from 1 to 300 like the herb and ore guides: at each 25 points, which beast levels give you skill and the best zones for them (your own territory first, colored by PvP safety), plus a **Nearest beasts** button for a route. It warns when those beasts may be too strong for your level.
- A camp recipe you just learned lights up at once: the tab asks the game which camp recipes you know (no need to open the profession window first; seen in game with Fishing Rack).
- **WoW Forever: a Camping tab.** A campfire burns in the middle with its levels under it (Basic, Journeyman at Cooking 90, Expert at 200), and every profession's camp item stands around it: its icon when you have it, grey when you don't, with its level 2 and 3 under it. Hover any of them for the skill it needs, what it takes and where it comes from; the level-2 recipes drop from dungeon bosses (Fishing Rack: Gelihast in Blackfathom Deeps), and a click sets a waypoint to the dungeon. The Camping button in each profession tab opens it. Needs VoidDungeon for the bosses.
- **WoW Forever: every recipe the leveling guide says to learn now names who teaches it, and you can click it.** Before, a step like "learn Heavy Mageweave Bandage" only said "your trainer", but regular First Aid trainers don't teach it: only Doctor Gregory Victor (Hammerfall) and Doctor Gustaf VanHowzen (Theramore) do. Now each step names the trainer (with the skill and the fee) or the vendor that sells its book, the tooltip lists every trainer that teaches it, nearest first, and a click sets a waypoint. Needs VoidGPS.
- **The "Next skill cap" line names the nearest trainer of your next rank** ("Train Journeyman Skinning at any skinning trainer (nearest: Thuwd, Orgrimmar)"), and its Show the way button takes you there. WoW Forever moved Artisan Enchanting to Hgarth (Stonetalon) / Kitta Firewind (Elwynn), and VoidProf follows it.
- The gold total counts trainer fees (First Aid 248 to 300: 37g 50s of training).
- Books the game's data doesn't link (Manual: Heavy Silk Bandage, Manual: Mageweave Bandage) are found by name, so those steps send you to Balai Lok'Wein / Deneb Walker.
- A recipe only the other faction's trainers teach is no longer planned as "a trainer visit away".
- WoW Forever's own recipes that no data knows (First Aid Kit, Simple Poultice, Mana Well, Faction Banner…) say so, and VoidProf remembers what each trainer teaches when you open its window, so they fill in as you play.
- Checked for every crafting profession and both factions: 1,189 learn steps, each with a trainer or vendor except those WoW Forever recipes.

## 1.4.1 — 2026-11-13

- **WoW Forever: the Herbalism and Mining leveling plans now follow the current Forever guides.** Every herb and ore skill level was checked and matched; what changed is which nodes each step sends you to:
  - **Herbalism:** herbs that are rare or out of the way (Grave Moss, Wintersbite, Arthas' Tears, Blindweed, Icecap) are no longer steps. 230-270 is Sungrass, Purple Lotus, Ghost Mushroom and Golden Sansam (the Hinterlands), and Gromsblood moves to 270-300 with Dreamfoil, Plaguebloom and Mountain Silversage (Felwood). Their tooltips and zone tips still say whether they give you skill.
  - **Mining:** Forever's **Poor Copper Vein** in the starting zones is part of 1-65, and turns grey at 20, where it stops giving skill. Incendicite and Lesser Bloodstone (one cave each) are out of 65-125. Mithril stays in the mix up to 270, and 275-300 adds **Smelt Azerothium** (275, any Mining trainer, at a forge).
## 1.4.0 — 2026-11-13

- **WoW Forever: the leveling plan now looks at recipes you can buy.** Before, a recipe sold by a vendor was only suggested once no trainer recipe gave skill, so at Cooking 250 the plan said to buy Spider Meat for Spider Sausage, while Recipe: Spotted Yellowtail (Gikkix, Tanaris) and cheap fish leveled for far less. Now a recipe a vendor sells for gold (with VoidGPS), or one on the Auction House, competes with the ones you know, its price included. The plan says what to buy, from whom, where and for how much, and that recipe comes first in the tab's "Recipes from vendors" list (click it for the way). The same goes for every crafting profession.
- **Farming counts too.** For each material the plan compares the Auction House, a vendor and getting it yourself:
  - **killing** normal mobs that drop it (meat, cloth, eggs...), from VoidGPS's drop data;
  - **fishing**, **herbs**, **ore**, and **skinning** leather, when your skill is high enough.

  Your time is valued by your level (15g an hour at 60). Materials that are quicker to farm than they're worth to buy get their own "Farm yourself" list (what, where, about how many minutes), and that time stays out of the gold total.
- **Fishing 225+: Feralas.** The Fishing tab now also lists Feralas (Camp Mojache for Horde, Feathermoon for Alliance), Tanaris, Felwood, the Hinterlands, Un'Goro and Western Plaguelands from 225, with Bright Baubles (+75, Old Man Heming in Booty Bay) so nothing gets away. That's where WoW Forever's fishing guide sends 225-300, and where the fish 250+ Cooking wants live. Entering one of those zones, the chat line says the lure is what keeps fish from getting away.
- **Fish that get away are counted too**, per zone and per 5 points of skill. Once 10 casts are logged, entering a zone shows what you measured there ("3 of 40 got away") alongside the table.
- **Fishing log:** every catch is logged per zone, so "fish them in X" follows where you actually caught that fish. Until a zone has 15 catches, Classic's waters are used.
- Materials nobody sells with no Auction House price are no longer priced at the game's listed price, which for a drop means nothing (190 Zesty Clam Meat came out at 1c). The buy list says when the last AH scan had fewer than the plan needs.

## 1.3.2 — 2026-11-12

- **Fixed: a side of a box could be missing**, e.g. the right line of the recipes box and its buttons when the game window is an odd number of pixels wide. Every Void box now always shows all four border lines.

## 1.3.1 — 2026-11-12

- **The VoidProf window and the vendor recipes window can be dragged** and stay where you put them, even after a restart.
- **Void hub button:** left-click opens one panel with all your Void addons by name, grouped, each with its own on/off switches (it replaces the ring of icons), with a background slider. The hub's info window now stays where you put it.

## 1.3.0

### WoW Forever
- **Leveling plans with Forever's own recipes** (from its game data) for Alchemy, Blacksmithing, Cooking, Enchanting, Engineering, First Aid, Leatherworking and Tailoring, replacing Midnight's recipes there.
- **Stops at your rank cap** (75 / 150 / 225) and says what raises it; at the cap it says so instead of "nothing left to level".
- **Recipe books vs trainers:** recipes taught by a book (Manual: Strong Anti-Venom) say so; trainer recipes count as easy to get when picking the cheapest path.
- **Selling what you make counts:** what your crafts bring back (vendor, or the Auction House after its cut for up to 20 of each) lowers the cost, and the summary says what it costs all told.
- **Vendor-sold materials** are priced at the nearest vendor that sells them (with VoidGPS).
- **Numbered steps, in order,** at the top of each profession's plan.

## 1.2.6

- **WoW Forever: zone tips.** Entering a zone, one chat line tells you whether it's your territory or contested (on a PvP realm), whether fish get away there at your Fishing skill, which herbs and ore there still give you skill, and what the beasts there are worth for Skinning. Once per zone per session; switch it off in the Void hub's quick box (Prof: Zone tips).
- **Fish where it's safe:** the Fishing plan now lists, for your skill, the zones where nothing gets away in your own territory first, then the contested ones. Every catch gives skill at the same rate wherever nothing gets away, so your own territory levels you just as fast. Zone names are colored: white your territory, orange contested, red enemy.
- **What is this item for? (WoW Forever)** Hover a fish, meat, herb, ore, cloth or any other reagent: the tooltip names YOUR recipes that use it while they still give you skill (colored orange, yellow, green), and a recipe you can buy now or within 25 skill ("learn at 225: Spotted Yellowtail, Gikkix (Tanaris)"). Only your professions, at most 3 lines, and nothing at all when nothing fits. Every Forever recipe and reagent comes from Blizzard's own game data.
- **Herb and ore tooltips** say whether they still give you skill (always, usually, sometimes) or what skill you need first. Nodes that no longer give you skill get no line.

## 1.2.5

- **Fixed: Cast Cooking Fire did nothing on WoW Forever.** Forever's campfire is an item, the Campfire Kit, not a spell. The button now uses your best kit (Expert, Journeyman or Basic), and you click the ground to place it, the same as right-clicking the kit in your bags. With no kit in your bags it says so. On retail it still casts Basic Campfire.
- **Fixed: box borders missing a side** at some screen positions; borders are now exactly one screen pixel.

## 1.2.4 — 2026-11-08

- **A recipe you already have is no longer one to go buy.** If it's in your bags or bank, the zone popup leaves it out, and the vendor list marks it "in your bags".
- **Recipes with a level requirement** (WoW Forever: Recipe: Sagefish Delight needs level 30) show "level 30" in the list and don't pop up until you can learn them.
- The popup updates as soon as you buy one.

## 1.2.3 — 2026-11-08

- **Fixed: recipes you already know showing up as ones to buy.** Some recipe items are named differently from the recipe they teach ("Recipe: Mithril Head Trout" teaches Mithril Headed Trout), so the zone popup and the vendor list kept sending you to buy them. VoidProf now also asks the game, the same "Already known" check that turns a recipe red at a vendor.

## 1.2.2 — 2026-11-07

- **Merchant's Favor recipes get their own section** under the vendor recipes in each crafting tab, with what they cost (Favor and reputation) next to your own Favor and Azeroth Commerce Authority standing, in red when you're short. The main list and the zone popup are recipes you buy with gold. (Needs VoidGPS 0.3.2.)
- **A recipe you learn drops off right away**, from the zone popup and the open list, without opening the profession window first.

## 1.2.1 — 2026-11-07

- Remembers which item each of your recipes makes (when you open the profession window), so VoidAH's Crafting deals can tell you what's worth making and selling.

## 1.2.0 — 2026-11-07

- **WoW Forever: recipes from vendors you don't know yet.** Every crafting tab (Cooking, First Aid, Tailoring, Alchemy...) lists the vendor recipes for that profession you can learn now, then the ones within 25 skill ("at 60"), with the nearest vendor, limited stock and price. Click one for the way there.
- **A popup when you're near one:** enter a zone where a vendor sells a recipe you can learn and don't know, and a small window says who and what, with **Show the way**. Once per zone per session, never in combat; "Don't show these" or the **Popups** button in a crafting tab turns it off and on.
- Needs VoidGPS for the vendor lists. Open each profession window once so VoidProf knows which recipes you already have.

## 1.1.0 — 2026-11-07

- **WoW Forever: a leveling plan for Herbalism, Mining and Fishing.** Under "Next skill cap" each of these tabs now lists every step from 1 to 300: the skill range, what to pick or mine in it (colored for your skill: orange always gives skill, yellow usually, green sometimes, grey never, and "at 85" for what you can't gather yet), the bars to smelt for Mining, and **where**: the zones with the most spots, your continent first. Your step is highlighted.
- **Nearest spot:** one click starts a route to the closest place a herb or ore that gives you skill can spawn (needs VoidGPS, which holds the spots).
- **Fishing:** every catch can give skill wherever you fish, so each step lists the zones where no fish get away at that skill.
- **Your crafts, colored for skill**, so you can see whether Forever's crafts (Incense Candle, Lodestone, Fish Bowl...) still give skill.

## 1.0.3 — 2026-11-07

- **Works on WoW Forever.** It showed as incompatible there.
- **WoW Forever: past the skill cap.** Each profession tab says what lifts its cap. For Cooking, Fishing and First Aid that's a book at 150 (Expert Cookbook from Wulan in Shadowprey Village, Desolace, or Shandrina in Ashenvale; Expert Fishing from Old Man Heming in Booty Bay; Expert First Aid in Dustwallow Marsh or Arathi Highlands) and a quest at 225. It says whether you can do it yet, notices the book in your bags, and **Show the way** sets a waypoint. You also get one chat line when a profession hits its cap.

## 1.0.2 — 2026-11-05

- **Tabs fit the window.** With five professions plus Cache, the last tab ran past the window's right edge; the tabs now share the width.
- **Long lines no longer overlap.** A long knowledge line (like "need Renown 0/6 with the faction...") wraps to a second line instead of running over the line below it.
- The list stops above the version note at the bottom instead of running under it.

## 1.0.1 — 2026-11-04

- **Knowledge for every profession.** Alchemy, Blacksmithing, Enchanting, Engineering, Inscription, Jewelcrafting, Leatherworking, Tailoring and Skinning now get a **Next:** line that says where to put your knowledge points, following your ranks, plus their 8 knowledge treasures (click one for a waypoint) and the monthly Darkmoon Faire quest. Before, only Herbalism and Mining had this.
- **The leveling plan follows your crafting.** With VoidProf open, the plan is worked out again a second after you craft, use materials or gain skill, instead of when you next open it.
- **Treasures you've looted are learned as you play.** Where VoidProf doesn't know a treasure's hidden tracking yet it shows "?"; the first time any of your characters loots it, VoidProf remembers it for all of them.

## 1.0.0 — 2026-11-03

First public release.

- **Leveling from what you have.** Each crafting profession's tab shows what you can craft for skill right now from what your characters hold, the cheapest path to 100, what to mill and craft first, what to take from which character, and what's still to buy. This planner used to live in VoidAH; VoidAH's Professions tab now shows VoidProf's plan as a shopping list with Buy buttons.
- **Inks from your herbs.** For Inscription the plan mills herbs into pigments and crafts inks when that's cheaper than buying, in whole mills of 10 herbs. Milling yields are learned from your own milling.
- **Your other characters' materials** count with VoidGather installed.
- **Your spare gear counts too.** With VoidGear, the dust, shards and crystals that disenchanting your spare gear should give (what its Spares tab marks "disenchant") count as yours, so the Enchanting plan stops buying what your old gear holds. "Craft now" leaves them out until you've disenchanted.
- **Each character keeps its own recipes and skill.** Two characters with the same profession no longer overwrite each other's; open each profession window once per character.
- **Knowledge paths show the same numbers as the game** (the unlock point no longer counts: 0/30, not 0/31), so "what to spend next" moves on at the right time.
- **Vendor book requirements** check this expansion's skill, not another expansion's.
- **In combat** the panel waits (the Cooking tab's fire button is a protected button), and "Cancel" stops the fillet queue without trying to stop your current cast, which addons can't do.

## 0.2.0

- Knowledge advisor: what to spend points on next, the weekly / monthly / one-time knowledge checklist with waypoints, recipe sync, Cooking helpers.
