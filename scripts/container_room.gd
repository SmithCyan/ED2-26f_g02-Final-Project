extends Node2D
## Level 2 cargo container interiors, drawn in code like the seabed: a corrugated steel box lit by hanging
## lamps, with the open doors on the left and the props that the room's markers sit on. Layout and text come
## from level2.json (`container_*` places); `wall` is the container's outside paint, so inside matches outside.
const FLOOR: float = 400.0
var width: float = 960.0
var ceiling: float = 250.0
var wall: Color = Color("5a5a50")
var lamps: Array = []
var things: Array = []
var clock: float = 0.0

func _process(delta: float) -> void:
	# Only the lamps flicker and dust drifts; nothing here affects play.
	clock += delta
	queue_redraw()

func _draw() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(wall.to_rgba32() % 1000)
	# Darkness around the box, then the box itself.
	draw_rect(Rect2(-80, -200, width + 160, 900), Color("101112"))
	_draw_shell(rng)
	for lamp_x in lamps:
		_draw_lamp(float(lamp_x))
	for thing in things:
		if thing.has("art"):
			_draw_prop(str(thing.art), float(thing.x))
	_draw_dust(rng)

func _draw_shell(rng: RandomNumberGenerator) -> void:
	var inside: Color = wall.darkened(0.55)
	var height: float = FLOOR - ceiling
	draw_rect(Rect2(0, ceiling, width, height), inside)
	# Corrugated wall: alternating light and dark ribs.
	for x in range(0, int(width), 12):
		draw_rect(Rect2(x, ceiling, 5, height), inside.lightened(0.07))
		draw_line(Vector2(x + 11, ceiling), Vector2(x + 11, FLOOR), inside.darkened(0.3), 1)
	# Rust running down from the roof seams, and the line where seawater once stood inside.
	for i in range(12):
		var x: float = rng.randf_range(40, width - 40)
		var length: float = rng.randf_range(20, 90)
		draw_rect(Rect2(x, ceiling, rng.randf_range(2, 5), length), Color(0.45, 0.22, 0.12, 0.45))
	draw_rect(Rect2(0, FLOOR - 46, width, 3), Color(0.9, 0.88, 0.8, 0.18))
	draw_rect(Rect2(0, FLOOR - 43, width, 43), Color(0.9, 0.88, 0.8, 0.04))
	# Roof beams and floor deck.
	draw_rect(Rect2(0, ceiling - 14, width, 14), wall.darkened(0.7))
	for x in range(30, int(width), 120):
		draw_rect(Rect2(x, ceiling, 8, 6), wall.darkened(0.75))
	draw_rect(Rect2(0, FLOOR, width, 26), Color("3a332b"))
	draw_rect(Rect2(0, FLOOR, width, 2), Color("5b4f40"))
	for x in range(0, int(width), 46):
		draw_line(Vector2(x, FLOOR + 2), Vector2(x, FLOOR + 26), Color("2a241e"), 1)
	draw_rect(Rect2(0, FLOOR + 26, width, 200), Color("0c0c0d"))
	# Open doors on the left: daylight from the seabed and the swung-in door leaf.
	draw_rect(Rect2(0, ceiling, 52, height), Color(0.79, 0.7, 0.54, 0.55))
	draw_colored_polygon(PackedVector2Array([Vector2(52, FLOOR), Vector2(220, FLOOR), Vector2(180, FLOOR + 22), Vector2(52, FLOOR + 22)]), Color(0.79, 0.7, 0.54, 0.12))
	draw_colored_polygon(PackedVector2Array([Vector2(52, ceiling), Vector2(92, ceiling + 14), Vector2(92, FLOOR - 8), Vector2(52, FLOOR)]), wall.darkened(0.35))
	for y in [ceiling + 30, FLOOR - 40]:
		draw_line(Vector2(56, y), Vector2(88, y + 6), Color("2a2522"), 2)
	# Small lit exit plate over the doorway, arrow pointing back out to the seabed.
	var plate: Rect2 = Rect2(8, ceiling + 6, 38, 13)
	draw_circle(plate.get_center(), 22, Color(0.5, 0.83, 0.76, 0.08))
	draw_rect(plate, Color("1b2a24"))
	draw_rect(plate, Color("7fd4c1"), false, 1)
	draw_colored_polygon(PackedVector2Array([Vector2(12, ceiling + 12.5), Vector2(18, ceiling + 8.5), Vector2(18, ceiling + 16.5)]), Color("7fd4c1"))
	draw_string(ThemeDB.fallback_font, Vector2(21, ceiling + 16.5), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("bfe9dd"))
	# Closed end wall on the right.
	draw_rect(Rect2(width - 18, ceiling, 18, height), wall.darkened(0.7))
	for y in range(int(ceiling) + 10, int(FLOOR), 22):
		draw_circle(Vector2(width - 9, y), 1.5, wall.darkened(0.4))

