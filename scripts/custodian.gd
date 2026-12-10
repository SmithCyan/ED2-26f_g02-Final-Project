extends Node2D
## The Custodian: OMNI's maintenance rig in the Level 4 core chamber, rising out of the cooling pool.
## Three phases, each with its own way in:
##   0 WATER - steam waves roll along the floor (low: jump; high jets: crouch or roll under; both blockable).
##             After a few waves its intake vents open for a moment: that is when it can be hurt.
##   1 FIRE  - it launches two fire drones (game.gd spawns them as forest enemies) and stays armored until
##             both are down; then its empty bays leave it open. Steam keeps coming, slower.
##   2 CORE  - the chest plate opens on a cycle, exposing the core. Scalding geysers erupt from the floor
##             grate under the player after a red ring warns. Dad loads the Signal Key meanwhile; once it is
##             in, the chest stays open and every attack comes slower.
## The node owns its timing, waves and geysers; game.gd turns events into sound, damage and the story.
## Position is the middle of its base on the pool floor; `front_x()` is the face the player can reach.
const PHASE_HP: Array = [18, 12, 15]
const PHASE_NAMES: Array = ["WATER", "FIRE", "CORE"]
const FRONT: float = 118.0
const WAVE_SPEED: float = 330.0
const WAVE_HALF: float = 16.0
const VENT_OPEN: float = 2.6
const BAY_OPEN: float = 4.5
const CHEST_OPEN: float = 3.0
const KEY_TIME: float = 22.0
const GEYSER_WARN: float = 1.1
const GEYSER_TIME: float = 0.45
const GEYSER_HALF: float = 52.0
const FLOOR: float = 400.0
var phase: int = 0
var health: int = 14
## sunk, rise, idle, wave, open, bays, warn, geyser, shift, crash, wreck
var mode: String = "sunk"
var timer: float = 0.0
var clock: float = 0.0
## Each wave: {"x", "kind" ("low"/"high"), "hit"}. x is in world space.
var waves: Array = []
var step_index: int = 0
var geyser_x: float = 0.0
var geyser_time: float = 0.0
## Signal Key progress, 0-100, phase 2 only.
var key: float = 0.0
var key_done: bool = false
var hurt: float = 0.0
var clang: float = 0.0
## 1 = under the water, 0 = fully risen.
var sink: float = 1.0
var defeated: bool = false
var bays_open: float = 0.0
var slow: float = 1.0

func _ready() -> void:
	z_index = 0

func front_x() -> float:
	return position.x - FRONT

func is_open() -> bool:
	if defeated: return false
	match phase:
		0, 1: return mode == "open"
		2: return mode == "open" or (key_done and mode not in ["shift", "crash", "wreck", "sunk", "rise"])
	return false

func fighting() -> bool:
	return not defeated and mode not in ["sunk", "rise", "shift", "crash", "wreck"]

func status_text() -> String:
	match mode:
		"sunk": return ""
		"rise": return "RISING FROM THE POOL"
		"shift": return "RECONFIGURING"
		"crash", "wreck": return "DOWN"
	if is_open():
		return ["VENTS OPEN · STRIKE!", "BAYS EMPTY · STRIKE!", "CORE EXPOSED · STRIKE!"][phase]
	return ["ARMORED · WAIT FOR THE VENTS", "ARMORED · BRING DOWN THE DRONES", "ARMORED · WAIT FOR THE CHEST"][phase]

func start() -> void:
	mode = "rise"; timer = 2.2; sink = 1.0

