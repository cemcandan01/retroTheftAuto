extends GutTest

const CarScene := preload("res://scenes/car.tscn")
const PlayerScene := preload("res://scenes/player.tscn")


func after_each() -> void:
	Input.action_release(&"interact")
	Input.action_release(&"accelerate")
	Game.wanted = WantedSystem.new()


func _press_interact() -> void:
	Input.action_press(&"interact")
	await wait_physics_frames(1)
	Input.action_release(&"interact")
	await wait_physics_frames(2)


func test_enter_empty_car_no_heat() -> void:
	var car: Car = add_child_autofree(CarScene.instantiate())
	var p: Player = add_child_autofree(PlayerScene.instantiate())
	p.position = Vector2(0, 30)
	await wait_physics_frames(1)
	await _press_interact()
	assert_true(p.is_driving())
	assert_eq(car.driver, p)
	assert_eq(Game.wanted.heat, 0.0)


func test_too_far_does_nothing() -> void:
	add_child_autofree(CarScene.instantiate())
	var p: Player = add_child_autofree(PlayerScene.instantiate())
	p.position = Vector2(0, 80)
	await wait_physics_frames(1)
	await _press_interact()
	assert_false(p.is_driving())


func test_steal_ejects_npc_and_adds_heat() -> void:
	var car: Car = add_child_autofree(CarScene.instantiate())
	var npc := Node.new()
	car.add_child(npc)
	car.driver = npc
	var p: Player = add_child_autofree(PlayerScene.instantiate())
	p.position = Vector2(0, 30)
	await wait_physics_frames(1)
	await _press_interact()
	assert_eq(car.driver, p)
	assert_eq(Game.wanted.stars, 1)
	assert_true(not is_instance_valid(npc) or npc.is_queued_for_deletion())


func test_exit_at_speed_lands_beside_car() -> void:
	var car: Car = add_child_autofree(CarScene.instantiate())
	var p: Player = add_child_autofree(PlayerScene.instantiate())
	p.position = Vector2(0, 30)
	await wait_physics_frames(1)
	await _press_interact()
	Input.action_press(&"accelerate")
	await wait_physics_frames(90)
	Input.action_release(&"accelerate")
	var car_pos := car.global_position
	assert_gt(car.velocity.length(), 150.0, "moving fast when exiting")
	await _press_interact()
	assert_false(p.is_driving())
	assert_true(p.visible)
	assert_between(p.global_position.distance_to(car_pos), 10.0, 60.0)
