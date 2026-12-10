extends CharacterBody2D
## Team-demo silhouette, with added combat arms. Hostile "guard" role draws as an AI security bot.
## Civilians with a `look` (Level 3 survivors) draw in a forest outfit instead of the phone-civilian figure.
var role: String = "player"
var facing: float = 1.0
var phase: float = 0.0
var anim: float = 0.0
var health: int = 3
var guard_id: String = ""
var home_x: float = 0.0
var patrol: float = 1.0
var cooldown: float = 0.8
var windup: float = 0.0
var hurt: float = 0.0
var blocking: bool = false
var armed: bool = false
var flash: float = 0.0
var mutter: float = 0.0
## Level 2 survivors only: E would talk to this person right now.
var focused: bool = false
## Level 3 survivors only: which forest outfit to draw ("ranger", "crew", "forestry", "evacuee", "technician").
## Level 4 uses "dad" (meta "headset": still wearing OMNI's headset; meta "typing": working the console).
## Empty for everyone else, so Level 1 residents and Level 2 survivors keep the phone-civilian look.
var look: String = ""
## Player only. What is in hand ("fists", "pistol", "smg"), the current attack pose
## ("jab", "cross", "upper", "power", "slam", "throw"; empty for none) and how long that pose lasts.
var held: String = "fists"
var pose: String = ""
var anim_len: float = 0.15
## Player only: worn gear ("cap"/"goggles"/"hardhat"/"ranger"/"headband", "hoodie"/"fisher"/"vest"/"riot",
## "sneakers"/"dash"/"spring"), jacket color, scarf color (alpha 0 = no scarf) and effect timers.
var hat: String = "cap"
var outfit: String = "hoodie"
var boots: String = "sneakers"
var coat_color: Color = Color("9c8f74")
var scarf: Color = Color(0, 0, 0, 0)
## 0-1 while holding J for a power attack; power-up glow after an upgrade; dodge-roll time left.
var charge: float = 0.0
var aura: float = 0.0
var aura_color: Color = Color("7fd4c1")
var roll: float = 0.0
var slamming: bool = false
var style_clock: float = 0.0
## Level 4: the player is crouching (hold S): bent legs and a lower body, harder to see and under high beams.
var crouch: bool = false

func _ready() -> void:
	collision_layer = 2 if role == "player" else (4 if role == "guard" else 0)
	collision_mask = 1
	floor_snap_length = 6.0
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = Vector2(20, 44)
	shape.shape = rectangle
	shape.position.y = -22
	add_child(shape)

func animate(delta: float) -> void:
	if absf(velocity.x) > 1.0:
		phase += delta * (10.0 if role != "civilian" else 6.0)
	anim = maxf(0.0, anim - delta)
	hurt = maxf(0.0, hurt - delta)
	flash = maxf(0.0, flash - delta)
	mutter = maxf(0.0, mutter - delta)
	aura = maxf(0.0, aura - delta)
	style_clock += delta
	if anim <= 0.0 and not slamming:
		pose = ""
	queue_redraw()

