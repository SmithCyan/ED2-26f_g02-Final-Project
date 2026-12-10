extends Node2D
## Level 3 falling burning branch: a cracked limb on one of the burning trees (from level3.json's
## `fallingBranches`). It hangs there smoldering until the player comes within TRIGGER of where it will land:
##   idle -> warning (the tree shakes, embers and bark rain down, a glowing patch and a "!" mark the landing spot,
##   cracking sound) -> falling -> burning (lies on the floor as a low fire you can jump) -> cooling -> cooled
##   (harmless charred debris).
## Each branch drops once per run; game.gd rebuilds them on every Level 3 start, so Restart Level restores them.
## The node sits at the landing spot on the floor. game.gd decides who gets hurt.
const FLOOR: float = 400.0
const TRIGGER: float = 150.0
const WARN: float = 1.4
const GRAVITY: float = 1100.0
const BURN: float = 3.0
const COOL: float = 1.6
const HALF_WIDTH: float = 32.0
## Height of the flames once it is lying on the floor: low enough to jump.
const REACH: float = 22.0
const HALF_LENGTH: float = 34.0
const BARK: Color = Color("15100e")
var state: String = "idle"
## Seconds spent in the current state.
var clock: float = 0.0
var phase: float = 0.0
var tree_x: float = 0.0
var tall: float = 200.0
var side: float = -1.0
## Height of the branch's middle while it falls (world y); starts where it hangs and ends on the floor.
var drop_y: float = 0.0
var start_y: float = 0.0
var speed: float = 0.0
## Set once a fall has struck the player or landed, so one fall can hit at most once.
var resolved: bool = false

func setup(config: Dictionary) -> void:
	tree_x = float(config.x)
	tall = float(config.height)
	side = float(config.get("side", -1))
	position = Vector2(tree_x + side * HALF_LENGTH, FLOOR)
	start_y = FLOOR - tall * 0.6
	drop_y = start_y
	# Drawn over the player, so a falling branch is never hidden behind them.
	z_index = 1

func step(delta: float, feet: Vector2) -> String:
	# Returns the new state's name when it changed this step, otherwise "". "burning" means it just landed.
	var before: String = state
	phase += delta
	clock += delta
	match state:
		"idle":
			if absf(feet.x - position.x) < TRIGGER:
				state = "warning"; clock = 0.0
		"warning":
			if clock >= WARN:
				state = "falling"; clock = 0.0; speed = 0.0
		"falling":
			speed += GRAVITY * delta
			drop_y = minf(FLOOR, drop_y + speed * delta)
			if drop_y >= FLOOR:
				state = "burning"; clock = 0.0
		"burning":
			if clock >= BURN:
				state = "cooling"; clock = 0.0
		"cooling":
			if clock >= COOL:
				state = "cooled"; clock = 0.0
	queue_redraw()
	return state if state != before else ""

func strikes(feet: Vector2) -> bool:
	# The branch coming down on the player: under it, and the branch level with their body.
	if resolved or not (state == "falling" or state == "burning"): return false
	return absf(feet.x - position.x) < HALF_WIDTH + 6 and drop_y > feet.y - 48 and drop_y < feet.y + 6

func burns(feet: Vector2) -> bool:
	# Lying on the floor and still alight: standing in it burns, jumping over it is safe.
	return state == "burning" and absf(feet.x - position.x) < HALF_WIDTH and feet.y > FLOOR - REACH and feet.y < FLOOR + 8

# ---------- Drawing (local coordinates: the landing spot on the floor is the origin) ----------

