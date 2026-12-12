class_name Building
extends StaticBody2D
## Code-drawn building: roof plus a south-facing wall strip to fake the 2.5D angle.
## Lit windows and an optional neon sign render unshaded so they glow at night.

const WALL_H := 22.0
const ROOF_COLORS: Array[Color] = [Color("2e2a52"), Color("40406e"), Color("2a1030"), Color("0f3b3a"), Color("5c1a4a")]
const WINDOW_COLORS: Array[Color] = [Color("ffc94a"), Color("fff3a0"), Color("39c5ff"), Color("ff7a9a")]
const NEON_COLORS: Array[Color] = [Color("e63e6d"), Color("39c5ff"), Color("2ec493"), Color("ff8c3a")]

var size := Vector2(96, 96)
var has_neon := false
var _roof: Color
var _rng := RandomNumberGenerator.new()


func setup(rect: Rect2, seed_value: int) -> void:
	position = rect.position
	size = rect.size
	_rng.seed = seed_value
	_roof = ROOF_COLORS[_rng.randi() % ROOF_COLORS.size()]
	has_neon = _rng.randf() < 0.45

	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	shape.shape = r
	shape.position = size / 2.0
	add_child(shape)

	var occ := LightOccluder2D.new()
	occ.occluder = OccluderPolygon2D.new()
	occ.occluder.polygon = PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	add_child(occ)

	var glow := Node2D.new()
	glow.material = CanvasItemMaterial.new()
	glow.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.draw.connect(_draw_glow.bind(glow))
	add_child(glow)
	glow.add_to_group(&"night_lights")

	if has_neon:
		var c := NEON_COLORS[_rng.randi() % NEON_COLORS.size()]
		var light := PointLight2D.new()
		light.texture = preload("res://art/lights/glow.png")
		light.color = c
		light.energy = 1.3
		light.texture_scale = 1.4
		light.position = Vector2(size.x / 2.0, size.y + 10.0)
		light.set_meta(&"neon", c)
		add_child(light)
		light.add_to_group(&"night_lights")


func _draw() -> void:
	var roof_h := size.y - WALL_H
	draw_rect(Rect2(0, roof_h, size.x, WALL_H), _roof.darkened(0.45))
	draw_rect(Rect2(0, 0, size.x, roof_h), _roof)
	draw_rect(Rect2(0, 0, size.x, roof_h), _roof.lightened(0.18), false, 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = _rng.seed + 1
	for i in rng.randi_range(1, 3):  # rooftop AC boxes
		var p := Vector2(rng.randf_range(8, size.x - 24), rng.randf_range(8, roof_h - 20))
		draw_rect(Rect2(p, Vector2(14, 10)), _roof.lightened(0.3))
		draw_rect(Rect2(p + Vector2(0, 10), Vector2(14, 3)), _roof.darkened(0.3))


func _draw_glow(canvas: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _rng.seed + 2
	var top := size.y - WALL_H + 5.0
	var x := 6.0
	while x < size.x - 8.0:
		for row in 2:
			if rng.randf() < 0.55:
				var c := WINDOW_COLORS[rng.randi() % WINDOW_COLORS.size()]
				canvas.draw_rect(Rect2(x, top + row * 8.0, 5, 4), c)
		x += 10.0
	if has_neon:
		for child in get_children():
			if child.has_meta(&"neon"):
				var c: Color = child.get_meta(&"neon")
				canvas.draw_rect(Rect2(size.x / 2.0 - 14.0, size.y - WALL_H - 4.0, 28, 6), c)
