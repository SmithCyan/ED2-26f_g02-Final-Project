extends Node2D
## Level 2 backdrop, drawn in code: cracked seabed, stranded hulls, containers and broken docks.
## Platform shapes come from assets/level2.json, so what is drawn matches what the player stands on.
var width: float = 4200.0
var platforms: Array = []
## Clue entries from level2.json; those with an "art" field get a small object drawn under their marker.
var things: Array = []
const FLOOR: float = 400.0

func _draw() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2
	_draw_sky()
	_draw_shoreline()
	_draw_ground(rng)
	for platform in platforms:
		match str(platform.kind):
			"dock": _draw_dock(platform)
			"hull": _draw_hull(platform)
			"cabin": _draw_cabin(platform)
			"container": _draw_container(platform)
	_draw_debris(rng)
	_draw_clue_props()

func _draw_clue_props() -> void:
	# Objects the clue markers sit on. Drawn last, with no random numbers, so the scenery above is unchanged.
	for thing in things:
		if not thing.has("art"): continue
		var x: float = float(thing.x)
		var base: float = float(thing.get("base", FLOOR))
		match str(thing.art):
			"board":
				draw_rect(Rect2(x - 20, base - 28, 4, 28), Color("3f3428"))
				draw_rect(Rect2(x + 16, base - 28, 4, 28), Color("3f3428"))
				draw_rect(Rect2(x - 26, base - 52, 52, 26), Color("c9c0a6"))
				draw_rect(Rect2(x - 26, base - 52, 52, 26), Color("6a6455"), false, 1)
				for line in range(3):
					draw_line(Vector2(x - 20, base - 44 + line * 7), Vector2(x + 20 - line * 6, base - 44 + line * 7), Color("6a6455"), 1)
			"desal":
				draw_rect(Rect2(x - 26, base - 42, 52, 42), Color("4d5b5e"))
				draw_rect(Rect2(x - 26, base - 42, 52, 4), Color("6a7a7d"))
				for slat in range(4):
					draw_line(Vector2(x - 20, base - 30 + slat * 6), Vector2(x + 6, base - 30 + slat * 6), Color("2f3a3c"), 1)
				draw_circle(Vector2(x + 16, base - 28), 3, Color("c2a15e"))
				draw_rect(Rect2(x + 26, base - 12, 24, 8), Color("5d6660"))
				draw_rect(Rect2(x - 26, base - 4, 52, 4), Color(0.93, 0.9, 0.82, 0.3))
			"cabinet":
				draw_rect(Rect2(x - 13, base - 40, 26, 40), Color("8a3a2e"))
				draw_rect(Rect2(x - 9, base - 34, 18, 22), Color("1f2224"))
				draw_line(Vector2(x - 9, base - 34), Vector2(x - 2, base - 24), Color("c9c0a6"), 1)
				draw_rect(Rect2(x - 3, base - 28, 6, 3), Color("6a6455"))
			"transformer":
				draw_rect(Rect2(x - 18, base - 30, 36, 30), Color("5a6064"))
				draw_rect(Rect2(x - 18, base - 30, 36, 3), Color("7c8387"))
				for post in [-11, 0, 11]:
					draw_rect(Rect2(x + post - 2, base - 40, 4, 10), Color("b8b09a"))
				draw_rect(Rect2(x - 6, base - 20, 12, 8), Color("c2a15e"))
			"console":
				draw_rect(Rect2(x - 15, base - 16, 30, 16), Color("2f3438"))
				draw_rect(Rect2(x - 11, base - 14, 22, 8), Color(0.5, 0.83, 0.76, 0.5))
				draw_rect(Rect2(x - 15, base - 16, 30, 16), Color("1f2224"), false, 1)
			"containerdoor":
				# Double cargo doors on a ground container, one leaf forced ajar with light (or dark) behind it.
				var top: float = base + 5
				var leaf: Color = Color(0.13, 0.12, 0.11, 0.35)
				draw_rect(Rect2(x - 23, top, 46, FLOOR - top), leaf)
				draw_line(Vector2(x, top), Vector2(x, FLOOR), Color("1f1c1a"), 1)
				for rod in [-15.0, -7.0, 7.0, 15.0]:
					draw_line(Vector2(x + rod, top + 2), Vector2(x + rod, FLOOR - 2), Color("2f3436"), 1.5)
					draw_rect(Rect2(x + rod - 2, top + 24, 4, 3), Color("2f3436"))
				var light: Color = Color(0.25, 0.32, 0.3, 0.9)
				match str(thing.get("light", "dim")):
					"warm": light = Color(1.0, 0.8, 0.45, 0.9)
					"hazard": light = Color(0.8, 0.32, 0.22, 0.6)
				draw_rect(Rect2(x - 1, top + 1, 5, FLOOR - top - 1), light)
				draw_colored_polygon(PackedVector2Array([Vector2(x + 4, FLOOR), Vector2(x - 1, FLOOR), Vector2(x - 14, FLOOR + 10), Vector2(x + 18, FLOOR + 10)]), Color(light, 0.18))
				if str(thing.get("light", "dim")) == "hazard":
					for stripe in range(4):
						draw_line(Vector2(x - 22 + stripe * 12, FLOOR - 2), Vector2(x - 16 + stripe * 12, FLOOR - 9), Color("e3c45a"), 2)
				_draw_door_cues(x, top, str(thing.get("light", "dim")), str(thing.get("mark", "")))
			"note":
				draw_rect(Rect2(x - 7, base - 14, 14, 14), Color("d8d0b9"))
				draw_rect(Rect2(x - 7, base - 14, 14, 14), Color("6a6455"), false, 1)
				draw_line(Vector2(x - 4, base - 9), Vector2(x + 4, base - 9), Color("6a6455"), 1)
				draw_line(Vector2(x - 4, base - 5), Vector2(x + 2, base - 5), Color("6a6455"), 1)

