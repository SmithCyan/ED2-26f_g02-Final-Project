extends Node2D
## Level 3 backdrop, drawn in code: a smoke-choked sky, a burning far ridge, charred and burning trees,
## scorched forest floor, the Level 2 pipeline running on inland, ranger structures and broken fire pipes.
## Layout comes from assets/level3.json (`places.forest`), and platform shapes are drawn from the same
## entries the player stands on, so what you see lines up with what you can land on.
## Three layers: the static scene (drawn once), `flames` (fire, warning lights and drips, redrawn each
## frame but only near the camera) and `haze` (embers and smoke drifting in front of the actors).
## Clue markers sit on small props drawn here to match each clue (`art` in level3.json), and status `signs`
## with a `label` are drawn as lit panels on posts. Both are static scenery; game.gd handles reading them.
## Nothing here hurts the player; game.gd owns the hazards: burning brush (scripts/fire_zone.gd), falling
## branches (scripts/falling_branch.gd) and broken suppression risers (scripts/suppression_pipe.gd).
const FLOOR: float = 400.0
var width: float = 4400.0
## The `places.forest` entry from level3.json. Set before the node is added to the tree.
var place: Dictionary = {}
var clock: float = 0.0
var flames: Node2D
var haze: Node2D
## Burning trees (by x) that a restored suppression station has knocked down, with the time it happened.
## Their crown fire shrinks to embers and steam. Rebuilt empty with the forest, so a restart relights them.
var doused_trees: Dictionary = {}
## Both Level 3 requirements are met (game.gd): the gatepost panel goes green and the gate stands open.
var gate_open: bool = false

func douse_tree(x: float) -> void:
	if not doused_trees.has(x): doused_trees[x] = clock

func _ready() -> void:
	width = float(place.get("width", width))
	flames = Node2D.new()
	flames.draw.connect(_draw_flames)
	add_child(flames)
	haze = Node2D.new()
	haze.z_index = 4
	haze.draw.connect(_draw_haze)
	add_child(haze)

func _process(delta: float) -> void:
	clock += delta
	flames.queue_redraw()
	haze.queue_redraw()

static func soft_circle(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	# Smoke and glow as stacked circles that fade toward the rim, instead of one hard-edged disc.
	for i in range(4):
		canvas.draw_circle(center, radius * (1.0 - i * 0.2), Color(color, color.a * 0.4))

func _view() -> Rect2:
	# The visible part of the world, padded, so the animated layers skip anything off screen.
	var camera: Camera2D = get_viewport().get_camera_2d()
	var center: Vector2 = camera.get_screen_center_position() if camera != null else Vector2(480, 260)
	return Rect2(center.x - 560, center.y - 340, 1120, 680)

# ---------- Static scene ----------

func _draw() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	_draw_sky()
	_draw_far_ridges(rng)
	_draw_back_trees(rng)
	_draw_pipeline()
	for tree in place.get("burningTrees", []):
		_draw_trunk(float(tree.x), float(tree.height))
	for prop in place.get("props", []):
		_draw_prop(prop)
	for speaker in place.get("speakers", []):
		_draw_speaker_pole(float(speaker.x))
	_draw_ground(rng)
	for platform in place.get("platforms", []):
		_draw_platform(platform)
	_draw_debris(rng)
	_draw_signs()
	_draw_clue_props()

func _draw_sky() -> void:
	# Smoke-brown overhead, glowing orange toward the horizon where the hills are burning.
	var bands: Array = [Color("171312"), Color("221a17"), Color("31211b"), Color("45291d"), Color("5e331e"), Color("7a3f1f")]
	var top: float = -200.0
	var step: float = (FLOOR - top) / bands.size()
	for i in range(bands.size()):
		draw_rect(Rect2(-40, top + step * i, width + 80, step + 1), bands[i])
	# The sun as a dull red coin behind the smoke.
	var sun: Vector2 = Vector2(width * 0.45, 40)
	soft_circle(self, sun, 80, Color(0.85, 0.32, 0.14, 0.08))
	draw_circle(sun, 22, Color(0.82, 0.3, 0.16, 0.55))

func _ridge_points(rng: RandomNumberGenerator, base: float, rough: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array([Vector2(-40, FLOOR)])
	var x: float = -40.0
	while x < width + 80:
		points.append(Vector2(x, base + rng.randf_range(-rough, rough)))
		x += rng.randf_range(60, 120)
	points.append(Vector2(width + 80, base))
	points.append(Vector2(width + 80, FLOOR))
	return points

func _draw_far_ridges(rng: RandomNumberGenerator) -> void:
	# Two hill lines with dead tree spikes; stretches of the far one glow where it is still burning.
	for layer in range(2):
		var base: float = 250.0 if layer == 0 else 305.0
		var color: Color = Color("2c201b") if layer == 0 else Color("201815")
		var points: PackedVector2Array = _ridge_points(rng, base, 28.0 if layer == 0 else 20.0)
		draw_colored_polygon(points, color)
		for i in range(1, points.size() - 3):
			var a: Vector2 = points[i]
			var b: Vector2 = points[i + 1]
			if layer == 0 and rng.randf() < 0.35:
				draw_line(a, b, Color(1.0, 0.42, 0.14, 0.12), 9)
				draw_line(a, b, Color(1.0, 0.55, 0.2, 0.55), 1.5)
			var spikes: int = int((b.x - a.x) / 18.0)
			for s in range(spikes):
				var t: float = (s + rng.randf()) / maxf(1, spikes)
				var at: Vector2 = a.lerp(b, t)
				var tall: float = rng.randf_range(10, 26) * (0.7 if layer == 0 else 1.0)
				draw_line(at, at + Vector2(rng.randf_range(-2, 2), -tall), color, 2)

func _draw_back_trees(rng: RandomNumberGenerator) -> void:
	# Charred trunks with no fire left in them, some snapped, a few with embers still in the cracks.
	for i in range(64):
		var x: float = rng.randf_range(0, width)
		var tall: float = rng.randf_range(110, 250)
		var thick: float = rng.randf_range(5, 10)
		var bark: Color = Color("1d1613").lerp(Color("2c221d"), rng.randf())
		var lean: float = rng.randf_range(-6, 6)
		draw_colored_polygon(PackedVector2Array([Vector2(x - thick * 0.5, FLOOR), Vector2(x + thick * 0.5, FLOOR),
			Vector2(x + lean + thick * 0.25, FLOOR - tall), Vector2(x + lean - thick * 0.25, FLOOR - tall)]), bark)
		for b in range(rng.randi_range(1, 3)):
			var y: float = FLOOR - tall * rng.randf_range(0.45, 0.9)
			var side: float = -1.0 if rng.randf() < 0.5 else 1.0
			draw_line(Vector2(x + lean * 0.6, y), Vector2(x + lean * 0.6 + side * rng.randf_range(10, 26), y - rng.randf_range(6, 18)), bark, 2)
		if rng.randf() < 0.25:
			var glow_y: float = FLOOR - rng.randf_range(20, tall * 0.6)
			draw_rect(Rect2(x - 1, glow_y, 2, rng.randf_range(6, 14)), Color(1.0, 0.45, 0.15, 0.6))

func _draw_pipeline() -> void:
	# The pipe from the seabed, still running inland: scorched but intact, on low concrete saddles.
	var top: float = 356.0
	var bottom: float = 382.0
	var end: float = width - 70.0
	draw_rect(Rect2(-40, top, end + 40, bottom - top), Color("474d4f"))
	draw_rect(Rect2(-40, top + 2, end + 40, 3), Color("687072"))
	draw_rect(Rect2(-40, bottom - 5, end + 40, 5), Color("2b3032"))
	var x: float = 60.0
	while x < end:
		draw_rect(Rect2(x - 4, top - 3, 8, bottom - top + 6), Color("3a4042"))
		draw_rect(Rect2(x - 14, bottom, 28, FLOOR - bottom), Color("5a5650"))
		draw_circle(Vector2(x + 90, top + 10), 9, Color(0.1, 0.08, 0.07, 0.45))
		x += 230.0

func _draw_trunk(x: float, tall: float) -> void:
	# A big burning tree: thick charred trunk, glowing cracks and branch stubs. Its flames are animated.
	var bark: Color = Color("15100e")
	draw_colored_polygon(PackedVector2Array([Vector2(x - 12, FLOOR), Vector2(x + 12, FLOOR), Vector2(x + 6, FLOOR - tall), Vector2(x - 5, FLOOR - tall)]), bark)
	draw_line(Vector2(x - 4, FLOOR - 10), Vector2(x - 2, FLOOR - tall * 0.8), Color("2a1f1a"), 1)
	for i in range(4):
		var y: float = FLOOR - tall * (0.2 + i * 0.18)
		draw_line(Vector2(x + (3 if i % 2 == 0 else -4), y), Vector2(x + (1 if i % 2 == 0 else -2), y + 12), Color(1.0, 0.5, 0.18, 0.7), 1.5)
	for b in range(3):
		var y: float = FLOOR - tall * (0.62 + b * 0.12)
		var side: float = -1.0 if b % 2 == 0 else 1.0
		draw_line(Vector2(x, y), Vector2(x + side * (22 + b * 4), y - 16), bark, 3)
	# Burned-out roots flaring into the soil.
	draw_line(Vector2(x - 10, FLOOR - 2), Vector2(x - 22, FLOOR + 3), bark, 3)
	draw_line(Vector2(x + 10, FLOOR - 2), Vector2(x + 20, FLOOR + 4), bark, 3)

func _draw_speaker_pole(x: float) -> void:
	# Emergency broadcast mast: horn speakers and a status box. Its light blinks in the animated layer.
	draw_rect(Rect2(x - 2, 230, 4, FLOOR - 230), Color("3a3634"))
	draw_rect(Rect2(x - 9, 300, 18, 22), Color("4a4f4c"))
	draw_rect(Rect2(x - 9, 300, 18, 22), Color("2b2f2d"), false, 1)
	for side in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(x, 236), Vector2(x + side * 6, 232), Vector2(x + side * 18, 226), Vector2(x + side * 18, 244), Vector2(x + side * 6, 240)]), Color("6b6f6a"))
	draw_rect(Rect2(x - 5, 244, 10, 4), Color("2b2f2d"))