func _draw() -> void:
	var coat: Color = Color("9c8f74")
	if role == "civilian":
		coat = Color("6f6a5e")
	elif role == "guard":
		coat = Color("7b878c")
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.32))
	draw_circle(Vector2.ZERO, 12, Color(0,0,0,0.25))
	draw_set_transform(Vector2.ZERO)
	if hurt > 0.0 and int(hurt * 15) % 2 == 0:
		modulate.a = 0.5
	else:
		modulate.a = 1.0
	var swing: float = sin(phase) * 3.0 if absf(velocity.x) > 1.0 else 0.0
	if not is_on_floor() and not has_meta("preview"):
		swing = 4.0
	if role == "civilian" and look != "":
		_draw_survivor()
		if focused:
			_draw_focus_cap()
		return
	if role == "player":
		_draw_player(swing)
		return
	if role == "guard":
		_draw_bot(swing, coat)
	else:
		draw_rect(Rect2(-6-swing, -16, 5, 15), Color("3c4247"))
		draw_rect(Rect2(1+swing, -16, 5, 15), Color("3c4247"))
		draw_rect(Rect2(-7-swing, -3, 7, 3), Color("252b2c"))
		draw_rect(Rect2(1+swing, -3, 7, 3), Color("252b2c"))
		draw_rect(Rect2(-8,-32,16,18), coat)
		draw_circle(Vector2(facing * (2.0 if role == "civilian" else 0.0),-38), 8, Color("d9cdb2") if role != "civilian" else Color("8d8778"))
		draw_rect(Rect2(-8-facing*2,-45,16,6), Color("2f3a3d"))
		if role != "civilian":
			draw_rect(Rect2(facing*4-1,-39,2,2), Color("262d2c"))
			draw_line(Vector2(0,-30),Vector2(0,-16),coat.darkened(0.3),1)
	if role == "civilian":
		draw_line(Vector2(facing*5,-27),Vector2(facing*10,-24),coat,4)
		draw_rect(Rect2(facing*10-2,-31,5,8),Color("bfe9dd"))
		draw_circle(Vector2(facing*6,-32),10,Color(0.7,0.95,0.85,0.13))
		if mutter > 0:
			draw_string(ThemeDB.fallback_font,Vector2(-18,-54),"one sec…",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("d3cbbb"))
		if focused:
			# Same key cap as the Level 2 clue and door markers.
			var ink: Color = Color("e5d2a8")
			draw_rect(Rect2(-7,-69,14,14),Color(0.1,0.11,0.11,0.85))
			draw_rect(Rect2(-7,-69,14,14),ink,false,1)
			draw_string(ThemeDB.fallback_font,Vector2(-4,-57.5),"E",HORIZONTAL_ALIGNMENT_LEFT,-1,11,ink)
		return
	var hand: Vector2 = Vector2(facing*10,-19)
	var elbow: Vector2 = Vector2(facing*11,-25)
	if anim > 0.0:
		hand = Vector2(facing*31,-28)
		elbow = Vector2(facing*17,-28)
	elif blocking:
		hand = Vector2(facing*12,-39)
		elbow = Vector2(facing*15,-25)
	elif armed:
		hand = Vector2(facing*20,-29)
		elbow = Vector2(facing*12,-28)
	draw_line(Vector2(facing*5,-29),elbow,coat,5)
	draw_line(elbow,hand,coat,4)
	draw_circle(hand,3,Color("2b3236") if role == "guard" else Color("d9cdb2"))
	if blocking:
		draw_line(Vector2(-facing*4,-29),Vector2(facing*6,-37),coat.lightened(0.2),4)
		draw_arc(Vector2(0,-26),20,-1.3 if facing>0 else 1.84,1.3 if facing>0 else 4.44,12,Color("9bd8c6"),2)
	if armed and not blocking and anim <= 0.0:
		draw_line(hand,hand+Vector2(facing*12,0),Color("c2c4b9"),4)
		draw_line(hand,hand+Vector2(-facing*1,5),Color("353a3a"),3)
		if flash > 0.0:
			var muzzle: Vector2 = hand+Vector2(facing*16,0)
			draw_circle(muzzle,11,Color(1.0,0.86,0.47,0.25))
			draw_line(muzzle,muzzle+Vector2(facing*14,0),Color("fff1c4"),2)
			draw_line(muzzle,muzzle+Vector2(facing*8,-6),Color("ffdb77"),1.5)
			draw_line(muzzle,muzzle+Vector2(facing*8,6),Color("ffdb77"),1.5)
			draw_circle(muzzle,5,Color("ffdb77"))

func _draw_focus_cap() -> void:
	# Same key cap as the Level 2 survivors and clue markers: E will talk to this person.
	var ink: Color = Color("e5d2a8")
	draw_rect(Rect2(-7,-69,14,14),Color(0.1,0.11,0.11,0.85))
	draw_rect(Rect2(-7,-69,14,14),ink,false,1)
	draw_string(ThemeDB.fallback_font,Vector2(-4,-57.5),"E",HORIZONTAL_ALIGNMENT_LEFT,-1,11,ink)

func _semicircle(center: Vector2, radius: float) -> PackedVector2Array:
	# Upper half-disc, for helmets and hard hats.
	var points: PackedVector2Array = PackedVector2Array()
	for i in range(9):
		var a: float = PI + PI * i / 8.0
		points.append(center + Vector2(cos(a), sin(a)) * radius)
	return points