func _draw() -> void:
	var trunk: float = tree_x - position.x
	var joint: Vector2 = Vector2(trunk, start_y - FLOOR)
	match state:
		"idle":
			_draw_branch(_hanging_center(joint, 0.0), 0.3, 0.35, 1.0)
			_draw_joint(joint, 0.3)
		"warning":
			var build: float = clampf(clock / WARN, 0.0, 1.0)
			var jitter: float = sin(phase * 60.0) * (1.2 + 1.8 * build)
			_draw_landing_mark(build)
			_draw_shaking_trunk(trunk, jitter)
			_draw_falling_debris(joint, build)
			var droop: float = 0.3 + 0.25 * build + sin(phase * 45.0) * 0.06
			_draw_branch(_hanging_center(joint, jitter), droop, 0.6, 1.0)
			_draw_joint(joint + Vector2(jitter, 0), 0.5 + 0.5 * build)
			if int(phase * 6.0) % 2 == 0:
				_draw_warning_sign(Vector2(0, -70))
		"falling":
			var progress: float = clampf((drop_y - start_y) / (FLOOR - start_y), 0.0, 1.0)
			var from: Vector2 = _hanging_center(joint, 0.0)
			var center: Vector2 = Vector2(lerpf(from.x, 0.0, progress), drop_y - FLOOR - 4.0 * progress)
			_draw_landing_mark(1.0)
			_draw_branch(center, lerpf(0.55, 0.0, progress) + sin(progress * 5.0) * 0.15, 0.8, 1.0)
			# Embers streaming off it as it drops.
			for i in range(5):
				var age: float = fmod(phase * 3.0 + i * 0.2, 1.0)
				draw_circle(center + Vector2((i - 2) * 9.0, -age * 18.0), 1.5, Color(1.0, 0.6, 0.2, 0.8 * (1.0 - age)))
		"burning":
			_draw_ground_glow(1.0)
			_draw_branch(Vector2(0, -4), 0.0, 1.0, 1.0)
			_draw_lying_flames(1.0)
		"cooling":
			var left: float = 1.0 - clampf(clock / COOL, 0.0, 1.0)
			_draw_ground_glow(left)
			_draw_branch(Vector2(0, -4), 0.0, left * 0.6, 1.0)
			_draw_lying_flames(left * 0.6)
			_draw_smoke(1.0 - left * 0.5)
		"cooled":
			_draw_branch(Vector2(0, -4), 0.0, 0.0, 1.0)
			_draw_smoke(0.4)

func _hanging_center(joint: Vector2, jitter: float) -> Vector2:
	# The middle of the limb while it is still attached, sloping out and down from the trunk.
	return joint + Vector2(jitter + side * HALF_LENGTH * cos(0.3), HALF_LENGTH * sin(0.3))

func _draw_branch(center: Vector2, droop: float, heat: float, alpha: float) -> void:
	# A tapering charred limb with two twigs. `heat` adds glowing cracks and little flames along it.
	var dir: Vector2 = Vector2(side * cos(droop), sin(droop))
	var normal: Vector2 = Vector2(-dir.y, dir.x)
	var base: Vector2 = center - dir * HALF_LENGTH
	var tip: Vector2 = center + dir * HALF_LENGTH
	var color: Color = Color(BARK.lerp(Color(0.1, 0.09, 0.09), 1.0 - heat), alpha)
	draw_colored_polygon(PackedVector2Array([base + normal * 6.0, tip + normal * 2.5, tip - normal * 2.5, base - normal * 6.0]), color)
	draw_line(center + dir * 4.0, center + dir * 18.0 - normal * 11.0, color, 3)
	draw_line(center - dir * 14.0, center - dir * 4.0 + normal * 10.0, color, 3)
	if heat <= 0.0:
		# Cooled: ash-grey streaks on the charcoal.
		draw_line(base + dir * 10.0, tip - dir * 12.0, Color(0.55, 0.52, 0.5, 0.35), 1)
		return
	draw_line(base + dir * 8.0, center, Color(1.0, 0.5, 0.18, 0.75 * heat), 1.5)
	draw_line(center + dir * 8.0, tip - dir * 6.0, Color(1.0, 0.55, 0.2, 0.6 * heat), 1.0)
	for i in range(3):
		var at: Vector2 = base.lerp(tip, 0.25 + i * 0.3)
		var f: float = 0.7 + 0.3 * sin(phase * 12.0 + i * 2.1)
		_draw_flame(at, 8.0, 12.0 * f * heat, i)

func _draw_flame(base: Vector2, w: float, h: float, offset: float) -> void:
	if h < 1.0: return
	var sway: float = sin(phase * 6.0 + offset) * 2.0
	draw_colored_polygon(PackedVector2Array([base + Vector2(-w * 0.5, 0), base + Vector2(sway, -h), base + Vector2(w * 0.5, 0)]), Color(0.9, 0.36, 0.18, 0.9))
	draw_colored_polygon(PackedVector2Array([base + Vector2(-w * 0.28, 0), base + Vector2(sway * 0.5, -h * 0.55), base + Vector2(w * 0.28, 0)]), Color(1.0, 0.8, 0.4, 0.95))

func _draw_joint(at: Vector2, glow: float) -> void:
	# The split where the limb meets the trunk, glowing hotter as it gives way.
	draw_circle(at, 4.0 + 4.0 * glow, Color(1.0, 0.45, 0.15, 0.25 + 0.35 * glow))
	draw_line(at + Vector2(-3, -4), at + Vector2(2, 5), Color(1.0, 0.75, 0.35, 0.6 + 0.4 * glow), 1.5)

