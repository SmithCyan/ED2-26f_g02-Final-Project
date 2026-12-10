extends "res://scripts/actor.gd"
## Level 2 industrial sentry: a pipeline-inspection walker from the water works, refitted to guard the seabed.
## It fights exactly like the Level 1 security bot (game.gd's guard code: approach, "!" wind-up, one blockable
## strike), but it is tougher and built from water plant hardware instead of city security parts: a horizontal
## pressure tank on reverse-jointed hydraulic legs, a hose-fed clamp arm, and a pressure gauge where a head would be.
## Health, loot and death are handled by game.gd's guard code; this script owns only its size and look.
const MAX_HEALTH: int = 8
var clock: float = 0.0

func _ready() -> void:
	super._ready()
	# Broader than the human-sized Level 1 bot, and hittable by the pistol ray and by punches.
	collision_layer = 4
	for child in get_children():
		if child is CollisionShape2D:
			child.shape.size = Vector2(30, 46)
			child.position.y = -23

func animate(delta: float) -> void:
	clock += delta
	super.animate(delta)

func _draw() -> void:
	var f: float = facing
	var tank: Color = Color("4e6b63")
	var steel: Color = Color("6c716a")
	var dark: Color = Color("24282a")
	var rust: Color = Color("8a4a2e")
	var hose: Color = Color("2e2823")
	var salt: Color = Color(0.92, 0.9, 0.82, 0.5)
	var striking: bool = windup > 0.12
	var beacon: Color = Color("e0a030")
	if striking:
		beacon = Color("e0573e") if int(clock * 10.0) % 2 == 0 else Color("ffdb77")
	var gauge_face: Color = Color("d8d0b9")
	if hurt > 0.0:
		# Solid white hit flash, like every other machine.
		tank = Color("f4efe0"); steel = Color("cfc6b0"); dark = Color("cfc6b0"); rust = Color("cfc6b0")
		hose = Color("cfc6b0"); beacon = Color("ffffff"); gauge_face = Color("ffffff")
		modulate.a = 0.5 if int(hurt * 15) % 2 == 0 else 1.0
	else:
		modulate.a = 1.0
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.32))
	draw_circle(Vector2.ZERO, 21, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO)
	var swing: float = sin(phase) * 3.0 if absf(velocity.x) > 1.0 else 0.0
	if not is_on_floor():
		swing = 4.0
	# Reverse-jointed hydraulic legs: the knee bends backward, with a piston ram along each thigh.
	for side in [-1.0, 1.0]:
		var step: float = swing * side
		var hip: Vector2 = Vector2(side * 8.0, -22)
		var knee: Vector2 = Vector2(side * 8.0 - f * 7.0 + step, -12)
		var ankle: Vector2 = Vector2(side * 8.0 + f * 2.0 + step, -3)
		draw_line(hip, knee, steel.darkened(0.15), 5)
		draw_line(hip + Vector2(f * 2.0, 1), knee + Vector2(f * 2.0, -2), Color("a9a99a") if hurt <= 0.0 else steel, 1.5)
		draw_line(knee, ankle, dark, 4)
		draw_circle(knee, 3, steel)
		draw_circle(knee, 1.2, dark)
		# Splayed foot plate, crusted with salt.
		draw_rect(Rect2(ankle.x - 6, -3, 13, 3), dark)
		draw_rect(Rect2(ankle.x - 6, -1, 13, 1), salt)
	# Hip frame the tank is bolted onto.
	draw_rect(Rect2(-13, -24, 26, 4), dark)
	# A drooping coolant hose off the back of the tank.
	draw_polyline(PackedVector2Array([Vector2(-f * 19, -30), Vector2(-f * 24, -22), Vector2(-f * 20, -15), Vector2(-f * 13, -20)]), hose, 2.5)
	# Horizontal pressure tank: a capsule with strap bands, rust drips and a pale salt line.
	draw_rect(Rect2(-11, -41, 22, 20), tank)
	draw_circle(Vector2(-11, -31), 10, tank)
	draw_circle(Vector2(11, -31), 10, tank)
	draw_line(Vector2(-12, -39), Vector2(12, -39), tank.lightened(0.25), 2)
	draw_rect(Rect2(-14, -25, 28, 2), salt)
	for band in [-6.0, 5.0]:
		draw_rect(Rect2(band, -41, 3, 20), dark)
		draw_circle(Vector2(band + 1.5, -37), 0.9, steel.lightened(0.3))
		draw_circle(Vector2(band + 1.5, -25), 0.9, steel.lightened(0.3))
	for drip in [[-9.0, 6.0], [1.0, 9.0], [10.0, 5.0]]:
		draw_line(Vector2(drip[0], -30), Vector2(drip[0], -30 + drip[1]), rust, 1.5)
	draw_colored_polygon(PackedVector2Array([Vector2(-f * 17, -36), Vector2(-f * 13, -40), Vector2(-f * 11, -33)]), rust)
	# Two warning lamps on the front end cap.
	draw_circle(Vector2(f * 18, -35), 1.6, beacon)
	draw_circle(Vector2(f * 18, -28), 1.6, beacon if striking else Color("4a4638"))
	# Rotating amber beacon on the back of the tank.
	var sweep: float = 0.5 + 0.5 * sin(clock * (14.0 if striking else 4.0))
	draw_rect(Rect2(-f * 8 - 3, -44, 6, 3), dark)
	draw_circle(Vector2(-f * 8, -45), 3, beacon)
	draw_circle(Vector2(-f * 8, -45), 6 + 3 * sweep, Color(beacon, 0.12 + 0.18 * sweep))
	# Sensor: a pressure gauge on a pipe mast instead of a head. The needle climbs during the wind-up.
	var dial: Vector2 = Vector2(f * 11, -50)
	draw_line(Vector2(f * 7, -40), dial + Vector2(-f * 1, 5), steel, 3)
	draw_circle(dial, 6.5, dark)
	draw_circle(dial, 5.2, gauge_face)
	var needle: float = lerpf(-2.4, 0.4, clampf((0.5 - windup) / 0.38, 0.0, 1.0)) if windup > 0.0 else -2.4
	draw_line(dial, dial + Vector2(cos(needle) * f, sin(needle)) * 4.2, Color("e0573e") if striking else dark, 1.5)
	draw_rect(Rect2(dial.x - 3, dial.y + 2, 6, 1.5), Color("e0573e") if striking else Color("7fd4c1"))
	draw_circle(dial, 9, Color(Color("e0573e") if striking else Color("7fd4c1"), 0.12))
	# Hose from the tank top into the clamp arm.
	draw_polyline(PackedVector2Array([Vector2(-f * 1, -41), Vector2(f * 5, -46), Vector2(f * 13, -43), Vector2(f * 16, -34)]), hose, 2.5)
	# Clamp arm: hydraulic boom and a two-jaw pipe clamp. It cocks back during the wind-up and lunges on the strike.
	var shoulder: Vector2 = Vector2(f * 15, -30)
	var elbow: Vector2 = Vector2(f * 21, -24)
	var clamp: Vector2 = Vector2(f * 25, -18)
	if anim > 0.0:
		elbow = Vector2(f * 24, -30); clamp = Vector2(f * 36, -30)
	elif striking:
		elbow = Vector2(f * 17, -36); clamp = Vector2(f * 23, -40)
	draw_line(shoulder, elbow, steel, 5)
	draw_line(shoulder + Vector2(0, -2), elbow + Vector2(0, -2), Color("a9a99a") if hurt <= 0.0 else steel, 1.5)
	draw_line(elbow, clamp, dark, 4)
	draw_circle(elbow, 2.5, steel.lightened(0.15))
	var jaw: float = 1.0 if anim > 0.0 else 4.0
	draw_line(clamp, clamp + Vector2(f * 7, -jaw), steel.lightened(0.1), 3)
	draw_line(clamp, clamp + Vector2(f * 7, jaw), steel.lightened(0.1), 3)
	# Health bar above the gauge, and the same yellow "!" as the security bots.
	draw_rect(Rect2(-14, -63, 28, 3), Color("322c2a"))
	draw_rect(Rect2(-14, -63, 28.0 * health / float(MAX_HEALTH), 3), Color("dc8268"))
	if striking:
		draw_string(ThemeDB.fallback_font, Vector2(-3, -68), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffdb77"))
	if hurt > 0.0:
		for i in range(4):
			var angle: float = i * 1.6 + hurt * 50.0
			var from: Vector2 = Vector2(0, -31) + Vector2(cos(angle), sin(angle)) * 12.0
			draw_line(from, from + Vector2(cos(angle), sin(angle)) * 6.0, Color("ffdb77"), 1.5)