func _draw_survivor() -> void:
	# Level 3 survivors: people from the fire response in what they were wearing when it failed. Same footprint
	# as every other person; no phone. Everyone carries some soot.
	var f: float = facing
	var skin: Color = Color("c9b79a")
	var soot: Color = Color(0.07, 0.05, 0.04, 0.55)
	var boots: Color = Color("2a2420")
	var coat: Color = Color("6a6f78")
	var legs: Color = Color("3a3a34")
	match look:
		"ranger": coat = Color("5b6b45"); legs = Color("4a4234")
		"crew": coat = Color("b8a46a"); legs = Color("a39260")
		"forestry": coat = Color("4a4f52"); legs = Color("3d3a33")
		"technician": coat = Color("34465c"); legs = Color("34465c")
		"dad": coat = Color("7a746a"); legs = Color("3a3a40"); skin = Color("c4b49a")
	# Standing still, weight on one leg.
	draw_rect(Rect2(-6, -16, 5, 15), legs)
	draw_rect(Rect2(1, -16, 5, 15), legs)
	draw_rect(Rect2(-7, -3, 7, 3), boots)
	draw_rect(Rect2(1, -3, 8, 3), boots)
	if look == "evacuee":
		# Backpack on the far side, drawn behind the body.
		draw_rect(Rect2(-f * 8 - 5, -31, 10, 14), Color("6b3a3a"))
		draw_rect(Rect2(-f * 8 - 5, -31, 10, 3), Color("8a4a4a"))
	draw_rect(Rect2(-8, -32, 16, 18), coat)
	match look:
		"ranger":
			# Pocket flaps, a gold badge and a radio on the shoulder.
			draw_rect(Rect2(-6, -29, 5, 3), coat.darkened(0.25))
			draw_rect(Rect2(1, -29, 5, 3), coat.darkened(0.25))
			draw_circle(Vector2(-f * 4, -24), 1.8, Color("d8b04a"))
			draw_rect(Rect2(f * 4 - 2, -34, 4, 6), Color("2b2725"))
			draw_line(Vector2(f * 5, -34), Vector2(f * 6, -40), Color("2b2725"), 1)
			draw_rect(Rect2(-8, -17, 16, 2), Color("3a2c22"))
		"crew":
			# Turnout coat with reflective bands on body and legs.
			for y in [-27.0, -20.0]:
				draw_rect(Rect2(-8, y, 16, 2), Color("e8e4c8"))
			draw_rect(Rect2(-6, -9, 5, 2), Color("e8e4c8"))
			draw_rect(Rect2(1, -9, 5, 2), Color("e8e4c8"))
		"forestry":
			# Orange hi-vis vest over a grey shirt.
			draw_rect(Rect2(-7, -32, 14, 16), Color("e0702a"))
			draw_rect(Rect2(-7, -26, 14, 2), Color("dcdcd0"))
			draw_rect(Rect2(-2, -32, 4, 16), Color(0.3, 0.3, 0.3, 0.25))
		"technician":
			# Coveralls with a name patch and a utility belt.
			draw_rect(Rect2(-f * 6 - 2, -29, 5, 3), Color("c9c0a6"))
			draw_rect(Rect2(-8, -18, 16, 2), Color("1f2a38"))
		"dad":
			# A grey cardigan over a pale shirt, and the badge: D. MORENO.
			draw_rect(Rect2(-3, -32, 6, 18), Color("c9c4b8"))
			draw_line(Vector2(-3, -32), Vector2(-3, -14), coat.darkened(0.25), 1)
			draw_line(Vector2(3, -32), Vector2(3, -14), coat.darkened(0.25), 1)
			draw_rect(Rect2(f * 4 - 3, -28, 6, 4), Color("f4efe0"))
			draw_rect(Rect2(f * 4 - 3, -28, 6, 1), Color("b8322a"))
	# Soot streaks on the clothes (forest survivors only).
	if look != "dad":
		draw_circle(Vector2(-3, -21), 2.5, soot)
		draw_circle(Vector2(4, -27), 1.8, soot)
	# Head.
	draw_circle(Vector2(f * 1.0, -38), 7.5, skin)
	if look != "dad":
		draw_circle(Vector2(f * 3.5, -36), 1.8, soot)
	draw_rect(Rect2(f * 4 - 1, -39, 2, 2), Color("262d2c"))
	match look:
		"ranger":
			# Flat-brimmed ranger hat with a pinched crown.
			draw_rect(Rect2(-12, -44, 24, 2.5), Color("8a7350"))
			draw_colored_polygon(PackedVector2Array([Vector2(-6, -44), Vector2(-5, -50), Vector2(0, -48), Vector2(5, -50), Vector2(6, -44)]), Color("8a7350"))
			draw_rect(Rect2(-6, -45.5, 12, 1.5), Color("3a2c22"))
		"crew":
			# Red helmet with a long rear brim.
			draw_colored_polygon(_semicircle(Vector2(f, -41), 8.5), Color("b8322a"))
			draw_rect(Rect2(-10, -41, 20, 2), Color("8a2620"))
			draw_rect(Rect2(-f * 13 - 3, -40, 6, 2), Color("8a2620"))
			draw_circle(Vector2(f * 5, -45), 1.5, Color("e3c45a"))
		"forestry":
			# White hard hat with a peak.
			draw_colored_polygon(_semicircle(Vector2(f, -41), 8.0), Color("e6e0d2"))
			draw_rect(Rect2(f * 4 - 4, -41, 10, 2), Color("cfc8b8"))
			draw_rect(Rect2(-3, -46, 4, 3), Color(0.55, 0.5, 0.4, 0.6))
		"evacuee":
			# Hair, a head bandage with a spot of blood, and a foil blanket over the shoulders.
			draw_colored_polygon(_semicircle(Vector2(f, -40), 7.5), Color("3a2c22"))
			draw_rect(Rect2(-7, -42, 15, 2.5), Color("e8e4dc"))
			draw_circle(Vector2(-f * 3, -41), 1.2, Color("a03a2e"))
			draw_colored_polygon(PackedVector2Array([Vector2(-10, -31), Vector2(10, -31), Vector2(12, -15), Vector2(-12, -15)]), Color(0.86, 0.72, 0.38, 0.85))
			draw_line(Vector2(-9, -28), Vector2(-6, -17), Color(1.0, 0.92, 0.7, 0.6), 1)
			draw_line(Vector2(5, -29), Vector2(8, -18), Color(1.0, 0.92, 0.7, 0.6), 1)
		"dad":
			# Greying hair, a thin beard, and (until you lift it off) OMNI's headset.
			draw_colored_polygon(_semicircle(Vector2(f, -40), 7.5), Color("6a625a"))
			draw_colored_polygon(PackedVector2Array([Vector2(-5 + f * 2, -36), Vector2(5 + f * 2, -36), Vector2(4 + f * 2, -31), Vector2(f * 2, -29.5), Vector2(-4 + f * 2, -31)]), Color("5a524a"))
			if has_meta("headset"):
				draw_arc(Vector2(f, -40), 9, PI, TAU, 10, Color("1f2224"), 2)
				draw_rect(Rect2(-f * 8 - 2.5, -42, 5, 7), Color("1f2224"))
				draw_circle(Vector2(-f * 8, -38.5), 3.8, Color(0.5, 0.85, 0.8, 0.35 + 0.25 * sin(style_clock * 3.0)))
		"technician":
			# Hair and a headset slung around the neck, cable cut.
			draw_colored_polygon(_semicircle(Vector2(f, -40), 7.5), Color("2a221c"))
			draw_arc(Vector2(0, -32), 6, 0.2, PI - 0.2, 8, Color("1f2224"), 2)
			draw_circle(Vector2(-6, -31), 2, Color("1f2224"))
			draw_line(Vector2(6, -31), Vector2(8, -26), Color("1f2224"), 1)
	# Arm: the crew and evacuee hold theirs close; the technician holds a tablet; the ranger rests a hand on the radio.
	var hand: Vector2 = Vector2(f * 9, -19)
	var elbow: Vector2 = Vector2(f * 10, -25)
	if look == "technician":
		hand = Vector2(f * 12, -25); elbow = Vector2(f * 11, -22)
	elif look == "ranger":
		hand = Vector2(f * 5, -32); elbow = Vector2(f * 10, -26)
	elif look == "dad" and has_meta("typing"):
		hand = Vector2(f * 15, -26 + sin(style_clock * 22.0) * 1.5); elbow = Vector2(f * 10, -24)
	var sleeve: Color = coat if look != "evacuee" else Color(0.86, 0.72, 0.38)
	draw_line(Vector2(f * 5, -29), elbow, sleeve, 4)
	draw_line(elbow, hand, sleeve, 3.5)
	draw_circle(hand, 2.6, skin if look != "crew" else Color("4a3a2c"))
	if look == "technician":
		draw_rect(Rect2(hand.x + (0 if f > 0 else -10), -30, 10, 8), Color("1f2224"))
		draw_rect(Rect2(hand.x + (1 if f > 0 else -9), -29, 8, 6), Color(0.45, 0.65, 0.8, 0.8))

