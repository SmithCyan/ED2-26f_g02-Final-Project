extends CharacterBody2D
## Scout, the companion dog met on the Level 1 street.
## This script owns only Scout's movement and drawing. game.gd decides what Scout is doing each frame
## (`mode` and the goal): fetching scrap, digging, petting, and the last-stand rescue hold (no damage).
## Scout has no collision layer, so shots pass through and machines never block or target the dog.
const RUN_SPEED: float = 235.0
const JUMP_SPEED: float = -560.0
const GRAVITY: float = 1500.0

## Has Scout joined the player? Before that Scout waits beside an empty water bowl.
var joined: bool = false
## wait (by the bowl) · follow · fetch · dig · sniff (searching for a cache) · recover · rescue (rushing a machine) · hold
var mode: String = "wait"
var facing: float = 1.0
var phase: float = 0.0
var clock: float = 0.0
var goal_x: float = 0.0
var goal_y: float = 400.0
var bite_cd: float = 0.0
var bite_anim: float = 0.0
## Time left recovering after being caught by a machine's attack (Scout backs off, then returns).
var recover: float = 0.0
var hurt: float = 0.0
var dig_time: float = 0.0
var bark: float = 0.0
var heart: float = 0.0
var sniff: float = 0.0
## Dog gear, found by digging: a longer rescue hold, and a faster recovery.
var collar: bool = false
var hivis: bool = false
var bandana: Color = Color("c0392b")
## E would kneel / pet right now: shows a key cap.
var focused: bool = false
var bowl_x: float = 0.0
## Gear-screen copy: drawn sitting, never moves.
var preview: bool = false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	floor_snap_length = 6.0
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(24, 18)
	shape.shape = box
	shape.position.y = -9
	add_child(shape)
	z_index = 1

func step(delta: float) -> void:
	# Runs toward goal_x and jumps up to goal_y when it is a platform above and close.
	clock += delta
	bite_cd = maxf(0.0, bite_cd - delta)
	bite_anim = maxf(0.0, bite_anim - delta)
	recover = maxf(0.0, recover - delta)
	hurt = maxf(0.0, hurt - delta)
	bark = maxf(0.0, bark - delta)
	heart = maxf(0.0, heart - delta)
	sniff = maxf(0.0, sniff - delta)
	var dx: float = goal_x - position.x
	var want: float = 0.0
	if mode != "wait" and mode != "dig" and absf(dx) > 5.0:
		var speed: float = RUN_SPEED * (1.6 if mode == "rescue" else 1.0)
		# Ease in over the last 40 px so Scout settles instead of jittering around the goal.
		want = signf(dx) * minf(speed, maxf(40.0, absf(dx) * 6.0))
	if bite_anim > 0.12:
		want = 0.0
	if absf(want) > 1.0:
		facing = signf(want)
	velocity.x = want if bite_anim <= 0.12 else velocity.x
	velocity.y += GRAVITY * delta
	if is_on_floor() and mode != "wait":
		var above: bool = goal_y < position.y - 28.0 and absf(dx) < 150.0
		if above or (is_on_wall() and absf(want) > 1.0):
			velocity.y = JUMP_SPEED
	move_and_slide()
	if absf(velocity.x) > 1.0:
		phase += delta * 14.0
	queue_redraw()

func do_bite() -> void:
	bite_anim = 0.25
	bite_cd = 1.1
	# A little hop back after each bite, so Scout reads as darting in and out.
	velocity = Vector2(-facing * 150.0, -220.0)

func get_hit() -> void:
	recover = 2.0 if hivis else 4.0
	hurt = 0.6
	velocity = Vector2(-facing * 220.0, -280.0)

