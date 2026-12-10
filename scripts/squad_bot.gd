extends "res://scripts/actor.gd"
## Squad machines: four kinds of fighting machine that share this script, placed by `SQUADS` in game.gd (and
## called in as reinforcements when a Level 4 alarm goes off). Each one asks for a different part of your moveset:
##   riot     RIOT BOT. A shield up front: hits from the front ring off it ("BLOCKED"), unless they are guard
##            breakers (power attack, combo finisher, slam, EMP, Signal Surge, a parry), which knock the shield
##            aside for a couple of seconds. Hits from behind always land, and it is slow to turn around.
##            Attacks with a shield bash (blockable).
##   crawler  SCRAP CRAWLER. Small, fast and in packs. Crouches ("!"), then leaps at you (blockable).
##   lancer   LANCER. Keeps its distance and fires slow energy bolts: block one, jump it, or tap K as it
##            arrives to PARRY it straight back at the machines.
##   crusher  CRUSHER. Big and armored: everything does half damage until its ground slam misses. The slam
##            (two hearts, "!!") can't be blocked: jump it or roll through it. After a slam it is stuck, its
##            core open, and takes full damage.
## Health, hit flash, loot and death are handled by game.gd (`_damage_forest_enemy`); this script owns movement,
## timing, hit tests and drawing.
const KINDS: Dictionary = {
	"riot": {"hp": 10, "speed": 58.0, "detect": 300.0, "reach": 50.0},
	"crawler": {"hp": 3, "speed": 125.0, "detect": 280.0, "reach": 44.0},
	"lancer": {"hp": 6, "speed": 75.0, "detect": 420.0, "reach": 46.0},
	"crusher": {"hp": 18, "speed": 36.0, "detect": 280.0, "reach": 60.0},
}
const BOLT_SPEED: float = 240.0
const BOLT_Y: float = -28.0
const BOLT_LIFE: float = 2.6
const TURN_DELAY: float = 0.7
const SLAM_REACH: float = 125.0

var kind: String = "riot"
var max_health: int = 10
## patrol · chase · windup · attack · recover · open (riot: shield knocked aside) · stuck (crusher: after a slam)
var mode: String = "patrol"
var timer: float = 0.0
var attack_cd: float = 0.0
## An attack hits (or is blocked) once.
var resolved: bool = false
var clock: float = 0.0
var patrol_range: float = 50.0
## How far past its patrol range it will chase you before giving up.
var leash: float = 180.0
var behind_time: float = 0.0
var leap_dir: float = 1.0
## Lancer bolts in world coordinates: {x, y, dir, t, speed, reflected}.
var bolts: Array = []

func setup(config: Dictionary, hp_scale: float = 1.0) -> void:
	kind = str(config.get("kind", "riot"))
	role = "squad"
	position = Vector2(float(config.x), float(config.get("base", 412)) - 12.0)
	home_x = float(config.x)
	patrol_range = float(config.get("range", 50))
	leash = float(config.get("leash", 180))
	max_health = maxi(1, int(round(float(KINDS[kind].hp) * hp_scale)))
	health = int(config.get("hp", max_health))
	facing = float(config.get("facing", -1))
	patrol = facing
	# A pack doesn't all jump at once.
	attack_cd = 0.4 + fmod(absf(home_x), 7.0) * 0.12

func _ready() -> void:
	super._ready()
	collision_layer = 4
	for child in get_children():
		if child is CollisionShape2D:
			match kind:
				"crawler":
					child.shape.size = Vector2(26, 34); child.position.y = -17
				"crusher":
					child.shape.size = Vector2(46, 60); child.position.y = -30
				_:
					child.shape.size = Vector2(24, 46); child.position.y = -23

func stat(key: String) -> float:
	return float(KINDS[kind][key])

