extends RefCounted
## Code-drawn icons for weapons, gear and companion items. Used by pickups (prop.gd), the upgrade showcase
## (upgrade_show.gd) and the combat HUD, so one item always looks the same everywhere.
## Call `Icons.draw(canvas, id, center, scale)` from inside that canvas item's `_draw()`.

const NAMES: Dictionary = {
	"fists": "Fists", "pistol": "Pistol", "smg": "SMG", "emp": "EMP Charge",
	"cap": "Old Cap", "goggles": "Signal Goggles", "hardhat": "Hard Hat", "ranger": "Ranger Hat",
	"hoodie": "Hoodie", "fisher": "Fisherman's Jacket", "vest": "Shock Vest",
	"sneakers": "Sneakers", "dash": "Dash Sneakers", "spring": "Spring Boots", "softsole": "Soft-Sole Boots",
	"handwheel": "Iron Handwheel",
	"signalkey": "Signal Key",
	"collar": "Spiked Collar", "hivis": "Hi-Vis Dog Vest", "dog": "Scout", "parts": "AI Parts", "scrap": "Scrap", "med": "Medkit",
}

static func draw(ci: CanvasItem, id: String, at: Vector2, s: float = 1.0, tint: Color = Color.WHITE) -> void:
	ci.draw_set_transform(at, 0.0, Vector2(s, s))
	match id:
		"fists": _fists(ci, tint)
		"pistol": _pistol(ci, tint)
		"smg": _smg(ci, tint)
		"emp": _emp(ci, tint)
		"cap": _cap(ci, tint)
		"goggles": _goggles(ci, tint)
		"hardhat": _hardhat(ci, tint)
		"ranger": _ranger(ci, tint)
		"hoodie": _hoodie(ci, Color("9c8f74") * tint)
		"fisher": _hoodie(ci, Color("d8a531") * tint, true)
		"vest": _vest(ci, tint)
		"sneakers": _shoe(ci, Color("c9c0a6") * tint, false)
		"dash": _shoe(ci, Color("6fd0c0") * tint, false, true)
		"spring": _shoe(ci, Color("8a8f96") * tint, true)
		"softsole": _softsole(ci, tint)
		"handwheel": _handwheel(ci, tint)
		"signalkey": _signalkey(ci, tint)
		"collar": _collar(ci, tint)
		"hivis": _hivis(ci, tint)
		"dog": _dog(ci, tint)
		"parts": _parts(ci, tint)
		"scrap": _scrap(ci, tint)
		"med": _med(ci, tint)
		_: ci.draw_circle(Vector2.ZERO, 8, Color("7fd4c1") * tint)
	ci.draw_set_transform(Vector2.ZERO)

static func _fists(ci: CanvasItem, t: Color) -> void:
	var glove: Color = Color("c9a27a") * t
	ci.draw_rect(Rect2(-9, -7, 16, 13), glove)
	for i in range(4):
		ci.draw_rect(Rect2(-9 + i * 4, -10, 3.5, 5), glove.lightened(0.1))
	ci.draw_rect(Rect2(5, -4, 5, 7), glove.darkened(0.15))
	ci.draw_rect(Rect2(-9, 4, 16, 4), Color("5a4a3a") * t)
	ci.draw_line(Vector2(-8, -8), Vector2(6, -8), Color("e8e0d0") * t, 1)

static func _pistol(ci: CanvasItem, t: Color) -> void:
	ci.draw_rect(Rect2(-10, -6, 20, 6), Color("c2c4b9") * t)
	ci.draw_rect(Rect2(-10, -6, 20, 2), Color("e4e6de") * t)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(-2, 0), Vector2(-4, 9), Vector2(-10, 9)]), Color("353a3a") * t)
	ci.draw_rect(Rect2(-1, 0, 4, 3), Color("353a3a") * t)

static func _smg(ci: CanvasItem, t: Color) -> void:
	# The converted pistol: long slide, barrel shroud, drum magazine and a folding wire stock.
	var dark: Color = Color("353a3a") * t
	ci.draw_rect(Rect2(-9, -7, 20, 6), Color("8a8f86") * t)
	ci.draw_rect(Rect2(-9, -7, 18, 2), Color("c2c4b9") * t)
	ci.draw_rect(Rect2(11, -6, 5, 3), dark)
	ci.draw_circle(Vector2(2, 4), 4.5, Color("5d6660") * t)
	ci.draw_circle(Vector2(2, 4), 1.8, dark)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-7, -1), Vector2(-3, -1), Vector2(-5, 8), Vector2(-9, 8)]), dark)
	ci.draw_polyline(PackedVector2Array([Vector2(-9, -5), Vector2(-15, -2), Vector2(-15, -7), Vector2(-9, -6)]), dark, 1.5)