func _draw_door_cues(x: float, top: float, light: String, mark: String) -> void:
	# What sets an enterable container apart from the scenery ones: a pale door frame, a small lit lamp
	# in the door's own color, and a stenciled symbol on the left leaf hinting at what is inside.
	var stencil: Color = Color(0.93, 0.88, 0.72, 0.8)
	draw_rect(Rect2(x - 24, top - 1, 48, FLOOR - top + 1), Color(0.88, 0.82, 0.66, 0.5), false, 1.5)
	var lamp: Color = Color("7fd4c1")
	match light:
		"warm": lamp = Color("ffcf7a")
		"hazard": lamp = Color("ff7a5c")
	draw_rect(Rect2(x + 16, top + 1, 7, 3), Color("2f3436"))
	draw_circle(Vector2(x + 19.5, top + 6), 8.0, Color(lamp, 0.22))
	draw_circle(Vector2(x + 19.5, top + 6), 2.4, lamp)
	# High on the leaf, clear of the door's interaction ring.
	var at: Vector2 = Vector2(x - 12, top + 10)
	match mark:
		"files":
			draw_rect(Rect2(at + Vector2(-4, -5), Vector2(8, 10)), stencil, false, 1.5)
			draw_line(at + Vector2(-2, -1), at + Vector2(2, -1), stencil, 1)
			draw_line(at + Vector2(-2, 2), at + Vector2(2, 2), stencil, 1)
		"wrench":
			draw_line(at + Vector2(-4, 5), at + Vector2(2, -1), stencil, 2.5)
			draw_arc(at + Vector2(3, -2), 3.5, -2.2, 2.6, 10, stencil, 2)
		"valve":
			draw_arc(at, 5.5, 0, TAU, 16, stencil, 1.5)
			draw_line(at + Vector2(-5, 0), at + Vector2(5, 0), stencil, 1.5)
			draw_line(at + Vector2(0, -5), at + Vector2(0, 5), stencil, 1.5)

func _draw_sky() -> void:
	# Pale, dusty haze that darkens toward the top of the view.
	var bands: Array = [Color("2c2a2a"), Color("3a3532"), Color("4b433b"), Color("5e5345"), Color("75674f")]
	var top: float = -200.0
	var step: float = (FLOOR - top) / bands.size()
	for i in range(bands.size()):
		draw_rect(Rect2(-40, top + step * i, width + 80, step + 1), bands[i])
	draw_circle(Vector2(width * 0.62, 70), 26, Color(0.95, 0.78, 0.5, 0.35))
	draw_circle(Vector2(width * 0.62, 70), 16, Color(0.98, 0.86, 0.62, 0.55))
	# Far horizon: the old waterline as a faint, darker stripe.
	draw_rect(Rect2(-40, 352, width + 80, 6), Color(0.3, 0.27, 0.24, 0.5))

func _draw_shoreline() -> void:
	# The harbor wall the service road ends at.
	draw_colored_polygon(PackedVector2Array([Vector2(-40, 150), Vector2(20, 150), Vector2(40, 260), Vector2(55, FLOOR), Vector2(-40, FLOOR)]), Color("3d3a35"))
	for y in range(170, 400, 34):
		draw_line(Vector2(-40, y), Vector2(20 + (y - 150) * 0.14, y), Color("2f2c28"), 1)
	# A line of barnacle crust marks where the tide used to reach.
	draw_rect(Rect2(-40, 300, 86, 5), Color("6b6a5a"))
	draw_rect(Rect2(-6, 120, 8, 30), Color("4a4640"))
	draw_circle(Vector2(-2, 116), 6, Color("b04a36"))

