extends Node2D
## Level 3 manual suppression station (a `valve` entry in level3.json `things`). Physical hardware the automated
## network had written off: a control cabinet, a pressure gauge, and a handwheel on a pipe manifold coming out of
## the ground. game.gd runs the manual control panel and applies the station's effects (fire strips put out,
## a riser restored, trees knocked down); this node draws the station before and after, and its water.
##   Before: red/amber blinking lamp, AUTO on the display, needle near empty, a slow drip from a joint.
##   After:  steady green lamp, MANUAL on the display, the wheel turned, the needle climbing over FLOW_RAMP
##           seconds, and the station's sprays (sprinkler fans or long jets) reaching the area it feeds.
const FLOOR: float = 400.0
const FLOW_RAMP: float = 1.5
const WATER: Color = Color(0.52, 0.76, 0.9)
const MIST: Color = Color(0.86, 0.9, 0.93)
var config: Dictionary = {}
## The marker tag ("forest:13"), the key for this station in game.gd's `suppression_restored`.
var tag: String = ""
var restored: bool = false
## 0 -> 1 after restoring: gauge, wheel and spray strength.
var flow: float = 0.0
var clock: float = 0.0

func setup(entry: Dictionary, marker_tag: String) -> void:
	config = entry
	tag = marker_tag
	position = Vector2(float(entry.x), FLOOR)
	# Sprays fall over the player and the fire they land on.
	z_index = 1

func restore() -> void:
	restored = true

func _process(delta: float) -> void:
	clock += delta
	if restored: flow = minf(1.0, flow + delta / FLOW_RAMP)
	queue_redraw()

func pressure() -> float:
	# The gauge reading in percent: the real local pressure, rising to the restored value.
	return lerpf(float(config.get("pressureBefore", 9)), float(config.get("pressureAfter", 80)), flow)

