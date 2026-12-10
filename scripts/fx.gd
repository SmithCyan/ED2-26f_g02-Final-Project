extends Node2D
const Icons = preload("res://scripts/icons.gd")
## Short-lived combat effects, all code-drawn and self-freeing:
##   "ring"  - an expanding shockwave circle (power attacks, slams, EMPs, Signal Surge)
##   "stars" - stun stars circling above a stunned machine (follow `follow` if set)
##   "dust"  - a small puff of dust (rolls, double jumps, landings, digging)
##   "slash" - a curved swing trail in front of the player (combo finishers)
var mode: String = "ring"
var life: float = 0.4
var t: float = 0.0
var radius: float = 60.0
var color: Color = Color("9fc8e8")
var facing: float = 1.0
var follow: Node2D = null
var offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	z_index = 6

func _process(delta: float) -> void:
	t += delta
	if follow != null:
		if is_instance_valid(follow):
			position = follow.position + offset
		else:
			queue_free(); return
	if t >= life:
		queue_free(); return
	queue_redraw()

func _draw() -> void:
	var k: float = clampf(t / life, 0.0, 1.0)
	match mode:
		"ring":
			var r: float = lerpf(radius * 0.25, radius, 1.0 - pow(1.0 - k, 3.0))
			draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(color, 0.9 * (1.0 - k)), 4.0 * (1.0 - k) + 1.0)
			draw_arc(Vector2.ZERO, r * 0.8, 0, TAU, 40, Color(color, 0.35 * (1.0 - k)), 2.0)
			draw_circle(Vector2.ZERO, r * 0.6, Color(color, 0.12 * (1.0 - k)))
		"stars":
			for i in range(3):
				var a: float = t * 6.0 + TAU * i / 3.0
				var p: Vector2 = Vector2(cos(a) * 12.0, sin(a) * 4.0)
				_star(p, 3.0, Color("ffdb77"))
		"dust":
			for i in range(5):
				var a: float = PI + PI * i / 4.0
				var p: Vector2 = Vector2(cos(a), sin(a) * 0.4) * (6.0 + 22.0 * k)
				draw_circle(p, 4.0 * (1.0 - k) + 1.0, Color(0.75, 0.68, 0.55, 0.5 * (1.0 - k)))
		"emp":
			# A thrown EMP charge: the icon, a blinking light and a faint trail.
			Icons.draw(self, "emp", Vector2.ZERO, 1.0)
			if int(t * 12.0) % 2 == 0:
				draw_circle(Vector2.ZERO, 11, Color(0.75, 0.92, 1.0, 0.35))
		"slash":
			var span: float = 1.9
			var start: float = -span * 0.5 if facing > 0 else PI - span * 0.5
			var sweep: float = lerpf(0.2, 1.0, minf(1.0, k * 2.5))
			draw_arc(Vector2.ZERO, radius, start, start + span * sweep, 18, Color(color, 0.85 * (1.0 - k)), 5.0 * (1.0 - k) + 1.0)
			draw_arc(Vector2.ZERO, radius - 6.0, start, start + span * sweep, 18, Color(1, 1, 1, 0.5 * (1.0 - k)), 1.5)

func _star(at: Vector2, r: float, c: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i in range(10):
		var a: float = -PI / 2.0 + TAU * i / 10.0
		points.append(at + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(points, c)