func think(delta: float, target: Vector2) -> String:
	# Moves the machine and returns the event that began this step: "windup", "attack", "fire" or "slam".
	clock += delta
	timer = maxf(0.0, timer - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	_move_bolts(delta)
	var event: String = ""
	var dx: float = target.x - position.x
	var low: float = home_x - patrol_range - leash
	var high: float = home_x + patrol_range + leash
	var aware: bool = absf(target.y - position.y) < 60.0 and absf(dx) < stat("detect") and target.x > low - 80.0 and target.x < high + 80.0
	var walk: float = 0.0
	var airborne: bool = kind == "crawler" and mode == "attack"
	match mode:
		"windup":
			if kind != "riot" and absf(dx) > 1.0: facing = signf(dx)
			if timer <= 0.0: event = _release()
		"attack":
			if kind == "crawler":
				if is_on_floor() and timer < 0.7:
					mode = "recover"; timer = 0.5; attack_cd = 1.3; airborne = false
			elif timer <= 0.0:
				if kind == "crusher":
					mode = "stuck"; timer = 1.8; attack_cd = 1.6
				else:
					mode = "recover"; timer = 0.6; attack_cd = 1.3
		"recover", "open", "stuck":
			if timer <= 0.0: mode = "chase" if aware else "patrol"
		_:
			if aware:
				mode = "chase"
				walk = _chase(delta, dx)
				if attack_cd <= 0.0 and is_on_floor(): event = _maybe_attack(dx)
			else:
				mode = "patrol"
				behind_time = 0.0
				if absf(position.x - home_x) > patrol_range: patrol = signf(home_x - position.x)
				walk = patrol * stat("speed") * 0.45
				facing = patrol
	if (walk > 0.0 and position.x >= high) or (walk < 0.0 and position.x <= low): walk = 0.0
	# A crawler that has just leapt keeps the leap's speed (it is set on the release frame, above).
	if kind == "crawler" and mode == "attack": airborne = true
	if not airborne:
		velocity.x = walk
	velocity.y += 1500.0 * delta
	move_and_slide()
	animate(delta)
	return event

func _chase(delta: float, dx: float) -> float:
	var toward: float = signf(dx) if absf(dx) > 1.0 else facing
	var speed: float = stat("speed")
	match kind:
		"riot":
			# Slow to turn: you have a moment behind it before the shield comes around.
			if toward != facing:
				behind_time += delta
				if behind_time >= TURN_DELAY:
					facing = toward; behind_time = 0.0
				return 0.0
			behind_time = 0.0
			return facing * speed if absf(dx) > 44.0 else 0.0
		"lancer":
			facing = toward
			if absf(dx) < 180.0: return -toward * speed
			if absf(dx) > 320.0: return toward * speed * 0.8
			return 0.0
		"crawler":
			# Each crawler in a pack hangs back a different distance, so the pack spreads out around you.
			facing = toward
			return toward * speed if absf(dx) > 50.0 + fmod(absf(home_x), 120.0) * 0.5 else 0.0
		_:
			facing = toward
			return toward * speed if absf(dx) > 70.0 else 0.0

func _maybe_attack(dx: float) -> String:
	var gap: float = absf(dx)
	var ready: bool = false
	match kind:
		"riot": ready = gap < 56.0 and signf(dx) == facing
		"crawler": ready = gap < 170.0
		"lancer": ready = gap < 400.0
		"crusher": ready = gap < 120.0
	if not ready: return ""
	mode = "windup"; resolved = false
	timer = {"riot": 0.45, "crawler": 0.4, "lancer": 0.65, "crusher": 1.0}[kind]
	leap_dir = signf(dx) if gap > 1.0 else facing
	return "windup"

func _release() -> String:
	resolved = false
	match kind:
		"riot":
			mode = "attack"; timer = 0.18
			return "attack"
		"crawler":
			mode = "attack"; timer = 0.9
			velocity = Vector2(leap_dir * 300.0, -360.0)
			return "attack"
		"lancer":
			bolts.append({"x": position.x + facing * 22.0, "y": position.y + BOLT_Y, "dir": facing, "t": 0.0, "speed": BOLT_SPEED, "reflected": false})
			mode = "recover"; timer = 0.5; attack_cd = 2.3
			return "fire"
	mode = "attack"; timer = 0.2
	return "slam"

func interrupt() -> void:
	# A stun cancels an attack that is winding up or still in progress (a leaping crawler still lands).
	if mode in ["windup", "attack"]:
		resolved = true
		if not (kind == "crawler" and mode == "attack" and not is_on_floor()):
			mode = "recover"; timer = 0.4

func shield_blocks(from_x: float) -> bool:
	return kind == "riot" and mode != "open" and (from_x - position.x) * facing > 0.0

func break_guard() -> void:
	mode = "open"; timer = 2.2; resolved = true
	behind_time = 0.0

func exposed() -> bool:
	return kind != "crusher" or mode == "stuck"

func hits(feet: Vector2) -> bool:
	if mode != "attack" or resolved: return false
	match kind:
		"riot":
			var ahead: float = (feet.x - position.x) * facing
			return ahead > -6.0 and ahead < 62.0 and absf(feet.y - position.y) < 32.0
		"crawler":
			return absf(feet.x - position.x) < 24.0 and absf(feet.y - position.y) < 40.0
		"crusher":
			# The shockwave runs along the ground: anyone in the air is clear of it.
			return absf(feet.x - position.x) < SLAM_REACH and feet.y > position.y - 14.0 and absf(feet.y - position.y) < 40.0
	return false

func punchable(feet: Vector2, player_facing: float) -> bool:
	var offset: float = (position.x - feet.x) * player_facing
	return offset >= -4.0 and offset <= stat("reach") and absf(position.y - feet.y) < 34.0

func bolt_hit(feet: Vector2) -> int:
	# The index of a bolt (not one sent back) passing through the player's body, or -1.
	for i in range(bolts.size()):
		var b: Dictionary = bolts[i]
		if not b.reflected and absf(float(b.x) - feet.x) < 14.0 and float(b.y) > feet.y - 46.0 and float(b.y) < feet.y - 2.0:
			return i
	return -1

func reflect(index: int) -> void:
	var b: Dictionary = bolts[index]
	b.dir = -float(b.dir); b.reflected = true; b.speed = BOLT_SPEED * 1.7; b.t = 0.0

func _move_bolts(delta: float) -> void:
	for b in bolts.duplicate():
		b.t = float(b.t) + delta
		b.x = float(b.x) + float(b.dir) * float(b.speed) * delta
		if float(b.t) > BOLT_LIFE: bolts.erase(b)
	if not bolts.is_empty(): queue_redraw()

func _draw() -> void:
	var f: float = facing
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 22.0 if kind == "crusher" else 13.0, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO)
	var flash: bool = hurt > 0.0 and int(hurt * 20.0) % 2 == 0
	match kind:
		"riot": _draw_riot(f, flash)
		"crawler": _draw_crawler(f, flash)
		"lancer": _draw_lancer(f, flash)
		"crusher": _draw_crusher(f, flash)
	# Warning mark, and a small health bar once it's been hurt.
	var top: float = {"crawler": -34.0, "crusher": -82.0}.get(kind, -64.0)
	if mode == "windup":
		var mark: String = "!!" if kind == "crusher" else "!"
		var color: Color = Color("ff5a3c") if kind == "crusher" else Color("ffdb77")
		draw_string(ThemeDB.fallback_font, Vector2(-4.0 * mark.length(), top), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)
	if health < max_health and health > 0:
		var w: float = 34.0 if kind == "crusher" else 24.0
		draw_rect(Rect2(-w / 2.0, top + 4.0, w, 3.0), Color(0.08, 0.08, 0.08, 0.8))
		draw_rect(Rect2(-w / 2.0, top + 4.0, w * float(health) / float(max_health), 3.0), Color("e0573e"))
	for b in bolts:
		var at: Vector2 = Vector2(float(b.x), float(b.y)) - position
		var glow: Color = Color("ffb35c") if b.reflected else Color("7fe0ff")
		draw_line(at, at - Vector2(float(b.dir) * 16.0, 0), Color(glow, 0.45), 4)
		draw_circle(at, 7.0, Color(glow, 0.3))
		draw_circle(at, 4.0, glow)
		draw_circle(at, 2.0, Color("f4fbff"))

