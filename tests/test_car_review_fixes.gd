extends GutTest

const CarScene := preload("res://scenes/car.tscn")


func _wall(rect: Rect2) -> StaticBody2D:
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = rect.size
	shape.shape = r
	wall.add_child(shape)
	wall.position = rect.get_center()
	return add_child_autofree(wall)


func test_ram_pushes_the_other_car() -> void:
	var rammer: Car = add_child_autofree(CarScene.instantiate())
	var target: Car = add_child_autofree(CarScene.instantiate())
	target.position = Vector2(60, 0)
	rammer.velocity = Vector2(280, 0)
	rammer.ai_throttle = 1.0
	var peak := 0.0
	for i in 20:
		await wait_physics_frames(1)
		peak = maxf(peak, target.velocity.x)
	assert_gt(peak, 60.0, "rammed car gets shoved")


func test_exit_spot_clears_player_body_not_just_a_point() -> void:
	var car: Car = add_child_autofree(CarScene.instantiate())
	# Car faces +x; one side's exit point sits 2px off a wall, the other side is blocked outright.
	_wall(Rect2(-40, Car.EXIT_OFFSET + 2.0, 80, 40))
	_wall(Rect2(-40, -Car.EXIT_OFFSET - 40.0, 80, 44))
	await wait_physics_frames(2)
	var spot := car.exit()
	assert_eq(spot, car.global_position - Vector2.from_angle(car.rotation) * (car.half_length() + 10.0), "falls through to the back spot")


func test_no_clear_spot_keeps_driver_in_car() -> void:
	var car: Car = add_child_autofree(CarScene.instantiate())
	var me := Node.new()
	autofree(me)
	car.driver = me
	_wall(Rect2(-60, 12, 120, 40))
	_wall(Rect2(-60, -52, 120, 40))
	_wall(Rect2(-36, -12, 20, 24))
	await wait_physics_frames(2)
	assert_eq(car.exit(), Vector2.INF)
	assert_eq(car.driver, me, "still driving")
