extends Node2D
## The dry public drinking fountain on the Level 1 street, where Scout waits.
## Purely decorative: a concrete pedestal, a dusty basin and a SERVICE PAUSED sticker.
## Drawn from the ground line (y = 0) upward.

func _ready() -> void:
	z_index = 0

func _draw() -> void:
	var concrete: Color = Color("8d8a80")
	var shade: Color = Color("6c695f")
	var steel: Color = Color("a9b4b8")
	draw_rect(Rect2(-14, -3, 28, 3), shade)
	# Pedestal.
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -3), Vector2(8, -3), Vector2(6, -30), Vector2(-6, -30)]), concrete)
	draw_line(Vector2(5, -4), Vector2(4, -29), shade, 2)
	# Basin with a dry, stained bottom.
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -38), Vector2(13, -38), Vector2(9, -30), Vector2(-9, -30)]), concrete)
	draw_line(Vector2(-13, -38), Vector2(13, -38), Color("b5b1a5"), 2)
	draw_line(Vector2(-8, -35), Vector2(8, -35), Color("5d5a50"), 2)
	# Spout and push button.
	draw_line(Vector2(-2, -38), Vector2(-2, -44), steel, 2.5)
	draw_line(Vector2(-2, -44), Vector2(3, -42), steel, 2)
	draw_circle(Vector2(9, -34), 2, steel)
	# The sticker.
	draw_rect(Rect2(-6, -25, 12, 8), Color("e0b84a"))
	draw_line(Vector2(-4, -22), Vector2(4, -22), Color("3a3020"), 1)
	draw_line(Vector2(-4, -19.5), Vector2(2, -19.5), Color("3a3020"), 1)