func _paint(c: Color, flash: bool) -> Color:
	return c.lightened(0.6) if flash else c

func _legs(f: float, x: float, color: Color, length: float) -> void:
	var swing: float = sin(phase) * 5.0 if absf(velocity.x) > 1.0 else 0.0
	draw_line(Vector2(x - 4, -length), Vector2(x - 4 + swing, 0), color, 4)
	draw_line(Vector2(x + 4, -length), Vector2(x + 4 - swing, 0), color, 4)

func _draw_riot(f: float, flash: bool) -> void:
	var steel: Color = _paint(Color("5f6b75"), flash)
	var dark: Color = _paint(Color("2a3036"), flash)
	_legs(f, 0, dark, 14)
	draw_rect(Rect2(-11, -40, 22, 27), steel)
	draw_rect(Rect2(-11, -40, 22, 27), dark, false, 1.5)
	draw_rect(Rect2(-8, -51, 16, 11), steel)
	draw_line(Vector2(-6 * f + f * 2, -46), Vector2(f * 7, -46), Color("e0573e"), 2.5)
	draw_rect(Rect2(-7, -34, 14, 4), Color("c9b458"))
	if mode == "open":
		# Shield knocked aside: hanging low and turned away, the body wide open.
		var s: Vector2 = Vector2(-f * 16, -18)
		draw_colored_polygon(PackedVector2Array([s + Vector2(-4, -12), s + Vector2(4, -14), s + Vector2(6, 10), s + Vector2(-2, 12)]), _paint(Color("2b3a44"), flash))
		draw_arc(Vector2(0, -28), 16, 0, TAU, 16, Color(1.0, 0.86, 0.47, 0.25 + 0.2 * sin(clock * 12.0)), 2)
		return
	var push: float = 8.0 if mode == "attack" else (-3.0 if mode == "windup" else 0.0)
	var x: float = f * (14.0 + push)
	var glass: Color = _paint(Color("2b3a44"), flash)
	draw_rect(Rect2(x - 4, -50, 8, 46), glass)
	for i in range(4):
		draw_line(Vector2(x - 4, -44 + i * 11), Vector2(x + 4, -40 + i * 11), Color("c9b458"), 2)
	draw_rect(Rect2(x - 4, -50, 8, 46), Color("8a9aa4"), false, 1.5)

