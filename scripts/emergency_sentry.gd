extends StaticBody2D
## Level 3 emergency sentry (from level3.json `enemies`, kind "sentry"): a checkpoint barrier deployed to keep
## residents out of the fire zone, still enforcing the evacuation boundary after the response system failed.
## Stationary. It only notices the player on its own level and within ZONE:
##   idle -> warning (lightbar flashes, lidar locks on, "!") -> fires one slow pulse at chest height -> cooldown
## Pulses can be jumped or blocked. Inside MIN_RANGE it is too close to aim and holds fire, so fists can reach it
## safely. The pistol ray hits its body (collision layer 4). game.gd owns health changes, loot and destruction.
const MAX_HEALTH: int = 7
const ZONE: float = 230.0
const LEVEL: float = 40.0
const MIN_RANGE: float = 50.0
const WARN: float = 0.9
const COOLDOWN: float = 2.2
const PULSE_SPEED: float = 150.0
const PULSE_RANGE: float = 220.0
## Pulse height above the sentry's base: chest height, so a jump clears it.
const PULSE_Y: float = -28.0
const MUZZLE: float = 22.0
var health: int = MAX_HEALTH
var hurt: float = 0.0
var facing: float = -1.0
var mode: String = "idle"
var timer: float = 0.0
var clock: float = 0.0
## Live pulses in world x: {"x", "dir", "travel"}.
var pulses: Array = []

func setup(config: Dictionary) -> void:
	position = Vector2(float(config.x), float(config.get("base", 400)))
	facing = float(config.get("facing", -1))
	collision_layer = 4
	collision_mask = 0
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(44, 52)
	shape.shape = box
	shape.position.y = -26
	add_child(shape)
	# Pulses draw over the player.
	z_index = 2

func think(delta: float, feet: Vector2) -> String:
	# Moves its pulses and returns "warning" or "fire" on the step that happens, otherwise "".
	clock += delta
	hurt = maxf(0.0, hurt - delta)
	timer = maxf(0.0, timer - delta)
	for i in range(pulses.size() - 1, -1, -1):
		var pulse: Dictionary = pulses[i]
		pulse.x += pulse.dir * PULSE_SPEED * delta
		pulse.travel += PULSE_SPEED * delta
		if pulse.travel > PULSE_RANGE: pulses.remove_at(i)
	var event: String = ""
	var dx: float = feet.x - position.x
	match mode:
		"idle":
			if inside(feet) and absf(dx) >= MIN_RANGE:
				facing = signf(dx); mode = "warning"; timer = WARN; event = "warning"
		"warning":
			if timer <= 0.0:
				mode = "cooldown"
				if absf(dx) < MIN_RANGE:
					# Too close to aim: it holds fire and resets.
					timer = 1.0
				else:
					timer = COOLDOWN
					pulses.append({"x": position.x + facing * MUZZLE, "dir": facing, "travel": 0.0})
					event = "fire"
		"cooldown":
			if timer <= 0.0:
				mode = "idle"
	queue_redraw()
	return event

func inside(feet: Vector2) -> bool:
	return absf(feet.x - position.x) < ZONE and absf(feet.y - position.y) < LEVEL

func pulse_hit(feet: Vector2) -> int:
	# Index of a pulse overlapping the player's body, or -1. Jumping lifts the body clear of it.
	var y: float = position.y + PULSE_Y
	for i in range(pulses.size()):
		if absf(float(pulses[i].x) - feet.x) < 12.0 and y > feet.y - 44.0 and y < feet.y - 2.0:
			return i
	return -1

func punchable(feet: Vector2, player_facing: float) -> bool:
	var offset: float = (position.x - feet.x) * player_facing
	return offset >= 0.0 and offset <= 50.0 and absf(position.y - feet.y) < 30.0

