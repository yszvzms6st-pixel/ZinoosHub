# Zinoos Hub

Client automation for Roblox. One loadstring works in every supported game:

| Game | Hub file |
|---|---|
| **Lift Rock For Eggs** (Place ID `76731343328034`) | `games/LiftRock.luau` |
| **Deep Fishing** (Game ID `10526853622`) | `games/DeepFishing.luau` |
| **Solve The Cube** (Game ID `10769259605`) | `games/SolveTheCube.luau` |
| **Climb For Animals Eggs** (Game ID `10765490774`) | `games/ClimbAnimals.luau` |
| **Throw Food For Animals** (Game ID `10766972131`) | `games/ThrowFoodAnimals.luau` |
| **Ant Evolution** (Game ID `10773487349`) | `games/AntEvolution.luau` |
| **Snipe For Animals** (Game ID `10776692342`) | `games/SnipeForAnimals.luau` |
| **Throw An Egg Into Space** (Game ID `10775691788`) | `games/ThrowAnEgg.luau` |
| **Fake a Player** (Game ID `10772423220`) | `games/FakeAPlayer.luau` |
| **Anime Pixel Legends** (Game ID `10774764208`) | `games/AnimePixelLegends.luau` |
| **Build an AI** (Game ID `10776505075`) | `games/BuildAnAI.luau` |
| **Chop a Tree and Grow an Egg** (Game ID `10774649708`) | `games/ChopATree.luau` |

## Load it

Latest `main`:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/yszvzms6st-pixel/ZinoosHub/main/ZinoosHub.luau"))()
```

`ZinoosHub.luau` is a small loader. It checks which game you are in and loads that game's hub from `games/`. In a game that is not on the list it prints a warning and does nothing.

Pin one commit when you want a game's hub to stay on that version. Load the file under `games/` at that commit directly. Replace the hash with the commit you want:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/yszvzms6st-pixel/ZinoosHub/<commit>/games/LiftRock.luau"))()
```

Commits from before the loader existed kept the Lift Rock hub in `ZinoosHub.luau`, so an older pinned link still works.

## Deep Fishing

Uses the same window as the Lift Rock hub. Pages: Home, Fishing, Economy, Enchant, Webhooks, Player and Settings. Anything that walks you away from the water waits for the current cast to finish and brings you back.

**Fishing**

- **Auto Fish** turns on the game's own auto fishing, including below its Level 5 unlock. If you leave the water it puts you back at your fishing spot.
- **Auto Perfect Fishing** lands Perfect throws at the **Perfect Chance** you set, with the shorter waits of the AutoBoost enchant.
- **Fast Reel Animation** skips the rare catch showcase. **Game Double Speed** turns on the game's own 1.5x speed, which needs the group. **Fast Win Rare Fights** clicks fights at the game's 12 clicks a second cap.
- **Auto Collect Fish** grabs fish straight from the school while the hook window is open, up to your hook capacity. **Collect Rarities** and **Collect Mutations** pick which ones; nothing ticked takes everything. **Auto Stop When Empty** reels in once nothing you want is left.
- **Auto Collect Finds** grabs finds in the water, filtered by **Find Types**.
- **Auto Claim Big Fish** walks to the Next Day Reward and claims the big fish once it reads Claim!. **Auto Claim Free Rewards** claims the playtime gift, daily rewards, the daily free claim, the group reward and achievements. **Auto Feed Big Mouth** feeds it your cheapest plain fish until it is full, and is off by default because it uses those fish up.
- **Redeem All Codes** tries every known code you have not redeemed, plus any **Extra Codes**. **Code** redeems one.

**Economy**