func _draw_prop(prop: Dictionary) -> void:
	var x: float = float(prop.x)
	var wood: Color = Color("4a3a2c")
	var soot: Color = Color("1c1512")
	var font: Font = ThemeDB.fallback_font
	match str(prop.kind):
		"sign":
			# Trailhead sign, one corner burned away.
			draw_rect(Rect2(x - 44, FLOOR - 52, 4, 52), soot)
			draw_rect(Rect2(x + 40, FLOOR - 52, 4, 52), soot)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 52, FLOOR - 72), Vector2(x + 52, FLOOR - 72), Vector2(x + 52, FLOOR - 58), Vector2(x + 40, FLOOR - 50), Vector2(x - 52, FLOOR - 50)]), Color("6b5a3e"))
			draw_string(font, Vector2(x - 47, FLOOR - 57), str(prop.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("e3d8bb"))
			draw_rect(Rect2(x + 30, FLOOR - 62, 22, 12), Color(0.1, 0.07, 0.05, 0.6))
		"station":
			# Ranger station: scorched plank walls under the flat roof the player can stand on.
			var w: float = float(prop.width)
			var top: float = float(prop.top)
			draw_rect(Rect2(x, top, w, FLOOR - top), wood)
			for plank in range(int(top) + 8, int(FLOOR), 9):
				draw_line(Vector2(x, plank), Vector2(x + w, plank), wood.darkened(0.3), 1)
			draw_colored_polygon(PackedVector2Array([Vector2(x + 40, FLOOR), Vector2(x + 130, FLOOR), Vector2(x + 110, top + 20), Vector2(x + 60, top + 8)]), Color(0.08, 0.06, 0.05, 0.55))
			# Window lit from inside by fire, a door hanging open, and the station board.
			draw_rect(Rect2(x + 26, top + 26, 34, 24), Color("1a1210"))
			draw_rect(Rect2(x + 29, top + 29, 28, 18), Color(1.0, 0.5, 0.2, 0.55))
			draw_line(Vector2(x + 29, top + 29), Vector2(x + 50, top + 44), Color("1a1210"), 1)
			draw_rect(Rect2(x + 150, top + 34, 30, FLOOR - top - 34), Color("120d0b"))
			draw_colored_polygon(PackedVector2Array([Vector2(x + 180, top + 34), Vector2(x + 196, top + 40), Vector2(x + 196, FLOOR - 4), Vector2(x + 180, FLOOR)]), wood.darkened(0.2))
			draw_rect(Rect2(x + 80, top + 12, 56, 12), Color("2f4a3a"))
			draw_string(font, Vector2(x + 83, top + 21), "RANGER STN", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("d8d0b9"))
			# Roof sprinkler riser, snapped off.
			draw_rect(Rect2(x + w - 30, top - 22, 5, 22), Color("8a2e24"))
			draw_line(Vector2(x + w - 28, top - 22), Vector2(x + w - 18, top - 30), Color("8a2e24"), 3)
		"suppression":
			# Fire-suppression main along the ground: red pipe, sprinkler risers, several snapped and dry.
			var w: float = float(prop.width)
			var red: Color = Color("7a2c23")
			draw_rect(Rect2(x, FLOOR - 10, w, 8), red)
			draw_rect(Rect2(x, FLOOR - 10, w, 2), red.lightened(0.2))
			var i: int = 0
			for rx in range(int(x) + 30, int(x + w), 85):
				if i % 3 == 1:
					# Snapped riser: a stub, and the top section lying in the ash.
					draw_rect(Rect2(rx - 2, FLOOR - 26, 5, 16), red)
					draw_line(Vector2(rx + 8, FLOOR - 3), Vector2(rx + 30, FLOOR - 8), red, 4)
				else:
					draw_rect(Rect2(rx - 2, FLOOR - 52, 5, 42), red)
					draw_rect(Rect2(rx - 6, FLOOR - 56, 13, 5), Color("b9a07a"))
				i += 1
			# Manual valve, wheel rusted in place, and the zone plate.
			draw_rect(Rect2(x + w * 0.5 - 6, FLOOR - 22, 12, 12), red.darkened(0.2))
			draw_arc(Vector2(x + w * 0.5, FLOOR - 28), 8, 0, TAU, 16, Color("6b5444"), 2)
			draw_rect(Rect2(x + 4, FLOOR - 40, 54, 14), Color("b8b09a"))
			draw_string(font, Vector2(x + 7, FLOOR - 30), "SUPPR. ZONE 4", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("7a2c23"))
		"tower":
			# Fire lookout: charred legs and bracing from the ground to its deck, a ladder, and the cab on top.
			var w: float = float(prop.width)
			var top: float = float(prop.top)
			for leg in [x + 8, x + w - 12]:
				draw_rect(Rect2(leg, top, 5, FLOOR - top), soot)
			for y in range(int(top) + 20, int(FLOOR), 40):
				draw_line(Vector2(x + 10, y), Vector2(x + w - 10, y + 36), soot, 2)
				draw_line(Vector2(x + w - 10, y), Vector2(x + 10, y + 36), soot, 2)
			draw_rect(Rect2(x - 12, top, 4, FLOOR - top), Color("3a2c22"))
			draw_rect(Rect2(x - 2, top, 4, FLOOR - top), Color("3a2c22"))
			for rung in range(int(top) + 8, int(FLOOR), 14):
				draw_line(Vector2(x - 12, rung), Vector2(x + 2, rung), Color("3a2c22"), 2)
			var cab: float = top - 58
			draw_rect(Rect2(x + 6, cab, w - 12, 58), wood.darkened(0.35))
			draw_rect(Rect2(x + 16, cab + 12, w - 32, 18), Color(1.0, 0.48, 0.18, 0.4))
			draw_line(Vector2(x + 16, cab + 12), Vector2(x + w - 16, cab + 30), soot, 2)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 4, cab), Vector2(x + w * 0.5, cab - 22), Vector2(x + w + 4, cab)]), Color("2a1f19"))
			draw_rect(Rect2(x + w * 0.5 - 1, cab - 34, 2, 12), Color("3a3634"))
		"tank":
			# Fire reserve tank with its sight glass nearly empty.
			draw_rect(Rect2(x - 60, 290, 120, FLOOR - 290), Color("525a58"))
			draw_rect(Rect2(x - 60, 290, 120, 6), Color("6a7371"))
			for band in [310.0, 350.0, 385.0]:
				draw_rect(Rect2(x - 60, band, 120, 3), Color("3c4341"))
			draw_rect(Rect2(x - 54, 300, 10, 92), Color("1f2426"))
			draw_rect(Rect2(x - 52, 386, 6, 5), Color(0.45, 0.72, 0.8, 0.85))
			draw_rect(Rect2(x - 30, 318, 78, 14), Color("b8b09a"))
			draw_string(font, Vector2(x - 27, 328), "FIRE RESERVE 2", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("3a3634"))
			draw_string(font, Vector2(x - 40, 397), "6%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("e3d8bb"))
			draw_circle(Vector2(x + 20, 360), 14, Color(0.08, 0.06, 0.05, 0.4))
		"gate":
			# Firebreak fence and welded gate; the pipeline runs under it into a pumping station beyond.
			draw_rect(Rect2(x + 40, 250, 120, FLOOR - 250), Color("2b2725"))
			draw_rect(Rect2(x + 52, 268, 22, 14), Color("1a1715"))
			draw_rect(Rect2(x + 110, 236, 10, 14), Color("2b2725"))
			for post in [x - 70, x - 20, x + 30]:
				draw_rect(Rect2(post, 290, 4, FLOOR - 290), Color("4a4f4c"))
			draw_line(Vector2(x - 70, 292), Vector2(x + 34, 292), Color("4a4f4c"), 2)
			for mesh in range(int(x) - 70, int(x) + 30, 8):
				draw_line(Vector2(mesh, 294), Vector2(mesh + 8, 302), Color(0.6, 0.62, 0.6, 0.35), 1)
				draw_line(Vector2(mesh + 8, 294), Vector2(mesh, 302), Color(0.6, 0.62, 0.6, 0.35), 1)
			draw_rect(Rect2(x - 70, 294, 104, FLOOR - 294), Color(0.55, 0.57, 0.55, 0.12))
			draw_rect(Rect2(x - 26, 300, 4, 60), Color("c2a15e"))
			draw_rect(Rect2(x + 30, 318, 22, 16), Color("1f2224"))
			draw_rect(Rect2(x - 80, FLOOR - 30, 30, 24), Color("b04a36"))
			draw_string(font, Vector2(x - 78, FLOOR - 15), "FIRE 9", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("e3d8bb"))

func _draw_ground(rng: RandomNumberGenerator) -> void:
	# Forest floor: dark soil under a skin of ash, scorch patches, burned grass and a few live coals.
	draw_rect(Rect2(-40, FLOOR, width + 80, 240), Color("2a201b"))
	draw_rect(Rect2(-40, FLOOR, width + 80, 3), Color("54473c"))
	draw_rect(Rect2(-40, FLOOR + 50, width + 80, 190), Color("211915"))
	for i in range(40):
		var x: float = rng.randf_range(0, width)
		draw_rect(Rect2(x, FLOOR + rng.randf_range(3, 30), rng.randf_range(30, 110), 2), Color(0.7, 0.68, 0.64, 0.18))
	for i in range(26):
		var x: float = rng.randf_range(0, width)
		draw_set_transform(Vector2(x, FLOOR + 2), 0, Vector2(1, 0.18))
		draw_circle(Vector2.ZERO, rng.randf_range(30, 70), Color(0.06, 0.04, 0.03, 0.5))
		draw_set_transform(Vector2.ZERO)
	for i in range(90):
		var x: float = rng.randf_range(0, width)
		draw_line(Vector2(x, FLOOR), Vector2(x + rng.randf_range(-3, 3), FLOOR - rng.randf_range(3, 8)), Color("1a1411"), 1)
	for i in range(50):
		draw_circle(Vector2(rng.randf_range(0, width), FLOOR + rng.randf_range(2, 18)), rng.randf_range(0.8, 1.6), Color(1.0, 0.5, 0.18, rng.randf_range(0.35, 0.7)))
	# Roots and buried stones in the soil.
	for i in range(30):
		var x: float = rng.randf_range(0, width)
		var y: float = FLOOR + rng.randf_range(12, 90)
		draw_line(Vector2(x, y), Vector2(x + rng.randf_range(20, 50), y + rng.randf_range(-6, 10)), Color("3a2c22"), 1.5)
		draw_circle(Vector2(rng.randf_range(0, width), FLOOR + rng.randf_range(20, 120)), rng.randf_range(3, 7), Color("3a332e"))

func _draw_platform(platform: Dictionary) -> void:
	var x: float = float(platform.x)
	var y: float = float(platform.y)
	var w: float = float(platform.width)
	match str(platform.kind):
		"log":
			# Fallen trunk lying on the floor; its top is the platform.
			var thick: float = FLOOR - y
			var bark: Color = Color("2a1d16")
			draw_rect(Rect2(x, y, w, thick), bark)
			draw_circle(Vector2(x, y + thick * 0.5), thick * 0.5, bark.darkened(0.2))
			draw_circle(Vector2(x + w, y + thick * 0.5), thick * 0.5, Color("5a3f2c"))
			draw_arc(Vector2(x + w, y + thick * 0.5), thick * 0.3, 0, TAU, 18, Color("3a2a1e"), 1.5)
			draw_arc(Vector2(x + w, y + thick * 0.5), thick * 0.14, 0, TAU, 12, Color("3a2a1e"), 1.5)
			draw_rect(Rect2(x, y, w, 3), Color("4a3526"))
			for i in range(int(w / 26)):
				var bx: float = x + 12 + i * 26
				draw_line(Vector2(bx, y + 6), Vector2(bx + 10, y + thick - 8), Color("170f0b"), 1.5)
			draw_line(Vector2(x + w * 0.3, y + 10), Vector2(x + w * 0.42, y + 14), Color(1.0, 0.5, 0.18, 0.7), 1.5)
		"crate":
			draw_rect(Rect2(x, y, w, FLOOR - y), Color("5b4a38"))
			draw_rect(Rect2(x, y, w, FLOOR - y), Color("2f251c"), false, 1.5)
			draw_line(Vector2(x, y), Vector2(x + w, FLOOR), Color("3f3428"), 2)
			draw_line(Vector2(x + w, y), Vector2(x, FLOOR), Color("3f3428"), 2)
			draw_rect(Rect2(x + 6, y + 8, w - 12, 10), Color("b04a36"))
			draw_string(ThemeDB.fallback_font, Vector2(x + 8, y + 16), "FIRE KIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("e3d8bb"))
		"roof":
			# Station roof slab with eaves and a broken rail.
			draw_rect(Rect2(x - 8, y, w + 16, 8), Color("2a211b"))
			draw_rect(Rect2(x - 8, y, w + 16, 2), Color("5a4a3a"))
			for post in range(int(x) + 6, int(x + w * 0.6), 28):
				draw_rect(Rect2(post, y - 16, 3, 16), Color("3a2c22"))
			draw_line(Vector2(x + 6, y - 14), Vector2(x + w * 0.6, y - 10), Color("3a2c22"), 2)
		"rock":
			_draw_rock(x, y, w, FLOOR, Color("3c3632"))
		"ridge":
			# A taller shelf of rock with strata, and dead shrubs along its top.
			_draw_rock(x, y, w, FLOOR, Color("332e2a"))
			for s in range(int(y) + 18, int(FLOOR) - 6, 22):
				draw_line(Vector2(x + 6, s), Vector2(x + w - 8, s + 4), Color("27231f"), 1.5)
			for shrub in range(int(x) + 14, int(x + w) - 8, 34):
				draw_line(Vector2(shrub, y), Vector2(shrub - 4, y - 10), Color("1a1411"), 1.5)
				draw_line(Vector2(shrub, y), Vector2(shrub + 5, y - 8), Color("1a1411"), 1.5)
		"bridge":
			# Burned footbridge: charred planks, two blackened supports to the floor, a sagging rope rail.
			var post_color: Color = Color("1f1713")
			for post in [x + 10, x + w - 14]:
				draw_rect(Rect2(post, y + 6, 5, FLOOR - y - 6), post_color)
			draw_line(Vector2(x + 12, y + 30), Vector2(x + w - 12, y + 70), post_color, 2)
			draw_rect(Rect2(x, y, w, 7), Color("3d2d22"))
			for plank in range(int(x), int(x + w), 12):
				draw_line(Vector2(plank, y), Vector2(plank, y + 7), Color("1a120e"), 1)
			draw_rect(Rect2(x + w * 0.4, y, 18, 7), Color("151010"))
			draw_rect(Rect2(x, y - 22, 3, 22), post_color)
			draw_rect(Rect2(x + w - 3, y - 22, 3, 22), post_color)
			draw_polyline(PackedVector2Array([Vector2(x + 1, y - 20), Vector2(x + w * 0.5, y - 10), Vector2(x + w - 1, y - 20)]), Color("6b5a44"), 1.5)
			# Torn plank ends hanging under each end.
			draw_line(Vector2(x + 2, y + 7), Vector2(x - 4, y + 22), Color("3d2d22"), 3)
			draw_line(Vector2(x + w - 2, y + 7), Vector2(x + w + 3, y + 20), Color("3d2d22"), 3)
		"plank":
			draw_rect(Rect2(x, y, w, 7), Color("3d2d22"))
			draw_rect(Rect2(x, y, w, 2), Color("5a4434"))
			draw_line(Vector2(x + w * 0.3, y + 3), Vector2(x + w * 0.5, y + 3), Color(1.0, 0.5, 0.18, 0.5), 1)

func _draw_rock(x: float, y: float, w: float, base: float, stone: Color) -> void:
	# Irregular outcrop whose flat top sits exactly on the platform line.
	draw_colored_polygon(PackedVector2Array([Vector2(x - 8, base), Vector2(x - 2, y + 12), Vector2(x + 6, y), Vector2(x + w - 6, y),
		Vector2(x + w + 2, y + 16), Vector2(x + w + 8, base)]), stone)
	draw_rect(Rect2(x + 4, y, w - 8, 3), stone.lightened(0.28))
	draw_line(Vector2(x + w * 0.3, y + 8), Vector2(x + w * 0.24, y + 30), stone.darkened(0.3), 1.5)
	draw_line(Vector2(x + w * 0.7, y + 14), Vector2(x + w * 0.78, y + 40), stone.darkened(0.3), 1.5)
	draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.5, y + 4), Vector2(x + w * 0.65, y + 4), Vector2(x + w * 0.6, y + 26)]), Color(0.05, 0.04, 0.03, 0.35))

