extends Node2D
const Icons = preload("res://scripts/icons.gd")
var kind: String = "clue"
var amount: int = 0
var tag: String = ""
var read_already: bool = false
var alert: float = 0.0
var direction: float = 1.0
var left: float = 0.0
var right: float = 0.0
var phase: float = 0.0
var health: int = 2
var hurt: float = 0.0
var alarm: float = 0.0
var destroyed: bool = false
var speed: float = 0.0
var hit_cd: float = 0.0
var braking: bool = false
## Level 2 only: this marker is what E will use right now, so it shows a small key cap.
var focused: bool = false
## Level 2 drones only: a dark outline and nav lights so they read against the seabed sky.
var outlined: bool = false
## Weapon, gear and cache pickups: which icon to draw (see icons.gd) and the name shown above it.
var item: String = ""
var label_text: String = ""

func _draw() -> void:
	var mint: Color = Color("7fd4c1")
	var amber: Color = Color("c2a15e")
	if kind == "clue" or kind == "door" or kind == "gate" or kind == "bench" or kind == "valve":
		if read_already:
			# For a Level 3 valve station, "read" means restored: a green check.
			draw_string(ThemeDB.fallback_font,Vector2(-4,-17),"✓",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("6fe0a0") if kind == "valve" else mint)
		else:
			# Doors are amber, the crafting bench uses the AI Parts blue, Level 3 valve stations a hot orange,
			# clues and the far side are mint.
			var color: Color = amber if kind == "door" else (Color("9fc8e8") if kind == "bench" else (Color("ff8a3a") if kind == "valve" else mint))
			draw_circle(Vector2.ZERO,15+sin(phase*3)*2,Color(color,0.13))
			draw_arc(Vector2.ZERO,10,-PI,PI,24,Color(color,0.65),1)
		if focused:
			_draw_key_cap(Vector2(0,-36))
		if alert > 0.0 and kind == "clue":
			# Scout found this one: a bouncing paw print over the clue.
			var hop: float = absf(sin(phase * 6.0)) * 6.0
			_draw_paw(Vector2(0, -44 - hop), Color(1.0, 0.86, 0.47, minf(1.0, alert)))
		return
	if kind in ["gear", "weapon", "emp", "parts", "dogear", "cache_med"]:
		var bob: float = sin(phase * 3.0 + position.x) * 2.0
		var glow: Color = Color("9fc8e8") if kind in ["emp", "parts"] else (Color("ffdb77") if kind == "weapon" else Color("7fd4c1"))
		draw_circle(Vector2(0, -4), 17 + sin(phase * 4.0) * 2.0, Color(glow, 0.14))
		draw_arc(Vector2(0, -4), 13, 0, TAU, 24, Color(glow, 0.5), 1)
		Icons.draw(self, item, Vector2(0, -4 + bob), 1.25)
		var text: String = label_text if label_text != "" else item.to_upper()
		var width: float = ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(ThemeDB.fallback_font, Vector2(-width / 2.0, -26), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("e3d8bb"))
		return
	if kind == "ammo" or kind == "gun" or kind == "med":
		draw_circle(Vector2.ZERO,18,Color(0.8,0.75,0.45,0.10))
		draw_rect(Rect2(-12,-10,24,20),Color("303b36"))
		draw_rect(Rect2(-12,-10,24,20),amber,false,1)
		if kind == "gun":
			draw_rect(Rect2(-8,-4,17,4),Color("c5c9c3"))
			draw_rect(Rect2(-7,0,4,6),Color("899991"))
		elif kind == "med":
			draw_rect(Rect2(-2,-6,4,12),mint)
			draw_rect(Rect2(-6,-2,12,4),mint)
		else:
			for x in [-7,-1,5]:
				draw_rect(Rect2(x,-5,3,10),Color("dfbd6f"))
		var label: String = "PISTOL · E" if kind == "gun" else ("MEDKIT" if kind == "med" else "+%d AMMO" % amount)
		draw_string(ThemeDB.fallback_font,Vector2(-25,-19),label,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("e3d8bb"))
		return
	if kind == "car":
		_draw_car(Color("c9c4b6"),mint,Vector2.ZERO)
	if kind == "hunter":
		var body: Color = Color("a39c8c")
		var sensor: Color = Color("e0573e") if alert > 0.0 else amber
		if destroyed:
			body = body.darkened(0.5); sensor = Color("3a2f2c")
		elif hurt > 0.0 and int(hurt * 30) % 2 == 0:
			body = Color("f4efe0")
		var shake: Vector2 = Vector2(sin(hurt * 90.0) * 2.0, 0) if hurt > 0.0 else Vector2.ZERO
		_draw_car(body,sensor,shake)
		draw_rect(Rect2(Vector2(-34,-11)+shake,Vector2(68,2)),Color("b8503c"))
		draw_rect(Rect2(Vector2(34 if direction>0 else -38,-17)+shake,Vector2(4,11)),Color("4a4f52"))
		if braking and not destroyed:
			draw_rect(Rect2(Vector2(-34 if direction>0 else 30,-18)+shake,Vector2(4,5)),Color("ff5a3c"))
		if hurt > 0.0:
			for i in range(5):
				var angle: float = i * 1.3 + hurt * 40.0
				var spark: Vector2 = Vector2(0,-18) + Vector2(cos(angle),sin(angle)) * 8.0
				draw_line(spark,spark+Vector2(cos(angle),sin(angle))*(6.0+i),Color("ffdb77"),1.5)
		if destroyed:
			var drift: float = fmod(phase * 12.0, 14.0)
			draw_circle(Vector2(-6,-34-drift),6,Color(0.3,0.3,0.3,0.35))
			draw_circle(Vector2(4,-44-drift),8,Color(0.3,0.3,0.3,0.22))
			if int(phase * 3.0) % 4 == 0:
				draw_line(Vector2(10,-20),Vector2(16,-27),Color("ffdb77"),1.5)
			return
		draw_rect(Rect2(-20,-42,40,3),Color("322c2a"))
		draw_rect(Rect2(-20,-42,40*health/6.0,3),Color("dc8268"))
		if alert > 0.0:
			draw_string(ThemeDB.fallback_font,Vector2(-3,-46),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("ff7a5c"))
	if kind == "drone":
		var color: Color = Color("e0573e") if alert > 0.4 or alarm > 0.0 else mint
		if not destroyed:
			var beam: float = 400-position.y
			draw_colored_polygon(PackedVector2Array([Vector2(-6,0),Vector2(6,0),Vector2(55,beam),Vector2(-55,beam)]),Color(color,0.10+alert*0.12+(0.12 if alarm > 0.0 else 0.0)))
		var shell: Color = Color("5a6064")
		var rotor: Color = Color("3e4348")
		var core: Color = Color("2f3438")
		if destroyed:
			color = Color("4a3a36")
			shell = shell.darkened(0.45); rotor = rotor.darkened(0.45); core = core.darkened(0.45)
		elif hurt > 0.0 and int(hurt * 30) % 2 == 0:
			shell = Color("f4efe0"); rotor = Color("f4efe0"); core = Color("e8dcc0")
		var shake: Vector2 = Vector2(sin(hurt * 90.0) * 2.0, 0) if hurt > 0.0 else Vector2.ZERO
		if outlined and not destroyed:
			var edge: Color = Color("161819")
			draw_rect(Rect2(Vector2(-17.5,-5.5)+shake,Vector2(35,7)),edge)
			draw_rect(Rect2(Vector2(-21.5,-10.5)+shake,Vector2(13,6)),edge)
			draw_rect(Rect2(Vector2(8.5,-10.5)+shake,Vector2(13,6)),edge)
			draw_circle(Vector2(0,2)+shake,10.5,edge)
		draw_rect(Rect2(Vector2(-16,-4)+shake,Vector2(32,4)),shell)
		draw_rect(Rect2(Vector2(-20,-9)+shake,Vector2(10,3)),rotor)
		draw_rect(Rect2(Vector2(10,-9)+shake,Vector2(10,3)),rotor)
		draw_circle(Vector2(0,2)+shake,9,core)
		draw_circle(Vector2(0,7)+shake,3,color)
		if outlined and not destroyed:
			draw_line(Vector2(-15,-4)+shake,Vector2(15,-4)+shake,Color("b9c4c0"),1)
			draw_circle(Vector2(-20,-8)+shake,1.5,Color("e0573e"))
			draw_circle(Vector2(20,-8)+shake,1.5,mint)
		if destroyed:
			draw_circle(Vector2(-4,-12),5,Color(0.3,0.3,0.3,0.35))
			draw_circle(Vector2(3,-20),7,Color(0.3,0.3,0.3,0.22))
			return
		draw_rect(Rect2(-14,-24,28,3),Color("322c2a"))
		draw_rect(Rect2(-14,-24,28*health/2.0,3),Color("dc8268"))
		if alert > 0.0:
			draw_rect(Rect2(-20,-18,40*alert/1.4,3),color)
		if alarm > 0.0 and int(alarm * 8) % 2 == 0:
			draw_arc(Vector2(0,2),17,-PI,PI,24,Color("e0573e"),2)
			draw_string(ThemeDB.fallback_font,Vector2(-19,-30),"ALARM",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("ff7a5c"))