- **Auto Sell All Fish** sells at **Sell When Fish Count**, and **Auto Sell When Inventory Full** sells when the bag is capped. With **Sell Rarities** or **Sell Mutations** ticked it sells only matching fish, one at a time by id, so a fish you keep is never sent. **Rarity + Mutation Match** is Either or Both. **Sell Filtered Fish** and **Sell All Fish** run it now. Favorited fish are never sold.
- **Auto Favorite Fish** favorites fish matching **Favorite Rarities** and **Favorite Mutations**, a few at a time, since the game drops big bursts. **Game Auto Favorite** sets the game's own setting.
- **Auto Buy Best Bait** buys the luckiest bait you can afford here when you run out. **Auto Buy Best Rod** buys and equips the strongest rod you can afford, skipping event, Maze, Cave and Volcano rods. **Auto Buy Upgrades** buys the cheapest ticked upgrade; nothing ticked buys any.
- **Auto Use Best Bait** and **Auto Use Bait** put bait on whenever none is on. Each has a Now button.

**Enchant**

- **Auto Enchant** holds the picked **Stone** at the Enchant Shrine and rolls, waiting **Delay Between Rolls**, until one of the **Stop On Enchants** lands or the stones run out. The shrine is not in World 1.
- **Auto Reroll Held Fish** spins the fish you are holding at the Mutation Dealer until one of the **Stop On Mutations** lands or the scrolls run out. **Use Ultra Scrolls** and **Skip Animation** work like the dealer's own buttons. Fishing waits while this is on.

**Webhooks** posts catches that match **Catch Rarities** or **Catch Mutations** to a Discord webhook, and optionally each sale and an hourly report.

**Player** has WalkSpeed, Jump Power, Infinite Jump, Noclip, **Teleport To** for the NPCs in this world, and **Travel To World** for worlds you have unlocked.

**Settings** has Hub Size, Anti AFK, Auto-load on Rejoin and Unload.

Settings save per account to `Rayfield/Configurations/ZinoosHub/DeepFishing_<UserId>.rfld`. Right Control opens and closes the menu; Left Control hides or restores the whole hub.

## Solve The Cube

Uses the same window as the Lift Rock hub. Pages: Home, Main and Player.

**Main**

- **Auto Solve** types the right key for every move during a race. It asks the game's own guide for the next move and turns the cube through the game's own input, so each move reaches the server as a normal key press. **Moves Per Second** sets the speed; around 20 to 25 beats most players. **Humanize** adds small random gaps between moves. Zero Assist rounds are left to you.
- **Auto Ready** presses Ready as soon as the cube is shown, readies the modifier vote, and confirms the powerup intro.
- **Auto Sit** takes a free seat through the seat's own Sit prompt and stands up from a seat the server already freed. **Prefer Tables With A Player** picks a table where someone is waiting. **Table Type** picks Normal or Pro tables. **Auto Skip Replay** skips the replay after each game.
- **Auto Bot If No Players** asks for the picked **Bot** when nobody sits down within **Wait Before Bot**. The ladder only unlocks a bot once you beat the one before it, so until your pick is unlocked it asks for the highest bot you have unlocked.
- **Auto Modifiers** votes your **Gameplay**, **Modifier** and **Powerup** picks before it readies up, since voting closes once both sides are ready. The game locks modifier cards against ladder bots you haven't beaten, on a first game and when a player is new; those picks are skipped and the activity log says why.
- **Auto Buy Chairs** buys chairs from today's shop that you don't own. **Auto Buy Crates** keeps buying the picked **Crate** while you have the coins. **Open Bought Crates** opens them. These spend coins and are off by default.
- **Auto Claim Daily**, **Auto Claim Quests** and **Auto Claim Achievements** claim the daily login reward, finished daily quests and reached achievements, using the same checks as the game's own menus. They are on by default.
- **Hub Size** is Compact, Normal or Large.

**Home** shows coins, solves, your table and the match phase, plus an activity log with session solves, bot requests and what was bought, and the theme box.

**Player** has WalkSpeed with **Speed**, Infinite Jump, Noclip, Instant ProximityPrompt, **Fly** with **Fly Speed**, Anti AFK, No Gameplay Paused, Auto Reconnect on Kick, Disable 3D Rendering, FPS Boost, Hide UI On Start, **Toggle Key**, and Rejoin, Server Hop, Lowest Server, Copy Job ID and Unload.

Settings save per account to `Rayfield/Configurations/ZinoosHub/SolveTheCube_<UserId>.rfld`. With no theme saved it uses the theme from your Lift Rock save. Your Toggle Key opens and closes the menu; Left Control hides or restores the whole hub.

