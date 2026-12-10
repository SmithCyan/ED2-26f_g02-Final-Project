extends Node2D
## Level 2 seabed hazards. Each one owns its timer and drawing; game.gd decides who gets hurt.
## "vent": a damaged pipe that leaks, glows, then bursts, on a loop (idle -> warning -> burst).
## "crack": a cracked floor section that shakes when stood on, gives way for a while, then settles
## (stable -> warning -> open -> settling). Both are rebuilt from level2.json on every Level 2 start.
const VENT_IDLE: float = 2.6
const VENT_WARN: float = 1.1
const VENT_BURST: float = 0.8
const VENT_REACH: float = 96.0
const VENT_HALF_WIDTH: float = 24.0
const VENT_NOZZLE: float = 34.0
const CRACK_WARN: float = 0.9
const CRACK_OPEN: float = 2.2
const CRACK_SETTLE: float = 1.2
## Vent cycle lengths. Level 2 always uses the constants above; Level 3's suppression pipes
## (scripts/suppression_pipe.gd) reuse this cycle with their own lengths from level3.json.
var idle_time: float = VENT_IDLE
var warn_time: float = VENT_WARN
var burst_time: float = VENT_BURST
var kind: String = "vent"
var state: String = "idle"
var zone_width: float = 90.0
var side: float = -1.0
## Vent: seconds into the cycle. Crack: seconds spent in the current state.
var clock: float = 0.0
var phase: float = 0.0
var overlay: Node2D

func setup(config: Dictionary) -> void:
	kind = str(config.kind)
	position = Vector2(float(config.x), float(config.y))
	if kind == "vent":
		idle_time = float(config.get("idle", VENT_IDLE))
		warn_time = float(config.get("warn", VENT_WARN))
		burst_time = float(config.get("burst", VENT_BURST))
		clock = float(config.get("offset", 0.0))
		side = float(config.get("side", -1))
		state = _vent_state()
		# Steam draws over the player; the pipe and ground marks draw under.
		overlay = Node2D.new()
		overlay.z_index = 1
		overlay.draw.connect(_draw_steam)
		add_child(overlay)
	else:
		zone_width = float(config.get("width", 90.0))
		state = "stable"

func _vent_state() -> String:
	if clock < idle_time: return "idle"
	if clock < idle_time + warn_time: return "warning"
	return "burst"

func step(delta: float, standing: bool) -> String:
	# Returns the new state's name when it changed this step, otherwise "".
	var before: String = state
	phase += delta
	if kind == "vent":
		clock = fmod(clock + delta, idle_time + warn_time + burst_time)
		state = _vent_state()
	else:
		clock += delta
		if state == "stable" and standing:
			state = "warning"; clock = 0.0
		elif state == "warning" and clock >= CRACK_WARN:
			state = "open"; clock = 0.0
		elif state == "open" and clock >= CRACK_OPEN:
			state = "settling"; clock = 0.0
		elif state == "settling" and clock >= CRACK_SETTLE:
			state = "stable"; clock = 0.0
	queue_redraw()
	if overlay != null: overlay.queue_redraw()
	return state if state != before else ""

func is_dangerous() -> bool:
	return state == ("burst" if kind == "vent" else "open")

func covers(feet: Vector2) -> bool:
	# `feet` is the player's position. A vent fills a tall column; a crack only its surface line,
	# so a player who has jumped clear, or who walks on a different level, is never inside it.
	var dx: float = absf(feet.x - position.x)
	if kind == "vent":
		return dx < VENT_HALF_WIDTH and feet.y > position.y - VENT_REACH and feet.y < position.y + 8
	return dx < zone_width * 0.5 and feet.y >= position.y - 10 and feet.y <= position.y + 8

func _draw() -> void:
	if kind == "vent":
		_draw_pipe()
	else:
		_draw_crack()

# ---------- Vent ----------

