extends Node2D
## Native Godot adaptation of the supplied Dry City HTML demo plus combat.
const Actor = preload("res://scripts/actor.gd")
const Prop = preload("res://scripts/prop.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Seabed = preload("res://scripts/seabed.gd")
const Hazard = preload("res://scripts/hazard.gd")
const MaintenanceBot = preload("res://scripts/maintenance_bot.gd")
const SentryBot = preload("res://scripts/sentry_bot.gd")
const ContainerRoom = preload("res://scripts/container_room.gd")
const Forest = preload("res://scripts/forest.gd")
const FireZone = preload("res://scripts/fire_zone.gd")
const FallingBranch = preload("res://scripts/falling_branch.gd")
const SuppressionPipe = preload("res://scripts/suppression_pipe.gd")
const FireDrone = preload("res://scripts/fire_drone.gd")
const ForestryMachine = preload("res://scripts/forestry_machine.gd")
const EmergencySentry = preload("res://scripts/emergency_sentry.gd")
const SquadBot = preload("res://scripts/squad_bot.gd")
const ValveStation = preload("res://scripts/valve_station.gd")
const Dog = preload("res://scripts/dog.gd")
const Fx = preload("res://scripts/fx.gd")
const Fountain = preload("res://scripts/fountain.gd")
const UpgradeShow = preload("res://scripts/upgrade_show.gd")
const Campus = preload("res://scripts/campus.gd")
const Stealth = preload("res://scripts/stealth.gd")
const Custodian = preload("res://scripts/custodian.gd")
const ValveWheel = preload("res://scripts/valve_wheel.gd")
const CombatHud = preload("res://scripts/combat_hud.gd")
const Icons = preload("res://scripts/icons.gd")
const Achievements = preload("res://scripts/achievements.gd")
const Leaderboard = preload("res://scripts/leaderboard.gd")
## The game's name, on the main menu and as the window (or browser tab) title. "Dry City" is the city in the story.
const GAME_TITLE: String = "AI Point of No Return"
## The team, credited on the main menu and on the final card.
const TEAM: Array = ["Kishore Arulselvan", "Nitsa Saint Fort", "Lucas Rozenman", "Jadyn Reid"]
## Leaderboard score: par time per level (every second under par is worth TIME_POINTS) and the fixed parts.
const PAR_TIME: Array = [600.0, 600.0, 720.0, 900.0]
const TIME_POINTS: int = 5
const CLEAR_POINTS: int = 5000
const SIGNAL_POINTS: int = 150
const COMBO_POINTS: int = 40
const FISTS_POINTS: int = 1500
const HIT_COST: int = 200
const ALARM_COST: int = 300
const GHOST_POINTS: int = 1000
## AI Parts for each Level 3 machine; Level 1 and 2 drop values live in their own code paths.
const FOREST_PARTS: Dictionary = {"drone": 1, "forestry": 2, "sentry": 1, "bossdrone": 1, "riot": 1, "crawler": 0, "lancer": 1, "crusher": 2}
const NEED_SIGNALS: int = 14
## Base weapon damage. Level 1 always uses these; crafted upgrades (Level 2 only) add to them.
const FIST_DAMAGE: int = 1
const PISTOL_DAMAGE: int = 2
const UPGRADE_COST: int = 3
const UPGRADES: Dictionary = {
	"fists": {"name": "Reinforced Fists", "stat": "Punch damage", "from": FIST_DAMAGE, "to": FIST_DAMAGE+1},
	"pistol": {"name": "Pistol Power Module", "stat": "Shot damage", "from": PISTOL_DAMAGE, "to": PISTOL_DAMAGE+1},
}
## Every workbench recipe. A `weapon` with a `tier` is a weapon upgrade: tier 2 is Mk II, tier 3 is Mk III and
## needs Mk II first. The first two keep their original ids ("fists", "pistol") so saves and tests still match.
const CRAFT: Dictionary = {
	"fists": {"name": "Reinforced Fists", "weapon": "fists", "tier": 2, "cost": 3, "stat": "Punch damage", "from": 1, "to": 2, "desc": "Steel plates riveted into your gloves."},
	"pistol": {"name": "Pistol Power Module", "weapon": "pistol", "tier": 2, "cost": 3, "stat": "Shot damage", "from": 2, "to": 3, "desc": "A salvaged capacitor that puts more punch behind every round."},
	"fists_mk3": {"name": "Shock Knuckles", "weapon": "fists", "tier": 3, "needs": "fists", "cost": 5, "stat": "Punch damage", "from": 2, "to": 3, "desc": "Every punch jolts a machine and freezes it for a moment."},
	"pistol_mk3": {"name": "Piercing Rounds", "weapon": "pistol", "tier": 3, "needs": "pistol", "cost": 5, "stat": "Shot damage", "from": 3, "to": 4, "desc": "Rounds punch through the first machine and hit the one behind it."},
	"smg": {"name": "SMG Conversion", "weapon": "pistol", "needs_weapon": "pistol", "cost": 6, "stat": "Fire mode", "from": "Single shot", "to": "Full auto", "desc": "A ranger's auto-sear, a folding stock and a drum magazine. Hold L to spray; every ammo pickup gives half as much again.", "min_level": 3},
	"emp": {"name": "EMP Charge", "cost": 2, "stat": "Carry up to 3", "desc": "Throw with G. The blast damages machines and freezes them for 2.5 seconds."},
	"vest": {"name": "Shock Vest", "cost": 4, "stat": "Body gear", "desc": "When a machine hits you, the vest zaps everything close: 1 damage and a stun."},
}
const WEAPON_ORDER: Array = ["fists", "pistol"]
const WEAPON_NAMES: Dictionary = {"fists": "Fists", "pistol": "Pistol"}
## SMG Conversion: one round every SMG_RATE seconds while L is held; each round does one less damage than a pistol
## shot (never below 1), and ammo pickups give SMG_AMMO_BONUS times as much.
const SMG_RATE: float = 0.11
const SMG_AMMO_BONUS: float = 1.5
## Wearable gear: one head, body and feet item at a time, swapped on the Gear screen (Tab).
const GEAR: Dictionary = {
	"cap": {"slot": "head", "name": "Old Cap", "desc": "Your old cap. No special effect."},
	"goggles": {"slot": "head", "name": "Signal Goggles", "desc": "An arrow at the screen edge points to the nearest unread clue."},
	"hardhat": {"slot": "head", "name": "Hard Hat", "desc": "+1 max health while you wear it."},
	"ranger": {"slot": "head", "name": "Ranger Hat", "desc": "Burning brush and fallen burning branches can't hurt you."},
	"headband": {"slot": "head", "name": "Champion's Headband", "desc": "Power attacks charge twice as fast, and combo finishers hit 1 harder. (Achievement: Bare Knuckles)", "unlock": "fists"},
	"hoodie": {"slot": "body", "name": "Hoodie", "desc": "Comfortable. No special effect."},
	"fisher": {"slot": "body", "name": "Fisherman's Jacket", "desc": "Blocking costs 15 guard instead of 25, and guard refills faster."},
	"vest": {"slot": "body", "name": "Shock Vest", "desc": "When a machine hits you, it zaps everything close: 1 damage and a stun."},
	"riot": {"slot": "body", "name": "Riot Plate", "desc": "Blocking costs only 10 guard, and every parry fills twice as much Signal Surge. (Achievement: Untouchable)", "unlock": "untouchable"},
	"sneakers": {"slot": "feet", "name": "Sneakers", "desc": "No special effect."},
	"dash": {"slot": "feet", "name": "Dash Sneakers", "desc": "Faster, longer dodge rolls that recover sooner, and a quicker run."},
	"spring": {"slot": "feet", "name": "Spring Boots", "desc": "Press jump again in mid-air for a double jump."},
	"softsole": {"slot": "feet", "name": "Soft-Sole Boots", "desc": "Sneak at nearly full speed while crouching, and searchlights and patrol bots take twice as long to spot you."},
}
const SLOTS: Array = ["head", "body", "feet"]
const SLOT_NAMES: Dictionary = {"head": "Head", "body": "Body", "feet": "Feet"}
## Style colors: [name, hex]. A third entry is the achievement that unlocks it (see scripts/achievements.gd);
## locked colors are skipped on the Gear & Style screen. New colors go at the end so saved choices keep their index.
const COAT_COLORS: Array = [["Dust khaki", "9c8f74"], ["Reservoir teal", "3f7f7a"], ["Rust", "a5532e"], ["Night navy", "34465c"], ["Olive", "6b7244"], ["Signal red", "a83a3a"],
	["Sunset orange", "d9824a", "level1"], ["Valve gold", "c9a23a", "finish"], ["Shadow black", "24282d", "ghost"], ["Steel grey", "6d7378", "parry"], ["Racing lime", "8fbf3a", "speed"]]
const SCARF_COLORS: Array = [["None", ""], ["Red", "c0392b"], ["Mint", "7fd4c1"], ["Sun yellow", "e3b341"],
	["Ocean blue", "2f7fb8", "level2"], ["Neon pink", "e0559a", "combo"], ["Brass", "b08d3c", "smg"]]
const BANDANA_COLORS: Array = [["Red", "c0392b"], ["Blue", "3a6ea5"], ["Yellow", "e3b341"], ["Green", "4f8a4a"],
	["Ember orange", "e0703a", "level3"], ["Royal purple", "6a4c9c", "good_dog"], ["Sky blue", "6fb6e0", "fetch"]]
const DOG_GEAR: Dictionary = {"collar": "Spiked Collar", "hivis": "Hi-Vis Dog Vest"}
## Weapons, gear and EMPs lying in each level. Kept apart from `loot_state`, so Levels 2 and 3 still start with an
## empty loot_state. A find is taken once per run; Restart Level brings back the ones found in that level.
const FINDS: Dictionary = {
	1: [
		{"key": "goggles", "place": "facility", "x": 360, "y": 383, "kind": "gear", "item": "goggles"},
		{"key": "dash", "place": "market", "x": 592, "y": 312, "kind": "gear", "item": "dash"},
		{"key": "emp_l1", "place": "street", "x": 3270, "y": 304, "kind": "emp", "item": "emp", "amount": 1},
	],
	2: [
		{"key": "hardhat", "place": "container_workshop", "x": 650, "y": 383, "kind": "gear", "item": "hardhat"},
		{"key": "fisher", "place": "container_records", "x": 460, "y": 383, "kind": "gear", "item": "fisher"},
		{"key": "spring", "place": "seabed", "x": 2335, "y": 189, "kind": "gear", "item": "spring"},
	],
	3: [
		{"key": "med_l3", "place": "forest", "x": 1240, "y": 383, "kind": "cache_med", "item": "med", "amount": 3},
	],
	4: [
		{"key": "med_l4", "place": "ridge", "x": 3240, "y": 383, "kind": "cache_med", "item": "med", "amount": 3},
		{"key": "softsole", "place": "intake", "x": 520, "y": 383, "kind": "gear", "item": "softsole"},
	],
}
## Buried scrap caches (and Scout's own gear) only Scout can dig up.
const DIGS: Dictionary = {
	1: [
		{"key": "dig_l1_a", "place": "street", "x": 1060, "kind": "parts", "item": "parts", "amount": 3},
		{"key": "dig_l1_b", "place": "street", "x": 2230, "kind": "dogear", "item": "collar"},
		{"key": "dig_l1_c", "place": "street", "x": 3040, "kind": "parts", "item": "parts", "amount": 2},
	],
	2: [
		{"key": "dig_l2_a", "place": "seabed", "x": 560, "kind": "parts", "item": "parts", "amount": 3},
		{"key": "dig_l2_b", "place": "seabed", "x": 1700, "kind": "parts", "item": "parts", "amount": 2},
		{"key": "dig_l2_c", "place": "seabed", "x": 3600, "kind": "dogear", "item": "hivis"},
	],
	3: [
		{"key": "dig_l3_a", "place": "forest", "x": 1300, "kind": "parts", "item": "parts", "amount": 2},
		{"key": "dig_l3_b", "place": "forest", "x": 2500, "kind": "parts", "item": "parts", "amount": 4},
		{"key": "dig_l3_c", "place": "forest", "x": 3450, "kind": "parts", "item": "parts", "amount": 3},
	],
	4: [
		{"key": "dig_l4_a", "place": "ridge", "x": 1000, "kind": "parts", "item": "parts", "amount": 3},
		{"key": "dig_l4_b", "place": "ridge", "x": 2300, "kind": "parts", "item": "parts", "amount": 2},
		{"key": "dig_l4_c", "place": "ridge", "x": 3300, "kind": "parts", "item": "parts", "amount": 3},
	],
}
const EXTRA_KINDS: Array = ["weapon", "gear", "emp", "parts", "dogear", "cache_med"]
## Squad machines (scripts/squad_bot.gd): riot bots, scrap-crawler packs, lancers and crushers, placed along each
## level on top of its own machines. Optional, like Level 2's sentries, but they guard the way: each one
## chases within its `range` + `leash`, and is kept far enough from doors that stepping outside is safe.
## Health scales with the level (SQUAD_HP). Level 4 has none placed:
## its alarms call them in instead (`_call_reinforcements`).
const SQUADS: Dictionary = {
	1: [
		{"place": "street", "kind": "crawler", "x": 1000, "range": 30, "leash": 100},
		{"place": "street", "kind": "crawler", "x": 1040, "range": 30, "leash": 100},
		{"place": "street", "kind": "crawler", "x": 1080, "range": 30, "leash": 100},
		{"place": "street", "kind": "riot", "x": 2150, "range": 50, "leash": 130},
		{"place": "street", "kind": "lancer", "x": 2700, "range": 40, "leash": 120},
		{"place": "street", "kind": "crawler", "x": 3230, "range": 30, "leash": 100},
		{"place": "street", "kind": "crawler", "x": 3270, "range": 30, "leash": 100},
	],
	2: [
		{"place": "seabed", "kind": "crawler", "x": 1250, "range": 40, "leash": 150},
		{"place": "seabed", "kind": "crawler", "x": 1290, "range": 40, "leash": 150},
		{"place": "seabed", "kind": "crawler", "x": 1330, "range": 40, "leash": 150},
		{"place": "seabed", "kind": "riot", "x": 2240, "range": 50, "leash": 180},
		{"place": "seabed", "kind": "crawler", "x": 2470, "range": 30, "leash": 120},
		{"place": "seabed", "kind": "crawler", "x": 2510, "range": 30, "leash": 120},
		{"place": "seabed", "kind": "lancer", "x": 2660, "range": 40, "leash": 150},
		{"place": "seabed", "kind": "crusher", "x": 3200, "range": 40, "leash": 100},
		{"place": "seabed", "kind": "riot", "x": 3500, "range": 40, "leash": 150},
		{"place": "seabed", "kind": "lancer", "x": 3820, "range": 40, "leash": 150},
	],
	3: [
		{"place": "forest", "kind": "crawler", "x": 660, "range": 30, "leash": 120},
		{"place": "forest", "kind": "crawler", "x": 700, "range": 30, "leash": 120},
		{"place": "forest", "kind": "crawler", "x": 740, "range": 30, "leash": 120},
		{"place": "forest", "kind": "riot", "x": 1950, "range": 40, "leash": 100},
		{"place": "forest", "kind": "crawler", "x": 2240, "range": 20, "leash": 60},
		{"place": "forest", "kind": "crawler", "x": 2280, "range": 20, "leash": 60},
		{"place": "forest", "kind": "lancer", "x": 2600, "range": 30, "leash": 100},
		{"place": "forest", "kind": "crusher", "x": 2830, "range": 30, "leash": 90},
	],
	4: [],
}
const SQUAD_HP: Dictionary = {1: 0.7, 2: 1.0, 3: 1.2, 4: 1.2}
## Where Scout waits: by the dry drinking fountain in Level 1, and near the start of Levels 2 and 3 if left behind.
const DOG_SPOTS: Dictionary = {1: ["street", 455.0], 2: ["seabed", 175.0], 3: ["forest", 175.0], 4: ["ridge", 175.0]}
## Scout never fights, with one exception: when you are down to DOG_RESCUE_HEALTH, Scout grabs the nearest
## machine and holds it in place (no damage) for DOG_HOLD_TIME seconds (+1.5 with the Spiked Collar).
const DOG_RESCUE_HEALTH: int = 2
const DOG_HOLD_TIME: float = 3.0
const DOG_RESCUE_COOLDOWN: float = 16.0
## How far from you Scout goes for scrap on its own, and on a C "Fetch!" order.
const DOG_FETCH_RANGE: float = 420.0
const DOG_ORDER_RANGE: float = 900.0
## Combat timing.
const COMBO_WINDOW: float = 0.6
const CHARGE_TIME: float = 0.45
const PARRY_WINDOW: float = 0.18
const MAX_EMPS: int = 3
const SAVE_PATH: String = "user://dry_city_progress.json"
## Security bots and Level 4 patrol bots.
const GUARD_HP: int = 5
const DRONE_HP: int = 3
const DRONE_AIM_RANGE: float = 360.0
const DRONE_ALARM_TIME: float = 1.5
const HUNTER_HP: int = 9
const HUNTER_HOME: float = 2250.0
const HUNTER_RANGE: float = 340.0
const HUNTER_TOP_SPEED: float = 230.0
const HUNTER_CRUISE: float = 40.0
const HUNTER_ACCEL: float = 300.0
const HUNTER_HIT_COOLDOWN: float = 1.0
var data: Dictionary
var story: Dictionary
## Level 2 layout and text; its places are looked up instead of world.json's while `level` is 2.
var level2: Dictionary
var level: int = 1
## Pistol unlock and ammo carried out of Level 1, kept so Restart Level replays Level 2 with the same loadout.
var level2_carry: Dictionary = {}
## Level 3 layout and text (assets/level3.json); its places are looked up while `level` is 3.
var level3: Dictionary
## Pistol unlock, ammo, AI Parts and crafted upgrades carried out of Level 2. Restart Level reuses it.
var level3_carry: Dictionary = {}
## Level 4 (assets/level4.json): stealth on the ridge, the boardroom, Dad, OMNI's offer, the Custodian and the valve.
var level4: Dictionary
## The loadout carried out of Level 3; Restart Level replays Level 4 from it.
var level4_carry: Dictionary = {}
## The last Level 4 checkpoint reached (the intake, then the core): a fall restarts from there.
var l4_checkpoint: Dictionary = {}
var campus_scene = null
var stealth_scene = null
## Holding S on the ground in Level 4, and whether that crouch is behind cover right now.
var crouching: bool = false
var in_hiding: bool = false
## 0-1: how close the facility is to noticing you. Full sets off the alarm.
var suspicion: float = 0.0
var alarm_timer: float = 0.0
var alarms_raised: int = 0
var takedowns: int = 0
var ghost_awarded: bool = false
var dad_talked: bool = false
## Story beats already played this run (a place's arrival pages, checkpoints).
var story_seen: Dictionary = {}
var offer_done: bool = false
var effortless_seen: bool = false
var boss = null
var boss_wall: StaticBody2D = null
var boss_done: bool = false
var valve_turns: int = 0
var valve_auto: float = 0.0
var valve_ui: Control
## A run of story pages (state "story"): Enter moves on, and `story_then` runs after the last one.
var story_pages: Array = []
var story_index: int = 0
var story_then: Callable = Callable()
## Paged intros and endings: the modal keeps its state ("intro" or "ending") while Enter moves through
## the pages, and the last page carries the real footer. Empty when the modal shows a single page.
var modal_pages: Array = []
var modal_page: int = 0
var modal_mode: String = ""
var modal_last_footer: String = ""
## Gus Abara hands Kai the harbor's iron handwheel in Level 2 (kept for the master valve in Level 4).
var gus_gave_wheel: bool = false
## Level 3 burning-brush strips. Rebuilt from level3.json whenever the forest is built.
var fire_zones: Array = []
## Level 3 burning branches and broken suppression risers. Like `fire_zones`, they exist only while the forest
## is built and are rebuilt from level3.json each time, so Restart Level restores every branch and pipe cycle.
## Kept apart from Level 2's `seabed_hazards` and `hazard_memory`.
var forest_branches: Array = []
var forest_pipes: Array = []
## Level 3 machines still alive (fire drones, forestry machines, emergency sentries), and how many the forest
## started with. Built from level3.json with the forest and rebuilt on every Level 3 start or restart.
## Kept apart from `guards`, `drones`, `guard_state` and `drone_state`, which Levels 1 and 2 use.
var forest_enemies: Array = []
var forest_threats: int = 0
## Squad machines by key ("sq_<level>_<n>"): place, x, kind and health left. Like `guard_state`, it survives
## walking in and out of buildings and containers, and every restart builds it fresh.
var squad_state: Dictionary = {}
## Scrap piles dropped this run (each gets its own key in `extras`).
var scrap_count: int = 0
## True while a guard breaker lands (power attack, finisher, slam, EMP, Surge, vest): knocks a riot bot's shield aside.
var breaking_hit: bool = false
## Level 4: how many alarm reinforcement squads have arrived this run.
var reinforcements: int = 0
## Level 3 emergency speakers already heard this run (by x), so each broadcast plays once.
var broadcasts_heard: Dictionary = {}
## Level 3 environmental signs already read this run (by x), so each shows once.
var signs_seen: Dictionary = {}
## Level 3 survivors talked to this run (by spawn index), for the optional pause-menu count.
var survivors_met: Dictionary = {}
## Level 3 manual suppression stations restored this run, by marker tag ("forest:13"). Cleared with the rest of
## the run state, so Restart Level and a Level 3 death both bring every station back to inactive.
var suppression_restored: Dictionary = {}
## The station nodes in the forest (rebuilt with it), the forest scenery node, and the open control panel:
## which station, how many steps of its manual sequence are done, and the panel's last message.
var valve_stations: Array = []
var forest_scene = null
var valve_open: String = ""
var valve_progress: int = 0
var valve_message: String = ""
## Set the first time both Level 3 requirements are met this run, so the "forest line is open" beat plays once.
var level3_open_announced: bool = false
var results_title: String = ""
var results_text: String = ""
var results_footer: String = ""
var place_id: String = "street"
var world: Node2D
var player: CharacterBody2D
var camera: Camera2D
var guards: Array = []
var civilians: Array = []
var traffic: Array = []
var drones: Array = []
var markers: Array = []
var supplies: Array = []
## Level 2 pipe vents and cracked floors. Rebuilt from level2.json whenever the place is built, so a restart resets them.
var seabed_hazards: Array = []
var guard_state: Dictionary = {}
var drone_state: Dictionary = {}
var hunter = null
var hunter_state: Dictionary = {}
var loot_state: Dictionary = {}
var read_ids: Dictionary = {}
var headlines_read: Dictionary = {}
var health: int = 6
var signals: int = 0
var has_gun: bool = false
## Active weapon: "fists" or "pistol" (an SMG once the "smg" upgrade is installed). `has_gun` only means the
## pistol is unlocked.
var weapon: String = "fists"
var ammo: int = 0
## AI Parts salvaged from disabled machines. Reset when Level 1 starts; carried into Level 2 like ammo.
var parts: int = 0
## Crafted upgrades by CRAFT id ("fists", "pistol_mk3", "smg"...). Added at any workbench: Dad's (Level 1),
## the harbor workshop (Level 2) and the ranger field bench (Level 3).
var upgrades: Dictionary = {}
var craft_message: String = ""
## Seabed hazard timers saved while the player is inside a container, so a visit does not reset them.
var hazard_memory: Array = []
var stamina: float = 100.0
var facing: float = 1.0
var invulnerable: float = 0.0
var attack_cd: float = 0.0
var shot_cd: float = 0.0
var coyote: float = 0.0
var buffer: float = 0.0
var elapsed: float = 0.0
var damage_taken: int = 0
var blocking: bool = false
var state: String = "intro"
var nearest: Dictionary = {}
var note: String = ""
var note_timer: float = 0.0
var hud: Label
var objective: Label
var hint: Label
var bottom: PanelContainer
var bottom_text: Label
var modal: PanelContainer
var modal_title: Label
var modal_body: Label
var modal_hint: Label
var best_stars: int = 0
var saved_scrap: int = 0
var next_headline: int = 0
var progress_written: bool = false
var sfx: Node
var screen_flash: ColorRect
var flash_tween: Tween
var shake: float = 0.0
var dim: ColorRect
var menu_panel: PanelContainer
var menu_title: Label
var menu_body: Label
var menu_buttons: VBoxContainer
var menu_hint: Label
var card: VBoxContainer
var card_kicker: Label
var card_title: Label
var card_sub: Label
var card_hint: Label
var card_token: int = 0
var controls_return: String = "menu"
const HINT_TEXT_L4: String = "A/D move   S (hold) crouch   Space jump   J attack · from behind: silent takedown   L shoot   Shift roll   K block\nQ or 1-2 weapons   F surge   G EMP   C Scout   Tab gear   E inspect / talk / doors   Esc pause"
const HINT_TEXT: String = "A/D move   Space jump   J attack (hold: power · S+J midair: slam)   L shoot   Shift roll   K block / tap: parry\nQ or 1-2 weapons   F surge   G EMP   C Scout   Tab gear   E inspect / talk / doors   Esc pause"
# ---------- Weapons, gear, Scout and combat moves ----------
## Owned weapons besides fists; the pistol keeps using `has_gun`.
var emps: int = 0
var gear_owned: Dictionary = {}
var gear_on: Dictionary = {}
## Cosmetic choices, kept between runs in the progress file: indexes into the color lists.
var style: Dictionary = {"coat": 0, "scarf": 0, "bandana": 0}
## Saved with stars, scrap and style: achievements earned, lifetime counters and the leaderboard name
## ("" until the first finished level asks for one).
var achievements: Dictionary = {}
var lifetime: Dictionary = {"fetches": 0}
var player_name: String = ""
## This run, since a new game began at Level 1 (the main menu or Restart Level on Level 1 begin a new one):
## parries, falls and each finished level's score, time and shots fired.
var run_stats: Dictionary = {}
## Shots fired since this level (re)started, achievements unlocked during it, and scores for its results screen.
var level_shots: int = 0
var level_unlocks: Array = []
var pending_scores: Array = []
var leaderboard
## Achievements and Leaderboards screens: a wide panel; where Back goes ("menu" or "won") and the board shown.
var wide_panel: PanelContainer
var wide_column: VBoxContainer
var board_area: VBoxContainer
var board_return: String = "menu"
var board_shown: String = "level1"
var online_failed: Dictionary = {}
## Name entry for the leaderboards, and what runs after it.
var name_edit: LineEdit
var name_then: Callable = Callable()
## Achievement pop-ups at the top right, one at a time.
var toast: PanelContainer
var toast_name: Label
var toast_reward: Label
var toast_queue: Array = []
var toast_timer: float = 0.0
var dog_joined: bool = false
var dog_gear: Dictionary = {}
var dog = null
## This level's finds and dug-up caches: key -> {place, x, y, kind, item, amount, taken}.
var extras: Dictionary = {}
var digs_done: Dictionary = {}
## Ranger Hollis's Level 3 side quest: "", "active" or "done".
var hollis_quest: String = ""
var pet_cd: float = 0.0
var dog_cmd_cd: float = 0.0
## Scout's rescue: the machine being held (or rushed at), and how long the hold has left (0 while rushing).
var hold_target = null
var dog_hold: float = 0.0
var dog_rescue_cd: float = 0.0
## A C "Fetch!" order: the scrap pile Scout is sent after, even beyond its usual range.
var fetch_order = null
var dog_stuck: float = 0.0
var surge: float = 0.0
var combo_step: int = 0
var combo_window: float = 0.0
var combo_count: int = 0
var combo_timer: float = 0.0
var combo_pop: float = 0.0
var best_combo: int = 0
var last_rank: int = 0
var charge_time: float = -1.0
var parry_window: float = 0.0
var dodge_time: float = 0.0
var dodge_cd: float = 0.0
var dodge_age: float = 0.0
var dodge_dir: float = 1.0
var perfect_used: bool = false
var slamming: bool = false
var air_jumps: int = 0
## Freeze-frames on a solid hit. Gameplay pauses; the engine's time scale is never touched.
var hitstop: float = 0.0
var gadget_cd: float = 0.0
var projectiles: Array = []
var callout: String = ""
var callout_timer: float = 0.0
var callout_color: Color = Color.WHITE
var tips_shown: Dictionary = {}
var combat_hud: Control
var showcase: Control
var pending_show: Array = []
var bench_built: bool = false
## Which menu row had focus when a showcase hid the menu (-1: the menu was not hidden).
var menu_return_focus: int = -1
## The menu row that has (or is about to get) focus.
var menu_focus: int = 0
var loadout_preview = null
var ui_layer: CanvasLayer
var objective_panel: PanelContainer
var objective_text: Label
var objective_timer: float = 0.0
var objective_key: String = ""
const CONTROLS_TEXT: String = "A / D  or  ← / →   ·   Walk and face a direction\nSpace  /  W  /  ↑   ·   Jump (release early for a short jump; again in mid-air with Spring Boots)\nJ   ·   Punch. Press 3 times for a combo finisher\nHold J, release   ·   Power attack        S / ↓ + J in mid-air   ·   Ground slam\nL   ·   Fire the pistol (hold L once it is an SMG, from Level 3)\nShift   ·   Dodge roll. Roll through a hit at the last moment for a PERFECT DODGE\nHold S / ↓ (Level 4)   ·   Crouch: sneak, hide behind cover, slip under high beams. J from behind a patrol bot: silent takedown\nHold K   ·   Block from the front. Tap K just before a hit to PARRY\nF   ·   Signal Surge when the meter is full        G   ·   Throw an EMP charge\nQ  or  1 2   ·   Switch weapon        Tab  /  I   ·   Gear and style\nC   ·   Scout, fetch! (sends Scout after the nearest scrap)\nE   ·   Inspect clues, talk, use doors and benches, pet Scout\nEsc   ·   Pause menu"

func _ready() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world.json"))
	# Kept apart from world.json, which reference/export_art.cjs regenerates.
	story = JSON.parse_string(FileAccess.get_file_as_string("res://assets/story.json"))
	level2 = JSON.parse_string(FileAccess.get_file_as_string("res://assets/level2.json"))
	level3 = JSON.parse_string(FileAccess.get_file_as_string("res://assets/level3.json"))
	level4 = JSON.parse_string(FileAccess.get_file_as_string("res://assets/level4.json"))
	RenderingServer.set_default_clear_color(Color("1b1a1c"))
	_add_symbol_font()
	get_window().title=GAME_TITLE
	_bind("left",[KEY_A,KEY_LEFT])
	_bind("right",[KEY_D,KEY_RIGHT])
	_bind("jump",[KEY_SPACE,KEY_W,KEY_UP])
	_bind("punch",[KEY_J])
	_bind("block",[KEY_K])
	_bind("shoot",[KEY_L])
	_bind("down",[KEY_S,KEY_DOWN])
	_bind("dodge",[KEY_SHIFT])
	_bind("surge",[KEY_F])
	_bind("gadget",[KEY_G])
	_bind("dog",[KEY_C])
	# Dad's workbench in the Level 1 house. Added at load so world.json (regenerated by reference/export_art.cjs)
	# stays untouched; it goes last, so every other thing keeps its index and saved tag.
	data.places.home.things.append({"kind": "workbench", "x": 640, "y": 352, "title": "Dad's workbench"})
	_load_progress()
	sfx=Sfx.new()
	add_child(sfx)
	_build_ui()
	leaderboard=Leaderboard.new()
	add_child(leaderboard)
	leaderboard.online_loaded.connect(_on_online_loaded)
	# The street is built behind the menu as a frozen backdrop; nothing runs until state is "playing".
	_reset_run()
	_show_main_menu()

func _show_intro() -> void:
	if level==4:
		_show_modal(str(level4.intro.title),str(level4.intro.text),str(level4.intro.footer),"intro")
		return
	if level==3:
		_show_modal(str(level3.intro.title),str(level3.intro.text),str(level3.intro.footer),"intro")
		return
	if level==2:
		_show_modal(str(level2.intro.title),str(level2.intro.text),str(level2.intro.footer),"intro")
		return
	# Level 1 opens on Kai's home and the Mayor (story.json), then the how-to-play page.
	_show_paged(_pages_of(story.intro),str(story.intro.footer),"intro")

func _bind(action: String, keys: Array) -> void:
	var key_name: String = "city_"+action
	if not InputMap.has_action(key_name):
		InputMap.add_action(key_name)
	for key in keys:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key
		if not InputMap.action_has_event(key_name,event):
			InputMap.action_add_event(key_name,event)

func _add_symbol_font() -> void:
	# A browser has no system fonts to borrow from, so the arrows, stars, check marks and triangles the menus use
	# come from a small DejaVu Sans subset (assets/fonts), added as a fallback to the default font.
	var symbols = load("res://assets/fonts/DejaVuSans-Symbols.ttf")
	var base: Font = ThemeDB.fallback_font
	if symbols is Font and base!=null and not base.fallbacks.has(symbols):
		var list: Array[Font] = base.fallbacks.duplicate()
		list.append(symbols)
		base.fallbacks=list

func _place() -> Dictionary:
	if level==4: return level4.places[place_id]
	if level==3: return level3.places[place_id]
	return level2.places[place_id] if level==2 else data.places[place_id]

func _clear_run_state() -> void:
	# Shared by both levels: full health, fists, and no clue, enemy or loot state.
	health=6; signals=0; weapon="fists"; stamina=100.0
	elapsed=0; damage_taken=0; facing=1; invulnerable=0
	attack_cd=0; shot_cd=0; note_timer=0; blocking=false
	progress_written=false; next_headline=0
	objective_timer=8.0; objective_key=""
	read_ids.clear(); headlines_read.clear(); guard_state.clear(); loot_state.clear()
	drone_state.clear(); hunter_state={}
	hazard_memory.clear(); upgrades.clear(); craft_message=""
	broadcasts_heard.clear(); signs_seen.clear(); survivors_met.clear()
	suppression_restored.clear(); valve_open=""; valve_progress=0; valve_message=""
	level3_open_announced=false
	# Combat state, this level's finds and caches, and the side quest all start fresh every run.
	surge=0.0; combo_step=0; combo_window=0.0; combo_count=0; combo_timer=0.0; best_combo=0; last_rank=0
	charge_time=-1.0; parry_window=0.0; dodge_time=0.0; dodge_cd=0.0; slamming=false; air_jumps=0
	hitstop=0.0; gadget_cd=0.0; callout_timer=0.0
	pet_cd=0.0; dog_cmd_cd=0.0; hold_target=null; dog_hold=0.0; dog_rescue_cd=0.0; fetch_order=null; dog_stuck=0.0
	projectiles.clear(); pending_show.clear(); bench_built=false
	level_shots=0; level_unlocks.clear(); pending_scores.clear()
	extras.clear(); digs_done.clear(); hollis_quest=""
	squad_state.clear(); scrap_count=0; breaking_hit=false; reinforcements=0
	for i in range(SQUADS.get(level,[]).size()):
		var entry: Dictionary = SQUADS[level][i].duplicate()
		entry["hp"]=maxi(1,int(round(float(SquadBot.KINDS[str(entry.kind)].hp)*float(SQUAD_HP[level]))))
		squad_state["sq_%d_%d" % [level,i]]=entry
	# Level 4: stealth, the story beats, Dad, the offer, the boss and the valve. (The checkpoint is kept apart.)
	crouching=false; in_hiding=false; suspicion=0.0; alarm_timer=0.0; alarms_raised=0; takedowns=0
	ghost_awarded=false; dad_talked=false; story_seen.clear(); offer_done=false; effortless_seen=false
	boss_done=false; valve_turns=0; valve_auto=0.0
	story_pages=[]; story_index=0; story_then=Callable()
	modal_pages=[]; modal_page=0; gus_gave_wheel=false
	for find in FINDS.get(level,[]):
		extras[str(find.key)]=find.duplicate()
		extras[str(find.key)]["taken"]=false

func _reset_run() -> void:
	level=1; level2_carry={}; level3_carry={}; level4_carry={}; l4_checkpoint={}
	run_stats={"parries":0,"deaths":0,"levels":{}}
	_clear_run_state()
	has_gun=false; ammo=0; parts=0
	_apply_carry({})
	for entry in [["street",810],["street",1610],["street",2470],["street",3320],["facility",560]]:
		var id: String = "%s_%d" % [entry[0],entry[1]]
		guard_state[id]={"place":entry[0],"x":entry[1],"hp":GUARD_HP}
	drone_state.clear()
	for i in range(data.drones.size()):
		drone_state["drone_%d" % i]={"hp":DRONE_HP}
	hunter_state={"hp":HUNTER_HP,"x":HUNTER_HOME}
	loot_state["gun"]={"place":"facility","x":745,"y":383,"kind":"gun","amount":6,"taken":false}
	loot_state["ammo_facility"]={"place":"facility","x":665,"y":383,"kind":"ammo","amount":6,"taken":false}
	loot_state["ammo_east"]={"place":"street","x":3070,"y":383,"kind":"ammo","amount":6,"taken":false}
	loot_state["ammo_high"]={"place":"street","x":2650,"y":246,"kind":"ammo","amount":4,"taken":false}
	loot_state["med_home"]={"place":"home","x":910,"y":383,"kind":"med","amount":3,"taken":false}
	loot_state["med_clinic"]={"place":"clinic","x":765,"y":383,"kind":"med","amount":3,"taken":false}
	_change_place("street",90)

func _reset_level2() -> void:
	# Only the pistol unlock and remaining ammo cross over; signals, clues and Level 1 enemies do not.
	level=2
	_clear_run_state()
	has_gun=bool(level2_carry.get("has_gun",false))
	ammo=int(level2_carry.get("ammo",0)) if has_gun else 0
	# AI Parts come back to the amount carried out of Level 1; upgrades crafted in a previous attempt are gone.
	parts=int(level2_carry.get("parts",0))
	# Weapons, gear, upgrades from Dad's bench, EMP charges and Scout come along too.
	_apply_carry(level2_carry)
	_build_level2_enemies()
	_change_place("seabed",90)

func _reset_level3() -> void:
	# The full Level 2 loadout crosses over: pistol, ammo, AI Parts and crafted upgrades.
	# Health, weapon, signals, clues, enemies and hazards all start fresh; Level 3 has no enemies yet.
	level=3
	_clear_run_state()
	has_gun=bool(level3_carry.get("has_gun",false))
	ammo=int(level3_carry.get("ammo",0)) if has_gun else 0
	parts=int(level3_carry.get("parts",0))
	upgrades=level3_carry.get("upgrades",{}).duplicate()
	_apply_carry(level3_carry)
	_change_place("forest",90)

func _reset_level4() -> void:
	# The full Level 3 loadout crosses over. Signals, clues, alarms, Dad and the boss all start fresh,
	# and so does the checkpoint: Restart Level always goes back to the bottom of the ridge.
	level=4; l4_checkpoint={}
	_clear_run_state()
	_load_l4_carry(level4_carry)
	_build_level4_enemies()
	_change_place("ridge",90)

func _load_l4_carry(c: Dictionary) -> void:
	has_gun=bool(c.get("has_gun",false))
	ammo=int(c.get("ammo",0)) if has_gun else 0
	parts=int(c.get("parts",0))
	upgrades=c.get("upgrades",{}).duplicate()
	_apply_carry(c)

func _build_level4_enemies() -> void:
	# Patrol bots: Level 1 security bots walking a beat between `left` and `right`, unaware of you until they
	# see you or an alarm goes off. Once alerted they fight like any security bot, in every place they patrol.
	for id in level4.places:
		var patrols: Array = level4.places[id].get("patrols",[])
		for i in range(patrols.size()):
			var p: Dictionary = patrols[i]
			guard_state["%s_patrol_%d" % [id,i]]={"place":id,"x":float(p.x),"hp":GUARD_HP,"kind":"guard","patrol":true,"left":float(p.left),"right":float(p.right),"alerted":false}

func _build_level2_enemies() -> void:
	# Fills the same state dictionaries Level 1 uses, but with Level 2's own keys and place, from level2.json.
	# `_clear_run_state` has just emptied them, so every restart brings every enemy back at full health.
	var counts: Dictionary = {}
	for entry in level2.places.seabed.enemies:
		var kind: String = str(entry.kind)
		var key: String = "seabed_%s_%d" % [kind,int(counts.get(kind,0))]
		counts[kind]=int(counts.get(kind,0))+1
		if kind=="drone":
			drone_state[key]={"hp":DRONE_HP,"left":float(entry.left),"right":float(entry.right),"y":float(entry.y)}
		elif kind=="maintenance":
			guard_state[key]={"place":"seabed","x":float(entry.x),"hp":MaintenanceBot.MAX_HEALTH,"kind":"maintenance","range":float(entry.get("range",60))}
		else:
			# Level 2's security bots are industrial sentries: same fighting rules, tougher and drawn differently.
			guard_state[key]={"place":"seabed","x":float(entry.x),"hp":SentryBot.MAX_HEALTH,"kind":"sentry"}

func _maintenance_left() -> int:
	var count: int = 0
	for entry in guard_state.values():
		if entry.get("kind","")=="maintenance" and int(entry.hp)>0: count+=1
	return count

func _maintenance_total() -> int:
	var count: int = 0
	for entry in guard_state.values():
		if entry.get("kind","")=="maintenance": count+=1
	return count

func _level2_ready() -> bool:
	# The far side opens once the signal target is met and every maintenance bot is down.
	# Security bots and drones are optional.
	return signals>=_signals_needed() and _maintenance_left()==0

func _civilian_lines() -> Array:
	# Level 1's residents talk from story.json; Level 2's and 3's survivors from their level file, in spawn order.
	if level==4: return _place().get("survivors",[])
	if level==3: return level3.places.forest.survivors
	return level2.places.seabed.survivors if level==2 else story.civilians

func _spawn_actor(role: String, x: float) -> CharacterBody2D:
	var actor = Actor.new()
	actor.role=role
	actor.position=Vector2(x,400)
	actor.home_x=x
	world.add_child(actor)
	return actor

func _spawn_survivor(entry: Dictionary) -> CharacterBody2D:
	# A peaceful civilian actor. `base` is the platform it stands on: it starts just above it and drops onto it.
	var survivor = _spawn_actor("civilian",float(entry.x))
	survivor.position.y=float(entry.base)-12.0 if entry.has("base") else 400.0
	survivor.facing=float(entry.get("facing",-1))
	survivor.patrol=survivor.facing
	survivor.set_meta("reach",float(entry.get("range",0)))
	return survivor

func _spawn_maintenance(entry: Dictionary) -> CharacterBody2D:
	var bot = MaintenanceBot.new()
	bot.role="maintenance"
	bot.position=Vector2(float(entry.x),400)
	bot.home_x=float(entry.x)
	bot.patrol_range=float(entry.get("range",60))
	world.add_child(bot)
	return bot

func _spawn_sentry(entry: Dictionary) -> CharacterBody2D:
	var bot = SentryBot.new()
	bot.role="guard"
	bot.position=Vector2(float(entry.x),400)
	bot.home_x=float(entry.x)
	world.add_child(bot)
	return bot

func _spawn_guard(entry: Dictionary) -> CharacterBody2D:
	match str(entry.get("kind","guard")):
		"maintenance": return _spawn_maintenance(entry)
		"sentry": return _spawn_sentry(entry)
	return _spawn_actor("guard",float(entry.x))

func _spawn_drone(route: Dictionary, key: String) -> void:
	var drone = Prop.new()
	drone.kind="drone"; drone.position=Vector2(route.left,route.y)
	drone.left=route.left; drone.right=route.right
	drone.tag=key; drone.health=int(drone_state[key].hp)
	drone.z_index=3
	# Only Level 2 spawns drones here: a dark outline keeps them readable against the dusty seabed sky.
	drone.outlined=true
	world.add_child(drone); drones.append(drone)

func _change_place(id: String, x: float) -> void:
	# Clear references BEFORE releasing the previous room's nodes.
	guards.clear(); civilians.clear(); traffic.clear(); drones.clear(); markers.clear(); supplies.clear()
	seabed_hazards.clear(); fire_zones.clear(); forest_branches.clear(); forest_pipes.clear()
	forest_enemies.clear(); forest_threats=0
	valve_stations.clear(); forest_scene=null
	campus_scene=null; stealth_scene=null; boss=null; boss_wall=null
	crouching=false; in_hiding=false; suspicion=0.0; alarm_timer=0.0
	hunter=null
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	place_id=id
	world=Node2D.new()
	add_child(world)
	# A new room starts a fresh hit counter and clears any combat call-out.
	combo_count=0; combo_timer=0.0; combo_step=0; last_rank=0; callout_timer=0.0
	var place: Dictionary = _place()
	var width: float = float(place.width)
	if level==4:
		# The campus draws itself from its level4.json entry; indoor rooms get a ceiling.
		var campus = Campus.new()
		campus.place=place
		if id=="core":
			campus.clock_text="11:58" if boss_done else "11:41"
			campus.wheel_fitted=boss_done
			campus.screens_on=not offer_done
		world.add_child(campus)
		campus_scene=campus
		if place.has("ceiling"):
			_solid(Vector2(width/2,float(place.ceiling)-25),Vector2(width,50),false)
	elif level==3:
		# The forest draws itself (scenery, animated fire, smoke) from its level3.json entry.
		var forest = Forest.new()
		forest.place=place
		world.add_child(forest)
		forest_scene=forest
	elif level==2 and place.get("indoors",false):
		# A Level 2 cargo container: code-drawn like the seabed, with a low ceiling the player can bump.
		var room = ContainerRoom.new()
		room.width=width; room.ceiling=float(place.ceiling); room.things=place.things
		room.wall=Color(str(place.get("wall","5a5a50"))); room.lamps=place.get("lamps",[])
		world.add_child(room)
		_solid(Vector2(width/2,float(place.ceiling)-25),Vector2(width,50),false)
	elif level==2:
		var seabed = Seabed.new()
		seabed.width=width; seabed.platforms=place.platforms; seabed.things=place.things
		world.add_child(seabed)
	else:
		var background: Sprite2D = Sprite2D.new()
		background.centered=false
		background.texture=load("res://assets/"+id+".png")
		world.add_child(background)
	_solid(Vector2(width/2,425),Vector2(width,50),false)
	_solid(Vector2(-10,200),Vector2(20,500),false)
	_solid(Vector2(width+10,200),Vector2(20,500),false)
	for platform in place.platforms:
		_solid(Vector2(platform.x+platform.width/2.0,platform.y+5),Vector2(platform.width,10),true)
	if level in [2,4]:
		# Added before the player so cracks and pipes draw behind them; vent steam draws in front.
		for config in place.get("hazards",[]):
			var hazard = Hazard.new()
			hazard.setup(config)
			world.add_child(hazard)
			seabed_hazards.append(hazard)
		_restore_hazards()
	if level==4:
		# Searchlights, beams, cameras and cover, then the Custodian, all behind the player.
		if place.has("searchlights") or place.has("tripwires") or place.has("cover") or place.has("cameras"):
			var cover = Stealth.new()
			cover.place=place; cover.game=self
			world.add_child(cover)
			stealth_scene=cover
		if id=="core":
			_spawn_boss()
	if level==3:
		for config in place.get("fireZones",[]):
			var zone = FireZone.new()
			zone.setup(config)
			world.add_child(zone)
			fire_zones.append(zone)
		for config in place.get("suppressionPipes",[]):
			var pipe = SuppressionPipe.new()
			pipe.setup(config)
			world.add_child(pipe)
			forest_pipes.append(pipe)
		for config in place.get("fallingBranches",[]):
			var branch = FallingBranch.new()
			branch.setup(config)
			world.add_child(branch)
			forest_branches.append(branch)
		for config in place.get("enemies",[]):
			var enemy
			match str(config.kind):
				"drone": enemy=FireDrone.new()
				"forestry": enemy=ForestryMachine.new()
				_: enemy=EmergencySentry.new()
			enemy.setup(config)
			enemy.set_meta("kind",str(config.kind))
			world.add_child(enemy)
			forest_enemies.append(enemy)
		forest_threats=forest_enemies.size()
	for key in squad_state:
		if str(squad_state[key].place)==id and int(squad_state[key].hp)>0:
			_spawn_squad(key)
	player=_spawn_actor("player",x)
	player.armed=weapon=="pistol"
	player.facing=facing
	_dress_player()
	camera=Camera2D.new()
	world.add_child(camera)
	camera.position=Vector2(clampf(x,480,maxf(480,width-480)),float(place.get("cameraY",260)))
	camera.make_current()
	for key in guard_state:
		var entry: Dictionary = guard_state[key]
		if entry.place == id and int(entry.hp)>0:
			var guard = _spawn_guard(entry)
			guard.guard_id=key
			guard.health=int(entry.hp)
			if entry.get("patrol",false) and not entry.get("alerted",false):
				guard.set_meta("unaware",true)
			guards.append(guard)
	for i in range(place.things.size()):
		var thing: Dictionary = place.things[i]
		var mark = Prop.new()
		mark.kind="door" if thing.kind in ["door","exit"] else ("gate" if thing.kind in ["gate","endpoint"] else ("bench" if thing.kind=="workbench" else ("valve" if thing.kind in ["valve","mastervalve"] else "clue")))
		mark.position=Vector2(thing.x,thing.y)
		mark.tag=id+":"+str(i)
		mark.read_already=read_ids.has(mark.tag)
		if thing.kind=="valve":
			# Level 3 manual suppression station: the hardware is its own node; the marker's check means restored.
			var station = ValveStation.new()
			station.setup(thing,mark.tag)
			world.add_child(station)
			valve_stations.append(station)
			mark.read_already=suppression_restored.has(mark.tag)
		mark.z_index=2
		world.add_child(mark)
		markers.append(mark)
	for key in loot_state:
		var item: Dictionary = loot_state[key]
		if item.place==id and not item.taken:
			_spawn_supply(key)
	if id=="street":
		for i in range(data.people.size()):
			var civilian = _spawn_actor("civilian",data.people[i])
			civilian.patrol=1.0 if i%2==0 else -1.0
			civilians.append(civilian)
		for i in range(data.cars.size()):
			var car = Prop.new()
			car.kind="car"; car.position=Vector2(data.cars[i],400)
			car.direction=1 if i%2==0 else -1
			world.add_child(car); traffic.append(car)
		# The hunter is kept out of `traffic` so the looping cars stay untouched.
		hunter=Prop.new()
		hunter.kind="hunter"; hunter.position=Vector2(float(hunter_state.x),400)
		hunter.left=HUNTER_HOME-140; hunter.right=HUNTER_HOME+140
		hunter.direction=-1
		hunter.health=int(hunter_state.hp); hunter.destroyed=hunter.health<=0
		world.add_child(hunter)
		for i in range(data.drones.size()):
			var key: String = "drone_%d" % i
			if int(drone_state[key].hp)<=0: continue
			var route: Dictionary = data.drones[i]
			var drone = Prop.new()
			drone.kind="drone"; drone.position=Vector2(route.left,route.y)
			drone.left=route.left; drone.right=route.right
			drone.tag=key; drone.health=int(drone_state[key].hp)
			drone.z_index=3
			world.add_child(drone); drones.append(drone)
	if level==3:
		# Forest survivors: standing still, in their own outfits. Like every civilian they have no collision layer,
		# so shots pass through them, and no punch, hazard or machine ever targets them.
		for entry in place.get("survivors",[]):
			var survivor = _spawn_survivor(entry)
			survivor.look=str(entry.get("look","evacuee"))
			civilians.append(survivor)
	if level==4:
		# Dad: in OMNI's headset until you talk to him, then at the engineering console in the core.
		for entry in place.get("survivors",[]):
			var person = _spawn_survivor(entry)
			person.look=str(entry.get("look",""))
			if id=="quiet_room" and not dad_talked: person.set_meta("headset",true)
			civilians.append(person)
	if level==2 and id=="seabed":
		for entry in place.get("survivors",[]):
			civilians.append(_spawn_survivor(entry))
		for key in drone_state:
			if key.begins_with("seabed_") and int(drone_state[key].hp)>0:
				_spawn_drone(drone_state[key],key)
	_spawn_extras()
	if level==1 and place_id==str(DOG_SPOTS[1][0]):
		# The dry drinking fountain where Scout waits (it stays after Scout joins).
		var fountain = Fountain.new()
		fountain.position=Vector2(float(DOG_SPOTS[1][1])+48.0,400)
		world.add_child(fountain)
		world.move_child(fountain,1)
	_spawn_dog(x)
	projectiles.clear(); slamming=false; dodge_time=0.0; charge_time=-1.0
	hold_target=null; dog_hold=0.0; fetch_order=null
	coyote=0; buffer=0; blocking=false; shake=0
	_hide_overlays()
	nearest.clear()
	state="playing"
	bottom.visible=false
	modal.visible=false
	_update_hud()
	if level==4: _level4_arrive()

func _store_hazards() -> void:
	# Called when the player steps into a container; the seabed's hazards resume where they were on return.
	hazard_memory=seabed_hazards.map(func(h): return {"state":h.state,"clock":h.clock})

func _restore_hazards() -> void:
	# Only a container visit leaves anything here; starting or restarting the level clears it first.
	# Containers have no hazards, so the saved timers wait until the seabed is built again.
	if seabed_hazards.is_empty(): return
	if hazard_memory.size()==seabed_hazards.size():
		for i in range(seabed_hazards.size()):
			seabed_hazards[i].state=str(hazard_memory[i].state)
			seabed_hazards[i].clock=float(hazard_memory[i].clock)
	hazard_memory.clear()

func _solid(at: Vector2, size: Vector2, one_way: bool) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.position=at
	world.add_child(body)
	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size=size
	collider.shape=shape
	collider.one_way_collision=one_way
	body.add_child(collider)

func _spawn_supply(key: String) -> void:
	var item: Dictionary = loot_state[key]
	var prop = Prop.new()
	prop.kind=item.kind; prop.amount=int(item.amount); prop.tag=key
	prop.position=Vector2(item.x,item.y)
	world.add_child(prop)
	supplies.append(prop)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode
	# Menu buttons consume their own Enter/Space presses before this handler runs.
	if state=="story":
		if key in [KEY_ENTER,KEY_E,KEY_SPACE,KEY_ESCAPE]:
			_next_story_page()
			get_viewport().set_input_as_handled()
		return
	if state=="offer":
		# OMNI's offer: the two buttons take Enter. There is no backing out of the choice.
		return
	if state=="mastervalve":
		if key in [KEY_E,KEY_SPACE,KEY_ENTER,KEY_J]:
			_turn_master()
			get_viewport().set_input_as_handled()
		return
	if state=="finale":
		if key==KEY_R:
			_restart_level()
		elif key in [KEY_ENTER,KEY_E,KEY_ESCAPE]:
			_return_to_menu()
			get_viewport().set_input_as_handled()
		return
	if state=="ending":
		if key in [KEY_ENTER,KEY_E]:
			if not _next_modal_page(): _show_results()
			get_viewport().set_input_as_handled()
		return
	if state=="title_card":
		if key in [KEY_ENTER,KEY_E,KEY_SPACE,KEY_ESCAPE]:
			_end_title_card()
			get_viewport().set_input_as_handled()
		return
	if state=="controls":
		if key in [KEY_ENTER,KEY_E,KEY_ESCAPE]:
			_close_controls()
			get_viewport().set_input_as_handled()
		return
	if state=="paused":
		if key in [KEY_ENTER,KEY_E,KEY_ESCAPE]:
			_resume()
			get_viewport().set_input_as_handled()
		return
	if state=="showcase":
		# The showcase eats its own keys; this only matters when a key arrives here directly.
		if key in [KEY_ENTER,KEY_E,KEY_SPACE,KEY_ESCAPE]:
			showcase.finish()
			get_viewport().set_input_as_handled()
		return
	if state=="crafting":
		# Enter and Space go to the focused crafting button; E or Esc closes the station.
		if key in [KEY_E,KEY_ESCAPE]:
			_close_bench()
			get_viewport().set_input_as_handled()
		return
	if state=="loadout":
		# Enter cycles the focused slot; Tab, I, E or Esc closes the gear screen.
		if key in [KEY_E,KEY_ESCAPE,KEY_TAB,KEY_I]:
			_close_loadout()
			get_viewport().set_input_as_handled()
		elif key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
			_cycle_focused_loadout(-1 if key in [KEY_LEFT,KEY_A] else 1)
			get_viewport().set_input_as_handled()
		return
	if state=="dog_choice":
		if key in [KEY_E,KEY_ESCAPE]:
			_on_dog_decline()
			get_viewport().set_input_as_handled()
		return
	if state=="valve":
		# Level 3 manual control panel: 1-3 run a step directly, Enter runs the focused one, E or Esc closes.
		if key in [KEY_1,KEY_2,KEY_3]:
			_valve_step(key-KEY_1)
			get_viewport().set_input_as_handled()
		elif key in [KEY_E,KEY_ESCAPE]:
			_close_valve()
			get_viewport().set_input_as_handled()
		return
	if state in ["intro","reading"]:
		# A paged intro moves on with Enter or E; Esc skips the rest.
		if key in [KEY_ENTER,KEY_E] and _next_modal_page():
			get_viewport().set_input_as_handled()
			return
		if key in [KEY_ENTER,KEY_E,KEY_ESCAPE]:
			modal_pages=[]
			state="playing"; modal.visible=false
			get_viewport().set_input_as_handled()
			# A reward or find waiting behind the dialogue plays as soon as it closes.
			if not pending_show.is_empty():
				var next: Array = pending_show.pop_front()
				_showcase.callv(next)
		return
	if state=="name_entry":
		# Typing goes to the name box; Esc keeps the current name (or PLAYER).
		if key==KEY_ESCAPE:
			_on_name_saved(true)
			get_viewport().set_input_as_handled()
		return
	if state in ["achievements","leaderboard"]:
		if key in [KEY_ESCAPE,KEY_E]:
			_close_wide()
			get_viewport().set_input_as_handled()
		return
	if state=="won" and key==KEY_B:
		_show_leaderboards("won","level%d" % level)
		get_viewport().set_input_as_handled()
		return
	if state=="won":
		if key==KEY_R:
			_restart_level()
		elif key in [KEY_ENTER,KEY_E]:
			if level==4:
				_play_epilogue()
			elif level==3:
				_show_level4_tease()
			elif level==2:
				_show_level3_tease()
			else:
				_show_tease()
			get_viewport().set_input_as_handled()
		return
	if state=="level4_tease":
		# Enter starts Level 4 with the Level 3 loadout, Esc goes to the main menu, R replays Level 3.
		if key==KEY_R:
			_restart_level()
		elif key in [KEY_ENTER,KEY_E]:
			_on_level4_pressed()
			get_viewport().set_input_as_handled()
		elif key==KEY_ESCAPE:
			_return_to_menu()
			get_viewport().set_input_as_handled()
		return
	if state=="level3_tease":
		# Enter starts Level 3 with the Level 2 loadout, Esc goes to the main menu, R replays Level 2.
		if key==KEY_R:
			_restart_level()
		elif key in [KEY_ENTER,KEY_E]:
			_on_level3_pressed()
			get_viewport().set_input_as_handled()
		elif key==KEY_ESCAPE:
			_return_to_menu()
			get_viewport().set_input_as_handled()
		return
	if state=="lost":
		if key in [KEY_R,KEY_ENTER]:
			# Level 4 restarts from its last checkpoint; the pause menu's Restart Level still starts over.
			if level==4 and not l4_checkpoint.is_empty(): _retry_checkpoint()
			else: _restart_level()
		return
	if state=="tease":
		if key==KEY_R:
			_restart_level()
		elif key in [KEY_ENTER,KEY_E]:
			_on_level2_pressed()
			get_viewport().set_input_as_handled()
		elif key==KEY_ESCAPE:
			_return_to_menu()
			get_viewport().set_input_as_handled()
		return
	if state != "playing":
		return
	if key==KEY_E:
		_interact()
	elif key==KEY_Q:
		_switch_weapon()
	elif key in [KEY_1,KEY_2]:
		_select_weapon(key-KEY_1)
	elif key in [KEY_TAB,KEY_I]:
		_show_loadout()
		get_viewport().set_input_as_handled()
	elif key==KEY_ESCAPE:
		_show_pause()

func _physics_process(delta: float) -> void:
	if state!="playing" or not is_instance_valid(player):
		return
	if hitstop>0:
		# Freeze-frame: nothing moves for a few frames after a heavy hit, so it lands with weight.
		hitstop=maxf(0,hitstop-delta)
		return
	elapsed+=delta
	invulnerable=maxf(0,invulnerable-delta)
	attack_cd=maxf(0,attack_cd-delta)
	shot_cd=maxf(0,shot_cd-delta)
	note_timer=maxf(0,note_timer-delta)
	objective_timer=maxf(0,objective_timer-delta)
	_tick_combat_timers(delta)
	if Input.is_action_just_pressed("city_block"):
		parry_window=PARRY_WINDOW
	blocking=Input.is_action_pressed("city_block") and stamina>=25 and player.anim<=0 and dodge_time<=0
	if not Input.is_action_pressed("city_block"):
		stamina=minf(100,stamina+(45 if _wearing("fisher") else 30)*delta)
	var direction: float = Input.get_axis("city_left","city_right")
	crouching=level==4 and Input.is_action_pressed("city_down") and player.is_on_floor() and dodge_time<=0 and not slamming
	player.crouch=crouching
	if direction!=0 and dodge_time<=0:
		facing=direction
	player.facing=facing
	player.blocking=blocking
	player.armed=weapon=="pistol"
	player.held=_held_name()
	if Input.is_action_just_pressed("city_dodge") and dodge_time<=0 and dodge_cd<=0 and not blocking:
		_start_dodge(direction)
	if dodge_time>0:
		dodge_time=maxf(0,dodge_time-delta); dodge_age+=delta
		player.roll=dodge_time
		player.velocity.x=dodge_dir*(430.0 if _wearing("dash") else 360.0)
	else:
		player.roll=0.0
		var run: float = 205.0 if _wearing("dash") else 190.0
		player.velocity.x=direction*run*(0.45 if blocking else 1.0)*(0.5 if charge_time>=0.15 else 1.0)*(_crouch_speed() if crouching else 1.0)
	player.velocity.y+=1500*delta
	if slamming:
		player.velocity=Vector2(0,950)
	coyote=0.10 if player.is_on_floor() else maxf(0,coyote-delta)
	if player.is_on_floor(): air_jumps=1 if _wearing("spring") else 0
	buffer=maxf(0,buffer-delta)
	if Input.is_action_just_pressed("city_jump"):
		buffer=0.12
	if buffer>0 and coyote>0:
		player.velocity.y=-570; buffer=0; coyote=0
	elif Input.is_action_just_pressed("city_jump") and coyote<=0 and air_jumps>0 and not slamming:
		# Spring Boots: one extra jump in mid-air.
		air_jumps-=1; buffer=0
		player.velocity.y=-520
		sfx.play("jump2",0.05)
		_fx("dust",player.position,0.35)
	if Input.is_action_just_released("city_jump") and player.velocity.y < -240:
		player.velocity.y=-240
	player.move_and_slide()
	if slamming and player.is_on_floor():
		_slam_land()
	player.animate(delta)
	var melee: bool = _is_melee()
	if Input.is_action_just_pressed("city_punch") and attack_cd<=0 and not blocking and dodge_time<=0:
		if melee and not player.is_on_floor() and Input.is_action_pressed("city_down") and not slamming:
			_start_slam()
		else:
			_punch()
			if melee: charge_time=0.0
	if charge_time>=0:
		if Input.is_action_pressed("city_punch") and melee and not blocking and dodge_time<=0:
			charge_time+=delta
			player.charge=clampf((charge_time-0.12)/(_charge_time()-0.12),0.0,1.0)
		else:
			if charge_time>=_charge_time() and melee and dodge_time<=0: _power_attack()
			charge_time=-1.0; player.charge=0.0
	if _has_smg() and weapon=="pistol":
		if Input.is_action_pressed("city_shoot") and not blocking and dodge_time<=0:
			_fire_smg()
	elif Input.is_action_just_pressed("city_shoot") and not blocking and dodge_time<=0:
		_shoot()
	if Input.is_action_just_pressed("city_surge"):
		_surge_release()
	if Input.is_action_just_pressed("city_gadget"):
		_throw_emp()
	if Input.is_action_just_pressed("city_dog"):
		_dog_command()
	_update_guards(delta)
	_update_civilians(delta)
	_update_hazards(delta)
	_update_seabed(delta)
	if level<=2:
		_update_forest_enemies(delta)
	if level==3:
		_update_fires(delta)
		_update_branches(delta)
		_update_pipes(delta)
		_update_forest_enemies(delta)
		_update_broadcasts()
	if level==4:
		_update_stealth(delta)
		_update_boss(delta)
		_update_forest_enemies(delta)
		_update_broadcasts()
	_update_projectiles(delta)
	if state!="playing":
		return
	_update_dog(delta)
	_collect_supplies()
	for mark in markers:
		mark.phase=elapsed
		if mark.alert>0: mark.alert=maxf(0,mark.alert-delta)
		mark.queue_redraw()
	for prop in supplies:
		if prop.kind in EXTRA_KINDS:
			prop.phase=elapsed; prop.queue_redraw()
	_find_nearest()
	var width: float = float(_place().width)
	camera.position.x=lerpf(camera.position.x,clampf(player.position.x,480,maxf(480,width-480)),1-exp(-10*delta))
	shake=move_toward(shake,0,24*delta)
	camera.offset=Vector2(randf_range(-shake,shake),randf_range(-shake,shake)) if shake>0 else Vector2.ZERO
	_update_hud()

func _update_guards(delta: float) -> void:
	for i in range(guards.size()-1,-1,-1):
		if not is_instance_valid(guards[i]):
			guards.remove_at(i)
	for guard in guards:
		if guard is MaintenanceBot:
			_update_maintenance(guard,delta)
			continue
		if guard.has_meta("unaware"):
			_update_patrol(guard,delta)
			continue
		if _stunned(guard,delta):
			# Stunned: no attack, only sliding back from the hit and settling.
			var knock: float = float(guard.get_meta("knock",0.0))
			guard.set_meta("knock",move_toward(knock,0.0,900.0*delta))
			guard.windup=0.0
			guard.velocity=Vector2(knock,guard.velocity.y+1500*delta)
			guard.move_and_slide()
			guard.animate(delta)
			continue
		var dx: float = player.position.x-guard.position.x
		if absf(dx)<230:
			_tip("combat","Tip: press J three times for a combo finisher. Hold J and release for a power hit. Tap K just before a hit to PARRY.")
		var dy: float = absf(player.position.y-guard.position.y)
		var previous: float = guard.windup
		guard.cooldown=maxf(0,guard.cooldown-delta)
		guard.windup=maxf(0,guard.windup-delta)
		var walk: float = guard.patrol
		if absf(dx)<230:
			guard.facing=signf(dx) if absf(dx)>1 else guard.facing
			walk=signf(dx) if absf(dx)>35 else 0
		else:
			if absf(guard.position.x-guard.home_x)>80:
				guard.patrol=signf(guard.home_x-guard.position.x)
			walk=guard.patrol; guard.facing=walk
		if absf(dx)<46 and dy<30 and guard.cooldown<=0:
			guard.windup=0.5; guard.cooldown=1.0
			sfx.play("bot_charge",0.04)
		if previous>0.12 and guard.windup<=0.12:
			guard.anim=0.15
			_dog_hazard(guard.position.x+guard.facing*20,40.0)
			if absf(dx)<48 and dy<32:
				if guard is SentryBot:
					_hurt(guard.position.x,true,"Industrial sentry clamped you. Block toward it when ! appears.")
				else:
					_hurt(guard.position.x,true,"Security bot hit you. Block toward the bot when ! appears.")
		guard.velocity=Vector2(walk*80 if guard.windup<=0 else 0,guard.velocity.y+1500*delta)
		guard.move_and_slide()
		guard.animate(delta)

func _update_maintenance(bot: CharacterBody2D, delta: float) -> void:
	# The bot owns its movement and timing; this only turns its events into sound, shake and damage.
	if _stunned(bot,delta):
		bot.velocity=Vector2(0,bot.velocity.y+1500*delta)
		bot.move_and_slide(); bot.animate(delta)
		return
	var event: String = bot.think(delta,player.position)
	if event=="windup":
		sfx.play("bot_charge",0.04)
		_notify("A maintenance bot is building pressure. Jump the burst or block it, then strike while it vents.")
	elif event=="burst":
		sfx.play("vent_burst",0.05)
		shake=maxf(shake,1.5)
		_dog_hazard(bot.position.x+bot.facing*55,60.0)
	# A burst resolves once: it either hurts or is blocked, and never re-hits when invulnerability ends.
	if bot.mode=="burst" and not bot.resolved and bot.hits(player.position):
		bot.resolved=true
		_hurt(bot.position.x,true,"Pressure burst! Jump the low blast or block it, then hit the bot while it vents.",3.0)

func _update_civilians(delta: float) -> void:
	for person in civilians:
		# Level 1 residents wander 90 px each way. Level 2 survivors set a tighter `reach`; 0 means they stand still.
		var reach: float = float(person.get_meta("reach",90.0))
		if reach>0 and absf(person.position.x-person.home_x)>reach:
			person.patrol=signf(person.home_x-person.position.x)
		person.velocity=Vector2(person.patrol*26 if reach>0 else 0.0,person.velocity.y+1500*delta)
		if reach>0:
			person.facing=person.patrol
		person.move_and_slide()
		person.animate(delta)
		# "one sec…" is the phone-distracted Level 1 joke, not something a survivor says.
		if level==1 and absf(person.position.x-player.position.x)<18 and player.position.y>380:
			person.mutter=1.0

func _update_hazards(delta: float) -> void:
	for car in traffic:
		car.position.x+=120*car.direction*delta
		if car.position.x>3650: car.position.x=-50
		if car.position.x < -50: car.position.x=3650
		car.queue_redraw()
		if absf(car.position.x-player.position.x)<43 and player.position.y>374:
			_hurt(car.position.x,false,"Robotaxi collision. Jump over moving cars.",4.0)
	if is_instance_valid(hunter):
		_update_hunter(delta)
	for drone in drones:
		drone.position.x+=70*drone.direction*delta
		if drone.position.x>drone.right: drone.direction=-1
		if drone.position.x<drone.left: drone.direction=1
		drone.hurt=maxf(0,drone.hurt-delta)
		drone.alarm=maxf(0,drone.alarm-delta)
		var beam_width: float = 55*maxf(0,(player.position.y-drone.position.y)/(400-drone.position.y))
		var inside: bool = absf(player.position.x-drone.position.x)<beam_width and player.position.y>drone.position.y
		# While the alarm sounds the meter drains, giving the player time to escape.
		var rising: bool = inside and drone.alarm<=0
		drone.alert=clampf(drone.alert+delta*(1.0 if rising else -0.8),0,1.4)
		if drone.alert>=1.4 and invulnerable<=0:
			drone.alert=0; drone.alarm=DRONE_ALARM_TIME
			sfx.play("drone_alarm")
			var advice: String = "shoot it down with L" if has_gun else "find the pistol to shoot it down"
			_hurt(drone.position.x,false,"DRONE ALARM! You were scanned. Leave the beam or %s." % advice,0.0,false)
		drone.queue_redraw()

func _update_hunter(delta: float) -> void:
	hunter.hurt=maxf(0,hunter.hurt-delta)
	hunter.phase+=delta
	hunter.queue_redraw()
	if hunter.destroyed:
		return
	hunter.hit_cd=maxf(0,hunter.hit_cd-delta)
	var dx: float = player.position.x-hunter.position.x
	var hunting: bool = absf(dx)<HUNTER_RANGE
	if hunting and hunter.alert<=0:
		_notify("A hunter robotaxi has locked on. Jump over it or disable it with the pistol.")
		sfx.play("hunter_lock")
	hunter.alert=1.0 if hunting else 0.0
	var target: float
	if hunting:
		target=signf(dx)*HUNTER_TOP_SPEED
	else:
		if hunter.position.x>hunter.right: hunter.direction=-1
		elif hunter.position.x<hunter.left: hunter.direction=1
		target=hunter.direction*HUNTER_CRUISE
	# Accelerating toward a target speed means it brakes, then reverses, when the player gets behind it.
	hunter.braking=absf(hunter.speed)>20 and signf(target)!=signf(hunter.speed)
	hunter.speed=move_toward(hunter.speed,target,HUNTER_ACCEL*delta)
	hunter.position.x=clampf(hunter.position.x+hunter.speed*delta,60,3540)
	if absf(hunter.speed)>8:
		hunter.direction=signf(hunter.speed)
	if absf(hunter.position.x-player.position.x)<46 and player.position.y>374 and hunter.hit_cd<=0:
		hunter.hit_cd=HUNTER_HIT_COOLDOWN
		hunter.speed=-signf(player.position.x-hunter.position.x)*90
		_hurt(hunter.position.x,false,"Hunter robotaxi rammed you. Jump over it or disable it with the pistol.",6.0)

func _hunter_gap(start: Vector2) -> float:
	# Distance along the shot to the hunter's near side, or -1 if the shot misses it.
	if not is_instance_valid(hunter) or hunter.destroyed: return -1.0
	if start.y<=hunter.position.y-40 or start.y>=hunter.position.y: return -1.0
	var ahead: float = (hunter.position.x-start.x)*facing
	if ahead+34<0: return -1.0
	return maxf(0,ahead-34)

func _damage_hunter(amount: int) -> void:
	if not is_instance_valid(hunter) or hunter.destroyed: return
	hunter.health-=amount
	hunter.hurt=0.3
	_damage_number(hunter.position+Vector2(0,-58),amount)
	hunter_state.hp=hunter.health
	if hunter.health<=0:
		hunter.destroyed=true; hunter.speed=0; hunter.alert=0; hunter.braking=false
		hunter_state.x=hunter.position.x
		sfx.play("hunter_disabled")
		_award_parts(2,hunter.position+Vector2(0,-40),"Hunter robotaxi disabled.")
	else:
		_notify("Hunter robotaxi hit.")
		sfx.play("hit",0.06)
	hunter.queue_redraw()

func _switch_weapon() -> void:
	# Q switches between the weapons you own: fists, then the pistol (or SMG).
	var owned: Array = _owned_weapons()
	if owned.size()<=1:
		_notify("Only your fists. You left the city without the pistol." if level>=2 else "Only your fists for now. The pistol is in the AI data center.")
		return
	weapon=owned[(owned.find(weapon)+1)%owned.size()]
	_equip_feedback()

func _select_weapon(index: int) -> void:
	# Number keys 1-2 pick a weapon directly.
	var wanted: String = WEAPON_ORDER[index]
	if not _owned_weapons().has(wanted):
		_notify("You don't have the %s yet." % _weapon_name(wanted).to_lower())
		return
	if wanted==weapon: return
	weapon=wanted
	_equip_feedback()

func _equip_feedback() -> void:
	player.armed=weapon=="pistol"
	player.held=_held_name()
	combo_step=0; charge_time=-1.0; player.charge=0.0
	_dress_player()
	sfx.play("switch")
	_notify("%s equipped.%s" % [_weapon_name(weapon)," Hold L for full auto." if weapon=="pistol" and _has_smg() else ""])
	_update_hud()

func _punch() -> void:
	# J with a melee weapon. Each connecting hit moves the combo on: jab, cross, then an uppercut finisher that
	# staggers and knocks back the lighter bots. A miss resets the chain. The pistol (and SMG) do nothing here.
	# In Level 4, J right behind an unaware patrol bot is a silent takedown, whatever is in your hand.
	if level==4 and _try_takedown(): return
	if not _is_melee():
		_notify("%s equipped. Press Q or 1 to switch to fists." % _weapon_name(weapon))
		return
	var step: int = combo_step if combo_window>0 else 0
	var finisher: bool = step==2
	attack_cd=0.32+(0.08 if finisher else 0.0)
	player.anim=0.15
	player.anim_len=player.anim
	player.pose=["jab","cross","upper"][step]
	sfx.play("punch",0.08)
	if finisher:
		_slash(_melee_reach()*0.7,Color("ffe2a0") if not finisher else Color("ffdb77"))
	# Civilian collision layers and the target lists exclude all civilians.
	breaking_hit=finisher
	var hits: int = _melee_strike(_melee_damage()+(1 if finisher and _wearing("headband") else 0),_melee_reach(),0.6 if finisher else 0.0,220.0 if finisher else 0.0,false)
	breaking_hit=false
	if hits>0:
		combo_step=(step+1)%3; combo_window=COMBO_WINDOW
		hitstop=0.07 if finisher else 0.035
		_register_hit(hits,6.0)
		if finisher:
			sfx.play("heavy",0.05)
			_zoom_punch(0.05)
	else:
		combo_step=0; combo_window=0.0

func _damage_guard(guard: CharacterBody2D, amount: int) -> void:
	if not is_instance_valid(guard): return
	guard.health-=amount
	guard.hurt=0.15
	guard_state[guard.guard_id].hp=guard.health
	_damage_number(guard.position+Vector2(0,-62),amount)
	sfx.play("hit",0.06)
	var bursting: bool = guard.health<=0
	_burst(guard.position+Vector2(0,-28),Color("ffdb77"),10 if bursting else 6,16.0 if bursting else 9.0)
	if guard.health>0 and guard.has_meta("unaware"):
		# A patrol bot that survives a hit calls it in.
		_raise_alarm("A patrol bot took a hit and called it in.")
	if guard.health<=0:
		# Every disabled machine yields AI Parts on the spot, separate from the ammo drop below.
		if guard is MaintenanceBot:
			var status: String = "%d left." % _maintenance_left()
			if _maintenance_left()==0:
				status="All of them are down. "+("The far side is open: head east." if _level2_ready() else "Now find %s." % _level2_missing())
			_award_parts(2,guard.position+Vector2(0,-48),"Maintenance bot disabled. "+status)
		elif guard is SentryBot:
			_award_parts(1,guard.position+Vector2(0,-48),"Industrial sentry disabled.")
		else:
			_award_parts(1,guard.position+Vector2(0,-48),"Security bot disabled.")
		_drop_scrap(guard.position)
		var key: String = "drop_"+guard.guard_id
		if has_gun:
			loot_state[key]={"place":place_id,"x":guard.position.x,"y":guard.position.y-12,"kind":"ammo","amount":3,"taken":false}
			_spawn_supply(key)
		guards.erase(guard)
		guard.queue_free()

func _hurt(source_x: float, blockable: bool, message: String, impact: float = 0.0, dodgeable: bool = true, amount: int = 1) -> void:
	# `impact` is screen-shake strength in pixels, used only for heavy hits. `amount` is hearts lost (a crusher slam takes 2).
	# `dodgeable` is false for the ground itself (fire, steam, scans, collapsing floor): a roll can't pass those.
	if invulnerable>0 or state!="playing": return
	if dodge_time>0 and dodgeable:
		# Rolling through an attack avoids it; doing it at the very start of the roll is a PERFECT DODGE.
		if not perfect_used and dodge_age<=0.2:
			perfect_used=true
			_gain_surge(25.0)
			hitstop=0.06
			sfx.play("perfect")
			_callout("PERFECT DODGE!",Color("7fd4c1"))
		return
	var front: bool = (source_x-player.position.x)*facing>=0
	if blockable and parry_window>0 and front:
		_parry(source_x)
		return
	if blockable and blocking and stamina>=25 and front:
		stamina-=_block_cost(); invulnerable=0.18
		_gain_surge(4.0)
		sfx.play("block",0.05)
		_burst(player.position+Vector2(facing*14,-30),Color("9bd8c6"),5,8.0)
		_notify("Blocked. Release K between attacks to recover guard.")
		return
	health-=amount; damage_taken+=amount; invulnerable=1.2
	player.hurt=1.2
	combo_count=0; combo_timer=0.0; last_rank=0; combo_step=0
	charge_time=-1.0; player.charge=0.0
	if _wearing("vest"):
		_vest_zap()
	if dodge_cd<=0: _tip("dodge","Tip: Shift is a dodge roll. Roll through an attack just as it lands for a PERFECT DODGE.")
	sfx.play("hurt")
	_flash_screen()
	shake=maxf(shake,impact)
	_notify(message)
	if health<=0:
		run_stats["deaths"]=int(run_stats.get("deaths",0))+1
		if level==4:
			var where: String = "on the ridge"
			if not l4_checkpoint.is_empty(): where="at the "+("core" if str(l4_checkpoint.place)=="core" else "intake")
			_show_modal("YOU FELL",str(level4.death) % where,"R / Enter: retry "+where,"lost")
			return
		if level==3:
			_show_modal("YOU FELL","The forest is still burning. You will start again where the pipeline enters the trees, with what you carried from the coast.","R / Enter: restart Level 3","lost")
			return
		if level==2:
			_show_modal("YOU FELL","The seabed is still there. You will start again at the harbor wall with what you carried out of the city.","R / Enter: restart Level 2","lost")
			return
		_show_modal("YOU FELL","The street is still there. Try another route, block incoming punches, and use the medkits in the house and wellness center.\n\nYour saved best arena result is kept.","R / Enter: restart this arena","lost")

func _shoot() -> void:
	if not has_gun:
		_notify("You have no pistol. You left the city without it." if level>=2 else "You are unarmed. Find 6 signals, then inspect the pistol locker in the AI data center.")
		return
	if weapon!="pistol":
		_notify("%s equipped. Press Q to switch to the %s." % [_weapon_name(weapon),_weapon_name("pistol").to_lower()])
		return
	if shot_cd>0: return
	if ammo<=0:
		_notify("Out of ammo. Press Q to switch to fists, or look for marked ammo boxes.")
		return
	ammo-=1; shot_cd=0.35; player.flash=0.09
	level_shots+=1
	sfx.play("shot",0.05)
	var hits: int = _fire_line(640.0,_pistol_damage(),1+_pistol_bonus(),1 if upgrades.has("pistol_mk3") else 0,Color("ffe2a0"),1.5)
	if hits>0:
		_register_hit(hits,4.0)
		hitstop=0.03

func _fire_line(length: float, damage: int, drone_damage: int, pierce: int, color: Color, width: float) -> int:
	# One horizontal shot from the player's hand: the hunter robotaxi if it is nearest, else the first machine the
	# ray meets (and, with `pierce`, the next one behind it); drones above are aimed at only when nothing else was hit.
	var start: Vector2 = player.position+Vector2(facing*20,-29)
	var end: Vector2 = start+Vector2(facing*length,0)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(start,end,5,[player.get_rid()])
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	var hits: int = 0
	var reach: float = length if hit.is_empty() else absf(hit.position.x-start.x)
	var hunter_gap: float = _hunter_gap(start)
	# Level 4 core: while the Custodian is armored a shot angles up at one of its drones if there is one;
	# otherwise a shot that reaches its front strikes it (or rings off its plating).
	var boss_shot: bool = false
	if _boss_live():
		var lifted = _fire_drone_target() if not boss.is_open() else null
		if lifted!=null and absf(lifted.position.x-player.position.x)<=length:
			end=lifted.position
			_damage_forest_enemy(lifted,drone_damage); hits+=1; boss_shot=true
		elif not hit.is_empty() and hit.collider==boss_wall:
			end=hit.position
			if _damage_boss(damage): hits+=1
			boss_shot=true
	if boss_shot:
		pass
	elif hunter_gap>=0 and hunter_gap<=reach and hunter_gap<=length:
		# The hunter is closer than anything the ray found, so it takes the shot.
		end=start+Vector2(facing*hunter_gap,0)
		_damage_hunter(damage); hits+=1
	else:
		var excluded: Array = [player.get_rid()]
		var passes: int = 0
		while not hit.is_empty() and passes<=pierce:
			end=hit.position
			var target = hit.collider
			var struck: bool = false
			if target is CharacterBody2D and guards.has(target):
				_damage_guard(target,damage); hits+=1; struck=true
			elif forest_enemies.has(target):
				_damage_forest_enemy(target,damage); hits+=1; struck=true
			if not struck or passes>=pierce: break
			# Piercing Rounds: keep going past this machine to the next one.
			passes+=1
			_burst(end,color,4,6.0)
			excluded.append(target.get_rid())
			query=PhysicsRayQueryParameters2D.create(end,start+Vector2(facing*length,0),5,excluded)
			hit=get_world_2d().direct_space_state.intersect_ray(query)
	# Drones fly above the horizontal shot line, so the shot angles up at one when nothing else was hit.
	if hits==0:
		var drone = _drone_target()
		if drone != null and absf(drone.position.x-player.position.x)<=length:
			end=drone.position
			_damage_drone(drone,drone_damage); hits+=1
	if hits==0 and level>=3 and not boss_shot:
		# Fire drones use the same upward aim and per-shot damage as the earlier drones.
		var fire_drone = _fire_drone_target()
		if fire_drone != null and absf(fire_drone.position.x-player.position.x)<=length:
			end=fire_drone.position
			_damage_forest_enemy(fire_drone,drone_damage); hits+=1
	if hits>0:
		_burst(end,color,5,7.0)
	var tracer: Line2D = Line2D.new()
	tracer.points=PackedVector2Array([start,end]); tracer.width=width
	tracer.default_color=color; tracer.z_index=5
	world.add_child(tracer)
	var tween: Tween = tracer.create_tween()
	tween.tween_property(tracer,"modulate:a",0.0,0.08)
	tween.tween_callback(tracer.queue_free)
	return hits

func _drone_target():
	# Only live drones are in this list, so cars, clues and pickups are never targets.
	var best = null
	var best_gap: float = DRONE_AIM_RANGE
	for drone in drones:
		var ahead: float = (drone.position.x-player.position.x)*facing
		if ahead<0 or ahead>best_gap or drone.position.y>=player.position.y-40: continue
		best=drone; best_gap=ahead
	return best

func _fire_drone_target():
	var best = null
	var best_gap: float = DRONE_AIM_RANGE
	for enemy in forest_enemies:
		if not (enemy is FireDrone): continue
		var ahead: float = (enemy.position.x-player.position.x)*facing
		if ahead<0 or ahead>best_gap or enemy.position.y>=player.position.y-40: continue
		best=enemy; best_gap=ahead
	return best

func _forest_threats_disabled() -> int:
	# Level 3's own six machines only: squad machines are extra, and never count toward this.
	var alive: int = 0
	for enemy in forest_enemies:
		if is_instance_valid(enemy) and not enemy.has_meta("squad"): alive+=1
	return forest_threats-alive

func _damage_forest_enemy(enemy: Node, amount: int) -> void:
	# Level 3 machines: hit flash, sparks and sound like every other machine; at 0 health they drop AI Parts
	# (and ammo from the ground machines, as Level 1 and 2 bots do), then leave `forest_enemies`.
	if not is_instance_valid(enemy) or not forest_enemies.has(enemy): return
	var kind: String = str(enemy.get_meta("kind"))
	var flying: bool = enemy is FireDrone
	if enemy is SquadBot:
		amount=_squad_damage(enemy,amount)
		if amount<=0: return
	enemy.health-=amount
	if enemy.has_meta("squad") and squad_state.has(str(enemy.get_meta("squad"))):
		squad_state[str(enemy.get_meta("squad"))].hp=maxi(0,enemy.health)
	var lift: float = -26.0 if flying else {"crawler":-42.0,"crusher":-88.0}.get(kind,-60.0)
	_damage_number(enemy.position+Vector2(0,lift),amount)
	enemy.hurt=0.2 if not flying else 0.25
	enemy.queue_redraw()
	var center: Vector2 = enemy.position+(Vector2.ZERO if flying else Vector2(0,-26))
	if enemy.health>0:
		sfx.play("hit",0.06)
		_burst(center,Color("ffdb77"),6,9.0)
		return
	forest_enemies.erase(enemy)
	_burst(center,Color("ff9a5c"),12,18.0)
	var messages: Dictionary = {
		"drone":"Fire drone down. No more dumps on its schedule.",
		"forestry":"Forestry machine stopped. Its clearing order ends here.",
		"sentry":"Emergency sentry offline. The boundary it held is gone.",
		"bossdrone":"Custodian drone down.",
		"riot":"Riot bot down. Its shield clatters to the ground.",
		"crawler":"Scrap crawler crushed.",
		"lancer":"Lancer down. No more bolts from that one.",
		"crusher":"Crusher down! The ground stops shaking."}
	var squad: bool = enemy is SquadBot
	var status: String = "   Threats disabled: %d / %d" % [_forest_threats_disabled(),forest_threats] if level==3 and not squad else ""
	if kind=="bossdrone" and _boss_drones_alive()==0: status="   Its drone bays are empty: strike now!"
	if kind=="crawler":
		# Crawlers are scrap already: nothing worth keeping is left in one.
		sfx.play("drone_destroy",0.1)
		if note_timer<=0.5: _notify(str(messages[kind]))
	else:
		_award_parts(int(FOREST_PARTS[kind]),center+Vector2(0,-22),str(messages[kind])+status)
	if flying:
		enemy.destroyed=true; enemy.hurt=0.0; enemy.queue_redraw()
		sfx.play("drone_destroy")
		var tween: Tween = enemy.create_tween()
		tween.tween_property(enemy,"position:y",392.0,0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(enemy,"modulate:a",0.0,0.6)
		tween.tween_callback(enemy.queue_free)
		return
	sfx.play("hunter_disabled" if kind in ["forestry","crusher"] else "drone_destroy")
	if kind=="crawler":
		enemy.queue_free()
		return
	_drop_scrap(enemy.position)
	if has_gun:
		var key: String = "drop_forest_%d" % enemy.get_instance_id()
		loot_state[key]={"place":place_id,"x":enemy.position.x,"y":enemy.position.y-12,"kind":"ammo","amount":3,"taken":false}
		_spawn_supply(key)
	enemy.queue_free()

func _update_forest_enemies(delta: float) -> void:
	# The machines own their movement and timing; this turns their events into sound, short messages and damage.
	# Warning messages never cut off a broadcast or clue line still showing; the "!" and lights always warn.
	for enemy in forest_enemies.duplicate():
		if state!="playing": return
		if not is_instance_valid(enemy): continue
		if _stunned(enemy,delta):
			enemy.hurt=maxf(0.0,enemy.hurt-delta)
			if enemy is ForestryMachine or enemy is SquadBot:
				enemy.velocity=Vector2(0,enemy.velocity.y+1500*delta); enemy.move_and_slide()
			if enemy is SquadBot:
				# Bolts already in the air keep flying while their lancer is frozen.
				enemy._move_bolts(delta)
				_squad_bolts(enemy,player.position)
			enemy.queue_redraw()
			continue
		var feet: Vector2 = player.position
		var event: String = enemy.think(delta,feet)
		var quiet: bool = note_timer<=0.5
		if enemy is FireDrone:
			if event=="warning":
				sfx.play("hunter_lock")
				if quiet: _notify("FIRE DRONE: obstruction in suppression sector. Step out of the red ring!")
			elif event=="spray":
				sfx.play("drone_spray",0.05)
				_dog_hazard(enemy.position.x,40.0)
			if enemy.hits(feet):
				enemy.resolved=true
				_hurt(enemy.position.x,false,"Retardant dump! When a fire drone locks on, step out of its red ring.",2.0)
		elif enemy is SquadBot:
			_squad_event(enemy,event,quiet)
			if is_instance_valid(enemy) and enemy.hits(feet):
				enemy.resolved=true
				match str(enemy.kind):
					"crusher": _hurt(enemy.position.x,false,"Crusher slam! It can't be blocked: jump it or roll through it.",4.0,true,2)
					"crawler": _hurt(enemy.position.x,true,"Scrap crawler! Block toward it, roll, or swat it as it lands.",1.0)
					_: _hurt(enemy.position.x,true,"Shield bash! Get behind the riot bot, or break its guard with a power attack.",1.5)
			if is_instance_valid(enemy) and forest_enemies.has(enemy):
				_squad_bolts(enemy,feet)
		elif enemy is ForestryMachine:
			if event=="windup":
				sfx.play("saw_rev",0.04)
				if quiet: _notify("FORESTRY UNIT: clearing order active. Back off, block, or hit it after the swing.")
			elif event=="swing":
				sfx.play("saw_swing",0.05)
				_dog_hazard(enemy.position.x+enemy.facing*30,55.0)
			if enemy.hits(feet):
				enemy.resolved=true
				_hurt(enemy.position.x,true,"Cutting arm! Block toward the machine, or stay out of its reach.",2.5)
		else:
			if event=="warning":
				sfx.play("sentry_warn")
				if quiet: _notify("EMERGENCY SENTRY: restricted zone, evacuation in progress. Jump or block the pulse.")
			elif event=="fire":
				sfx.play("pulse_shot",0.05)
			var index: int = enemy.pulse_hit(feet)
			if index>=0:
				var from: float = float(enemy.pulses[index].x)-float(enemy.pulses[index].dir)*20.0
				enemy.pulses.remove_at(index)
				_hurt(from,true,"Boundary pulse! Jump over it, or block toward the sentry.",1.5)

const SQUAD_TIPS: Dictionary = {
	"riot":"RIOT BOT: its shield stops hits from the front. Get behind it, or break its guard: power attack (hold J), combo finisher, slam, EMP or parry.",
	"crawler":"SCRAP CRAWLERS: a fast pack. Each one crouches (!) and leaps: block it, roll through it, or swat it as it lands.",
	"lancer":"LANCER: fires slow bolts from range. Block one, jump it, or tap K as it arrives to PARRY it straight back.",
	"crusher":"CRUSHER: armored, so hits do half damage. Its slam (!!) can't be blocked: jump or roll, then hit the open core.",
}

func _spawn_squad(key: String) -> Node:
	var entry: Dictionary = squad_state[key]
	var bot = SquadBot.new()
	bot.setup(entry,float(SQUAD_HP.get(level,1.0)))
	bot.set_meta("kind",str(entry.kind)); bot.set_meta("squad",key)
	world.add_child(bot)
	forest_enemies.append(bot)
	return bot

func _squad_damage(bot: Node, amount: int) -> int:
	# Riot shields and crusher armor. Returns the damage that gets through (0 when the shield stopped it).
	var held: bool = bot==hold_target and dog_hold>0.0
	if bot.shield_blocks(player.position.x) and not held:
		if breaking_hit:
			bot.break_guard()
			sfx.play("heavy",0.05)
			_callout("GUARD BROKEN!",Color("ffdb77"))
			_burst(bot.position+Vector2(bot.facing*16,-30),Color("bfe9ff"),10,14.0)
		else:
			sfx.play("block",0.08)
			_burst(bot.position+Vector2(bot.facing*16,-30),Color("bfe9ff"),4,7.0)
			if elapsed-float(bot.get_meta("ding",-1.0))>0.5:
				bot.set_meta("ding",elapsed)
				_pickup_effect(bot.position+Vector2(0,-70),"BLOCKED",Color("bfe9ff"))
			_tip("riot_block",str(SQUAD_TIPS.riot))
			return 0
	if not bot.exposed():
		_tip("crusher_armor",str(SQUAD_TIPS.crusher))
		return maxi(1,amount/2)
	return amount

func _squad_event(bot: Node, event: String, quiet: bool) -> void:
	var kind: String = str(bot.kind)
	if bot.mode in ["chase","windup"] and absf(bot.position.x-player.position.x)<420.0:
		_tip("squad_"+kind,str(SQUAD_TIPS[kind]))
	match event:
		"windup":
			match kind:
				"lancer": sfx.play("sentry_warn")
				"crusher":
					sfx.play("hunter_lock")
					if quiet: _notify("CRUSHER: slam incoming (!!). Jump or roll. It can't be blocked!")
				_: sfx.play("bot_charge",0.06)
		"attack":
			sfx.play("whoosh",0.08)
			if kind=="riot": _dog_hazard(bot.position.x+bot.facing*30.0,50.0)
		"fire":
			sfx.play("pulse_shot",0.05)
		"slam":
			sfx.play("slam",0.04)
			shake=maxf(shake,4.0)
			_fx("dust",bot.position,0.45)
			_fx("ring",bot.position+Vector2(0,-6),0.4,SquadBot.SLAM_REACH,Color("ff9a5c"))
			_dog_hazard(bot.position.x,SquadBot.SLAM_REACH)

func _squad_bolts(bot: Node, feet: Vector2) -> void:
	# Lancer bolts: hurt (blockable), or tap K as one arrives to send it back. A returned bolt flies at the
	# machines instead, and hits like a guard breaker.
	if bot.bolts.is_empty(): return
	var index: int = bot.bolt_hit(feet)
	if index>=0:
		var b: Dictionary = bot.bolts[index]
		var from: float = float(b.x)-float(b.dir)*20.0
		var front: bool = (from-player.position.x)*facing>=0
		if parry_window>0 and front and state=="playing":
			bot.reflect(index)
			parry_window=0.0; invulnerable=maxf(invulnerable,0.35)
			sfx.play("parry")
			hitstop=0.1
			_gain_surge(30.0)
			_register_hit(1,0.0)
			_callout("PARRY! RETURNED!",Color("ffdb77"))
			_burst(player.position+Vector2(facing*16,-30),Color("ffb35c"),10,14.0)
		else:
			bot.bolts.remove_at(index)
			_hurt(from,true,"Lancer bolt! Block it, jump it, or tap K as it arrives to send it back.",1.5)
	for b in bot.bolts.duplicate():
		if not b.reflected: continue
		var at: Vector2 = Vector2(float(b.x),float(b.y))
		var target = null
		for other in guards+forest_enemies:
			if not is_instance_valid(other) or other is FireDrone: continue
			# Only machines out in front of you, the way the bolt is now flying.
			if (other.position.x-player.position.x)*float(b.dir)<=0.0: continue
			if absf(other.position.x-at.x)<18.0 and at.y<other.position.y and at.y>other.position.y-60.0:
				target=other; break
		if target==null: continue
		bot.bolts.erase(b)
		_burst(at,Color("ffb35c"),8,12.0)
		breaking_hit=true
		if guards.has(target): _damage_guard(target,4)
		else: _damage_forest_enemy(target,4)
		breaking_hit=false
		_register_hit(1,6.0)
		if not is_instance_valid(bot) or not forest_enemies.has(bot): return

func _drop_scrap(at: Vector2) -> void:
	# A wrecked machine leaves a scrap pile (+1 AI Part): walk over it, or let Scout fetch it.
	scrap_count+=1
	var key: String = "scrap_%d" % scrap_count
	extras[key]={"place":place_id,"x":at.x,"y":at.y-17.0,"kind":"parts","item":"scrap","amount":1,"taken":false}
	_spawn_extra(key)

func _call_reinforcements() -> void:
	# Level 4: each of the first three alarms brings a squad in from behind you (never in the Custodian's core).
	if level!=4 or reinforcements>=3 or place_id=="core" or not is_instance_valid(player): return
	reinforcements+=1
	var width: float = float(_place().width)
	var side: float = -facing
	if player.position.x+side*380.0<60.0 or player.position.x+side*380.0>width-60.0: side=-side
	var kinds: Array = [["crawler","crawler","riot"],["crawler","lancer","crawler"],["riot","crawler","crusher"]][reinforcements-1]
	for i in range(kinds.size()):
		var key: String = "sq_4_r%d_%d" % [reinforcements,i]
		var x: float = clampf(player.position.x+side*(380.0+i*40.0),60.0,width-60.0)
		squad_state[key]={"place":place_id,"kind":kinds[i],"x":x,"range":60,"leash":420,"facing":-side,
			"hp":maxi(1,int(round(float(SquadBot.KINDS[kinds[i]].hp)*float(SQUAD_HP[4]))))}
		_spawn_squad(key)
		_fx("dust",Vector2(x,400),0.4)
	_callout("REINFORCEMENTS!",Color("e0573e"))

func _damage_drone(drone: Node2D, amount: int) -> void:
	if not is_instance_valid(drone) or drone.destroyed: return
	drone.health-=amount
	drone.hurt=0.25
	drone_state[drone.tag].hp=drone.health
	_damage_number(drone.position+Vector2(0,-24),amount)
	drone.queue_redraw()
	if drone.health<=0:
		# Leaving the list stops its beam, detection and targeting immediately.
		drones.erase(drone)
		drone.destroyed=true; drone.alert=0; drone.alarm=0; drone.hurt=0
		drone.queue_redraw()
		sfx.play("drone_destroy")
		_award_parts(1,drone.position+Vector2(0,-10),"Drone destroyed. Its scan beam is offline.")
		_burst(drone.position,Color("ff9a5c"),10,18.0)
		var tween: Tween = drone.create_tween()
		tween.tween_property(drone,"position:y",392.0,0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(drone,"modulate:a",0.0,0.6)
		tween.tween_callback(drone.queue_free)
	else:
		_notify("Drone hit. One more shot." if drone.health==1 else "Drone hit. It can take %d more." % drone.health)
		sfx.play("hit",0.06)

func _collect_supplies() -> void:
	for prop in supplies.duplicate():
		if not is_instance_valid(prop): continue
		if player.position.distance_to(prop.position)>34 or prop.kind=="gun": continue
		_collect_prop(prop,false)

func _collect_prop(prop: Node2D, by_dog: bool) -> bool:
	# Picks up one supply for the player, either walked over or fetched by Scout. Returns false when it is not
	# wanted yet (ammo without the pistol, a medkit at full health, EMPs when you already carry three).
	if prop.kind in EXTRA_KINDS:
		return _collect_extra(prop,by_dog)
	if prop.kind=="ammo" and not has_gun: return false
	if prop.kind=="med" and health>=_max_health(): return false
	var fetched: String = "Scout fetched it. " if by_dog else ""
	if prop.kind=="med":
		health=mini(_max_health(),health+prop.amount); _notify(fetched+"Medkit collected. Health restored.")
		sfx.play("health")
		_pickup_effect(prop.position,"+HEALTH",Color("7fd4c1"))
	else:
		# The SMG's drum magazine takes half as much again from every box.
		var rounds: int = int(ceil(prop.amount*SMG_AMMO_BONUS)) if _has_smg() else int(prop.amount)
		ammo+=rounds; _notify(fetched+"+%d ammo" % rounds)
		sfx.play("ammo")
		_pickup_effect(prop.position,"+%d AMMO" % rounds,Color("dfbd6f"))
	loot_state[prop.tag].taken=true
	supplies.erase(prop); prop.queue_free()
	return true

func _find_nearest() -> void:
	nearest={}
	var gap: float = 52
	var things: Array = _place().things
	for i in range(things.size()):
		var thing: Dictionary = things[i]
		var dx: float = absf(float(thing.x)-player.position.x)
		# `reachY` narrows the vertical reach, so a container door is not used from the container's roof.
		if dx<gap and absf(float(thing.y)-(player.position.y-22))<float(thing.get("reachY",65)):
			gap=dx
			nearest={"thing":thing,"id":place_id+":"+str(i)}
	# Residents are talkable when closer than any clue; talking never awards signals.
	for i in range(civilians.size()):
		var person = civilians[i]
		var dx: float = absf(person.position.x-player.position.x)
		if dx<minf(gap,30) and absf(person.position.y-player.position.y)<40:
			gap=dx
			nearest={"civilian":i}
	# Scout: kneel beside the waiting dog, or pet Scout once the dog has joined. Anything closer comes first.
	if is_instance_valid(dog):
		var dog_dx: float = absf(dog.position.x-player.position.x)
		if dog_dx<minf(gap,24.0 if dog.joined else 40.0) and absf(dog.position.y-player.position.y)<40:
			gap=dog_dx
			nearest={"dog":true}
	for prop in supplies:
		if prop.kind=="gun" and player.position.distance_to(prop.position)<45:
			nearest={"gun":true}
	if is_instance_valid(dog):
		dog.focused=nearest.has("dog")
	if level>=2:
		# Mark exactly what E will use with a small key cap, so two close objects are never ambiguous.
		var focus_id: String = str(nearest.get("id",""))
		for mark in markers:
			mark.focused=mark.tag==focus_id
		for i in range(civilians.size()):
			civilians[i].focused=nearest.has("civilian") and int(nearest.civilian)==i

func _prompt_text() -> String:
	# The bottom-panel line for whatever E will use right now. Level 1 keeps its original wording.
	if nearest.has("gun"):
		return "E · Pistol locker — requires 6 signals."
	if nearest.has("dog"):
		if not dog.joined: return "E · Kneel — a thirsty stray dog"
		return "E · Pet Scout"
	if nearest.has("civilian"):
		var lines: Array = _civilian_lines()
		return "E · Talk — "+str(lines[int(nearest.civilian)%lines.size()].title)
	var thing: Dictionary = nearest.thing
	if level==1:
		return "E · "+str(thing.title)+("   (AI Parts: %d)" % parts if thing.kind=="workbench" else "")
	if level==4:
		match str(thing.kind):
			"door":
				if str(thing.get("locked",""))!="" and not _core_door_open():
					return "E · Check — %s   (still needed: %s)" % [thing.title,_core_door_missing()]
				return "E · Enter — "+str(thing.title)
			"exit": return "E · Go — "+str(thing.title)
			"mastervalve":
				if boss_done: return "E · Turn — %s   (%d / %d turns)" % [thing.title,valve_turns,_valve_total()]
				return "E · %s — the Custodian is in the way" % thing.title
	if level==3 and thing.kind=="endpoint":
		if _level3_ready(): return "E · Continue — "+str(level3.endpoint.readyPrompt)
		return "E · Check — %s   (still needed: %s)" % [thing.title,_level3_missing()]
	match str(thing.kind):
		"valve": return "E · Use — %s%s" % [thing.title,"   ✓ restored" if suppression_restored.has(str(nearest.id)) else ""]
		"door": return "E · Enter — "+str(thing.title)
		"exit": return "E · Leave — back out onto the seabed"
		"workbench":
			var smg_note: String = "   ·   NEW: SMG Conversion" if level>=3 and has_gun and not upgrades.has("smg") else ""
			return "E · Use — %s   (AI Parts: %d)%s" % [thing.title,parts,smg_note]
		"endpoint":
			if _level2_ready(): return "E · Cross — %s   (open)" % thing.title
			return "E · Check — %s   (still needed: %s)" % [thing.title,_level2_missing()]
	# Level 3 clues can name their own action (Check a terminal, Play a recording); everything else reads.
	var verb: String = str(thing.get("verb","Read"))
	if read_ids.has(str(nearest.id)):
		return "E · %s again — %s   ✓" % [verb,thing.title]
	return "E · %s — %s" % [verb,thing.title]

func _level2_missing() -> String:
	# Short list of what still blocks the far side, e.g. "2 signals, 1 maintenance bot".
	var needs: Array = []
	var short: int = _signals_needed()-signals
	if short>0: needs.append("%d signal%s" % [short,"" if short==1 else "s"])
	var left: int = _maintenance_left()
	if left>0: needs.append("%d maintenance bot%s" % [left,"" if left==1 else "s"])
	return ", ".join(needs)

func _level2_next_step() -> String:
	# Always-visible guidance on the HUD's second line.
	var short: int = _signals_needed()-signals
	var left: int = _maintenance_left()
	if short>0 and left>0: return "Read clues for signals and stop the maintenance bots, then head east"
	if short>0: return "Find %d more signal%s, then head east" % [short,"" if short==1 else "s"]
	if left>0: return "Stop the last maintenance bot%s, then head east" % ("" if left==1 else "s")
	return "The far side is open: head east to the trench"

func _interact() -> void:
	_find_nearest()
	if nearest.is_empty():
		_notify("Move beside a glowing object or amber door, then press E.")
		return
	if nearest.has("gun"):
		if signals<6:
			_show_modal("SECURITY LOCKER","The locker responds to a pattern of observations. Gather at least 6 signals before returning.\n\nCurrent signals: %d / 6" % signals,"E / Enter: close","reading")
			return
		has_gun=true; weapon="pistol"; ammo+=6
		loot_state.gun.taken=true
		for prop in supplies.duplicate():
			if prop.kind=="gun": supplies.erase(prop); prop.queue_free()
		player.armed=true
		sfx.play("ammo")
		_pickup_effect(player.position+Vector2(0,-20),"PISTOL",Color("e3d8bb"))
		_show_modal("PISTOL ACQUIRED","Six rounds in the locker. The pistol is now equipped: press L to shoot in the direction you face. Press Q to switch between fists (J to punch) and the pistol. Ammo boxes and disabled security bots can replenish your supply.\n\nCivilians remain peaceful and cannot be harmed.","E / Enter: continue","reading")
		return
	if nearest.has("dog"):
		if dog.joined: _pet_dog()
		else: _show_dog_choice()
		return
	if nearest.has("civilian"):
		var lines: Array = _civilian_lines()
		var entry: Dictionary = lines[int(nearest.civilian)%lines.size()]
		if level==4:
			_talk_level4(entry)
			return
		if level==3: survivors_met[str(nearest.civilian)]=true
		sfx.play("clue")
		# Someone with a story to tell (Gus) tells it the first time, as pages, then hands over a gift.
		if entry.has("pages") and not story_seen.has("talk_"+str(entry.title)):
			story_seen["talk_"+str(entry.title)]=true
			_play_pages(entry.pages,_survivor_gift.bind(entry))
			return
		var said: String = "\"%s\"\n\n%s" % [entry.line,entry.aside]
		# A follow-up tied to a find (Gus, once Kai has read the water contract).
		if entry.has("followUpAfter") and read_ids.has(str(entry.followUpAfter)):
			said+="\n\n\"%s\"" % entry.followUp
		# A survivor with a follow-up (Ben) adds one line once any suppression station is back on manual.
		if level==3 and entry.has("followUp") and not entry.has("followUpAfter") and not suppression_restored.is_empty():
			said+="\n\n\"%s\"" % entry.followUp
		if level==3 and entry.has("quest"):
			said+=_hollis_quest(entry.quest)
		_show_modal(str(entry.title).to_upper(),said,"E / Enter: close","reading")
		return
	var thing: Dictionary = nearest.thing
	var key: String = nearest.id
	if level==4 and thing.kind in ["door","exit"]:
		_use_l4_door(thing)
		return
	if thing.kind=="mastervalve":
		_open_master_valve()
		return
	if thing.kind in ["door","exit"]:
		sfx.play("door")
	if thing.kind=="door":
		if level==2 and place_id=="seabed":
			_store_hazards()
		state="loading"
		call_deferred("_change_place",str(thing.target),120.0)
		return
	if thing.kind=="exit":
		if level==2:
			# Back out onto the seabed in front of the container's own doors.
			state="loading"
			call_deferred("_change_place","seabed",_level2_door_x(place_id))
			return
		var door_x: float = 90
		for building in data.buildings:
			if building.id==place_id: door_x=float(building.doorX)+35
		state="loading"
		call_deferred("_change_place","street",door_x)
		return
	if thing.kind=="valve":
		sfx.play("panel_key")
		valve_open=key; valve_progress=0; valve_message=""
		_show_valve()
		return
	if thing.kind=="workbench":
		sfx.play("door")
		craft_message=""; bench_built=false
		_show_crafting()
		return
	if thing.kind=="endpoint" and level==3:
		if _level3_ready():
			_win_level3()
			return
		# Locked: say exactly what is still missing, and only that (never optional machines or survivors).
		sfx.play("clue")
		var missing: Array = []
		if signals<_signals_needed():
			missing.append("•  "+str(level3.endpoint.needSignals) % [signals,_signals_needed()])
		if suppression_restored.size()<_suppression_total():
			missing.append("•  "+str(level3.endpoint.needSuppression) % [suppression_restored.size(),_suppression_total()])
		_show_modal(str(level3.endpoint.title),str(level3.endpoint.text)+"\n\nStill needed:\n"+"\n".join(missing),str(level3.endpoint.footer),"reading")
		return
	if thing.kind=="endpoint":
		if _level2_ready():
			_win_level2()
			return
		# Not ready: say exactly what is still missing, and only that.
		sfx.play("clue")
		var needs: Array = []
		if signals<_signals_needed():
			needs.append("•  "+str(level2.endpoint.needSignals) % [signals,_signals_needed()])
		if _maintenance_left()>0:
			needs.append("•  "+str(level2.endpoint.needMachines) % _maintenance_left())
		_show_modal(str(level2.endpoint.title),str(level2.endpoint.text)+"\n\nStill needed:\n"+"\n".join(needs),str(level2.endpoint.footer),"reading")
		return
	if thing.kind=="gate":
		if signals>=NEED_SIGNALS and _street_left()==0:
			_win()
		else:
			_show_modal("SERVICE ROAD EAST","Gather 14 signals and shut down the four hostile street security bots.\n\nSignals: %d / 14\nStreet bots remaining: %d\n\n%s" % [signals,_street_left(),thing.text],"E / Enter: close","reading")
		return
	var text: String = thing.text
	if thing.kind=="paper":
		var headline: int = next_headline
		next_headline=(next_headline+1)%data.headlines.size()
		text=data.headlines[headline]+"\n\nPress E here again for the next headline."
		if not headlines_read.has(str(headline)):
			headlines_read[str(headline)]=true; signals+=1
		if headlines_read.size()==data.headlines.size(): read_ids[key]=true
	elif not read_ids.has(key) and not thing.get("noSignal",false):
		read_ids[key]=true; signals+=1
	for mark in markers:
		# A Level 3 valve station's check means restored, not read, so it keeps it.
		mark.read_already=read_ids.has(mark.tag) or suppression_restored.has(mark.tag); mark.queue_redraw()
	sfx.play("clue")
	_update_hud()
	# Level 2 and 3 clues beyond the target still count as read (their markers get a check) but the tally stops at the target.
	var tally: String = "Signals gathered: %d / %d" % [mini(signals,_signals_needed()) if level>=2 else signals,_signals_needed()]
	if level==3 and signals>=_signals_needed():
		if _level3_ready():
			tally+="\n"+str(level3.endpoint.openNote)
		else:
			tally+="\nEnough evidence. The suppression network is still down: %d / %d restored." % [suppression_restored.size(),_suppression_total()]
	if level==4 and signals>=_signals_needed():
		tally+="\nThat's enough to make the case. Now find out who is in charge up here."
	if level==2 and signals>=_signals_needed():
		if _level2_ready():
			tally+="\nEnough to go on. The far side is open: head east."
		else:
			tally+="\nEnough to go on. The way forward is not open yet: %s still running." % _level2_missing()
	_show_modal(str(thing.title).to_upper(),text+"\n\n"+tally,"E / Enter: close   •   The game pauses while you read.","reading")
	if level==3: _check_level3_open()

func _level2_door_x(container_id: String) -> float:
	for thing in level2.places.seabed.things:
		if thing.kind=="door" and str(thing.target)==container_id: return float(thing.x)
	return 90.0

# ---------- AI Parts and crafting ----------

func _award_parts(amount: int, at: Vector2, message: String) -> void:
	parts+=amount
	var label: String = "+%d AI PART%s" % [amount,"" if amount==1 else "S"]
	sfx.play("salvage")
	_pickup_effect(at,label,Color("9fc8e8"))
	_notify(message+"   "+label)

func _fist_damage() -> int:
	return FIST_DAMAGE+(1 if upgrades.has("fists") else 0)+(1 if upgrades.has("fists_mk3") else 0)

func _pistol_bonus() -> int:
	return (1 if upgrades.has("pistol") else 0)+(1 if upgrades.has("pistol_mk3") else 0)

func _pistol_damage() -> int:
	return PISTOL_DAMAGE+_pistol_bonus()

func _marks(id: String) -> String:
	# "+" for Mk II, "++" for Mk III, so the HUD reads e.g. "FISTS+" or "PISTOL++ · 8".
	if upgrades.has(id+"_mk3"): return "++"
	return "+" if upgrades.has(id) else ""

func _has_smg() -> bool:
	return has_gun and upgrades.has("smg")

func _weapon_name(weapon_id: String) -> String:
	# The pistol is called the SMG once the conversion is fitted.
	if weapon_id=="pistol" and _has_smg(): return "SMG"
	return str(WEAPON_NAMES.get(weapon_id,weapon_id.capitalize()))

func _held_name() -> String:
	# What the player's drawing shows in hand: "smg" once the pistol is converted.
	return "smg" if weapon=="pistol" and _has_smg() else weapon

func _smg_damage() -> int:
	return maxi(1,_pistol_damage()-1)

func _weapon_label() -> String:
	if weapon=="pistol": return "%s%s · %d" % ["SMG" if _has_smg() else "PISTOL",_marks("pistol"),ammo]
	return "FISTS%s" % _marks("fists")

func _upgrade_summary() -> String:
	var names: Array = []
	for id in CRAFT:
		if upgrades.has(id): names.append(CRAFT[id].name)
	return ", ".join(names) if not names.is_empty() else "none"

func _tier(weapon_id: String) -> int:
	if upgrades.has(weapon_id+"_mk3"): return 3
	return 2 if upgrades.has(weapon_id) else 1

func _owns(weapon_id: String) -> bool:
	return _owned_weapons().has(weapon_id)

func _next_upgrade(weapon_id: String) -> String:
	# The next recipe on this weapon's line, or "" once it is maxed.
	if not upgrades.has(weapon_id): return weapon_id
	return "" if upgrades.has(weapon_id+"_mk3") else weapon_id+"_mk3"

func _upgrade_status(id: String) -> String:
	var info: Dictionary = CRAFT[id]
	if id=="emp":
		if emps>=MAX_EMPS: return "FULL (%d / %d)" % [emps,MAX_EMPS]
	elif id=="vest":
		if gear_owned.has("vest"): return "BUILT"
	elif upgrades.has(id): return "INSTALLED"
	elif level<int(info.get("min_level",1)):
		return "UNLOCKS AT THE RANGER FIELD BENCH (LEVEL 3)"
	elif info.has("weapon") and not _owns(str(info.weapon)):
		return "NO PISTOL CARRIED" if info.weapon=="pistol" else "WEAPON NOT FOUND"
	if parts>=int(info.cost): return "READY TO CRAFT"
	return "NEED %d MORE" % (int(info.cost)-parts)

func _recipe_details(id: String) -> String:
	var info: Dictionary = CRAFT[id]
	var lines: Array = []
	if info.has("weapon") and int(info.get("tier",1))>=2:
		var w: String = str(info.weapon)
		lines.append("%s   ·   Mk %s  →  Mk %s" % [WEAPON_NAMES[w].to_upper(),["I","II","III"][int(info.tier)-2],["I","II","III"][int(info.tier)-1]])
		# Earlier tiers on this line, so the panel shows what is already fitted.
		for other in CRAFT:
			var o: Dictionary = CRAFT[other]
			if o.get("weapon","")==w and int(o.get("tier",1))>=2 and int(o.get("tier",1))<int(info.tier) and upgrades.has(other):
				lines.append("%s   ·   INSTALLED" % str(o.name).to_upper())
	if id=="smg":
		lines.append("PISTOL  →  SMG   ·   hold L for about 9 rounds a second")
	lines.append("%s: %s" % [info.name,info.desc])
	if id=="smg":
		lines.append("Each round: %d damage (a pistol shot does %d). Pistol upgrades still count, Piercing Rounds too." % [_smg_damage(),_pistol_damage()])
	if info.has("from"):
		lines.append("Cost: %d AI Parts   •   %s: %s → %s" % [info.cost,info.stat,str(info.from),str(info.to)])
	else:
		lines.append("Cost: %d AI Parts   •   %s" % [info.cost,info.stat])
	lines.append("Status: "+_upgrade_status(id))
	return "\n".join(lines)

func _craft_rows() -> Array:
	# One row per weapon line (its next tier, or MAXED), then the SMG Conversion (shown once you carry the pistol,
	# craftable from Level 3), EMP charges and the Shock Vest.
	var rows: Array = []
	for w in WEAPON_ORDER:
		if not _owns(w): continue
		var next: String = _next_upgrade(w)
		if next=="":
			rows.append(["max_"+w,"%s   ·   MAXED" % WEAPON_NAMES[w],"%s is fully upgraded (Mk III). Nothing more to build on it." % WEAPON_NAMES[w]])
		else:
			rows.append([next,_recipe_label(next),_recipe_details(next)])
	if has_gun:
		rows.append(["smg",_recipe_label("smg"),_recipe_details("smg")])
	for id in ["emp","vest"]:
		rows.append([id,_recipe_label(id),_recipe_details(id)])
	return rows

func _recipe_label(id: String) -> String:
	var info: Dictionary = CRAFT[id]
	if id=="emp": return "Build EMP Charge   ·   2 AI Parts   (%d / %d)" % [emps,MAX_EMPS]
	if id=="vest" and gear_owned.has("vest"): return "Shock Vest   ·   BUILT"
	if upgrades.has(id): return "%s   ·   INSTALLED" % info.name
	if level<int(info.get("min_level",1)): return "%s   ·   unlocks in Level %d" % [info.name,int(info.min_level)]
	return "Craft %s   ·   %d AI Parts" % [info.name,info.cost]

func _show_crafting(focus: int = 0) -> void:
	# Buttons list what this bench can build; the panel shows cost, effect and status for the focused one.
	var options: Array = []
	for row in _craft_rows():
		options.append([row[1],_on_craft_pressed.bind(row[0]),row[2]])
	options.append(["Close",_close_bench,"Step away from the bench. Anything you built stays fitted for the rest of the game."])
	var header: String = "Salvaged AI Parts: %d" % parts
	var message: String = craft_message if craft_message!="" else "Upgrades last for the rest of the game. Crafting never uses ammo."
	_show_menu_panel("CRAFTING STATION",header,options,"↑ ↓ choose   •   Enter: craft   •   E / Esc: close","crafting",focus,message)

func _on_craft_pressed(id: String) -> void:
	# Deferred so the menu is not rebuilt while the pressed button is still emitting.
	call_deferred("_craft",id)

func _craft_row_index(id: String) -> int:
	var rows: Array = _craft_rows()
	for i in range(rows.size()):
		if rows[i][0]==id: return i
	# After an install the row now offers the next tier of the same weapon.
	var w: String = str(CRAFT.get(id,{}).get("weapon",""))
	for i in range(rows.size()):
		if w!="" and (str(rows[i][0])=="max_"+w or str(CRAFT.get(rows[i][0],{}).get("weapon",""))==w): return i
	return 0

func _craft(id: String) -> bool:
	if id.begins_with("max_"):
		craft_message="That weapon is already fully upgraded."
		sfx.play("switch"); _show_crafting(_craft_row_index(id)); return false
	var info: Dictionary = CRAFT[id]
	var cost: int = int(info.cost)
	var built: bool = false
	var weapon_id: String = str(info.get("weapon",""))
	if id=="emp" and emps>=MAX_EMPS:
		craft_message="You already carry %d EMP charges. Throw one with G first." % MAX_EMPS
	elif id=="vest" and gear_owned.has("vest"):
		craft_message="The Shock Vest is already built. Wear it from the Gear screen (Tab)."
	elif upgrades.has(id):
		craft_message="%s is already installed." % info.name
	elif weapon_id=="pistol" and not has_gun:
		# Without the pistol the upgrade would do nothing, so the parts are not spent on it.
		craft_message="NO PISTOL CARRIED. You left the city without it, so the %s would do nothing. Your AI Parts are untouched." % info.name
	elif weapon_id!="" and not _owns(weapon_id):
		craft_message="You haven't found the %s yet, so this would do nothing. Your AI Parts are untouched." % WEAPON_NAMES[weapon_id].to_lower()
	elif info.has("needs") and not upgrades.has(str(info.needs)):
		craft_message="Build %s first." % CRAFT[str(info.needs)].name
	elif level<int(info.get("min_level",1)):
		craft_message="The %s needs the ranger's tools at the Level 3 field bench. Keep your AI Parts until then." % info.name
	elif parts<cost:
		craft_message="Not enough AI Parts. %s needs %d (you have %d). Disable machines to salvage more." % [info.name,cost,parts]
	else:
		parts-=cost
		built=true
		bench_built=true
		match id:
			"emp":
				emps+=1
				craft_message="✓  EMP CHARGE BUILT. You carry %d / %d. Throw it with G." % [emps,MAX_EMPS]
			"vest":
				gear_owned["vest"]=true; gear_on["body"]="vest"; _dress_player()
				craft_message="✓  SHOCK VEST BUILT and worn. Swap gear any time with Tab."
			"smg":
				upgrades[id]=true
				craft_message="✓  SMG CONVERSION INSTALLED. Equip it with 2 or Q, then hold L for full auto."
				_unlock("smg")
				_dress_player()
			_:
				upgrades[id]=true
				craft_message="✓  %s INSTALLED. %s is now %s (was %s). Upgraded weapons show + in the top bar." % [str(info.name).to_upper(),info.stat,str(info.to),str(info.from)]
				_dress_player()
	sfx.play("craft" if built else "switch")
	# Refresh the top bar behind the menu (parts and the "+" marker); the menu then hides the other panels again.
	_update_hud()
	_show_crafting(_craft_row_index(id))
	if built:
		# A short green-white pulse on the panel confirms the install alongside the sound.
		menu_panel.modulate=Color(0.8,1.35,1.15)
		menu_panel.create_tween().tween_property(menu_panel,"modulate",Color.WHITE,0.45)
		if id!="emp":
			var icon: String = "vest" if id=="vest" else ("smg" if id=="smg" else weapon_id)
			var stars: int = _tier(weapon_id) if weapon_id!="" else 1
			var kicker: String = "NEW GEAR" if id=="vest" else ("PISTOL  →  SMG" if id=="smg" else "WEAPON UPGRADE")
			var title: String = str(info.name).to_upper()
			if weapon_id!="" and id!="smg": title="%s  —  MK %s" % [WEAPON_NAMES[weapon_id].to_upper(),["I","II","III"][stars-1]]
			var detail: String = "%s: %s → %s" % [info.stat,str(info.from),str(info.to)] if info.has("from") else str(info.desc)
			_showcase("forge",icon,kicker,title,detail,stars,Color("ffdb77") if stars>=3 else Color("7fd4c1"))
	return built

func _close_bench() -> void:
	_resume()
	if bench_built and is_instance_valid(player):
		# Walk away glowing from the bench.
		player.aura=1.8; player.aura_color=Color("ffdb77")
		sfx.play("reveal")
	bench_built=false

# ---------- Level 3 manual suppression stations ----------

func _suppression_total() -> int:
	return valve_stations.size()

func _station(tag: String):
	for station in valve_stations:
		if station.tag==tag: return station
	return null

func _show_valve(focus: int = 0) -> void:
	# The station's manual control panel: what the network claims, the real pressure, and three steps to run in
	# order. The game is frozen while it is open, like the crafting station.
	var station = _station(valve_open)
	if station==null: return
	var c: Dictionary = station.config
	var steps: Array = c.steps
	var lines: Array = [str(c.station)]
	var options: Array = []
	if suppression_restored.has(valve_open):
		lines.append("MANUAL FLOW: RESTORED ✓")
		lines.append("Local pressure: %d%%" % int(c.pressureAfter))
		lines.append("")
		# Right after restoring, the confirmation with the running count; on a later visit, what it now does.
		lines.append(valve_message if valve_message!="" else str(c.done))
	else:
		lines.append("AUTOMATIC ROUTING: ACTIVE")
		lines.append("Network reports: %s" % str(c.claim))
		lines.append("Local pressure: %d%%" % int(c.pressureBefore))
		lines.append("")
		# The step buttons are the checklist: each done step shows a check.
		for i in range(steps.size()):
			options.append(["%d · %s%s" % [i+1,steps[i],"   ✓" if i<valve_progress else ""],_on_valve_step.bind(i)])
		lines.append(valve_message if valve_message!="" else "Run the manual sequence in order: press 1, 2 and 3, or choose each step and press Enter.")
	options.append(["Close",_close_valve])
	_show_menu_panel("MANUAL CONTROL","\n".join(lines),options,"1 2 3 or ↑ ↓ + Enter: run a step   •   E / Esc: close","valve",focus)

func _on_valve_step(index: int) -> void:
	# Deferred so the panel is not rebuilt while the pressed button is still emitting.
	call_deferred("_valve_step",index)

func _valve_step(index: int) -> bool:
	# One step of the open station's sequence. The right next step advances it; any other step resets it with a
	# plain message and no harm. Returns true when this step finished restoring the station.
	if valve_open=="" or suppression_restored.has(valve_open): return false
	var c: Dictionary = _station(valve_open).config
	var restored_now: bool = false
	if index==valve_progress:
		valve_progress+=1
		sfx.play(["panel_key","valve_turn","pressure_build"][mini(index,2)],0.04)
		valve_message=str(c.stepNotes[index]) if index<c.stepNotes.size() else ""
		if valve_progress>=c.steps.size():
			_restore_station(valve_open)
			restored_now=true
	else:
		valve_progress=0
		valve_message="Manual sequence incomplete. Start again from step 1."
		sfx.play("switch")
	_update_hud()
	_show_valve(0 if restored_now else valve_progress)
	if restored_now:
		menu_panel.modulate=Color(0.8,1.35,1.1)
		menu_panel.create_tween().tween_property(menu_panel,"modulate",Color.WHITE,0.6)
	return restored_now

func _restore_station(tag: String) -> void:
	# The station goes green and feeds its own area only: listed fire strips go out, a listed riser gets real
	# pressure (no more bursts), listed burning trees are knocked down. Everything else in the forest is untouched.
	if suppression_restored.has(tag): return
	suppression_restored[tag]=true
	var station = _station(tag)
	station.restore()
	var c: Dictionary = station.config
	for x in c.get("douseFires",[]):
		for zone in fire_zones:
			if absf(zone.position.x-float(x))<1.0: zone.douse()
	for x in c.get("restoreRisers",[]):
		for pipe in forest_pipes:
			if absf(pipe.position.x-float(x))<1.0: pipe.restore()
	if forest_scene!=null:
		for x in c.get("douseTrees",[]):
			forest_scene.douse_tree(float(x))
	for mark in markers:
		if mark.tag==tag:
			mark.read_already=true; mark.queue_redraw()
	sfx.play("restore_chime")
	sfx.play("water_spray")
	valve_message="✓  RESTORED. "+str(c.done)+"\nSuppression restored: %d / %d" % [suppression_restored.size(),_suppression_total()]
	if _level3_ready(): valve_message+="\n"+str(level3.endpoint.openNote)
	_notify("Suppression restored: %d / %d. %s" % [suppression_restored.size(),_suppression_total(),str(c.done)])
	_check_level3_open()

func _level3_ready() -> bool:
	# The only two Level 3 requirements: enough signals and every manual station restored. Machines, survivors
	# and the clues beyond the target are optional.
	return level==3 and signals>=_signals_needed() and _suppression_total()>0 and suppression_restored.size()>=_suppression_total()

func _level3_missing() -> String:
	# Short list for the gate prompt, e.g. "2 signals, 1 station".
	var needs: Array = []
	var short: int = _signals_needed()-signals
	if short>0: needs.append("%d signal%s" % [short,"" if short==1 else "s"])
	var left: int = _suppression_total()-suppression_restored.size()
	if left>0: needs.append("%d station%s" % [left,"" if left==1 else "s"])
	return ", ".join(needs)

func _check_level3_open() -> void:
	# The first moment both requirements are met (from a clue or a station, in either order): the gatepost panel
	# goes green and a note says where to go. Plays once per run.
	if level3_open_announced or not _level3_ready(): return
	level3_open_announced=true
	if forest_scene!=null: forest_scene.gate_open=true
	_notify(str(level3.endpoint.openNote))
	note_timer=5.0

func _win_level3() -> void:
	# Same beat order as Levels 1 and 2: story, then results (R replays), then the next level's card.
	# Nothing is saved: Level 3 does not touch stars or scrap.
	if progress_written: return
	progress_written=true
	_finish_level()
	var findable: int = _place().things.filter(func(t): return t.kind=="clue").size()
	results_title=str(level3.results.title)
	results_text="Signals gathered: %d of %d   (%d required)\nSuppression restored: %d / %d\nThreats disabled: %d / %d   (optional)\nSurvivors found: %d / %d   (optional)\nTime: %d seconds   •   Hits taken: %d   •   Best combo: %d hits" % [signals,findable,_signals_needed(),suppression_restored.size(),_suppression_total(),_forest_threats_disabled(),forest_threats,survivors_met.size(),_civilian_lines().size(),int(elapsed),damage_taken,best_combo]
	results_footer=str(level3.results.footer)
	sfx.play("door")
	_show_paged(_pages_of(level3.ending),str(level3.ending.footer),"ending")

func _show_level4_tease() -> void:
	_show_card(str(level3.tease.kicker),str(level3.tease.title),str(level3.tease.subtitle),str(level3.tease.footer),"level4_tease")

func _close_valve() -> void:
	# Closing abandons a half-done sequence; a restored station stays restored.
	valve_open=""; valve_progress=0; valve_message=""
	_resume()
	# All three stations back on manual: OMNI argues, and Ranger Hollis answers on the radio.
	if level==3 and suppression_restored.size()>=_suppression_total() and level3.has("omniPages") and not story_seen.has("omni_argues"):
		story_seen["omni_argues"]=true
		_play_pages(level3.omniPages,Callable())

func _signals_needed() -> int:
	# Each level has its own target, from `signalsNeeded` in level2.json / level3.json (Level 3: 7, temporary).
	if level==4: return int(level4.get("signalsNeeded",6))
	if level==3: return int(level3.get("signalsNeeded",0))
	return int(level2.get("signalsNeeded",6)) if level==2 else NEED_SIGNALS

func _update_seabed(delta: float) -> void:
	for hazard in seabed_hazards:
		if state!="playing": return
		var feet: Vector2 = player.position
		var inside: bool = hazard.covers(feet)
		# Standing on a cracked floor (not mid-jump) is what sets it off.
		var changed: String = hazard.step(delta,hazard.kind=="crack" and inside and player.is_on_floor())
		var near: bool = absf(hazard.position.x-feet.x)<520
		if changed!="" and near:
			_hazard_changed(hazard,changed,inside)
		if hazard.kind=="crack" and hazard.state=="warning" and inside:
			shake=maxf(shake,1.6)
		if hazard.is_dangerous() and inside:
			if hazard.kind=="vent":
				_hurt(hazard.position.x,false,"Pipe burst! Wait for the hiss and the red glow to pass, then cross.",3.0,false)
			else:
				_hurt(hazard.position.x,false,"The seabed gave way. Jump clear as soon as it starts to shake.",3.0,false)

func _update_fires(delta: float) -> void:
	# Level 3 burning brush: steady and unblockable. `_hurt` grants the usual invulnerability,
	# so standing in it costs one heart at a time rather than killing outright.
	for zone in fire_zones:
		zone.step(delta)
		if state=="playing" and zone.covers(player.position) and not _wearing("ranger"):
			_hurt(zone.position.x,false,"Burning brush! Jump over the flames, or cross on a log above them.",2.0,false)

func _update_branches(delta: float) -> void:
	# Level 3 burning branches. The branch owns its timing; this turns its changes into sound, shake and damage.
	# A falling branch can strike once; once it is lying on the floor it burns like brush, one heart at a time.
	for branch in forest_branches:
		if state!="playing": return
		var feet: Vector2 = player.position
		var changed: String = branch.step(delta,feet)
		if changed=="warning":
			sfx.play("branch_crack",0.05)
			shake=maxf(shake,1.0)
			# The warning is mainly visual (shaking tree, falling embers, glowing landing spot); the text
			# never cuts off a speaker broadcast that is still showing.
			if note_timer<=0.5: _notify("A burning tree is cracking overhead. Get clear of the glowing spot!")
		if branch.strikes(feet):
			branch.resolved=true
			_hurt(branch.position.x,false,"Falling branch! When a tree shakes and drops embers, get clear of the glowing spot.",4.0)
		if changed=="burning":
			# Landed: any strike has already been checked, so this fall is finished.
			branch.resolved=true
			sfx.play("branch_impact",0.05)
			if absf(branch.position.x-feet.x)<520: shake=maxf(shake,3.0)
			_burst(branch.position+Vector2(0,-6),Color("ff9a3a"),10,16.0)
		elif branch.burns(feet) and not _wearing("ranger"):
			_hurt(branch.position.x,false,"Burning branch! Jump over it, or wait for it to burn out.",2.0,false)

func _update_pipes(delta: float) -> void:
	# Level 3 broken suppression risers: the Level 2 vent cycle with the forest's own sound and messages.
	for pipe in forest_pipes:
		if state!="playing": return
		var feet: Vector2 = player.position
		var changed: String = pipe.step(delta,false)
		var distance: float = absf(pipe.position.x-feet.x)
		if changed=="warning" and distance<520:
			sfx.play("bot_charge",0.04)
			if distance<300 and note_timer<=0.5: _notify("A suppression riser is building pressure. Stay clear until it vents.")
		elif changed=="burst" and distance<520:
			sfx.play("pipe_burst",0.05)
			shake=maxf(shake,1.2)
		if pipe.is_dangerous() and pipe.covers(feet):
			_hurt(pipe.position.x,false,"Scalded! The suppression line can't hold pressure. Wait for it to vent, then cross.",3.0,false)

func _update_broadcasts() -> void:
	# Each emergency speaker plays its recorded line once per run, when the player first walks within earshot.
	for speaker in _place().get("speakers",[]):
		var key: String = str(speaker.x)
		if broadcasts_heard.has(key) or absf(float(speaker.x)-player.position.x)>170: continue
		broadcasts_heard[key]=true
		sfx.play("switch")
		_notify(str(speaker.line))
		note_timer=5.0
	# Short environmental signs (a gauge, a valve tag, a status panel) read once each, when the player walks right
	# up to them. They never give signals, and never cut off a broadcast or other message still showing; the
	# panel's own label stays readable in the scene either way.
	for sign in _place().get("signs",[]):
		var key: String = str(sign.x)
		if signs_seen.has(key) or absf(float(sign.x)-player.position.x)>60 or note_timer>0.5: continue
		signs_seen[key]=true
		_notify(str(sign.line))
		note_timer=5.0

func _hazard_changed(hazard: Node2D, new_state: String, inside: bool) -> void:
	if hazard.kind=="vent":
		if new_state=="warning":
			sfx.play("bot_charge",0.04)
			_notify("A damaged pipe is hissing. Stay clear until it vents.")
		elif new_state=="burst":
			sfx.play("vent_burst",0.05)
			shake=maxf(shake,1.5)
	else:
		if new_state=="warning":
			sfx.play("crack_rumble")
			if inside: _notify("The ground is cracking. Jump clear!")
		elif new_state=="open":
			sfx.play("crack_collapse",0.04)
			shake=maxf(shake,3.0)
			_burst(hazard.position+Vector2(0,-4),Color("a38d6c"),8,14.0)

func _street_left() -> int:
	var count: int = 0
	for entry in guard_state.values():
		if entry.place=="street" and int(entry.hp)>0: count+=1
	return count

func _burst(at: Vector2, color: Color, rays: int, length: float) -> void:
	# Short-lived spark lines, using the same fade-out pattern as the pistol tracer.
	for i in range(rays):
		var angle: float = TAU*i/rays+randf()*0.4
		var direction: Vector2 = Vector2(cos(angle),sin(angle))
		var line: Line2D = Line2D.new()
		line.points=PackedVector2Array([at+direction*3,at+direction*(3+length)])
		line.width=1.5; line.default_color=color; line.z_index=6
		world.add_child(line)
		var tween: Tween = line.create_tween()
		tween.tween_property(line,"modulate:a",0.0,0.18)
		tween.tween_callback(line.queue_free)

func _pickup_effect(at: Vector2, text: String, color: Color) -> void:
	_burst(at,color,8,12.0)
	var label: Label = Label.new()
	label.text=text; label.z_index=6
	label.add_theme_font_size_override("font_size",12)
	label.add_theme_color_override("font_color",color)
	label.position=at+Vector2(-26,-34)
	world.add_child(label)
	var tween: Tween = label.create_tween().set_parallel(true)
	tween.tween_property(label,"position:y",label.position.y-26,0.7)
	tween.tween_property(label,"modulate:a",0.0,0.45).set_delay(0.25)
	tween.chain().tween_callback(label.queue_free)

func _flash_screen() -> void:
	if flash_tween: flash_tween.kill()
	screen_flash.color=Color("d8432f")
	screen_flash.modulate.a=0.28
	flash_tween=screen_flash.create_tween()
	flash_tween.tween_property(screen_flash,"modulate:a",0.0,0.3)

func _notify(text: String) -> void:
	note=text; note_timer=3.0

func _win() -> void:
	if progress_written: return
	progress_written=true
	_finish_level()
	var stars: int = 1+int(elapsed<=600)+int(damage_taken<=3)
	var earned: int = maxi(0,stars-best_stars)*25
	best_stars=maxi(best_stars,stars); saved_scrap+=earned
	var save_note: String = "Best result saved." if _write_save() else "Could not save progress on this device."
	# Results are saved above; the story beat is shown first, then the results panel.
	results_title="EMPTY CITY COMPLETE"
	results_text="%d / 3 STARS   •   +%d new scrap\nTime: %d seconds   •   Hits taken: %d   •   Best combo: %d hits\n\nStars: complete the arena; finish within 10 minutes; take at most 3 hits.\n%s" % [stars,earned,int(elapsed),damage_taken,best_combo,save_note]
	results_footer="Enter: continue   •   R: replay arena   •   Saved scrap: %d" % saved_scrap
	sfx.play("door")
	_show_paged(_pages_of(story.ending),"E / Enter: continue","ending")

func _win_level2() -> void:
	# Same beat order as Level 1: story, then results (R replays), then the next level's card.
	# Nothing is saved: Level 2 does not touch stars or scrap.
	if progress_written: return
	progress_written=true
	_finish_level()
	var total: int = _maintenance_total()
	# Optional machines are reported but never required.
	var sentries: int = 0
	var sentries_down: int = 0
	for entry in guard_state.values():
		if entry.get("kind","")=="sentry":
			sentries+=1
			if int(entry.hp)<=0: sentries_down+=1
	var drones_down: int = drone_state.values().filter(func(e): return int(e.hp)<=0).size()
	var findable: int = 0
	for id in level2.places:
		findable+=level2.places[id].things.filter(func(t): return t.kind=="clue").size()
	results_title=str(level2.results.title)
	results_text="Signals gathered: %d of %d   (%d required)\nMaintenance bots disabled: %d / %d\nOptional: industrial sentries %d / %d   •   drones %d / %d\nTime: %d seconds   •   Hits taken: %d   •   Best combo: %d hits" % [signals,findable,_signals_needed(),total-_maintenance_left(),total,sentries_down,sentries,drones_down,drone_state.size(),int(elapsed),damage_taken,best_combo]
	results_footer=str(level2.results.footer)
	sfx.play("door")
	var pages: Array = _pages_of(level2.ending)
	# Kai never stopped at Gus's boat: he catches up at the trench with the handwheel.
	if not gus_gave_wheel and level2.has("gusCatchUp"):
		pages.insert(pages.size()-1,level2.gusCatchUp)
		gus_gave_wheel=true
	_show_paged(pages,"E / Enter: continue","ending")

func _show_level3_tease() -> void:
	_show_card(str(level2.tease.kicker),str(level2.tease.title),str(level2.tease.subtitle),str(level2.tease.footer),"level3_tease")

func _show_results() -> void:
	# The first finished level asks for a leaderboard name. Scores are posted once, then the results show them
	# with their rank and any achievements unlocked during the level.
	if not pending_scores.is_empty():
		if player_name=="":
			_show_name_entry(_show_results,"NEW SCORE!","Enter a name for the leaderboards (up to 12 letters or numbers). You can change it any time from Leaderboards on the main menu.")
			return
		results_text+=_post_scores()
	_show_modal(results_title,results_text,results_footer+"   •   B: leaderboards","won")

# ---------- Menus, title cards and objectives (presentation only) ----------

func _show_main_menu() -> void:
	var record: String = "Best result: %d / 3 stars   •   Scrap: %d" % [best_stars,saved_scrap] if best_stars>0 else "No completed runs yet."
	record+="\nAchievements: %d / %d%s" % [achievements.size(),Achievements.LIST.size(),"   •   Playing as %s" % player_name if player_name!="" else ""]
	_show_menu_panel(GAME_TITLE.to_upper(),"The water is disappearing. The screens are not.\n"+_team_line(true)+"\n\n"+record,
		[["Start Game",_on_start_pressed],["Achievements",_show_achievements],["Leaderboards",_show_leaderboards.bind("menu","")],["Controls",_show_controls.bind("menu")],["Quit",_quit]],
		"↑ ↓ choose   •   Enter select   •   or click","menu")

func _on_start_pressed() -> void:
	state="loading"
	call_deferred("_start_game")

func _start_game() -> void:
	_reset_run()
	card_token+=1
	var token: int = card_token
	_show_card("LEVEL 1","EMPTY CITY","2060  •  Phase 3 in 4 days.\nThe water is going somewhere. Listen to what the city is trying to tell you, shut down the machines that guard its streets, and reach the east gate.","Enter: continue","title_card")
	get_tree().create_timer(4.5).timeout.connect(func():
		if token==card_token and state=="title_card":
			_end_title_card()
	)

func _on_level2_pressed() -> void:
	# Snapshot the Level 1 loadout now, before anything resets it.
	level2_carry=_carry_snapshot()
	state="loading"
	call_deferred("_start_level2")

func _start_level2() -> void:
	_reset_level2()
	card_token+=1
	var token: int = card_token
	_show_card(str(level2.card.kicker),str(level2.card.title),str(level2.card.subtitle),"Enter: continue","title_card")
	get_tree().create_timer(4.5).timeout.connect(func():
		if token==card_token and state=="title_card":
			_end_title_card()
	)

func _on_level3_pressed() -> void:
	# Snapshot the Level 2 loadout, crafted upgrades included, before anything resets it.
	level3_carry=_carry_snapshot()
	state="loading"
	call_deferred("_start_level3")

func _start_level3() -> void:
	_reset_level3()
	card_token+=1
	var token: int = card_token
	_show_card(str(level3.card.kicker),str(level3.card.title),str(level3.card.subtitle),"Enter: continue","title_card")
	get_tree().create_timer(4.5).timeout.connect(func():
		if token==card_token and state=="title_card":
			_end_title_card()
	)

func _end_title_card() -> void:
	if state!="title_card": return
	_show_intro()

func _show_pause() -> void:
	if level==4:
		var carried4: String = _weapon_label()+(("   •   Pistol carried: %d rounds" % ammo) if has_gun and weapon!="pistol" else "")
		var options4: Array = [["Resume",_resume],["Controls",_show_controls.bind("paused")]]
		if not l4_checkpoint.is_empty():
			options4.append(["Retry from the %s" % ("Core" if str(l4_checkpoint.place)=="core" else "Intake"),_retry_checkpoint])
		options4.append_array([["Restart Level",_restart_level],["Return to Main Menu",_return_to_menu]])
		_show_menu_panel("PAUSED","Level 4 · The AI Facility\n%s.\nSignals %d / %d   •   Alarms raised: %d   •   Silent takedowns: %d\n\nQ · Switch weapon   •   Equipped: %s\nAI Parts: %d   •   Upgrades: %s" % [str(level4.objectiveTask),mini(signals,_signals_needed()),_signals_needed(),alarms_raised,takedowns,carried4,parts,_upgrade_summary()],
			options4,"Esc: resume   •   Tab: gear","paused")
		menu_body.text+=_pause_extra()
		return
	if level==3:
		var carried: String = _weapon_label()+(("   •   Pistol carried: %d rounds" % ammo) if has_gun and weapon=="fists" else "")
		_show_menu_panel("PAUSED","Level 3 · The Burning Forest\n%s.\nSignals %d / %d   •   Suppression restored %d / %d\nThreats disabled: %d / %d (optional)   •   Survivors found: %d / %d\n\nQ · Switch weapon   •   Equipped: %s\nAI Parts: %d   •   Upgrades: %s" % [str(level3.objectiveTask),mini(signals,_signals_needed()),_signals_needed(),suppression_restored.size(),_suppression_total(),_forest_threats_disabled(),forest_threats,survivors_met.size(),_civilian_lines().size(),carried,parts,_upgrade_summary()],
			[["Resume",_resume],["Controls",_show_controls.bind("paused")],["Restart Level",_restart_level],["Return to Main Menu",_return_to_menu]],
			"Esc: resume   •   Tab: gear","paused")
		menu_body.text+=_pause_extra()
		return
	if level==2:
		var weapon_name: String = _weapon_label()+" rounds" if weapon=="pistol" else (_weapon_label()+"   •   Pistol carried: %d rounds" % ammo if has_gun else _weapon_label())
		_show_menu_panel("PAUSED","Level 2 · The Dried Ocean\n%s.\nSignals %d / %d   •   Maintenance bots left: %d\n\nQ · Switch weapon   •   Equipped: %s\nAI Parts: %d   •   Upgrades: %s" % [str(level2.objective),mini(signals,_signals_needed()),_signals_needed(),_maintenance_left(),weapon_name,parts,_upgrade_summary()],
			[["Resume",_resume],["Controls",_show_controls.bind("paused")],["Restart Level",_restart_level],["Return to Main Menu",_return_to_menu]],
			"Esc: resume   •   Tab: gear","paused")
		menu_body.text+=_pause_extra()
		return
	var body: String = "Signals %d / %d   •   Street security bots left: %d   •   Then the east gate.\n\nQ · Switch weapon   •   Equipped: %s   •   AI Parts: %d\n\nYellow ! and a red eye mark a bot about to strike. Jump the robotaxis, leave drone beams, and use interiors as shelter." % [signals,NEED_SIGNALS,_street_left(),"PISTOL" if weapon=="pistol" else "FISTS",parts]
	_show_menu_panel("PAUSED",body+_pause_extra(),
		[["Resume",_resume],["Controls",_show_controls.bind("paused")],["Restart Level",_restart_level],["Return to Main Menu",_return_to_menu]],
		"Esc: resume   •   Tab: gear","paused")

func _resume() -> void:
	menu_return_focus=-1
	_hide_overlays()
	modal.visible=false
	if showcase!=null and showcase.visible: showcase.finish()
	state="playing"

func _restart_level() -> void:
	# Same path as Retry after defeat: a fresh run straight into play.
	state="loading"
	call_deferred({1:"_reset_run",2:"_reset_level2",3:"_reset_level3",4:"_reset_level4"}[level])

func _return_to_menu() -> void:
	state="loading"
	call_deferred("_go_to_menu")

func _go_to_menu() -> void:
	_reset_run()
	_show_main_menu()

func _quit() -> void:
	get_tree().quit()

func _show_controls(back: String) -> void:
	controls_return=back
	_show_modal("CONTROLS",CONTROLS_TEXT,"Esc / Enter: back","controls")
	dim.visible=true

func _close_controls() -> void:
	if controls_return=="paused":
		_show_pause()
	else:
		_show_main_menu()

func _show_tease() -> void:
	_show_card("LEVEL 2","THE DRIED OCEAN","Phase 3 in 3 days. Follow the water to where the sea used to be.","Enter: start Level 2   •   Esc: main menu   •   R: replay Level 1","tease")

func _enter_overlay(mode: String) -> void:
	_hide_overlays()
	modal.visible=false; bottom.visible=false; objective_panel.visible=false
	shake=0
	if is_instance_valid(camera): camera.offset=Vector2.ZERO
	state=mode
	dim.visible=true

func _hide_overlays() -> void:
	if dim == null: return
	dim.visible=false; menu_panel.visible=false; card.visible=false
	if wide_panel!=null: wide_panel.visible=false
	if valve_ui!=null: valve_ui.visible=false
	if is_instance_valid(loadout_preview):
		loadout_preview.queue_free(); loadout_preview=null

func _show_menu_panel(title: String, body: String, options: Array, footer: String, mode: String, focus: int = 0, message: String = "") -> void:
	# An option may carry a third entry, its details: the body then shows `body`, the focused option's details
	# and `message`, and updates as focus moves (crafting and gear screens).
	_enter_overlay(mode)
	menu_title.text=title
	menu_hint.text=footer
	for child in menu_buttons.get_children():
		menu_buttons.remove_child(child); child.queue_free()
	var compact: bool = options.size()>5
	var focus_index: int = clampi(focus,0,options.size()-1)
	menu_focus=focus_index
	for i in range(options.size()):
		var option: Array = options[i]
		var button: Button = _menu_button(option[0],option[1])
		if compact:
			button.custom_minimum_size=Vector2(0,31)
			button.add_theme_font_size_override("font_size",15)
		if option.size()>2:
			button.focus_entered.connect(_show_menu_details.bind(body,str(option[2]),message))
		button.focus_entered.connect(func(): menu_focus=i)
		menu_buttons.add_child(button)
	if focus_index>=0 and options[focus_index].size()>2:
		_show_menu_details(body,str(options[focus_index][2]),message)
	else:
		menu_body.text=body if message=="" else body+"\n\n"+message
	menu_body.visible=menu_body.text!=""
	menu_buttons.add_theme_constant_override("separation",5 if compact else 8)
	menu_panel.visible=true
	var width: float = 560.0 if mode in ["crafting","loadout"] else 460.0
	# Taller panels (crafting, valves, gear) start higher to stay on screen; the gear screen sits left of the preview.
	menu_panel.position=Vector2(70 if mode=="loadout" else 480-width/2.0,30 if mode in ["crafting","loadout"] else (64 if mode in ["valve","menu"] else 110))
	# Shrink-wrap to the new content (the pause menu is shorter than the main menu).
	menu_panel.set_deferred("size",Vector2(width,0))
	call_deferred("_focus_menu_button",menu_buttons.get_child(focus_index))

func _show_menu_details(header: String, details: String, message: String) -> void:
	var parts_list: Array = [header,details]
	if message!="": parts_list.append(message)
	menu_body.text="\n\n".join(parts_list.filter(func(t): return t!=""))

func _focus_menu_button(button) -> void:
	# The menu may have been rebuilt or hidden before this deferred call ran.
	if is_instance_valid(button) and button.is_visible_in_tree() and not button.is_queued_for_deletion():
		button.grab_focus()

func _menu_button(text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text=text
	button.alignment=HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size=Vector2(0,40)
	button.add_theme_font_size_override("font_size",18)
	button.add_theme_color_override("font_color",Color("d8d0b9"))
	for color_name in ["font_hover_color","font_focus_color","font_pressed_color"]:
		button.add_theme_color_override(color_name,Color("7fd4c1"))
	for style_name in ["normal","hover","focus","pressed"]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color=Color("1b1e1d") if style_name=="normal" else Color("24302b")
		style.border_color=Color("7fd4c1") if style_name!="normal" else Color("4a4a3c")
		style.set_border_width_all(1)
		style.content_margin_left=16; style.content_margin_right=16
		button.add_theme_stylebox_override(style_name,style)
	button.pressed.connect(action)
	return button

func _show_card(kicker: String, title: String, subtitle: String, footer: String, mode: String) -> void:
	_enter_overlay(mode)
	card_kicker.text=kicker; card_title.text=title; card_sub.text=subtitle; card_hint.text=footer
	card.visible=true
	card.modulate.a=0.0
	card.create_tween().tween_property(card,"modulate:a",1.0,0.6)

func _update_objectives() -> void:
	# Shown for a few seconds at the start of a run and whenever progress changes.
	if level==4:
		var key4: String = "%d/%d/%s/%s" % [signals,alarms_raised,str(dad_talked),str(boss_done)]
		if key4!=objective_key:
			if objective_key!="": objective_timer=maxf(objective_timer,4.0)
			objective_key=key4
		var need4: int = _signals_needed()
		var valve_shut: bool = valve_turns>=_valve_total()
		objective_text.text="%s\n%s  Signals   %d / %d\n%s  Find out who is running Pipeline 7\n%s  Shut Pipeline 7 down by hand\n·  Alarms raised   %d   (the fewer the better)" % [str(level4.objectiveTitle),"✓" if signals>=need4 else "•",mini(signals,need4),need4,"✓" if dad_talked else "•","✓" if valve_shut else "•",alarms_raised]
		objective_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		objective_panel.visible=state=="playing" and objective_timer>0
		objective_panel.modulate.a=clampf(objective_timer/0.5,0.0,1.0)
		return
	if level==3:
		# Objective lines from level3.json; the signal target has no completion requirement attached yet.
		var key3: String = "%d/%d/%d" % [signals,_forest_threats_disabled(),suppression_restored.size()]
		if key3!=objective_key:
			if objective_key!="": objective_timer=maxf(objective_timer,4.0)
			objective_key=key3
		var need3: int = _signals_needed()
		var cleared: bool = forest_threats>0 and _forest_threats_disabled()==forest_threats
		var pumped: bool = _suppression_total()>0 and suppression_restored.size()==_suppression_total()
		var open3: bool = _level3_ready()
		# Signals and suppression open the far side; the threats line is information only.
		objective_text.text="%s\n%s  Signals   %d / %d\n%s  Suppression restored   %d / %d\n%s  Reach the far side%s\n%s  Threats disabled   %d / %d   (optional)" % [str(level3.objectiveTitle),"✓" if signals>=need3 else "•",mini(signals,need3),need3,"✓" if pumped else "•",suppression_restored.size(),_suppression_total(),"→" if open3 else "•","   (open)" if open3 else "","✓" if cleared else "·",_forest_threats_disabled(),forest_threats]
		objective_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		objective_panel.visible=state=="playing" and objective_timer>0
		objective_panel.modulate.a=clampf(objective_timer/0.5,0.0,1.0)
		return
	if level==2:
		var need: int = _signals_needed()
		var machines: int = _maintenance_left()
		var progress: String = "%d/%d" % [signals,machines]
		if progress!=objective_key:
			if objective_key!="": objective_timer=maxf(objective_timer,4.0)
			objective_key=progress
		var open: bool = _level2_ready()
		# The header is the explore goal; the three lines below are the checklist that opens the far side.
		objective_text.text="EXPLORE THE DRIED SEABED\n%s  Gather signals   %d / %d\n%s  Disable maintenance bots   %d left\n%s  Reach the far side%s" % ["✓" if signals>=need else "•",mini(signals,need),need,"✓" if machines==0 else "•",machines,"→" if open else "•","   (open)" if open else ""]
		objective_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		objective_panel.visible=state=="playing" and objective_timer>0
		objective_panel.modulate.a=clampf(objective_timer/0.5,0.0,1.0)
		return
	objective_text.autowrap_mode=TextServer.AUTOWRAP_OFF
	var left: int = _street_left()
	var key: String = "%d/%d" % [signals,left]
	if key!=objective_key:
		if objective_key!="": objective_timer=maxf(objective_timer,4.0)
		objective_key=key
	var signals_done: bool = signals>=NEED_SIGNALS
	var bots_done: bool = left==0
	var gate_open: bool = signals_done and bots_done
	objective_text.text="OBJECTIVES\n%s  Gather signals   %d / %d\n%s  Shut down street security bots   %d left\n%s  Reach the east gate%s" % [
		"✓" if signals_done else "•",mini(signals,NEED_SIGNALS),NEED_SIGNALS,
		"✓" if bots_done else "•",left,
		"→" if gate_open else "•","   (open)" if gate_open else ""]
	objective_panel.visible=state=="playing" and objective_timer>0
	objective_panel.modulate.a=clampf(objective_timer/0.5,0.0,1.0)

func _load_progress() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if saved is Dictionary:
			best_stars=clampi(int(saved.get("best_stars",0)),0,3)
			saved_scrap=maxi(0,int(saved.get("scrap",0)))
			var saved_style = saved.get("style",{})
			if saved_style is Dictionary:
				style["coat"]=clampi(int(saved_style.get("coat",0)),0,COAT_COLORS.size()-1)
				style["scarf"]=clampi(int(saved_style.get("scarf",0)),0,SCARF_COLORS.size()-1)
				style["bandana"]=clampi(int(saved_style.get("bandana",0)),0,BANDANA_COLORS.size()-1)
			var saved_achievements = saved.get("achievements",{})
			if saved_achievements is Dictionary:
				for id in saved_achievements:
					if Achievements.ids().has(str(id)): achievements[str(id)]=true
			var saved_life = saved.get("lifetime",{})
			if saved_life is Dictionary: lifetime["fetches"]=maxi(0,int(saved_life.get("fetches",0)))
			if str(saved.get("name","")).strip_edges()!="": player_name=Leaderboard.clean_name(str(saved.name))
			# A color whose achievement is not in this save goes back to the default.
			for kind in ["coat","scarf","bandana"]:
				if not _style_ok(kind,int(style[kind])): style[kind]=0

func _build_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	# Added first so the HUD and panels draw above the hurt flash.
	screen_flash=ColorRect.new()
	screen_flash.size=Vector2(960,600); screen_flash.color=Color("d8432f")
	screen_flash.modulate.a=0.0; screen_flash.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(screen_flash)
	var top: ColorRect = ColorRect.new()
	top.color=Color("1b1e1d"); top.size=Vector2(960,66)
	top.mouse_filter=Control.MOUSE_FILTER_IGNORE; layer.add_child(top)
	hud=_label(layer,Vector2(18,9),Vector2(930,24),18,Color("e4dbc5"))
	objective=_label(layer,Vector2(18,36),Vector2(930,22),13,Color("a9b7aa"))
	var strip: ColorRect = ColorRect.new()
	strip.position=Vector2(0,549); strip.size=Vector2(960,51); strip.color=Color("1b1e1d")
	strip.mouse_filter=Control.MOUSE_FILTER_IGNORE; layer.add_child(strip)
	hint=_label(layer,Vector2(18,558),Vector2(924,36),14,Color("d8d0b9"))
	bottom=_panel(layer,Vector2(18,465),Vector2(924,72))
	bottom_text=Label.new(); bottom_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	bottom_text.add_theme_font_size_override("font_size",14); bottom.add_child(bottom_text)
	# Compact objective box under the HUD; it hides itself after a few seconds.
	objective_panel=_panel(layer,Vector2(652,74),Vector2(290,0))
	var objective_style: StyleBoxFlat = objective_panel.get_theme_stylebox("panel")
	objective_style.content_margin_left=12; objective_style.content_margin_right=12
	objective_style.content_margin_top=8; objective_style.content_margin_bottom=8
	objective_style.bg_color=Color(0.125,0.145,0.13,0.88)
	objective_text=Label.new()
	objective_text.add_theme_font_size_override("font_size",13)
	objective_text.add_theme_color_override("font_color",Color("d8d0b9"))
	objective_panel.add_child(objective_text)
	objective_panel.visible=false
	# Dims the frozen level behind menus, title cards and the controls screen.
	dim=ColorRect.new()
	dim.size=Vector2(960,600); dim.color=Color(0.05,0.06,0.06,0.82)
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE; dim.visible=false
	layer.add_child(dim)
	modal=_panel(layer,Vector2(125,95),Vector2(710,420))
	var column: VBoxContainer = VBoxContainer.new(); column.add_theme_constant_override("separation",16)
	modal.add_child(column)
	modal_title=Label.new(); modal_title.add_theme_font_size_override("font_size",25)
	modal_title.add_theme_color_override("font_color",Color("e5d2a8")); column.add_child(modal_title)
	modal_body=Label.new(); modal_body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	modal_body.add_theme_font_size_override("font_size",17); modal_body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	column.add_child(modal_body)
	modal_hint=Label.new(); modal_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	modal_hint.add_theme_font_size_override("font_size",13)
	modal_hint.add_theme_color_override("font_color",Color("8dcab8")); column.add_child(modal_hint)
	menu_panel=_panel(layer,Vector2(250,110),Vector2(460,0))
	var menu_column: VBoxContainer = VBoxContainer.new(); menu_column.add_theme_constant_override("separation",14)
	menu_panel.add_child(menu_column)
	menu_title=Label.new(); menu_title.add_theme_font_size_override("font_size",34)
	menu_title.add_theme_color_override("font_color",Color("e5d2a8")); menu_column.add_child(menu_title)
	menu_body=Label.new(); menu_body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	menu_body.add_theme_font_size_override("font_size",14)
	menu_body.add_theme_color_override("font_color",Color("a9b7aa")); menu_column.add_child(menu_body)
	menu_buttons=VBoxContainer.new(); menu_buttons.add_theme_constant_override("separation",8)
	menu_column.add_child(menu_buttons)
	menu_hint=Label.new(); menu_hint.add_theme_font_size_override("font_size",12)
	menu_hint.add_theme_color_override("font_color",Color("8dcab8")); menu_column.add_child(menu_hint)
	menu_panel.visible=false
	card=VBoxContainer.new()
	card.position=Vector2(160,170); card.size=Vector2(640,260)
	card.add_theme_constant_override("separation",12)
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(card)
	card_kicker=_card_label(16,Color("7fd4c1"))
	card_title=_card_label(46,Color("e5d2a8"))
	var rule: ColorRect = ColorRect.new()
	rule.color=Color("736b50"); rule.custom_minimum_size=Vector2(160,1)
	rule.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	card.add_child(rule)
	card_sub=_card_label(16,Color("d8d0b9"))
	card_sub.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	card_hint=_card_label(12,Color("8dcab8"))
	card.visible=false
	# Level 4's master valve screen: a full-screen wheel, shown only in state "mastervalve".
	valve_ui=ValveWheel.new()
	valve_ui.visible=false
	layer.add_child(valve_ui)
	ui_layer=layer
	# Combat HUD goes under the menus (added before them would hide it behind the dim, so it hides itself instead);
	# the upgrade showcase goes on top of everything.
	combat_hud=CombatHud.new()
	combat_hud.game=self
	combat_hud.visible=false
	layer.add_child(combat_hud)
	layer.move_child(combat_hud,dim.get_index())
	showcase=UpgradeShow.new()
	showcase.sfx=sfx
	showcase.finished.connect(_on_showcase_finished)
	layer.add_child(showcase)
	# Achievements and Leaderboards: one wide panel, rebuilt for each screen.
	wide_panel=_panel(layer,Vector2(30,22),Vector2(900,0))
	wide_column=VBoxContainer.new(); wide_column.add_theme_constant_override("separation",10)
	wide_panel.add_child(wide_column)
	wide_panel.visible=false
	# Achievement pop-up, above everything (even the upgrade showcase).
	toast=_panel(layer,Vector2(590,74),Vector2(352,0))
	var toast_style: StyleBoxFlat = toast.get_theme_stylebox("panel")
	toast_style.bg_color=Color(0.1,0.11,0.1,0.95); toast_style.border_color=Color("ffdb77")
	toast_style.content_margin_top=10; toast_style.content_margin_bottom=10
	var toast_column: VBoxContainer = VBoxContainer.new(); toast_column.add_theme_constant_override("separation",2)
	toast.add_child(toast_column)
	var toast_kicker: Label = Label.new(); toast_kicker.text="★  ACHIEVEMENT UNLOCKED"
	toast_kicker.add_theme_font_size_override("font_size",12); toast_kicker.add_theme_color_override("font_color",Color("ffdb77"))
	toast_column.add_child(toast_kicker)
	toast_name=Label.new(); toast_name.add_theme_font_size_override("font_size",19); toast_name.add_theme_color_override("font_color",Color("f1e6c8"))
	toast_column.add_child(toast_name)
	toast_reward=Label.new(); toast_reward.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	toast_reward.custom_minimum_size=Vector2(312,0)
	toast_reward.add_theme_font_size_override("font_size",13); toast_reward.add_theme_color_override("font_color",Color("8dcab8"))
	toast_column.add_child(toast_reward)
	toast.mouse_filter=Control.MOUSE_FILTER_IGNORE
	toast.visible=false

func _card_label(font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	card.add_child(label)
	return label

func _label(parent: Node, at: Vector2, size: Vector2, font_size: int, color: Color) -> Label:
	var label: Label = Label.new(); label.position=at; label.size=size
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color); parent.add_child(label)
	return label

func _panel(parent: Node, at: Vector2, size: Vector2) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new(); panel.position=at; panel.size=size
	var style: StyleBoxFlat = StyleBoxFlat.new(); style.bg_color=Color("202521")
	style.border_color=Color("736b50"); style.set_border_width_all(1)
	style.content_margin_left=20; style.content_margin_right=20
	style.content_margin_top=16; style.content_margin_bottom=16
	panel.add_theme_stylebox_override("panel",style); parent.add_child(panel)
	return panel

func _show_modal(title: String, text: String, footer: String, mode: String) -> void:
	modal_pages=[]
	state=mode; modal_title.text=title; modal_body.text=text; modal_hint.text=footer
	# The controls list is long, so it uses a smaller size than story text.
	var long_results: bool = mode=="won" and text.count("\n")>=9
	modal_body.add_theme_font_size_override("font_size",14 if mode=="controls" else (15 if long_results else 17))
	_hide_overlays()
	objective_panel.visible=false
	shake=0
	if is_instance_valid(camera): camera.offset=Vector2.ZERO
	bottom.visible=false
	modal.visible=true

func _update_hud() -> void:
	var weapon_text: String = _weapon_label()
	if level==4:
		hud.text="THE AI FACILITY   |   Health %d/%d   |   Guard %d%%   |   Signals %d/%d   |   AI Parts %d   |   %s" % [health,_max_health(),int(stamina),mini(signals,_signals_needed()),_signals_needed(),parts,weapon_text]
		objective.text="%s   •   %s" % [str(_place().name).to_upper(),_level4_step()]
		hint.text=HINT_TEXT_L4
	elif level==3:
		hud.text="THE BURNING FOREST   |   Health %d/%d   |   Guard %d%%   |   Signals %d/%d   |   AI Parts %d   |   %s" % [health,_max_health(),int(stamina),mini(signals,_signals_needed()),_signals_needed(),parts,weapon_text]
		objective.text="%s   •   %s" % [str(_place().name).to_upper(),str(level3.endpoint.openNote) if _level3_ready() else str(level3.objective)]
		hint.text=HINT_TEXT
	elif level==2:
		hud.text="THE DRIED OCEAN   |   Health %d/%d   |   Guard %d%%   |   Signals %d/%d   |   AI Parts %d   |   %s" % [health,_max_health(),int(stamina),mini(signals,_signals_needed()),_signals_needed(),parts,weapon_text]
		objective.text="%s   •   Maintenance bots: %d left   •   %s" % [str(_place().name).to_upper(),_maintenance_left(),_level2_next_step()]
		hint.text=HINT_TEXT
	else:
		_update_level1_hud(weapon_text)
	_update_objectives()
	bottom.visible=note_timer>0 or not nearest.is_empty()
	if note_timer>0:
		bottom_text.text=note
	elif not nearest.is_empty():
		bottom_text.text=_prompt_text()

func _update_level1_hud(weapon_text: String) -> void:
	hud.text="DRY CITY   |   Health %d/%d   |   Guard %d%%   |   Signals %d/14   |   AI Parts %d   |   %s" % [health,_max_health(),int(stamina),signals,parts,weapon_text]
	objective.text="%s   •   Security bots: %d left   •   Reservoir: 9%%   •   Best: %d/3 stars" % [str(data.places[place_id].name).to_upper(),_street_left(),best_stars]
	hint.text=HINT_TEXT

# ---------- Loadout: weapons owned, gear, style and carry-over ----------

func _owned_weapons() -> Array:
	var list: Array = ["fists"]
	if has_gun: list.append("pistol")
	return list

func _is_melee() -> bool:
	return weapon=="fists"

func _wearing(id: String) -> bool:
	return gear_on.values().has(id)

func _max_health() -> int:
	return 6+(1 if _wearing("hardhat") else 0)

func _carry_snapshot() -> Dictionary:
	# Everything that crosses into the next level. Restart Level replays that level from this same snapshot.
	return {"has_gun":has_gun,"ammo":ammo,"parts":parts,"upgrades":upgrades.duplicate(),
		"emps":emps,"gear_owned":gear_owned.duplicate(),
		"gear_on":gear_on.duplicate(),"dog":dog_joined,"dog_gear":dog_gear.duplicate()}

func _apply_carry(c: Dictionary) -> void:
	# An empty dictionary is a brand-new game: fists, cap, hoodie, sneakers and no companion.
	emps=int(c.get("emps",0))
	gear_owned={"cap":true,"hoodie":true,"sneakers":true}
	for id in c.get("gear_owned",{}): gear_owned[str(id)]=true
	# Gear unlocked by achievements is in your kit from the start of every game.
	for id in GEAR:
		if GEAR[id].has("unlock") and achievements.has(str(GEAR[id].unlock)): gear_owned[id]=true
	gear_on={"head":"cap","body":"hoodie","feet":"sneakers"}
	var worn: Dictionary = c.get("gear_on",{})
	for slot in SLOTS:
		if worn.has(slot) and gear_owned.has(str(worn[slot])): gear_on[slot]=str(worn[slot])
	dog_joined=bool(c.get("dog",false))
	dog_gear=c.get("dog_gear",{}).duplicate()
	if c.has("upgrades"): upgrades=c.upgrades.duplicate()
	health=_max_health()

func _dress_player() -> void:
	# Copies gear, colors and weapon tiers onto the player's drawing (and Scout's bandana and dog gear).
	if is_instance_valid(player): _dress(player)
	health=mini(health,_max_health())
	if is_instance_valid(dog):
		dog.collar=dog_gear.has("collar"); dog.hivis=dog_gear.has("hivis")
		dog.bandana=Color(str(BANDANA_COLORS[int(style.bandana)][1]))

func _dress(actor: Node) -> void:
	actor.hat=str(gear_on.get("head","cap")); actor.outfit=str(gear_on.get("body","hoodie")); actor.boots=str(gear_on.get("feet","sneakers"))
	actor.coat_color=Color(str(COAT_COLORS[int(style.coat)][1]))
	var scarf_hex: String = str(SCARF_COLORS[int(style.scarf)][1])
	actor.scarf=Color(scarf_hex) if scarf_hex!="" else Color(0,0,0,0)
	actor.held=_held_name()
	actor.armed=weapon=="pistol"
	actor.set_meta("knuckles",_tier("fists"))

func _extra_label(e: Dictionary) -> String:
	match str(e.kind):
		"gear": return str(GEAR[str(e.item)].name).to_upper()
		"emp": return "EMP CHARGE" if int(e.get("amount",1))==1 else "%d EMP CHARGES" % int(e.amount)
		"parts": return "SCRAP +1" if str(e.get("item",""))=="scrap" else "+%d AI PARTS" % int(e.get("amount",1))
		"cache_med": return "MEDKIT"
		"dogear": return str(DOG_GEAR[str(e.item)]).to_upper()
	return ""

func _spawn_extras() -> void:
	for key in extras:
		var e: Dictionary = extras[key]
		if e.taken or str(e.place)!=place_id: continue
		if e.kind=="gear" and gear_owned.has(str(e.item)): continue
		_spawn_extra(key)

func _spawn_extra(key: String) -> void:
	var e: Dictionary = extras[key]
	var prop = Prop.new()
	prop.kind=str(e.kind); prop.item=str(e.item); prop.tag=key; prop.amount=int(e.get("amount",1))
	prop.label_text=_extra_label(e)
	prop.position=Vector2(float(e.x),float(e.get("y",383)))
	world.add_child(prop)
	supplies.append(prop)

func _collect_extra(prop: Node2D, by_dog: bool) -> bool:
	# Weapons and gear are always picked up by hand (they get the full reveal); Scout fetches the rest.
	var amount: int = int(prop.amount)
	var lead: String = "Scout fetched it. " if by_dog else ""
	match str(prop.kind):
		"emp":
			if emps>=MAX_EMPS:
				if not by_dog and note_timer<=0.5: _notify("You already carry %d EMP charges. Throw one with G first." % MAX_EMPS)
				return false
			emps=mini(MAX_EMPS,emps+amount)
			sfx.play("ammo")
			_pickup_effect(prop.position,"+%d EMP" % amount,Color("9fc8e8"))
			_notify(lead+"EMP charge collected (%d / %d). Throw it with G at a group of machines." % [emps,MAX_EMPS])
		"parts":
			_award_parts(amount,prop.position,lead+("Scrap from a wrecked machine." if str(prop.item)=="scrap" else "Buried salvage."))
			if by_dog and str(prop.item)=="scrap": _count_fetch()
		"cache_med":
			if health>=_max_health(): return false
			health=mini(_max_health(),health+amount)
			sfx.play("health")
			_pickup_effect(prop.position,"+HEALTH",Color("7fd4c1"))
			_notify(lead+"Buried first-aid kit. Health restored.")
		"gear":
			if by_dog: return false
			_grant_gear(str(prop.item),false)
		"dogear":
			if by_dog: return false
			dog_gear[str(prop.item)]=true
			_dress_player()
			_showcase("reveal",str(prop.item),"GEAR FOR SCOUT",str(DOG_GEAR[str(prop.item)]).to_upper(),"When Scout grabs a machine to save you, the hold lasts 1.5 s longer." if prop.item=="collar" else "Scout bounces back twice as fast after a machine's hit, and is ready to rescue you again sooner.",1,Color("7fd4c1"))
	if extras.has(prop.tag): extras[prop.tag].taken=true
	supplies.erase(prop); prop.queue_free()
	return true

func _grant_gear(item: String, queue: bool) -> void:
	gear_owned[item]=true
	gear_on[str(GEAR[item].slot)]=item
	if item=="hardhat": health=mini(_max_health(),health+1)
	_dress_player()
	var args: Array = ["reveal",item,"NEW GEAR",str(GEAR[item].name).to_upper(),str(GEAR[item].desc)+"   Tab: change gear",1,Color("7fd4c1")]
	if queue: pending_show.append(args)
	else: _showcase.callv(args)

func _showcase(mode: String, icon: String, kicker: String, title: String, detail: String, stars: int, color: Color) -> void:
	# The full-screen reveal. In play it pauses the game; over the crafting bench it plays on top of the menu.
	if state in ["reading","intro"]:
		pending_show.append([mode,icon,kicker,title,detail,stars,color])
		return
	if state=="playing":
		state="showcase"
		bottom.visible=false; objective_panel.visible=false
	elif menu_panel.visible:
		# Over the bench: the menu steps aside so the forge has the whole screen, and comes back after.
		menu_return_focus=menu_focus
		menu_panel.visible=false
	showcase.play(mode,icon,kicker,title,detail,stars,color)

func _on_showcase_finished() -> void:
	if state=="showcase": state="playing"
	if menu_return_focus>=0:
		if state in ["crafting","loadout"] and not menu_panel.visible:
			menu_panel.visible=true
			if menu_return_focus<menu_buttons.get_child_count(): menu_buttons.get_child(menu_return_focus).grab_focus()
		menu_return_focus=-1
	if is_instance_valid(player):
		player.aura=1.6; player.aura_color=showcase.accent

func _process(delta: float) -> void:
	_update_toast(delta)
	# Wrapped labels report a tall size until they know their width; let the wide panel shrink back to fit.
	if wide_panel!=null and wide_panel.visible and wide_panel.size.y>wide_panel.get_combined_minimum_size().y+1.0:
		wide_panel.size=Vector2(900,0)
	if combat_hud!=null:
		combat_hud.visible=state=="playing"
		if combat_hud.visible: combat_hud.queue_redraw()
	if is_instance_valid(loadout_preview):
		loadout_preview.animate(delta)
	# Level 4: from turn 30 Dad's hands are on the wheel too, and it keeps turning even if you stop.
	if state=="mastervalve" and valve_turns>=30 and valve_turns<_valve_total():
		valve_auto-=delta
		if valve_auto<=0.0:
			valve_auto=0.55
			_turn_master()

# ---------- Gear & style screen (Tab / I) ----------

func _owned_in_slot(slot: String) -> Array:
	return GEAR.keys().filter(func(id): return str(GEAR[id].slot)==slot and gear_owned.has(id))

func _loadout_keys() -> Array:
	var keys: Array = SLOTS.duplicate()+["coat","scarf"]
	if dog_joined: keys.append("bandana")
	keys.append("close")
	return keys

func _show_loadout(focus: int = 0) -> void:
	var options: Array = []
	for slot in SLOTS:
		var id: String = str(gear_on[slot])
		var owned: Array = _owned_in_slot(slot)
		var names: Array = owned.map(func(g): return str(GEAR[g].name))
		options.append(["%s:  %s%s" % [SLOT_NAMES[slot],GEAR[id].name,"   ◂ ▸" if owned.size()>1 else ""],_on_loadout_pressed.bind(slot),
			"%s — %s\nFound for this slot: %s" % [GEAR[id].name,GEAR[id].desc,", ".join(names)]])
	options.append(["Jacket color:  %s   ◂ ▸" % COAT_COLORS[int(style.coat)][0],_on_loadout_pressed.bind("coat"),"Recolor your jacket. Just for style; kept between runs.%s" % _locked_note("coat")])
	options.append(["Scarf:  %s   ◂ ▸" % SCARF_COLORS[int(style.scarf)][0],_on_loadout_pressed.bind("scarf"),"A scarf that streams behind you when you run. Just for style.%s" % _locked_note("scarf")])
	if dog_joined:
		var gear_names: Array = dog_gear.keys().map(func(g): return str(DOG_GEAR[g]))
		options.append(["Scout's bandana:  %s   ◂ ▸" % BANDANA_COLORS[int(style.bandana)][0],_on_loadout_pressed.bind("bandana"),
			"Scout's gear: %s.\nScout digs it up from buried caches.%s" % [", ".join(gear_names) if not gear_names.is_empty() else "none yet",_locked_note("bandana")]])
	options.append(["Close",_close_loadout,"Back to the game. Open this screen any time with Tab or I."])
	var weapons: Array = _owned_weapons().map(func(w): return "%s Mk %s" % [_weapon_name(w),["I","II","III"][_tier(w)-1]])
	var header: String = "Weapons: %s\nEMP charges: %d / %d   •   AI Parts: %d%s" % [", ".join(weapons),emps,MAX_EMPS,parts,"   •   Scout is with you" if dog_joined else ""]
	_show_menu_panel("GEAR & STYLE",header,options,"↑ ↓ choose   •   Enter or ← →: change   •   Tab / Esc: close","loadout",focus)
	_make_preview()

func _make_preview() -> void:
	# A large copy of the player (and Scout) beside the menu, so gear and colors can be seen while choosing.
	var preview = Actor.new()
	preview.role="player"; preview.set_meta("preview",true)
	preview.position=Vector2(780,430); preview.scale=Vector2(4,4); preview.facing=-1.0
	ui_layer.add_child(preview)
	preview.collision_layer=0; preview.collision_mask=0
	preview.set_physics_process(false)
	_dress(preview)
	loadout_preview=preview
	if dog_joined:
		var pup = Dog.new()
		pup.joined=true; pup.preview=true; pup.mode="follow"
		pup.position=Vector2(-26,0); pup.scale=Vector2(0.6,0.6); pup.facing=-1.0
		preview.add_child(pup)
		pup.collision_layer=0; pup.collision_mask=0; pup.set_physics_process(false)
		pup.collar=dog_gear.has("collar"); pup.hivis=dog_gear.has("hivis")
		pup.bandana=Color(str(BANDANA_COLORS[int(style.bandana)][1]))

func _on_loadout_pressed(key: String) -> void:
	call_deferred("_cycle_loadout",key,1)

func _cycle_focused_loadout(direction: int) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	var index: int = focused.get_index() if focused!=null and focused.get_parent()==menu_buttons else 0
	var keys: Array = _loadout_keys()
	if index<keys.size() and keys[index]!="close":
		_cycle_loadout(keys[index],direction)

func _cycle_loadout(key: String, direction: int) -> void:
	match key:
		"coat","scarf","bandana":
			style[key]=_next_style(key,int(style[key]),direction)
		_:
			var owned: Array = _owned_in_slot(key)
			if owned.size()>1:
				gear_on[key]=owned[posmod(owned.find(gear_on[key])+direction,owned.size())]
				health=mini(health,_max_health())
	sfx.play("switch")
	_dress_player()
	_show_loadout(_loadout_keys().find(key))

func _close_loadout() -> void:
	_save_style()
	_resume()
	_update_hud()

func _save_style() -> void:
	# Cosmetic choices go into the same progress file as stars and scrap.
	_write_save()

func _write_save() -> bool:
	# Stars, scrap, style, achievements, lifetime counters and the leaderboard name share one progress file.
	var file: FileAccess = FileAccess.open(SAVE_PATH,FileAccess.WRITE)
	if not file: return false
	file.store_string(JSON.stringify({"best_stars":best_stars,"scrap":saved_scrap,"style":style,
		"achievements":achievements,"lifetime":lifetime,"name":player_name}))
	return true

func _pause_extra() -> String:
	var worn: Array = SLOTS.map(func(slot): return str(GEAR[gear_on[slot]].name))
	return "\n\nGear: %s   •   EMP charges: %d   •   Scout: %s   •   Best combo: %d" % [", ".join(worn),emps,"with you" if dog_joined else "not with you",best_combo]

func goggles_target():
	# Signal Goggles: where the nearest unread clue in this place is, for the HUD arrow.
	if not _wearing("goggles") or not is_instance_valid(player): return null
	var clue = _nearest_unread_clue()
	return clue.position if clue!=null else null

func _nearest_unread_clue():
	var best = null
	var best_gap: float = INF
	for mark in markers:
		if mark.kind!="clue" or mark.read_already: continue
		var gap: float = absf(mark.position.x-player.position.x)
		if gap<best_gap: best=mark; best_gap=gap
	return best

# ---------- Combat moves ----------

func _tick_combat_timers(delta: float) -> void:
	parry_window=maxf(0,parry_window-delta)
	dodge_cd=maxf(0,dodge_cd-delta)
	gadget_cd=maxf(0,gadget_cd-delta)
	dog_cmd_cd=maxf(0,dog_cmd_cd-delta)
	pet_cd=maxf(0,pet_cd-delta)
	callout_timer=maxf(0,callout_timer-delta)
	combo_pop=maxf(0,combo_pop-delta)
	combo_window=maxf(0,combo_window-delta)
	if combo_window<=0: combo_step=0
	combo_timer=maxf(0,combo_timer-delta)
	if combo_timer<=0:
		combo_count=0; last_rank=0

func _melee_reach() -> float:
	return 46.0

func _melee_damage() -> int:
	return _fist_damage()

func _forest_in_reach(enemy: Node, reach: float) -> bool:
	# Level 3 machines decide their own fist reach; fire drones fly too high to ever be hit in melee.
	if enemy is FireDrone:
		# The Custodian's drones fly low enough for a jumping hit.
		if not enemy.has_meta("low"): return false
		var lifted: float = (enemy.position.x-player.position.x)*facing
		return lifted>=-10.0 and lifted<=reach+24.0 and absf(enemy.position.y-(player.position.y-30.0))<44.0
	if enemy.punchable(player.position,facing): return true
	if reach<=46.0: return false
	var ahead: float = (enemy.position.x-player.position.x)*facing
	return ahead>=0.0 and ahead<=reach+16.0 and absf(enemy.position.y-player.position.y)<40.0

func _melee_strike(damage: int, reach: float, stun: float, knock: float, stun_forest: bool) -> int:
	# Hits every machine in front within `reach`. Returns how many were hit.
	var hits: int = 0
	var shock: bool = weapon=="fists" and upgrades.has("fists_mk3")
	for guard in guards.duplicate():
		if not is_instance_valid(guard): continue
		var offset: Vector2 = guard.position-player.position
		if offset.x*facing>=0 and offset.x*facing<=reach and absf(offset.y)<(30.0 if reach<=46.0 else 40.0):
			_damage_guard(guard,damage); hits+=1
			if is_instance_valid(guard) and guard.health>0:
				if stun>0: _stun(guard,stun)
				elif shock: _stun(guard,0.3)
				if knock!=0.0 and not (guard is MaintenanceBot): _knock(guard,facing*knock)
	for enemy in forest_enemies.duplicate():
		if is_instance_valid(enemy) and _forest_in_reach(enemy,reach):
			_damage_forest_enemy(enemy,damage); hits+=1
			if is_instance_valid(enemy) and forest_enemies.has(enemy):
				if stun>0 and stun_forest: _stun(enemy,stun)
				elif shock: _stun(enemy,0.3)
	if _boss_live() and _boss_in_reach(reach):
		if _damage_boss(damage): hits+=1
	return hits

func _power_attack() -> void:
	# Hold J and release: double damage, a long stun and a big knockback, even on the heavy forest machines.
	attack_cd=0.5; player.anim=0.28; player.anim_len=0.28; player.pose="power"
	sfx.play("power",0.04)
	shake=maxf(shake,3.0)
	_slash(_melee_reach()*0.85,Color("ffdb77"))
	_fx("ring",player.position+Vector2(facing*30,-26),0.3,38.0,Color("ffdb77"))
	breaking_hit=true
	var hits: int = _melee_strike(_melee_damage()*2,_melee_reach()+16.0,1.0,300.0,true)
	breaking_hit=false
	if hits>0:
		hitstop=0.09
		_register_hit(hits,10.0)
	combo_step=0; combo_window=0.0

func _start_slam() -> void:
	slamming=true; player.slamming=true; player.pose="slam"; player.anim=0.0
	combo_step=0; charge_time=-1.0
	sfx.play("whoosh",0.05)

func _slam_land() -> void:
	# Ground slam: a shockwave around the landing spot that hits and stuns everything on the ground.
	slamming=false; player.slamming=false
	player.pose="slam"; player.anim=0.2; player.anim_len=0.2
	attack_cd=0.3
	sfx.play("slam",0.04)
	shake=maxf(shake,4.0)
	_fx("dust",player.position,0.45)
	var hits: int = _shockwave(player.position+Vector2(0,-8),85.0,2+(1 if _melee_damage()>=3 else 0),0.9,Color("ffdb77"),false)
	if hits>0:
		hitstop=0.07
		_register_hit(hits,8.0)

func _start_dodge(direction: float) -> void:
	dodge_dir=direction if direction!=0 else facing
	facing=dodge_dir
	dodge_time=0.4 if _wearing("dash") else 0.34
	dodge_age=0.0; perfect_used=false
	dodge_cd=dodge_time+(0.2 if _wearing("dash") else 0.36)
	combo_step=0; charge_time=-1.0; player.charge=0.0
	sfx.play("roll",0.05)
	_fx("dust",player.position,0.35)

func _block_cost() -> float:
	if _wearing("riot"): return 10.0
	return 15.0 if _wearing("fisher") else 25.0

func _parry(source_x: float) -> void:
	# Tapping K just before a blockable hit lands: no guard spent, and the attacker is stunned and shoved back.
	parry_window=0.0; invulnerable=0.35
	sfx.play("parry")
	hitstop=0.1
	shake=maxf(shake,2.0)
	_callout("PARRY!",Color("ffdb77"))
	_burst(player.position+Vector2(facing*16,-30),Color("ffdb77"),10,14.0)
	_gain_surge(60.0 if _wearing("riot") else 30.0)
	run_stats["parries"]=int(run_stats.get("parries",0))+1
	if int(run_stats.parries)>=Achievements.PARRY_GOAL: _unlock("parry")
	_register_hit(1,0.0)
	var target = null
	var best: float = 80.0
	for guard in guards:
		if is_instance_valid(guard) and absf(guard.position.x-source_x)<best:
			target=guard; best=absf(guard.position.x-source_x)
	for enemy in forest_enemies:
		if is_instance_valid(enemy) and not (enemy is FireDrone) and absf(enemy.position.x-source_x)<best:
			target=enemy; best=absf(enemy.position.x-source_x)
	if target!=null:
		_stun(target,1.4)
		if guards.has(target) and not (target is MaintenanceBot): _knock(target,facing*260.0)
		if target is SquadBot and target.kind=="riot":
			target.break_guard()
			_callout("PARRY!  GUARD BROKEN!",Color("ffdb77"))

func _vest_zap() -> void:
	sfx.play("emp",0.05)
	_shockwave(player.position+Vector2(0,-22),90.0,1,1.0,Color("bfe9ff"),false)

func _gain_surge(amount: float) -> void:
	var before: float = surge
	surge=minf(100.0,surge+amount)
	if before<100.0 and surge>=100.0:
		_callout("SURGE READY  ·  F",Color("7fd4c1"))
		sfx.play("rank")

func _surge_release() -> void:
	# Signal Surge: a huge shockwave that damages and freezes every machine nearby, drones included.
	if surge<100.0:
		_notify("Signal Surge is at %d%%. Land hits, block, parry and dodge to charge it." % int(surge))
		return
	surge=0.0
	invulnerable=maxf(invulnerable,0.6)
	sfx.play("surge")
	shake=maxf(shake,6.0)
	_flash(Color("7fd4c1"),0.35)
	_fx("ring",player.position+Vector2(0,-20),0.7,320.0,Color("bfe9ff"))
	var hits: int = _shockwave(player.position+Vector2(0,-20),250.0,3,2.5,Color("7fd4c1"),true)
	_callout("SIGNAL SURGE!",Color("7fd4c1"))
	hitstop=0.15
	if hits>0: _register_hit(hits,0.0)
	player.aura=1.0; player.aura_color=Color("7fd4c1")

func _throw_emp() -> void:
	if emps<=0:
		_notify("No EMP charges. Build them at a workbench (2 AI Parts), or let Scout dig them up.")
		return
	if gadget_cd>0: return
	emps-=1; gadget_cd=0.6
	player.anim=0.2; player.anim_len=0.2; player.pose="throw"
	sfx.play("emp_throw")
	var start: Vector2 = player.position+Vector2(facing*12,-42)
	var node = _fx("emp",start,5.0)
	# Lob it so it comes down on the nearest machine ahead (up to 340 px); otherwise a full-length throw.
	var speed_x: float = 330.0
	var target = _emp_aim()
	if target!=null:
		var fall: float = (300.0+sqrt(300.0*300.0+2.0*900.0*maxf(0.0,392.0-start.y)))/900.0
		speed_x=clampf(absf(target.position.x-start.x)/fall,60.0,420.0)
	projectiles.append({"node":node,"vel":Vector2(facing*speed_x,-300.0),"t":0.0})

func _emp_aim():
	var best = null
	var best_dx: float = 340.0
	var pool: Array = guards+forest_enemies
	if is_instance_valid(hunter) and not hunter.destroyed: pool.append(hunter)
	for enemy in pool:
		if not is_instance_valid(enemy): continue
		var dx: float = (enemy.position.x-player.position.x)*facing
		if dx>20.0 and dx<best_dx and absf(enemy.position.y-player.position.y)<120.0:
			best=enemy; best_dx=dx
	return best

func _update_projectiles(delta: float) -> void:
	for p in projectiles.duplicate():
		var node = p.node
		if not is_instance_valid(node):
			projectiles.erase(p); continue
		p.t+=delta
		p.vel.y+=900.0*delta
		node.position+=p.vel*delta
		node.rotation+=delta*10.0*signf(p.vel.x)
		if node.position.y>=392.0 or p.t>=1.3 or _emp_touching(node.position):
			projectiles.erase(p)
			_emp_blast(node.position)
			node.queue_free()

func _emp_touching(at: Vector2) -> bool:
	for guard in guards:
		if is_instance_valid(guard) and (guard.position+Vector2(0,-22)).distance_to(at)<26.0: return true
	for enemy in forest_enemies:
		if is_instance_valid(enemy) and (enemy.position+(Vector2.ZERO if enemy is FireDrone else Vector2(0,-22))).distance_to(at)<30.0: return true
	for drone in drones:
		if is_instance_valid(drone) and drone.position.distance_to(at)<30.0: return true
	if _boss_live() and at.x>=boss.front_x()-14.0: return true
	return false

func _emp_blast(at: Vector2) -> void:
	sfx.play("emp",0.04)
	shake=maxf(shake,3.0)
	_fx("ring",at,0.5,110.0,Color("bfe9ff"))
	var hits: int = _shockwave(at,90.0,2,2.5,Color("9fc8e8"),true)
	if hits>0: _register_hit(hits,3.0)

func _fire_smg() -> void:
	# SMG Conversion, hold L: a round every SMG_RATE seconds while there is ammo. Each round is a pistol shot with
	# one less damage, and Piercing Rounds still pass through to the next machine.
	if shot_cd>0: return
	if ammo<=0:
		if Input.is_action_just_pressed("city_shoot") or note_timer<=0.3:
			_notify("Out of ammo. Press Q to switch to fists, or look for marked ammo boxes.")
		return
	ammo-=1; shot_cd=SMG_RATE; player.flash=0.06
	level_shots+=1
	sfx.play("smg",0.08)
	var hits: int = _fire_line(560.0,_smg_damage(),_smg_damage(),1 if upgrades.has("pistol_mk3") else 0,Color("ffcf7a"),1.2)
	if hits>0:
		_register_hit(hits,2.5)
		hitstop=maxf(hitstop,0.012)
	if ammo==0: _notify("SMG empty. Press Q to switch to fists, or look for marked ammo boxes.")

func _shockwave(center: Vector2, radius: float, damage: int, stun: float, color: Color, hit_drones: bool) -> int:
	# Damages and stuns every machine whose body is within `radius`; drones only when `hit_drones`.
	# Every shockwave is a guard breaker: it knocks a riot bot's shield aside.
	_fx("ring",center,0.45,radius,color)
	var hits: int = 0
	breaking_hit=true
	for guard in guards.duplicate():
		if not is_instance_valid(guard): continue
		if (guard.position+Vector2(0,-22)).distance_to(center)<=radius:
			_damage_guard(guard,damage); hits+=1
			if is_instance_valid(guard) and guard.health>0:
				_stun(guard,stun)
				if not (guard is MaintenanceBot): _knock(guard,(1.0 if guard.position.x>=center.x else -1.0)*260.0)
	for enemy in forest_enemies.duplicate():
		if not is_instance_valid(enemy): continue
		var flying: bool = enemy is FireDrone
		if flying and not hit_drones: continue
		var body: Vector2 = enemy.position+(Vector2.ZERO if flying else Vector2(0,-22))
		if body.distance_to(center)<=radius+(0.0 if flying else 20.0):
			_damage_forest_enemy(enemy,damage); hits+=1
			if is_instance_valid(enemy) and forest_enemies.has(enemy): _stun(enemy,stun)
	if hit_drones:
		for drone in drones.duplicate():
			if is_instance_valid(drone) and drone.position.distance_to(center)<=radius*1.3:
				_damage_drone(drone,damage); hits+=1
				drone.alert=0.0
	if is_instance_valid(hunter) and not hunter.destroyed and (hunter.position+Vector2(0,-20)).distance_to(center)<=radius+20.0:
		_damage_hunter(damage); hits+=1
	breaking_hit=false
	if _boss_live() and absf(center.x-boss.front_x())<=radius+24.0:
		if _damage_boss(damage): hits+=1
	return hits

func _stun(enemy: Node, time: float) -> void:
	# Freezes a machine: its AI is skipped until the stun runs out, and an attack it was winding up is cancelled.
	if not is_instance_valid(enemy): return
	var had: float = float(enemy.get_meta("stun",0.0))
	enemy.set_meta("stun",maxf(had,time))
	if enemy is MaintenanceBot:
		if enemy.mode in ["windup","burst"]:
			enemy.mode="vent"; enemy.timer=maxf(enemy.timer,time); enemy.resolved=true
	elif enemy is ForestryMachine:
		if enemy.mode in ["windup","swing"]:
			enemy.mode="recover"; enemy.timer=maxf(enemy.timer,0.5); enemy.resolved=true
	elif enemy is FireDrone:
		if enemy.mode in ["warning","spray","track"]:
			enemy.mode="cooldown"; enemy.timer=maxf(enemy.timer,1.0); enemy.resolved=true
	elif enemy is EmergencySentry:
		if enemy.mode=="warning":
			enemy.mode="cooldown"; enemy.timer=maxf(enemy.timer,1.0)
	elif enemy is SquadBot:
		enemy.interrupt()
	elif enemy is CharacterBody2D:
		enemy.windup=0.0
	if had<=0.0:
		var top: Vector2 = Vector2(0,-30) if enemy is FireDrone else Vector2(0,-68)
		var stars = _fx("stars",enemy.position+top,time+0.05)
		stars.follow=enemy; stars.offset=top

func _stunned(enemy: Node, delta: float) -> bool:
	var left: float = float(enemy.get_meta("stun",0.0))
	if left<=0.0: return false
	enemy.set_meta("stun",maxf(0.0,left-delta))
	return true

func _knock(guard: Node, speed: float) -> void:
	guard.set_meta("knock",speed)

func _register_hit(count: int, surge_each: float) -> void:
	# The hit counter on the HUD: it keeps going while hits land within 2.2 s of each other, and taking damage ends it.
	combo_count+=count; combo_timer=2.2; combo_pop=0.15
	best_combo=maxi(best_combo,combo_count)
	if combo_count>=Achievements.COMBO_GOAL: _unlock("combo")
	_gain_surge(surge_each*count)
	var rank: int = 0
	for threshold in [3,6,10,15]:
		if combo_count>=threshold: rank+=1
	if rank>last_rank:
		last_rank=rank
		sfx.play("rank")

func _zoom_punch(amount: float) -> void:
	# A quick zoom-in and back on a finisher: weight without shaking the screen.
	if not is_instance_valid(camera): return
	camera.zoom=Vector2.ONE*(1.0+amount)
	camera.create_tween().tween_property(camera,"zoom",Vector2.ONE,0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _callout(text: String, color: Color) -> void:
	callout=text; callout_color=color; callout_timer=0.9

func _fx(mode: String, at: Vector2, life: float, radius: float = 60.0, color: Color = Color("9fc8e8")) -> Node2D:
	var effect = Fx.new()
	effect.mode=mode; effect.life=life; effect.radius=radius; effect.color=color
	effect.position=at; effect.facing=facing
	world.add_child(effect)
	return effect

func _slash(radius: float, color: Color) -> void:
	_fx("slash",player.position+Vector2(facing*8,-28),0.16,radius,color)

func _damage_number(at: Vector2, amount: int) -> void:
	# Floating damage, bigger and warmer for heavier hits.
	var label: Label = Label.new()
	label.text=str(amount); label.z_index=7
	label.add_theme_font_size_override("font_size",13+mini(amount,4)*2)
	label.add_theme_color_override("font_color",[Color("f4efe0"),Color("f4efe0"),Color("ffdb77"),Color("ffb35c"),Color("ff7a5c")][mini(amount,4)])
	label.add_theme_color_override("font_outline_color",Color(0.08,0.08,0.08))
	label.add_theme_constant_override("outline_size",4)
	label.position=at+Vector2(randf_range(-10,4),0)
	world.add_child(label)
	var tween: Tween = label.create_tween().set_parallel(true)
	tween.tween_property(label,"position:y",label.position.y-30,0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(label,"modulate:a",0.0,0.3).set_delay(0.3)
	tween.chain().tween_callback(label.queue_free)

func _flash(color: Color, alpha: float) -> void:
	if flash_tween: flash_tween.kill()
	screen_flash.color=color
	screen_flash.modulate.a=alpha
	flash_tween=screen_flash.create_tween()
	flash_tween.tween_property(screen_flash,"modulate:a",0.0,0.35)

func _tip(id: String, text: String) -> void:
	# One-time hints, at most once per session each, and never over another message.
	if tips_shown.has(id) or note_timer>0.5: return
	tips_shown[id]=true
	_notify(text)
	note_timer=5.0

# ---------- Scout ----------

func _spawn_dog(x: float) -> void:
	dog=null
	var spot: Array = DOG_SPOTS.get(level,[])
	if not dog_joined and (spot.is_empty() or str(spot[0])!=place_id): return
	dog=Dog.new()
	dog.joined=dog_joined
	if dog_joined:
		dog.mode="follow"
		dog.position=Vector2(clampf(x-facing*34.0,30.0,float(_place().width)-30.0),400)
	else:
		dog.mode="wait"; dog.facing=-1.0
		dog.position=Vector2(float(spot[1]),400)
		if level==1: dog.bowl_x=float(spot[1])+24.0
	dog.goal_x=dog.position.x
	world.add_child(dog)
	_dress_player()

func _show_dog_choice() -> void:
	var text: String
	if level==1:
		text="A scruffy dog is licking the dry spout of a public drinking fountain. A sticker on the fountain says SERVICE PAUSED · PRIORITY ALLOCATION IN EFFECT.\n\nThe tag on the collar reads SCOUT. You still have half a bottle of water."
	else:
		text="Scout followed your trail all the way out here, paws cracked from the dry ground, and sits down at your feet."
	text+="\n\nScout can come with you: collecting scrap from wrecked machines and digging up buried caches. Scout won't fight, except to save you: when you're about to go down, Scout grabs the nearest machine and holds it in place for a few seconds."
	_show_menu_panel("A STRAY DOG" if level==1 else "SCOUT FOUND YOU",text,
		[["Share your water.  \"Come on, Scout!\"",_on_dog_accept],["Not now",_on_dog_decline]],
		"↑ ↓ choose   •   Enter: select   •   Esc: not now","dog_choice")

func _on_dog_accept() -> void:
	call_deferred("_dog_join")

func _dog_join() -> void:
	if not is_instance_valid(dog): return
	dog_joined=true
	dog.joined=true; dog.mode="follow"; dog.heart=1.5; dog.bark=1.0
	_resume()
	sfx.play("bark")
	_dress_player()
	_notify("Scout trots along at your side, nose down for scrap.   C: fetch   •   E: pet")
	_showcase("reveal","dog","NEW COMPANION","SCOUT JOINED YOU","Collects scrap and digs up caches. When you're nearly down, Scout holds a machine in place.   C: fetch   •   E: pet",0,Color("ffdb77"))

func _on_dog_decline() -> void:
	_resume()
	_notify("Scout watches you go. You can come back for the dog any time." if level==1 else "Scout lies down to wait. Come back any time.")

func _pet_dog() -> void:
	# Just affection: hearts and a wag. Scout doesn't heal you.
	dog.heart=1.2
	sfx.play("pet")
	_notify("Scout leans into you and wags.")
	_update_hud()

func _dog_command() -> void:
	# C: "Fetch!" Scout runs for the nearest scrap, even far beyond the usual range. Scout never attacks on command.
	if not is_instance_valid(dog) or not dog.joined:
		_notify("Scout is waiting by the empty water bowl. Press E beside the dog." if is_instance_valid(dog) else "No companion with you right now.")
		return
	if dog.recover>0:
		_notify("Scout needs a moment to recover."); return
	if dog_hold>0.0 or hold_target!=null:
		_notify("Scout is busy holding a machine for you!"); return
	var scrap = _dog_fetch_target(DOG_ORDER_RANGE)
	if scrap!=null:
		fetch_order=scrap
		dog.bark=0.8; sfx.play("bark")
		_notify("\"Scout, fetch!\" Off Scout goes after the scrap.")
		return
	dog.bark=0.6; sfx.play("bark")
	_notify("Scout sniffs around, then looks back at you. No scrap nearby.")

func _enemy_alive(enemy) -> bool:
	return is_instance_valid(enemy) and (guards.has(enemy) or forest_enemies.has(enemy)) and enemy.health>0

func _dog_enemy(reach: float = 200.0):
	# The machine on the ground nearest to you, for a rescue. Drones fly out of reach; patrol bots that haven't
	# noticed you are left alone, so Scout never gives you away.
	var best = null
	var best_gap: float = INF
	var candidates: Array = guards.duplicate()
	for enemy in forest_enemies:
		if not (enemy is FireDrone): candidates.append(enemy)
	for enemy in candidates:
		if not _enemy_alive(enemy) or enemy.has_meta("unaware"): continue
		var gap: float = absf(enemy.position.x-player.position.x)
		if gap>reach or absf(enemy.position.y-player.position.y)>60.0: continue
		if gap<best_gap: best=enemy; best_gap=gap
	return best

func _dog_fetch_target(reach: float = DOG_FETCH_RANGE):
	# Scout only ever picks up scrap: the AI Parts wrecked machines leave behind, and dug-up scrap caches.
	var best = null
	var best_gap: float = INF
	for prop in supplies:
		if not is_instance_valid(prop) or prop.has_meta("nofetch"): continue
		if prop.kind!="parts" or prop.position.y<300.0: continue
		if absf(prop.position.x-player.position.x)>reach: continue
		var gap: float = absf(prop.position.x-dog.position.x)
		if gap<best_gap: best=prop; best_gap=gap
	return best

func _dog_dig_target() -> Dictionary:
	for spot in DIGS.get(level,[]):
		if digs_done.has(str(spot.key)) or str(spot.place)!=place_id: continue
		if absf(float(spot.x)-player.position.x)<300.0: return spot
	return {}

func _dig_up(spot: Dictionary) -> void:
	var key: String = str(spot.key)
	digs_done[key]=true
	dog.dig_time=0.0
	var entry: Dictionary = spot.duplicate()
	entry["y"]=383; entry["taken"]=false
	extras[key]=entry
	_spawn_extra(key)
	dog.bark=1.0
	sfx.play("dig"); sfx.play("bark",0.05)
	_fx("dust",Vector2(float(spot.x),400),0.5)
	_notify("Scout dug something up: %s!" % _extra_label(entry).to_lower())

func _dog_hazard(x: float, reach: float) -> void:
	# A machine's attack landing where Scout stands knocks the dog back for a few seconds (and breaks a hold).
	# Scout is never hurt.
	if not is_instance_valid(dog) or not dog.joined or dog.recover>0: return
	if absf(dog.position.x-x)<reach and absf(dog.position.y-player.position.y)<80.0:
		_dog_release()
		dog.get_hit()
		sfx.play("whine",0.05)
		if note_timer<=0.5: _notify("Scout got clipped by a machine and backs off for a moment.")

func _dog_hold_time() -> float:
	return DOG_HOLD_TIME+(1.5 if dog_gear.has("collar") else 0.0)

func _dog_grab(enemy) -> void:
	# The rush ends: Scout clamps on. The machine is frozen (no moving, no attacking) for the whole hold, but
	# Scout's bite does no damage. Finishing it is up to you.
	dog_hold=_dog_hold_time()
	dog.bite_anim=0.1
	_stun(enemy,dog_hold)
	sfx.play("bark",0.05)
	_callout("SCOUT HOLDS IT!",Color("ffdb77"))
	_notify("Scout has a machine pinned for %d seconds. Hit it, or get clear and heal up!" % int(dog_hold))

func _dog_release() -> void:
	# Lets go: the machine thaws at once if the hold ended early.
	if dog_hold>0.0 and _enemy_alive(hold_target):
		hold_target.set_meta("stun",0.0)
	if hold_target!=null or dog_hold>0.0:
		dog_rescue_cd=DOG_RESCUE_COOLDOWN*(0.65 if dog_gear.has("hivis") else 1.0)
	hold_target=null; dog_hold=0.0

func _update_dog(delta: float) -> void:
	if not is_instance_valid(dog): return
	dog_rescue_cd=maxf(0.0,dog_rescue_cd-delta)
	if not dog.joined:
		dog.goal_x=dog.position.x
		dog.step(delta)
		if level==1 and absf(dog.position.x-player.position.x)<220.0:
			_tip("dog","A stray dog is panting beside the dry fountain. Press E beside the dog.")
		return
	var feet: Vector2 = player.position
	var fetch = null
	var dig: Dictionary = {}
	dog.goal_y=feet.y
	# The last stand: down to your last hearts with a machine close, Scout drops everything and goes for it.
	if hold_target==null and dog.recover<=0 and dog_rescue_cd<=0 and health>0 and health<=DOG_RESCUE_HEALTH:
		var threat = _dog_enemy(260.0)
		if threat!=null:
			hold_target=threat; dog_hold=0.0; fetch_order=null
			dog.bark=1.0; sfx.play("bark")
			dog.set_meta("rush_time",0.0)
	if hold_target!=null and not _enemy_alive(hold_target):
		_dog_release()
	if dog.recover>0:
		dog.mode="recover"
		dog.goal_x=feet.x-facing*70.0
	elif hold_target!=null:
		var side: float = signf(dog.position.x-hold_target.position.x) if absf(dog.position.x-hold_target.position.x)>1.0 else -facing
		dog.goal_x=hold_target.position.x+side*16.0; dog.goal_y=hold_target.position.y
		if dog_hold>0.0:
			dog.mode="hold"
			dog.bite_anim=maxf(dog.bite_anim,0.1)
			dog_hold=maxf(0.0,dog_hold-delta)
			if dog_hold<=0.0: _dog_release()
		else:
			dog.mode="rescue"
			dog.set_meta("rush_time",float(dog.get_meta("rush_time",0.0))+delta)
			if absf(hold_target.position.x-dog.position.x)<34.0 and absf(hold_target.position.y-dog.position.y)<40.0:
				_dog_grab(hold_target)
			elif float(dog.get_meta("rush_time"))>2.5:
				_dog_release()
	else:
		if fetch_order!=null and (not is_instance_valid(fetch_order) or not supplies.has(fetch_order)): fetch_order=null
		fetch=fetch_order if fetch_order!=null else _dog_fetch_target()
		if fetch!=null:
			dog.mode="fetch"; dog.goal_x=fetch.position.x; dog.goal_y=fetch.position.y+17.0
		else:
			dig=_dog_dig_target()
			if not dig.is_empty():
				dog.goal_x=float(dig.x); dog.goal_y=400.0
				dog.mode="dig" if absf(dog.position.x-float(dig.x))<10.0 and dog.is_on_floor() else "sniff"
			else:
				dog.mode="follow"; dog.goal_x=feet.x-facing*36.0
	dog.step(delta)
	if fetch!=null:
		if dog.position.distance_to(fetch.position+Vector2(0,17))<26.0:
			if _collect_prop(fetch,true):
				dog.bark=0.6
				if fetch==fetch_order: fetch_order=null
			else: fetch.set_meta("nofetch",true)
		elif dog.has_meta("fetching") and dog.get_meta("fetching")==fetch:
			dog.set_meta("fetch_time",float(dog.get_meta("fetch_time",0.0))+delta)
			# Give up on scrap Scout can't reach (up on a ledge) after a few seconds.
			if float(dog.get_meta("fetch_time"))>4.0:
				fetch.set_meta("nofetch",true)
				if fetch==fetch_order: fetch_order=null
		else:
			dog.set_meta("fetching",fetch); dog.set_meta("fetch_time",0.0)
	if dog.mode=="dig":
		dog.dig_time+=delta
		if int(dog.dig_time*4.0)!=int((dog.dig_time-delta)*4.0): sfx.play("dig",0.1)
		if dog.dig_time>=1.5: _dig_up(dig)
	else:
		dog.dig_time=0.0
	# Keep up: Scout catches up instantly when left far behind or stuck below a ledge (letting go of any hold).
	var far: float = dog.position.distance_to(feet)
	if dog.mode=="follow" and absf(dog.position.y-feet.y)>60.0 and dog.is_on_floor(): dog_stuck+=delta
	else: dog_stuck=0.0
	var errand: bool = dog.mode in ["fetch","rescue","hold"]
	if (far>520.0 and not errand) or far>1600.0 or dog_stuck>1.6 or dog.position.y>470.0:
		_dog_release()
		fetch_order=null
		dog.position=Vector2(clampf(feet.x-facing*30.0,30.0,float(_place().width)-30.0),feet.y-4.0)
		dog.velocity=Vector2.ZERO; dog_stuck=0.0
		_fx("dust",dog.position,0.35)

func _hollis_quest(quest: Dictionary) -> String:
	# Ranger Hollis's side quest: stop three Level 3 machines, come back, get the Ranger Hat.
	var need: int = int(quest.get("need",3))
	var done: int = _forest_threats_disabled()
	match hollis_quest:
		"":
			hollis_quest="active"
			return "\n\n%s\n\nSIDE QUEST: stop %d machines for Hollis (%d / %d)." % [str(quest.offer),need,mini(done,need),need]
		"active":
			if done<need:
				return "\n\n"+(str(quest.progress) % [done,need])
			hollis_quest="done"
			var reward: String = "Ranger Hat (fire on the ground can't hurt you), +2 AI Parts"
			parts+=2
			if has_gun:
				ammo+=6; reward+=", +6 ammo"
			_grant_gear("ranger",true)
			return "\n\n%s\n\nSIDE QUEST COMPLETE: %s." % [str(quest.reward),reward]
	return "\n\n"+str(quest.after)

# ---------- Level 4: The AI Facility ----------

func _on_level4_pressed() -> void:
	# Snapshot the Level 3 loadout, crafted upgrades included, before anything resets it.
	level4_carry=_carry_snapshot()
	state="loading"
	call_deferred("_start_level4")

func _start_level4() -> void:
	_reset_level4()
	card_token+=1
	var token: int = card_token
	_show_card(str(level4.card.kicker),str(level4.card.title),str(level4.card.subtitle),"Enter: continue","title_card")
	get_tree().create_timer(4.5).timeout.connect(func():
		if token==card_token and state=="title_card":
			_end_title_card()
	)

func _level4_arrive() -> void:
	# Runs at the end of every Level 4 place change: checkpoints, the GHOST bonus, arrival pages, the offer.
	var place: Dictionary = _place()
	if place_id in ["intake","core"] and not story_seen.has("cp_"+place_id):
		story_seen["cp_"+place_id]=true
		if place_id=="intake" and alarms_raised==0 and not ghost_awarded:
			ghost_awarded=true
			_award_parts(3,player.position+Vector2(0,-50),"GHOST: you crossed the whole ridge without a single alarm.")
			_callout("GHOST",Color("7fd4c1"))
		_save_checkpoint()
	if place.has("enterPages") and not story_seen.has(place_id):
		story_seen[place_id]=true
		_play_pages(place.enterPages,Callable())
		return
	if place_id=="core" and not boss_done:
		if offer_done: _play_pages(level4.retryPages,_start_boss)
		else: _play_pages(level4.offerPages,_show_offer)

func _level4_step() -> String:
	# The HUD's second line: what to do next, in the words of the place you're in.
	match place_id:
		"ridge": return "Stay out of the light and reach the cooling-water intake   •   Alarms: %d" % alarms_raised
		"intake": return "Follow the intake to the service lift"
		"boardroom": return "Find out who is in charge"
		"quiet_room":
			if not dad_talked: return "Talk to the man in the chair"
			if _core_door_open(): return "Through the heavy door to the core"
			return "Find %s, then the core" % _core_door_missing()
		"core":
			if boss_done: return "Close the master valve by hand: %d / %d turns" % [valve_turns,_valve_total()]
			if is_instance_valid(boss) and boss.mode!="sunk": return "Hold off the Custodian while Dad loads the Signal Key"
			return "The core"
	return ""

# ----- Stealth -----

func _crouch_speed() -> float:
	return 0.8 if _wearing("softsole") else 0.45

func _player_top() -> float:
	# The top of the player's body: lower while crouching or rolling, so high beams and jets pass over it.
	if dodge_time>0: return player.position.y-24.0
	return player.position.y-(28.0 if crouching else 44.0)

func _update_stealth(delta: float) -> void:
	# Lights and patrol bots fill the suspicion meter while they can see you; a full meter or a crossed beam
	# sets off the alarm. Crouching behind cover hides you from both. Soft-Sole Boots halve how fast it fills.
	if stealth_scene==null: return
	stealth_scene.step(delta)
	in_hiding=crouching and stealth_scene.in_cover(player.position.x)
	var feet: Vector2 = player.position
	var rate: float = 0.0
	if not in_hiding and stealth_scene.lit(feet): rate+=1.3
	for guard in guards:
		if not is_instance_valid(guard) or not guard.has_meta("unaware"): continue
		var seen: float = _bot_sees(guard)
		guard.set_meta("suspect",move_toward(float(guard.get_meta("suspect",0.0)),1.0 if seen>0.0 else 0.0,delta*2.0))
		if seen>=2.0 and alarm_timer<=0.0:
			_raise_alarm("You walked right into a patrol bot.")
			return
		rate+=seen
	if _wearing("softsole"): rate*=0.5
	if alarm_timer>0.0:
		alarm_timer=maxf(0.0,alarm_timer-delta)
		stealth_scene.alarm=minf(1.0,alarm_timer)
		suspicion=0.0
		return
	stealth_scene.alarm=0.0
	if rate>0.0:
		suspicion=minf(1.0,suspicion+rate*delta)
		if suspicion>=1.0:
			_raise_alarm("You were spotted.")
			return
	else:
		suspicion=maxf(0.0,suspicion-0.35*delta)
	var wire: Dictionary = stealth_scene.wire_hit(feet,_player_top())
	if not wire.is_empty():
		var why: Dictionary = {"high":"You walked into a high beam. Crouch (S) or roll under them.","low":"You tripped a low beam. Jump over them.","curtain":"You crossed a live scanner curtain. Wait for it to flicker off."}
		_raise_alarm(str(why[str(wire.kind)]))

func _bot_sees(guard: Node) -> float:
	# How fast this patrol bot fills the meter: 0 when it can't see you, more the closer you are, and 2 or
	# more (instant alarm) when you're practically touching its face.
	if in_hiding: return 0.0
	var ahead: float = (player.position.x-guard.position.x)*guard.facing
	if absf(player.position.y-guard.position.y)>60.0 or ahead<0.0: return 0.0
	if ahead<34.0: return 2.0
	var view: float = Stealth.VIEW_CROUCHED if crouching else Stealth.VIEW
	if ahead>view: return 0.0
	return 1.0+1.4*(1.0-ahead/view)

func _raise_alarm(reason: String) -> void:
	if alarm_timer>0.0 or state!="playing": return
	alarm_timer=6.0; suspicion=0.0; alarms_raised+=1
	if stealth_scene!=null: stealth_scene.alarm=1.0
	sfx.play("siren"); sfx.play("drone_alarm")
	_flash(Color("e0573e"),0.35)
	shake=maxf(shake,3.0)
	# Every patrol bot close by stops its beat and comes for you.
	for guard in guards:
		if is_instance_valid(guard) and guard.has_meta("unaware") and absf(guard.position.x-player.position.x)<700.0:
			_alert_bot(guard)
	_call_reinforcements()
	var lines: Array = level4.alarmLines
	var said: String = "ALARM! %s   %s" % [reason,str(lines[(alarms_raised-1)%lines.size()])]
	var before: int = health
	_hurt(player.position.x,false,said,2.0,false)
	if health==before and state=="playing": _notify(said)
	note_timer=maxf(note_timer,4.0)

func _alert_bot(guard: Node) -> void:
	guard.remove_meta("unaware"); guard.set_meta("suspect",0.0)
	guard.home_x=guard.position.x
	if absf(player.position.x-guard.position.x)>1.0: guard.facing=signf(player.position.x-guard.position.x)
	guard.cooldown=0.6
	if guard_state.has(guard.guard_id): guard_state[guard.guard_id].alerted=true

func _update_patrol(guard: Node, delta: float) -> void:
	# Walks its beat, stopping at each end to look ahead for a moment before turning round.
	var entry: Dictionary = guard_state.get(guard.guard_id,{})
	var left: float = float(entry.get("left",guard.home_x-80.0))
	var right: float = float(entry.get("right",guard.home_x+80.0))
	var wait: float = float(guard.get_meta("wait",0.0))
	if wait>0.0:
		wait-=delta
		guard.set_meta("wait",wait)
		if wait<=0.0: guard.facing=-guard.facing
		guard.velocity=Vector2(0,guard.velocity.y+1500*delta)
	else:
		if (guard.facing>0 and guard.position.x>=right) or (guard.facing<0 and guard.position.x<=left):
			guard.set_meta("wait",1.3)
		guard.velocity=Vector2(guard.facing*42.0,guard.velocity.y+1500*delta)
	guard.move_and_slide()
	guard.animate(delta)

func _try_takedown() -> bool:
	# J close behind an unaware patrol bot, facing it: it never knew you were there.
	for guard in guards:
		if not is_instance_valid(guard) or not guard.has_meta("unaware"): continue
		var gap: float = guard.position.x-player.position.x
		if absf(gap)>52.0 or absf(player.position.y-guard.position.y)>30.0: continue
		if gap*guard.facing<0.0: continue
		if absf(gap)>4.0 and signf(gap)!=facing: continue
		_takedown(guard)
		return true
	return false

func _takedown(guard: Node) -> void:
	takedowns+=1
	attack_cd=0.45; player.anim=0.2; player.anim_len=0.2; player.pose="power"
	hitstop=0.08
	sfx.play("takedown")
	_callout("SILENT TAKEDOWN",Color("7fd4c1"))
	_burst(guard.position+Vector2(0,-28),Color("9fc8e8"),8,12.0)
	guard_state[guard.guard_id].hp=0
	guards.erase(guard)
	guard.collision_layer=0
	_award_parts(1,guard.position+Vector2(0,-48),"Silent takedown. The bot folds up without a sound.")
	_register_hit(1,8.0)
	var tween: Tween = guard.create_tween()
	tween.tween_property(guard,"modulate:a",0.0,0.5)
	tween.tween_callback(guard.queue_free)

# ----- Checkpoints -----

func _save_checkpoint() -> void:
	l4_checkpoint={"place":place_id,"x":player.position.x,"carry":_carry_snapshot(),"signals":signals,
		"read_ids":read_ids.duplicate(),"guard_state":guard_state.duplicate(true),"extras":extras.duplicate(true),
		"digs_done":digs_done.duplicate(),"loot_state":loot_state.duplicate(true),"alarms":alarms_raised,
		"takedowns":takedowns,"ghost":ghost_awarded,"dad":dad_talked,"story_seen":story_seen.duplicate(),
		"broadcasts":broadcasts_heard.duplicate(),"signs":signs_seen.duplicate(),"elapsed":elapsed,
		"damage":damage_taken,"best_combo":best_combo,"effortless":effortless_seen,
		"squads":squad_state.duplicate(true),"reinforcements":reinforcements,"scrap":scrap_count,"shots":level_shots}

func _retry_checkpoint() -> void:
	state="loading"
	call_deferred("_load_checkpoint")

func _load_checkpoint() -> void:
	# Back to the moment you first reached the intake or the core, with what you had then and full health.
	var cp: Dictionary = l4_checkpoint
	# Having seen Ending B survives a retry: the choice was made before the fall.
	var saw_b: bool = effortless_seen
	level=4
	_clear_run_state()
	_load_l4_carry(cp.carry)
	signals=int(cp.signals); read_ids=cp.read_ids.duplicate(); guard_state=cp.guard_state.duplicate(true)
	extras=cp.extras.duplicate(true); digs_done=cp.digs_done.duplicate(); loot_state=cp.loot_state.duplicate(true)
	alarms_raised=int(cp.alarms); takedowns=int(cp.takedowns); ghost_awarded=bool(cp.ghost); dad_talked=bool(cp.dad)
	story_seen=cp.story_seen.duplicate(); broadcasts_heard=cp.broadcasts.duplicate(); signs_seen=cp.signs.duplicate()
	elapsed=float(cp.elapsed); damage_taken=int(cp.damage); best_combo=int(cp.best_combo); effortless_seen=saw_b or bool(cp.effortless)
	# At the core, the choice has already been made: straight back into the fight.
	offer_done=str(cp.place)=="core"
	squad_state=cp.get("squads",{}).duplicate(true); reinforcements=int(cp.get("reinforcements",0)); scrap_count=int(cp.get("scrap",0))
	level_shots=int(cp.get("shots",0))
	_change_place(str(cp.place),float(cp.x))

# ----- Story pages, Dad and the doors -----

func _pages_of(src: Dictionary) -> Array:
	# A story beat in the JSON is either {"pages": [...]} or a single {"title", "text"}.
	if src.has("pages"): return src.pages.duplicate()
	return [{"title":src.title,"text":src.text}]

func _show_paged(pages: Array, last_footer: String, mode: String) -> void:
	var shown: Array = pages.filter(func(p): return not p.get("dog",false) or dog_joined)
	modal_page=0; modal_mode=mode; modal_last_footer=last_footer
	_show_modal_page(shown)

func _show_modal_page(pages: Array) -> void:
	var page: Dictionary = pages[modal_page]
	var last: bool = modal_page>=pages.size()-1
	var count: String = "   •   %d / %d" % [modal_page+1,pages.size()] if pages.size()>1 else ""
	var footer: String = str(page.get("footer",modal_last_footer if last else "Enter: continue"))
	_show_modal(str(page.title),str(page.text),footer+count,modal_mode)
	modal_pages=pages

func _next_modal_page() -> bool:
	# True when another page was shown; false when the paged modal is finished (or was a single page).
	if modal_pages.is_empty() or modal_page>=modal_pages.size()-1:
		modal_pages=[]
		return false
	modal_page+=1
	sfx.play("switch")
	_show_modal_page(modal_pages)
	return true

func _play_pages(pages: Array, then: Callable) -> void:
	# Pages marked "dog" only play when Scout is with you.
	story_pages=pages.filter(func(p): return not p.get("dog",false) or dog_joined)
	story_index=0; story_then=then
	if story_pages.is_empty():
		if then.is_valid(): then.call()
		return
	_show_story_page()

func _show_story_page() -> void:
	var page: Dictionary = story_pages[story_index]
	var count: String = "   •   %d / %d" % [story_index+1,story_pages.size()] if story_pages.size()>1 else ""
	_show_modal(str(page.title),str(page.text),str(page.get("footer","Enter: continue"))+count,"story")
	dim.visible=true

func _next_story_page() -> void:
	story_index+=1
	if story_index<story_pages.size():
		sfx.play("switch")
		_show_story_page()
		return
	var then: Callable = story_then
	story_then=Callable(); story_pages=[]
	modal.visible=false; dim.visible=false
	state="playing"
	if then.is_valid(): then.call()

func _talk_level4(entry: Dictionary) -> void:
	sfx.play("clue")
	if entry.has("pages") and not dad_talked:
		_play_pages(entry.pages,_dad_freed)
		return
	var line: String = str(entry.line)
	if place_id=="core" and boss_done: line=str(entry.get("afterLine",line))
	_show_modal(str(entry.title).to_upper(),"\"%s\"\n\n%s" % [line,entry.aside],"E / Enter: close","reading")

func _survivor_gift(entry: Dictionary) -> void:
	if str(entry.get("gift",""))=="handwheel" and not gus_gave_wheel:
		gus_gave_wheel=true
		_notify("Gus gave you the harbor's iron handwheel.")
		_showcase("reveal","handwheel","FROM GUS","THE IRON HANDWHEEL","Tagged VALVE CABINET, HARBOR. The last manual handwheel on the coast. Keep it for the biggest valve.",0,Color("ffdb77"))

func _dad_freed() -> void:
	dad_talked=true
	for person in civilians: person.remove_meta("headset")
	_notify("Dad is with you. The core chamber is through the heavy door.")
	_showcase("reveal","signalkey","DAD'S PLAN","THE SIGNAL KEY","Built from everything people noticed. Dad loads it while you fight; then Gus's handwheel closes the master valve.",0,Color("ffdb77"))
	_update_hud()

func _core_door_open() -> bool:
	return dad_talked and signals>=_signals_needed()

func _core_door_missing() -> String:
	var needs: Array = []
	if not dad_talked: needs.append("talk to the man in the chair")
	var short: int = _signals_needed()-signals
	if short>0: needs.append("%d signal%s" % [short,"" if short==1 else "s"])
	return ", ".join(needs)

func _use_l4_door(thing: Dictionary) -> void:
	if str(thing.get("locked",""))!="" and not _core_door_open():
		sfx.play("clue")
		var d: Dictionary = level4.coreDoor
		var lines: Array = []
		if not dad_talked: lines.append("•  "+str(d.needDad))
		if signals<_signals_needed(): lines.append("•  "+str(d.needSignals) % [signals,_signals_needed()])
		_show_modal(str(d.title),str(d.text)+"\n\nStill needed:\n"+"\n".join(lines),str(d.footer),"reading")
		return
	sfx.play("door")
	state="loading"
	call_deferred("_change_place",str(thing.target),float(thing.get("targetX",120)))

# ----- OMNI's offer -----

func _show_offer() -> void:
	var o: Dictionary = level4.offer
	_show_menu_panel(str(o.title),str(o.body),[[str(o.refuse),_on_refuse],[str(o.accept),_on_accept]],str(o.footer),"offer")

func _on_refuse() -> void:
	call_deferred("_refuse_offer")

func _refuse_offer() -> void:
	offer_done=true
	_hide_overlays()
	state="playing"
	_play_pages(level4.refusePages,_start_boss)

func _on_accept() -> void:
	call_deferred("_accept_offer")

func _accept_offer() -> void:
	# Ending B: the easy ending. It plays out, then hands the choice back.
	effortless_seen=true
	_hide_overlays()
	state="playing"
	_play_pages(level4.endingBPages,_show_offer)

# ----- The Custodian -----

func _spawn_boss() -> void:
	boss=Custodian.new()
	boss.position=Vector2(830,400)
	world.add_child(boss)
	if boss_done:
		boss.defeated=true; boss.mode="wreck"; boss.sink=0.75; boss.phase=2; boss.health=0
		return
	# An invisible wall at its front: it can't be walked past, and shots that reach it strike it.
	boss_wall=StaticBody2D.new()
	boss_wall.position=Vector2(boss.front_x()+10.0,200)
	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size=Vector2(20,600)
	collider.shape=shape
	boss_wall.add_child(collider)
	world.add_child(boss_wall)

func _boss_live() -> bool:
	return level==4 and is_instance_valid(boss) and is_instance_valid(boss_wall)

func _boss_in_reach(reach: float) -> bool:
	var gap: float = boss.front_x()-player.position.x
	return facing>0 and gap>=-12.0 and gap<=reach+14.0

func _boss_drones_alive() -> int:
	return forest_enemies.filter(func(e): return is_instance_valid(e) and str(e.get_meta("kind",""))=="bossdrone").size()

func _start_boss() -> void:
	if not is_instance_valid(boss) or boss_done: return
	boss.start()
	sfx.play("roar")
	shake=maxf(shake,4.0)
	if is_instance_valid(campus_scene): campus_scene.screens_on=false
	for person in civilians: person.set_meta("typing",true)
	_notify(str(level4.boss.start)); note_timer=6.0
	objective_timer=0.0

func _update_boss(delta: float) -> void:
	if not is_instance_valid(boss): return
	var feet: Vector2 = player.position
	var events: Array = boss.think(delta,feet,_boss_drones_alive())
	if is_instance_valid(campus_scene) and boss.phase==2: campus_scene.key_progress=boss.key/100.0
	for event in events:
		match str(event):
			"wave": sfx.play("steam",0.05)
			"open":
				sfx.play("clang")
				_callout("STRIKE NOW!",Color("ffdb77"))
			"close": sfx.play("door")
			"launch": _launch_boss_drones()
			"warn":
				sfx.play("bot_charge",0.04)
				if note_timer<=0.5: _notify("A red ring under your feet: the floor is about to erupt. Get out of it!")
			"geyser":
				sfx.play("geyser",0.05)
				shake=maxf(shake,3.0)
				_dog_hazard(boss.geyser_x,60.0)
				if boss.geyser_hits(feet):
					_hurt(boss.geyser_x,false,"Scalding geyser! When a red ring appears under you, get out of it.",4.0)
			"key":
				sfx.play("restore_chime")
				_callout("SIGNAL KEY ACCEPTED",Color("6fe0a0"))
				_notify(str(level4.boss.key)); note_timer=6.0
			"crashed": _boss_crashed()
		if state!="playing": return
	var wave: Dictionary = boss.wave_hit(feet,_player_top())
	if not wave.is_empty():
		_hurt(float(wave.x)+20.0,true,"Steam! Jump the low waves, crouch (S) or roll under the high jets, or block toward the machine.",2.0)

func _launch_boss_drones() -> void:
	# Two fire drones out of the shoulder bays, each over its own half of the walkway.
	sfx.play("hunter_lock")
	for i in range(2):
		var drone = FireDrone.new()
		drone.setup({"left":120.0+i*260.0,"right":360.0+i*280.0,"y":250.0,"leash":40.0})
		drone.set_meta("kind","bossdrone"); drone.set_meta("low",true)
		drone.position.y=120.0
		world.add_child(drone)
		forest_enemies.append(drone)
		drone.create_tween().tween_property(drone,"position:y",250.0,0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_fx("ring",Vector2(boss.position.x-60.0+i*120.0,140.0),0.4,40.0,Color("ff9a5c"))
	if note_timer<=0.5: _notify(str(level4.boss.phase2))

func _clear_boss_drones() -> void:
	for enemy in forest_enemies.duplicate():
		if is_instance_valid(enemy) and str(enemy.get_meta("kind",""))=="bossdrone":
			forest_enemies.erase(enemy)
			enemy.queue_free()

func _damage_boss(amount: int) -> bool:
	# True when the hit did damage. Armored hits ring off the plating and break the combo.
	var result: String = boss.take(amount)
	var at: Vector2 = boss.position+(Vector2(-90,-110) if boss.phase==0 else Vector2(-40,-170))
	match result:
		"armored":
			sfx.play("block",0.05)
			if callout_timer<=0.2: _callout("ARMORED",Color("a9b7aa"))
			return false
		"hit":
			sfx.play("hit",0.06)
			_damage_number(at,amount)
			_burst(at,Color("9fe8ff"),6,10.0)
			return true
		"phase":
			_damage_number(at,amount)
			sfx.play("roar"); sfx.play("heavy")
			shake=maxf(shake,5.0); hitstop=0.15
			_flash(Color("7fd4c1"),0.3)
			_callout("PHASE %d: %s" % [boss.phase+1,boss.PHASE_NAMES[boss.phase]],Color("ffdb77"))
			_notify(str(level4.boss["phase%d" % (boss.phase+1)])); note_timer=6.0
			return true
		"defeated":
			_damage_number(at,amount)
			sfx.play("hunter_disabled"); sfx.play("roar")
			shake=maxf(shake,8.0); hitstop=0.25
			_flash(Color("ffffff"),0.5)
			_callout("THE CUSTODIAN IS DOWN",Color("7fd4c1"))
			_clear_boss_drones()
			return true
	return false

func _boss_crashed() -> void:
	if is_instance_valid(boss_wall): boss_wall.queue_free()
	boss_wall=null
	boss_done=true
	for person in civilians: person.remove_meta("typing")
	if is_instance_valid(campus_scene):
		campus_scene.clock_text="11:58"; campus_scene.wheel_fitted=true; campus_scene.key_progress=1.0
	_play_pages(level4.defeatPages,_after_defeat)

func _after_defeat() -> void:
	_notify("The master valve is on the far wall. Wade over and press E: forty-one turns.")
	note_timer=6.0
	objective_timer=6.0
	_update_hud()

# ----- The master valve, the ending and the epilogue -----

func _valve_total() -> int:
	return int(level4.valve.get("turns",41))

func _valve_line(turns: int) -> String:
	# The line for the latest milestone reached (0, 10, 20, 30, 40, 41).
	var best: int = -1
	for k in level4.valve.lines:
		if int(k)<=turns and int(k)>best: best=int(k)
	return str(level4.valve.lines[str(best)]) if best>=0 else ""

func _open_master_valve() -> void:
	if not boss_done:
		_notify("The Custodian is between you and the valve.")
		return
	if valve_turns>=_valve_total(): return
	sfx.play("panel_key")
	_enter_overlay("mastervalve")
	dim.visible=false
	valve_ui.total=_valve_total(); valve_ui.turns=valve_turns
	valve_ui.title=str(level4.valve.title); valve_ui.footer=str(level4.valve.footer)
	valve_ui.message=_valve_line(valve_turns); valve_ui.dad=valve_turns>=30
	valve_ui.visible=true
	valve_auto=0.55

func _turn_master() -> void:
	if state!="mastervalve" or valve_turns>=_valve_total(): return
	valve_turns+=1
	valve_ui.turns=valve_turns; valve_ui.turn()
	valve_ui.message=_valve_line(valve_turns)
	valve_ui.dad=valve_turns>=30
	if valve_turns==30: valve_auto=0.55
	if is_instance_valid(campus_scene): campus_scene.wheel_turn+=TAU/5.0
	sfx.play("crank",0.06)
	if valve_turns%10==0: sfx.play("rank")
	if valve_turns>=_valve_total():
		sfx.play("restore_chime"); sfx.play("water_spray")
		get_tree().create_timer(1.2).timeout.connect(_finish_valve)

func _finish_valve() -> void:
	if state!="mastervalve": return
	valve_ui.visible=false
	if is_instance_valid(campus_scene):
		campus_scene.powered_down=true; campus_scene.clock_text="11:59"
	_play_pages(level4.endingPages,_win_level4)

func _win_level4() -> void:
	if progress_written: return
	progress_written=true
	_finish_level()
	var findable: int = 0
	for id in level4.places:
		findable+=level4.places[id].things.filter(func(t): return t.kind=="clue").size()
	results_title=str(level4.results.title)
	results_text="Signals gathered: %d of %d   (%d required)\nAlarms raised: %d   •   Silent takedowns: %d%s\nThe Custodian: down   •   Master valve: %d / %d turns\nTime: %d seconds   •   Hits taken: %d   •   Best combo: %d hits%s" % [signals,findable,_signals_needed(),alarms_raised,takedowns,"   •   GHOST" if ghost_awarded else "",valve_turns,_valve_total(),int(elapsed),damage_taken,best_combo,"\n\nYou also saw Ending B: Effortless." if effortless_seen else ""]
	results_footer=str(level4.results.footer)
	sfx.play("door")
	_show_results()

func _play_epilogue() -> void:
	_play_pages(level4.epiloguePages,_show_finale)

func _show_finale() -> void:
	var f: Dictionary = level4.final
	sfx.play("restore_chime")
	_show_card(str(f.kicker),str(f.title),str(f.subtitle)+"\n\n"+_team_line(),str(f.footer),"finale")

func _team_line(two_lines: bool = false) -> String:
	# "A game by A, B, C and D". On the narrow main menu it breaks after the second name, so no name is split.
	var names: Array = TEAM.duplicate()
	var last: String = str(names.pop_back())
	if names.is_empty(): return "A game by "+last
	var line: String = "A game by "
	for i in range(names.size()):
		line+=str(names[i])+(", " if i<names.size()-1 else "")
		if two_lines and i==1 and names.size()>2: line=line.strip_edges()+"\n"
	return line+" and "+last

# ---------- Achievements ----------

func _charge_time() -> float:
	# The Champion's Headband charges power attacks twice as fast.
	return CHARGE_TIME*0.5 if _wearing("headband") else CHARGE_TIME

func _style_table(kind: String) -> Array:
	return COAT_COLORS if kind=="coat" else (SCARF_COLORS if kind=="scarf" else BANDANA_COLORS)

func _style_ok(kind: String, index: int) -> bool:
	# A color is usable when it needs no achievement, or its achievement is unlocked.
	var table: Array = _style_table(kind)
	if index<0 or index>=table.size(): return false
	return table[index].size()<3 or achievements.has(str(table[index][2]))

func _next_style(kind: String, index: int, direction: int) -> int:
	var size: int = _style_table(kind).size()
	for step in range(1,size+1):
		var next: int = posmod(index+direction*step,size)
		if _style_ok(kind,next): return next
	return index

func _locked_note(kind: String) -> String:
	var locked: Array = _style_table(kind).filter(func(c): return c.size()>2 and not achievements.has(str(c[2])))
	if locked.is_empty(): return ""
	return "\n%d more unlock with achievements (main menu → Achievements)." % locked.size()

func _unlock(id: String, pop_up: bool = true) -> bool:
	# Saves the achievement, hands its reward over at once (gear goes straight into your kit, colors appear on
	# the Gear & Style screen) and queues the pop-up (not for ones earned by finishing a level: the results
	# list those). False if it was already unlocked.
	if achievements.has(id): return false
	var info: Dictionary = Achievements.find(id)
	if info.is_empty(): return false
	achievements[id]=true
	if str(info.reward.kind)=="gear": gear_owned[str(info.reward.id)]=true
	level_unlocks.append(id)
	if pop_up: toast_queue.append(info)
	_write_save()
	if sfx!=null: sfx.play("star")
	return true

func _count_fetch() -> void:
	# Scrap Scout brings you counts toward Fetch! across every game.
	lifetime["fetches"]=int(lifetime.get("fetches",0))+1
	if int(lifetime.fetches)>=Achievements.FETCH_GOAL and _unlock("fetch"): return
	_write_save()

func _update_toast(delta: float) -> void:
	# Each pop-up fades in, holds for about 4 seconds and fades out; the next one waits its turn.
	if toast==null: return
	if toast_timer>0.0:
		toast_timer-=delta
		toast.modulate.a=clampf(minf(toast_timer/0.4,(4.2-toast_timer)/0.25),0.0,1.0)
		if toast_timer<=0.0: toast.visible=false
	elif not toast_queue.is_empty():
		var info: Dictionary = toast_queue.pop_front()
		toast_name.text=str(info.name)
		toast_reward.text="Unlocked: %s" % str(info.reward.name)
		toast.visible=true; toast.modulate.a=0.0
		toast.reset_size()
		toast_timer=4.2

# ---------- Scores and leaderboards ----------

func _level_score() -> Dictionary:
	# The level just finished: a clear bonus, seconds under par, signals, best combo, a fists-only bonus and
	# (Level 4) a no-alarm bonus, minus hits taken and alarms. Never below 500.
	var bits: Array = [["Clear",CLEAR_POINTS]]
	bits.append(["Time",int(maxf(0.0,float(PAR_TIME[level-1])-elapsed))*TIME_POINTS])
	bits.append(["Signals",signals*SIGNAL_POINTS])
	bits.append(["Combo",best_combo*COMBO_POINTS])
	if level_shots==0: bits.append(["Fists only",FISTS_POINTS])
	if level==4 and alarms_raised==0: bits.append(["No alarms",GHOST_POINTS])
	if damage_taken>0: bits.append(["Hits",-damage_taken*HIT_COST])
	if level==4 and alarms_raised>0: bits.append(["Alarms",-alarms_raised*ALARM_COST])
	var total: int = 0
	var text: Array = []
	for bit in bits:
		total+=int(bit[1])
		if int(bit[1])!=0: text.append("%s %s%s" % [bit[0],"+" if int(bit[1])>0 else "−",Leaderboard.format_score(absi(int(bit[1])))])
	return {"score":maxi(500,total),"text":"   ·   ".join(text)}

func _full_run() -> bool:
	var levels: Dictionary = run_stats.get("levels",{})
	return levels.has(1) and levels.has(2) and levels.has(3) and levels.has(4)

func _finish_level() -> void:
	# Called once when a level is won: scores it, records it for this run and checks the achievements that
	# finishing it can earn. The scores are posted when the results screen opens.
	var result: Dictionary = _level_score()
	var levels: Dictionary = run_stats.get("levels",{})
	levels[level]={"score":int(result.score),"time":elapsed,"hits":damage_taken,"shots":level_shots}
	run_stats["levels"]=levels
	pending_scores=[["level%d" % level,int(result.score),elapsed,level_shots==0,str(result.text)]]
	if level<=3: _unlock("level%d" % level,false)
	if damage_taken==0: _unlock("untouchable",false)
	if level==4:
		_unlock("finish",false)
		if alarms_raised==0: _unlock("ghost",false)
		if _full_run():
			var total: int = 0
			var time: float = 0.0
			var shots: int = 0
			for n in [1,2,3,4]:
				total+=int(levels[n].score); time+=float(levels[n].time); shots+=int(levels[n].shots)
			pending_scores.append(["run",total,time,shots==0,""])
			if shots==0: _unlock("fists",false)
			if dog_joined: _unlock("good_dog",false)
			if time<Achievements.SPEED_GOAL: _unlock("speed",false)

func _post_scores() -> String:
	# Adds this level's scores to the leaderboards (and the online board, if set up) and returns the lines the
	# results screen shows: score, its breakdown and rank, then any achievements unlocked during the level.
	var lines: Array = []
	for entry in pending_scores:
		var rank: int = leaderboard.submit(str(entry[0]),player_name,int(entry[1]),float(entry[2]),bool(entry[3]))
		var where: String = "   •   #%d on %s" % [rank,"this device" if not leaderboard.online_enabled() else "this device (also sent online)"] if rank>0 else ""
		if str(entry[0])=="run":
			lines.append("FULL RUN SCORE: %s   (%s)%s%s" % [Leaderboard.format_score(int(entry[1])),Leaderboard.format_time(float(entry[2])),"   •   FISTS ONLY" if bool(entry[3]) else "",where])
		else:
			lines.append("SCORE: %s%s\n%s" % [Leaderboard.format_score(int(entry[1])),where,str(entry[4])])
	pending_scores.clear()
	var unlocked: Array = level_unlocks.map(func(id): return "%s → %s" % [Achievements.find(str(id)).name,Achievements.find(str(id)).reward.name])
	if not unlocked.is_empty(): lines.append("★ UNLOCKED: "+"   •   ".join(unlocked))
	level_unlocks.clear()
	return "\n\n"+"\n".join(lines)

func _show_name_entry(then: Callable, title: String = "YOUR NAME", text: String = "") -> void:
	# A name box for the leaderboards on the menu panel. Enter saves; Esc keeps the current name (or PLAYER).
	name_then=then
	var keep: String = player_name if player_name!="" else "PLAYER"
	if text=="": text="The name shown next to your scores (up to 12 letters or numbers)."
	_show_menu_panel(title,text,[["Save name",_on_name_saved.bind(false)]],"Type your name   •   Enter: save   •   Esc: keep \"%s\"" % keep,"name_entry")
	name_edit=LineEdit.new()
	name_edit.max_length=Leaderboard.MAX_NAME
	name_edit.text=player_name
	name_edit.placeholder_text="PLAYER"
	name_edit.custom_minimum_size=Vector2(0,42)
	name_edit.add_theme_font_size_override("font_size",20)
	name_edit.text_submitted.connect(func(_text): _on_name_saved(false))
	menu_buttons.add_child(name_edit)
	menu_buttons.move_child(name_edit,0)
	call_deferred("_focus_name_edit")

func _focus_name_edit() -> void:
	if is_instance_valid(name_edit) and name_edit.is_visible_in_tree():
		name_edit.grab_focus()
		name_edit.caret_column=name_edit.text.length()

func _on_name_saved(keep: bool) -> void:
	if state!="name_entry": return
	var typed: String = name_edit.text if is_instance_valid(name_edit) and not keep else player_name
	player_name=Leaderboard.clean_name(typed)
	_write_save()
	sfx.play("switch")
	var then: Callable = name_then
	name_then=Callable()
	if then.is_valid(): then.call()
	else: _show_main_menu()

func _open_wide(title: String, subtitle: String, mode: String) -> void:
	_enter_overlay(mode)
	for child in wide_column.get_children():
		wide_column.remove_child(child); child.queue_free()
	var heading: Label = Label.new(); heading.text=title
	heading.add_theme_font_size_override("font_size",26); heading.add_theme_color_override("font_color",Color("e5d2a8"))
	wide_column.add_child(heading)
	var sub: Label = Label.new(); sub.text=subtitle; sub.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size",13); sub.add_theme_color_override("font_color",Color("a9b7aa"))
	wide_column.add_child(sub)
	wide_panel.visible=true
	wide_panel.set_deferred("size",Vector2(900,0))

func _wide_label(text: String, font_size: int, color: Color, width: float = 0.0) -> Label:
	var label: Label = Label.new(); label.text=text
	label.add_theme_font_size_override("font_size",font_size); label.add_theme_color_override("font_color",color)
	if width>0.0:
		label.custom_minimum_size=Vector2(width,0); label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return label

func _wide_buttons(buttons: Array) -> HBoxContainer:
	# A row of menu-style buttons: [text, action].
	var row: HBoxContainer = HBoxContainer.new(); row.add_theme_constant_override("separation",8)
	for entry in buttons:
		var button: Button = _menu_button(str(entry[0]),entry[1])
		button.custom_minimum_size=Vector2(0,34); button.add_theme_font_size_override("font_size",15)
		row.add_child(button)
	return row

func _close_wide() -> void:
	sfx.play("switch")
	if state=="leaderboard" and board_return=="won": _show_results()
	else: _show_main_menu()

func _show_achievements() -> void:
	_open_wide("ACHIEVEMENTS","%d of %d unlocked. Every achievement unlocks something: gear and colors are yours in every new game, on the Gear & Style screen (Tab)." % [achievements.size(),Achievements.LIST.size()],"achievements")
	var grid: GridContainer = GridContainer.new(); grid.columns=3
	grid.add_theme_constant_override("h_separation",18); grid.add_theme_constant_override("v_separation",5)
	for info in Achievements.LIST:
		var got: bool = achievements.has(str(info.id))
		var how: String = str(info.how)
		if str(info.id)=="fetch" and not got: how+="  (%d / %d)" % [mini(int(lifetime.get("fetches",0)),Achievements.FETCH_GOAL),Achievements.FETCH_GOAL]
		grid.add_child(_wide_label(("★  " if got else "☆  ")+str(info.name),14,Color("ffdb77") if got else Color("b8b29f"),165))
		grid.add_child(_wide_label(how,13,Color("d8d0b9") if got else Color("9a9a8c"),425))
		grid.add_child(_wide_label(("✓ " if got else "○ ")+str(info.reward.name),13,Color("7fd4c1") if got else Color("7d877f"),230))
	wide_column.add_child(grid)
	var row: HBoxContainer = _wide_buttons([["Back",_close_wide]])
	row.add_child(_wide_label("   Esc: back",12,Color("8dcab8")))
	wide_column.add_child(row)
	call_deferred("_focus_menu_button",row.get_child(0))

func _show_leaderboards(back: String = "menu", board: String = "") -> void:
	# Tabs for the five boards; the focused tab's board shows below, from this device and (if set up) online.
	board_return=back
	if board!="": board_shown=board
	var online_note: String = "Online board: on, shared by everyone who plays this build." if leaderboard.online_enabled() else "Scores are kept on this device. (An online board can be switched on: see PUBLISHING.md.)"
	_open_wide("LEADERBOARDS","Playing as %s.   %s\nScore: 5,000 for the clear + 5 per second under par + 150 per signal + 40 per combo hit + 1,500 if you never fired − 200 per hit taken. Level 4: +1,000 with no alarms, − 300 per alarm." % [player_name if player_name!="" else "PLAYER (not set yet)",online_note],"leaderboard")
	var tabs: HBoxContainer = HBoxContainer.new(); tabs.add_theme_constant_override("separation",6)
	var focus_button: Button = null
	for entry in Leaderboard.BOARDS:
		var id: String = str(entry[0])
		var label: String = "Full Run" if id=="run" else "Level %s" % id.substr(5)
		var button: Button = _menu_button(label,_show_board.bind(id))
		button.custom_minimum_size=Vector2(150,34); button.add_theme_font_size_override("font_size",15)
		button.alignment=HORIZONTAL_ALIGNMENT_CENTER
		button.focus_entered.connect(_show_board.bind(id))
		tabs.add_child(button)
		if id==board_shown: focus_button=button
	wide_column.add_child(tabs)
	board_area=VBoxContainer.new(); board_area.add_theme_constant_override("separation",6)
	board_area.custom_minimum_size=Vector2(0,262)
	wide_column.add_child(board_area)
	var row: HBoxContainer = _wide_buttons([["Change name",_change_name],["Back",_close_wide]])
	row.add_child(_wide_label("   ← → switch boards   •   ↑ ↓ to the buttons   •   Esc: back",12,Color("8dcab8")))
	wide_column.add_child(row)
	_show_board(board_shown)
	call_deferred("_focus_menu_button",focus_button)

func _show_board(id: String) -> void:
	# Offline: this device's top 10. Online: the shared top 10 and this device's, side by side.
	if not is_instance_valid(board_area): return
	board_shown=id
	for child in board_area.get_children():
		board_area.remove_child(child); child.queue_free()
	board_area.add_child(_wide_label(Leaderboard.title_of(id).to_upper(),17,Color("e5d2a8")))
	if not leaderboard.online_enabled():
		board_area.add_child(_wide_label("ON THIS DEVICE",12,Color("7fd4c1")))
		board_area.add_child(_board_grid(leaderboard.entries(id),false))
		return
	var columns: HBoxContainer = HBoxContainer.new(); columns.add_theme_constant_override("separation",40)
	var left: VBoxContainer = VBoxContainer.new(); left.add_theme_constant_override("separation",6)
	left.add_child(_wide_label("ONLINE  ·  EVERYONE",12,Color("7fd4c1")))
	if leaderboard.online.has(id): left.add_child(_board_grid(leaderboard.online[id],true))
	elif online_failed.get(id,false): left.add_child(_wide_label("Couldn't reach the online board right now.",13,Color("d88a6a"),380))
	else:
		left.add_child(_wide_label("Loading…",13,Color("a9b7aa")))
		leaderboard.fetch(id)
	var right: VBoxContainer = VBoxContainer.new(); right.add_theme_constant_override("separation",6)
	right.add_child(_wide_label("ON THIS DEVICE",12,Color("7fd4c1")))
	right.add_child(_board_grid(leaderboard.entries(id),true))
	columns.add_child(left); columns.add_child(right)
	board_area.add_child(columns)

func _board_grid(list: Array, compact: bool) -> Control:
	# Rank, name, score, time and a FISTS ONLY tag; your own best row is marked. `compact` fits two side by side.
	if list.is_empty(): return _wide_label("No scores yet. Finish %s to post one." % ("a full run" if board_shown=="run" else "this level"),13,Color("9a9a8c"),380)
	var grid: GridContainer = GridContainer.new(); grid.columns=5
	grid.add_theme_constant_override("h_separation",12 if compact else 26); grid.add_theme_constant_override("v_separation",1)
	var widths: Array = [26,118,70,52,70] if compact else [34,170,90,70,160]
	var mine: bool = false
	for i in range(mini(Leaderboard.MAX_ENTRIES,list.size())):
		var e: Dictionary = list[i]
		var you: bool = not mine and player_name!="" and str(e.name)==player_name
		if you: mine=true
		var color: Color = Color("ffdb77") if i==0 else (Color("f1e6c8") if you else Color("d8d0b9"))
		grid.add_child(_wide_label("%d." % (i+1),14,color,widths[0]))
		grid.add_child(_wide_label(str(e.name),14,color,widths[1]))
		var score: Label = _wide_label(Leaderboard.format_score(int(e.score)),14,color,widths[2])
		score.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(score)
		grid.add_child(_wide_label(Leaderboard.format_time(float(e.time)),14,color,widths[3]))
		var tag: String = ("FISTS" if compact else "FISTS ONLY") if bool(e.get("fists",false)) else ""
		if you: tag+=("  " if tag!="" else "")+"◂ you"
		grid.add_child(_wide_label(tag,11 if compact else 12,Color("7fd4c1"),widths[4]))
	return grid

func _on_online_loaded(board: String, _entries: Array, ok: bool) -> void:
	online_failed[board]=not ok
	if state=="leaderboard" and board==board_shown: _show_board(board)

func _change_name() -> void:
	_show_name_entry(func(): _show_leaderboards(board_return,board_shown))