## Ant Evolution

Uses the same WindUI window as Throw Food For Animals. Pages: Home, Farm, Progress, Player and Settings. The farm walks you onto nearby food and the game collects it.

**Farm**

- **Auto Orb Farm** steps you onto nearby food. The game collects it once you are close enough. It does not grab food from across the map. While Sugar Rush is up it goes to the sugar ring and stays there, because the top 3 prizes are worth more than the food.
- **Auto Bite** bites an enemy that is already in reach at the game's accepted maximum rate. **Auto Ability** uses your equipped mutation ability on a nearby enemy. **Chase Bugs** walks into range of bugs.
- **Smart PvP / Kill Aura** is opt-in. It chases the lowest-health attackable real player whose maximum HP is not above yours, bites at the native accepted rate, uses an equipped combat ability, and makes God Mode retreat earlier. It ignores stronger players, bots, and players protected because they are more than the live game's `MercyGap` below your stage.
- **Smart Event Priority** actively chases event bosses and creatures, including the Red Swarm, and handles Treasure Hunt chests. **Auto Collect Worms** collects Worm Rain drops.
- **Auto Power-Ups** collects nearby temporary Speed, Mega Bite, Magnet, x2 Power and Shield pickups before they expire. **Auto Lost Eggs** finds all 20 hidden eggs for their DNA, mutation rolls and completion reward.
- Blocked power-ups are automatically abandoned for 30 seconds when the ant makes no meaningful progress for 3.5 seconds, preventing the farm from getting trapped against cave walls or terrain.
- **Quest Objective Assist** runs the matching food, bug, evolve, roll, pet, worm and dungeon objective. PvP ant quests are a separate opt-in.
- **Auto Dungeon** enters when a run is available and fights the waves and boss. Dungeon movement uses the lower dungeon floor instead of treating it as the surface void.
- **Critter ESP** shows bug names and health. **Player ESP** shows other players.

**Progress**

- **Auto Evolve** evolves when you have the power. **Auto Rebirth** rebirths only at the top stage.
- **Auto Buy Upgrades** buys the cheapest enabled DNA upgrade. The shared **DNA Reserve** also protects DNA from pet hatches, mutation rolls and cosmetic crates.
- **Auto Hatch** supports Royal, Colony or Best Affordable and can stop when a selected hatchable pet is owned.
- **Auto Equip Best Pet** equips your strongest pets. **Auto Fuse Pets** levels a pet when you have enough spare copies while keeping one of each pet.
- **Auto Roll** can save rolls for Lucky Hour or a personal luck boost and stop at a selected rarity or mutation. **Auto Equip Best Mutations** fills your slots with the rarest mutations you own, and **Auto Best Breed** wears your strongest unlocked breed.
- **Auto Claim Rewards** claims daily, playtime, quests and records. **Auto Battle Pass** claims reached free and already-owned premium rewards, weekly quests and the weekly bonus. **Auto Kill Rewards** claims reached kill milestones. **Redeem Codes** redeems the known codes once.
- **Auto Mole Trade** exchanges worms for a selected free Mole Shop reward while keeping a worm reserve.
- **Auto Cosmetic Crates** opens the selected DNA crate while keeping the DNA reserve. **Auto Best Aura** equips the highest-rarity aura you own.

**Home** shows power, stage, rebirths and what the hub is doing, plus **Claim Now** and **Equip Best Now**.

**Player** has server-aware **God Mode**, Walk Speed, Infinite Jump, Noclip, Instant Interactions, Fly, Anti AFK, Auto Reconnect, Hide Roblox Pause Popup, a reversible **Potato Mode** that enables the game's own low-quality path and suppresses particles, trails, beams, lights, decals, water and post effects while keeping the game and hub visible, AFK Black Screen, and Rejoin, Server Hop, Lowest Player Server and Copy Job ID. Potato Mode incrementally scans the world and filters new objects so enabling it does not freeze busy servers. God Mode escapes at 72% real HP, waits outside attack range for server regeneration, then returns to the map; it does not fake the Humanoid health bar.

