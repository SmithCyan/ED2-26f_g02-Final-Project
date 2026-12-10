extends "res://scripts/actor.gd"
## Level 3 autonomous forestry machine (from level3.json `enemies`, kind "forestry"). Built to thin stands and cut
## firebreaks; it is still working its old clearing order and treats the player as vegetation in the way.
## Slow and leashed to its work patch. When the player is on its level and close:
##   patrol/chase -> windup (saw spins up, arm lifts, beacon races, "!") -> swing (saw arm sweeps forward) ->
##   recover (arm down, saw winding down: the safe window to hit it) -> patrol
## A swing hits or is blocked once (K, facing it); a jump at the right moment clears it.
## Health, hit flash, loot and death are handled by game.gd; this script owns its behavior and look.
const MAX_HEALTH: int = 12
const DETECT: float = 220.0
const START: float = 72.0
const REACH: float = 84.0
const WINDUP: float = 0.85
const SWING: float = 0.25
const RECOVER: float = 1.3
const PATROL_SPEED: float = 22.0
const CHASE_SPEED: float = 40.0
## patrol -> windup -> swing -> recover -> patrol
var mode: String = "patrol"
var timer: float = 0.0
var resolved: bool = false
var patrol_range: float = 40.0
## Extra distance past the patrol range it will drive to chase.
var leash: float = 30.0
var clock: float = 0.0
var saw: float = 0.0

func setup(config: Dictionary) -> void:
	role = "forestry"
	position = Vector2(float(config.x), 400)
	home_x = float(config.x)
	patrol_range = float(config.get("range", 40))
	leash = float(config.get("leash", 30))
	health = MAX_HEALTH
	facing = float(config.get("facing", -1))
	patrol = facing

func _ready() -> void:
	super._ready()
	# Long and low, and hittable by the pistol ray and by punches.
	collision_layer = 4
	for child in get_children():
		if child is CollisionShape2D:
			child.shape.size = Vector2(60, 36)
			child.position.y = -18

func think(delta: float, target: Vector2) -> String:
	# Moves the machine and returns "windup" or "swing" on the step that state begins, otherwise "".
	var event: String = ""
	var dx: float = target.x - position.x
	var same_level: bool = absf(target.y - position.y) < 40.0
	var low: float = home_x - patrol_range - leash
	var high: float = home_x + patrol_range + leash
	clock += delta
	timer = maxf(0.0, timer - delta)
	var walk: float = 0.0
	var spin: float = 4.0
	if mode == "windup":
		spin = lerpf(8.0, 40.0, 1.0 - timer / WINDUP)
		if timer <= 0.0:
			mode = "swing"; timer = SWING; resolved = false; event = "swing"
	elif mode == "swing":
		spin = 45.0
		if timer <= 0.0:
			mode = "recover"; timer = RECOVER
	elif mode == "recover":
		spin = lerpf(2.0, 20.0, timer / RECOVER)
		if timer <= 0.0:
			mode = "patrol"
	elif absf(dx) < DETECT and same_level:
		if absf(dx) > 1.0:
			facing = signf(dx)
		if absf(dx) < START:
			mode = "windup"; timer = WINDUP; event = "windup"
		elif (facing > 0 and position.x < high) or (facing < 0 and position.x > low):
			walk = facing * CHASE_SPEED
	else:
		if absf(position.x - home_x) > patrol_range:
			patrol = signf(home_x - position.x)
		walk = patrol * PATROL_SPEED
		facing = patrol
	saw += spin * delta
	velocity = Vector2(walk, velocity.y + 1500.0 * delta)
	move_and_slide()
	animate(delta)
	return event

func hits(feet: Vector2) -> bool:
	# The saw sweeps forward at chest height from the facing locked at the warning.
	if mode != "swing" or resolved: return false
	var ahead: float = (feet.x - position.x) * facing
	return ahead > -8.0 and ahead < REACH and absf(feet.y - position.y) < 30.0

func punchable(feet: Vector2, player_facing: float) -> bool:
	# Its body is wide, so fists connect from a little further out than on a human-sized bot.
	var offset: float = (position.x - feet.x) * player_facing
	return offset >= 0.0 and offset <= 62.0 and absf(position.y - feet.y) < 30.0

