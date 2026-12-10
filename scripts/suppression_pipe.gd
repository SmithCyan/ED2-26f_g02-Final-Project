extends "res://scripts/hazard.gd"
## Level 3 broken fire-suppression riser (from level3.json's `suppressionPipes`). It reuses the Level 2 pipe
## vent from scripts/hazard.gd unchanged: the same idle -> warning -> burst loop, danger column and `covers`
## test, with cycle lengths from the JSON. Only the look is its own, so it reads as part of the forest's red
## suppression network rather than the seabed's grey steam pipes.
## The story: the network is still switched on, but line pressure is far too low to fight the fire. At rest
## the riser only dribbles; the pressure it does build comes out as a short scalding burst of steam. The
## sensor box beside it keeps blinking green regardless. `leakOnly` pipes dribble and never burst.
const RED: Color = Color("7a2c23")
const STEAM: Color = Color(0.86, 0.9, 0.93)
const WATER: Color = Color(0.52, 0.76, 0.9)
var leak_only: bool = false
var label: String = ""
## Fed by a restored manual station (game.gd): proper pressure, so it sprays like a sprinkler and never bursts.
var restored: bool = false
var flow: float = 0.0

func restore() -> void:
	restored = true
	label = "MANUAL FLOW"
	state = "idle"

func setup(config: Dictionary) -> void:
	# Set before the base setup, which asks `_vent_state` for the starting state.
	leak_only = bool(config.get("leakOnly", false))
	label = str(config.get("label", ""))
	var vent: Dictionary = config.duplicate()
	vent["kind"] = "vent"
	super.setup(vent)

func _vent_state() -> String:
	if leak_only or restored: return "idle"
	return super._vent_state()

func step(delta: float, standing: bool) -> String:
	if restored: flow = minf(1.0, flow + delta / 1.5)
	return super.step(delta, standing)

func _build() -> float:
	# 0 -> 1 across the warning.
	return clampf((clock - idle_time) / warn_time, 0.0, 1.0)