func _draw_lamp(x: float) -> void:
	var flicker: float = 0.85 + 0.15 * sin(clock * 9.0 + x) * sin(clock * 2.3 + x * 0.1)
	var top: float = ceiling
	draw_line(Vector2(x, top), Vector2(x, top + 18), Color("2a2522"), 1)
	draw_rect(Rect2(x - 6, top + 18, 12, 6), Color("3f3a33"))
	draw_circle(Vector2(x, top + 27), 4, Color(1.0, 0.86, 0.55, flicker))
	draw_circle(Vector2(x, top + 27), 14, Color(1.0, 0.8, 0.45, 0.12 * flicker))
	draw_colored_polygon(PackedVector2Array([Vector2(x - 6, top + 28), Vector2(x + 6, top + 28), Vector2(x + 110, FLOOR), Vector2(x - 110, FLOOR)]), Color(1.0, 0.82, 0.5, 0.06 * flicker))
	draw_set_transform(Vector2(x, FLOOR + 1), 0, Vector2(1, 0.12))
	draw_circle(Vector2.ZERO, 100, Color(1.0, 0.82, 0.5, 0.08 * flicker))
	draw_set_transform(Vector2.ZERO)

func _draw_dust(rng: RandomNumberGenerator) -> void:
	for i in range(18):
		var x: float = fmod(rng.randf_range(0, width) + clock * rng.randf_range(2, 7), width)
		var y: float = ceiling + 20 + fmod(rng.randf_range(0, 120) + sin(clock * 0.6 + i) * 6.0, FLOOR - ceiling - 30)
		draw_circle(Vector2(x, y), 1.0, Color(0.95, 0.9, 0.78, 0.25))