func _draw_debris(rng: RandomNumberGenerator) -> void:
	# Smoldering stumps, loose stones and fallen branches; none of it collides.
	for i in range(22):
		var x: float = rng.randf_range(60, width - 120)
		match i % 3:
			0:
				draw_rect(Rect2(x - 7, FLOOR - 14, 14, 14), Color("1c1512"))
				draw_rect(Rect2(x - 4, FLOOR - 15, 8, 2), Color(1.0, 0.5, 0.18, 0.6))
			1:
				draw_circle(Vector2(x, FLOOR - 3), rng.randf_range(4, 8), Color("4a433d"))
			_:
				draw_line(Vector2(x, FLOOR - 2), Vector2(x + rng.randf_range(20, 40), FLOOR - rng.randf_range(4, 10)), Color("241a15"), 2)

# ---------- Clue props and status signs ----------

func _draw_signs() -> void:
	# Small lit status panels on posts (level3.json `signs` with a `label`): green for an all-clear the forest
	# contradicts, red for a failure. They are scenery and notes only; they never give signals.
	var font: Font = ThemeDB.fallback_font
	for sign in place.get("signs", []):
		if not sign.has("label"): continue
		var x: float = float(sign.x)
		var lines: PackedStringArray = str(sign.label).split("\n")
		var w: float = 0.0
		for line in lines:
			w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x)
		w += 12.0
		var h: float = 6.0 + lines.size() * 9.0
		var top: float = FLOOR - 56.0 - h
		var ink: Color = Color("6fe0a0") if str(sign.get("tone", "ok")) == "ok" else Color("e0573e")
		draw_rect(Rect2(x - 1.5, top + h, 3, FLOOR - top - h), Color("3a3634"))
		draw_rect(Rect2(x - w * 0.5 - 2, top - 2, w + 4, h + 4), Color("2b2725"))
		draw_rect(Rect2(x - w * 0.5, top, w, h), Color("141817"))
		draw_rect(Rect2(x - w * 0.5, top, w, h), Color(ink, 0.08))
		for i in range(lines.size()):
			draw_string(font, Vector2(x - w * 0.5 + 6, top + 10 + i * 9.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 7, ink)
		# Scorch creeping up from the bottom corner.
		draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.5 + 2, top + h + 2), Vector2(x + w * 0.5 - 14, top + h + 2), Vector2(x + w * 0.5 + 2, top + h - 6)]), Color(0.06, 0.04, 0.03, 0.8))

