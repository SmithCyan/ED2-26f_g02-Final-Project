extends "res://scripts/actor.gd"
## Desalination maintenance bot: a slow ground machine still working through its old inspection route.
## It never punches. Once it sees the player at its own level it locks its facing, builds pressure, fires a
## short pressure burst straight ahead, then stands venting (the safe window for fists) before it can fire again.
## Health, hit flash, loot and death are handled by game.gd's guard code; this script owns only its behavior and look.
const DETECT_RANGE: float = 260.0
const START_RANGE: float = 125.0
const BURST_REACH: float = 105.0
const BURST_HEIGHT: float = 44.0
const WINDUP_TIME: float = 1.0
const BURST_TIME: float = 0.3
const VENT_TIME: float = 1.4
const PATROL_SPEED: float = 28.0
const CHASE_SPEED: float = 48.0
## Tougher than any Level 1 machine: 6 punches or 3 pistol hits, or fewer with workshop upgrades.
const MAX_HEALTH: int = 9
## patrol -> windup -> burst -> vent -> patrol
var mode: String = "patrol"
var timer: float = 0.0
## A burst can hurt or be blocked once; it does not re-hit when the player's brief invulnerability ends.
var resolved: bool = false
var patrol_range: float = 60.0
var clock: float = 0.0

func _ready() -> void:
	super._ready()
	# Wider and slightly taller than the human-sized actors, and hittable by the pistol ray and by punches.
	collision_layer = 4
	for child in get_children():
		if child is CollisionShape2D:
			child.shape.size = Vector2(34, 46)
			child.position.y = -23

func think(delta: float, target: Vector2) -> String:
	# Moves the bot and returns "windup" or "burst" on the step that state begins, otherwise "".
	var event: String = ""
	var dx: float = target.x - position.x
	var same_level: bool = absf(target.y - position.y) < 50.0
	clock += delta
	timer = maxf(0.0, timer - delta)
	var walk: float = 0.0
	if mode == "windup":
		if timer <= 0.0:
			mode = "burst"; timer = BURST_TIME; resolved = false; event = "burst"
	elif mode == "burst":
		if timer <= 0.0:
			mode = "vent"; timer = VENT_TIME
	elif mode == "vent":
		if timer <= 0.0:
			mode = "patrol"
	elif absf(dx) < DETECT_RANGE and same_level:
		if absf(dx) > 1.0:
			facing = signf(dx)
		if absf(dx) < START_RANGE:
			mode = "windup"; timer = WINDUP_TIME; event = "windup"
		else:
			walk = signf(dx) * CHASE_SPEED
	else:
		if absf(position.x - home_x) > patrol_range:
			patrol = signf(home_x - position.x)
		walk = patrol * PATROL_SPEED
		facing = patrol
	velocity = Vector2(walk, velocity.y + 1500.0 * delta)
	move_and_slide()
	animate(delta)
	return event

func hits(feet: Vector2) -> bool:
	# `feet` is the player's position. The cone is low to the ground, so a jump clears it, and it only
	# reaches forward from the facing locked when the warning began.
	if mode != "burst":
		return false
	var ahead: float = (feet.x - position.x) * facing
	return ahead > -12.0 and ahead < BURST_REACH and feet.y > position.y - BURST_HEIGHT and feet.y < position.y + 10.0

