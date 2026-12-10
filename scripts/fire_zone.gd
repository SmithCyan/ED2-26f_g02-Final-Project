extends Node2D
## Level 3 burning brush: a short, fixed strip of low flames on the forest floor (from level3.json's
## `fireZones`). It never spreads or grows; a restored manual suppression station can put it out for the rest of
## the run (`douse`). Touching it costs one heart
## through game.gd's normal hurt, with the usual invulnerability afterwards, so it can never kill instantly.
## The flames are low: a jump clears them, and a log above one is a safe way across.
const REACH: float = 26.0
## Seconds the flames take to die down once a restored suppression station puts the strip out.
const DOUSE_FADE: float = 1.4
var zone_width: float = 60.0
var phase: float = 0.0
## Put out by a manual suppression station (game.gd). A doused strip never burns again this run.
var doused: bool = false
var douse_clock: float = 0.0

func douse() -> void:
	doused = true
	douse_clock = 0.0

func setup(config: Dictionary) -> void:
	position = Vector2(float(config.x), float(config.get("y", 400.0)))
	zone_width = float(config.get("width", 60.0))
	# Drawn over the player's feet, like Level 2's vent steam.
	z_index = 1

func step(delta: float) -> void:
	phase += delta
	if doused: douse_clock += delta
	queue_redraw()

func covers(feet: Vector2) -> bool:
	# `feet` is the player's position: inside the strip and low enough to be standing in the flames.
	if doused: return false
	return absf(feet.x - position.x) < zone_width * 0.5 and feet.y > position.y - REACH and feet.y < position.y + 8

func _draw() -> void:
	var half: float = zone_width * 0.5
	if doused:
		_draw_doused(half)
		return
	# Scorched bed and glowing coals.
	draw_set_transform(Vector2(0, 1), 0, Vector2(1, 0.2))
	draw_circle(Vector2.ZERO, half + 14, Color(0.05, 0.03, 0.02, 0.7))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-half, -2, zone_width, 3), Color(1.0, 0.45, 0.15, 0.75 + 0.2 * sin(phase * 7.0)))
	# Heat glow, soft-edged like the forest's other glows.
	for i in range(4):
		draw_circle(Vector2(0, -12), (half + 10) * (1.0 - i * 0.2), Color(1.0, 0.42, 0.14, (0.1 + 0.04 * sin(phase * 3.0)) * 0.4))
	# A row of low flames that flicker independently.
	var count: int = maxi(3, int(zone_width / 11.0))
	for i in range(count):
		var x: float = -half + 5 + (zone_width - 10) * i / float(count - 1)
		var f: float = 0.75 + 0.25 * sin(phase * 12.0 + i * 1.9) * sin(phase * 5.1 + i)
		var h: float = (18.0 + 10.0 * ((i * 7) % 3) / 2.0) * f
		var sway: float = sin(phase * 6.0 + i) * 2.5
		for layer in range(2):
			var s: float = 1.0 if layer == 0 else 0.55
			var color: Color = Color(0.9, 0.36, 0.18, 0.9) if layer == 0 else Color(1.0, 0.8, 0.4, 0.95)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 6 * s, 0), Vector2(x + sway * s, -h * s), Vector2(x + 6 * s, 0)]), color)

func _draw_doused(half: float) -> void:
	# Flames shrinking under the water, then a wet black bed with steam lifting off it and the odd dying ember.
	var left: float = 1.0 - clampf(douse_clock / DOUSE_FADE, 0.0, 1.0)
	draw_set_transform(Vector2(0, 1), 0, Vector2(1, 0.2))
	draw_circle(Vector2.ZERO, half + 14, Color(0.04, 0.035, 0.035, 0.8))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-half, -1, zone_width, 2), Color(0.35, 0.45, 0.5, 0.45))
	if left > 0.1:
		var count: int = maxi(3, int(zone_width / 11.0))
		for i in range(count):
			var x: float = -half + 5 + (zone_width - 10) * i / float(count - 1)
			var h: float = (14.0 + 6.0 * sin(phase * 12.0 + i)) * left
			draw_colored_polygon(PackedVector2Array([Vector2(x - 5, 0), Vector2(x, -h), Vector2(x + 5, 0)]), Color(0.9, 0.36, 0.18, 0.85 * left))
	var steam: float = 0.35 + 0.65 * left
	for i in range(5):
		var age: float = fmod(phase * 0.6 + i * 0.2, 1.0)
		var at: Vector2 = Vector2(-half * 0.8 + i * half * 0.4 + sin(age * 5.0 + i) * 4.0, -4 - age * 46.0)
		draw_circle(at, 4.0 + age * 9.0, Color(0.85, 0.88, 0.9, 0.32 * steam * (1.0 - age)))
	if int(phase * 2.0 + position.x) % 5 == 0:
		draw_circle(Vector2(sin(position.x) * half * 0.6, -2), 1.2, Color(1.0, 0.5, 0.2, 0.7))