static func _emp(ci: CanvasItem, t: Color) -> void:
	ci.draw_circle(Vector2.ZERO, 8, Color("3b4a5a") * t)
	ci.draw_arc(Vector2.ZERO, 8, 0, TAU, 20, Color("9fc8e8") * t, 1.5)
	ci.draw_circle(Vector2.ZERO, 3, Color("bfe9ff") * t)
	ci.draw_polyline(PackedVector2Array([Vector2(-2, -12), Vector2(1, -8), Vector2(-1, -6), Vector2(2, -2)]), Color("bfe9ff") * t, 1.5)
	ci.draw_rect(Rect2(-2, -11, 4, 3), Color("5d6660") * t)

static func _cap(ci: CanvasItem, t: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-9, 2), Vector2(-8, -5), Vector2(0, -9), Vector2(8, -5), Vector2(9, 2)]), Color("2f3a3d") * t)
	ci.draw_rect(Rect2(6, 0, 9, 3), Color("2f3a3d").darkened(0.2) * t)

static func _goggles(ci: CanvasItem, t: Color) -> void:
	ci.draw_line(Vector2(-13, 0), Vector2(13, 0), Color("3a2c22") * t, 3)
	for x in [-5.5, 5.5]:
		ci.draw_circle(Vector2(x, 0), 5.5, Color("2b3236") * t)
		ci.draw_circle(Vector2(x, 0), 4, Color("7fd4c1") * t)
		ci.draw_circle(Vector2(x - 1.5, -1.5), 1.2, Color(1, 1, 1, 0.8))

static func _hardhat(ci: CanvasItem, t: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i in range(9):
		var a: float = PI + PI * i / 8.0
		points.append(Vector2(cos(a), sin(a)) * 9.0 + Vector2(0, 2))
	ci.draw_colored_polygon(points, Color("e8b830") * t)
	ci.draw_rect(Rect2(-12, 1, 24, 3), Color("c89a20") * t)
	ci.draw_rect(Rect2(-1, -7, 2, 8), Color("c89a20") * t)

static func _ranger(ci: CanvasItem, t: Color) -> void:
	ci.draw_rect(Rect2(-13, 0, 26, 3), Color("8a7350") * t)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-7, 0), Vector2(-6, -8), Vector2(0, -6), Vector2(6, -8), Vector2(7, 0)]), Color("8a7350") * t)
	ci.draw_rect(Rect2(-7, -2, 14, 2), Color("3a2c22") * t)

static func _hoodie(ci: CanvasItem, c: Color, bands: bool = false) -> void:
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-8, -9), Vector2(8, -9), Vector2(13, -4), Vector2(10, 10), Vector2(-10, 10), Vector2(-13, -4)]), c)
	ci.draw_arc(Vector2(0, -9), 4, 0, PI, 8, c.darkened(0.3), 2)
	if bands:
		ci.draw_rect(Rect2(-10, 2, 20, 2), Color("e8e4c8"))
	ci.draw_line(Vector2(0, -5), Vector2(0, 10), c.darkened(0.3), 1)

static func _vest(ci: CanvasItem, t: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-8, -9), Vector2(-3, -9), Vector2(0, -4), Vector2(3, -9), Vector2(8, -9), Vector2(10, 10), Vector2(-10, 10)]), Color("34465c") * t)
	ci.draw_polyline(PackedVector2Array([Vector2(-2, -2), Vector2(2, 2), Vector2(-1, 3), Vector2(3, 8)]), Color("bfe9ff") * t, 1.5)
	ci.draw_circle(Vector2(-6, 2), 1.5, Color("9fc8e8") * t)
	ci.draw_circle(Vector2(6, 2), 1.5, Color("9fc8e8") * t)

static func _shoe(ci: CanvasItem, c: Color, spring: bool, stripe: bool = false) -> void:
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-10, -6), Vector2(-3, -6), Vector2(0, -2), Vector2(10, 0), Vector2(11, 4), Vector2(-10, 4)]), c)
	ci.draw_rect(Rect2(-10, 3, 21, 2.5), Color("2a2420"))
	if stripe:
		ci.draw_line(Vector2(-6, -1), Vector2(4, 1), Color("f4efe0"), 1.5)
	if spring:
		for i in range(3):
			ci.draw_arc(Vector2(-2, 8 + i * 2.5), 4, 0, PI, 6, Color("d8d0b9"), 1.2)

static func _softsole(ci: CanvasItem, t: Color) -> void:
	# A tall suede boot on a thick, pale gum sole.
	var suede: Color = Color("8a7058") * t
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-9, -11), Vector2(-2, -11), Vector2(-1, -3), Vector2(10, -1), Vector2(11, 3), Vector2(-9, 3)]), suede)
	ci.draw_line(Vector2(-8, -8), Vector2(-3, -8), suede.darkened(0.3), 1)
	ci.draw_line(Vector2(-8, -5), Vector2(-2, -5), suede.darkened(0.3), 1)
	ci.draw_rect(Rect2(-10, 3, 22, 4), Color("c9b48a") * t)

