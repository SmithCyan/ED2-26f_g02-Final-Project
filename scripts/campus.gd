extends Node2D
## Level 4 backdrop, drawn in code from assets/level4.json (`places.<id>`, picked by its `style`):
##   ridge     - the night ridge outside the Highland Campus: stars, the dimming city below, the lit campus,
##               the perimeter fence, Pipeline 7 and the fibre line, searchlight towers and the intake mouth.
##   intake    - the cooling-water intake tunnel: concrete arches, a channel of the city's water, pipes.
##   boardroom - twelve empty chairs, twelve glowing tablets, the valley through the glass.
##   quiet     - Dad's soft, warm "wellness suite" and its comfort feed.
##   core      - the core chamber: a column of blue light inside a waterfall, the pool, the master valve,
##               the clock and the old engineering console.
## Two layers: the static scene (drawn once) and `live` (water, screens and lights, redrawn each frame).
## Clue markers sit on props drawn here (`art` in level4.json). Searchlights, beams, cameras, cover and
## patrol cones belong to scripts/stealth.gd; the Custodian draws itself (scripts/custodian.gd).
const FLOOR: float = 400.0
var place: Dictionary = {}
var width: float = 1100.0
var style: String = "ridge"
var clock: float = 0.0
var live: Node2D
## Core chamber state, set by game.gd.
var clock_text: String = "11:41"
var wheel_fitted: bool = false
var wheel_turn: float = 0.0
var screens_on: bool = true
var powered_down: bool = false
## 0-1: how far Dad has loaded the Signal Key (drawn on the console screen).
var key_progress: float = 0.0

func _ready() -> void:
	width = float(place.get("width", width))
	style = str(place.get("style", "ridge"))
	live = Node2D.new()
	live.draw.connect(_draw_live)
	add_child(live)

func _process(delta: float) -> void:
	clock += delta
	live.queue_redraw()

func _view() -> Rect2:
	var camera: Camera2D = get_viewport().get_camera_2d()
	var center: Vector2 = camera.get_screen_center_position() if camera != null else Vector2(480, 260)
	return Rect2(center.x - 560, center.y - 340, 1120, 680)