func _draw() -> void:
	var f: float = facing
	var paint: Color = Color("9a4e26")
	var soot: Color = Color(0.07, 0.05, 0.04, 0.55)
	var dark: Color = Color("1f1c1a")
	var steel: Color = Color("5d6264")
	var blade: Color = Color("b8bdb9")
	var glass: Color = Color(0.2, 0.17, 0.14)
	var beacon: Color = Color("e0a030")
	if mode == "windup" or mode == "swing":
		beacon = Color("e0573e") if int(clock * 10.0) % 2 == 0 else Color("ffdb77")
	if hurt > 0.0:
		paint = Color("f4efe0"); dark = Color("cfc6b0"); steel = Color("cfc6b0"); blade = Color("ffffff"); glass = Color("cfc6b0"); beacon = Color("ffffff")
		soot = Color(0, 0, 0, 0)
		modulate.a = 0.5 if int(hurt * 15) % 2 == 0 else 1.0
	else:
		modulate.a = 1.0
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 36, Color(0, 0, 0, 0.28))
	draw_set_transform(Vector2.ZERO)
	# Long track with road wheels, a toothed drive sprocket at the back and an idler at the front.
	draw_rect(Rect2(-30, -12, 60, 12), dark)
	draw_circle(Vector2(-30, -6), 6, dark)
	draw_circle(Vector2(30, -6), 6, dark)
	for wheel in [-20.0, -8.0, 4.0, 16.0]:
		draw_circle(Vector2(wheel, -5), 4, steel)
		draw_circle(Vector2(wheel, -5), 1.5, dark)
	var turn: float = position.x * 0.12
	for tooth in range(6):
		var a: float = turn + tooth * TAU / 6.0
		draw_line(Vector2(-f * 30, -6), Vector2(-f * 30, -6) + Vector2(cos(a), sin(a)) * 6.5, steel, 1.5)
	for link in range(-28, 30, 6):
		draw_line(Vector2(link, -12), Vector2(link, -10), steel.darkened(0.2), 1)
	# Low chassis in scorched forestry orange, soot climbing up from the tracks.
	draw_rect(Rect2(-26, -24, 50, 12), paint)
	draw_rect(Rect2(-26, -24, 50, 2), paint.lightened(0.15))
	draw_colored_polygon(PackedVector2Array([Vector2(-26, -12), Vector2(24, -12), Vector2(10, -20), Vector2(-26, -18)]), soot)
	draw_rect(Rect2(-26, -24, 50, 12), paint.darkened(0.45), false, 1)
	# Cab at the back with a cracked window, a lidar dome and the warning beacon on its roof.
	var cab: float = -f * 16.0
	draw_rect(Rect2(cab - 10, -44, 20, 20), paint.darkened(0.15))
	draw_rect(Rect2(cab - 7, -41, 14, 9), glass)
	draw_line(Vector2(cab - 7, -41), Vector2(cab + 4, -33), Color(0.6, 0.6, 0.55, 0.5), 1)
	draw_colored_polygon(PackedVector2Array([Vector2(cab - 10, -24), Vector2(cab + 10, -24), Vector2(cab + 10, -30), Vector2(cab - 6, -34)]), soot)
	draw_arc(Vector2(cab + f * 3, -44), 4, PI, TAU, 8, steel, 3)
	var sweep_angle: float = sin(clock * (6.0 if mode == "patrol" else 14.0)) * 0.8
	draw_line(Vector2(cab + f * 3, -46), Vector2(cab + f * 3, -46) + Vector2(cos(sweep_angle) * f, sin(sweep_angle) * 0.4) * 9.0, Color(1.0, 0.3, 0.2, 0.5), 1)
	var sweep: float = 0.5 + 0.5 * sin(clock * (14.0 if mode == "windup" else 4.0))
	draw_rect(Rect2(cab - f * 6 - 2, -47, 4, 3), dark)
	draw_circle(Vector2(cab - f * 6, -49), 2.6, beacon)
	draw_circle(Vector2(cab - f * 6, -49), 6 + 3 * sweep, Color(beacon, 0.12 + 0.18 * sweep))
	# Exhaust stack, still smoking.
	draw_rect(Rect2(cab - f * 12 - 1.5, -52, 3, 10), steel.darkened(0.3))
	if hurt <= 0.0:
		for i in range(3):
			var age: float = fmod(clock * 0.7 + i * 0.33, 1.0)
			draw_circle(Vector2(cab - f * 12 - f * age * 8.0, -54 - age * 22.0), 2.5 + age * 4.0, Color(0.18, 0.16, 0.15, 0.45 * (1.0 - age)))
	# Boom and saw. Resting low; lifted while it winds up; swung out level on the strike.
	var shoulder: Vector2 = Vector2(f * 14, -24)
	var elbow: Vector2 = Vector2(f * 28, -34)
	var hub: Vector2 = Vector2(f * 42, -20)
	if mode == "windup":
		var lift: float = clampf(1.0 - timer / WINDUP, 0.0, 1.0)
		elbow = Vector2(f * 24, -38 - 6 * lift); hub = Vector2(f * (40 - 6 * lift), -30 - 16 * lift)
	elif mode == "swing":
		elbow = Vector2(f * 34, -30); hub = Vector2(f * 58, -22)
	elif mode == "recover":
		elbow = Vector2(f * 28, -28); hub = Vector2(f * 42, -11)
	draw_line(shoulder, elbow, paint.darkened(0.25), 6)
	draw_line(shoulder + Vector2(0, -2), elbow + Vector2(0, -2), paint.lightened(0.1), 1.5)
	draw_line(elbow, hub, steel, 4)
	draw_circle(elbow, 3, steel.lightened(0.15))
	# Hydraulic ram under the boom.
	draw_line(Vector2(f * 8, -16), (shoulder + elbow) * 0.5 + Vector2(0, 3), Color("a9a99a") if hurt <= 0.0 else steel, 2)
	# Circular saw: disc, spinning teeth, hub.
	draw_circle(hub, 12, blade.darkened(0.35))
	draw_circle(hub, 10, blade)
	for tooth in range(10):
		var a: float = saw * f + tooth * TAU / 10.0
		var rim: Vector2 = hub + Vector2(cos(a), sin(a)) * 11.0
		draw_line(rim, rim + Vector2(cos(a + 0.6), sin(a + 0.6)) * 3.5, dark, 2)
	draw_circle(hub, 3, dark)
	if mode == "windup" or mode == "swing":
		# Sparks and chips flying off the spinning blade.
		for i in range(5):
			var age: float = fmod(clock * 4.0 + i * 0.2, 1.0)
			var a: float = -0.4 - i * 0.35
			var from: Vector2 = hub + Vector2(cos(a) * f, sin(a)) * 11.0
			draw_line(from, from + Vector2(cos(a) * f, sin(a)) * (4.0 + age * 10.0), Color(1.0, 0.8, 0.4, 0.9 * (1.0 - age)), 1.5)
	if mode == "swing":
		# The sweep arc, matching the hit area.
		var fade: float = clampf(timer / SWING, 0.0, 1.0)
		draw_arc(Vector2(f * 16, -22), REACH - 16.0, -0.7 if f > 0 else PI - 0.5, 0.5 if f > 0 else PI + 0.7, 14, Color(1.0, 0.85, 0.6, 0.6 * fade), 3)
	draw_rect(Rect2(-16, -60, 32, 3), Color("322c2a"))
	draw_rect(Rect2(-16, -60, 32.0 * health / float(MAX_HEALTH), 3), Color("dc8268"))
	if mode == "windup":
		draw_string(ThemeDB.fallback_font, Vector2(-3, -64), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffdb77"))
	if hurt > 0.0:
		for i in range(4):
			var angle: float = i * 1.6 + hurt * 50.0
			var from: Vector2 = Vector2(0, -22) + Vector2(cos(angle), sin(angle)) * 14.0
			draw_line(from, from + Vector2(cos(angle), sin(angle)) * 6.0, Color("ffdb77"), 1.5)