func _draw() -> void:
	var red: Color = Color("8a2e24")
	var steel: Color = Color("5d6264")
	var dark: Color = Color("1f2224")
	# Pipe manifold out of the ground: a riser, an elbow across to the wheel valve, and a flanged joint.
	draw_rect(Rect2(-4, -40, 8, 40), steel)
	draw_rect(Rect2(-4, -40, 3, 40), steel.lightened(0.2))
	draw_rect(Rect2(-4, -44, 30, 8), steel)
	draw_rect(Rect2(20, -44, 8, 44), steel)
	draw_rect(Rect2(18, -22, 12, 4), steel.darkened(0.3))
	draw_rect(Rect2(-7, -4, 14, 4), steel.darkened(0.35))
	draw_rect(Rect2(17, -4, 14, 4), steel.darkened(0.35))
	# Handwheel: turned a full turn and a half as the flow comes up.
	var wheel: Vector2 = Vector2(24, -52)
	draw_rect(Rect2(22, -50, 4, 6), dark)
	var turn: float = flow * TAU * 1.5
	draw_arc(wheel, 10, 0, TAU, 20, Color("b04a36") if not restored else Color("4a8a5a"), 3)
	for spoke in range(4):
		var a: float = turn + spoke * PI * 0.5
		draw_line(wheel, wheel + Vector2(cos(a), sin(a)) * 9.0, Color("b04a36") if not restored else Color("4a8a5a"), 2)
	draw_circle(wheel, 2.5, dark)
	# Control cabinet on a stand: display, lamp, pressure gauge and the MANUAL plate.
	draw_rect(Rect2(-24, -36, 3, 36), dark)
	draw_rect(Rect2(-31, -74, 22, 40), red)
	draw_rect(Rect2(-31, -74, 22, 40), red.darkened(0.45), false, 1.5)
	draw_rect(Rect2(-31, -74, 22, 3), red.lightened(0.2))
	var lit: bool = int(clock * 3.0) % 2 == 0
	var lamp: Color = Color("6fe0a0") if restored else (Color("ff5a3c") if lit else Color("ffa030"))
	draw_circle(Vector2(-20, -78), 3, lamp)
	draw_circle(Vector2(-20, -78), 7, Color(lamp, 0.22))
	draw_rect(Rect2(-28, -68, 16, 8), Color("141817"))
	draw_string(ThemeDB.fallback_font, Vector2(-27, -61.5), "MANUAL" if restored else "AUTO", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color("6fe0a0") if restored else Color("ffa030"))
	var gauge: Vector2 = Vector2(-20, -49)
	draw_circle(gauge, 7, Color("d8d0b9"))
	draw_arc(gauge, 7, 0, TAU, 16, dark, 1.5)
	draw_arc(gauge, 5, PI * 0.75, PI * 1.1, 6, Color("b04a36"), 1.5)
	draw_arc(gauge, 5, PI * 1.85, PI * 2.25, 6, Color("4a8a5a"), 1.5)
	var angle: float = lerpf(PI * 0.75, PI * 2.25, clampf(pressure() / 100.0, 0.0, 1.0))
	draw_line(gauge, gauge + Vector2(cos(angle), sin(angle)) * 5.5, dark, 1.5)
	draw_rect(Rect2(-30, -40, 20, 5), Color("e3d8bb"))
	draw_string(ThemeDB.fallback_font, Vector2(-29, -36), "VALVE %s" % str(config.get("number", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 5, red)
	if not restored:
		# A slow drip from the flange: water is in there, it just is not going anywhere.
		var age: float = fmod(clock * 0.9, 1.0)
		draw_circle(Vector2(24, -18 + age * 18.0), 1.4, Color(WATER, 0.8 * (1.0 - age)))
		return
	# Restored: the pipe hums, and the water reaches the area this station feeds.
	for i in range(3):
		var y: float = -40 + fmod(clock * 30.0 + i * 13.0, 40.0)
		draw_line(Vector2(-3, y), Vector2(3, y), Color(1, 1, 1, 0.15 * flow), 1)
	for spray in config.get("sprays", []):
		if str(spray.kind) == "fan":
			_draw_fan(Vector2(float(spray.x), float(spray.y)) - position, float(spray.get("reach", 60)))
		else:
			_draw_jet(Vector2(float(spray.x), float(spray.y)) - position, Vector2(float(spray.toX), float(spray.toY)) - position, float(spray.get("arc", 50)))

func _draw_fan(nozzle: Vector2, reach: float) -> void:
	# A sprinkler head throwing water out both sides in falling arcs.
	for i in range(18):
		var age: float = fmod(clock * 1.3 + i / 18.0, 1.0)
		var dir: float = -1.0 if i % 2 == 0 else 1.0
		var spread: float = reach * (0.45 + (i % 3) * 0.28) * flow
		var at: Vector2 = nozzle + Vector2(dir * spread * age, -22.0 * flow * age + 70.0 * age * age)
		draw_circle(at, 1.6, Color(WATER, 0.85 * (1.0 - age * 0.5)))
	for side in [-1.0, 1.0]:
		draw_circle(nozzle + Vector2(side * reach * 0.7 * flow, 50), 12.0 * flow, Color(MIST, 0.12))

func _draw_jet(from: Vector2, to: Vector2, arc: float) -> void:
	# A long arcing jet: a faint stream line, drops running along it, and mist and steam where it lands.
	var points: PackedVector2Array = PackedVector2Array()
	var steps: int = 14
	var reach: float = flow
	for s in range(steps + 1):
		var t: float = reach * s / float(steps)
		points.append(from.lerp(to, t) + Vector2(0, -arc * 4.0 * t * (1.0 - t)))
	if points.size() > 1:
		draw_polyline(points, Color(WATER, 0.35), 2.5)
	for i in range(12):
		var t: float = fmod(clock * 0.9 + i / 12.0, 1.0) * reach
		var at: Vector2 = from.lerp(to, t) + Vector2(0, -arc * 4.0 * t * (1.0 - t))
		draw_circle(at, 1.8, Color(WATER, 0.9))
	if flow >= 0.99:
		for i in range(5):
			var age: float = fmod(clock * 0.8 + i * 0.2, 1.0)
			draw_circle(to + Vector2((i - 2) * 7.0, -age * 30.0), 4.0 + age * 8.0, Color(MIST, 0.3 * (1.0 - age)))
		for i in range(6):
			var age: float = fmod(clock * 2.0 + i / 6.0, 1.0)
			draw_circle(to + Vector2(((i % 3) - 1) * 6.0 * age * 3.0, -8.0 * age + 14.0 * age * age), 1.4, Color(WATER, 0.8 * (1.0 - age)))
