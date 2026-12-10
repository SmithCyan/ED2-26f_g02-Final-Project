extends Control
## Full-screen showcase for a crafted upgrade or a new find.
##   "forge":  three hammer strikes on an anvil (sparks, flashes, screen kick), then the reveal:
##             a glow ring, turning light rays, the item scaling up and the tier stars popping in one by one.
##   "reveal": the item drops in and bounces, then the same reveal (weapons, gear and Scout joining).
## Any key skips ahead (first to the reveal, then closes). Keys are consumed so the menu underneath never
## receives them. Emits `finished` when it closes.
signal finished
const Icons = preload("res://scripts/icons.gd")
const STRIKES: Array = [0.22, 0.56, 0.9]
var t: float = -1.0
var mode: String = "forge"
var icon: String = "fists"
var kicker: String = ""
var title: String = ""
var detail: String = ""
var tier: int = 0
var accent: Color = Color("7fd4c1")
var sfx: Node = null
var strikes_done: int = 0
var revealed: bool = false
var sparks: Array = []
var stars_played: int = 0
var flash: float = 0.0
var kick: float = 0.0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	size = Vector2(960, 600)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	rng.seed = 11

func active() -> bool:
	return visible and t >= 0.0

func reveal_time() -> float:
	return 1.15 if mode == "forge" else 0.4

func duration() -> float:
	return 3.4 if mode == "forge" else 2.6

func play(show_mode: String, icon_id: String, kicker_text: String, title_text: String, detail_text: String, stars: int, color: Color) -> void:
	mode = show_mode; icon = icon_id; kicker = kicker_text; title = title_text; detail = detail_text
	tier = stars; accent = color
	t = 0.0; strikes_done = 0; stars_played = 0; revealed = false; sparks.clear(); flash = 0.0; kick = 0.0
	visible = true
	queue_redraw()

func finish() -> void:
	if not visible: return
	visible = false
	t = -1.0
	finished.emit()

func _process(delta: float) -> void:
	if not active(): return
	t += delta
	if mode == "forge":
		while strikes_done < STRIKES.size() and t >= STRIKES[strikes_done]:
			_strike(strikes_done)
			strikes_done += 1
	if not revealed and t >= reveal_time():
		revealed = true
		flash = 0.75; kick = 7.0
		_spray(Vector2(480, 270), 34, 380.0, accent.lightened(0.4))
		if sfx != null: sfx.play("upgrade_reveal" if mode == "forge" else "reveal")
	for spark in sparks:
		spark.p += spark.v * delta
		spark.v.y += 700.0 * delta
		spark.life -= delta
	sparks = sparks.filter(func(s): return s.life > 0.0)
	flash = maxf(0.0, flash - delta * 3.5)
	kick = move_toward(kick, 0.0, 40.0 * delta)
	if t >= duration():
		finish()
		return
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not active(): return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed)
	if not pressed: return
	get_viewport().set_input_as_handled()
	if t < 0.3: return
	if t < reveal_time():
		# First press jumps straight to the reveal.
		while mode == "forge" and strikes_done < STRIKES.size():
			strikes_done += 1
		t = reveal_time() - 0.001
	else:
		finish()

func _strike(index: int) -> void:
	flash = 0.45; kick = 5.0
	_spray(Vector2(480, 236), 14 + index * 6, 300.0, Color("ffdb77"))
	if sfx != null: sfx.play("clang", 0.06)

func _spray(at: Vector2, count: int, speed: float, color: Color) -> void:
	for i in range(count):
		var a: float = rng.randf_range(-PI, 0.0) if at.y < 260 else rng.randf_range(0.0, TAU)
		var v: Vector2 = Vector2(cos(a), sin(a)) * rng.randf_range(speed * 0.35, speed)
		sparks.append({"p": at, "v": v, "life": rng.randf_range(0.35, 0.8), "c": color})

func _hammer_angle() -> float:
	# Raised between strikes, swinging down onto each strike time, with a small rebound after it.
	var angle: float = -1.25
	for s in STRIKES:
		var before: float = s - t
		if before >= 0.0 and before < 0.2:
			return lerpf(0.0, -1.25, pow(before / 0.2, 0.6))
		var after: float = t - s
		if after >= 0.0 and after < 0.14:
			return lerpf(0.0, -0.7, after / 0.14)
	return angle