func _draw_bot(swing: float, plate: Color) -> void:
	# Same footprint as the human silhouette, so collision and hit ranges read the same.
	var dark: Color = Color("2b3236")
	var glow: Color = Color("e0573e") if windup > 0.12 else Color("7fd4c1")
	if hurt > 0.0:
		# Solid white hit flash, stronger than the shared transparency flicker.
		plate = Color("f4efe0"); dark = Color("cfc6b0"); glow = Color("ffffff")
	# Piston legs with knee joints and wide feet.
	draw_rect(Rect2(-6-swing, -16, 4, 14), dark)
	draw_rect(Rect2(2+swing, -16, 4, 14), dark)
	draw_circle(Vector2(-4-swing, -9), 2.5, plate.darkened(0.2))
	draw_circle(Vector2(4+swing, -9), 2.5, plate.darkened(0.2))
	draw_rect(Rect2(-8-swing, -3, 8, 3), Color("1e2326"))
	draw_rect(Rect2(1+swing, -3, 8, 3), Color("1e2326"))
	# Chassis with an inset panel and status light.
	draw_rect(Rect2(-9, -34, 18, 19), plate)
	draw_rect(Rect2(-9, -34, 18, 19), plate.darkened(0.35), false, 1)
	draw_rect(Rect2(-6, -31, 12, 9), dark)
	draw_circle(Vector2(0, -26.5), 2, glow)
	draw_rect(Rect2(-6, -19, 12, 2), plate.darkened(0.3))
	# Neck, head and visor with a single eye facing the direction of travel.
	draw_rect(Rect2(-2, -37, 4, 3), dark)
	draw_rect(Rect2(-8, -48, 16, 11), plate.lightened(0.08))
	draw_rect(Rect2(-6+facing*2, -45, 12, 5), Color("161b1d"))
	draw_rect(Rect2(facing*4-2, -44, 4, 3), glow)
	draw_circle(Vector2(facing*4, -42.5), 4, Color(glow, 0.18))
	# Antenna behind the head.
	draw_line(Vector2(-facing*5, -48), Vector2(-facing*5, -54), dark, 1)
	draw_circle(Vector2(-facing*5, -54), 1.5, glow)
	# Health bar and attack warning, unchanged positions.
	draw_rect(Rect2(-14,-59,28,3), Color("322c2a"))
	draw_rect(Rect2(-14,-59,28 * health/5.0,3), Color("dc8268"))
	if windup > 0.12:
		draw_string(ThemeDB.fallback_font,Vector2(-3,-65),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("ffdb77"))
	elif has_meta("unaware") and float(get_meta("suspect", 0.0)) > 0.05:
		# Level 4 patrol bot that has half-noticed something.
		draw_string(ThemeDB.fallback_font,Vector2(-4,-65),"?",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color(1.0, 0.86, 0.47, 0.5 + 0.5 * float(get_meta("suspect", 0.0))))
	if hurt > 0.0:
		for i in range(4):
			var angle: float = i * 1.6 + hurt * 50.0
			var from: Vector2 = Vector2(0,-28) + Vector2(cos(angle),sin(angle)) * 10.0
			draw_line(from,from+Vector2(cos(angle),sin(angle))*6.0,Color("ffdb77"),1.5)

