# AI Point of No Return: Gameplay Guide

This guide covers the combat moves, weapons, workbenches, gear, the machines you fight, Scout the dog, and the side content added on top of the original game. Part 1 is for players and testers. Part 2 is for whoever keeps building the game, by hand or with Claude in VS Code.

Everything is still drawn in code and every sound is still synthesized, so there are no new image or audio files to manage.

---

## Part 1: How to play

### Combat moves

| Move | Keys | What it does |
| --- | --- | --- |
| **Combo chain** | J, J, J | Jab, cross, then an uppercut **finisher**. Each press must land within 0.6 s of the last. The finisher staggers Level 1 and 2 machines (a short stun and a knockback). A miss restarts the chain. |
| **Power attack** | Hold J for about half a second, release | Double damage, a longer reach, a 1-second stun and a big knockback, even on the heavy Level 3 machines. You move at half speed while charging. |
| **Ground slam** | S (or down) + J in mid-air | Dive straight down: a shockwave where you land hits (2 damage, or 3 if your weapon hits for 3 or more) and briefly stuns every machine on the ground close by. |
| **Dodge roll** | Shift | A quick roll that passes through attacks. Roll in the first instant of a hit for a **PERFECT DODGE** (+25 Surge). Fire, steam, scanner beams and other hazards in the ground can't be rolled through. |
| **Block** | Hold K | Same as before: blocks attacks from the front and costs guard. |
| **Parry** | Tap K just before a hit | Costs no guard, stuns the attacker for 1.4 s and adds 30 Surge. Parrying a riot bot breaks its guard; parrying a lancer's bolt sends it back. |
| **Signal Surge** | F when the meter is full | Every hit you land fills the SURGE bar (top left). Full, press F to release a shockwave around you: 3 damage to every machine nearby and a 2.5-second freeze. |
| **EMP charge** | G | Lobbed toward the nearest machine ahead of you. The blast damages (2) and freezes (2.5 s) everything close, flying drones included. You can carry 3. |
| **Crouch** (Level 4) | Hold S (or down) on the ground | Sneak at under half speed. Crouched behind a low wall or crate, nothing can see you. Also slips under high tripwire beams and the Custodian's high steam jets. |
| **Silent takedown** (Level 4) | J right behind an unaware patrol bot | It folds up without a sound and drops an AI Part. Works with any weapon in hand. |

**Hit counter.** Landing hits in quick succession builds a counter on the left of the screen: 3 hits = NICE, 6 = GREAT, 10 = UNSTOPPABLE, 15 = SIGNAL STORM. It ends if 2.2 seconds pass without a hit, or when you get hit. Your best combo appears on the results screen and in the pause menu.

**Damage numbers** pop up over every machine you hit: white for 1, gold for 2, orange and red for heavier hits.

**Stunned machines** show circling stars and do nothing until the stun wears off. That is your opening.

### Weapons

Press **Q** to switch between the weapons you own, or **1-2** to pick one.

| # | Weapon | Where you get it | Base damage | Notes |
| --- | --- | --- | --- | --- |
| 1 | Fists | Start | 1 | Fastest; full combo chain, power attack and slam. |
| 2 | Pistol | Level 1, AI data center locker (after 6 signals) | 2 | Needs ammo. Auto-aims up at drones. |
| 2 | **SMG** (the pistol, converted) | SMG Conversion at the Level 3 ranger field workbench (6 AI Parts) | Pistol damage − 1 per round (min 1) | **Hold L** for full auto, about 9 rounds a second. Every round uses ammo; pistol upgrades and Piercing Rounds still apply; ammo boxes give half as much again. |

The SMG isn't a separate find: it is your pistol after the conversion, on the same key. The top bar reads `SMG · ammo` and Kai holds a longer gun with a drum magazine and a folding stock. (The pipe wrench and the old rivet gun are gone.)

### Workbenches and upgrade tiers

There are now four workbenches. Press **E** at one to open it; the game pauses while you build.

