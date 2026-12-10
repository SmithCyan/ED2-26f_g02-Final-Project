extends Control
## The Level 4 finale: closing the master valve of Pipeline 7 by hand, 41 full turns.
## game.gd counts the turns and picks the line to show; this only draws: the iron handwheel turning a little
## with every press, a ring of 41 ticks filling in, the pump pressure falling, and from turn 30 a second pair
## of hands on the rim (Dad's).
var turns: int = 0
var total: int = 41
var title: String = "MASTER VALVE · PIPELINE 7"
var message: String = ""
var footer: String = ""
var dad: bool = false
var angle: float = 0.0
var target: float = 0.0
var kick: float = 0.0
var clock: float = 0.0

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(960, 600)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func turn() -> void:
	target += TAU / 5.0
	kick = 0.15

func _process(delta: float) -> void:
	if not visible: return
	clock += delta
	angle = lerpf(angle, target, 1.0 - exp(-14.0 * delta))
	kick = maxf(0.0, kick - delta)
	queue_redraw()

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, 960, 600), Color(0.03, 0.05, 0.06, 0.9))
	var ink: Color = Color("e5d2a8")
	draw_string(font, Vector2(0, 70), title, HORIZONTAL_ALIGNMENT_CENTER, 960, 22, ink)
	var done: float = clampf(float(turns) / float(total), 0.0, 1.0)
	var hub: Vector2 = Vector2(480, 290) + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * kick * 20.0 * (1.0 - done)
	# Ring of 41 ticks: one per full turn.
	for i in range(total):
		var a: float = -PI / 2.0 + TAU * i / float(total)
		var lit: bool = i < turns
		var from: Vector2 = Vector2(480, 290) + Vector2(cos(a), sin(a)) * 150.0
		draw_line(from, from + Vector2(cos(a), sin(a)) * (14.0 if lit else 8.0), Color("7fd4c1") if lit else Color("3a4448"), 4.0 if lit else 2.0)
	# The handwheel.
	draw_arc(hub, 118, 0, TAU, 48, Color("4a4d4b"), 18)
	draw_arc(hub, 118, 0, TAU, 48, Color("6b6f70"), 6)
	for spoke in range(5):
		var a: float = angle + spoke * TAU / 5.0
		draw_line(hub, hub + Vector2(cos(a), sin(a)) * 110, Color("5d6264"), 12)
	draw_circle(hub, 24, Color("3a3d3c"))
	draw_circle(hub, 10, Color("8a8f8c"))
	# The tag still hangs from one spoke.
	var tag_at: Vector2 = hub + Vector2(cos(angle), sin(angle)) * 80
	draw_line(tag_at, tag_at + Vector2(0, 22), Color("c9c0a6"), 1)
	draw_rect(Rect2(tag_at + Vector2(-26, 22), Vector2(52, 16)), Color("d8d0b9"))
	draw_string(font, tag_at + Vector2(-23, 34), "HARBOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("3a3020"))
	# Hands on the rim: yours at the top, Dad's beside them from turn 30.
	_hands(hub + Vector2(-24, -116), Color("d9cdb2"), Color("9c8f74"))
	if dad:
		_hands(hub + Vector2(30, -112), Color("c9b79a"), Color("6a6f78"))
	# Turn counter and the line for this moment.
	draw_string(font, Vector2(0, 470), "%d / %d" % [turns, total], HORIZONTAL_ALIGNMENT_CENTER, 960, 34, Color("f4efe0"))
	if message != "":
		draw_string(font, Vector2(60, 508), message, HORIZONTAL_ALIGNMENT_CENTER, 840, 17, Color("d8d0b9"))
	# Pump pressure falls as the valve closes.
	draw_string(font, Vector2(730, 140), "PUMP PRESSURE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("a9b7aa"))
	draw_rect(Rect2(730, 150, 24, 200), Color("1a2024"))
	var pressure: float = 1.0 - done
	var wobble: float = 0.03 * sin(clock * 30.0) * pressure
	var h: float = 200.0 * clampf(pressure + wobble, 0.0, 1.0)
	draw_rect(Rect2(730, 350 - h, 24, h), Color("e0573e").lerp(Color("7fd4c1"), done))
	draw_string(font, Vector2(0, 572), footer, HORIZONTAL_ALIGNMENT_CENTER, 960, 13, Color("8dcab8"))

func _hands(at: Vector2, skin: Color, sleeve: Color) -> void:
	draw_line(at + Vector2(-30, 40), at + Vector2(-6, 4), sleeve, 10)
	draw_line(at + Vector2(30, 40), at + Vector2(12, 4), sleeve, 10)
	draw_circle(at + Vector2(-4, 0), 9, skin)
	draw_circle(at + Vector2(12, 0), 9, skin)