func think(delta: float, feet: Vector2, drones_alive: int) -> Array:
	# Returns the events that began this step: "ready", "wave", "open", "close", "launch", "warn", "geyser",
	# "phase", "key", "crashed".
	var events: Array = []
	clock += delta
	hurt = maxf(0.0, hurt - delta)
	clang = maxf(0.0, clang - delta)
	geyser_time = maxf(0.0, geyser_time - delta)
	timer -= delta
	for w in waves.duplicate():
		w.x -= WAVE_SPEED * delta
		if w.x < 0.0: waves.erase(w)
	bays_open = move_toward(bays_open, 1.0 if (phase == 1 and mode in ["launch", "open"]) else 0.0, delta * 2.0)
	if phase == 2 and fighting() and not key_done:
		key = minf(100.0, key + delta * 100.0 / KEY_TIME)
		if key >= 100.0:
			key_done = true; slow = 1.6
			events.append("key")
	match mode:
		"sunk", "wreck":
			pass
		"rise":
			sink = move_toward(sink, 0.0, delta / 2.0)
			if timer <= 0.0:
				sink = 0.0
				mode = "idle"; timer = 0.8
				events.append("ready")
		"shift":
			if timer <= 0.0:
				if phase == 1:
					mode = "launch"; timer = 1.0
					events.append("launch")
				else:
					# Phase 2 starts with the chest plate sliding open, so the new weak point is seen at once.
					mode = "open"; timer = CHEST_OPEN
					events.append("open")
		"crash":
			sink = move_toward(sink, 0.75, delta / 2.6)
			if timer <= 0.0:
				mode = "wreck"
				events.append("crashed")
		"launch":
			if timer <= 0.0:
				mode = "bays"; timer = 2.0
		"bays":
			# Phase 1: armored until both drones are down; steam keeps rolling in the meantime.
			if drones_alive <= 0:
				mode = "open"; timer = BAY_OPEN
				events.append("open")
			elif timer <= 0.0:
				_spawn_wave("low" if step_index % 2 == 0 else "high")
				step_index += 1
				timer = 3.0
				events.append("wave")
		"open":
			if timer <= 0.0:
				events.append("close")
				if phase == 1:
					mode = "launch"; timer = 1.0
					events.append("launch")
				else:
					mode = "idle"; timer = 0.8 * slow
		"warn":
			if timer <= 0.0:
				mode = "geyser"; timer = GEYSER_TIME; geyser_time = GEYSER_TIME
				events.append("geyser")
		"geyser":
			if timer <= 0.0:
				mode = "idle"; timer = 0.5 * slow
		"idle", "wave":
			if timer <= 0.0:
				_next_step(feet, events)
	queue_redraw()
	return events

func _next_step(feet: Vector2, events: Array) -> void:
	if phase == 0:
		# Waves in a short, readable pattern, then the vents open.
		var pattern: Array = ["low", "low", "open", "high", "low", "open", "low", "high", "high", "open"]
		var step: String = str(pattern[step_index % pattern.size()])
		step_index += 1
		if step == "open":
			mode = "open"; timer = VENT_OPEN
			events.append("open")
		else:
			_spawn_wave(step)
			mode = "wave"; timer = 1.25
			events.append("wave")
	elif phase == 2:
		var pattern2: Array = ["warn", "wave", "open", "warn", "warn", "wave", "open"]
		var step2: String = str(pattern2[step_index % pattern2.size()])
		step_index += 1
		match step2:
			"warn":
				mode = "warn"; timer = GEYSER_WARN * slow
				geyser_x = clampf(feet.x, 40.0, front_x() - 30.0)
				events.append("warn")
			"wave":
				_spawn_wave("high" if step_index % 3 == 0 else "low")
				mode = "wave"; timer = 1.1 * slow
				events.append("wave")
			"open":
				if key_done:
					mode = "idle"; timer = 0.6 * slow
				else:
					mode = "open"; timer = CHEST_OPEN
					events.append("open")

func _spawn_wave(kind: String) -> void:
	waves.append({"x": front_x() - 12.0, "kind": kind, "hit": false})

func wave_hit(feet: Vector2, top: float) -> Dictionary:
	# Low steam hugs the floor: anything standing on it is caught. High jets pass over a crouch or a roll.
	for w in waves:
		if w.hit or absf(feet.x - float(w.x)) > WAVE_HALF: continue
		if str(w.kind) == "low" and feet.y > 372.0:
			w.hit = true; return w
		if str(w.kind) == "high" and top < 360.0 and feet.y > 326.0:
			w.hit = true; return w
	return {}

func geyser_hits(feet: Vector2) -> bool:
	return absf(feet.x - geyser_x) < GEYSER_HALF and feet.y > 340.0

func take(amount: int) -> String:
	# "armored", "hit", "phase" or "defeated"; "" when it can't be hit at all right now.
	if not fighting(): return ""
	if not is_open():
		clang = 0.25
		return "armored"
	health -= amount
	hurt = 0.2
	if health > 0: return "hit"
	waves.clear()
	if phase < 2:
		phase += 1
		health = int(PHASE_HP[phase])
		mode = "shift"; timer = 2.0; step_index = 0
		return "phase"
	health = 0
	defeated = true
	mode = "crash"; timer = 2.6
	return "defeated"

# ---------- Drawing ----------