func _draw() -> void:
	var f: float = facing
	var concrete: Color = Color("8c8478")
	var red: Color = Color("b04a36")
	var white: Color = Color("ddd6c6")
	var dark: Color = Color("24282a")
	var steel: Color = Color("5d6264")
	var warning: bool = mode == "warning"
	if hurt > 0.0:
		concrete = Color("f4efe0"); red = Color("ffffff"); white = Color("ffffff"); dark = Color("cfc6b0"); steel = Color("cfc6b0")
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 30, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO)
	# Jersey barrier: sloped concrete block with red and white checkpoint stripes and a RESTRICTED plate.
	draw_colored_polygon(PackedVector2Array([Vector2(-28, 0), Vector2(28, 0), Vector2(22, -12), Vector2(18, -22), Vector2(-18, -22), Vector2(-22, -12)]), concrete)
	for s in range(5):
		var x: float = -20 + s * 9
		draw_colored_polygon(PackedVector2Array([Vector2(x, -12), Vector2(x + 5, -12), Vector2(x + 9, -21), Vector2(x + 4, -21)]), red if s % 2 == 0 else white)
	draw_rect(Rect2(-18, -10, 36, 7), Color("e3d8bb"))
	draw_string(ThemeDB.fallback_font, Vector2(-16, -4.5), "RESTRICTED", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color("8a2e24"))
	draw_colored_polygon(PackedVector2Array([Vector2(16, 0), Vector2(28, 0), Vector2(22, -12)]), Color(0.08, 0.06, 0.05, 0.5))
	# Mast with the emergency lightbar.
	draw_rect(Rect2(-2, -50, 4, 28), steel)
	draw_rect(Rect2(-17, -56, 34, 7), dark)
	var rate: float = 14.0 if warning else 2.5
	var on: bool = int(clock * rate) % 2 == 0
	for i in range(4):
		var lamp: Color = Color("ff3b2a") if i % 2 == 0 else Color("ffa030")
		var lit: bool = on == (i % 2 == 0)
		if hurt > 0.0: lamp = Color("ffffff")
		draw_rect(Rect2(-15 + i * 8, -55, 6, 5), lamp if lit else lamp.darkened(0.65))
		if lit: draw_circle(Vector2(-12 + i * 8, -52.5), 7.0, Color(lamp, 0.15))
	# Lidar drum on top: sweeps while idle, locks toward its target while warning.
	draw_rect(Rect2(-6, -64, 12, 8), steel.darkened(0.2))
	draw_rect(Rect2(-6, -62, 12, 2), Color(0.5, 0.83, 0.76, 0.7) if not warning else Color("ff5a3c"))
	var beam: float = sin(clock * 1.6) * 0.5 if not warning else 0.0
	var side: float = f if warning else (1.0 if sin(clock * 0.8) >= 0.0 else -1.0)
	var beam_dir: Vector2 = Vector2(cos(beam) * side, sin(beam) * 0.3 + 0.12)
	draw_line(Vector2(0, -61), Vector2(0, -61) + beam_dir * 70.0, Color(1.0, 0.25, 0.2, 0.55) if warning else Color(0.5, 0.83, 0.76, 0.25), 1)
	# Pulse emitter on the barrier top, facing its target; the aperture glows as it charges.
	var charge: float = clampf(1.0 - timer / WARN, 0.0, 1.0) if warning else 0.0
	draw_rect(Rect2(f * 10 - 6, -32, 12, 10), dark)
	draw_rect(Rect2(f * 16 - 2, -31, 6 if f > 0 else -6, 8), steel)
	draw_circle(Vector2(f * MUZZLE, PULSE_Y + 1), 3, Color(1.0, 0.45, 0.25, 0.35 + 0.65 * charge))
	if warning:
		draw_circle(Vector2(f * MUZZLE, PULSE_Y + 1), 5 + 6 * charge, Color(1.0, 0.35, 0.2, 0.15 + 0.2 * charge))
		draw_string(ThemeDB.fallback_font, Vector2(-3, -76), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffdb77"))
	draw_rect(Rect2(-16, -72, 32, 3), Color("322c2a"))
	draw_rect(Rect2(-16, -72, 32.0 * health / float(MAX_HEALTH), 3), Color("dc8268"))
	# Pulses: a bright core inside an expanding ring, with a short trail behind.
	for pulse in pulses:
		var at: Vector2 = Vector2(float(pulse.x) - position.x, PULSE_Y)
		var wobble: float = sin(clock * 20.0 + float(pulse.travel) * 0.1)
		for t in range(4):
			draw_circle(at - Vector2(float(pulse.dir) * t * 7.0, 0), 4.0 - t * 0.8, Color(1.0, 0.4, 0.25, 0.3 - t * 0.06))
		draw_circle(at, 9.0 + wobble, Color(1.0, 0.3, 0.2, 0.18))
		draw_arc(at, 7.0 + wobble, 0, TAU, 16, Color(1.0, 0.5, 0.3, 0.85), 1.5)
		draw_circle(at, 3.5, Color("fff1c4"))
	if hurt > 0.0:
		for i in range(4):
			var angle: float = i * 1.6 + hurt * 50.0
			var from: Vector2 = Vector2(0, -30) + Vector2(cos(angle), sin(angle)) * 12.0
			draw_line(from, from + Vector2(cos(angle), sin(angle)) * 6.0, Color("ffdb77"), 1.5)
