extends Node2D
## Level 4 stealth layer for one place (from level4.json): searchlights, tripwire beams, phone-tracking cameras
## and cover. It owns their timing and answers the questions game.gd asks each frame (is this spot lit, is
## this x behind cover, did the player cross a live beam); game.gd owns suspicion, alarms and patrol bots.
## Draws in two layers: this node (behind the actors) for towers, light cones, cameras and patrol vision
## cones; `front` (z 4, over the actors) for cover, so a crouching player is hidden behind it, and the beams.
const LAMP_Y: float = 136.0
const SPOT_HALF: float = 46.0
const FLOOR: float = 400.0
## Patrol bots see this far ahead standing up, and this far when you crouch.
const VIEW: float = 170.0
const VIEW_CROUCHED: float = 100.0
const HIGH_BEAM_Y: float = 366.0
const LOW_BEAM_Y: float = 393.0
const CURTAIN_TOP: float = 250.0
var place: Dictionary = {}
var game: Node = null
var clock: float = 0.0
## 0-1 while the alarm is sounding: lights and beams turn red.
var alarm: float = 0.0
var front: Node2D

func _ready() -> void:
	front = Node2D.new()
	front.z_index = 4
	front.draw.connect(_draw_front)
	add_child(front)

func step(delta: float) -> void:
	clock += delta
	queue_redraw()
	front.queue_redraw()

# ---------- Questions game.gd asks ----------

func spot_x(light: Dictionary) -> float:
	var mid: float = (float(light.left) + float(light.right)) * 0.5
	var half: float = (float(light.right) - float(light.left)) * 0.5
	return mid + half * sin(clock * TAU / float(light.get("period", 6.0)) + float(light.get("phase", 0.0)))

func lit(feet: Vector2) -> bool:
	for light in place.get("searchlights", []):
		if absf(feet.x - spot_x(light)) < SPOT_HALF - 4.0 and feet.y > 250.0: return true
	return false

func in_cover(x: float) -> bool:
	for c in place.get("cover", []):
		if x >= float(c.x) + 8.0 and x <= float(c.x) + float(c.width) - 8.0: return true
	return false

func wire_on(wire: Dictionary) -> bool:
	if str(wire.kind) != "curtain": return true
	var on: float = float(wire.get("on", 1.4))
	var off: float = float(wire.get("off", 1.3))
	return fmod(clock + float(wire.get("offset", 0.0)), on + off) < on

func wire_hit(feet: Vector2, top: float) -> Dictionary:
	# A live beam crossing the player's body. `top` is the top of the body (lower when crouching or rolling).
	for wire in place.get("tripwires", []):
		if not wire_on(wire): continue
		var x: float = float(wire.x)
		match str(wire.kind):
			"curtain":
				if absf(feet.x - x) < 8.0 and feet.y > CURTAIN_TOP: return wire
			_:
				var y: float = HIGH_BEAM_Y if str(wire.kind) == "high" else LOW_BEAM_Y
				if absf(feet.x - x) < float(wire.get("span", 60)) * 0.5 + 4.0 and top < y and feet.y > y: return wire
	return {}

# ---------- Drawing ----------