func _draw_crawler(f: float, flash: bool) -> void:
	var rust: Color = _paint(Color("8a5a3a"), flash)
	var dark: Color = _paint(Color("3b2a20"), flash)
	var crouch: float = 4.0 if mode == "windup" else 0.0
	var step: float = sin(phase * 1.6) * 3.0 if absf(velocity.x) > 1.0 else 0.0
	var body: Vector2 = Vector2(0, -13 + crouch)
	for i in range(4):
		var side: float = -1.0 if i < 2 else 1.0
		var reach: float = 9.0 + (i % 2) * 6.0
		var foot: Vector2 = Vector2(side * reach + (step if i % 2 == 0 else -step), 0)
		var knee: Vector2 = Vector2(side * (reach - 2.0), -18 + crouch)
		draw_line(body + Vector2(side * 4.0, 0), knee, dark, 2.5)
		draw_line(knee, foot, dark, 2)
	var points: PackedVector2Array = PackedVector2Array()
	for i in range(14):
		var a: float = TAU * i / 14.0
		points.append(body + Vector2(cos(a) * 13.0, sin(a) * 7.0))
	draw_colored_polygon(points, rust)
	draw_line(body + Vector2(-9, -2), body + Vector2(7, -4), Color("b07a4a"), 2)
	var eye: Color = Color("ff5a3c") if mode in ["windup", "attack"] else Color("e0a030")
	draw_circle(body + Vector2(f * 9.0, -1), 2.6, eye)