- **Dad's workbench**: Level 1, in your house.
- **Gus's harbor workshop**: Level 2, in the maintenance workshop container. Talk to Gus on his fishing boat first: he knew Dad, and he gives you the iron handwheel you'll need at the very end.
- **Ranger field workbench**: Level 3, near the start of the burning forest. From here on (this bench and the Level 4 intake bench) you can fit the **SMG Conversion**; its prompt says **NEW: SMG Conversion** until you do.
- **Intake workbench**: Level 4, in the cooling-water intake, your last chance to spend AI Parts before the core.

AI Parts come from every machine you disable, from the **scrap piles** wrecked machines leave behind (+1 each, picked up by you or by Scout), from Scout's buried caches, and from Ranger Hollis's side quest. Everything you build stays for the rest of the game.

| Upgrade | Cost | Effect |
| --- | --- | --- |
| Reinforced Fists (Mk II) | 3 | Punch damage 1 → 2 |
| Shock Knuckles (Mk III, needs Mk II) | 5 | Punch damage 2 → 3, and every punch freezes a machine for a moment |
| Pistol Power Module (Mk II) | 3 | Shot damage 2 → 3 |
| Piercing Rounds (Mk III, needs Mk II) | 5 | Shot damage 3 → 4, and shots pass through the first machine |
| SMG Conversion (Level 3 on, needs the pistol) | 6 | Pistol becomes a full-auto SMG (hold L); see Weapons above. Earlier benches list it as "unlocks in Level 3" |
| EMP Charge | 2 each | Carry up to 3 |
| Shock Vest (body gear) | 4 | When a machine hits you, the vest zaps everything close: 1 damage and a stun |

Upgraded weapons show `+` (Mk II) or `++` (Mk III) in the top bar.

**Upgrade animation.** Crafting a weapon tier plays a full-screen **forge** scene: three hammer strikes on an anvil with sparks, then the upgraded weapon is revealed with light rays, tier stars and the new numbers. Picking up a new weapon or gear (and Scout joining) plays a shorter **reveal**. Press Enter once to skip to the reveal and again to close it. You walk away glowing.

### Gear and style (Tab)

Press **Tab** (or **I**) any time in play to open **Gear & Style**: a large live preview of your character (and Scout) next to the list. Use up and down to pick a row, then left and right (or Enter) to change it.

| Gear | Slot | Where | Effect |
| --- | --- | --- | --- |
| Old Cap | Head | Start | None |
| **Signal Goggles** | Head | Level 1, AI data center | An arrow at the screen edge points to the nearest unread clue |
| **Hard Hat** | Head | Level 2, maintenance workshop container | +1 max health |
| **Ranger Hat** | Head | Level 3, Ranger Hollis's side quest | Burning brush and burning branches can't hurt you |
| Hoodie | Body | Start | None |
| **Fisherman's Jacket** | Body | Level 2, records container | Blocking costs 15 guard instead of 25, and guard refills faster |
| **Shock Vest** | Body | Crafted at any bench | Zaps nearby machines when you get hit |
| Sneakers | Feet | Start | None |
| **Dash Sneakers** | Feet | Level 1, market (on a shelf) | Longer, faster rolls that recover sooner, and a quicker run |
| **Spring Boots** | Feet | Level 2, up on a platform on the seabed | Jump again in mid-air for a double jump |
| **Soft-Sole Boots** | Feet | Level 4, the cooling-water intake | Crouch-walk at 80% speed instead of 45%, and searchlights and patrol bots take twice as long to notice you |

| **Champion's Headband** | Head | Achievement: Bare Knuckles | Power attacks charge twice as fast, and combo finishers hit 1 harder |
| **Riot Plate** | Body | Achievement: Untouchable | Blocking costs 10 guard, and every parry fills twice as much Signal Surge |