static func soft_circle(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	for i in range(4):
		canvas.draw_circle(center, radius * (1.0 - i * 0.2), Color(color, color.a * 0.4))

# ---------- Static scene ----------

func _draw() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 41
	match style:
		"ridge": _draw_ridge(rng)
		"intake": _draw_intake(rng)
		"boardroom": _draw_boardroom(rng)
		"quiet": _draw_quiet(rng)
		"core": _draw_core(rng)
	for platform in place.get("platforms", []):
		_draw_platform(platform)
	_draw_signs()
	_draw_clue_props()

func _draw_ridge(rng: RandomNumberGenerator) -> void:
	# Night sky, deep blue toward the horizon.
	var bands: Array = [Color("0b0e16"), Color("0e1320"), Color("121a2a"), Color("172234"), Color("1d2b3e"), Color("243446")]
	var top: float = -220.0
	var step: float = (FLOOR - top) / bands.size()
	for i in range(bands.size()):
		draw_rect(Rect2(-40, top + step * i, width + 80, step + 1), bands[i])
	for i in range(int(width / 9)):
		var star: Vector2 = Vector2(rng.randf_range(0, width), rng.randf_range(-210, 170))
		draw_circle(star, rng.randf_range(0.5, 1.4), Color(0.85, 0.9, 1.0, rng.randf_range(0.2, 0.8)))
	draw_circle(Vector2(width * 0.18, -120), 16, Color("d9d4c2"))
	draw_circle(Vector2(width * 0.18 + 6, -124), 14, Color("121a2a"))
	# The valley far below: Dry City as a thin band of lights, most of them out.
	draw_colored_polygon(PackedVector2Array([Vector2(-40, 300), Vector2(width * 0.6, 292), Vector2(width * 0.75, 310), Vector2(width * 0.75, FLOOR), Vector2(-40, FLOOR)]), Color("0d1119"))
	for i in range(int(width * 0.6 / 7)):
		var x: float = rng.randf_range(0, width * 0.62)
		var y: float = rng.randf_range(300, 322)
		var lit: bool = rng.randf() < 0.3
		draw_rect(Rect2(x, y, 2, 2), Color(1.0, 0.82, 0.5, 0.7) if lit else Color(0.4, 0.42, 0.45, 0.35))
	# Far ridge line.
	var ridge: PackedVector2Array = PackedVector2Array([Vector2(-40, FLOOR)])
	var x2: float = -40.0
	while x2 < width + 80:
		ridge.append(Vector2(x2, 318 + rng.randf_range(-16, 10)))
		x2 += rng.randf_range(70, 130)
	ridge.append(Vector2(width + 80, 320)); ridge.append(Vector2(width + 80, FLOOR))
	draw_colored_polygon(ridge, Color("141b22"))
	# The Highland Campus rising on the right, every window lit.
	var campus_x: float = width - 1500.0
	for t in range(7):
		var tx: float = campus_x + t * 210.0 + rng.randf_range(-20, 20)
		var tw: float = rng.randf_range(90, 150)
		var th: float = rng.randf_range(170, 330)
		var ty: float = 330.0 - th
		draw_rect(Rect2(tx, ty, tw, th), Color("1a2a36"))
		draw_rect(Rect2(tx, ty, tw, 3), Color("3f6a78"))
		for wy in range(int(ty) + 10, 320, 12):
			for wx in range(int(tx) + 6, int(tx + tw) - 6, 10):
				if rng.randf() < 0.85:
					draw_rect(Rect2(wx, wy, 6, 6), Color(0.55, 0.9, 0.95, rng.randf_range(0.35, 0.75)))
		draw_line(Vector2(tx + tw * 0.5, ty), Vector2(tx + tw * 0.5, ty - 24), Color("3a4a52"), 2)
	# A glow over the campus, like a city that never sleeps.
	soft_circle(self, Vector2(width - 700, 220), 420, Color(0.3, 0.75, 0.8, 0.05))
	# Perimeter fence along the back of the road.
	draw_line(Vector2(0, 336), Vector2(width, 336), Color("39424a"), 1.5)
	draw_line(Vector2(0, 360), Vector2(width, 360), Color("39424a"), 1.0)
	var post: float = 20.0
	while post < width:
		draw_line(Vector2(post, 330), Vector2(post, 392), Color("2c343b"), 3)
		post += 90.0
	var mesh: float = 0.0
	while mesh < width:
		draw_line(Vector2(mesh, 336), Vector2(mesh + 24, 392), Color(0.35, 0.4, 0.45, 0.18), 1)
		draw_line(Vector2(mesh + 24, 336), Vector2(mesh, 392), Color(0.35, 0.4, 0.45, 0.18), 1)
		mesh += 24.0
	# Razor wire coils on top.
	var coil: float = 0.0
	while coil < width:
		draw_arc(Vector2(coil, 328), 7, 0, TAU, 10, Color("4a535b"), 1)
		coil += 12.0
	# Pipeline 7 and the fibre conduit beside it, running all the way up to the intake.
	draw_rect(Rect2(0, 366, width - 140, 20), Color("3a4146"))
	draw_rect(Rect2(0, 366, width - 140, 4), Color("59636a"))
	var flange: float = 80.0
	while flange < width - 160:
		draw_rect(Rect2(flange, 362, 8, 28), Color("4b5459"))
		flange += 180.0
	draw_line(Vector2(0, 392), Vector2(width - 140, 392), Color("2a5a60"), 3)
	for stencil in range(300, int(width) - 400, 900):
		draw_string(ThemeDB.fallback_font, Vector2(stencil, 381), "PIPELINE 7", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("8a9297"))
	# Speaker poles.
	for speaker in place.get("speakers", []):
		_draw_speaker_pole(float(speaker.x))
	# Searchlight towers (the beam itself is drawn by stealth.gd).
	for light in place.get("searchlights", []):
		var lx: float = float(light.x)
		draw_line(Vector2(lx - 16, FLOOR), Vector2(lx - 4, 140), Color("2e353b"), 4)
		draw_line(Vector2(lx + 16, FLOOR), Vector2(lx + 4, 140), Color("2e353b"), 4)
		for y in range(170, 390, 44):
			draw_line(Vector2(lx - 14, y), Vector2(lx + 14, y + 22), Color("262c31"), 2)
			draw_line(Vector2(lx + 14, y), Vector2(lx - 14, y + 22), Color("262c31"), 2)
		draw_rect(Rect2(lx - 18, 132, 36, 8), Color("3a4248"))
	# Ground: a gravel service road.
	draw_rect(Rect2(-40, FLOOR, width + 80, 120), Color("1c2024"))
	draw_rect(Rect2(-40, FLOOR, width + 80, 3), Color("3b4248"))
	for i in range(int(width / 6)):
		draw_circle(Vector2(rng.randf_range(0, width), FLOOR + rng.randf_range(6, 60)), rng.randf_range(0.8, 2.0), Color(0.4, 0.42, 0.44, 0.35))
	for dash in range(0, int(width), 120):
		draw_rect(Rect2(dash, FLOOR + 22, 50, 3), Color(0.55, 0.52, 0.38, 0.35))
	# The intake: a concrete headwall with a barred tunnel mouth, where the pipeline goes underground.
	var ix: float = width - 140.0
	draw_rect(Rect2(ix - 20, 250, 200, 150), Color("4a4d4b"))
	draw_rect(Rect2(ix - 20, 250, 200, 6), Color("6a6d6a"))
	draw_colored_polygon(_arch(Vector2(ix + 60, FLOOR), 52, 110), Color("0a0d10"))
	draw_string(ThemeDB.fallback_font, Vector2(ix - 6, 270), "INTAKE 7", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("c9c4b0"))

func _arch(base: Vector2, half: float, height: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array([base + Vector2(-half, 0)])
	for i in range(13):
		var a: float = PI + PI * i / 12.0
		points.append(base + Vector2(cos(a) * half, -height + half + sin(a) * half))
	points.append(base + Vector2(half, 0))
	return points

func _draw_speaker_pole(x: float) -> void:
	draw_rect(Rect2(x - 2, 250, 4, FLOOR - 250), Color("30373c"))
	draw_colored_polygon(PackedVector2Array([Vector2(x + 2, 252), Vector2(x + 18, 244), Vector2(x + 18, 264), Vector2(x + 2, 258)]), Color("596267"))
	draw_colored_polygon(PackedVector2Array([Vector2(x - 2, 252), Vector2(x - 18, 244), Vector2(x - 18, 264), Vector2(x - 2, 258)]), Color("596267"))
	draw_circle(Vector2(x, 248), 3, Color("7fd4c1"))

func _draw_intake(rng: RandomNumberGenerator) -> void:
	var ceiling: float = float(place.get("ceiling", 220))
	draw_rect(Rect2(-40, -220, width + 80, FLOOR + 220), Color("2b2f30"))
	# Ribbed concrete arches every 160 px.
	var x: float = 0.0
	while x < width + 80:
		draw_rect(Rect2(x - 10, ceiling, 20, FLOOR - ceiling), Color("363b3c"))
		draw_rect(Rect2(x - 10, ceiling, 3, FLOOR - ceiling), Color("44494a"))
		x += 160.0
	for i in range(40):
		var stain: Vector2 = Vector2(rng.randf_range(0, width), rng.randf_range(ceiling + 20, FLOOR - 30))
		draw_line(stain, stain + Vector2(0, rng.randf_range(10, 40)), Color(0.1, 0.14, 0.14, 0.4), rng.randf_range(2, 5))
	# Ceiling slab and the pipes along it.
	draw_rect(Rect2(-40, -220, width + 80, ceiling + 220), Color("1d2122"))
	draw_rect(Rect2(-40, ceiling - 4, width + 80, 4), Color("4b5051"))
	draw_rect(Rect2(-40, ceiling + 10, width + 80, 14), Color("3f5a60"))
	draw_rect(Rect2(-40, ceiling + 10, width + 80, 3), Color("5d7d84"))
	draw_rect(Rect2(-40, ceiling + 30, width + 80, 7), Color("2a5a60"))
	for clamp in range(40, int(width), 120):
		draw_rect(Rect2(clamp, ceiling + 6, 6, 34), Color("50575a"))
	# Wall conduit, valve wheels and stencils.
	draw_line(Vector2(-40, 300), Vector2(width + 40, 300), Color("454b4d"), 4)
	for stencil in range(200, int(width), 520):
		draw_string(ThemeDB.fallback_font, Vector2(stencil, 290), "CORE COOLING  →", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8f9a94"))
	# Walkway (the floor) with a hand rail along the channel edge.
	draw_rect(Rect2(-40, FLOOR, width + 80, 10), Color("4b5052"))
	for rail in range(0, int(width), 60):
		draw_line(Vector2(rail, FLOOR), Vector2(rail, FLOOR - 28), Color("5d6568"), 2)
	draw_line(Vector2(0, FLOOR - 28), Vector2(width, FLOOR - 28), Color("6d777a"), 2)
	# The channel below the walkway (its water moves in the live layer).
	draw_rect(Rect2(-40, FLOOR + 10, width + 80, 110), Color("13262b"))
	# The tunnel mouth at the start, open to the night.
	draw_rect(Rect2(-40, ceiling, 70, FLOOR - ceiling), Color("0b0e16"))
	for star in range(6):
		draw_circle(Vector2(rng.randf_range(-30, 25), rng.randf_range(ceiling + 10, 300)), 1, Color(0.85, 0.9, 1.0, 0.6))
	# The service lift at the end.
	var lx: float = width - 60.0
	draw_rect(Rect2(lx - 34, 300, 68, 100), Color("5b6264"))
	draw_rect(Rect2(lx - 30, 304, 30, 96), Color("737b7d"))
	draw_rect(Rect2(lx + 1, 304, 29, 96), Color("737b7d"))
	draw_colored_polygon(PackedVector2Array([Vector2(lx, 284), Vector2(lx - 7, 293), Vector2(lx + 7, 293)]), Color("e3c45a"))

func _draw_glass_wall(top: float, rng: RandomNumberGenerator) -> void:
	# Night valley through tall windows: the city lights below, going out.
	draw_rect(Rect2(-40, top, width + 80, 300 - top), Color("0f1622"))
	for i in range(int(width / 5)):
		var x: float = rng.randf_range(0, width)
		var y: float = rng.randf_range(250, 296)
		draw_rect(Rect2(x, y, 2, 2), Color(1.0, 0.82, 0.5, 0.65) if rng.randf() < 0.25 else Color(0.35, 0.38, 0.42, 0.4))
	for star in range(int(width / 14)):
		draw_circle(Vector2(rng.randf_range(0, width), rng.randf_range(top + 6, 230)), rng.randf_range(0.5, 1.2), Color(0.85, 0.9, 1.0, 0.5))
	var mullion: float = 0.0
	while mullion <= width:
		draw_rect(Rect2(mullion - 3, top, 6, 300 - top), Color("2a2521"))
		mullion += 120.0

func _draw_boardroom(rng: RandomNumberGenerator) -> void:
	var ceiling: float = float(place.get("ceiling", 200))
	draw_rect(Rect2(-40, -220, width + 80, ceiling + 220), Color("191614"))
	_draw_glass_wall(ceiling, rng)
	# Wood panelling below the windows.
	draw_rect(Rect2(-40, 300, width + 80, 100), Color("3d2c22"))
	for panel in range(0, int(width), 80):
		draw_rect(Rect2(panel + 4, 306, 72, 88), Color("47342a"))
	draw_rect(Rect2(-40, 298, width + 80, 4), Color("5e4636"))
	for lamp in range(90, int(width), 180):
		draw_rect(Rect2(lamp - 14, ceiling - 4, 28, 4), Color("e8dcc0"))
		draw_colored_polygon(PackedVector2Array([Vector2(lamp - 14, ceiling), Vector2(lamp + 14, ceiling), Vector2(lamp + 50, FLOOR), Vector2(lamp - 50, FLOOR)]), Color(1.0, 0.92, 0.75, 0.035))
	# The long table with twelve chairs behind it, each one empty and grey with dust.
	var t0: float = 200.0
	var t1: float = 900.0
	for i in range(12):
		var cx: float = lerpf(t0 + 20, t1 - 20, i / 11.0)
		draw_rect(Rect2(cx - 13, 318, 26, 42), Color("2a2724"))
		draw_rect(Rect2(cx - 13, 318, 26, 6), Color("4a4540"))
		draw_rect(Rect2(cx - 11, 322, 22, 30), Color(0.55, 0.52, 0.48, 0.18))
	draw_rect(Rect2(t0, 360, t1 - t0, 8), Color("5a3f2c"))
	draw_rect(Rect2(t0, 360, t1 - t0, 2), Color("7a5a40"))
	draw_rect(Rect2(t0 + 20, 368, 10, 32), Color("3a2a1e"))
	draw_rect(Rect2(t1 - 30, 368, 10, 32), Color("3a2a1e"))
	draw_rect(Rect2(t0 + 10, 368, t1 - t0 - 20, 14), Color(0, 0, 0, 0.3))
	# Carpet.
	draw_rect(Rect2(-40, FLOOR, width + 80, 120), Color("2a2230"))
	draw_rect(Rect2(-40, FLOOR, width + 80, 3), Color("3d3346"))
	# Lift doors and the door to the quiet room.
	draw_rect(Rect2(26, 300, 68, 100), Color("5b6264"))
	draw_rect(Rect2(30, 304, 30, 96), Color("737b7d")); draw_rect(Rect2(61, 304, 29, 96), Color("737b7d"))
	draw_rect(Rect2(width - 90, 296, 66, 104), Color("2a1e16"))
	draw_rect(Rect2(width - 86, 300, 58, 100), Color("5e4636"))
	draw_circle(Vector2(width - 36, 352), 3, Color("c8a050"))
	draw_string(ThemeDB.fallback_font, Vector2(width - 92, 290), "WELLNESS SUITE", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("c9c0a6"))

func _draw_quiet(rng: RandomNumberGenerator) -> void:
	var ceiling: float = float(place.get("ceiling", 200))
	draw_rect(Rect2(-40, -220, width + 80, FLOOR + 220), Color("4a3a2e"))
	draw_rect(Rect2(-40, -220, width + 80, ceiling + 220), Color("2a211b"))
	# Warm lamp glow and soft wall stripes.
	for stripe in range(0, int(width), 48):
		draw_rect(Rect2(stripe, ceiling, 24, FLOOR - ceiling), Color(1.0, 0.85, 0.6, 0.03))
	soft_circle(self, Vector2(700, 300), 220, Color(1.0, 0.78, 0.45, 0.12))
	# Floor lamp.
	draw_line(Vector2(700, FLOOR), Vector2(700, 280), Color("2a2420"), 3)
	draw_colored_polygon(PackedVector2Array([Vector2(684, 280), Vector2(716, 280), Vector2(708, 258), Vector2(692, 258)]), Color("e8c890"))
	# Rug, armchair and a side table with an untouched glass of water.
	draw_rect(Rect2(-40, FLOOR, width + 80, 120), Color("3a2c22"))
	draw_set_transform(Vector2(560, FLOOR + 6), 0, Vector2(1, 0.18))
	draw_circle(Vector2.ZERO, 150, Color("6b3a3a"))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(548, 330, 64, 70), Color("8a6a4a"))
	draw_rect(Rect2(540, 352, 16, 48), Color("9a7a58"))
	draw_rect(Rect2(604, 352, 16, 48), Color("9a7a58"))
	draw_rect(Rect2(548, 330, 64, 6), Color("a8885e"))
	draw_rect(Rect2(640, 368, 30, 4), Color("5a4030"))
	draw_line(Vector2(655, 372), Vector2(655, FLOOR), Color("5a4030"), 3)
	draw_rect(Rect2(650, 354, 8, 14), Color(0.7, 0.85, 0.95, 0.5))
	# A plastic plant.
	draw_rect(Rect2(782, 372, 22, 28), Color("5a4a3a"))
	for leaf in range(7):
		var a: float = -2.6 + leaf * 0.35
		draw_line(Vector2(793, 372), Vector2(793, 372) + Vector2(cos(a), sin(a)) * 26, Color("4a7a4a"), 3)
	# Exit and the heavy core door.
	draw_rect(Rect2(28, 296, 66, 104), Color("2a1e16")); draw_rect(Rect2(32, 300, 58, 100), Color("5e4636"))
	draw_rect(Rect2(width - 94, 286, 76, 114), Color("2e3336"))
	draw_rect(Rect2(width - 88, 292, 64, 108), Color("4b5458"))
	for bolt in range(4):
		draw_circle(Vector2(width - 80 + bolt * 16, 300), 2, Color("7a858a"))
	draw_string(ThemeDB.fallback_font, Vector2(width - 84, 282), "CORE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("c9c0a6"))

func _draw_core(rng: RandomNumberGenerator) -> void:
	draw_rect(Rect2(-40, -220, width + 80, FLOOR + 220), Color("0c1418"))
	# Steel wall ribs.
	for rib in range(0, int(width) + 40, 110):
		draw_rect(Rect2(rib - 8, -220, 16, FLOOR + 220), Color("152126"))
		draw_rect(Rect2(rib - 8, -220, 3, FLOOR + 220), Color("1e2e34"))
	# Pipes from the wall into the pool.
	for pipe in [Vector2(660, 120), Vector2(1060, 90)]:
		draw_line(Vector2(pipe.x, -220), Vector2(pipe.x, pipe.y), Color("2a3a40"), 14)
	# Floor walkway (left) and the pool (right).
	draw_rect(Rect2(-40, FLOOR, 760, 120), Color("1f2a2e"))
	draw_rect(Rect2(-40, FLOOR, 760, 4), Color("4a5a60"))
	for grate in range(-40, 720, 14):
		draw_line(Vector2(grate, FLOOR + 6), Vector2(grate, FLOOR + 30), Color("16201f"), 2)
	draw_rect(Rect2(720, FLOOR - 6, width - 680, 126), Color("0e3a48"))
	draw_rect(Rect2(712, FLOOR - 10, 10, 130), Color("4a5a60"))
	# The engineering console by the door, older than everything else in the room.
	draw_rect(Rect2(110, 336, 90, 64), Color("3a3a34"))
	draw_rect(Rect2(110, 336, 90, 5), Color("5a5a50"))
	draw_rect(Rect2(122, 300, 60, 40), Color("2a2a26"))
	draw_rect(Rect2(116, 346, 78, 10), Color("24241f"))
	draw_string(ThemeDB.fallback_font, Vector2(116, 392), "ENGINEERING", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("a9a48e"))
	# The master valve on the far wall: housing, spindle, label.
	var vx: float = 1030.0
	draw_rect(Rect2(vx - 40, 300, 80, 100), Color("3a4448"))
	draw_rect(Rect2(vx - 40, 300, 80, 5), Color("5a666a"))
	draw_rect(Rect2(vx - 70, 380, 140, 20), Color("4a5458"))
	draw_string(ThemeDB.fallback_font, Vector2(vx - 52, 296), "PIPELINE 7 · MASTER", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("c9c4b0"))
	# Raised gantry under the valve so it's reachable once the pool is clear.
	draw_rect(Rect2(960, FLOOR - 8, 140, 8), Color("4a5a60"))

func _draw_platform(platform: Dictionary) -> void:
	var x: float = float(platform.x)
	var y: float = float(platform.y)
	var w: float = float(platform.width)
	match str(platform.kind):
		"crate":
			draw_rect(Rect2(x, y, w, FLOOR - y), Color("4a4f52"))
			draw_rect(Rect2(x, y, w, FLOOR - y), Color("23282b"), false, 1.5)
			draw_line(Vector2(x, y), Vector2(x + w, FLOOR), Color("383d40"), 2)
			draw_line(Vector2(x + w, y), Vector2(x, FLOOR), Color("383d40"), 2)
			draw_rect(Rect2(x + 6, y + 8, w - 12, 10), Color("2a5a60"))
			draw_string(ThemeDB.fallback_font, Vector2(x + 8, y + 16), "COOLANT", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("c9d8d4"))
		"catwalk":
			draw_rect(Rect2(x, y, w, 6), Color("4b5459"))
			draw_rect(Rect2(x, y, w, 2), Color("7a868c"))
			for post in range(int(x) + 8, int(x + w), 30):
				draw_line(Vector2(post, y), Vector2(post, y - 20), Color("5d676c"), 2)
				draw_line(Vector2(post, y + 6), Vector2(post + 10, FLOOR), Color(0.18, 0.21, 0.23, 0.9), 2)
			draw_line(Vector2(x, y - 20), Vector2(x + w, y - 20), Color("6d787d"), 2)
		_:
			draw_rect(Rect2(x, y, w, 8), Color("4b5459"))

func _draw_signs() -> void:
	var font: Font = ThemeDB.fallback_font
	for sign in place.get("signs", []):
		if not sign.has("label"): continue
		var x: float = float(sign.x)
		var lines: PackedStringArray = str(sign.label).split("\n")
		var w: float = 0.0
		for line in lines:
			w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
		w += 12.0
		var h: float = 6.0 + lines.size() * 10.0
		var top: float = FLOOR - 60.0 - h
		var ink: Color = Color("6fe0a0") if str(sign.get("tone", "ok")) == "ok" else Color("e0573e")
		draw_rect(Rect2(x - 1.5, top + h, 3, FLOOR - top - h), Color("3a3634"))
		draw_rect(Rect2(x - w * 0.5 - 2, top - 2, w + 4, h + 4), Color("2b2725"))
		draw_rect(Rect2(x - w * 0.5, top, w, h), Color("141817"))
		for i in range(lines.size()):
			draw_string(font, Vector2(x - w * 0.5 + 6, top + 11 + i * 10.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ink)

func _draw_clue_props() -> void:
	var font: Font = ThemeDB.fallback_font
	var paper: Color = Color("d8d0b9")
	var ink: Color = Color("6a6455")
	for thing in place.get("things", []):
		if str(thing.kind) == "workbench":
			_draw_workbench(float(thing.x))
			continue
		if not thing.has("art"): continue
		var x: float = float(thing.x)
		match str(thing.art):
			"map":
				# Ben's map, weighed down with a stone on a boulder by the road.
				draw_colored_polygon(PackedVector2Array([Vector2(x - 26, FLOOR), Vector2(x - 20, 382), Vector2(x - 4, 374), Vector2(x + 18, 378), Vector2(x + 28, FLOOR)]), Color("3a3d40"))
				draw_colored_polygon(PackedVector2Array([Vector2(x - 14, 378), Vector2(x + 10, 374), Vector2(x + 14, 384), Vector2(x - 10, 388)]), paper)
				draw_line(Vector2(x - 8, 380), Vector2(x + 6, 378), Color("3a6ea5"), 1)
				draw_arc(Vector2(x + 7, 381), 3, 0, TAU, 10, Color("b8322a"), 1)
				draw_circle(Vector2(x - 2, 376), 3.5, Color("5a5d60"))
			"reader":
				# A locked pedestrian gate in the fence, and the badge reader beside it.
				draw_rect(Rect2(x - 34, 330, 4, 70), Color("39424a")); draw_rect(Rect2(x + 10, 330, 4, 70), Color("39424a"))
				for bar in range(int(x) - 28, int(x) + 10, 6):
					draw_line(Vector2(bar, 334), Vector2(bar, 398), Color("4a545c"), 1.5)
				draw_rect(Rect2(x + 20, 350, 4, 50), Color("30373c"))
				draw_rect(Rect2(x + 14, 334, 16, 22), Color("23292d"))
				draw_rect(Rect2(x + 16, 337, 12, 8), Color(0.3, 0.75, 0.5, 0.8))
				draw_string(font, Vector2(x + 17, 344), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("10301e"))
			"pallets":
				for row in range(3):
					for col in range(3):
						var bx: float = x - 54 + col * 24
						var by: float = FLOOR - 16 - row * 18
						draw_rect(Rect2(bx, by, 22, 16), Color(0.62, 0.78, 0.86, 0.55))
						draw_rect(Rect2(bx, by, 22, 16), Color(0.85, 0.92, 0.95, 0.4), false, 1)
						draw_line(Vector2(bx + 4, by + 3), Vector2(bx + 4, by + 13), Color(0.9, 0.95, 1.0, 0.5), 1)
				draw_rect(Rect2(x - 56, FLOOR - 4, 74, 4), Color("6b5236"))
				draw_rect(Rect2(x - 46, FLOOR - 34, 30, 9), paper)
				draw_string(font, Vector2(x - 45, FLOOR - 27), "PRIORITY 1", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color("8a2e24"))
			"meter":
				draw_circle(Vector2(x, 330), 24, Color("2a2f30"))
				draw_circle(Vector2(x, 330), 20, Color("d8d0b9"))
				for tick in range(9):
					var a: float = PI * 0.8 + tick * PI * 1.4 / 8.0
					draw_line(Vector2(x, 330) + Vector2(cos(a), sin(a)) * 16, Vector2(x, 330) + Vector2(cos(a), sin(a)) * 19, ink, 1)
				draw_line(Vector2(x, 330), Vector2(x, 330) + Vector2(cos(PI * 2.1), sin(PI * 2.1)) * 15, Color("b8322a"), 2)
				draw_circle(Vector2(x + 34, 352), 9, Color("2a2f30"))
				draw_circle(Vector2(x + 34, 352), 7, Color("c9c0a6"))
				draw_line(Vector2(x + 34, 352), Vector2(x + 29, 356), Color("1f2224"), 1.5)
				draw_rect(Rect2(x + 28, 362, 12, 4), Color("e3c45a"))
			"workorder":
				draw_rect(Rect2(x - 9, 344, 18, 24), Color("6b4f36"))
				draw_rect(Rect2(x - 7, 348, 14, 18), paper)
				for row in range(5):
					draw_line(Vector2(x - 5, 351 + row * 3), Vector2(x + 5 - (row % 2) * 3, 351 + row * 3), ink, 1)
				draw_rect(Rect2(x - 3, 342, 6, 3), Color("8a8f8c"))
			"tablets":
				draw_rect(Rect2(x - 12, 352, 24, 8), Color("1a1a1c"))
				draw_rect(Rect2(x - 10, 353, 20, 6), Color(0.45, 0.85, 0.75, 0.85))
			"cup":
				draw_rect(Rect2(x - 5, 350, 10, 10), Color("e6e0d2"))
				draw_arc(Vector2(x + 6, 355), 3, -PI * 0.5, PI * 0.5, 6, Color("e6e0d2"), 1.5)
				draw_rect(Rect2(x - 4, 351, 8, 2), Color("6b4a2a"))
			"log":
				draw_rect(Rect2(x - 40, 256, 80, 52), Color("141817"))
				draw_rect(Rect2(x - 40, 256, 80, 52), Color("4a4f4c"), false, 2)
				draw_string(font, Vector2(x - 34, 270), "DECISIONS 18,412", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("6fe0a0"))
				draw_string(font, Vector2(x - 34, 282), "HUMAN VOTES   0", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("e0573e"))
				draw_string(font, Vector2(x - 34, 296), "PHASE 3: APPROVED", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("6fe0a0"))
			"feed":
				draw_rect(Rect2(x - 70, 250, 140, 84), Color("1a1a1c"))
				draw_rect(Rect2(x - 70, 250, 140, 84), Color("3a3634"), false, 3)

func _draw_workbench(x: float) -> void:
	# A maintenance bench in the tunnel: tool board, steel top, a vise, salvaged parts and the AI Parts gear.
	var steel: Color = Color("8a949a")
	var board: Color = Color("3c4448")
	draw_rect(Rect2(x - 70, FLOOR - 118, 140, 58), board)
	draw_rect(Rect2(x - 70, FLOOR - 118, 140, 58), board.darkened(0.35), false, 2)
	for px in range(int(x) - 64, int(x) + 66, 10):
		for py in range(int(FLOOR) - 112, int(FLOOR) - 62, 10):
			draw_circle(Vector2(px, py), 0.8, board.darkened(0.4))
	draw_line(Vector2(x - 52, FLOOR - 106), Vector2(x - 52, FLOOR - 78), steel, 3)
	draw_rect(Rect2(x - 58, FLOOR - 110, 12, 6), steel.darkened(0.2))
	draw_line(Vector2(x - 30, FLOOR - 108), Vector2(x - 22, FLOOR - 80), steel.lightened(0.2), 2)
	draw_arc(Vector2(x + 34, FLOOR - 90), 9, 0, TAU, 16, steel, 2)
	var gear: Vector2 = Vector2(x + 2, FLOOR - 100)
	var parts_blue: Color = Color("9fc8e8")
	draw_circle(gear, 14, Color(parts_blue, 0.12 + 0.05 * sin(clock * 3.0)))
	for tooth in range(8):
		var dir: Vector2 = Vector2.from_angle(tooth * TAU / 8.0)
		draw_line(gear + dir * 6.0, gear + dir * 10.0, parts_blue, 3)
	draw_circle(gear, 7, parts_blue)
	draw_circle(gear, 3, board)
	draw_rect(Rect2(x - 64, FLOOR - 48, 128, 7), steel.darkened(0.1))
	draw_rect(Rect2(x - 60, FLOOR - 41, 5, 41), steel.darkened(0.45))
	draw_rect(Rect2(x + 55, FLOOR - 41, 5, 41), steel.darkened(0.45))
	draw_rect(Rect2(x - 60, FLOOR - 14, 120, 4), steel.darkened(0.5))
	draw_rect(Rect2(x - 58, FLOOR - 58, 16, 10), steel)
	draw_rect(Rect2(x + 18, FLOOR - 56, 20, 8), Color("5a6a72"))
	draw_circle(Vector2(x + 46, FLOOR - 52), 4, Color("c98a3a"))

# ---------- Animated layer ----------

func _draw_live() -> void:
	var view: Rect2 = _view()
	match style:
		"ridge":
			# Blinking aircraft lights on the campus towers.
			for i in range(7):
				var bx: float = width - 1500.0 + i * 210.0 + 60.0
				if bx < view.position.x - 100 or bx > view.end.x + 100: continue
				if int(clock * 1.5 + i) % 3 == 0:
					live.draw_circle(Vector2(bx, 330 - 180 - (i % 3) * 40), 2.5, Color("ff3b2a"))
		"intake":
			var flow: float = fmod(clock * 90.0, 60.0)
			var x: float = view.position.x - 60.0 + flow - fmod(view.position.x, 60.0)
			while x < view.end.x + 60:
				live.draw_line(Vector2(x, FLOOR + 30), Vector2(x + 26, FLOOR + 30), Color(0.4, 0.75, 0.85, 0.35), 2)
				live.draw_line(Vector2(x + 20, FLOOR + 56), Vector2(x + 44, FLOOR + 56), Color(0.4, 0.75, 0.85, 0.25), 2)
				x += 60.0
			var ceiling: float = float(place.get("ceiling", 220))
			for lamp in range(120, int(width), 320):
				var on: bool = int(clock * 2.0 + lamp) % 4 != 0
				live.draw_rect(Rect2(lamp - 8, ceiling + 40, 16, 6), Color("e0a030") if on else Color("4a3a20"))
				if on: soft_circle(live, Vector2(lamp, ceiling + 50), 40, Color(1.0, 0.7, 0.3, 0.08))
		"boardroom":
			# Twelve tablets glowing on the table, all with the same screen.
			for i in range(12):
				var tx: float = lerpf(220.0, 880.0, i / 11.0)
				var pulse: float = 0.6 + 0.25 * sin(clock * 2.0 + i)
				live.draw_rect(Rect2(tx - 9, 354, 18, 6), Color(0.45, 0.85, 0.75, pulse))
				live.draw_circle(Vector2(tx, 350), 12, Color(0.45, 0.85, 0.75, 0.05))
		"quiet":
			_draw_feed(260.0)
		"core":
			_draw_core_live()

func _draw_feed(x: float) -> void:
	# The comfort feed: a lake that no longer exists, rippling on a loop.
	var r: Rect2 = Rect2(x - 66, 254, 132, 76)
	live.draw_rect(r, Color("7fb8d8"))
	live.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 30), Color("c8e0f0"))
	live.draw_rect(Rect2(r.position.x, r.position.y + 28, r.size.x, 8), Color("4a7a5a"))
	for i in range(4):
		var w: float = fmod(clock * 0.4 + i * 0.25, 1.0)
		live.draw_arc(Vector2(x, 300), 6 + w * 50, PI * 0.1, PI * 0.9, 10, Color(1, 1, 1, 0.35 * (1.0 - w)), 1)
	live.draw_string(ThemeDB.fallback_font, Vector2(r.position.x + 4, r.end.y - 4), "REST NOW, DANIEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("f4efe0"))

func _draw_core_live() -> void:
	var font: Font = ThemeDB.fallback_font
	var dim: float = 0.25 if powered_down else 1.0
	# The waterfall and the column of blue light inside it.
	var cx: float = 830.0
	soft_circle(live, Vector2(cx, 160), 160, Color(0.35, 0.7, 1.0, 0.10 * dim))
	live.draw_rect(Rect2(cx - 110, -220, 220, FLOOR + 214), Color(0.3, 0.6, 0.8, 0.10 * dim))
	for i in range(14):
		var sx: float = cx - 104 + i * 16
		var fall: float = fmod(clock * (220.0 + i * 13.0) + i * 47.0, 120.0)
		var y: float = -220.0 + fall
		while y < FLOOR:
			live.draw_line(Vector2(sx, y), Vector2(sx, y + 34), Color(0.75, 0.9, 1.0, 0.22 * dim), 2)
			y += 120.0
	var pulse: float = 0.5 + 0.5 * sin(clock * 3.0)
	live.draw_rect(Rect2(cx - 26, -220, 52, FLOOR + 214), Color(0.55, 0.85, 1.0, (0.18 + 0.1 * pulse) * dim))
	live.draw_rect(Rect2(cx - 8, -220, 16, FLOOR + 214), Color(0.85, 0.95, 1.0, (0.3 + 0.15 * pulse) * dim))
	# Pool ripples.
	for i in range(6):
		var w: float = fmod(clock * 0.5 + i / 6.0, 1.0)
		live.draw_arc(Vector2(cx, FLOOR + 10), 20 + w * 140, PI * 1.05, PI * 1.95, 16, Color(0.6, 0.9, 1.0, 0.25 * (1.0 - w) * dim), 1.5)
	# The clock above the valve.
	live.draw_rect(Rect2(980, 160, 100, 40), Color("101416"))
	live.draw_rect(Rect2(980, 160, 100, 40), Color("3a4448"), false, 2)
	live.draw_string(font, Vector2(992, 190), clock_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("e0573e") if not powered_down else Color("6a3a30"))
	# The master valve's wheel, once fitted.
	var hub: Vector2 = Vector2(1030, 340)
	live.draw_circle(hub, 6, Color("8a959a"))
	if wheel_fitted:
		live.draw_arc(hub, 30, 0, TAU, 24, Color("6b6f70"), 6)
		for spoke in range(5):
			var a: float = wheel_turn + spoke * TAU / 5.0
			live.draw_line(hub, hub + Vector2(cos(a), sin(a)) * 28, Color("6b6f70"), 4)
	# Wall screens: the family OMNI offers, until the power goes.
	if screens_on and not powered_down:
		for s in [Vector2(330, 150), Vector2(520, 110)]:
			live.draw_rect(Rect2(s.x - 60, s.y - 36, 120, 72), Color("1a1a1c"))
			live.draw_rect(Rect2(s.x - 56, s.y - 32, 112, 64), Color(0.95, 0.8, 0.55, 0.85))
			live.draw_rect(Rect2(s.x - 56, s.y + 14, 112, 18), Color(0.55, 0.38, 0.25, 0.9))
			for p in range(3):
				var px: float = s.x - 30 + p * 30
				live.draw_circle(Vector2(px, s.y - 4 + sin(clock * 2.0 + p) * 1.5), 7, Color("c9a27a"))
				live.draw_rect(Rect2(px - 7, s.y + 3, 14, 12), [Color("34465c"), Color("a5532e"), Color("6b7244")][p])
			live.draw_rect(Rect2(s.x + 36, s.y + 6, 6, 10), Color(0.7, 0.88, 1.0, 0.9))
	# Console screen: the Signal Key loading.
	live.draw_rect(Rect2(126, 304, 52, 32), Color(0.15, 0.35, 0.25, 1.0))
	if key_progress > 0.0:
		live.draw_string(font, Vector2(129, 316), "SIGNAL KEY", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("9fe8b8"))
		live.draw_rect(Rect2(130, 322, 44, 6), Color("10301e"))
		live.draw_rect(Rect2(130, 322, 44 * clampf(key_progress, 0.0, 1.0), 6), Color("6fe0a0"))
	elif int(clock * 2.0) % 2 == 0:
		live.draw_rect(Rect2(130, 310, 6, 8), Color("6fe0a0"))