func _draw_paper_lines(x: float, y: float, w: float, rows: int, ink: Color) -> void:
	for row in range(rows):
		draw_line(Vector2(x, y + row * 3.0), Vector2(x + w - (row % 2) * 3.0, y + row * 3.0), ink, 1)

func _draw_clue_props() -> void:
	# The object each clue marker sits on, matching what the clue is (level3.json `art`).
	var font: Font = ThemeDB.fallback_font
	var paper: Color = Color("d8d0b9")
	var ink: Color = Color("6a6455")
	var steel: Color = Color("3a3f3d")
	var screen: Color = Color(0.3, 0.75, 0.5, 0.8)
	for thing in place.get("things", []):
		if not thing.has("art"): continue
		var x: float = float(thing.x)
		var base: float = float(thing.get("base", FLOOR))
		match str(thing.art):
			"terminal":
				# Public fire-risk kiosk under a rain hood, its screen still showing LOW.
				draw_rect(Rect2(x - 3, base - 42, 6, 42), Color("3a3634"))
				draw_rect(Rect2(x - 17, base - 64, 34, 24), Color("2b2f2d"))
				draw_rect(Rect2(x - 14, base - 61, 28, 15), screen)
				draw_string(font, Vector2(x - 9, base - 50), "LOW", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("10301e"))
				draw_rect(Rect2(x - 20, base - 67, 40, 4), Color("4a4f4c"))
				draw_rect(Rect2(x - 14, base - 46, 28, 3), Color(0.12, 0.1, 0.09, 0.6))
			"clipboard":
				# Duty log hanging off the roof rail on a nail.
				draw_rect(Rect2(x - 1, base - 34, 2, 34), Color("3a2c22"))
				draw_rect(Rect2(x - 9, base - 32, 18, 22), Color("6b4f36"))
				draw_rect(Rect2(x - 7, base - 28, 14, 16), paper)
				_draw_paper_lines(x - 5, base - 25, 10, 4, ink)
				draw_rect(Rect2(x - 4, base - 34, 8, 3), Color("8a8f8c"))
			"notice":
				# Printed advisory pinned to the station wall, red header, one corner burned off.
				draw_rect(Rect2(x - 10, base - 72, 20, 26), paper)
				draw_rect(Rect2(x - 10, base - 72, 20, 5), Color("b04a36"))
				_draw_paper_lines(x - 7, base - 63, 14, 4, ink)
				draw_colored_polygon(PackedVector2Array([Vector2(x + 10, base - 46), Vector2(x + 2, base - 46), Vector2(x + 10, base - 54)]), Color("2a1f19"))
				draw_circle(Vector2(x, base - 70), 1.5, Color("8a8f8c"))
			"sensor":
				# Fire sensor mast on the rock: the head has slumped in the heat, the light is still green.
				draw_rect(Rect2(x - 2, base - 30, 4, 30), steel)
				draw_colored_polygon(PackedVector2Array([Vector2(x - 9, base - 30), Vector2(x + 10, base - 32), Vector2(x + 8, base - 40), Vector2(x - 2, base - 44), Vector2(x - 10, base - 38)]), Color("6b6f6a"))
				draw_line(Vector2(x + 6, base - 30), Vector2(x + 8, base - 22), Color("6b6f6a"), 2)
				draw_circle(Vector2(x - 3, base - 37), 2.2, Color("6fe0a0"))
				draw_circle(Vector2(x - 3, base - 37), 5, Color(0.43, 0.88, 0.63, 0.2))
			"radio":
				# Field radio left on the rock beside the speaker mast: case, dial, grille and a whip antenna.
				draw_rect(Rect2(x - 13, base - 15, 26, 15), Color("4a4f3e"))
				draw_rect(Rect2(x - 13, base - 15, 26, 3), Color("5d6350"))
				draw_circle(Vector2(x - 6, base - 7), 3.5, Color("2b2f2d"))
				for g in range(3):
					draw_line(Vector2(x + 1, base - 10 + g * 3), Vector2(x + 10, base - 10 + g * 3), Color("2b2f2d"), 1)
				draw_line(Vector2(x + 9, base - 15), Vector2(x + 16, base - 42), Color("8a8f8c"), 1)
				draw_rect(Rect2(x - 11, base - 3, 3, 3), Color("e0573e"))
			"logpanel":
				# Suppression control box: one reading green and NOMINAL, the gauge beside it near empty.
				draw_rect(Rect2(x - 14, base - 34, 28, 34), Color("5a3a32"))
				draw_rect(Rect2(x - 14, base - 34, 28, 3), Color("7a2c23"))
				draw_rect(Rect2(x - 10, base - 28, 20, 9), screen)
				draw_string(font, Vector2(x - 4, base - 20.5), "✓", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("10301e"))
				draw_circle(Vector2(x - 4, base - 10), 4, paper)
				draw_line(Vector2(x - 4, base - 10), Vector2(x - 7, base - 8), Color("b04a36"), 1)
				draw_rect(Rect2(x + 3, base - 14, 7, 6), Color("e8d97a"))
			"gaugeboard":
				# Reservoir gauge board clamped to the bridge rail: a big dial reading low and the weekly sheet.
				draw_rect(Rect2(x - 1, base - 34, 2, 34), Color("1f1713"))
				draw_rect(Rect2(x - 14, base - 40, 28, 22), Color("b8b09a"))
				draw_circle(Vector2(x - 5, base - 29), 7, paper)
				draw_arc(Vector2(x - 5, base - 29), 7, 0, TAU, 16, ink, 1)
				draw_line(Vector2(x - 5, base - 29), Vector2(x - 10, base - 26), Color("b04a36"), 1.5)
				_draw_paper_lines(x + 4, base - 36, 7, 5, ink)
			"printer":
				# Dispatch printer on the lookout desk, its last order curling out onto the floor.
				draw_rect(Rect2(x - 12, base - 10, 24, 10), Color("8a8f8c"))
				draw_rect(Rect2(x - 12, base - 10, 24, 2), Color("b8bdb9"))
				draw_rect(Rect2(x - 8, base - 18, 16, 8), paper)
				_draw_paper_lines(x - 6, base - 16, 12, 2, ink)
				draw_colored_polygon(PackedVector2Array([Vector2(x + 12, base - 6), Vector2(x + 20, base - 2), Vector2(x + 24, base), Vector2(x + 12, base)]), paper.darkened(0.15))
				draw_circle(Vector2(x - 8, base - 5), 1.2, Color("6fe0a0"))
			"forwarder":
				# Autonomous forestry forwarder, scorched hazard-yellow, crane arm still raised over its last stack.
				var body: Color = Color("6a5a2e")
				for log_y in [FLOOR - 7, FLOOR - 14]:
					draw_rect(Rect2(x - 66, log_y, 30, 7), Color("3a2a1e"))
					draw_circle(Vector2(x - 36, log_y + 3.5), 3.5, Color("5a3f2c"))
				draw_rect(Rect2(x - 32, FLOOR - 12, 64, 12), Color("1f1c1a"))
				for wheel in [-22.0, -6.0, 10.0, 24.0]:
					draw_circle(Vector2(x + wheel, FLOOR - 6), 5, Color("2b2725"))
				draw_rect(Rect2(x - 30, FLOOR - 30, 44, 18), body)
				draw_rect(Rect2(x - 30, FLOOR - 30, 44, 3), body.lightened(0.15))
				for stripe in range(3):
					draw_line(Vector2(x - 26 + stripe * 10, FLOOR - 14), Vector2(x - 20 + stripe * 10, FLOOR - 24), Color("1f1c1a"), 2)
				draw_rect(Rect2(x + 10, FLOOR - 50, 22, 38), body.darkened(0.2))
				draw_rect(Rect2(x + 13, FLOOR - 46, 16, 12), Color(0.12, 0.14, 0.14))
				draw_line(Vector2(x + 13, FLOOR - 46), Vector2(x + 29, FLOOR - 34), Color(0.5, 0.55, 0.52, 0.5), 1)
				draw_line(Vector2(x - 20, FLOOR - 30), Vector2(x - 34, FLOOR - 56), body.darkened(0.3), 4)
				draw_line(Vector2(x - 34, FLOOR - 56), Vector2(x - 50, FLOOR - 30), body.darkened(0.3), 3)
				draw_line(Vector2(x - 50, FLOOR - 30), Vector2(x - 56, FLOOR - 22), Color("2b2725"), 2)
				draw_line(Vector2(x - 50, FLOOR - 30), Vector2(x - 44, FLOOR - 22), Color("2b2725"), 2)
				draw_rect(Rect2(x - 6, FLOOR - 28, 12, 8), screen)
				draw_colored_polygon(PackedVector2Array([Vector2(x - 30, FLOOR - 12), Vector2(x - 10, FLOOR - 30), Vector2(x + 6, FLOOR - 30), Vector2(x - 14, FLOOR - 12)]), Color(0.06, 0.05, 0.04, 0.45))
			"tablet":
				# A tablet dropped face-up in the ash, glass cracked, the screen still faintly lit.
				draw_colored_polygon(PackedVector2Array([Vector2(x - 12, FLOOR - 2), Vector2(x + 10, FLOOR - 5), Vector2(x + 13, FLOOR), Vector2(x - 9, FLOOR + 3)]), Color("1a1c1d"))
				draw_colored_polygon(PackedVector2Array([Vector2(x - 9, FLOOR - 1.5), Vector2(x + 8, FLOOR - 4), Vector2(x + 10, FLOOR - 0.5), Vector2(x - 7, FLOOR + 2)]), Color(0.45, 0.6, 0.75, 0.55))
				draw_line(Vector2(x - 4, FLOOR - 3), Vector2(x + 3, FLOOR + 1), Color("e3e8ea"), 1)
				draw_line(Vector2(x, FLOOR - 2), Vector2(x + 7, FLOOR - 3), Color("e3e8ea"), 1)
			"valvebox":
				# Valve box on the rock with its handwheel back on, and the note taped to its lid.
				draw_rect(Rect2(x - 14, base - 18, 28, 18), Color("5a5650"))
				draw_rect(Rect2(x - 14, base - 18, 28, 3), Color("6e6a62"))
				draw_rect(Rect2(x - 2, base - 26, 4, 8), Color("6b5444"))
				draw_arc(Vector2(x, base - 28), 7, 0, TAU, 16, Color("8a4a32"), 2)
				draw_line(Vector2(x - 7, base - 28), Vector2(x + 7, base - 28), Color("8a4a32"), 1.5)
				draw_rect(Rect2(x - 12, base - 14, 11, 10), paper)
				for row in range(3):
					draw_line(Vector2(x - 10, base - 11 + row * 3), Vector2(x - 4 + (row % 2) * 2, base - 12 + row * 3), Color("3a4a6a"), 1)
				draw_rect(Rect2(x - 13, base - 15, 4, 2), Color(0.85, 0.8, 0.6, 0.7))
			"relay":
				# Pipeline relay cabinet by the firebreak, its screen lit and labelled for Pipeline 7.
				draw_rect(Rect2(x - 3, FLOOR - 30, 6, 30), steel)
				draw_rect(Rect2(x - 16, FLOOR - 76, 32, 48), Color("4a4f4c"))
				draw_rect(Rect2(x - 16, FLOOR - 76, 32, 3), Color("6a7371"))
				draw_rect(Rect2(x - 12, FLOOR - 70, 24, 14), Color(0.5, 0.83, 0.76, 0.6))
				draw_string(font, Vector2(x - 8, FLOOR - 59.5), "P7", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("12302a"))
				for led in range(4):
					draw_circle(Vector2(x - 9 + led * 6, FLOOR - 50), 1.5, Color("6fe0a0") if led < 3 else Color("e0573e"))
				draw_rect(Rect2(x - 12, FLOOR - 44, 24, 10), Color("b8b09a"))
				draw_string(font, Vector2(x - 10, FLOOR - 36.5), "CAMPUS", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("3a3634"))

