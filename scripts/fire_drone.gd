extends Node2D
## Level 3 fire response drone (from level3.json `enemies`, kind "drone"). Built to survey fires and direct
## suppression; it now treats anyone in its sector as an obstruction and follows its dump schedule anyway.
## It patrols a strip of sky and only reacts while the player is under that strip:
##   patrol -> track (drifts over the player) -> warning (stops; laser and target ring on the ground) ->
##   spray (hot retardant straight down that column) -> cooldown -> patrol
## The spray hits at most once and only inside the ring, so stepping out during the warning avoids it.
## Pistol only: it flies well above punch height. game.gd owns health changes, loot and destruction.
const MAX_HEALTH: int = 4
const DETECT: float = 230.0
const PATROL_SPEED: float = 45.0
const TRACK_SPEED: float = 75.0
const LOCK_GAP: float = 14.0
const WARN: float = 1.0
const SPRAY: float = 0.45
const COOLDOWN: float = 2.2
const SPRAY_HALF: float = 28.0
var health: int = MAX_HEALTH
var hurt: float = 0.0
var left: float = 0.0
var right: float = 0.0
## How far past its patrol strip it will drift to follow the player.
var leash: float = 20.0
var direction: float = 1.0
var mode: String = "patrol"
var timer: float = 0.0
var clock: float = 0.0
## Where the target ring sits: the player's feet when the warning began.
var target_y: float = 400.0
## Set once a spray has hit, so one dump costs at most one heart.
var resolved: bool = false
var destroyed: bool = false

func setup(config: Dictionary) -> void:
	left = float(config.left)
	right = float(config.right)
	leash = float(config.get("leash", 20.0))
	position = Vector2((left + right) * 0.5, float(config.y))
	z_index = 3

func think(delta: float, feet: Vector2) -> String:
	# Returns "warning" or "spray" on the step that state begins, otherwise "".
	clock += delta
	hurt = maxf(0.0, hurt - delta)
	timer = maxf(0.0, timer - delta)
	var event: String = ""
	match mode:
		"warning":
			if timer <= 0.0:
				mode = "spray"; timer = SPRAY; resolved = false; event = "spray"
		"spray":
			if timer <= 0.0:
				mode = "cooldown"; timer = COOLDOWN
		"cooldown":
			_patrol(delta)
			if timer <= 0.0:
				mode = "patrol"
		_:
			if sees(feet):
				mode = "track"
				position.x = move_toward(position.x, clampf(feet.x, left - leash, right + leash), TRACK_SPEED * delta)
				if absf(position.x - feet.x) < LOCK_GAP:
					mode = "warning"; timer = WARN; target_y = feet.y; event = "warning"
			else:
				mode = "patrol"
				_patrol(delta)
	queue_redraw()
	return event

func sees(feet: Vector2) -> bool:
	# Only below it, close, and inside the strip it can reach.
	return absf(feet.x - position.x) < DETECT and feet.y > position.y + 40.0 \
		and feet.x > left - leash - SPRAY_HALF and feet.x < right + leash + SPRAY_HALF

func _patrol(delta: float) -> void:
	position.x += direction * PATROL_SPEED * delta
	if position.x > right: direction = -1.0
	elif position.x < left: direction = 1.0

func hits(feet: Vector2) -> bool:
	# Inside the falling column, between the drone and the ground it locked onto.
	if mode != "spray" or resolved: return false
	return absf(feet.x - position.x) < SPRAY_HALF and feet.y > position.y + 20.0 and feet.y <= target_y + 8.0

func punchable(_feet: Vector2, _facing: float) -> bool:
	return false

# ---------- Drawing ----------