**Settings** has the theme, menu size, open key, and Unload. The Zinoos button opens the window. Right Control opens and closes it on PC.

Settings save per account to `Rayfield/Configurations/ZinoosHub/AntEvolution_<UserId>.rfld`.

## Climb For Animals Eggs

Uses the same window as the Lift Rock hub. Pages: Home, Main and Player. Everything is judged against your weakest equipped animal.

**Main**

- **Auto Egg Farm** grabs the best world egg in any biome and carries it home. With **Only Upgrades** on, it only takes eggs that earn more than your weakest equipped animal. It skips the night and the last seconds before it. The server only lets you reach the height you have climbed in that server, so when the egg is higher than that, the farm walks to the climbing wall, climbs to the top like a player and steps onto the top island; after that every biome on the tower is reachable until you leave the server. A biome where pickups keep failing is skipped for 10 minutes, and the activity log says so. **Guard Protection** stops guards stunning you while you carry an egg.
- **Treadmill When Idle** trains speed on your own treadmill whenever no egg is worth taking, and claims the treadmill bonus multipliers as they show up.
- **Auto Place** places an inventory egg only when it beats your weakest animal or fills an empty team slot, and waits for the server to confirm each one. **Auto Hatch** runs the game's own auto hatch. **Auto Equip Best** re-equips your best animals whenever your inventory changes.
- **Safe Auto Fuse** puts three matching animals in the Mutate Machine only when the result beats your weakest animal and you can afford it, then collects it. It leaves the machine alone if you filled it yourself.
- **Auto Rebirth** rebirths once every requirement is met. **Auto Base Upgrade** buys the next base level when you can afford it, and is off by default.
- **Halloween Event.** **Auto Candy Farm** goes through the Halloween portal (it needs the portal open and its 2.5M speed), climbs the Halloween ladder once, and kills mini monsters with your Bat, collecting the candy they drop. It only runs when no egg is worth grabbing, and an egg worth grabbing still comes first. **Auto Buy Halloween Egg** spends candy on the Halloween Dimension Egg, 250 each. Both are off by default. **God Mode**, on by default, keeps you alive while farming: the server deals monster damage by distance, so no client can block it, but God Mode breaks off a fight below a third of your health, and below half heals at the dimension's spawn, where no monsters roam, before going back. If you die anyway, the farm carries on after you respawn.
- **Auto Sell Junk** sells, every **Sell Every (min)**, the items that earn less than your weakest animal. Equipped and placed animals, fuse inputs, mutated items, and any stack that could fuse into a team upgrade are kept.

**Home** shows cash, speed, rebirths and what the hub is doing, an activity log, **Sell Junk Now** and **Equip Best Now**, and the theme box.

**Player** has WalkSpeed, Infinite Jump, Noclip, Instant ProximityPrompt, Fly, Anti AFK, No Gameplay Paused, Auto Reconnect on Kick, Disable 3D Rendering, FPS Boost, Hide UI On Start, **Toggle Key**, and Rejoin, Server Hop, Lowest Server, Copy Job ID and Unload.

Settings save per account to `Rayfield/Configurations/ZinoosHub/ClimbAnimals_<UserId>.rfld`. With no theme saved it uses the theme from your Lift Rock save. Your Toggle Key opens and closes the menu; Left Control hides or restores the whole hub.

## Lift Rock For Eggs

This hub trains on your own gym, grabs an eligible egg, and comes back. It does not sell pets, delete pets, or buy paid instant rock lifts.

Running it again replaces the hub that is already open. The new run stops the previous loops, disconnects its connections, puts back temporary bench, prompt, collision and purchase-pad changes, and removes the old menu before it starts. Saved Low End and Lite Pets stay as they were. The original graphics settings are remembered from the first load and are not recaptured while Low End is on.

### What it does