func _draw_shaking_trunk(trunk: float, jitter: float) -> void:
	# Redraws the upper trunk (same shape and color as forest.gd's) shifted side to side, so the tree shakes.
	var low: float = 0.45
	var points: PackedVector2Array = PackedVector2Array([
		Vector2(trunk - 12 + 7 * low + jitter * 0.4, -tall * low), Vector2(trunk + 12 - 6 * low + jitter * 0.4, -tall * low),
		Vector2(trunk + 6 + jitter, -tall), Vector2(trunk - 5 + jitter, -tall)])
	draw_colored_polygon(points, BARK)
	for i in range(2):
		var y: float = -tall * (0.55 + i * 0.18)
		draw_line(Vector2(trunk + jitter * 0.7, y), Vector2(trunk + jitter * 0.7 + 1, y + 10), Color(1.0, 0.5, 0.18, 0.7), 1.5)

func _draw_falling_debris(joint: Vector2, build: float) -> void:
	# Embers and flakes of burning bark shaken loose, raining onto the landing spot.
	var height: float = -joint.y
	for i in range(10):
		var age: float = fmod(phase * (1.1 + (i % 3) * 0.3) + i * 0.1, 1.0)
		var x: float = lerpf(joint.x + side * (i % 5) * 12.0, (i - 5) * 6.0, age) + sin(phase * 4.0 + i) * 4.0
		var at: Vector2 = Vector2(x, joint.y + age * height)
		draw_circle(at, 1.2 + (i % 2) * 0.6, Color(1.0, 0.55 + (i % 3) * 0.1, 0.2, (0.5 + 0.4 * build) * (1.0 - age * 0.7)))
	for i in range(3):
		var age: float = fmod(phase * 1.6 + i * 0.33, 1.0)
		draw_rect(Rect2(joint.x + side * (8 + i * 10) * (1.0 - age), joint.y + age * height, 3, 2), Color(0.12, 0.09, 0.07, 0.9 * build))

func _draw_landing_mark(build: float) -> void:
	# A pulsing glow on the floor exactly where the branch will land.
	var pulse: float = 0.5 + 0.5 * sin(phase * 14.0)
	draw_set_transform(Vector2(0, 1), 0, Vector2(1, 0.22))
	draw_circle(Vector2.ZERO, HALF_WIDTH + 8, Color(0.05, 0.03, 0.02, 0.35 + 0.3 * build))
	draw_circle(Vector2.ZERO, HALF_WIDTH + 2, Color(1.0, 0.45, 0.15, (0.12 + 0.25 * build) * (0.6 + 0.4 * pulse)))
	draw_set_transform(Vector2.ZERO)
	for x in [-HALF_WIDTH, HALF_WIDTH - 6]:
		draw_rect(Rect2(x, -3, 6, 3), Color(1.0, 0.62, 0.25, 0.4 + 0.5 * build * pulse))

func _draw_warning_sign(at: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(-9, 8), at + Vector2(9, 8), at + Vector2(0, -8)]), Color("ff9a3a"))
	draw_string(ThemeDB.fallback_font, at + Vector2(-3, 6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("1b1a1c"))

func _draw_ground_glow(amount: float) -> void:
	draw_set_transform(Vector2(0, 1), 0, Vector2(1, 0.2))
	draw_circle(Vector2.ZERO, HALF_WIDTH + 10, Color(0.05, 0.03, 0.02, 0.6))
	draw_set_transform(Vector2.ZERO)
	for i in range(4):
		draw_circle(Vector2(0, -8), (HALF_WIDTH + 8) * (1.0 - i * 0.2), Color(1.0, 0.42, 0.14, (0.1 + 0.04 * sin(phase * 3.0)) * 0.4 * amount))

func _draw_lying_flames(amount: float) -> void:
	# Low flames along the fallen limb, kept under REACH so a jump clears them.
	var count: int = 6
	for i in range(count):
		var x: float = -HALF_WIDTH + 5 + (HALF_WIDTH * 2 - 10) * i / float(count - 1)
		var f: float = 0.75 + 0.25 * sin(phase * 12.0 + i * 1.9) * sin(phase * 5.1 + i)
		_draw_flame(Vector2(x, -3), 10.0, (12.0 + 6.0 * (i % 3) / 2.0) * f * amount, i)

func _draw_smoke(amount: float) -> void:
	for i in range(3):
		var age: float = fmod(phase * 0.5 + i / 3.0, 1.0)
		var at: Vector2 = Vector2((i - 1) * 16.0 + sin(age * 5.0 + i) * 4.0, -6 - age * 40.0)
		draw_circle(at, 4.0 + age * 8.0, Color(0.3, 0.27, 0.25, 0.3 * amount * (1.0 - age)))
