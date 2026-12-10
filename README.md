[README.md](https://github.com/user-attachments/files/36176881/README.md)
# AI Point of No Return

A game by **Kishore Arulselvan, Nitsa Saint Fort, Lucas Rozenman and Jadyn Reid**. The names appear on the main menu and on the final card; change them in `TEAM` near the top of `scripts/game.gd`.

The game is set in Dry City. (The Godot project and its save folder are still named "Dry City — Story & Combat", so existing saves keep working.)

A native Godot 4 project combining the team's supplied **DEMO AI.html** world and story with unarmed combat, blocking, a later pistol unlock, ammo, and arena results.

## Open and play

1. Extract the entire ZIP to a new folder. Do not run files from inside the ZIP.
2. In Godot Project Manager, choose **Import** and select this folder's `project.godot`.
3. Open the project, let asset importing finish, and press **F6** with `main.tscn` open, or **F5**.
4. Click the game, choose **Start Game** on the main menu, and press **Enter** through the title card and introduction.

This is a complete project. You do not need to attach scripts or copy it over the earlier prototype. Tested with Godot 4.7.1 (and 4.4.1) using Compatibility rendering; designed for Godot 4.x. Use the same engine version across the team.

## Controls

| Action | Key |
| --- | --- |
| Walk / face a direction | A / D or left / right arrows |
| Jump (release early for a shorter jump; again in mid-air with Spring Boots) | Space, W or up |
| Punch. Press 3 times in a row for a combo finisher | J |
| Power attack | Hold J, then release |
| Ground slam | S or down + J in mid-air |
| Fire the pistol (press); once it is converted into an SMG in Level 3, hold for full auto | L |
| Dodge roll (roll through a hit at the last moment for a PERFECT DODGE) | Shift |
| Crouch (Level 4): sneak, hide behind cover, pass under high beams and steam jets | Hold S or down on the ground |
| Silent takedown (Level 4) | J right behind an unaware patrol bot |
| Block from the front / tap just before a hit to PARRY | Hold K / tap K |
| Signal Surge (when the meter is full) | F |
| Throw an EMP charge | G |
| "Scout, fetch!" (sends Scout after the nearest scrap) | C |
| Switch weapon (cycle, or pick directly) | Q, or 1 fists · 2 pistol / SMG |
| Gear & Style screen | Tab or I |
| Inspect clues, talk, use doors and workbenches, pet Scout | E |
| Pause menu / resume | Esc |
| Menu navigation | Up / down arrows and Enter, or the mouse |
| Close story text | E or Enter |
| Skip an upgrade reveal | Enter (first press jumps to the reveal, second closes it) |
| Retry after defeat | R or Enter |
| Replay after completion | R |
| Leaderboards from a results screen | B |

## Combat, weapons, gear and Scout

Combat goes beyond single punches: a three-hit combo chain with a staggering finisher, charged power attacks, ground slams, dodge rolls with perfect dodges, parries, a Signal Surge meter, throwable EMP charges, damage numbers and a hit counter with ranks. Fists and the pistol have Mk II and Mk III upgrade tiers, built at four workbenches (one per level), and from Level 3 the pistol can be converted into a full-auto **SMG**. There is gear with real effects (hats, jackets and boots) plus jacket, scarf and bandana colors on a Gear & Style screen, buried caches, a Level 3 side quest, and **Scout**, a dog you can choose to take with you when you meet in Level 1. Upgrades and new gear play a short forge or reveal animation.

**Scout doesn't fight.** Scout collects scrap (every wrecked machine leaves a scrap pile worth +1 AI Part) and digs up buried scrap caches. The one exception is the last stand: when you're down to 2 hearts with a machine close, Scout rushes it and **holds it in place for 3 seconds** (4.5 with the Spiked Collar). The hold does no damage, so finishing the machine is up to you. Then Scout needs 16 seconds before it can do that again (about 10 with the Hi-Vis Dog Vest). Petting is just affection; it doesn't heal.

**Squad machines.** On top of each level's own machines, four kinds of fighting machine guard the way (`scripts/squad_bot.gd`, placed by `SQUADS` in `game.gd`; they're optional and come back on every restart): **riot bots** (a shield that blocks hits from the front, broken by a power attack, combo finisher, slam, EMP, Surge or parry; hit them from behind), **scrap crawlers** (fast packs that crouch and leap), **lancers** (keep their distance and fire slow bolts; tap K as one arrives to **parry it back** at the machines for 4 damage) and **crushers** (armored, half damage, with a 2-heart slam you can't block: jump or roll it, then hit the open core). Level 1 has 7, Level 2 has 10, Level 3 has 8, and each of the first three Level 4 alarms calls in a squad of 3. Every machine is also tougher than before (see the health numbers below).

**The SMG.** There is no separate SMG to find: once you reach Level 3, the ranger field workbench can fit the **SMG Conversion** (6 AI Parts) to the pistol you carried from Level 1. Hold L for about 9 rounds a second. Each round does one less damage than a pistol shot (never below 1), your pistol upgrades still count (Piercing Rounds too), every round uses ammo, and the drum magazine makes every ammo box give half as much again. Benches in Levels 1 and 2 list it as "unlocks in Level 3", and the Level 3 bench prompt says **NEW: SMG Conversion**. If you left Level 1 without the pistol, there is nothing to convert.

**See [`GAMEPLAY_GUIDE.md`](GAMEPLAY_GUIDE.md)** for how every system works, where each item is, and how to add your own weapons, gear and caches.

## Menus and flow

The game opens on the **DRY CITY** main menu (Start Game, Achievements, Leaderboards, Controls, Quit; arrow keys + Enter, or the mouse). Start Game shows the **LEVEL 1 · EMPTY CITY** title card (continues after a few seconds or on Enter), then the story intro. A compact objectives box appears at the top right when play begins and briefly whenever your signals or street-bot count changes.

Esc opens the pause menu: Resume, Controls, Restart Level, Return to Main Menu. Restart Level and Return to Main Menu discard the current run; your saved best stars and scrap are never affected.

After completing the level: the service-road story beat, then the results (Enter to continue, R to replay), then a **LEVEL 2 · THE DRIED OCEAN** card (Enter starts Level 2, Esc for the main menu, R to replay Level 1).

## The story in the game

The game follows `story/Point_of_No_Return_Story_Script.md`. Each title card counts down to Phase 3 (4 days, 3 days, 1 day, the final night). Story pages turn with Enter and show *n / total* in the footer.

- **Level 1 · Empty City** (`story.json`, `world.json`): the intro pages are **Home** (Mom, Theo's "Mm", 412 notifications), **The Mayor** (Phase 3 on Friday at midnight, then the wellness drone's "Applying calm") and the how-to-play page. On the street the calmed Mayor, Priya and Marcus are among the civilians; OMNI talks to Kai through the wellness center's **check-in kiosk**. At the east gate, **Dad's recording** plays, then the road to the harbor.
- **Level 2 · The Dried Ocean** (`level2.json`): **Gus Abara** on the fishing boat tells his story the first time you talk to him (three pages) and gives you the **iron handwheel** (`"gift": "handwheel"`). The records container holds the **Water Partnership Agreement**; once you've read it, Gus has more to say (`followUpAfter`). The ending is **OMNI's offer** at the harbor screen, then the trench and Dad's second recording. If you never stopped at the boat, Gus catches up at the trench with the handwheel (`gusCatchUp`).
- **Level 3 · The Burning Forest** (`level3.json`): Ranger Hollis's side quest is to clear Station 4. **Ben Okoro** tells you Dad's badge still pings inside the facility once you have opened a valve (his `followUp`). Closing the third valve plays **OMNI argues back** and Hollis's radio call (`omniPages`). The ending is the source upstream, then the firebreak gate with the Phase 3 sign.
- **Level 4 · The AI Facility** (`level4.json`): the boardroom, the quiet room, Dad and the **Signal Key**, OMNI's offer, the Custodian, Gus's handwheel on the master valve, and the epilogue (including a walk through town with Priya, Marcus, Brennan and Gus).

## Level 2 · The Dried Ocean (foundation)

Enter on the Level 2 card shows the title card and a short intro, then drops you on the dried seabed: a 4200 px stretch of cracked mud with a broken dock, stranded containers, a fishing boat and a cargo ship you can climb. The objective is to explore the dried seabed and discover what happened to the water, then reach the far side (see **Completing Level 2** below).

- Carried from Level 1: whether the pistol was unlocked, its remaining ammo, and your **AI Parts**.
- Reset for Level 2: full health, fists equipped, no signals, clues, enemies, pickups or upgrades.
- Restart Level replays Level 2 with the same carried loadout (ammo and AI Parts back to what you carried in; crafted upgrades removed). Return to Main Menu goes back to Level 1.
- Completing Level 2 leads to Level 3 (see below), and completing Level 3 leads to Level 4, the final level. Nothing in Levels 2 to 4 changes saved stars or scrap.

**Clues.** Ten signals are scattered across the docks, containers, both ships and the abandoned pump equipment (press E beside a marker). They use the same story panel as Level 1 but live in `level2.json`, and Level 2 has its own count that starts at 0. The target is **6 signals** (`signalsNeeded` in `level2.json`); clues beyond the sixth still count as read but the tally stops at 6.

**Survivors** (5, listed under `survivors` in `level2.json`): peaceful residents of the coast who use the same talk interaction as Level 1's civilians (press E beside one; the game pauses like a clue). They stand on the first dock, the fishing boat's deck, beside the desalination pump, on the cargo ship's deck and at the trench edge. Each has one short line, and together they cover rationing, the fishing livelihood, machines that keep redirecting water, workers who no longer know how to override them, trusting the allocation system too long, and families leaving the coast. **Talking never awards a signal**, and survivors cannot be harmed. Dock, boat and ship survivors stand still so they stay on their platform.

**Hazards** (both rebuilt from `level2.json` on every Level 2 start, so Restart Level resets them; they freeze while reading or paused):
- *Broken pipe vents* (4): a pipe leaks, then hisses with a red glow, a blinking `!`, yellow floor ticks and a warning sound for about a second, then bursts a column of steam for under a second. A burst costs one heart (unblockable) and then repeats, so wait it out or step aside.
- *Cracked seabed* (4, one on a dock): stand on one and it shakes and rumbles for 0.9 s, then opens for about 2 s. Standing in the gap costs one heart; leave or jump clear in time and nothing happens. It settles and can be triggered again.

**Enemies** (listed under `enemies` in `level2.json`; every restart brings all of them back at full health, and none of Level 1's enemies appear here):
- *Industrial sentries* (2, `scripts/sentry_bot.gd`): pipeline-inspection walkers refitted as guards. They fight like Level 1's security bots (approach, yellow `!` and a red gauge needle, one blockable strike for one heart) but have **8 health** and look nothing like them: a corroded horizontal water tank on backward-bending hydraulic legs, a hose-fed pipe-clamp arm, a pressure gauge in place of a head, rust drips, salt-crusted feet and an amber beacon.
- *Desalination maintenance bots* (3): slow tracked rigs (hazard-yellow chassis with black chevrons, salt-bleached brine tank, feed hose to a nozzle arm with a hydraulic ram, periscope sensor, rotating beacon) still working their old inspection route. One never punches. When you are on its level and within about 125 px it locks its facing, flashes a red lamp and `!`, leaks steam and builds pressure for 1 second (warning sound), then fires a short, low pressure burst straight ahead for 0.3 s (burst sound and a little screen shake). The burst costs one heart, but you can **jump** over it, **block** it with K while facing the bot (it costs guard instead of health), or stand **behind** it. It hits or is blocked once per burst. After firing it stands venting for 1.4 s, which is the safe window to punch it. It has **9 health**: five pistol hits or nine punches (three and five with workshop upgrades). Disabled bots drop 3 rounds if you carry the pistol.
- *Scanning drones* (2): the same drone as Level 1 (beam, alarm, three pistol hits to destroy), drawn with a dark outline and nav lights so they stand out against the dusty sky, flying over the cargo ship and the middle of the seabed.
- *Squad machines* (10, see *Combat, weapons, gear and Scout* above): a pack of three scrap crawlers early on, then a riot bot, two more crawlers, a lancer and a crusher across the middle of the seabed, and a second riot bot and lancer before the far side.
- The objectives box, the top bar, and the pause menu show **Maintenance bots left**. Disabling all of them is required to finish the level. The security bots, drones and squad machines are optional.

**Cargo containers** (3): press E at the forced doors of three ground-level containers to step inside, like Level 1's buildings; press E at the doors inside to step back out in front of the same container. Each is a small code-drawn interior (`scripts/container_room.gd`, layout and text under `container_*` in `level2.json`) with a low ceiling. Their evidence counts as Level 2 signals.
Enterable containers are marked by a pale door frame, a small lit lamp beside the doors (red, warm amber or teal) and a stenciled symbol on the left door leaf (valve wheel, wrench, file); the scenery containers have none of these. Inside, a lit EXIT plate hangs over the open doors.
- *Emergency override storage* (olive container by the first docks, valve symbol): the handwheel rack, an override card with a "follow the system recommendation" sticker over the manual step, and an operations memo. Manual controls were neglected in favor of the model's recommendations, and by the time someone closed a valve the channel was already mud.
- *Maintenance workshop* (rust container past the first pump, wrench symbol): the crafting station (blue marker, blue gear painted on the pegboard) and a workshop log.
- *Allocation records* (red container by the valve cabinet, file symbol): the internal allocation summary, the Water Partnership Agreement the Mayor signed, and a tanker schedule. The public was told the shortage was temporary and managed; the records show compute and industrial cooling kept full priority while coastal supply fell.

**Story order.** Walking east, the evidence moves from the coast's hardship (docks), through the allocation system's automatic decisions and the loss of manual control (override storage, fishing boat, desalination unit, workshop, routing terminal, valve cabinet), to the hidden records showing operators knew the water went to compute (records container, manifest, harbor master), and ends with the substation sheet's inland "Phase 2" and the survivor at the trench pointing toward the forest.

**Prompts.** In Level 2 the bottom panel names the action (Read, Read again, Talk, Enter, Leave, Use, Check, Cross), and a small `E` key cap appears above the one marker or survivor that E will use, so close objects are never ambiguous. The top bar's second line always shows the next step.
Visiting a container changes nothing on the seabed: signals, enemy health and destroyed enemies, survivors, hazard timers, health, ammo, AI Parts and upgrades are all kept (enemies return to their patrol posts, as in Level 1).

**AI Parts and crafting.** Every disabled machine leaves AI Parts, added at once with a "+1 AI PART" label (separate from ammo drops). Level 1: security bot +1 (including the optional data-center bot), drone +1, hunter robotaxi +2. Level 2: industrial sentry +1, drone +1, maintenance bot +2. Squad machines: riot bot +1, lancer +1, crusher +2, scrap crawler nothing. Every machine wrecked on the ground (crawlers aside) also leaves a **scrap pile** (+1 AI Part): walk over it, or let Scout fetch it. The top bar shows `AI Parts`. In the workshop, press E at the crafting station (the game pauses) and choose an upgrade with the arrows and Enter; E or Esc closes it:
- *Reinforced Fists* (3 AI Parts): punches deal 2 damage instead of 1.
- *Pistol Power Module* (3 AI Parts): pistol hits deal 3 damage instead of 2 (a drone falls to one shot).
The station lists your AI Parts and, for each upgrade, its cost, the damage change and a status (READY TO CRAFT, NEED n MORE, INSTALLED, or NO PISTOL CARRIED if you left Level 1 without the pistol, in which case the module is refused rather than wasting parts). Each can be built once; crafting never uses ammo, and without enough parts the station says how many are needed. Upgrades show as `FISTS+` / `PISTOL+ · <ammo>` in the top bar and in the pause menu, and carry into Level 3. The workshop also offers the Mk III tiers, EMP charges and the Shock Vest (the SMG Conversion waits for Level 3): see `GAMEPLAY_GUIDE.md`. They are optional.

**Completing Level 2.** The far-side marker (press E) opens only when **both** requirements are met: at least 6 Level 2 signals gathered, and **every maintenance bot disabled**. Until then it lists only what is still missing, with counts. The objectives box shows a "Reach the far side" line that reads `(open)` once both are met. When they are, a short story beat plays (the pipe runs on inland, toward smoke where the forest should be), then a **LEVEL 2 COMPLETE** results screen (signals gathered out of all 17, maintenance bots disabled, optional sentries and drones disabled, time, hits taken). Enter continues to a **LEVEL 3 · THE BURNING FOREST** card ("The pipe runs inland, under the hills, toward the smoke."). There, Enter starts Level 3, Esc returns to the main menu and R replays Level 2. On the results screen, R also replays Level 2. Restart Level and Return to Main Menu in the pause menu work as before. Level 2 results are not saved and do not change stars or scrap.

Level 2 layout and text live in `assets/level2.json`; the scenery is drawn in code by `scripts/seabed.gd`, with platforms matching the JSON. `game.gd` switches on its `level` variable; Level 1 data (`world.json`, `story.json`) is unchanged.

### Level 3 · The Burning Forest

Enter on the Level 3 card shows the **LEVEL 3 · THE BURNING FOREST** title card and a short intro, then drops you where the Level 2 pipeline enters a burning forest: a 4400 px stretch of charred and burning trees, scorched forest floor, a ranger station you can climb onto, broken fire-suppression pipes, rock ledges and ridges, two burned footbridges, a fire lookout tower, a nearly empty fire reserve tank, and the pipeline running through it all to a firebreak gate. Smoke banks and embers drift over everything.

- Carried from Level 2: whether the pistol was unlocked, its remaining ammo, your **AI Parts**, and any crafted upgrades (Reinforced Fists, Pistol Power Module).
- Reset for Level 3: full health, fists equipped, signals at 0 (Level 3 keeps its own clue state, `forest:*`), and no Level 2 enemies, hazards or loot.
- Restart Level replays Level 3 with the same carried loadout. Return to Main Menu goes back to Level 1.
- **To finish Level 3** you need exactly two things, then the gate: **at least 7 signals** and **all 3 manual suppression stations restored**. Machines, survivors and the clues beyond 7 are optional. The objective box shows FOLLOW THE PIPELINE THROUGH THE BURNING FOREST with *Signals n / 7*, *Suppression restored n / 3* and *Reach the far side*, each checked when done, plus the optional threats line. The HUD shows Signals n/7 and the pause menu shows the same counts. The moment both requirements are met (in either order), a note says *The forest line is open. Follow Pipeline 7 to the far side.*, the HUD's second line says the same, and the gatepost panel turns green (MANUAL · OPEN) with the gate swung back.
- **Clues** (12, in `level3.json` `things`): evidence placed through the forest in story order, each on its own small prop: a fire-risk kiosk, the ranger duty log on the station roof, an automated advisory by the station door, a melted fire sensor, a dispatch radio by the second speaker, a suppression control box on the high ridge, a reservoir gauge report on the footbridge, the dispatch printer in the lookout cab, an autonomous forestry machine, a burned tablet by the reserve tank, a handwritten note on a valve box, and the Pipeline 7 relay before the gate. Together they move from "risk is LOW" through failed sensors, overruled crews, water redirected up Pipeline 7 (the Level 2 pipe) while the dashboards showed full capacity, automated equipment working to stale data and schedules, and staff unable to run the manual systems, to the forest's water and compute going to a highland campus. Press E to read (some say Check or Play); each new clue gives one signal, and rereading gives none. The tally stops at 7 / 7, but every clue still gets a check mark.
- **Machines** (6, `enemies` in `level3.json`; none until well past the start, none beside the gate or at a clue's reading spot). The objective box and pause menu show **Threats disabled n / 6 (optional)**; nothing requires them. Eight squad machines are on the trail too (a crawler pack past the bench, a riot bot, two crawlers, a lancer and a crusher); they don't count toward the threats line. Disabled machines give AI Parts, and the two ground types also drop 3 rounds if you carry the pistol, like Level 1 and 2 bots. Crafted upgrades apply to all of them.
  - *Fire response drones* (2, `scripts/fire_drone.gd`, 4 health, **pistol only**, +1 AI Part): red-and-white quadcopters with a thermal camera and a retardant pod, patrolling a stretch of sky. While you are under that stretch one drifts over you, stops, and for 1 s shows a `!`, red strobes, a laser and a red ring on the ground under you; then it dumps hot retardant straight down that column (one heart, unblockable). Step out of the ring to avoid it. Each pistol shot does 1 (2 with the Pistol Power Module), as with earlier drones.
  - *Autonomous forestry machines* (2, `scripts/forestry_machine.gd`, 12 health, +2 AI Parts): slow, low tracked machines with a saw boom, still working their clearing order inside a small patch. Close and on their level, the saw spins up for 0.85 s (`!`, racing beacon, arm lifts), then the arm swings forward (one heart). **Block** toward it with K, jump the swing, or stay out of reach; after the swing it recovers for 1.3 s, the time to punch or shoot it.
  - *Emergency sentries* (2, `scripts/emergency_sentry.gd`, 7 health, +1 AI Part): checkpoint barriers with a lightbar and lidar, still enforcing the evacuation boundary; one on the floor by the third speaker, one on the last ridge. On their level and within about 230 px they flash and show `!` for 0.9 s, then fire one slow pulse at chest height (one heart). **Jump** it or **block** toward the sentry. Within 50 px they cannot aim, so you can get in close and punch them; the pistol works from range. The rock between them is out of both sentries' sight.
- **Manual suppression stations** (3, `valve` entries in `level3.json` `things`, `scripts/valve_station.gd`): the network wrote these off, but the hardware still works. Each is a red control cabinet with a pressure gauge and a handwheel on a pipe manifold (orange marker). Press E (**Use — Manual suppression panel**) to open its control panel, which shows what the network claims next to the real local pressure, then run three steps **in order** (press 1, 2, 3, or pick each and press Enter). A wrong step only says *Manual sequence incomplete* and starts the sequence over; nothing can hurt you while the panel is open, because the forest is frozen like the crafting station. Restored, the lamp goes green, the display reads MANUAL, the wheel turns, the gauge climbs and the water reaches the station's own area:
  - *Valve 1, Intake Bypass* (on the Zone 4 suppression main): the Zone 4 sprinklers spray, and the brush fire on that line goes out.
  - *Valve 2, Reserve Tank Feed* (in front of Fire Reserve 2): jets from the tank put out the fire under the log by the path.
  - *Valve 3, Highland Main* (near Ben, before the gate): the scalding LINE PRESS 9% riser becomes a working sprinkler, and long jets knock down the two big burning trees near the gate.
  Other fire strips, risers, branches and machines are unaffected. The objective box and pause menu show **Suppression restored n / 3**; all three are required to open the gate. A restored station stays restored for the rest of the run; Restart Level or a Level 3 death resets all three. Once any station is restored, Ben adds one line when you talk to him.
- **Survivors** (5, `survivors` in `level3.json`, optional): people caught by the failed response, each in their own outfit instead of the phone-civilian look (ranger hat and radio, forestry hard hat and hi-vis vest, firefighter helmet and turnout coat, foil emergency blanket and bandage, technician's coveralls, headset and tablet), all soot-marked. In walking order: Ranger Hollis by the station door, Tomas the forestry contractor on the lookout tower's lower deck, Mara of the suppression crew by the reserve tank, Inez the evacuee on the rock between the checkpoint sentries, and Ben the network technician under the last footbridge. Walk up and press E (**Talk**) for a line or two each; talking never gives signals. They stand still, shots pass through them, no punch, hazard or machine targets them, and none stands in a hazard or a machine's reach. When a survivor and a clue are both in reach, E uses whichever is nearer and the key cap shows which. The pause menu shows **Survivors found n / 5**; it is not required.
- **Status signs** (4 lit panels: SENSOR ONLINE, RESERVOIR 11%, AUTOMATED RESPONSE ACTIVE, MANUAL OVERRIDE UNAVAILABLE): walking up to one shows a short line once. They give no signals and wait rather than cut off a broadcast that is showing.
- **Emergency speakers** (3): the first time you walk past one, its recorded all-clear notice plays in the bottom panel. The notices do not match what you can see.
- **Burning brush** (5 short strips, `scripts/fire_zone.gd`): constant low flames. Touching them costs one heart (unblockable), followed by the usual brief invulnerability, so they can never kill instantly. Jump over them; three have a log above as a safe crossing. Fire does not spread yet.
- **Falling burning branches** (3 damaged trees, `scripts/falling_branch.gd`): a cracked limb hangs smoldering from the tree. When you come within about 150 px of where it will land, the tree shakes, embers and bark rain down, the landing spot glows with a `!` above it and a crack sounds; 1.4 s later the branch drops. Being underneath costs one heart. It then lies on the floor burning for 3 s (low enough to jump; standing in it costs a heart at a time), cools, and stays as harmless debris. Each branch falls once per run.
- **Broken suppression risers** (4, `scripts/suppression_pipe.gd`): the forest's red fire-suppression network, still switched on but with almost no pressure. At rest a riser only dribbles. Three of them build pressure on a loop: the riser shakes, its gauge needle climbs, it hisses and a `!` appears (1.2 s), then a short scalding burst of steam (0.7 s) costs one heart (unblockable). Beside or above the burst is safe. They reuse the Level 2 pipe-vent cycle with their own timing and look. The fourth only leaks; walking up to it shows its valve tag (FLOW REROUTED) once. Each riser's sensor box keeps blinking green.
- Hazards are placed away from the start and the gate and never overlap, so there is always a way through. They pause with the game, and Restart Level rebuilds them all (branches back on their trees, riser cycles from the start). Levels 1 and 2 have none of them.
- **Firebreak gate** (far side). Until it is open, the prompt lists what is still needed, and E lists only the missing requirements (*Need more evidence: n / 7 signals.* and/or *Suppression network incomplete: n / 3 restored.*). Once open, **E · Continue — Follow Pipeline 7** plays the ending, **THE SOURCE UPSTREAM**: a short account of how the fire could have been caught and why it wasn't, and Pipeline 7 and the control-network fibre climbing to the same highland campus. Then **LEVEL 3 COMPLETE** shows signals gathered (of 12, 7 required), suppression restored, threats disabled and survivors found (both optional), time and hits taken. Nothing is saved; stars and scrap are untouched. On the results screen Enter continues and R replays Level 3.
- Then the **LEVEL 4 · THE AI FACILITY** card ("Every pipe you followed and every order you overrode leads uphill."). Enter starts Level 4 with everything you carry, Esc returns to the main menu, and R replays Level 3 from its arrival loadout.

Level 3 layout and text live in `assets/level3.json` (platforms, props, burning trees, speakers, fire zones, falling branches, suppression pipes, signs, endpoint); the scenery and its animated fire, smoke and embers are drawn in code by `scripts/forest.gd`, with platforms matching the JSON. Nothing in Level 3 changes saved stars or scrap.

### Level 4 · The AI Facility (the final level)

Pipeline 7 ends at the Highland Campus, the place running everything you have seen. Level 4 is the end of the story, in five places: the **Highland Ridge** outside the fence, the **Cooling-Water Intake** tunnel, the empty **Boardroom**, the **Quiet Room** where Dad is, and the **Core**.

- Carried from Level 3: everything (pistol, ammo, AI Parts, upgrades, weapons, gear, EMP charges and Scout). Signals, clues, alarms and the boss start fresh.
- **Stealth on the ridge.** Hold **S** on the ground to crouch: you move at under half speed, and behind a low wall or crate (crouched) nothing can see you. Above your head an eye and the **stealth meter** (top bar, next to Surge) show how close the facility is to noticing you:
  - *Searchlights* (3) sweep the road. Standing in a beam fills the meter in under a second.
  - *Patrol bots* (3 on the ridge, 1 in the intake) walk a beat and look only ahead, 170 px standing or 100 px crouched; a `?` over a bot means it is filling your meter. Walking into a bot's face is an instant alarm.
  - *Tripwires*: a **high beam** (crouch or roll under it), a **low beam** (jump it) and two **scanner curtains** that flicker on and off (wait for the gap).
  - When the meter fills, or you cross a beam, the **ALARM** sounds: OMNI speaks, you lose one heart and every patrol bot within 700 px stops patrolling and fights like a normal security bot. The first three alarms also call in **reinforcements** from behind you: two crawlers and a riot bot, then two crawlers and a lancer, then a riot bot, a crawler and a crusher. The alarm dies down after 6 seconds; a noisy run is still a run, just a much harder one.
  - **Silent takedown**: press J right behind an unaware patrol bot, facing it. It folds up without a sound (+1 AI Part).
  - Reach the intake without a single alarm for the **GHOST** bonus (+3 AI Parts).
- **Clues** (9: three on the ridge, two in the intake, three in the boardroom, one in the quiet room). You need **6 signals** to open the door to the core.
- **Soft-Sole Boots** (feet gear) lie in the intake: crouch-walk at 80% speed, and lights and bots take twice as long to notice you. The intake also has a workbench.
- **The Boardroom and the Quiet Room** play short story pages when you first enter. In the quiet room, Dad sits in OMNI's headset. Talk to him (four pages): he wrote OMNI's first instruction, hid the **Signal Key** before it caught him, and sees that you carry Gus's **iron handwheel** from Level 2. The **Core chamber** door opens only once you have talked to Dad and have 6 signals; until then it lists what is missing.
- **OMNI's offer.** Entering the core, OMNI offers you the headset. **Accept** plays **Ending B: Effortless** (a quiet, comfortable, dry ending), then hands the choice back. **Refuse** starts the fight.
- **The Custodian** (boss, three phases; its health bar replaces the stealth meter). It stands in the cooling pool and walls off the far end of the walkway. Hits only land while it is **open**; otherwise they ring off its armor.
  - *Phase 1, Water* (18 HP): steam waves roll along the floor. **Jump** the low ones, **crouch or roll** under the high jets, or **block** toward the machine. Strike when the **vents open**.
  - *Phase 2, Fire* (12 HP): it launches two **fire drones**. Shoot them, or jump and hit them; they fly low. Step out of their red rings. Once both are down, the bays are empty: strike.
  - *Phase 3, Core* (15 HP): the chest plate opens now and then, and red rings warn of **scalding geysers** where you stand: get out of the ring. Meanwhile Dad is loading the **Signal Key** at the engineering console (bar under the boss health). When it goes in, the Custodian is cut off from OMNI, slows down and stays open: finish it.
  - Punches, the pistol or SMG, slams, EMPs and Surge all work on it.
- **The master valve.** The Custodian crashes into the pool and the clock reads 11:58. Gus's handwheel goes on the valve. Wade to the far wall, press **E**, and turn it **41 times** (E, Space, Enter or J). From turn 30, Dad's hands are on the wheel too and it keeps turning on its own. Then the ending (11:59), the **LEVEL 4 COMPLETE** results (signals of 9, alarms, takedowns, GHOST, the Custodian, valve turns, time, hits, best combo, and whether you saw Ending B), the epilogue, and the **THE END** card. Enter returns to the main menu; R replays Level 4.
- **Checkpoints.** Level 4 saves a checkpoint when you first reach the **intake** and the **core**. If you fall, R or Enter retries from the last checkpoint with what you had there and full health; at the core you go straight back into the fight. The pause menu offers *Retry from the Intake/Core* too. **Restart Level** always starts again at the bottom of the ridge.

Level 4 layout and story text live in `assets/level4.json`. The scenery is drawn in code by `scripts/campus.gd`, stealth (lights, beams, cover, the eye) by `scripts/stealth.gd`, the boss by `scripts/custodian.gd`, and the valve screen by `scripts/valve_wheel.gd`.

## Complete Empty City

- Explore the house, market, AI data center, and wellness center. Amber markers indicate doors. Green markers indicate clues. Read all three newspaper headlines by interacting repeatedly.
- Gather **14 signals** and shut down **four hostile AI security bots** (5 health each) on the street. Squad machines guard the street too: two scrap-crawler packs, a riot bot and a lancer. They're optional. The data center has one additional security bot; disabling it is optional for the exit.
- Return to the **eastern gate** and press E. Both exploration and street combat are required.
- Phone-carrying civilians remain peaceful and cannot be damaged by punches or bullets. Press E beside one to hear a short line; each of the eight residents shows a different consequence of the city's dependence on AI. Talking pauses the game like a clue but never awards a signal.
- After the gate opens, a short story beat plays before the results panel, pointing the way toward Level 2, the Dried Ocean (not yet playable).
- Security bots show a yellow **!** and their eye turns red before striking. Face the threat and hold K to block. Each successful block costs 25 guard; release K to recover. Traffic and drones cannot be blocked.
- Your initial weapon is your fists. After gathering **6 signals**, enter the AI data center and inspect the marked pistol locker toward the right side. It contains a pistol and 6 rounds, and equips it automatically. Only one weapon is active at a time: with the pistol equipped L shoots and J does nothing; press Q to switch to fists, where J punches and L does nothing. Switching is free and never uses ammo. The HUD shows `FISTS` or `PISTOL · <ammo>`.
- Ammo boxes appear in the data center, on the eastern street and on the scaffold. After acquiring the pistol, disabled security bots (and every squad machine but the crawlers) drop 3 rounds. Pickups persist across room visits and cannot be collected repeatedly.
- Disabled machines also leave **AI Parts** (security bot 1, drone 1, hunter robotaxi 2), shown in the top bar. Spend them at Dad's workbench in the house, or carry them into Level 2's workshop. Restarting Level 1 or returning to the menu resets them.
- Medkits in the house and wellness center restore up to 3 health. They are only collected if you need health.
- Jump over robotaxis. Leave scanning drone beams before their meter fills. A full meter triggers a drone **ALARM**: you lose one health but stay where you are, and that drone's meter cannot refill while the alarm flashes. Interiors shelter you from street hazards.
- One red-striped **hunter robotaxi** patrols between the AI data center and the wellness center. When you come within range it shows a red **!**, accelerates toward you, brakes and reverses if you get behind it, and rams for one health (with a short cooldown). Jump over it, or shoot it: five pistol hits disable it (punches do nothing). The smoking wreck stays where it stopped for the rest of the run; restarting restores it. The three looping robotaxis are unchanged.
- Drones can be shot down with the pistol (punches cannot reach them). When no security bot is in the line of fire, L automatically angles up at the nearest drone ahead of you within range. Three hits destroy a drone and switch off its beam; destroyed drones stay down for the rest of the run.
- The game pauses while you read a story panel.

## Sound and feedback

All sound effects are synthesized in code at startup by `scripts/sfx.gd`; the project contains no audio files. Sounds cover punches, hits, blocks, damage, pistol shots, security bot wind-ups, drone alarms and destruction, hunter lock-on and disable, pickups, clues and doors. Taking damage flashes the screen red; robotaxi and hunter rams also shake the camera briefly. Security bots flash white with sparks when hit, the pistol has a larger muzzle flash and impact sparks, and pickups show floating text.

To use recorded sounds later, add short mono files under `res://assets/audio/` named after the sound ids in `sfx.gd` (for example `punch.wav`) and load them in place of the synthesized entries.

## Stars and saving

One star for completion, one for finishing within 10 minutes of active play, and one for taking at most 3 hits. Each improvement to the best star rating grants 25 scrap. Repeating the same rating does not duplicate rewards.

The best completed arena result, scrap total, style choices, achievements, Scout's scrap count and your leaderboard name are saved to `user://dry_city_progress.json`; leaderboard scores go to `user://dry_city_scores.json`. Mid-run inventory, clues, health and disabled security bots persist between rooms, but reset when you retry or close the game. Scrap is a reward record; there is no shop yet.

Stars and scrap come from Level 1 only; Levels 2, 3 and 4 show results but save nothing. The AI data center building is an interior in Empty City, not the Level 4 facility. All machines, the Custodian included, use scripted behavior (security bots are internally still the `guard` role in code).

## Achievements

Thirteen achievements, listed on **Achievements** in the main menu. Each one unlocks something you can use, kept for every new game: gear goes straight into your kit, and colors join the jacket, scarf and Scout's bandana lists on the Gear & Style screen (Tab). Mid-level unlocks pop up at the top right; ones earned by finishing a level are listed on its results.

| Achievement | How | Unlocks |
| --- | --- | --- |
| Out of the Dust | Finish Level 1 | Sunset orange jacket |
| Deep Water | Finish Level 2 | Ocean blue scarf |
| Firebreak | Finish Level 3 | Ember orange bandana (Scout) |
| Open the Valve | Finish the whole game | Valve gold jacket |
| **Bare Knuckles** | Finish Levels 1 to 4 in one run with **fists only**: not one pistol or SMG round (EMPs, Surge and Scout are fine) | **Champion's Headband** (head gear: power attacks charge twice as fast, combo finishers hit 1 harder) |
| Untouchable | Finish any level without taking a hit | **Riot Plate** (body gear: blocking costs 10 guard, parries give double Surge) |
| Good Dog | Finish the whole game with Scout | Royal purple bandana (Scout) |
| Ghost of the Ridge | Finish Level 4 without an alarm | Shadow black jacket |
| Combo Artist | Land a 20-hit combo | Neon pink scarf |
| Iron Wall | Parry 15 attacks in one run | Steel grey jacket |
| Full Auto | Fit the SMG Conversion | Brass scarf |
| Against the Clock | Finish the whole game in under 60 minutes of play | Racing lime jacket |
| Fetch! | Scout fetches 25 scrap (across all your games) | Sky blue bandana (Scout) |

A "run" starts with Start Game (or Restart Level on Level 1). Restarting Level 2, 3 or 4 keeps the run going; only the attempt that finishes a level counts for its shots, so a shot fired in an attempt you restarted doesn't cost you Bare Knuckles.

## Leaderboards

Every finished level posts a score, and finishing Level 4 after playing from Level 1 also posts a **Full Run** score (the four level scores added up). **Leaderboards** on the main menu (or **B** on a results screen) shows the top 10 for each of the five boards.

**Score** = 5,000 for the clear + 5 per second under par (Level 1: 10 min, Level 2: 10 min, Level 3: 12 min, Level 4: 15 min) + 150 per signal + 40 per hit of your best combo + 1,500 if you never fired a shot in the level − 200 per hit taken. Level 4 also adds 1,000 with no alarms and takes 300 per alarm. Never below 500.

The first time you finish a level, the game asks for a name (up to 12 letters or numbers); change it any time with **Change name** on the Leaderboards screen.

Scores are always kept on the player's own device (`user://dry_city_scores.json`; in a browser, the browser's storage). To share **one online board between everyone who plays your upload**, create a free Supabase project and paste its URL and key into `scripts/leaderboard.gd`: [`PUBLISHING.md`](PUBLISHING.md) has the steps and the SQL. Without that, everything still works, locally.

## Publishing the game

[`PUBLISHING.md`](PUBLISHING.md) walks through putting the game online so anyone can play it in a browser (itch.io, step by step, plus GitHub Pages), making downloadable Windows, Mac and Linux versions, and switching on the online leaderboard.

## What comes from the team demo

The building exteriors, four interiors, environmental props, visual palette, newspaper headlines and story text come from the supplied HTML. Native player and civilian drawings follow the team's simple character style; visible arms, combat poses and AI security bot enemies were added.

The Canvas environment drawings have been exported into PNG textures using the team's own drawing functions, not replaced by generated imagery. Static scenery is baked into those textures; characters, clues, pickups, cars and drones are native interactive objects. The original animated atmospheric effects and sky parallax are not reproduced in this first port.

## Files for the team

- `story/Point_of_No_Return_Story_Script.docx` (and `.md`): the revised story script for the English project, with all five chapters and notes on where each part goes in the game files. The whole game follows it: see *The story in the game* above for where each scene plays.
- `scripts/game.gd`: movement coordination, combat, rooms, clues, UI, inventory, rewards and save logic.
- `scripts/actor.gd`: character drawings, combat poses and animation state.
- `scripts/prop.gd`: interactive markers, supplies, vehicles and drones.
- `assets/world.json`: extracted team story, room layouts and object positions. Some texts were reworded after export to match the story script (the Omnigrid ad, the robotaxi headline, the clinic waiting room, the tin on the market's top shelf, the front window and front room, which now name Theo, and the clinic terminal, now OMNI's check-in kiosk); re-running the exporter would restore the original wording.
- `assets/story.json`: civilian lines (the Mayor, Priya and Marcus among them), the Level 1 intro pages and the Level 1 ending pages. Kept separate so re-running the exporter never overwrites it.
- `assets/*.png`: environment textures from the team demo.
- `reference/team_demo.html`: unmodified supplied reference, retained for editing/re-export.
- `reference/export_art.cjs`: reproducible Node exporter. Install `@napi-rs/canvas`, then run `node reference/export_art.cjs`. Restart/reimport Godot after regenerating.
- `assets/level2.json`: Level 2 seabed layout, title card, intro, objective, clues, signal target, enemies, survivors, hazards, container doors and interiors, endpoint requirements, ending beat, results text and the Level 3 teaser card.
- `assets/level3.json`: Level 3 title card, intro, objective lines, signal target, forest layout (platforms, props, burning trees, speakers, fire zones, falling branches, suppression pipes, status signs, enemies), clues and the temporary endpoint text.
- `scripts/forest.gd`: code-drawn Level 3 forest with animated fire, smoke and embers. `scripts/fire_zone.gd`: Level 3 burning-brush strip. `scripts/falling_branch.gd`: Level 3 falling burning branch. `scripts/suppression_pipe.gd`: Level 3 broken suppression riser (extends the Level 2 vent in `hazard.gd`). `scripts/fire_drone.gd`, `scripts/forestry_machine.gd`, `scripts/emergency_sentry.gd`: Level 3 machines. `scripts/valve_station.gd`: Level 3 manual suppression station.
- `scripts/seabed.gd`: code-drawn Level 2 scenery (cracked seabed, hulls, containers, docks, clue props).
- `scripts/hazard.gd`: Level 2 pipe-vent and cracked-floor timers and drawing.
- `scripts/maintenance_bot.gd`: the Level 2 maintenance bot's behavior, burst hit area and drawing; `game.gd` runs it and handles health, damage, loot and sound.
- `scripts/sentry_bot.gd`: the Level 2 industrial sentry's size, health and drawing (it uses the security bots' fighting code in `game.gd`).
- `scripts/container_room.gd`: code-drawn interiors for the three Level 2 cargo containers.
- `tests/level2_smoke.gd`: Level 2 checks (Level 1 AI Part drops and carry-over, teaser start, fresh state, endpoint, clues and signal count, both hazards, enemies and their health, maintenance bot burst, block and jump-clear, drones and objective count, survivors, the three containers and state kept across visits, crafting costs, limits and damage, upgraded HUD and Q switching, far-side requirements, ending, results, Level 3 card keys, restart). Run like the main smoke test.
- `tests/level3_smoke.gd`: Level 3 foundation checks (Level 2 completion to the Level 3 card, Enter starts Level 3, title card, intro, forest loads, carried pistol/ammo/AI Parts/upgrades, reset health/fists/signals, no Level 2 enemies or hazards, temporary objective, walking/jumping/weapons/blocking, every platform holds the player, burning brush, broadcasts, endpoint, restart, death, return to menu) plus the hazards (placement rules, fire damage and invulnerability, branch warning, strike, burning and a real-input dodge, suppression riser warning/burst/safe spots, leak-only riser and sign, reset on restart, none in Levels 1 and 2) and the clues (12 clues with distinct props, target 7, story order, every clue reachable from a safe spot, +1 per new read, no double count, n / 7 on HUD/objective/pause, Level 3-only keys, not completable, status signs, restart clears progress, Level 1 and 2 signals untouched) and the machines (counts, placement, drone warning/dump/dodge/pistol-only, forestry machine warning/swing/block/fist and pistol damage, sentry warning/pulse jump/hit/block/close-range punch, AI Parts, upgrades, threats line, restart restores them, none in Levels 1 and 2) and the survivors (five, unique, one or two sentences, story order, no signals, can't be hurt, clear of hazards and machine reach, nearer-wins E priority beside clues, pause count, restart restores them, Level 1 and 2 civilians unchanged) and the suppression stations (three, inactive at start, safe placement, panel and frozen world, wrong order and skipped steps, in-order restore, counted once, fire strips put out, riser restored, trees knocked down, unrelated hazards kept, persistence, Ben's follow-up, n / 3 on objective and pause, restart and death reset, none in Levels 1 and 2) and finishing the level (neither, signals only and suppression only stay locked, 7 + 3 opens it, optional threats/survivors/clues, locked gate lists only what is missing, ready prompt, ending, results with required and optional stats, Level 4 card, R from results and from the card replays Level 3 with its arrival loadout, Enter on the card starts Level 4 and Esc returns to the menu, Restart Level resets everything). It waits on more physics frames than the others, so run it with `--quit-after 6000`.
- `assets/level4.json`: Level 4 title card, intro, objective, the five places (layout, searchlights, cover, tripwires, patrols, cameras, speakers, signs, clues, doors), every story page (boardroom, quiet room, Dad, the offer, Ending B, the fight, the ending and epilogue), the boss and valve text and the results.
- `scripts/campus.gd`: code-drawn Level 4 scenery for all five places (with the boardroom tablets, the comfort feed, the core's clock, waterfall, family screens and console). `scripts/stealth.gd`: searchlights, cameras, tripwires, cover and the eye over the player. `scripts/custodian.gd`: the Level 4 boss (three phases, waves, geysers, the Signal Key) and its drawing. `scripts/valve_wheel.gd`: the 41-turn master valve screen.
- `tests/level4_smoke.gd`: Level 4 from the card to the end (crouching with real input, searchlights, patrol sight, cover, tripwires and alarms, takedowns, GHOST, checkpoints and retries, Soft-Sole Boots, every story page, Dad, the locked door, the offer and Ending B, all three boss phases, the valve with Dad's auto-turn, results, epilogue, finale, replay and menu). Run it with `--quit-after 6000`.
- `scripts/dog.gd`: Scout's movement and drawing; `game.gd` decides what Scout does (the Scout section near the end).
- `scripts/squad_bot.gd`: the four squad machines (riot bot, scrap crawler, lancer, crusher): movement, attack timing, hit tests, bolts and drawing. `game.gd` places them (`SQUADS`, `SQUAD_HP`), runs them in `_update_forest_enemies`, and handles shields, armor, damage, loot and sound.
- `scripts/upgrade_show.gd`: the full-screen forge and reveal animation for upgrades, new weapons, gear and Scout.
- `scripts/combat_hud.gd`: Surge meter, EMP count, Scout status, hit counter, call-outs and the goggles arrow.
- `scripts/achievements.gd`: the list of achievements, what each asks and what it unlocks. `game.gd` checks them (the Achievements section near the end) and draws the Achievements screen and pop-up.
- `scripts/leaderboard.gd`: local top 10 boards and the optional online board (Supabase). Paste `ONLINE_URL` and `ONLINE_KEY` here to switch it on.
- `assets/fonts/DejaVuSans-Symbols.ttf`: a tiny DejaVu Sans subset (arrows, stars, check marks) so menus show those symbols in a browser too; license in `assets/fonts/DejaVu-LICENSE.txt`.
- `export_presets.cfg`: the Web export preset (no threads, so it runs on itch.io and GitHub Pages without special server headers).
- `tests/meta_smoke.gd`: achievements, scores, the name prompt, both new screens and the leaderboards, including the online board against `tests/mock_supabase.py` (a small local stand-in for Supabase). `tests/test_support.gd` keeps your real save and scores untouched while tests run.
- `scripts/fx.gd`: short combat effects (shockwave rings, stun stars, dust, swing trails, the thrown EMP).
- `scripts/icons.gd`: code-drawn icons for weapons, gear and pickups, shared by the reveal, the HUD and pickups.
- `scripts/fountain.gd`: the dry drinking fountain where Scout waits on the Level 1 street.
- `tests/gameplay_smoke.gd`: checks for the combat moves, weapons and tiers, workbenches, gear and the Gear & Style screen, Scout (never attacks, the last-stand hold, scrap fetching, digging), the four squad machines, scrap drops, carry-over and the Level 3 side quest.
- `tests/smoke.gd`: integration checks covering story collection, civilian safety, combat, room transitions, pistol/ammo, drone combat and alarm, hunter robotaxi, gate conditions, saves and restart.

Run the checks with: `godot --headless --path . --script tests/smoke.gd --quit-after 1200` (use `--quit-after 3000` for `level2_smoke.gd` and `meta_smoke.gd`, and `6000` for `level3_smoke.gd`, `level4_smoke.gd` and `gameplay_smoke.gd`). The tests put your progress file and leaderboard back when they finish; if a run stops early, the next run restores them first. `meta_smoke.gd` needs `python3` for its online-board part and skips that part, with a note, without it.

Link to Youtube Video: https://youtu.be/rE3hWI-hwQA