func _draw() -> void:
	var lift: float = sink * 300.0
	var o: Vector2 = Vector2(0, lift)
	var steel: Color = Color("4a5a64")
	var dark: Color = Color("232c32")
	var trim: Color = Color("7a8a94")
	var eye: Color = Color("7fd4c1")
	if mode in ["warn", "wave"] or (mode == "bays" and timer < 0.5): eye = Color("ff5a3c")
	if defeated: eye = Color("3a2f2c"); steel = steel.darkened(0.4); trim = trim.darkened(0.4)
	if hurt > 0.0:
		steel = Color("f4efe0"); trim = Color("ffffff"); dark = Color("cfc6b0")
	var tilt: float = 0.0
	if mode == "crash" or mode == "wreck": tilt = (0.75 - sink) * -0.1 + 0.08
	draw_set_transform(o, tilt, Vector2.ONE)
	# Pump base in the pool.
	draw_rect(Rect2(-120, -70, 240, 70), dark)
	for rib in range(-110, 120, 22):
		draw_rect(Rect2(rib, -70, 6, 70), steel.darkened(0.2))
	# Torso.
	draw_rect(Rect2(-100, -250, 200, 184), steel)
	draw_rect(Rect2(-100, -250, 200, 6), trim)
	draw_rect(Rect2(-100, -250, 200, 184), dark, false, 3)
	# Side fans.
	for side in [-1.0, 1.0]:
		var hub: Vector2 = Vector2(side * 76, -170)
		draw_circle(hub, 30, dark)
		var spin: float = clock * (14.0 if not defeated else 0.5)
		for blade in range(5):
			var a: float = spin + blade * TAU / 5.0
			draw_line(hub, hub + Vector2(cos(a), sin(a)) * 26, trim, 5)
		draw_circle(hub, 6, trim)
	# Drone bays on the shoulders (phase 1): doors slide apart.
	for side in [-1.0, 1.0]:
		var bay: Vector2 = Vector2(side * 60, -262)
		draw_rect(Rect2(bay.x - 26, bay.y - 18, 52, 22), dark)
		var gap: float = bays_open * 22.0
		draw_rect(Rect2(bay.x - 26, bay.y - 18, 26 - gap, 22), trim.darkened(0.2))
		draw_rect(Rect2(bay.x + gap, bay.y - 18, 26 - gap, 22), trim.darkened(0.2))
		if bays_open > 0.1:
			draw_rect(Rect2(bay.x - gap, bay.y - 16, gap * 2, 18), Color(1.0, 0.45, 0.25, 0.4 * bays_open))
	# Intake vents low on the front (phase 0 weak point).
	var vents_open: bool = phase == 0 and mode == "open"
	for i in range(4):
		var vy: float = -110 + i * 10
		draw_rect(Rect2(-98, vy, 34, 6), Color(1.0, 0.75, 0.35, 0.9) if vents_open else dark)
	if vents_open:
		draw_circle(Vector2(-90, -95), 26 + 4 * sin(clock * 18.0), Color(1.0, 0.7, 0.3, 0.22))
	# Chest plate over the core (phase 2 weak point).
	var chest_open: bool = phase == 2 and is_open()
	var core: Vector2 = Vector2(-30, -165)
	var pulse: float = 0.5 + 0.5 * sin(clock * 8.0)
	if chest_open:
		draw_circle(core, 30, Color(0.4, 0.8, 1.0, 0.3))
		draw_circle(core, 20, Color(0.6, 0.9, 1.0, 0.8 + 0.2 * pulse))
		draw_circle(core, 9, Color("ffffff"))
		draw_rect(Rect2(core.x - 46, core.y - 40, 10, 80), trim)
		draw_rect(Rect2(core.x + 36, core.y - 40, 10, 80), trim)
	else:
		draw_rect(Rect2(core.x - 40, core.y - 36, 80, 72), trim.darkened(0.1))
		draw_rect(Rect2(core.x - 40, core.y - 36, 80, 72), dark, false, 2)
		draw_line(Vector2(core.x, core.y - 36), Vector2(core.x, core.y + 36), dark, 2)
		draw_circle(core, 5, Color(0.5, 0.85, 1.0, 0.5 if phase == 2 else 0.25))
	# Head with one long eye slit.
	draw_rect(Rect2(-56, -300, 112, 46), steel.lightened(0.05))
	draw_rect(Rect2(-56, -300, 112, 46), dark, false, 3)
	draw_rect(Rect2(-48, -284, 96, 12), Color("101416"))
	var scan: float = -40.0 + 80.0 * (0.5 + 0.5 * sin(clock * 1.6))
	draw_rect(Rect2(scan - 10, -282, 20, 8), eye)
	draw_circle(Vector2(scan, -278), 14, Color(eye, 0.2))
	# Front arm braced on the walkway edge.
	draw_line(Vector2(-100, -120), Vector2(-136, -40), steel, 16)
	draw_line(Vector2(-136, -40), Vector2(-120, 0), steel, 14)
	draw_circle(Vector2(-136, -40), 10, dark)
	# Clang spark when struck while armored.
	if clang > 0.0:
		for i in range(6):
			var a: float = i * 1.05 + clock * 30.0
			var at: Vector2 = Vector2(-104, -150) + Vector2(cos(a), sin(a)) * 8
			draw_line(at, at + Vector2(cos(a), sin(a)) * 14, Color("ffdb77"), 2)
	if defeated:
		for i in range(4):
			var age: float = fmod(clock * 0.6 + i * 0.25, 1.0)
			draw_circle(Vector2(sin(i * 2.0) * 50, -240 - age * 80), 14 + age * 18, Color(0.3, 0.3, 0.32, 0.4 * (1.0 - age)))
	draw_set_transform(Vector2.ZERO)
	# The pool's surface in front of the base, so it really rises out of (and sinks into) the water.
	draw_rect(Rect2(-142, FLOOR - position.y - 6, 300, 220), Color("0e3a48"))
	for i in range(5):
		var w: float = fmod(clock * 0.8 + i / 5.0, 1.0)
		draw_line(Vector2(-130 + w * 260, FLOOR - position.y), Vector2(-110 + w * 260, FLOOR - position.y), Color(0.6, 0.9, 1.0, 0.4), 2)
	# Steam waves, travelling along the floor toward the player.
	for w in waves:
		var x: float = float(w.x) - position.x
		if str(w.kind) == "low":
			for i in range(6):
				var r: float = 9.0 + (i % 3) * 3.0
				draw_circle(Vector2(x + i * 9.0, FLOOR - position.y - 10 - (i % 2) * 6), r, Color(0.92, 0.95, 0.97, 0.75 - i * 0.1))
			draw_line(Vector2(x - 6, FLOOR - position.y - 2), Vector2(x + 60, FLOOR - position.y - 2), Color(1, 1, 1, 0.5), 2)
		else:
			var y: float = FLOOR - position.y - 52
			draw_line(Vector2(x - 4, y), Vector2(x + 70, y), Color(0.55, 0.85, 1.0, 0.35), 18)
			draw_line(Vector2(x - 4, y), Vector2(x + 70, y), Color(0.85, 0.95, 1.0, 0.85), 5)
			for i in range(4):
				draw_circle(Vector2(x + 10 + i * 16, y + sin(clock * 20.0 + i) * 4), 2.5, Color(0.85, 0.95, 1.0, 0.8))
	# Geyser: a red ring while it builds, then a column of scalding water.
	var ground: Vector2 = Vector2(geyser_x - position.x, FLOOR - position.y)
	if mode == "warn":
		var build: float = clampf(1.0 - timer / (GEYSER_WARN * slow), 0.0, 1.0)
		draw_set_transform(ground, 0, Vector2(1, 0.25))
		draw_circle(Vector2.ZERO, GEYSER_HALF + 6, Color(1.0, 0.2, 0.12, 0.10 + 0.25 * build))
		draw_arc(Vector2.ZERO, GEYSER_HALF, 0, TAU, 28, Color(1.0, 0.3, 0.2, 0.6 + 0.4 * sin(clock * 16.0)), 3)
		draw_set_transform(Vector2.ZERO)
		for i in range(5):
			draw_circle(ground + Vector2((i - 2) * 16, -4 - fmod(clock * 30 + i * 7, 14)), 2, Color(1, 1, 1, 0.6))
	if geyser_time > 0.0:
		var a: float = clampf(geyser_time / 0.15, 0.0, 1.0)
		draw_rect(Rect2(ground.x - GEYSER_HALF + 10, ground.y - 220, (GEYSER_HALF - 10) * 2, 220), Color(0.75, 0.9, 1.0, 0.45 * a))
		draw_rect(Rect2(ground.x - 14, ground.y - 240, 28, 240), Color(0.95, 0.98, 1.0, 0.8 * a))