func _alarm_mix(base: Color) -> Color:
	return base.lerp(Color(1.0, 0.25, 0.18, base.a), clampf(alarm, 0.0, 1.0))

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	# Searchlights: a cone from the lamp to a bright oval on the ground.
	for light in place.get("searchlights", []):
		var lx: float = float(light.x)
		var sx: float = spot_x(light)
		var beam: Color = _alarm_mix(Color(1.0, 0.96, 0.78, 0.10))
		draw_colored_polygon(PackedVector2Array([Vector2(lx - 6, LAMP_Y), Vector2(lx + 6, LAMP_Y), Vector2(sx + SPOT_HALF, FLOOR), Vector2(sx - SPOT_HALF, FLOOR)]), beam)
		draw_set_transform(Vector2(sx, FLOOR - 2), 0, Vector2(1, 0.22))
		draw_circle(Vector2.ZERO, SPOT_HALF + 8, _alarm_mix(Color(1.0, 0.96, 0.78, 0.10)))
		draw_circle(Vector2.ZERO, SPOT_HALF, _alarm_mix(Color(1.0, 0.96, 0.8, 0.28)))
		draw_set_transform(Vector2.ZERO)
		# The lamp head, angled at the spot.
		var aim: Vector2 = (Vector2(sx, FLOOR) - Vector2(lx, LAMP_Y)).normalized()
		draw_line(Vector2(lx, LAMP_Y - 4), Vector2(lx, LAMP_Y - 4) + aim * 16, Color("4a535a"), 12)
		draw_circle(Vector2(lx, LAMP_Y - 4) + aim * 16, 6, _alarm_mix(Color(1.0, 0.97, 0.85, 1.0)))
	# Phone-tracking cameras on poles. They look for devices, so they slide right past you.
	for cam in place.get("cameras", []):
		var cx: float = float(cam.x)
		var head: Vector2 = Vector2(cx, 262)
		draw_rect(Rect2(cx - 2, 262, 4, FLOOR - 262), Color("30373c"))
		var target: float
		if cam.has("phone"):
			target = float(cam.phone) + sin(clock * 5.0) * 2.0
		else:
			var mid: float = (float(cam.left) + float(cam.right)) * 0.5
			target = mid + (float(cam.right) - mid) * sin(clock * 0.9)
		var aim: Vector2 = (Vector2(target, FLOOR) - head).normalized()
		draw_colored_polygon(PackedVector2Array([head, Vector2(target - 22, FLOOR), Vector2(target + 22, FLOOR)]), Color(0.5, 0.9, 0.75, 0.05))
		draw_line(head, head + aim * 14, Color("596267"), 8)
		draw_circle(head + aim * 14, 3, Color("7fd4c1"))
		if cam.has("phone"):
			var phone: Vector2 = Vector2(float(cam.phone), FLOOR - 2)
			draw_rect(Rect2(phone.x - 5, phone.y - 3, 10, 3), Color("1a1a1c"))
			draw_rect(Rect2(phone.x - 4, phone.y - 3, 8, 1.5), Color(0.6, 0.95, 0.85, 0.8))
			var blink: float = 0.6 + 0.4 * sin(clock * 6.0)
			draw_arc(phone + Vector2(0, -4), 12, 0, TAU, 16, Color(1.0, 0.35, 0.25, blink), 1.5)
			draw_string(font, phone + Vector2(-48, -22), "DEVICE FOUND · TRACKING", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.45, 0.35, blink))
		if game != null and is_instance_valid(game.player) and absf(game.player.position.x - target) < 60.0:
			draw_string(font, Vector2(cx - 24, 250), "NO DEVICE", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("7fd4c1"))
	# Tripwire posts (the beams are in the front layer).
	for wire in place.get("tripwires", []):
		var x: float = float(wire.x)
		if str(wire.kind) == "curtain":
			draw_rect(Rect2(x - 7, CURTAIN_TOP - 12, 14, 10), Color("30373c"))
			draw_rect(Rect2(x - 7, FLOOR - 4, 14, 4), Color("30373c"))
		else:
			var half: float = float(wire.get("span", 60)) * 0.5
			var y: float = HIGH_BEAM_Y if str(wire.kind) == "high" else LOW_BEAM_Y
			for side in [-1.0, 1.0]:
				draw_rect(Rect2(x + side * half - 3, y - 6, 6, FLOOR - y + 6), Color("30373c"))
				draw_circle(Vector2(x + side * half, y), 3, Color("e0573e"))
	# Patrol bots' vision cones.
	if game != null:
		for guard in game.guards:
			if not is_instance_valid(guard) or not guard.has_meta("unaware"): continue
			var eye: Vector2 = guard.position + Vector2(guard.facing * 6.0, -44.0)
			var suspect: float = clampf(float(guard.get_meta("suspect", 0.0)), 0.0, 1.0)
			var tint: Color = Color(1.0, 0.92, 0.55, 0.10).lerp(Color(1.0, 0.45, 0.25, 0.22), suspect)
			draw_colored_polygon(PackedVector2Array([eye, eye + Vector2(guard.facing * VIEW, -34), eye + Vector2(guard.facing * VIEW, 40)]), tint)
			draw_colored_polygon(PackedVector2Array([eye, eye + Vector2(guard.facing * VIEW_CROUCHED, -20), eye + Vector2(guard.facing * VIEW_CROUCHED, 40)]), Color(tint, tint.a * 0.8))