func _draw_key_cap(at: Vector2) -> void:
	# A small "E" key, the same mark survivors show, above whatever E will use.
	var ink: Color = Color("e5d2a8")
	draw_rect(Rect2(at+Vector2(-7,-7),Vector2(14,14)),Color(0.1,0.11,0.11,0.85))
	draw_rect(Rect2(at+Vector2(-7,-7),Vector2(14,14)),ink,false,1)
	draw_string(ThemeDB.fallback_font,at+Vector2(-4,4.5),"E",HORIZONTAL_ALIGNMENT_LEFT,-1,11,ink)

func _draw_car(body: Color, sensor: Color, offset: Vector2) -> void:
	# Shared robotaxi shape: looping traffic draws with a zero offset, exactly as before.
	draw_rect(Rect2(Vector2(-34,-26)+offset,Vector2(68,20)),body)
	draw_rect(Rect2(Vector2(-24,-22)+offset,Vector2(20,11)),Color("3a4045"))
	draw_rect(Rect2(Vector2(2,-22)+offset,Vector2(20,11)),Color("3a4045"))
	draw_circle(Vector2(-20,-6)+offset,7,Color("2a2d30"))
	draw_circle(Vector2(20,-6)+offset,7,Color("2a2d30"))
	draw_circle(Vector2(0,-29)+offset,4,sensor)
	draw_rect(Rect2(Vector2(30 if direction>0 else -34,-18)+offset,Vector2(4,5)),Color("f0e6c8"))

func _draw_paw(at: Vector2, c: Color) -> void:
	draw_circle(at, 4.0, c)
	for i in range(4):
		var a: float = -2.4 + i * 0.55
		draw_circle(at + Vector2(cos(a), sin(a)) * 6.5, 1.8, c)