func _draw_ground(rng: RandomNumberGenerator) -> void:
	draw_rect(Rect2(-40, FLOOR, width + 80, 240), Color("8a7559"))
	draw_rect(Rect2(-40, FLOOR, width + 80, 3), Color("a38d6c"))
	draw_rect(Rect2(-40, FLOOR + 60, width + 80, 180), Color("7a664c"))
	# Salt crust patches.
	for i in range(28):
		var x: float = rng.randf_range(0, width)
		draw_rect(Rect2(x, FLOOR + rng.randf_range(4, 40), rng.randf_range(40, 140), 3), Color(0.93, 0.9, 0.82, 0.25))
	# Polygonal crack network: jagged polylines running down from the surface.
	var x: float = -20.0
	while x < width:
		x += rng.randf_range(38, 90)
		var points: PackedVector2Array = PackedVector2Array([Vector2(x, FLOOR + 1)])
		var at: Vector2 = Vector2(x, FLOOR + 1)
		for j in range(rng.randi_range(3, 6)):
			at += Vector2(rng.randf_range(-18, 18), rng.randf_range(12, 34))
			points.append(at)
		draw_polyline(points, Color("4d3f2f"), 2.0 if rng.randf() < 0.3 else 1.0)
		if rng.randf() < 0.5:
			var branch: Vector2 = points[1]
			draw_line(branch, branch + Vector2(rng.randf_range(-30, 30), rng.randf_range(8, 22)), Color("5a4a37"), 1)
	# Horizontal plate edges so the surface reads as dried mud tiles.
	for i in range(60):
		var px: float = rng.randf_range(0, width)
		var py: float = FLOOR + rng.randf_range(14, 120)
		draw_line(Vector2(px, py), Vector2(px + rng.randf_range(20, 60), py + rng.randf_range(-4, 4)), Color("5f4d39"), 1)

func _draw_dock(platform: Dictionary) -> void:
	var x: float = float(platform.x)
	var y: float = float(platform.y)
	var w: float = float(platform.width)
	var wood: Color = Color("5b4a38")
	# Pylons sink past the old waterline into the mud.
	for px in [x + 8, x + w * 0.5 - 4, x + w - 16]:
		draw_rect(Rect2(px, y + 8, 8, FLOOR - y + 6), Color("3f3428"))
		draw_rect(Rect2(px, y + 40, 8, 5), Color("6b6a5a"))
	draw_rect(Rect2(x, y, w, 9), wood)
	for plank in range(int(x), int(x + w), 14):
		draw_line(Vector2(plank, y), Vector2(plank, y + 9), Color("44372a"), 1)
	# Snapped plank ends on both sides.
	draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x - 12, y + 2), Vector2(x - 4, y + 9), Vector2(x, y + 9)]), wood.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([Vector2(x + w, y), Vector2(x + w + 10, y + 4), Vector2(x + w, y + 9)]), wood.darkened(0.2))
	# Bollard with a dangling rope.
	draw_rect(Rect2(x + w * 0.3, y - 10, 9, 10), Color("2f3436"))
	draw_line(Vector2(x + w * 0.3 + 4, y - 4), Vector2(x + w * 0.3 - 6, y + 40), Color("8a7a5c"), 1.5)

func _draw_hull(platform: Dictionary) -> void:
	var x: float = float(platform.x)
	var y: float = float(platform.y)
	var w: float = float(platform.width)
	var paint: Color = Color("6f3a2f") if w > 300 else Color("40575c")
	# Hull leans on its keel, half buried in the seabed.
	var hull: PackedVector2Array = PackedVector2Array([
		Vector2(x - 14, y), Vector2(x + w + 34, y - 6), Vector2(x + w - 10, FLOOR + 6),
		Vector2(x + 24, FLOOR + 6)])
	draw_colored_polygon(hull, paint)
	# Rust streaks and a pale band where the waterline used to sit.
	draw_line(Vector2(x - 6, y + 34), Vector2(x + w + 22, y + 28), Color("c9c0a6"), 4)
	for i in range(int(w / 40)):
		var sx: float = x + 20 + i * 40
		draw_line(Vector2(sx, y + 38), Vector2(sx + 4, FLOOR), Color(0.35, 0.2, 0.14, 0.55), 2)
	for i in range(int(w / 70)):
		draw_circle(Vector2(x + 40 + i * 70, y + 18), 4, Color("1f2224"))
	draw_rect(Rect2(x - 14, y - 2, w + 48, 5), Color("2e2a27"))
	# Mud mounded up against the hull.
	draw_colored_polygon(PackedVector2Array([Vector2(x - 10, FLOOR + 2), Vector2(x + w * 0.5, FLOOR - 14), Vector2(x + w + 30, FLOOR + 2)]), Color("8a7559"))
	# Anchor chain running into a crack.
	draw_line(Vector2(x + w + 20, y + 10), Vector2(x + w + 60, FLOOR + 2), Color("3a3634"), 2)