- Trains strength on the bench until rebirth has no next tier, then trains speed on the treadmill.
- Leaves training only for the eligible egg that earns the most in the ticked zones. Abyssal, Crabby, and Cursed eggs come before a plain egg of the same rarity. It checks every ticked zone during the day, then goes again two seconds after a pickup. Pearls are saved for Trench Eggs. The fresh default is Divine, in the Meadow zone. An old save that still has the automatic Prehistoric zone is moved to Meadow once. Zones you pick yourself are kept, and you can tick more than one. Abyss is one of the zones you can pick.
- Auto Trench is a switch. When it is on, the hub leaves the bench for the seal, keeps lifting until the rift opens, then stops holding you so the game can pull you in. Inside, it lifts the strongest pinned tentacle you can actually move and taps out of a grab. A Crown tentacle heavier than your strength is left alone. Trench Shop is its own switch and spends pearls on Trench Eggs only. It does not buy Robux rift skips, pearl packs, or paid boosts.
- Home has an Activity card. It shows the countdown until the next Trench, whether you are heading to the rift, lifting the seal, or in the fight, how many pearls you have, and the latest gym, floor, trail, daily, index, stash, and shop actions.
- Rebirths, buys gym upgrades and trails, claims the daily reward, and works through the index.
- Opens eggs when they are ready, and equips a better bag pet only when it earns more than the worst hatched pet on the plot. A failed swap puts that same pet back on its old spot.
- Custom theme colours still apply when a picture URL is rejected. Theme pictures are downloaded only from `ysoyjfnigavjajrjftmv.supabase.co`.
- Can take the free stash, lighten pet visuals, and draw egg and inventory ESP.
- Low End lowers this session's graphics only. It does not change the saved Roblox quality setting.
- Sends a Discord message when an eligible egg matching the selected rarity appears, is stolen, or hatches.
- Anti AFK keeps the session in the game while you are idle. It tries VirtualUser first, then VirtualInputManager, and pulses again every eight minutes. It does not move the character, leave the bench, or press anything on screen. If neither input method exists, the switch stays on and the tracker says Anti AFK is unavailable. The eight-minute gap matches the idle pulse in the script.

A fresh save turns these on: Auto Train, Anti AFK, Auto Rebirth, Auto Upgrade, Auto Trails, Auto Steal, Auto Trench, Trench Shop, Auto Open, Equip Best, Auto Daily, Auto Index, Free Stash, Lite Pets, Egg ESP, Inventory ESP, Low End, and Webhook Alerts. An existing configuration file is loaded once at startup and kept. Saved toggles, the webhook URL, menu position, and rarity stay as they were. A missing zone, or an old automatic Prehistoric zone, becomes Meadow until you choose a zone. Auto Sell stays off.

Press **Right Control** to open or close the menu, or **Left Control** to hide or restore the whole hub. Drag the top bar or the sidebar to move the window. The Zinoos button can be dragged too.

### Saved configuration

The hub writes one file per account:

`Rayfield/Configurations/ZinoosHub/ZinoosHub_<UserId>.rfld`

`<UserId>` is your Roblox user id. If that id is missing, it falls back to:

`Rayfield/Configurations/ZinoosHub/ZinoosHub.rfld`

Both paths are in the executor workspace. The file stores the Discord webhook URL as plain text. Anyone who can read the executor workspace can read the URL. Do not share that file. The webhook box in the menu is hidden until you press Show webhook. Hiding the box does not encrypt the file.

### Unload and reload

Unload stops this run, disconnects the connections it created, restores the methods and temporary changes it made, puts pet visuals and the original graphics back, and removes the menu and the inventory HUD. A second Unload does nothing harmful. Run the loader again after that. The next load can remember a fresh graphics baseline. Webhooks, features, and Unload work on the new run. Repeating unload and reload does not stack menus, heartbeats, hooks, or inventory HUDs.

Search covers Home, Main, and Discord. A result on another page opens that page. Clearing the search shows the page contents again.

If a game update removes something one feature needs, that feature turns off and names the missing piece. The rest of the hub keeps running. The next load tries the feature again.

## Executor

The script expects an executor that provides `request`, `filtergc`, `getupvalues`, `getconnections`, `fireproximityprompt`, `readfile`, and `writefile`. `request` is what Discord alerts use. If it is missing, the Test Webhook button says so instead of failing quietly.

