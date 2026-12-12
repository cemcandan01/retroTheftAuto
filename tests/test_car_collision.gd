extends GutTest

const CarScene := preload("res://scenes/car.tscn")
const WALL_X := 120.0


func _wall() -> StaticBody2D:
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20, 400)
	shape.shape = rect
	wall.add_child(shape)
	wall.position = Vector2(WALL_X + 10, 0)
	return wall


func test_wall_bounce_reduces_speed() -> void:
	add_child_autofree(_wall())
	var car: Car = CarScene.instantiate()
	add_child_autofree(car)
	car.velocity = Vector2(250, 0)
	car.ai_throttle = 1.0
	var max_front := -INF
	for i in 60:
		await wait_physics_frames(1)
		max_front = maxf(max_front, car.position.x + car.half_length())
	assert_lte(max_front, WALL_X + 1.0, "car front never passes the wall")
	assert_lt(car.velocity.length(), 100.0)


func test_exit_spot_is_free() -> void:
	add_child_autofree(_wall())
	var car: Car = CarScene.instantiate()
	add_child_autofree(car)
	car.position = Vector2(WALL_X - 20, 0)
	car.rotation = PI / 2  # facing down; car's left side (+x) is against the wall
	await wait_physics_frames(2)
	var spot := car.exit()
	assert_lt(spot.x, WALL_X - 4.0, "exit spot not inside the wall")