func _draw() -> void:
	if not active(): return
	var fade: float = clampf(t / 0.25, 0.0, 1.0) * clampf((duration() - t) / 0.35, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.03, 0.86 * fade))
	var shake: Vector2 = Vector2(rng.randf_range(-kick, kick), rng.randf_range(-kick, kick)) if kick > 0.0 else Vector2.ZERO
	draw_set_transform(shake)
	var center: Vector2 = Vector2(480, 262)
	var font: Font = ThemeDB.fallback_font
	var after: float = t - reveal_time()
	if revealed:
		# Light rays turning slowly behind the item.
		var grow: float = clampf(after / 0.4, 0.0, 1.0)
		for i in range(14):
			var a: float = t * 0.5 + TAU * i / 14.0
			var w: float = 0.11
			var far: float = 260.0 * grow
			draw_colored_polygon(PackedVector2Array([center, center + Vector2(cos(a - w), sin(a - w)) * far, center + Vector2(cos(a + w), sin(a + w)) * far]), Color(accent, 0.10 * fade))
		draw_circle(center, 90.0 * grow, Color(accent, 0.10 * fade))
		var ring: float = clampf(after / 0.6, 0.0, 1.0)
		draw_arc(center, lerpf(40.0, 220.0, ring), 0, TAU, 64, Color(accent.lightened(0.3), (1.0 - ring) * fade), 5.0 * (1.0 - ring) + 1.0)
	if mode == "forge":
		# Anvil under the item.
		var anvil: Color = Color("3a3f42")
		draw_colored_polygon(PackedVector2Array([Vector2(410, 300), Vector2(560, 300), Vector2(540, 318), Vector2(430, 318)]), anvil)
		draw_rect(Rect2(452, 318, 66, 26), anvil.darkened(0.2))
		draw_rect(Rect2(430, 344, 110, 10), anvil.darkened(0.35))
		draw_line(Vector2(410, 300), Vector2(560, 300), Color("6b7275"), 2)
		if strikes_done < STRIKES.size() or t < STRIKES[-1] + 0.14:
			var pivot: Vector2 = Vector2(600, 270)
			var angle: float = _hammer_angle()
			var dir: Vector2 = Vector2(-cos(angle), sin(angle))
			var head: Vector2 = pivot + dir * 92.0
			draw_line(pivot, head, Color("7a5a3a"), 7)
			var side: Vector2 = Vector2(-dir.y, dir.x)
			draw_colored_polygon(PackedVector2Array([head + side * 18 - dir * 4, head + side * 18 + dir * 18, head - side * 14 + dir * 18, head - side * 14 - dir * 4]), Color("8a9094"))
	# The item itself: dark while it is being worked, full color with a bounce on reveal.
	var scale_now: float = 5.0
	var drop: float = 0.0
	if mode == "reveal" and not revealed:
		drop = -220.0 * pow(1.0 - clampf(t / reveal_time(), 0.0, 1.0), 2.0)
	if revealed:
		scale_now = 5.0 + 1.4 * exp(-after * 6.0) * cos(after * 18.0) + 0.6 * clampf(after / 0.3, 0.0, 1.0)
	elif mode == "forge" and strikes_done > 0:
		scale_now = 5.0 + 0.5 * exp(-(t - STRIKES[strikes_done - 1]) * 14.0)
	var tint: Color = Color(1, 1, 1, fade) if revealed else Color(0.62, 0.6, 0.56, fade)
	if mode == "forge" and not revealed:
		# Glowing hot where the hammer lands.
		draw_circle(center + Vector2(0, 6), 30.0 + strikes_done * 6.0, Color(1.0, 0.55, 0.2, 0.12 * strikes_done))
	Icons.draw(self, icon, center + Vector2(0, drop), scale_now, tint)
	for spark in sparks:
		var c: Color = spark.c
		draw_line(spark.p, spark.p - spark.v * 0.03, Color(c, clampf(spark.life * 2.0, 0.0, 1.0)), 2)
	draw_set_transform(Vector2.ZERO)
	# Text.
	draw_string(font, Vector2(0, 112), kicker, HORIZONTAL_ALIGNMENT_CENTER, 960, 18, Color(accent, fade))
	if revealed:
		var a: float = clampf(after / 0.25, 0.0, 1.0) * fade
		draw_string(font, Vector2(0, 430), title, HORIZONTAL_ALIGNMENT_CENTER, 960, 38, Color(0.9, 0.82, 0.66, a))
		draw_string(font, Vector2(0, 468), detail, HORIZONTAL_ALIGNMENT_CENTER, 960, 17, Color(0.85, 0.82, 0.74, a))
		for i in range(tier):
			var pop: float = clampf((after - 0.25 - i * 0.16) / 0.18, 0.0, 1.0)
			if pop <= 0.0: continue
			if i >= stars_played:
				stars_played = i + 1
				if sfx != null: sfx.play("star", 0.02)
			var r: float = 13.0 * (1.0 + 0.5 * sin(pop * PI))
			_star(Vector2(480 + (i - (tier - 1) * 0.5) * 40.0, 382), r, Color(1.0, 0.86, 0.4, a))
		draw_string(font, Vector2(0, 548), "Enter: continue", HORIZONTAL_ALIGNMENT_CENTER, 960, 13, Color(0.55, 0.79, 0.72, a))
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, flash * 0.6))

func _star(at: Vector2, r: float, c: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i in range(10):
		var a: float = -PI / 2.0 + TAU * i / 10.0
		points.append(at + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(points, c)
	draw_polyline(points + PackedVector2Array([points[0]]), Color(0.5, 0.35, 0.1, c.a), 1.5)