func _draw_cabin(platform: Dictionary) -> void:
	var x: float = float(platform.x)
	var y: float = float(platform.y)
	var w: float = float(platform.width)
	var base: float = float(platform.get("base", FLOOR))
	draw_rect(Rect2(x, y, w, base - y), Color("b8b09a"))
	draw_rect(Rect2(x, y, w, base - y), Color("6a6455"), false, 1)
	for i in range(int((w - 10) / 22)):
		draw_rect(Rect2(x + 8 + i * 22, y + 12, 14, 10), Color("2b3133"))
	draw_rect(Rect2(x - 4, y - 4, w + 8, 5), Color("4a4640"))
	draw_line(Vector2(x + w * 0.5, y - 4), Vector2(x + w * 0.5, y - 34), Color("3a3634"), 2)
	draw_line(Vector2(x + w * 0.5 - 10, y - 26), Vector2(x + w * 0.5 + 10, y - 26), Color("3a3634"), 2)

func _draw_container(platform: Dictionary) -> void:
	var x: float = float(platform.x)
	var y: float = float(platform.y)
	var w: float = float(platform.width)
	var base: float = float(platform.get("base", FLOOR))
	var palette: Array = [Color("8a4b2c"), Color("3f5f6b"), Color("6b6a3a"), Color("7a3a3a")]
	var color: Color = palette[int(x / 10) % palette.size()]
	draw_rect(Rect2(x, y, w, base - y), color)
	for rib in range(int(x + 6), int(x + w - 4), 8):
		draw_line(Vector2(rib, y + 3), Vector2(rib, base - 3), color.darkened(0.25), 1)
	draw_rect(Rect2(x, y, w, base - y), color.darkened(0.45), false, 1.5)
	draw_rect(Rect2(x, y, w, 3), color.lightened(0.15))
	# Salt tide line and a rusted-through corner.
	draw_rect(Rect2(x, base - 14, w, 3), Color(0.9, 0.88, 0.8, 0.3))
	draw_colored_polygon(PackedVector2Array([Vector2(x + w - 18, base), Vector2(x + w, base - 16), Vector2(x + w, base)]), Color("2a2522"))

func _draw_debris(rng: RandomNumberGenerator) -> void:
	# Small set dressing on the open flats; none of it collides.
	for i in range(14):
		var x: float = rng.randf_range(1300, 1850) if i < 6 else rng.randf_range(3000, 3300)
		if i % 3 == 0:
			# Fish skeleton.
			draw_line(Vector2(x, FLOOR - 3), Vector2(x + 22, FLOOR - 3), Color("d8d0b9"), 1.5)
			for r in range(4):
				draw_line(Vector2(x + 4 + r * 4, FLOOR - 7), Vector2(x + 4 + r * 4, FLOOR + 1), Color("d8d0b9"), 1)
			draw_colored_polygon(PackedVector2Array([Vector2(x + 22, FLOOR - 7), Vector2(x + 30, FLOOR - 3), Vector2(x + 22, FLOOR + 1)]), Color("d8d0b9"))
		elif i % 3 == 1:
			# Faded buoy on its side.
			draw_circle(Vector2(x, FLOOR - 7), 7, Color("b05a36"))
			draw_rect(Rect2(x - 7, FLOOR - 9, 14, 3), Color("e0d6bc"))
		else:
			draw_circle(Vector2(x, FLOOR - 2), rng.randf_range(4, 9), Color("6a5a46"))
	# A dry channel sign half sunk near the far side.
	var sign_x: float = width - 260
	draw_rect(Rect2(sign_x, FLOOR - 60, 4, 60), Color("3a3634"))
	draw_rect(Rect2(sign_x - 26, FLOOR - 72, 56, 20), Color("c9c0a6"))
	draw_string(ThemeDB.fallback_font, Vector2(sign_x - 22, FLOOR - 58), "CHANNEL 4", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("3a3634"))
	# The trench edge at the endpoint: the ground darkens into a drop-off.
	draw_colored_polygon(PackedVector2Array([Vector2(width - 70, FLOOR + 3), Vector2(width + 40, FLOOR + 3), Vector2(width + 40, FLOOR + 240), Vector2(width - 20, FLOOR + 240)]), Color("2a241d"))