func _ellipse(c: Vector2, rx: float, ry: float, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i in range(16):
		var a: float = TAU * i / 16.0
		points.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(points, color)

func _draw() -> void:
	var f: float = facing
	var fur: Color = Color("b98a52")
	var dark: Color = Color("7a5530")
	var belly: Color = Color("e6d2b0")
	_ellipse(Vector2(0, 0), 13, 3, Color(0, 0, 0, 0.22))
	modulate.a = 0.5 if hurt > 0.0 and int(hurt * 16) % 2 == 0 else 1.0
	if not joined and bowl_x != 0.0:
		# The empty bowl Scout is waiting beside.
		var b: Vector2 = Vector2(bowl_x - position.x, 0)
		draw_colored_polygon(PackedVector2Array([b + Vector2(-8, -5), b + Vector2(8, -5), b + Vector2(6, 0), b + Vector2(-6, 0)]), Color("5d7a8a"))
		draw_line(b + Vector2(-8, -5), b + Vector2(8, -5), Color("8fb0c0"), 1.5)
	var moving: bool = absf(velocity.x) > 1.0
	var sitting: bool = preview or (not moving and is_on_floor() and mode in ["wait", "follow", "sniff"])
	var leg: float = sin(phase) * 4.0 if moving else 0.0
	var air: bool = not is_on_floor() and not preview
	var low: float = 3.0 if mode == "dig" or bite_anim > 0.0 else 0.0
	# Tail first, so the body covers its base. Wags faster when happy (joined, petted, or just barked).
	var wag_speed: float = 18.0 if (heart > 0.0 or bark > 0.0) else (10.0 if joined else 4.0)
	var tail_angle: float = -0.9 + sin(clock * wag_speed) * 0.5
	var tail_base: Vector2 = Vector2(-f * 12, -15 + low)
	draw_line(tail_base, tail_base + Vector2(-f * cos(tail_angle) * 11.0, sin(tail_angle) * 11.0), fur, 3.5)
	# Legs: back pair and front pair, scissoring while running, tucked in the air, folded when sitting.
	var back_x: float = -f * 8.0
	var front_x: float = f * 8.0
	if sitting:
		draw_line(Vector2(back_x, -8), Vector2(back_x + f * 6, -1), dark, 4)
		draw_line(Vector2(front_x, -12), Vector2(front_x + f * 1, 0), fur, 3.5)
		draw_line(Vector2(front_x - f * 4, -12), Vector2(front_x - f * 3, 0), dark, 3.5)
	elif air:
		draw_line(Vector2(back_x, -10), Vector2(back_x - f * 7, -5), dark, 3.5)
		draw_line(Vector2(front_x, -10), Vector2(front_x + f * 7, -6), fur, 3.5)
	else:
		draw_line(Vector2(back_x, -10 + low), Vector2(back_x + leg, 0), dark, 3.5)
		draw_line(Vector2(back_x + f * 3, -10 + low), Vector2(back_x + f * 3 - leg, 0), fur, 3.5)
		draw_line(Vector2(front_x, -10 + low), Vector2(front_x - leg, 0), dark, 3.5)
		draw_line(Vector2(front_x - f * 3, -10 + low), Vector2(front_x - f * 3 + leg, 0), fur, 3.5)
	# Body: sits up at an angle when resting, long and low when running.
	if sitting:
		_ellipse(Vector2(-f * 2, -14), 10, 8, fur)
		_ellipse(Vector2(f * 3, -14), 5, 6, belly)
	else:
		_ellipse(Vector2(0, -13 + low), 13, 7, fur)
		_ellipse(Vector2(f * 2, -10 + low), 8, 3.5, belly)
	if hivis:
		draw_rect(Rect2(-8, -19 + low, 15, 9), Color("e0702a"))
		draw_rect(Rect2(-8, -15 + low, 15, 2), Color("eaeadc"))
	# Head, snout, ear, eye and nose.
	var head: Vector2 = Vector2(f * 13, -21 + low) if not sitting else Vector2(f * 8, -25)
	if mode == "dig" or mode == "sniff":
		head += Vector2(f * 3, 8)
	_ellipse(head, 7, 6, fur)
	_ellipse(head + Vector2(f * 6, 2), 5, 3.5, belly)
	draw_circle(head + Vector2(f * 10.5, 1), 1.8, Color("1a1614"))
	draw_circle(head + Vector2(f * 2.5, -2), 1.3, Color("1a1614"))
	var flop: float = sin(clock * 9.0) * 1.5 if moving else 0.0
	if preview: clock += 0.016
	draw_colored_polygon(PackedVector2Array([head + Vector2(-f * 2, -4), head + Vector2(-f * 7, 3 + flop), head + Vector2(-f * 3, 3)]), dark)
	if bite_anim > 0.0:
		draw_line(head + Vector2(f * 6, 4), head + Vector2(f * 12, 6), Color("f4efe0"), 1.5)
	elif not joined or (moving and mode != "dig"):
		# Panting tongue: thirsty before joining, out of breath while running.
		draw_line(head + Vector2(f * 7, 4), head + Vector2(f * 8, 8 + sin(clock * 12.0)), Color("d86a7a"), 2)
	# Bandana (always) and the spiked collar (dog gear).
	var neck: Vector2 = head + Vector2(-f * 5, 5) if not sitting else head + Vector2(-f * 3, 6)
	draw_colored_polygon(PackedVector2Array([neck + Vector2(-5, -2), neck + Vector2(5, -2), neck + Vector2(f * 1, 6)]), bandana)
	if collar:
		draw_line(neck + Vector2(-5, -3), neck + Vector2(5, -3), Color("6b3a2a"), 2.5)
		for i in range(3):
			draw_line(neck + Vector2(-3 + i * 3, -4), neck + Vector2(-3 + i * 3, -7), Color("d8d0b9"), 1.5)
	# Status marks above Scout.
	var top: Vector2 = Vector2(0, -42)
	var ink: Color = Color("e5d2a8")
	if mode == "dig":
		for i in range(4):
			var age: float = fmod(clock * 3.0 + i * 0.25, 1.0)
			draw_circle(Vector2(-f * (6 + age * 18), -6 - sin(age * PI) * 16), 2.0 * (1.0 - age) + 0.5, Color(0.55, 0.42, 0.28, 1.0 - age))
	if mode == "hold":
		draw_string(ThemeDB.fallback_font, top + Vector2(-11, 4), "GRR", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ff9a5c"))
	elif sniff > 0.0 or mode == "sniff":
		draw_string(ThemeDB.fallback_font, top + Vector2(-3, 4), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("9fc8e8"))
	elif bark > 0.0:
		draw_string(ThemeDB.fallback_font, top + Vector2(-12, 4), "WOOF", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ffdb77"))
	elif recover > 0.0:
		draw_string(ThemeDB.fallback_font, top + Vector2(-4, 4), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.8, 0.8, 0.9, 0.7))
	if heart > 0.0:
		var h: Vector2 = top + Vector2(0, -8 - (1.0 - heart) * 10.0)
		var c: Color = Color(0.9, 0.35, 0.4, minf(1.0, heart * 2.0))
		draw_circle(h + Vector2(-2.5, 0), 3, c)
		draw_circle(h + Vector2(2.5, 0), 3, c)
		draw_colored_polygon(PackedVector2Array([h + Vector2(-5.4, 1), h + Vector2(5.4, 1), h + Vector2(0, 7)]), c)
	if focused:
		draw_rect(Rect2(-7, -60, 14, 14), Color(0.1, 0.11, 0.11, 0.85))
		draw_rect(Rect2(-7, -60, 14, 14), ink, false, 1)
		draw_string(ThemeDB.fallback_font, Vector2(-4, -48.5), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