func _draw() -> void:
	var body: Color = Color("b08d3c")
	var steel: Color = Color("5d6660")
	var dark: Color = Color("2b3236")
	# Salt-bleached brine tank: pale, so it never reads as the industrial sentry's teal body.
	var tank: Color = Color("9aaba5")
	var rust: Color = Color("7a4a36")
	var f: float = facing
	var charge: float = clampf(1.0 - timer / WINDUP_TIME, 0.0, 1.0) if mode == "windup" else (1.0 if mode == "burst" else 0.0)
	var lamp: Color = Color("c2a15e")
	if mode == "windup":
		lamp = Color("e0573e") if int(clock * 8.0) % 2 == 0 else Color("ffdb77")
	elif mode == "burst":
		lamp = Color("e0573e")
	elif mode == "vent":
		lamp = Color("4a4638")
	if hurt > 0.0:
		# Solid white hit flash, like the security bots.
		body = Color("f4efe0"); steel = Color("cfc6b0"); dark = Color("cfc6b0"); tank = Color("f4efe0"); rust = Color("cfc6b0"); lamp = Color("ffffff")
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.32))
	draw_circle(Vector2.ZERO, 22, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO)
	# Tracks with a salt-crusted lower edge.
	draw_rect(Rect2(-19, -9, 38, 9), dark)
	for wheel in [-12.0, 0.0, 12.0]:
		draw_circle(Vector2(wheel, -4.5), 3.8, steel)
		draw_circle(Vector2(wheel, -4.5), 1.4, dark)
	draw_rect(Rect2(-19, -2, 38, 2), Color(0.93, 0.9, 0.82, 0.35))
	# Chassis in faded hazard yellow, with a worn stripe, rust-through corners and a salt tide mark.
	draw_rect(Rect2(-16, -26, 32, 17), body)
	draw_rect(Rect2(-16, -26, 32, 17), body.darkened(0.4), false, 1)
	# Bold hazard chevrons: the yellow-and-black chassis is this bot's signature at a glance.
	for stripe in range(0, 4):
		draw_line(Vector2(-14 + stripe * 8, -10), Vector2(-8 + stripe * 8, -17), dark, 3)
	draw_colored_polygon(PackedVector2Array([Vector2(-16, -26), Vector2(-9, -26), Vector2(-16, -20)]), rust)
	draw_colored_polygon(PackedVector2Array([Vector2(16, -9), Vector2(10, -9), Vector2(16, -15)]), rust)
	draw_rect(Rect2(-16, -12, 32, 2), Color(0.93, 0.9, 0.82, 0.35))
	# Pressure tank strapped to the back, with rust bands.
	draw_rect(Rect2(-f * 8 - 7, -46, 14, 22), tank)
	draw_rect(Rect2(-f * 8 - 7, -46, 14, 22), tank.darkened(0.4), false, 1)
	draw_line(Vector2(-f * 8 - 7, -41), Vector2(-f * 8 + 7, -41), rust, 2)
	draw_line(Vector2(-f * 8 - 7, -30), Vector2(-f * 8 + 7, -30), rust, 2)
	draw_line(Vector2(-f * 8 + 3, -40), Vector2(-f * 8 + 3, -33), Color(rust, 0.7), 1)
	# Rotating warning beacon where the vent valve sits; it races during a wind-up.
	var sweep: float = 0.5 + 0.5 * sin(clock * (14.0 if mode == "windup" else 3.5))
	var beacon: Color = Color("e0a030") if mode != "windup" and mode != "burst" else Color("e0573e")
	if hurt > 0.0: beacon = Color("ffffff")
	draw_rect(Rect2(-f * 8 - 3, -49, 6, 3), steel)
	draw_circle(Vector2(-f * 8, -51), 3, beacon)
	draw_circle(Vector2(-f * 8, -51), 6 + 3 * sweep, Color(beacon, 0.1 + 0.18 * sweep))
	# Feed hose looping from the tank over to the nozzle arm.
	draw_polyline(PackedVector2Array([Vector2(-f * 1, -40), Vector2(f * 8, -46), Vector2(f * 20, -40), Vector2(f * 27, -28)]), Color("2e2823") if hurt <= 0.0 else steel, 2.5)
	# Gauge on the front panel: the needle climbs while pressure builds.
	var gauge: Vector2 = Vector2(f * 6, -18)
	draw_circle(gauge, 5, Color("d8d0b9"))
	draw_circle(gauge, 5, dark, false, 1)
	var angle: float = lerpf(-2.4, 0.5, charge)
	draw_line(gauge, gauge + Vector2(cos(angle) * f, sin(angle)) * 4.0, Color("e0573e") if charge > 0.0 else dark, 1.5)
	# Jointed arm with a hydraulic ram, ending in a nozzle.
	draw_line(Vector2(f * 12, -22), Vector2(f * 22, -29), steel, 4)
	draw_line(Vector2(f * 13, -25), Vector2(f * 21, -31), steel.lightened(0.25), 1.5)
	draw_line(Vector2(f * 22, -29), Vector2(f * 30, -24), steel, 4)
	draw_line(Vector2(f * 30, -24), Vector2(f * 38, -24), dark, 6)
	draw_rect(Rect2(f * 38 - 2, -27, 4, 6), steel.lightened(0.2))
	# Sensor: a periscope mast with a slit lamp, not a head.
	draw_line(Vector2(f * 9, -26), Vector2(f * 9, -38), steel, 2)
	draw_rect(Rect2(f * 9 - 5, -43, 10, 6), dark)
	draw_rect(Rect2(f * 9 - 3 + f * 1, -41, 6, 2), lamp)
	draw_circle(Vector2(f * 9 + f * 1, -40), 6.0, Color(lamp, 0.16))
	var nozzle: Vector2 = Vector2(f * 41, -24)
	if mode == "windup":
		# Steam leaking from the nozzle, thicker as pressure builds, plus the "!" the security bots use.
		for i in range(4):
			var age: float = fmod(clock * 2.0 + i * 0.25, 1.0)
			draw_circle(nozzle + Vector2(f * age * 14.0, -age * 12.0), 2.0 + age * 4.0 * (0.5 + charge), Color(0.9, 0.92, 0.9, 0.5 * (1.0 - age)))
		draw_circle(nozzle, 5.0 + charge * 6.0, Color(0.9, 0.35, 0.22, 0.12 + 0.25 * charge))
		draw_string(ThemeDB.fallback_font, Vector2(-3, -66), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffdb77"))
	elif mode == "burst":
		# Short low cone, matching the hit area exactly.
		var fade: float = clampf(timer / BURST_TIME, 0.0, 1.0)
		draw_colored_polygon(PackedVector2Array([nozzle, nozzle + Vector2(0, 3), Vector2(f * BURST_REACH, 0), Vector2(f * BURST_REACH, -BURST_HEIGHT)]), Color(0.86, 0.95, 0.94, 0.42 * fade))
		for i in range(5):
			var age: float = fmod(clock * 5.0 + i * 0.2, 1.0)
			draw_circle(nozzle + Vector2(f * age * (BURST_REACH - 40.0), -age * 10.0 + i), 4.0 + age * 6.0, Color(0.95, 1.0, 0.98, 0.5 * fade))
	elif mode == "vent":
		# Pressure spent: it hisses from the tank valve and sits still.
		for i in range(3):
			var age: float = fmod(clock * 1.5 + i * 0.33, 1.0)
			draw_circle(Vector2(-f * 8 + sin(age * 7.0 + i) * 3.0, -54 - age * 18.0), 3.0 + age * 4.0, Color(0.9, 0.92, 0.9, 0.4 * (1.0 - age)))
	# Health bar in the same place as the security bot's.
	draw_rect(Rect2(-14, -59, 28, 3), Color("322c2a"))
	draw_rect(Rect2(-14, -59, 28.0 * health / float(MAX_HEALTH), 3), Color("dc8268"))
	if hurt > 0.0:
		for i in range(4):
			var spark_angle: float = i * 1.6 + hurt * 50.0
			var from: Vector2 = Vector2(0, -28) + Vector2(cos(spark_angle), sin(spark_angle)) * 12.0
			draw_line(from, from + Vector2(cos(spark_angle), sin(spark_angle)) * 6.0, Color("ffdb77"), 1.5)