func _draw_pipe() -> void:
	var rust: Color = Color("6b5444")
	var steel: Color = Color("5d6660")
	var shake: float = sin(phase * 70.0) * 1.6 if state == "warning" else 0.0
	# Wet stain and a footprint of the danger column on the ground.
	draw_rect(Rect2(-30, -2, 60, 3), Color(0.2, 0.17, 0.13, 0.5))
	if state == "warning":
		var fill: float = clampf((clock - idle_time) / warn_time, 0.0, 1.0)
		for stripe in range(-24, 24, 12):
			_draw_floor_tick(stripe, fill)
	# Ground pipe run with flanges, ending in the upright broken riser.
	var run_end: float = side * 140.0
	var run_left: float = minf(run_end, 0.0)
	draw_rect(Rect2(run_left, -13, 140, 13), steel)
	draw_rect(Rect2(run_left, -13, 140, 3), steel.lightened(0.18))
	for flange in [side * 40.0, side * 100.0]:
		draw_rect(Rect2(flange - 3, -16, 6, 19), steel.darkened(0.3))
	draw_rect(Rect2(run_left + (0 if side < 0 else 40), -9, 30, 4), rust)
	draw_rect(Rect2(-8 + shake, -VENT_NOZZLE, 16, VENT_NOZZLE), steel)
	draw_rect(Rect2(-8 + shake, -VENT_NOZZLE, 4, VENT_NOZZLE), steel.lightened(0.18))
	draw_rect(Rect2(-11 + shake, -20, 22, 5), steel.darkened(0.3))
	# Split top end: a jagged lip, hot-colored while it builds toward a burst.
	var lip: Color = rust
	if state == "warning":
		lip = Color("e0573e") if int(phase * 8.0) % 2 == 0 else Color("c2a15e")
	elif state == "burst":
		lip = Color("e0573e")
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10 + shake, -VENT_NOZZLE), Vector2(-5 + shake, -VENT_NOZZLE - 6), Vector2(-1 + shake, -VENT_NOZZLE - 1),
		Vector2(4 + shake, -VENT_NOZZLE - 7), Vector2(10 + shake, -VENT_NOZZLE)]), lip)

func _draw_floor_tick(offset: float, fill: float) -> void:
	# Hazard-yellow ticks on the floor that fill in as the burst gets closer.
	draw_rect(Rect2(offset, -4, 8, 4), Color(0.95, 0.75, 0.25, 0.25 + 0.6 * fill))

func _draw_steam() -> void:
	var puff: Color = Color(0.9, 0.92, 0.9)
	var shake: float = sin(phase * 70.0) * 1.6 if state == "warning" else 0.0
	if state == "idle":
		# A thin, lazy leak.
		for i in range(2):
			var age: float = fmod(phase * 0.5 + i * 0.5, 1.0)
			overlay.draw_circle(Vector2(shake + sin(age * 6.0) * 3.0, -VENT_NOZZLE - 6 - age * 22.0), 3.0 + age * 3.0, Color(puff, 0.22 * (1.0 - age)))
		return
	if state == "warning":
		var build: float = clampf((clock - idle_time) / warn_time, 0.0, 1.0)
		# Hissing jets that get taller, a pulsing glow and a blinking "!" sign above the pipe.
		for i in range(5):
			var age: float = fmod(phase * 1.8 + i * 0.2, 1.0)
			var rise: float = 24.0 + 40.0 * build
			overlay.draw_circle(Vector2(shake + sin(age * 9.0 + i) * 4.0, -VENT_NOZZLE - 6 - age * rise), 3.0 + age * 5.0, Color(puff, 0.5 * (1.0 - age)))
		overlay.draw_circle(Vector2(shake, -VENT_NOZZLE - 3), 10.0 + build * 8.0, Color(0.9, 0.35, 0.22, 0.14 + 0.2 * build))
		if int(phase * 6.0) % 2 == 0:
			overlay.draw_colored_polygon(PackedVector2Array([Vector2(-9, -VENT_REACH - 6), Vector2(9, -VENT_REACH - 6), Vector2(0, -VENT_REACH - 22)]), Color("e0573e"))
			overlay.draw_string(ThemeDB.fallback_font, Vector2(-3, -VENT_REACH - 8), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("1b1a1c"))
		return
	# Burst: a column of steam, fading in the last moments, with billows rolling up it.
	var left: float = burst_time - (clock - idle_time - warn_time)
	var fade: float = clampf(left / 0.25, 0.0, 1.0)
	overlay.draw_colored_polygon(PackedVector2Array([
		Vector2(-12, -VENT_NOZZLE), Vector2(12, -VENT_NOZZLE), Vector2(VENT_HALF_WIDTH, -VENT_REACH), Vector2(-VENT_HALF_WIDTH, -VENT_REACH)]),
		Color(puff, 0.34 * fade))
	for i in range(9):
		var age: float = fmod(phase * 2.6 + i / 9.0, 1.0)
		var y: float = -VENT_NOZZLE - age * (VENT_REACH - VENT_NOZZLE)
		overlay.draw_circle(Vector2(sin(age * 11.0 + i * 2.0) * 9.0, y), 7.0 + age * 9.0, Color(puff, 0.5 * fade * (1.0 - age * 0.5)))