func _draw_prop(art: String, x: float) -> void:
	var paper: Color = Color("d8d0b9")
	var ink: Color = Color("6a6455")
	var wood: Color = Color("5b4a38")
	var steel: Color = Color("5d6660")
	var rust: Color = Color("7a4a36")
	match art:
		"terminal":
			# Crate desk, a heavy old monitor still lit, and cables trailing off to a battery.
			draw_rect(Rect2(x - 36, FLOOR - 28, 72, 28), wood)
			draw_rect(Rect2(x - 36, FLOOR - 28, 72, 28), wood.darkened(0.35), false, 1)
			draw_line(Vector2(x - 36, FLOOR - 14), Vector2(x + 36, FLOOR - 14), wood.darkened(0.3), 1)
			draw_rect(Rect2(x - 20, FLOOR - 62, 40, 32), Color("2f3438"))
			draw_rect(Rect2(x - 16, FLOOR - 58, 32, 22), Color(0.3, 0.6, 0.52, 0.85))
			for line in range(4):
				draw_line(Vector2(x - 13, FLOOR - 54 + line * 5), Vector2(x - 13 + [24, 18, 26, 12][line], FLOOR - 54 + line * 5), Color("bfe9dd"), 1)
			draw_circle(Vector2(x, FLOOR - 47), 26, Color(0.5, 0.83, 0.76, 0.08))
			draw_polyline(PackedVector2Array([Vector2(x + 20, FLOOR - 40), Vector2(x + 44, FLOOR - 30), Vector2(x + 52, FLOOR - 2)]), Color("1f2224"), 2)
			draw_rect(Rect2(x + 46, FLOOR - 14, 22, 14), Color("2a2d30"))
			draw_rect(Rect2(x + 50, FLOOR - 17, 4, 3), Color("c2a15e"))
		"files":
			# Archive boxes stacked unevenly, one split open, with papers on the deck.
			for box in [[-40, 0], [-12, 0], [16, 0], [-28, 1], [2, 1], [-14, 2]]:
				var bx: float = x + box[0]
				var by: float = FLOOR - 20 - box[1] * 20
				draw_rect(Rect2(bx, by, 26, 20), Color("a89a76"))
				draw_rect(Rect2(bx, by, 26, 20), Color("6f6550"), false, 1)
				draw_rect(Rect2(bx + 8, by + 6, 10, 5), paper)
			draw_rect(Rect2(x + 46, FLOOR - 4, 14, 3), paper)
			draw_rect(Rect2(x + 30, FLOOR - 2, 12, 2), paper)
			draw_rect(Rect2(x - 58, FLOOR - 3, 12, 3), paper)
		"printout":
			# Tractor-feed printout pinned high on the wall, folding down to the floor.
			draw_rect(Rect2(x - 12, FLOOR - 74, 24, 6), Color("3f3a33"))
			var points: PackedVector2Array = PackedVector2Array()
			for i in range(8):
				points.append(Vector2(x + (6 if i % 2 == 0 else -6), FLOOR - 68 + i * 9.5))
			draw_polyline(points, paper, 10)
			for i in range(6):
				draw_line(Vector2(x - 4, FLOOR - 62 + i * 10), Vector2(x + 5, FLOOR - 62 + i * 10), ink, 1)
			draw_rect(Rect2(x - 3, FLOOR - 76, 6, 4), Color("b04a36"))
		"handwheels":
			# Wall rack of manual valve wheels, rusted; one hook hangs empty.
			draw_rect(Rect2(x - 70, FLOOR - 74, 140, 4), steel.darkened(0.3))
			for i in range(5):
				var hx: float = x - 56 + i * 28
				draw_line(Vector2(hx, FLOOR - 70), Vector2(hx, FLOOR - 64), steel, 2)
				if i == 3:
					draw_rect(Rect2(hx - 4, FLOOR - 62, 8, 5), paper)
					continue
				var hub: Vector2 = Vector2(hx, FLOOR - 52)
				draw_arc(hub, 11, 0, TAU, 20, rust, 3)
				for spoke in range(3):
					var a: float = spoke * TAU / 3.0 + i
					draw_line(hub, hub + Vector2(cos(a), sin(a)) * 10.0, rust.darkened(0.2), 2)
				draw_circle(hub, 2.5, steel)
				draw_rect(Rect2(hx - 4, FLOOR - 38, 8, 5), paper.darkened(0.15))
			# Spare wheels leaning on the floor.
			draw_arc(Vector2(x + 50, FLOOR - 12), 12, 0, TAU, 20, rust.darkened(0.15), 3)
		"manual":
			# Laminated emergency card on the wall above a disconnected manual valve.
			draw_rect(Rect2(x - 20, FLOOR - 84, 40, 30), paper)
			draw_rect(Rect2(x - 20, FLOOR - 84, 40, 7), Color("b04a36"))
			for line in range(3):
				draw_line(Vector2(x - 15, FLOOR - 72 + line * 5), Vector2(x + 12 - line * 5, FLOOR - 72 + line * 5), ink, 1)
			draw_rect(Rect2(x - 16, FLOOR - 70, 32, 6), Color("e3c45a"))
			draw_rect(Rect2(x - 30, FLOOR - 14, 60, 14), steel)
			draw_rect(Rect2(x - 30, FLOOR - 14, 60, 3), steel.lightened(0.2))
			draw_rect(Rect2(x - 4, FLOOR - 34, 8, 20), steel.darkened(0.2))
			draw_arc(Vector2(x, FLOOR - 38), 13, 0, TAU, 24, rust, 3)
			draw_line(Vector2(x - 13, FLOOR - 38), Vector2(x + 13, FLOOR - 38), rust, 2)
			draw_rect(Rect2(x + 30, FLOOR - 12, 8, 10), steel.darkened(0.35))
			draw_line(Vector2(x + 38, FLOOR - 6), Vector2(x + 54, FLOOR - 1), Color("2a2522"), 2)
		"memo":
			# Clipboard on an upturned crate, under a tag-out padlock hung on a nail.
			draw_rect(Rect2(x - 22, FLOOR - 24, 44, 24), wood)
			draw_rect(Rect2(x - 22, FLOOR - 24, 44, 24), wood.darkened(0.35), false, 1)
			draw_rect(Rect2(x - 9, FLOOR - 40, 18, 16), paper)
			draw_rect(Rect2(x - 4, FLOOR - 42, 8, 3), steel)
			draw_line(Vector2(x - 6, FLOOR - 34), Vector2(x + 6, FLOOR - 34), ink, 1)
			draw_line(Vector2(x - 6, FLOOR - 30), Vector2(x + 3, FLOOR - 30), ink, 1)
			draw_rect(Rect2(x + 30, FLOOR - 82, 10, 9), Color("b04a36"))
			draw_arc(Vector2(x + 35, FLOOR - 82), 4, PI, TAU, 8, steel, 2)
		"workbench":
			# Pegboard of tools, a heavy bench with a vise, salvaged machine parts and a bright work lamp.
			draw_rect(Rect2(x - 80, FLOOR - 120, 160, 64), Color("4a3f30"))
			for px in range(int(x) - 74, int(x) + 76, 10):
				for py in range(int(FLOOR) - 114, int(FLOOR) - 58, 10):
					draw_circle(Vector2(px, py), 0.8, Color("2f281f"))
			draw_line(Vector2(x - 60, FLOOR - 108), Vector2(x - 60, FLOOR - 78), steel, 3)
			draw_rect(Rect2(x - 66, FLOOR - 112, 12, 6), steel.darkened(0.2))
			draw_line(Vector2(x - 34, FLOOR - 110), Vector2(x - 26, FLOOR - 80), steel.lightened(0.2), 2)
			draw_arc(Vector2(x + 30, FLOOR - 92), 9, 0, TAU, 16, steel, 2)
			draw_line(Vector2(x + 56, FLOOR - 112), Vector2(x + 62, FLOOR - 76), Color("b04a36"), 3)
			# Painted gear in the AI Parts blue: this bench is where salvaged parts become upgrades.
			# High on the board, so the bench marker's E key cap below never covers it.
			var gear: Vector2 = Vector2(x - 4, FLOOR - 107)
			var parts_blue: Color = Color("9fc8e8")
			draw_circle(gear, 14, Color(parts_blue, 0.1 + 0.05 * sin(clock * 3.0)))
			for tooth in range(8):
				var dir: Vector2 = Vector2.from_angle(tooth * TAU / 8.0)
				draw_line(gear + dir * 6.0, gear + dir * 10.0, parts_blue, 3)
			draw_circle(gear, 7, parts_blue)
			draw_circle(gear, 3, Color("4a3f30"))
			draw_rect(Rect2(x - 70, FLOOR - 48, 140, 8), wood.lightened(0.1))
			draw_rect(Rect2(x - 66, FLOOR - 40, 6, 40), wood.darkened(0.2))
			draw_rect(Rect2(x + 60, FLOOR - 40, 6, 40), wood.darkened(0.2))
			draw_rect(Rect2(x - 66, FLOOR - 16, 132, 4), wood.darkened(0.3))
			# Vise on the left end.
			draw_rect(Rect2(x - 62, FLOOR - 58, 16, 10), steel)
			draw_line(Vector2(x - 66, FLOOR - 54), Vector2(x - 74, FLOOR - 54), steel.lightened(0.2), 2)
			# Salvage on the bench: a sentry's gauge, a tank section with a rust band, and loose AI boards.
			draw_circle(Vector2(x - 20, FLOOR - 55), 7, Color("d8d0b9"))
			draw_circle(Vector2(x - 20, FLOOR - 55), 7, Color("24282a"), false, 1.5)
			draw_line(Vector2(x - 20, FLOOR - 55), Vector2(x - 16, FLOOR - 58), Color("e0573e"), 1.5)
			draw_rect(Rect2(x + 2, FLOOR - 62, 22, 14), Color("4e6b63"))
			draw_rect(Rect2(x + 9, FLOOR - 62, 3, 14), rust)
			for board in range(3):
				draw_rect(Rect2(x + 30 + board * 9, FLOOR - 52, 8, 4), Color("2f5f4f"))
				draw_rect(Rect2(x + 32 + board * 9, FLOOR - 53, 2, 1), Color("9fc8e8"))
			# Work lamp on an arm, glowing over the bench.
			draw_line(Vector2(x + 52, FLOOR - 48), Vector2(x + 44, FLOOR - 76), steel, 2)
			draw_line(Vector2(x + 44, FLOOR - 76), Vector2(x + 26, FLOOR - 82), steel, 2)
			draw_colored_polygon(PackedVector2Array([Vector2(x + 18, FLOOR - 86), Vector2(x + 32, FLOOR - 86), Vector2(x + 28, FLOOR - 78), Vector2(x + 22, FLOOR - 78)]), Color("c2a15e"))
			var glow: float = 0.9 + 0.1 * sin(clock * 5.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x + 22, FLOOR - 78), Vector2(x + 28, FLOOR - 78), Vector2(x + 52, FLOOR - 48), Vector2(x - 6, FLOOR - 48)]), Color(1.0, 0.85, 0.5, 0.16 * glow))
		"log":
			# A stool with a logbook, and a coffee tin full of screws.
			draw_rect(Rect2(x - 14, FLOOR - 26, 28, 4), wood)
			draw_line(Vector2(x - 11, FLOOR - 22), Vector2(x - 14, FLOOR), wood.darkened(0.2), 3)
			draw_line(Vector2(x + 11, FLOOR - 22), Vector2(x + 14, FLOOR), wood.darkened(0.2), 3)
			draw_rect(Rect2(x - 10, FLOOR - 32, 20, 6), Color("3f5f6b"))
			draw_rect(Rect2(x - 10, FLOOR - 30, 20, 1), paper)
			draw_rect(Rect2(x + 22, FLOOR - 14, 12, 14), steel.lightened(0.1))
			draw_rect(Rect2(x + 22, FLOOR - 14, 12, 3), rust)