# ---------- Animated fire, lights and drips ----------

func _flame(base: Vector2, w: float, h: float, offset: float) -> void:
	# One flickering tongue in three nested colors.
	var f: float = 0.78 + 0.22 * sin(clock * 11.0 + offset) * sin(clock * 4.3 + offset * 2.0)
	var sway: float = sin(clock * 5.0 + offset) * w * 0.3
	for layer in range(3):
		var s: float = [1.0, 0.62, 0.32][layer]
		var color: Color = [Color(0.88, 0.34, 0.2, 0.85), Color(1.0, 0.66, 0.26, 0.9), Color(1.0, 0.92, 0.66, 0.95)][layer]
		var hw: float = w * 0.5 * s
		var hh: float = h * f * s
		flames.draw_colored_polygon(PackedVector2Array([base + Vector2(-hw, 0), base + Vector2(-hw * 0.7, -hh * 0.45),
			base + Vector2(sway * s, -hh), base + Vector2(hw * 0.7, -hh * 0.5), base + Vector2(hw, 0)]), color)

func _draw_flames() -> void:
	var view: Rect2 = _view()
	for tree in place.get("burningTrees", []):
		var x: float = float(tree.x)
		if x < view.position.x or x > view.end.x: continue
		var tall: float = float(tree.height)
		var crown: Vector2 = Vector2(x, FLOOR - tall)
		var pulse: float = 0.5 + 0.5 * sin(clock * 3.0 + x)
		if doused_trees.has(x):
			_draw_doused_tree(x, tall, crown, clampf((clock - float(doused_trees[x])) / 2.0, 0.0, 1.0))
			continue
		soft_circle(flames, crown + Vector2(0, 10), 64, Color(1.0, 0.42, 0.14, 0.07 + 0.04 * pulse))
		# Smoke climbing out of the crown.
		for i in range(5):
			var age: float = fmod(clock * 0.25 + i * 0.2 + x * 0.001, 1.0)
			soft_circle(flames, crown + Vector2(sin(age * 4.0 + i) * 10.0 + age * 30.0, -10 - age * 120.0), 12.0 + age * 28.0, Color(0.1, 0.08, 0.07, 0.4 * (1.0 - age)))
		_flame(crown + Vector2(0, 6), 26, 40, x)
		for b in range(3):
			var y: float = FLOOR - tall * (0.62 + b * 0.12)
			var side: float = -1.0 if b % 2 == 0 else 1.0
			_flame(Vector2(x + side * (18 + b * 4), y - 12), 12, 20, x + b * 3.1)
		_flame(Vector2(x + 2, FLOOR - tall * 0.4), 9, 16, x * 0.7)
	for speaker in place.get("speakers", []):
		var sx: float = float(speaker.x)
		if sx < view.position.x or sx > view.end.x: continue
		var on: bool = int(clock * 2.0) % 2 == 0
		flames.draw_circle(Vector2(sx, 306), 2.5, Color("e0573e") if on else Color("5a2a22"))
		if on: flames.draw_circle(Vector2(sx, 306), 8, Color(0.88, 0.34, 0.2, 0.25))
		flames.draw_rect(Rect2(sx - 6, 312, 12, 4), Color(0.5, 0.83, 0.76, 0.5 + 0.3 * sin(clock * 6.0)))
	for prop in place.get("props", []):
		var px: float = float(prop.x)
		if px < view.position.x - 400 or px > view.end.x: continue
		if prop.kind == "suppression":
			# One working sprinkler head, dribbling a few drops where it should be spraying.
			var head: Vector2 = Vector2(px + 30, FLOOR - 52)
			for i in range(3):
				var age: float = fmod(clock * 1.2 + i * 0.33, 1.0)
				flames.draw_circle(head + Vector2(2, 6 + age * 40.0), 1.5, Color(0.6, 0.8, 0.9, 0.7 * (1.0 - age)))
		elif prop.kind == "gate" and gate_open:
			# Released on manual: the gate leaf swung back, a green lamp, the panel finally telling the truth,
			# and the way through lit up.
			soft_circle(flames, Vector2(px, 352), 46, Color(0.45, 0.9, 0.6, 0.06))
			flames.draw_colored_polygon(PackedVector2Array([Vector2(px - 22, 294), Vector2(px - 6, 304), Vector2(px - 6, FLOOR - 4), Vector2(px - 22, FLOOR)]), Color(0.32, 0.34, 0.33, 0.9))
			flames.draw_line(Vector2(px - 22, 294), Vector2(px - 22, FLOOR), Color("c2a15e"), 2)
			flames.draw_rect(Rect2(px + 32, 320, 18, 12), Color(0.43, 0.88, 0.63, 0.75))
			flames.draw_circle(Vector2(px + 41, 312), 3, Color("6fe0a0"))
			flames.draw_circle(Vector2(px + 41, 312), 8, Color(0.43, 0.88, 0.63, 0.25))
			flames.draw_string(ThemeDB.fallback_font, Vector2(px - 2, 314), "MANUAL · OPEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.75, 0.98, 0.85, 0.95))
		elif prop.kind == "gate":
			# Gatepost panel still looping its all-clear message.
			var lit: float = 0.6 + 0.4 * sin(clock * 4.0)
			flames.draw_rect(Rect2(px + 32, 320, 18, 12), Color(0.5, 0.83, 0.76, 0.5 * lit))
			if int(clock * 1.5) % 2 == 0:
				flames.draw_string(ThemeDB.fallback_font, Vector2(px + 8, 314), "ROUTE CLEAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.75, 0.95, 0.88, 0.85))

func _draw_doused_tree(x: float, tall: float, crown: Vector2, k: float) -> void:
	# Water reaching a burning tree: the flames shrink away over two seconds, leaving glowing cracks and pale
	# steam pouring off the crown instead of dark smoke.
	var left: float = 1.0 - k
	soft_circle(flames, crown + Vector2(0, 10), 64, Color(1.0, 0.42, 0.14, 0.07 * left))
	# Below about a tenth of their size the shrinking flames would be slivers too thin to draw.
	if left > 0.1:
		_flame(crown + Vector2(0, 6), 26 * left, 40 * left, x)
		for b in range(3):
			var y: float = FLOOR - tall * (0.62 + b * 0.12)
			var side: float = -1.0 if b % 2 == 0 else 1.0
			_flame(Vector2(x + side * (18 + b * 4), y - 12), 12 * left, 20 * left, x + b * 3.1)
	for i in range(6):
		var age: float = fmod(clock * 0.35 + i / 6.0 + x * 0.001, 1.0)
		soft_circle(flames, crown + Vector2(sin(age * 4.0 + i) * 12.0 + age * 20.0, -age * 110.0), 10.0 + age * 26.0, Color(0.82, 0.85, 0.87, (0.16 + 0.2 * k) * (1.0 - age)))
	if int(clock * 3.0 + x) % 4 == 0:
		flames.draw_circle(crown + Vector2(3, 8), 1.5, Color(1.0, 0.5, 0.2, 0.8))

# ---------- Embers and smoke over the actors ----------

func _draw_haze() -> void:
	var view: Rect2 = _view()
	# A faint warm cast over everything.
	haze.draw_rect(view, Color(0.4, 0.14, 0.05, 0.05))
	# Slow smoke banks, kept high so the play area stays readable.
	for i in range(9):
		var drift: float = fmod(i * 197.0 + clock * (10.0 + i * 2.0), view.size.x + 300.0) - 150.0
		var y: float = 30.0 + fmod(i * 71.0, 170.0) + sin(clock * 0.3 + i) * 8.0
		soft_circle(haze, Vector2(view.position.x + drift, y), 80.0 + (i % 3) * 30.0, Color(0.09, 0.07, 0.06, 0.16))
	# Embers rising and drifting on the heat.
	for i in range(48):
		var x: float = view.position.x + fmod(i * 137.3 + clock * (14.0 + (i % 5) * 4.0), view.size.x)
		var rise: float = fmod(i * 53.7 + clock * (26.0 + (i % 7) * 7.0), 360.0)
		var at: Vector2 = Vector2(x + sin(clock * 2.0 + i) * 6.0, FLOOR + 10 - rise)
		var glow: float = 0.45 + 0.4 * sin(clock * 9.0 + i * 1.7)
		haze.draw_circle(at, 1.0 + (i % 3) * 0.5, Color(1.0, 0.55 + (i % 4) * 0.08, 0.2, glow * (1.0 - rise / 360.0)))