# ---------- Cracked floor ----------

func _draw_crack() -> void:
	var half: float = zone_width * 0.5
	var on_dock: bool = position.y < 390.0
	var jitter: float = sin(phase * 60.0) * 1.8 if state == "warning" else 0.0
	if state == "open" or state == "settling":
		var depth: float = 9.0 if on_dock else 34.0
		var left: float = 1.0
		if state == "settling":
			left = 1.0 - clock / CRACK_SETTLE
		var hole: float = depth * left
		# The gap itself: dark, with a hot rim and loose rubble in it.
		draw_rect(Rect2(-half, 0, zone_width, hole), Color("1b1612"))
		draw_rect(Rect2(-half, 0, zone_width, 2), Color("c2a15e") if state == "open" else Color("8a7559"))
		for i in range(5):
			var x: float = -half + 12 + i * (zone_width - 24) / 4.0
			draw_colored_polygon(PackedVector2Array([Vector2(x - 6, hole), Vector2(x, hole - 9 * left), Vector2(x + 7, hole)]), Color("5f4d39"))
		draw_rect(Rect2(-half - 3, -2, 5, 3), Color("a38d6c"))
		draw_rect(Rect2(half - 2, -2, 5, 3), Color("a38d6c"))
		for i in range(4):
			var age: float = fmod(phase * 0.9 + i * 0.25, 1.0)
			draw_circle(Vector2(-half * 0.6 + i * half * 0.4, -4 - age * 26.0), 5.0 + age * 5.0, Color(0.64, 0.55, 0.42, 0.35 * (1.0 - age) * left))
		return
	# Hairline cracks at rest; they widen and flash while a collapse is coming.
	var warning: bool = state == "warning"
	var line: Color = Color("4d3f2f") if not warning else Color("2a1f16")
	var width: float = 1.5 if not warning else 2.5
	var points: PackedVector2Array = PackedVector2Array([Vector2(-half + jitter, 0)])
	var at: Vector2 = Vector2(-half, 0)
	var steps: int = 7
	for i in range(1, steps + 1):
		at = Vector2(-half + zone_width * i / steps + (jitter if i % 2 == 0 else -jitter), (4.0 if i % 2 == 0 else 10.0) + (0.0 if on_dock else 8.0))
		points.append(at)
	draw_polyline(points, line, width)
	draw_line(Vector2(-half * 0.2 + jitter, 6), Vector2(-half * 0.1 - jitter, 22 if not on_dock else 9), line, width)
	draw_line(Vector2(half * 0.3, 6), Vector2(half * 0.45 + jitter, 18 if not on_dock else 9), line, width)
	draw_rect(Rect2(-half, -1, zone_width, 2), Color(0.93, 0.9, 0.82, 0.28))
	if warning:
		var build: float = clampf(clock / CRACK_WARN, 0.0, 1.0)
		if int(phase * 8.0) % 2 == 0:
			draw_rect(Rect2(-half, -3, zone_width, 3), Color(0.95, 0.75, 0.25, 0.4 + 0.5 * build))
		for i in range(5):
			var age: float = fmod(phase * 2.2 + i * 0.2, 1.0)
			draw_circle(Vector2(-half * 0.8 + i * half * 0.4, -2 - age * 16.0), 2.0 + age * 3.0, Color(0.64, 0.55, 0.42, 0.55 * (1.0 - age)))