**Style** choices are cosmetic and saved between sessions: 6 jacket colors (Dust khaki, Reservoir teal, Rust, Night navy, Olive, Signal red), 4 scarf options and 4 bandana colors for Scout, plus 11 more colors unlocked by achievements (locked ones are skipped when you cycle, and the row's description says how many are left).

### Achievements and leaderboards

**Achievements** (main menu) lists all 13, what each asks and what it unlocks; the full table is in the README. Every one unlocks gear or a color that's yours in every new game. They are saved in the progress file the moment you earn them, with a pop-up at the top right (or, for ones earned by finishing a level, a line on its results).

**Bare Knuckles** is the fists-only challenge: finish Levels 1 to 4 in one run without firing a single pistol or SMG round. EMPs, Surge and Scout are allowed. Only the attempt that finishes each level counts, so if you fire and then restart that level, you're still in it.

**Leaderboards** (main menu, or **B** on a results screen) have five boards: one per level and the Full Run. Each finished level posts a score; the results show it, its breakdown (clear, time, signals, combo, fists only, hits) and its rank. The first finished level asks for your name. Scores stay on this device unless you switch on the online board (see `PUBLISHING.md`).

### The machines

Every machine is tougher than in the first version, and there are more of them. Health at a glance:

| Machine | Where | Health | AI Parts |
| --- | --- | --- | --- |
| Security bot / Level 4 patrol bot | Level 1 street and data center; Level 4 | 5 | 1 |
| Scanning drone (pistol only) | Levels 1 and 2 | 3 | 1 |
| Hunter robotaxi (pistol only) | Level 1 | 9 | 2 |
| Industrial sentry | Level 2 | 8 | 1 |
| Maintenance bot | Level 2 | 9 | 2 |
| Fire response drone (pistol only) | Level 3 | 4 | 1 |
| Forestry machine | Level 3 | 12 | 2 |
| Emergency sentry | Level 3 | 7 | 1 |
| The Custodian | Level 4 | 18 / 12 / 15 (three phases) | — |

**Squad machines** are fighters that guard the way in every level. Each asks for a different part of your moveset. They're optional, but they stand between you and most of the level. Health is 70% in Level 1, full in Level 2 and 120% in Levels 3 and 4.

| Squad machine | Health (Level 2) | How it fights | How to beat it |
| --- | --- | --- | --- |
| **Riot bot** | 10 | Walks up behind a striped shield and bashes (blockable). Slow to turn round. | Hits from the front ring off ("BLOCKED"). Get behind it, or **break its guard** with a power attack, a combo finisher, a slam, an EMP, Signal Surge or a parry: the shield swings aside for about 2 seconds. +1 AI Part. |
| **Scrap crawler** | 3 | Fast, in packs of 2 or 3. Crouches (`!`), then leaps at you (blockable). | Block, roll through the leap, or swat it as it lands. Crawlers are scrap already: no parts, no scrap pile. |
| **Lancer** | 6 | Keeps 180–320 px away and fires slow energy bolts at chest height. | Block or jump a bolt, or **tap K as it arrives to parry it back**: a returned bolt hits any machine it meets for 4 and breaks guards. Close in and it backs off. +1 AI Part. |
| **Crusher** | 18 | Huge and armored: every hit does half. Raises its arms (`!!`) and **slams** the ground: 2 hearts, and you **can't block it**. | Jump it or roll through it. After the slam it's stuck for about 2 seconds with its core open: full damage. +2 AI Parts. |

Level 1 has two crawler packs, a riot bot and a lancer. Level 2 has ten (with the first crusher), and Level 3 eight. In Level 4 none are placed: instead, each of the first three **alarms** calls in a squad of three from behind you.

Every ground machine you wreck (except crawlers) drops ammo if you carry the pistol, plus a **scrap pile** (+1 AI Part) for you or Scout to collect.

### Scout, your companion

On the Level 1 street, a thirsty stray dog waits beside a **dry public drinking fountain** (SERVICE PAUSED · PRIORITY ALLOCATION IN EFFECT). Press **E** beside the dog and choose:

- **"Share your water. Come on, Scout!"** Scout joins you for the rest of the game.
- **"Not now."** Nothing is lost: Scout keeps waiting, and if you leave Level 1 without the dog, Scout turns up near the start of Levels 2, 3 and 4 to give you another chance.

With Scout at your side:

- **Follows you** everywhere, indoors too, and jumps up to platforms.
- **Collects scrap.** Scout runs to scrap piles from wrecked machines (and dug-up scrap) near you and brings them back: +1 AI Part each. Scout only ever picks up scrap. Ammo, medkits, weapons and gear you collect yourself.
- **Digs up buried caches** that only a dog can smell: three per level, mostly AI Parts, plus Scout's own dog gear in Levels 1 and 2. Walk around and Scout will start digging when one is close.
- **Never fights**, with one exception. **The last stand:** when you're down to **2 hearts** with a machine on the ground close by, Scout drops everything, rushes it and **holds it in place for 3 seconds** ("SCOUT HOLDS IT!"). The machine can't move or attack, and a riot bot's shield is pulled aside. Scout's bite does **no damage**: hit it, or use the time to get clear and heal. Afterwards Scout needs **16 seconds** before it can rescue you again. Scout leaves alone any patrol bot that hasn't noticed you, so the dog never gives you away.
- **C: "Scout, fetch!"** Sends Scout after the nearest scrap, even scrap much further away than Scout would notice alone.
- **E: pet.** Scout wags and leans in. It's just affection; it doesn't heal.
- Machines can't destroy Scout. A hit only knocks the dog back to recover for 4 seconds (2 with the Hi-Vis Dog Vest), and makes Scout let go of a hold.

**Dog gear**, both dug up by Scout: the **Spiked Collar** (Level 1 street: the rescue hold lasts 4.5 s) and the **Hi-Vis Dog Vest** (Level 2 seabed: Scout recovers twice as fast, and can rescue you again after about 10 s).

### Level 4: The AI Facility

The last level is about getting in unseen, then standing your ground.

**Sneaking.** The stealth meter sits next to Surge, and an eye floats over your head while anything is watching. It fills while you stand in a searchlight or in front of a patrol bot (faster the closer you are), and drains when you're out of sight. Patrol bots only see ahead of them, and not as far when you crouch. Crouched behind cover, you're invisible. The status reads IN THE OPEN, CROUCHING, HIDDEN, BEING SEEN or ALARM!

**Alarms** cost one heart and wake every patrol bot nearby, which then fight like normal security bots. Each of the first three alarms also calls in **reinforcements** from behind you (two crawlers and a riot bot; two crawlers and a lancer; a riot bot, a crawler and a crusher). The alarm fades after 6 seconds. Reach the intake with **no alarms** for the **GHOST** bonus (+3 AI Parts). Alarms and silent takedowns appear on the results screen.

**Tripwires.** Crouch or roll under the high beam, jump the low one, and cross the flickering scanner curtains while they're off.

**The Custodian.**

| Phase | Health | What it does | When to hit it |
| --- | --- | --- | --- |
| 1 · Water | 18 | Low and high steam waves along the walkway | When the vents open (STRIKE NOW!) |
| 2 · Fire | 12 | Launches two fire drones; steam keeps coming | Once both drones are down (bays empty) |
| 3 · Core | 15 | Geyser rings under your feet, steam waves | When the chest opens, and nonstop once Dad's Signal Key is in |

Jump low steam, crouch or roll under high jets, or block toward the machine. Hitting it while it's armored does nothing. Every weapon, slam, EMP and Surge works when it's open.

**Checkpoints.** Reaching the intake and the core saves a checkpoint. A fall sends you back to the last one with full health and what you had there. Restart Level starts the ridge again.

**Two endings.** OMNI offers you the headset before the fight. Accepting shows **Ending B: Effortless**, then gives you the choice again. Refusing leads to the fight, the 41-turn valve and the real ending.

### Side quest: Ranger Hollis (Level 3)

Talk to Ranger Hollis in the burning forest. The bots took Hollis's own station, and Hollis asks you to stop three of the machines and clear Station 4. Talk to Hollis again after you do for 2 AI Parts, 6 pistol rounds (if you carry the pistol) and the **Ranger Hat**.

### What carries between levels

Everything you earn carries forward: weapons, upgrade tiers, gear, style, EMP charges, AI Parts, ammo and Scout, all the way to Level 4. **Restart Level** puts you back to exactly what you carried into that level, and the finds in that level come back. In Level 4, a fall retries from the last checkpoint instead. **Return to Main Menu** and a new game start from nothing (your style choices are kept).

### Why it makes the game longer

There is a whole fourth level (a stealth section, three story rooms, a three-phase boss, the valve and two endings), and much more to do along the way: 25 squad machines on top of each level's own enemies (plus up to 9 more in Level 4 if you set off alarms), every machine tougher than before, four benches with two tiers per weapon (about 30 AI Parts to build everything, plus EMPs), seven pieces of gear to find (plus the Shock Vest to craft and two pieces of dog gear), twelve buried caches, a side quest, a GHOST run to pull off, a best-combo score to beat, and Scout to recruit.

---

## Part 2: For developers

### Where everything lives

| File | What it holds |
| --- | --- |
| `scripts/game.gd` | All the game rules. The new parts are in clearly headed sections near the end: *Weapons, gear and Scout* (state variables near the top), *Gear & style screen*, *Combat moves*, *Scout*. The data tables are at the top: `CRAFT`, `GEAR`, `FINDS`, `DIGS`, `DOG_SPOTS`, the color lists and the timing constants. |
| `scripts/actor.gd` | Character drawing. `_draw_player` draws hats, jackets, boots, scarf and colors; `_draw_player_arm` draws the attack poses (jab, cross, upper, power, slam, throw) and every held weapon, including tier details. |
| `scripts/dog.gd` | Scout's movement (`step`) and drawing. It never decides anything; `game.gd`'s `_update_dog` sets its `mode` (follow, fetch, dig, sniff, rescue, hold, recover) and goal each frame. The rescue numbers are constants at the top of `game.gd`: `DOG_RESCUE_HEALTH`, `DOG_HOLD_TIME`, `DOG_RESCUE_COOLDOWN`, `DOG_FETCH_RANGE`. |
| `scripts/squad_bot.gd` | The four squad machines: `KINDS` (health, speed, sight, reach), movement and attack timing (`think`), hit tests (`hits`, `punchable`, `bolt_hit`), shields and armor (`shield_blocks`, `break_guard`, `exposed`) and drawing. `game.gd` places them from `SQUADS` (per level) with `SQUAD_HP` (health scale), runs them in `_update_forest_enemies` and handles damage in `_squad_damage` / `_damage_forest_enemy`. |
| `scripts/upgrade_show.gd` | The forge and reveal animation. `play(mode, icon, kicker, title, detail, stars, color)`. |
| `scripts/combat_hud.gd` | The Surge bar, EMP count, Scout status, hit counter, call-outs and goggles arrow. |
| `scripts/achievements.gd` | The achievement list (`LIST`: id, name, how, reward) and the goals (`COMBO_GOAL`, `PARRY_GOAL`, `FETCH_GOAL`, `SPEED_GOAL`). `game.gd` checks them with `_unlock(id)`; rewards are `GEAR` items with `"unlock"` or color rows whose third entry is the id. |
| `scripts/leaderboard.gd` | Local top 10 per board (`submit`, `entries`), the optional online board (`fetch`, `ONLINE_URL`, `ONLINE_KEY`) and the name and number formatting. Scores come from `_level_score()` in `game.gd` (`PAR_TIME` and the `*_POINTS` constants at the top). |
| `scripts/fx.gd` | Short effects: `ring`, `stars`, `dust`, `slash`, `emp`. Create them with `game._fx(mode, position, life, radius, color)`. |
| `scripts/icons.gd` | One drawing per item id (`Icons.draw(canvas, id, position, scale)`), used by the reveal, the HUD and the pickups. |
| `scripts/prop.gd` | Pickups on the ground, including the new weapon, gear, EMP, parts and dog-gear pickups. |
| `scripts/sfx.gd` | Synthesized sounds. New ids: whoosh, heavy, power, parry, perfect, roll, slam, surge, emp_throw, emp, smg, clang, upgrade_reveal, reveal, star, bark, whine, dig, pet, jump2, rank. |
| `scripts/fountain.gd` | The dry fountain on the Level 1 street. |
| `assets/level3.json` | The ranger field workbench (`"kind": "workbench"`) and Hollis's `"quest"` text. |
| `assets/level4.json` | Everything about Level 4 that isn't code: the five places, searchlights (`left`, `right`, `period`, `phase`), cover, tripwires (`high`, `low`, `curtain`), patrols (`x`, `left`, `right`), clues, doors, and every story page. |
| `scripts/campus.gd` | Level 4 scenery for all five places, plus the core's live parts (clock, waterfall, screens, console). |
| `scripts/stealth.gd` | Level 4 searchlights, cameras, tripwires and cover, and the eye over the player. It answers `lit()`, `in_cover()` and `wire_hit()`; `game.gd`'s `_update_stealth` decides what they mean. |
| `scripts/custodian.gd` | The Level 4 boss. `think()` runs its pattern and returns events (`wave`, `open`, `launch`, `warn`, `geyser`, `key`, `crashed`...), and `take()` says whether a hit landed. Tune it with the constants at the top (`PHASE_HP`, `VENT_OPEN`, `KEY_TIME`...). |
| `scripts/valve_wheel.gd` | The full-screen 41-turn master valve. |

Dad's workbench is added to the house in `_ready()` rather than in `assets/world.json`, because `reference/export_art.cjs` regenerates that file.

### How-to recipes

**Add a crafting upgrade.** Add an entry to `CRAFT` in `game.gd`:

```gdscript
"pistol_mk4": {"name": "Rail Rounds", "weapon": "pistol", "tier": 4, "needs": "pistol_mk3", "cost": 7,
	"stat": "Shot damage", "from": 4, "to": 5, "desc": "What the upgrade does, in one sentence."},
```

It appears at every workbench automatically. Then apply its effect where the damage is worked out: `_fist_damage()` or `_pistol_bonus()` (check `upgrades.has("pistol_mk4")`). Add `"min_level": 2` to keep it off Dad's bench.

**Add gear.** Add it to `GEAR` with a `slot` of `head`, `body` or `feet`. Put the effect where it matters and test it with `_wearing("your_id")`; see `_max_health()` (Hard Hat), `_block_cost()` (Fisherman's Jacket) or the fire checks (Ranger Hat). Add a drawing for it in `icons.gd` (the pickup, reveal and HUD) and in `actor.gd`'s `_draw_player` (on the character). Then place it with a find (below), or give it with `_grant_gear("your_id", false)`.

**Place a find** (weapon, gear or EMP lying in a level). Add a line to `FINDS[level]`:

```gdscript
{"key": "my_find", "place": "market", "x": 400, "y": 383, "kind": "gear", "item": "goggles"},
```

`y` 383 is the floor; use a lower number to put it on a platform. `key` must be unique.

**Bury a cache for Scout.** Add a line to `DIGS[level]`. `kind` is `parts` (scrap, the only thing Scout fetches) or `dogear` (`item` `collar` or `hivis`):

```gdscript
{"key": "dig_l2_d", "place": "seabed", "x": 2900, "kind": "parts", "item": "parts", "amount": 3},
```

**Place a squad machine.** Add a line to `SQUADS[level]` in `game.gd`. `kind` is `riot`, `crawler`, `lancer` or `crusher`; it guards `x` ± `range` and chases you up to `leash` px beyond that:

```gdscript
{"place": "street", "kind": "lancer", "x": 1450, "range": 40, "leash": 160},
```

Keep them off clue reading spots and doors, and away from where the player starts. To make a kind tougher everywhere, change its `hp` in `KINDS` in `squad_bot.gd`; for one level, change `SQUAD_HP`.

**Add a weapon conversion like the SMG.** Follow `"smg"`:
1. Add a `CRAFT` entry with `"weapon"`, `"needs_weapon"` and (to hold it back) `"min_level"`; `_craft_rows()` decides when its row shows.
2. Change how the weapon fires in `_physics_process` (find `_fire_smg`), and its name in `_weapon_name()` and `_weapon_label()`.
3. Draw it in `actor.gd`'s `_draw_player_arm` (`_held_name()` picks what Kai holds) and in `icons.gd`.

**Add a brand-new weapon.** Add a `has_<weapon>` flag, put it in `WEAPON_ORDER`, `WEAPON_NAMES` and `_owned_weapons()`, carry it in `_carry_snapshot()` / `_apply_carry()`, fire it from `_physics_process`, draw it as above, and unlock it with a `CRAFT` entry or a find of `"kind": "weapon"`. Add its number key in `_unhandled_key_input`.

**Add an achievement.** Append it to `LIST` in `scripts/achievements.gd`, give it a reward (a `GEAR` item with `"unlock": "your_id"`, or a color row `["Name", "hex", "your_id"]` at the end of `COAT_COLORS`, `SCARF_COLORS` or `BANDANA_COLORS`), then call `_unlock("your_id")` where it is earned (`_finish_level()` has the end-of-level ones). `tests/meta_smoke.gd` checks every reward is wired.

**Add a searchlight, tripwire or patrol to Level 4.** Edit the place in `assets/level4.json`, for example on the ridge:

```json
{"x": 1500, "left": 1400, "right": 1620, "period": 5.0, "phase": 0.5}
```

in `searchlights`, `{"x": 3000, "kind": "high", "span": 60}` in `tripwires`, or `{"x": 1900, "left": 1820, "right": 2000}` in `patrols`. Keep a piece of cover (`{"x": ..., "width": 60, "kind": "crate"}`) near each light so there's always a way through.

**Tune the feel.** At the top of `game.gd`: `COMBO_WINDOW`, `CHARGE_TIME`, `PARRY_WINDOW` and `MAX_EMPS`. Enemy health: `GUARD_HP`, `DRONE_HP` and `HUNTER_HP` in `game.gd`, and `MAX_HEALTH` at the top of each machine's script (`PHASE_HP` for the Custodian). In the *Combat moves* section: the Surge radius and damage (`_surge_release`), the EMP blast (`_emp_blast`) and the SMG's fire rate (`SMG_RATE`). Hitstop length is the `hitstop=` values in `_punch` and `_power_attack`.

### Tests

Six headless test suites. Run them from the project folder; each prints `PASS: ...` at the end, or the line that failed. They never change your own save or leaderboard:

```bash
godot --headless --path . --script tests/smoke.gd --quit-after 1200
```

```bash
godot --headless --path . --script tests/level2_smoke.gd --quit-after 3000
```

```bash
godot --headless --path . --script tests/level3_smoke.gd --quit-after 6000
```

```bash
godot --headless --path . --script tests/gameplay_smoke.gd --quit-after 6000
```

```bash
godot --headless --path . --script tests/level4_smoke.gd --quit-after 6000
```

```bash
godot --headless --path . --script tests/meta_smoke.gd --quit-after 3000
```

`meta_smoke.gd` covers achievements (every reward wired, unlocks, saving, pop-ups, locked colors, the gear effects), level and Full Run scores, the fists-only rule, the name prompt, the results lines, both new screens and the leaderboards, including the online board against a local mock server (`tests/mock_supabase.py`, needs `python3`).

`gameplay_smoke.gd` covers the new systems: Scout (join, decline, follow, never attacking, the last-stand hold and its cooldown, dog gear, scrap fetching, the Fetch order, digging, petting), the four squad machines (crawler leap, riot shield and guard breaks, lancer bolts and parry returns, crusher armor and slam), scrap drops, the combo chain, power attack, parry, dodge, Surge, EMP, workbench tiers and the forge reveal, gear and the Gear & Style screen, carry-over into Levels 2 and 3, the SMG Conversion (locked before Level 3, the bench prompt, hold-to-fire, damage, the drum magazine, running dry), restarts, the Level 3 bench and Hollis's quest. `level4_smoke.gd` plays Level 4 from the card to THE END. Run all five after any change. An "ObjectDB instances leaked" warning at exit comes from sounds still playing when the test quits; it is harmless.

### Working on it with Claude in VS Code

Open the project folder in VS Code and start Claude there. Some prompts that fit how this project is built:

- "Read GAMEPLAY_GUIDE.md and the CRAFT table in game.gd, then add a Mk IV tier for the fists whose combo finisher kicks up a dust cloud that blinds drones for 2 seconds. Add a check to tests/gameplay_smoke.gd and run all six test suites."
- "Add a fifth squad machine to squad_bot.gd: a shield drone that hovers over another machine and blocks shots until you take it down. Place two in Level 3 with SQUADS and add a test."
- "Add a new head gear called Dust Mask that halves damage from Level 2 steam vents. Draw it in actor.gd and icons.gd, place it in the Level 2 records container with a FINDS entry, and add a test."
- "Give Scout a new trick that still isn't an attack: when I press C twice quickly, Scout barks and every machine within 200 px turns toward the dog for 2 seconds."
- "Add a chapter select to the main menu that starts any level I've already reached, with the loadout I had when I first got there."
- "Add a fourth searchlight and a second scanner curtain to the Level 4 ridge in level4.json, keep cover within reach of both, and run tests/level4_smoke.gd."

Ask Claude to run the test suites after each change, as above. The tests catch most breakage straight away.
