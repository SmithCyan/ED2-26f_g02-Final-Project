extends RefCounted
## Every achievement, in the order the Achievements screen lists them. Unlocks are saved in the progress file
## (user://dry_city_progress.json, key "achievements") and last across every new game.
##
## Each one unlocks something you can use: `reward.kind` is "gear" (an item in game.gd's GEAR, added to every
## new game from then on) or "coat" / "scarf" / "bandana" (a color in game.gd's COAT_COLORS, SCARF_COLORS or
## BANDANA_COLORS whose third entry is this achievement's id). Pick them on the Gear & Style screen (Tab).
##
## To add one: append an entry here, add its reward (a GEAR item with "unlock": id, or a color row ending in id),
## then call `_unlock("your_id")` in game.gd where it is earned.

const LIST: Array = [
	{"id": "level1", "name": "Out of the Dust", "how": "Finish Level 1, Empty City.",
		"reward": {"kind": "coat", "name": "Sunset orange jacket"}},
	{"id": "level2", "name": "Deep Water", "how": "Finish Level 2, the seabed.",
		"reward": {"kind": "scarf", "name": "Ocean blue scarf"}},
	{"id": "level3", "name": "Firebreak", "how": "Finish Level 3, the burning forest.",
		"reward": {"kind": "bandana", "name": "Ember orange bandana (Scout)"}},
	{"id": "finish", "name": "Open the Valve", "how": "Finish the whole game.",
		"reward": {"kind": "coat", "name": "Valve gold jacket"}},
	{"id": "fists", "name": "Bare Knuckles", "how": "Finish Levels 1 to 4 in one run with fists only: not one pistol or SMG round. (EMPs, Surge and Scout are fine.)",
		"reward": {"kind": "gear", "id": "headband", "name": "Champion's Headband (head gear)"}},
	{"id": "untouchable", "name": "Untouchable", "how": "Finish any level without taking a single hit.",
		"reward": {"kind": "gear", "id": "riot", "name": "Riot Plate (body gear)"}},
	{"id": "good_dog", "name": "Good Dog", "how": "Finish the whole game with Scout at your side.",
		"reward": {"kind": "bandana", "name": "Royal purple bandana (Scout)"}},
	{"id": "ghost", "name": "Ghost of the Ridge", "how": "Finish Level 4 without raising a single alarm.",
		"reward": {"kind": "coat", "name": "Shadow black jacket"}},
	{"id": "combo", "name": "Combo Artist", "how": "Land a 20-hit combo.",
		"reward": {"kind": "scarf", "name": "Neon pink scarf"}},
	{"id": "parry", "name": "Iron Wall", "how": "Parry 15 attacks in one run.",
		"reward": {"kind": "coat", "name": "Steel grey jacket"}},
	{"id": "smg", "name": "Full Auto", "how": "Convert your pistol into an SMG at the Level 3 ranger bench.",
		"reward": {"kind": "scarf", "name": "Brass scarf"}},
	{"id": "speed", "name": "Against the Clock", "how": "Finish the whole game in under 60 minutes of total play time.",
		"reward": {"kind": "coat", "name": "Racing lime jacket"}},
	{"id": "fetch", "name": "Fetch!", "how": "Scout fetches 25 scrap for you, counted across all your games.",
		"reward": {"kind": "bandana", "name": "Sky blue bandana (Scout)"}},
]

## Run-long and lifetime goals, used by the checks in game.gd and shown as progress on the Achievements screen.
const COMBO_GOAL: int = 20
const PARRY_GOAL: int = 15
const FETCH_GOAL: int = 25
const SPEED_GOAL: float = 3600.0

static func find(id: String) -> Dictionary:
	for entry in LIST:
		if str(entry.id) == id: return entry
	return {}

static func ids() -> Array:
	return LIST.map(func(entry): return str(entry.id))