func _draw_pipe() -> void:
	var shake: float = sin(phase * 70.0) * 1.6 if state == "warning" else 0.0
	# Damp patch where it has been dribbling; ember-colored ticks fill in under the column as a burst builds.
	draw_rect(Rect2(-30, -2, 60, 3), Color(0.12, 0.15, 0.17, 0.6))
	if state == "warning":
		for stripe in range(-24, 24, 12):
			draw_rect(Rect2(stripe, -4, 8, 4), Color(1.0, 0.42, 0.2, 0.25 + 0.6 * _build()))
	# Ground main with flanges, running off into the network.
	var run_left: float = minf(side * 140.0, 0.0)
	draw_rect(Rect2(run_left, -11, 140, 11), RED)
	draw_rect(Rect2(run_left, -11, 140, 2), RED.lightened(0.2))
	for flange in [side * 45.0, side * 105.0]:
		draw_rect(Rect2(flange - 3, -14, 6, 16), RED.darkened(0.35))
	# The riser, its sprinkler head snapped off and lying in the ash.
	draw_rect(Rect2(-6 + shake, -VENT_NOZZLE, 12, VENT_NOZZLE), RED)
	draw_rect(Rect2(-6 + shake, -VENT_NOZZLE, 3, VENT_NOZZLE), RED.lightened(0.22))
	draw_line(Vector2(-side * 12, -2), Vector2(-side * 26, -7), Color("b9a07a"), 3)
	var lip: Color = RED.darkened(0.2)
	if state == "warning":
		lip = Color("ff7a3a") if int(phase * 8.0) % 2 == 0 else Color("c2a15e")
	elif state == "burst":
		lip = Color("ff7a3a")
	draw_colored_polygon(PackedVector2Array([
		Vector2(-8 + shake, -VENT_NOZZLE), Vector2(-4 + shake, -VENT_NOZZLE - 5), Vector2(0 + shake, -VENT_NOZZLE - 1),
		Vector2(4 + shake, -VENT_NOZZLE - 6), Vector2(8 + shake, -VENT_NOZZLE)]), lip)
	# Pressure gauge: the needle sits near empty, and only surges while a burst builds.
	var gauge: Vector2 = Vector2(-side * 13 + shake, -20)
	draw_circle(gauge, 7, Color("d8d0b9"))
	draw_arc(gauge, 7, 0, TAU, 16, Color("2b2725"), 1.5)
	draw_arc(gauge, 5, PI * 1.9, PI * 2.25, 6, Color("b04a36"), 1.5)
	var reading: float = 0.08 + 0.03 * sin(phase * 2.0)
	if restored:
		reading = lerpf(0.08, 0.86, flow) + 0.02 * sin(phase * 3.0)
	elif state == "warning":
		reading = 0.25 + 0.6 * _build() + 0.06 * sin(phase * 40.0)
	elif state == "burst":
		reading = 1.0
	var angle: float = lerpf(PI * 0.75, PI * 2.25, reading)
	draw_line(gauge, gauge + Vector2(cos(angle), sin(angle)) * 5.5, Color("1b1a1c"), 1.5)
	# Sensor box on a stake, still blinking its all-clear, and the line's plate.
	var box: float = side * 62.0
	draw_rect(Rect2(box - 1, -24, 2, 24), Color("3a3634"))
	draw_rect(Rect2(box - 7, -34, 14, 11), Color("2b2f2d"))
	var blink: bool = int(phase * 2.0) % 2 == 0
	draw_circle(Vector2(box, -28.5), 2.2, Color("6fe0a0") if blink else Color("244a34"))
	if label != "":
		var font: Font = ThemeDB.fallback_font
		var w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 6
		draw_rect(Rect2(box - w * 0.5, -46, w, 10), Color("b8b09a"))
		draw_string(font, Vector2(box - w * 0.5 + 3, -38.5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, RED)

func _draw_steam() -> void:
	var shake: float = sin(phase * 70.0) * 1.6 if state == "warning" else 0.0
	var top: Vector2 = Vector2(shake, -VENT_NOZZLE - 3)
	if restored:
		# A real sprinkler fan at last: water thrown out both sides in arcs, with mist where it lands.
		for i in range(16):
			var age: float = fmod(phase * 1.4 + i / 16.0, 1.0)
			var dir: float = -1.0 if i % 2 == 0 else 1.0
			var reach: float = (30.0 + (i % 4) * 14.0) * flow
			var at: Vector2 = top + Vector2(dir * reach * age, -26.0 * flow * age + 60.0 * age * age)
			overlay.draw_circle(at, 1.6, Color(WATER, 0.85 * (1.0 - age * 0.5)))
		for side in [-1.0, 1.0]:
			overlay.draw_circle(Vector2(side * 50.0 * flow, -6), 10.0 * flow, Color(STEAM, 0.12))
		return
	if state == "idle":
		# A weak dribble where there should be a spray, hissing to vapor on the hot ground.
		for i in range(3):
			var age: float = fmod(phase * 1.3 + i / 3.0, 1.0)
			overlay.draw_circle(top + Vector2(2 + i, age * (VENT_NOZZLE + 2)), 1.4, Color(WATER, 0.75 * (1.0 - age * 0.6)))
		var wisp: float = fmod(phase * 0.6, 1.0)
		overlay.draw_circle(Vector2(4, -4 - wisp * 18.0), 2.5 + wisp * 3.0, Color(STEAM, 0.25 * (1.0 - wisp)))
		return
	if state == "warning":
		var build: float = _build()
		# Spitting water and hissing jets that climb higher, a hot glow, and the "!" over the danger column.
		for i in range(5):
			var age: float = fmod(phase * 1.8 + i * 0.2, 1.0)
			overlay.draw_circle(top + Vector2(sin(age * 9.0 + i) * 4.0, -age * (20.0 + 40.0 * build)), 2.5 + age * 5.0, Color(STEAM, 0.5 * (1.0 - age)))
		for i in range(4):
			var age: float = fmod(phase * 2.4 + i * 0.25, 1.0)
			var dir: float = -1.0 if i % 2 == 0 else 1.0
			overlay.draw_circle(top + Vector2(dir * age * 18.0, -6 + age * age * 30.0), 1.3, Color(WATER, 0.8 * (1.0 - age)))
		overlay.draw_circle(top, 9.0 + build * 8.0, Color(1.0, 0.45, 0.2, 0.12 + 0.2 * build))
		if int(phase * 6.0) % 2 == 0:
			overlay.draw_colored_polygon(PackedVector2Array([Vector2(-9, -VENT_REACH - 6), Vector2(9, -VENT_REACH - 6), Vector2(0, -VENT_REACH - 22)]), Color("ff7a3a"))
			overlay.draw_string(ThemeDB.fallback_font, Vector2(-3, -VENT_REACH - 8), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("1b1a1c"))
		return
	# Burst: a short scalding column of steam with water spray thrown out of it, fading at the end.
	var left: float = burst_time - (clock - idle_time - warn_time)
	var fade: float = clampf(left / 0.25, 0.0, 1.0)
	overlay.draw_colored_polygon(PackedVector2Array([
		Vector2(-10, -VENT_NOZZLE), Vector2(10, -VENT_NOZZLE), Vector2(VENT_HALF_WIDTH, -VENT_REACH), Vector2(-VENT_HALF_WIDTH, -VENT_REACH)]),
		Color(STEAM, 0.3 * fade))
	for i in range(8):
		var age: float = fmod(phase * 2.6 + i / 8.0, 1.0)
		var y: float = -VENT_NOZZLE - age * (VENT_REACH - VENT_NOZZLE)
		overlay.draw_circle(Vector2(sin(age * 11.0 + i * 2.0) * 9.0, y), 6.0 + age * 9.0, Color(STEAM, 0.5 * fade * (1.0 - age * 0.5)))
	for i in range(10):
		var age: float = fmod(phase * 3.1 + i / 10.0, 1.0)
		var dir: float = -1.0 if i % 2 == 0 else 1.0
		var spread: float = 6.0 + (i % 5) * 4.0
		overlay.draw_circle(Vector2(dir * age * spread * 2.0, -VENT_NOZZLE - age * VENT_REACH * 0.8 + age * age * 40.0), 1.5, Color(WATER, 0.85 * fade * (1.0 - age)))