static func _handwheel(ci: CanvasItem, t: Color) -> void:
	var iron: Color = Color("6b6f70") * t
	ci.draw_arc(Vector2.ZERO, 10, 0, TAU, 24, iron, 3)
	for i in range(5):
		var a: float = -PI / 2.0 + TAU * i / 5.0
		ci.draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * 9, iron, 2)
	ci.draw_circle(Vector2.ZERO, 3, Color("8a8f8c") * t)
	ci.draw_rect(Rect2(6, 6, 8, 5), Color("d8d0b9") * t)

static func _signalkey(ci: CanvasItem, t: Color) -> void:
	# Dad's override key: a brass bow ringed with signal pips, a shaft and a notched bit.
	var brass: Color = Color("d8b04a") * t
	ci.draw_arc(Vector2(-5, 0), 6, 0, TAU, 20, brass, 2.5)
	for i in range(6):
		var a: float = TAU * i / 6.0
		ci.draw_circle(Vector2(-5, 0) + Vector2(cos(a), sin(a)) * 6.0, 1.3, Color("7fe0c0") * t)
	ci.draw_circle(Vector2(-5, 0), 2.0, Color("7fe0c0") * t)
	ci.draw_line(Vector2(1, 0), Vector2(13, 0), brass, 2.5)
	ci.draw_rect(Rect2(8, 0, 2.5, 5), brass)
	ci.draw_rect(Rect2(11.5, 0, 2.5, 3.5), brass)

static func _collar(ci: CanvasItem, t: Color) -> void:
	ci.draw_arc(Vector2.ZERO, 8, 0, TAU, 20, Color("6b3a2a") * t, 3)
	for i in range(6):
		var a: float = TAU * i / 6.0
		var p: Vector2 = Vector2(cos(a), sin(a)) * 8.0
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(cos(a + 1.6), sin(a + 1.6)) * 2, p - Vector2(cos(a + 1.6), sin(a + 1.6)) * 2, p * 1.45]), Color("d8d0b9") * t)
	ci.draw_circle(Vector2(0, 9), 2.2, Color("d8b04a") * t)

static func _hivis(ci: CanvasItem, t: Color) -> void:
	ci.draw_rect(Rect2(-11, -6, 22, 12), Color("e0702a") * t)
	ci.draw_rect(Rect2(-11, -1, 22, 2.5), Color("eaeadc") * t)
	ci.draw_rect(Rect2(-3, -6, 2, 12), Color("eaeadc") * t)

static func _dog(ci: CanvasItem, t: Color) -> void:
	var fur: Color = Color("b98a52") * t
	ci.draw_circle(Vector2(0, 0), 9, fur)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-8, -4), Vector2(-11, -12), Vector2(-4, -8)]), fur.darkened(0.3))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(8, -4), Vector2(11, -12), Vector2(4, -8)]), fur.darkened(0.3))
	ci.draw_circle(Vector2(0, 3), 4, Color("e6d2b0") * t)
	ci.draw_circle(Vector2(0, 1.5), 1.6, Color("1a1614"))
	ci.draw_circle(Vector2(-3.5, -2), 1.3, Color("1a1614"))
	ci.draw_circle(Vector2(3.5, -2), 1.3, Color("1a1614"))

static func _parts(ci: CanvasItem, t: Color) -> void:
	var blue: Color = Color("9fc8e8") * t
	ci.draw_circle(Vector2.ZERO, 7, Color("2b3a46") * t)
	for i in range(6):
		var a: float = TAU * i / 6.0
		ci.draw_rect(Rect2(Vector2(cos(a), sin(a)) * 8.0 - Vector2(2, 2), Vector2(4, 4)), blue)
	ci.draw_circle(Vector2.ZERO, 3, blue)

static func _scrap(ci: CanvasItem, t: Color) -> void:
	# A heap from a wrecked machine: bent plates, a bolt and a glowing chip on top.
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-11, 7), Vector2(-6, -2), Vector2(1, 0), Vector2(4, 7)]), Color("6b6f72") * t)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-3, 7), Vector2(3, -5), Vector2(10, -1), Vector2(11, 7)]), Color("8a8f96") * t)
	ci.draw_line(Vector2(-8, 1), Vector2(-1, -7), Color("b5b9bd") * t, 2.0)
	ci.draw_circle(Vector2(7, 3), 2.0, Color("4a4f53") * t)
	ci.draw_rect(Rect2(-3, -6, 6, 5), Color("2b3a46") * t)
	ci.draw_rect(Rect2(-1.5, -4.5, 3, 2), Color("9fc8e8") * t)

static func _med(ci: CanvasItem, t: Color) -> void:
	ci.draw_rect(Rect2(-9, -7, 18, 14), Color("303b36") * t)
	ci.draw_rect(Rect2(-2, -5, 4, 10), Color("7fd4c1") * t)
	ci.draw_rect(Rect2(-5, -2, 10, 4), Color("7fd4c1") * t)