func _draw_lancer(f: float, flash: bool) -> void:
	var teal: Color = _paint(Color("4f7376"), flash)
	var dark: Color = _paint(Color("223234"), flash)
	draw_line(Vector2(0, -20), Vector2(-10, 0), dark, 3)
	draw_line(Vector2(0, -20), Vector2(10, 0), dark, 3)
	draw_line(Vector2(0, -20), Vector2(-f * 2, 0), dark, 3)
	draw_rect(Rect2(-7, -50, 14, 31), teal)
	draw_rect(Rect2(-7, -50, 14, 31), dark, false, 1.5)
	draw_circle(Vector2(f * 2, -44), 3.0, Color("7fe0ff"))
	var muzzle: Vector2 = Vector2(f * 30, BOLT_Y)
	draw_line(Vector2(f * 4, BOLT_Y), muzzle, dark, 5)
	draw_line(Vector2(f * 4, BOLT_Y), muzzle, teal.lightened(0.2), 2)
	if mode == "windup":
		var k: float = 1.0 - timer / 0.65
		draw_circle(muzzle, 3.0 + 7.0 * k, Color(0.5, 0.88, 1.0, 0.25 + 0.4 * k))
		draw_circle(muzzle, 2.0 + 3.0 * k, Color("bff2ff"))

func _draw_crusher(f: float, flash: bool) -> void:
	var iron: Color = _paint(Color("4a4f52"), flash)
	var dark: Color = _paint(Color("1f2224"), flash)
	var stripe: Color = Color("d8762c")
	_legs(f, -10, dark, 18)
	_legs(f, 10, dark, 18)
	draw_rect(Rect2(-22, -60, 44, 42), iron)
	draw_rect(Rect2(-22, -60, 44, 42), dark, false, 2)
	for i in range(3):
		draw_line(Vector2(-22 + i * 8, -22), Vector2(-14 + i * 8, -30), stripe, 3)
	draw_rect(Rect2(-8, -70, 16, 10), iron)
	draw_line(Vector2(-5, -65), Vector2(5, -65), Color("ff5a3c") if mode == "windup" else Color("e0a030"), 2.5)
	# Fists: raised for the slam, buried in the ground after it, by its sides otherwise.
	var fist_y: float = -40.0
	if mode == "windup": fist_y = -74.0 + sin(clock * 30.0) * 1.5
	elif mode in ["attack", "stuck"]: fist_y = -8.0
	for side in [-1.0, 1.0]:
		var shoulder: Vector2 = Vector2(side * 22.0, -52)
		var fist: Vector2 = Vector2(side * 30.0, fist_y)
		draw_line(shoulder, fist, dark, 7)
		draw_rect(Rect2(fist.x - 8, fist.y - 7, 16, 14), iron)
		draw_rect(Rect2(fist.x - 8, fist.y - 7, 16, 14), dark, false, 1.5)
	if mode == "windup":
		draw_circle(Vector2(0, -40), 26.0, Color(1.0, 0.35, 0.2, 0.12 + 0.1 * sin(clock * 20.0)))
	if mode == "stuck":
		# Chest plate open: the core is exposed.
		draw_rect(Rect2(-10, -50, 20, 18), Color("1a1614"))
		draw_circle(Vector2(0, -41), 6.0 + sin(clock * 10.0), Color("ffb35c"))
		draw_circle(Vector2(0, -41), 3.0, Color("fff1c4"))
	if mode == "attack":
		draw_arc(Vector2(0, 0), SLAM_REACH * (1.0 - timer / 0.2 * 0.6), PI, TAU, 24, Color(1.0, 0.6, 0.3, 0.6), 3)