# ---------- Player: gear, weapons and attack poses ----------

func _draw_player(swing: float) -> void:
	var f: float = facing
	var coat: Color = coat_color
	var skin: Color = Color("d9cdb2")
	if aura > 0.0:
		# Power-up glow after an upgrade or a new find: a soft halo with sparks rising through it.
		var a: float = clampf(aura, 0.0, 1.0)
		draw_circle(Vector2(0, -24), 30.0 + 4.0 * sin(style_clock * 10.0), Color(aura_color, 0.16 * a))
		for i in range(6):
			var age: float = fmod(style_clock * 1.4 + i / 6.0, 1.0)
			var px: float = sin(i * 2.3 + style_clock) * 16.0
			draw_circle(Vector2(px, -4 - age * 54.0), 2.0 * (1.0 - age) + 0.5, Color(aura_color.lightened(0.3), a * (1.0 - age)))
	if roll > 0.0:
		_draw_roll(coat, skin)
		return
	# Legs and footwear.
	var shoe: Color = Color("252b2c")
	if boots == "dash": shoe = Color("2f8f84")
	elif boots == "spring": shoe = Color("5d6264")
	elif boots == "softsole": shoe = Color("6b5a48")
	if crouch:
		# Knees bent, body low: everything above the legs is drawn 11 px lower.
		for k in [-1.0, 1.0]:
			var hip: Vector2 = Vector2(k * 3.0 + swing * k * 0.5, -5)
			var knee: Vector2 = Vector2(f * 8.0 + k * 2.0, -9)
			var ankle: Vector2 = Vector2(k * 4.0 - f * 1.0 + swing * k * 0.5, -2)
			draw_line(hip, knee, Color("3c4247"), 5)
			draw_line(knee, ankle, Color("3c4247"), 5)
			draw_rect(Rect2(ankle.x - 3 + f * 1.5, -3, 7, 3), shoe)
		if boots == "softsole":
			draw_line(Vector2(-6, 0), Vector2(8, 0), Color("c9b48a"), 1.5)
		draw_set_transform(Vector2(f * 2.0, 11))
		_draw_player_body(f, coat, skin)
		draw_set_transform(Vector2.ZERO)
		return
	var lift: float = 0.0
	if pose == "slam" and slamming: lift = -3.0
	draw_rect(Rect2(-6-swing, -16+lift, 5, 15), Color("3c4247"))
	draw_rect(Rect2(1+swing, -16+lift, 5, 15), Color("3c4247"))
	draw_rect(Rect2(-7-swing, -3+lift, 7, 3), shoe)
	draw_rect(Rect2(1+swing, -3+lift, 8, 3), shoe)
	if boots == "dash":
		draw_line(Vector2(-6-swing, -2+lift), Vector2(-1-swing, -2+lift), Color("f4efe0"), 1)
		draw_line(Vector2(2+swing, -2+lift), Vector2(7+swing, -2+lift), Color("f4efe0"), 1)
	elif boots == "spring":
		for x in [-4.0-swing, 4.0+swing]:
			draw_arc(Vector2(x, 1+lift), 3, 0, PI, 6, Color("d8d0b9"), 1)
	elif boots == "softsole":
		draw_line(Vector2(-7-swing, -0.5+lift), Vector2(0-swing, -0.5+lift), Color("c9b48a"), 1.5)
		draw_line(Vector2(1+swing, -0.5+lift), Vector2(9+swing, -0.5+lift), Color("c9b48a"), 1.5)
	_draw_player_body(f, coat, skin)