func _draw() -> void:
	var bob: float = 0.0 if destroyed else sin(clock * 3.0) * 2.0
	var o: Vector2 = Vector2(0, bob)
	var hull: Color = Color("b8432c")
	var white: Color = Color("e6e0d2")
	var dark: Color = Color("2b2725")
	var steel: Color = Color("5d6264")
	var pod: Color = Color("8a2e24")
	var lens: Color = Color("e0a030")
	if mode == "track": lens = Color("ff7a3a")
	elif mode == "warning" or mode == "spray": lens = Color("ff3b2a") if int(clock * 10.0) % 2 == 0 else Color("ffdb77")
	if destroyed:
		hull = hull.darkened(0.6); white = white.darkened(0.6); pod = pod.darkened(0.5); lens = Color("3a2f2c"); steel = steel.darkened(0.4)
	elif hurt > 0.0:
		hull = Color("f4efe0"); white = Color("ffffff"); dark = Color("cfc6b0"); steel = Color("cfc6b0"); pod = Color("f4efe0"); lens = Color("ffffff")
	var ground: float = target_y - position.y
	# Behind the body: the warning laser and target ring, then the spray, so the drone always reads on top.
	if mode == "warning" and not destroyed:
		var build: float = clampf(1.0 - timer / WARN, 0.0, 1.0)
		var pulse: float = 0.5 + 0.5 * sin(clock * 16.0)
		draw_line(o + Vector2(18, 10), Vector2(0, ground - 2), Color(1.0, 0.25, 0.15, 0.35 + 0.4 * build), 1.5)
		draw_set_transform(Vector2(0, ground), 0, Vector2(1, 0.25))
		draw_circle(Vector2.ZERO, SPRAY_HALF + 4, Color(1.0, 0.2, 0.12, 0.12 + 0.25 * build * pulse))
		draw_arc(Vector2.ZERO, SPRAY_HALF, 0, TAU, 24, Color(1.0, 0.3, 0.2, 0.6 + 0.4 * pulse), 2.5)
		draw_arc(Vector2.ZERO, SPRAY_HALF * 0.45, 0, TAU, 16, Color(1.0, 0.45, 0.3, 0.5 + 0.4 * build), 1.5)
		draw_set_transform(Vector2.ZERO)
		draw_line(Vector2(-SPRAY_HALF - 6, ground), Vector2(-SPRAY_HALF + 4, ground), Color("ff5a3c"), 2)
		draw_line(Vector2(SPRAY_HALF - 4, ground), Vector2(SPRAY_HALF + 6, ground), Color("ff5a3c"), 2)
	elif mode == "track" and not destroyed:
		# Faint thermal scan cone while it lines up.
		draw_colored_polygon(PackedVector2Array([o + Vector2(16, 12), o + Vector2(22, 12), Vector2(40, 400 - position.y), Vector2(-10, 400 - position.y)]), Color(1.0, 0.5, 0.2, 0.05))
	elif mode == "spray" and not destroyed:
		var fade: float = clampf(timer / 0.15, 0.0, 1.0)
		var top: Vector2 = o + Vector2(0, 17)
		draw_colored_polygon(PackedVector2Array([top + Vector2(-5, 0), top + Vector2(5, 0), Vector2(SPRAY_HALF, ground), Vector2(-SPRAY_HALF, ground)]), Color(0.86, 0.22, 0.3, 0.5 * fade))
		for i in range(12):
			var age: float = fmod(clock * 3.5 + i / 12.0, 1.0)
			var y: float = lerpf(top.y, ground, age)
			var spread: float = lerpf(4.0, SPRAY_HALF, age) * (-1.0 if i % 2 == 0 else 1.0) * (0.3 + (i % 3) * 0.3)
			draw_circle(Vector2(spread, y), 2.0 + age * 2.5, Color(0.95, 0.35, 0.4, 0.7 * fade))
		for i in range(5):
			var age: float = fmod(clock * 4.0 + i * 0.2, 1.0)
			draw_circle(Vector2((i - 2) * 11.0, ground - age * 10.0), 3.0 + age * 3.0, Color(0.95, 0.5, 0.5, 0.45 * fade * (1.0 - age)))
	# Rotors: four, rear pair darker, each a blurred disc with a flickering blade.
	for x in [-34.0, -18.0, 18.0, 34.0]:
		var rear: bool = absf(x) < 20.0
		var arm: Color = steel.darkened(0.25) if rear else steel
		draw_line(o + Vector2(signf(x) * 10.0, -6), o + Vector2(x, -12), arm, 3)
		draw_rect(Rect2(o + Vector2(x - 2, -15), Vector2(4, 4)), dark)
		if destroyed: continue
		draw_set_transform(o + Vector2(x, -16), 0, Vector2(1, 0.2))
		draw_circle(Vector2.ZERO, 12, Color(0.75, 0.75, 0.72, 0.16 if rear else 0.24))
		draw_set_transform(Vector2.ZERO)
		var blade: float = 11.0 * sin(clock * 50.0 + x)
		draw_line(o + Vector2(x - blade, -16), o + Vector2(x + blade, -16), Color(0.15, 0.15, 0.15, 0.7), 1.5)
	# Fuselage: fire-service red with a white band and chevrons, a pale nose.
	draw_colored_polygon(PackedVector2Array([o + Vector2(-20, -8), o + Vector2(14, -8), o + Vector2(22, -2), o + Vector2(22, 6), o + Vector2(-20, 6)]), hull)
	draw_rect(Rect2(o + Vector2(-20, -3), Vector2(42, 4)), white)
	for c in range(3):
		draw_line(o + Vector2(-16 + c * 7, 5), o + Vector2(-12 + c * 7, -1), hull.darkened(0.35), 2)
	draw_rect(Rect2(o + Vector2(-20, -8), Vector2(42, 14)), hull.darkened(0.4), false, 1)
	# Retardant pod slung underneath, with a hazard band and the nozzle.
	draw_rect(Rect2(o + Vector2(-13, 6), Vector2(24, 9)), pod)
	draw_circle(o + Vector2(-13, 10.5), 4.5, pod)
	draw_circle(o + Vector2(11, 10.5), 4.5, pod)
	draw_rect(Rect2(o + Vector2(-4, 6), Vector2(4, 9)), Color("e3c45a") if not destroyed else dark)
	draw_rect(Rect2(o + Vector2(-2, 15), Vector2(4, 3)), dark)
	# Thermal camera gimbal under the nose.
	draw_line(o + Vector2(18, 6), o + Vector2(18, 9), dark, 2)
	draw_circle(o + Vector2(18, 12), 5, dark)
	draw_circle(o + Vector2(19.5, 12.5), 2.5, lens)
	if not destroyed:
		draw_circle(o + Vector2(19.5, 12.5), 6.0, Color(lens, 0.22))
	# Landing skids.
	draw_line(o + Vector2(-16, 16), o + Vector2(-12, 21), dark, 1.5)
	draw_line(o + Vector2(10, 16), o + Vector2(14, 21), dark, 1.5)
	draw_line(o + Vector2(-20, 21), o + Vector2(20, 21), dark, 1.5)
	# Emergency strobes on the outer arms, alternating; racing while it warns.
	if not destroyed:
		var rate: float = 12.0 if mode == "warning" else 3.0
		var on: bool = int(clock * rate) % 2 == 0
		for side in [-1.0, 1.0]:
			var lit: bool = on == (side < 0)
			var color: Color = Color("ff3b2a") if side < 0 else Color("ff9a3a")
			draw_circle(o + Vector2(side * 34, -10), 2.0, color if lit else color.darkened(0.6))
			if lit: draw_circle(o + Vector2(side * 34, -10), 7.0, Color(color, 0.25))
		draw_rect(Rect2(-16, -30 + bob, 32, 3), Color("322c2a"))
		draw_rect(Rect2(-16, -30 + bob, 32.0 * health / float(MAX_HEALTH), 3), Color("dc8268"))
		if mode == "warning":
			draw_string(ThemeDB.fallback_font, Vector2(-3, -34 + bob), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffdb77"))
	else:
		for i in range(3):
			var age: float = fmod(clock * 0.8 + i * 0.33, 1.0)
			draw_circle(Vector2(sin(i * 2.0) * 6.0, -10 - age * 30.0), 5.0 + age * 6.0, Color(0.25, 0.23, 0.22, 0.4 * (1.0 - age)))
	if hurt > 0.0 and not destroyed:
		for i in range(5):
			var angle: float = i * 1.3 + hurt * 40.0
			var spark: Vector2 = o + Vector2(cos(angle), sin(angle)) * 10.0
			draw_line(spark, spark + Vector2(cos(angle), sin(angle)) * (6.0 + i), Color("ffdb77"), 1.5)
