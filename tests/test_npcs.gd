extends GutTest

const CarScene := preload("res://scenes/car.tscn")
const PedScene := preload("res://scenes/pedestrian.tscn")


func after_each() -> void:
	Game.wanted = WantedSystem.new()


func _ped_at(p: Vector2) -> Pedestrian:
	var ped: Pedestrian = PedScene.instantiate()
	ped.route = [p, p]
	ped.position = p
	add_child_autofree(ped)
	return ped


func test_car_hitting_pedestrian_knocks_down_and_adds_heat() -> void:
	var ped := _ped_at(Vector2(120, 0))
	var car: Car = add_child_autofree(CarScene.instantiate())
	car.velocity = Vector2(200, 0)
	car.ai_throttle = 1.0
	await wait_physics_frames(40)
	assert_true(ped.is_down())
	assert_almost_eq(Game.wanted.heat, 0.5, 0.001)


func test_scare_makes_pedestrian_run_away() -> void:
	var ped := _ped_at(Vector2(0, 0))
	await wait_physics_frames(1)
	ped.scare(Vector2(-50, 0))
	await wait_physics_frames(30)
	assert_gt(ped.position.x, 15.0)


func test_traffic_drives_to_next_corner() -> void:
	var car: Car = add_child_autofree(CarScene.instantiate())
	var drv := TrafficDriver.new()
	drv.route = [Vector2(0, 0), Vector2(400, 0)]
	car.add_child(drv)
	car.driver = drv
	await wait_physics_frames(240)
	assert_true(drv.target_index == 0 or car.position.distance_to(Vector2(400, 0)) < 60.0, "reached or passed corner 1")
	assert_gt(car.position.x, 150.0)


func test_stolen_traffic_car_stops_obeying_ai() -> void:
	var car: Car = add_child_autofree(CarScene.instantiate())
	var drv := TrafficDriver.new()
	drv.route = [Vector2(0, 0), Vector2(400, 0)]
	car.add_child(drv)
	car.driver = drv
	await wait_physics_frames(10)
	car.driver = Node.new()
	autofree(car.driver)
	await wait_physics_frames(2)
	assert_eq(car.ai_throttle, 0.0)