func _draw_front() -> void:
	# Cover: low walls and crates in front of the actors. Crouch behind one and nothing can see you.
	for c in place.get("cover", []):
		var x: float = float(c.x)
		var w: float = float(c.width)
		# See-through while the player is behind it, so a crouched player never vanishes.
		var fade: float = 1.0
		if game != null and is_instance_valid(game.player) and game.player.position.x > x - 12.0 and game.player.position.x < x + w + 12.0:
			fade = 0.55
		match str(c.kind):
			"crate":
				front.draw_rect(Rect2(x, FLOOR - 38, w, 38), Color(Color("3c4245"), fade))
				front.draw_rect(Rect2(x, FLOOR - 38, w, 38), Color(Color("1f2427"), fade), false, 2)
				front.draw_line(Vector2(x + 3, FLOOR - 35), Vector2(x + w - 3, FLOOR - 3), Color(Color("2d3336"), fade), 2)
				front.draw_rect(Rect2(x + 8, FLOOR - 30, w - 16, 8), Color(Color("2a5a60"), fade))
			"tank":
				front.draw_rect(Rect2(x, FLOOR - 40, w, 40), Color(Color("4a5458"), fade))
				front.draw_rect(Rect2(x, FLOOR - 40, w, 5), Color(Color("6a767a"), fade))
				front.draw_rect(Rect2(x + w * 0.5 - 6, FLOOR - 46, 12, 6), Color(Color("3a4448"), fade))
				front.draw_string(ThemeDB.fallback_font, Vector2(x + 6, FLOOR - 16), "H2O", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(Color("c9d8d4"), fade))
			_:
				front.draw_colored_polygon(PackedVector2Array([Vector2(x, FLOOR), Vector2(x + 8, FLOOR - 34), Vector2(x + w - 8, FLOOR - 34), Vector2(x + w, FLOOR)]), Color(Color("5a5d5a"), fade))
				front.draw_rect(Rect2(x + 8, FLOOR - 34, w - 16, 3), Color(Color("7a7d78"), fade))
				for stripe in range(3):
					front.draw_line(Vector2(x + 12 + stripe * 14, FLOOR - 26), Vector2(x + 20 + stripe * 14, FLOOR - 18), Color(Color("c9a030"), fade), 3)
	# Beams.
	for wire in place.get("tripwires", []):
		var on: bool = wire_on(wire)
		var x: float = float(wire.x)
		var red: Color = Color(1.0, 0.2, 0.15, 0.85 + 0.15 * sin(clock * 20.0))
		if str(wire.kind) == "curtain":
			if on:
				front.draw_line(Vector2(x, CURTAIN_TOP), Vector2(x, FLOOR - 4), Color(1.0, 0.25, 0.2, 0.25), 9)
				front.draw_line(Vector2(x, CURTAIN_TOP), Vector2(x, FLOOR - 4), red, 2)
			else:
				var y: float = CURTAIN_TOP
				while y < FLOOR - 4:
					front.draw_line(Vector2(x, y), Vector2(x, y + 4), Color(1.0, 0.3, 0.25, 0.25), 1)
					y += 10.0
		else:
			var half: float = float(wire.get("span", 60)) * 0.5
			var by: float = HIGH_BEAM_Y if str(wire.kind) == "high" else LOW_BEAM_Y
			front.draw_line(Vector2(x - half, by), Vector2(x + half, by), Color(1.0, 0.25, 0.2, 0.22), 6)
			front.draw_line(Vector2(x - half, by), Vector2(x + half, by), red, 1.5)
	# The eye over the player: how close the facility is to noticing you.
	if game == null or not is_instance_valid(game.player): return
	var level: float = clampf(float(game.suspicion), 0.0, 1.0)
	var at: Vector2 = game.player.position + Vector2(0, -70 if not game.crouching else -56)
	if float(game.alarm_timer) > 0.0:
		front.draw_string(ThemeDB.fallback_font, at + Vector2(-18, 4), "ALARM", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.35, 0.25, 0.6 + 0.4 * sin(clock * 16.0)))
		return
	if level > 0.02:
		var ink: Color = Color("f4efe0").lerp(Color("ff5a3c"), level)
		var lid: PackedVector2Array = PackedVector2Array()
		for i in range(13):
			var t: float = i / 12.0
			lid.append(at + Vector2(lerpf(-12, 12, t), -sin(t * PI) * 7.0))
		for i in range(13):
			var t: float = 1.0 - i / 12.0
			lid.append(at + Vector2(lerpf(-12, 12, t), sin(t * PI) * 7.0))
		front.draw_colored_polygon(lid, Color(0.08, 0.08, 0.09, 0.85))
		front.draw_polyline(lid, ink, 1.5, true)
		front.draw_circle(at, 4.5 * level + 1.0, ink)
		front.draw_rect(Rect2(at.x - 14, at.y + 10, 28, 3), Color(0.1, 0.1, 0.1, 0.8))
		front.draw_rect(Rect2(at.x - 14, at.y + 10, 28 * level, 3), ink)
	elif game.crouching and game.in_hiding:
		front.draw_string(ThemeDB.fallback_font, at + Vector2(-20, 4), "HIDDEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.6, 0.85, 0.8, 0.8))