func _draw_player_body(f: float, coat: Color, skin: Color) -> void:
	# Scarf tail streams behind the body, longer while moving.
	if scarf.a > 0.0:
		var flow: float = 1.0 if absf(velocity.x) > 1.0 or not is_on_floor() else 0.4
		var tail: PackedVector2Array = PackedVector2Array()
		for i in range(5):
			var k: float = i / 4.0
			tail.append(Vector2(-f * (4 + k * 16 * flow), -31 + k * 6 + sin(style_clock * 12.0 + k * 3.0) * 2.0 * k * flow))
		draw_polyline(tail, scarf, 4)
	# Body, by outfit; the jacket color applies to all of them.
	draw_rect(Rect2(-8,-32,16,18), coat)
	draw_line(Vector2(0,-30),Vector2(0,-16),coat.darkened(0.3),1)
	match outfit:
		"hoodie":
			draw_rect(Rect2(-f*9-2,-34,6,7), coat.darkened(0.18))
			draw_rect(Rect2(-5,-22,10,4), coat.darkened(0.12))
		"fisher":
			draw_rect(Rect2(-8,-25,16,2), Color("e8e4c8"))
			draw_rect(Rect2(-8,-19,16,2), Color("e8e4c8"))
			draw_rect(Rect2(-8,-34,16,3), coat.lightened(0.15))
		"vest":
			draw_rect(Rect2(-8,-31,6,16), Color("34465c"))
			draw_rect(Rect2(2,-31,6,16), Color("34465c"))
			var spark: Color = Color(0.75, 0.92, 1.0, 0.5 + 0.5 * sin(style_clock * 14.0))
			draw_polyline(PackedVector2Array([Vector2(-6,-28),Vector2(-4,-24),Vector2(-6,-21),Vector2(-4,-17)]), spark, 1)
			draw_polyline(PackedVector2Array([Vector2(5,-28),Vector2(7,-24),Vector2(5,-21),Vector2(7,-17)]), spark, 1)
		"riot":
			# Riot Plate: a dark chest plate with a bright rim and shoulder guards.
			draw_rect(Rect2(-8,-31,16,13), Color("3b4248"))
			draw_rect(Rect2(-8,-31,16,2), Color("8a949c"))
			draw_rect(Rect2(-6,-26,12,1.5), Color("8a949c"))
			draw_rect(Rect2(-10,-33,6,5), Color("4d565d"))
			draw_rect(Rect2(4,-33,6,5), Color("4d565d"))
	if scarf.a > 0.0:
		draw_rect(Rect2(-8,-34,16,4), scarf)
	# Head and hat.
	draw_circle(Vector2(0,-38), 8, skin)
	draw_rect(Rect2(f*4-1,-39,2,2), Color("262d2c"))
	match hat:
		"cap":
			draw_rect(Rect2(-8-f*2,-45,16,6), Color("2f3a3d"))
		"goggles":
			draw_rect(Rect2(-8-f*2,-46,16,5), Color("3a2c22"))
			draw_rect(Rect2(-8,-42,16,2), Color("3a2c22"))
			draw_circle(Vector2(f*4,-41), 3.2, Color("2b3236"))
			draw_circle(Vector2(f*4,-41), 2.2, Color(0.5, 0.83, 0.76, 0.75 + 0.25 * sin(style_clock * 5.0)))
		"hardhat":
			draw_colored_polygon(_semicircle(Vector2(0,-42), 9.0), Color("e8b830"))
			draw_rect(Rect2(-10+f*2,-43,20,2.5), Color("c89a20"))
		"headband":
			# Champion's Headband: a red band with two tails that stream behind you.
			draw_rect(Rect2(-8,-44,16,3.5), Color("c0392b"))
			draw_rect(Rect2(-2,-44,4,3.5), Color("e8e4c8"))
			var sway: float = sin(style_clock * 10.0) * 1.5
			draw_line(Vector2(-f*7,-43), Vector2(-f*15,-40+sway), Color("c0392b"), 2.5)
			draw_line(Vector2(-f*7,-42), Vector2(-f*13,-36-sway), Color("a83030"), 2.0)
		"ranger":
			draw_rect(Rect2(-12,-44,24,2.5), Color("8a7350"))
			draw_colored_polygon(PackedVector2Array([Vector2(-6,-44),Vector2(-5,-50),Vector2(0,-48),Vector2(5,-50),Vector2(6,-44)]), Color("8a7350"))
			draw_rect(Rect2(-6,-45.5,12,1.5), Color("3a2c22"))
	_draw_player_arm(coat, skin)

