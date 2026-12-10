extends Control
## Second HUD row under the top bar: Signal Surge meter, EMP charges, Scout's status,
## the hit counter with its rank, big call-outs (PARRY!, PERFECT DODGE!) and, with Signal Goggles on,
## an arrow toward the nearest unread clue. Reads everything from game.gd; draws only.
const Icons = preload("res://scripts/icons.gd")
const RANKS: Array = [[15, "SIGNAL STORM", Color("7fd4c1")], [10, "UNSTOPPABLE", Color("ff9a5c")], [6, "GREAT", Color("ffdb77")], [3, "NICE", Color("d8d0b9")]]
var game: Node = null

func _ready() -> void:
	position = Vector2(0, 66)
	size = Vector2(960, 470)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

static func rank_for(hits: int) -> Array:
	for entry in RANKS:
		if hits >= int(entry[0]): return entry
	return []

func _draw() -> void:
	if game == null: return
	var font: Font = ThemeDB.fallback_font
	var ink: Color = Color("d8d0b9")
	var clock: float = Time.get_ticks_msec() / 1000.0
	# Signal Surge meter.
	var surge: float = float(game.surge)
	var full: bool = surge >= 100.0
	draw_rect(Rect2(14, 6, 236, 44), Color(0.11, 0.12, 0.12, 0.72))
	draw_string(font, Vector2(22, 21), "SURGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("9fc8e8"))
	draw_rect(Rect2(68, 12, 150, 9), Color("2a3036"))
	var fill: Color = Color("7fd4c1") if not full else Color("7fd4c1").lerp(Color.WHITE, 0.5 + 0.5 * sin(clock * 10.0))
	draw_rect(Rect2(68, 12, 150 * clampf(surge / 100.0, 0.0, 1.0), 9), fill)
	draw_rect(Rect2(68, 12, 150, 9), Color("4a4a3c"), false, 1)
	if full:
		_key(Vector2(224, 9), "F")
		draw_circle(Vector2(143, 16), 22 + 4 * sin(clock * 8.0), Color(0.5, 0.85, 0.78, 0.10))
	# EMP charges, then Scout.
	var x: float = 22.0
	for i in range(int(game.emps)):
		Icons.draw(self, "emp", Vector2(x + 7, 37), 0.75)
		x += 18.0
	if int(game.emps) > 0:
		_key(Vector2(x, 29), "G")
		x += 24.0
	if game.dog_joined and is_instance_valid(game.dog):
		Icons.draw(self, "dog", Vector2(x + 9, 37), 0.7)
		var status: String = "Scout"
		var dog = game.dog
		if dog.recover > 0.0: status = "Scout: recovering"
		elif dog.mode == "hold": status = "Scout: holding it!"
		elif dog.mode == "rescue": status = "Scout: to the rescue!"
		elif dog.mode == "dig": status = "Scout: digging"
		elif dog.mode == "fetch": status = "Scout: fetching scrap"
		elif dog.mode == "sniff": status = "Scout: sniffing out a cache"
		draw_string(font, Vector2(x + 20, 41), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
		_key(Vector2(x + 26 + font.get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x, 29), "C")
	# Level 4: how close the facility is to noticing you, and the Custodian's health.
	if int(game.level) == 4:
		_draw_stealth(font, ink, clock)
		_draw_boss(font, ink, clock)
	# Hit counter.
	var hits: int = int(game.combo_count)
	var hold: float = float(game.combo_timer)
	if hits >= 2 and hold > 0.0:
		var a: float = clampf(hold / 0.4, 0.0, 1.0)
		var pop: float = 1.0 + 0.35 * clampf((float(game.combo_pop)) / 0.15, 0.0, 1.0)
		var size_now: int = int(26 * pop)
		draw_string(font, Vector2(20, 108), "%d HITS" % hits, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now, Color(0.95, 0.88, 0.7, a))
		var rank: Array = rank_for(hits)
		if not rank.is_empty():
			draw_string(font, Vector2(22, 128), str(rank[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(rank[2], a))
	# Big call-out (PARRY!, PERFECT DODGE!, SIGNAL SURGE!).
	if float(game.callout_timer) > 0.0:
		var ca: float = clampf(float(game.callout_timer) / 0.3, 0.0, 1.0)
		var grow: float = 1.0 + 0.4 * clampf((float(game.callout_timer) - 0.75) / 0.15, 0.0, 1.0)
		draw_string(font, Vector2(0, 112), str(game.callout), HORIZONTAL_ALIGNMENT_CENTER, 960, int(30 * grow), Color(game.callout_color, ca))
	# Signal Goggles: point at the nearest unread clue when it is off screen.
	if game.has_method("goggles_target"):
		var target = game.goggles_target()
		if target != null and is_instance_valid(game.camera):
			var dx: float = float(target.x) - game.camera.position.x
			if absf(dx) > 440.0:
				var side: float = signf(dx)
				var at: Vector2 = Vector2(480.0 + side * 452.0, 210.0)
				var pulse: float = 0.6 + 0.4 * sin(clock * 6.0)
				draw_colored_polygon(PackedVector2Array([at + Vector2(side * 10, 0), at + Vector2(-side * 6, -9), at + Vector2(-side * 6, 9)]), Color(0.5, 0.83, 0.76, pulse))
				draw_string(font, at + Vector2(-side * 30 - 16, 24), "%dm" % int(absf(dx) / 10.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.5, 0.83, 0.76, pulse))

func _draw_stealth(font: Font, ink: Color, clock: float) -> void:
	if game.stealth_scene == null: return
	var box: Rect2 = Rect2(262, 6, 220, 44)
	draw_rect(box, Color(0.11, 0.12, 0.12, 0.72))
	var level: float = clampf(float(game.suspicion), 0.0, 1.0)
	var alarm: bool = float(game.alarm_timer) > 0.0
	var eye: Color = Color("7fd4c1").lerp(Color("ff5a3c"), level)
	if alarm: eye = Color(1.0, 0.3, 0.2, 0.6 + 0.4 * sin(clock * 14.0))
	# A small eye, open as wide as the meter is full.
	var at: Vector2 = Vector2(284, 22)
	var open: float = 2.0 + 5.0 * (1.0 if alarm else level)
	draw_arc(at, 11, PI + 0.5, TAU - 0.5, 10, eye, 1.5)
	draw_arc(at + Vector2(0, -2), 11, 0.5, PI - 0.5, 10, eye, 1.5)
	draw_circle(at + Vector2(0, -1), open * 0.6, eye)
	draw_rect(Rect2(302, 12, 160, 9), Color("2a3036"))
	draw_rect(Rect2(302, 12, 160 * (1.0 if alarm else level), 9), eye)
	draw_rect(Rect2(302, 12, 160, 9), Color("4a4a3c"), false, 1)
	var status: String = "IN THE OPEN"
	if alarm: status = "ALARM!"
	elif level > 0.02: status = "BEING SEEN"
	elif game.crouching and game.in_hiding: status = "HIDDEN"
	elif game.crouching: status = "CROUCHING"
	draw_string(font, Vector2(302, 41), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, eye if (alarm or level > 0.02) else ink)
	draw_string(font, Vector2(462, 41), "Alarms %d" % int(game.alarms_raised), HORIZONTAL_ALIGNMENT_RIGHT, -1, 11, Color("a9b7aa"))

func _draw_boss(font: Font, ink: Color, clock: float) -> void:
	var boss = game.boss
	if boss == null or not is_instance_valid(boss) or boss.mode == "sunk" or boss.mode == "wreck": return
	var box: Rect2 = Rect2(262, 6, 380, 62 if boss.phase == 2 else 46)
	draw_rect(box, Color(0.11, 0.12, 0.12, 0.78))
	var title: String = "THE CUSTODIAN  ·  PHASE %d: %s" % [boss.phase + 1, boss.PHASE_NAMES[boss.phase]]
	draw_string(font, Vector2(272, 20), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("e5d2a8"))
	var full: float = float(boss.PHASE_HP[boss.phase])
	draw_rect(Rect2(272, 25, 360, 8), Color("2a3036"))
	draw_rect(Rect2(272, 25, 360 * clampf(float(boss.health) / full, 0.0, 1.0), 8), Color("dc8268"))
	draw_rect(Rect2(272, 25, 360, 8), Color("4a4a3c"), false, 1)
	var open: bool = boss.is_open()
	var status_color: Color = Color("ffdb77").lerp(Color.WHITE, 0.5 + 0.5 * sin(clock * 10.0)) if open else Color("a9b7aa")
	draw_string(font, Vector2(272, 45), boss.status_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, status_color)
	if boss.phase == 2:
		draw_string(font, Vector2(272, 61), "DAD · SIGNAL KEY", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("9fe8b8"))
		draw_rect(Rect2(372, 53, 200, 7), Color("10301e"))
		draw_rect(Rect2(372, 53, 200 * clampf(float(boss.key) / 100.0, 0.0, 1.0), 7), Color("6fe0a0"))
		draw_string(font, Vector2(580, 61), "IN" if boss.key_done else "%d%%" % int(boss.key), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("9fe8b8"))

func _key(at: Vector2, letter: String) -> void:
	var ink: Color = Color("e5d2a8")
	draw_rect(Rect2(at, Vector2(14, 14)), Color(0.1, 0.11, 0.11, 0.85))
	draw_rect(Rect2(at, Vector2(14, 14)), ink, false, 1)
	draw_string(ThemeDB.fallback_font, at + Vector2(3, 11.5), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