func _draw_roll(coat: Color, skin: Color) -> void:
	# A tucked ball turning in the roll direction; legs and arms are hidden inside it.
	var spin: float = (1.0 - roll / 0.34) * TAU * facing
	var c: Vector2 = Vector2(0, -12)
	draw_circle(c, 12, coat)
	draw_arc(c, 12, spin, spin + 2.2, 10, coat.darkened(0.3), 3)
	draw_circle(c + Vector2(cos(spin), sin(spin)) * 6.0, 5, skin)
	draw_circle(c + Vector2(cos(spin + PI), sin(spin + PI)) * 5.0, 4, Color("3c4247"))
	if scarf.a > 0.0:
		draw_arc(c, 13, spin + PI, spin + PI + 1.2, 8, scarf, 3)

func _draw_player_arm(coat: Color, skin: Color) -> void:
	var f: float = facing
	var shoulder: Vector2 = Vector2(f*5,-29)
	var hand: Vector2 = Vector2(f*10,-19)
	var elbow: Vector2 = Vector2(f*11,-25)
	var k: float = 1.0 - clampf(anim / maxf(anim_len, 0.01), 0.0, 1.0)
	if anim > 0.0 or (pose == "slam" and slamming):
		match pose:
			"cross":
				hand = Vector2(f*33,-32); elbow = Vector2(f*18,-31)
				# Back arm stays up on guard.
				draw_line(Vector2(-f*3,-29), Vector2(f*6,-36), coat.darkened(0.2), 4)
			"upper":
				hand = Vector2(f*18,-50); elbow = Vector2(f*16,-32)
			"power":
				hand = Vector2(f*36,-29); elbow = Vector2(f*20,-29)
			"slam":
				hand = Vector2(f*6,-54) if slamming else Vector2(f*18,-4)
				elbow = Vector2(f*8,-42) if slamming else Vector2(f*12,-16)
			"throw":
				hand = Vector2(f*18,-46); elbow = Vector2(f*12,-36)
			_:
				hand = Vector2(f*31,-28); elbow = Vector2(f*17,-28)
	elif blocking:
		hand = Vector2(f*12,-39); elbow = Vector2(f*15,-25)
	elif charge > 0.0:
		hand = Vector2(-f*2,-26); elbow = Vector2(f*2,-22)
	elif held == "pistol":
		hand = Vector2(f*20,-29); elbow = Vector2(f*12,-28)
	elif held == "smg":
		hand = Vector2(f*16,-26); elbow = Vector2(f*9,-24)
	draw_line(shoulder,elbow,coat,5)
	draw_line(elbow,hand,coat,4)
	var glove: Color = skin
	if held == "fists" and get_meta("knuckles", 0) >= 3: glove = Color("6fb8d8")
	elif held == "fists" and get_meta("knuckles", 0) >= 2: glove = Color("a9a49a")
	draw_circle(hand,3.2 if held == "fists" else 3.0,glove)
	if charge > 0.0:
		var c: float = clampf(charge, 0.0, 1.0)
		draw_circle(hand, 4.0 + 9.0 * c, Color(1.0, 0.85, 0.45, 0.18 + 0.25 * c))
		if c >= 1.0:
			draw_arc(hand, 13.0 + 2.0 * sin(style_clock * 30.0), 0, TAU, 16, Color("fff1c4"), 1.5)
	if blocking:
		draw_line(Vector2(-f*4,-29),Vector2(f*6,-37),coat.lightened(0.2),4)
		draw_arc(Vector2(0,-26),20,-1.3 if f>0 else 1.84,1.3 if f>0 else 4.44,12,Color("9bd8c6"),2)
		return
	if pose == "power" and anim > 0.0 and held == "fists":
		draw_circle(hand, 9, Color(1.0, 0.86, 0.47, 0.35))
	if held == "pistol" and anim <= 0.0:
		draw_line(hand,hand+Vector2(f*12,0),Color("c2c4b9"),4)
		draw_line(hand,hand+Vector2(-f*1,5),Color("353a3a"),3)
		if flash > 0.0:
			_muzzle(hand+Vector2(f*16,0))
	elif held == "smg" and anim <= 0.0:
		# SMG Conversion: longer slide and barrel, a drum magazine under it and a folding stock behind.
		var g: Color = Color("353a3a")
		draw_line(hand+Vector2(-f*4,-2),hand+Vector2(f*18,-2),Color("8a8f86"),5)
		draw_line(hand+Vector2(-f*4,-4),hand+Vector2(f*16,-4),Color("c2c4b9"),1.5)
		draw_line(hand+Vector2(f*18,-2),hand+Vector2(f*24,-2),g,2.5)
		draw_circle(hand+Vector2(f*7,4),4.2,Color("5d6660"))
		draw_circle(hand+Vector2(f*7,4),1.6,g)
		draw_line(hand+Vector2(0,0),hand+Vector2(-f*1,6),g,3)
		draw_line(hand+Vector2(-f*4,-3),hand+Vector2(-f*11,1),g,1.5)
		draw_line(hand+Vector2(-f*11,1),hand+Vector2(-f*11,-4),g,1.5)
		if flash > 0.0:
			_muzzle(hand+Vector2(f*27,-2))

func _muzzle(muzzle: Vector2) -> void:
	var f: float = facing
	draw_circle(muzzle,11,Color(1.0,0.86,0.47,0.25))
	draw_line(muzzle,muzzle+Vector2(f*14,0),Color("fff1c4"),2)
	draw_line(muzzle,muzzle+Vector2(f*8,-6),Color("ffdb77"),1.5)
	draw_line(muzzle,muzzle+Vector2(f*8,6),Color("ffdb77"),1.5)
	draw_circle(muzzle,5,Color("ffdb77"))
