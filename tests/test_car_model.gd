extends GutTest

const DT := 1.0 / 60.0

var car: CarModel


func before_each() -> void:
	car = CarModel.new()


func _run(v: Vector2, h: float, throttle: float, steer: float, handbrake: bool, seconds: float) -> Dictionary:
	var s := {"velocity": v, "heading": h}
	for i in int(round(seconds / DT)):
		s = car.step(s.velocity, s.heading, throttle, steer, handbrake, DT)
	return s


func test_accelerates_forward() -> void:
	var s := _run(Vector2.ZERO, 0.0, 1.0, 0.0, false, 1.0)
	assert_gt(s.velocity.length(), 0.0)
	assert_gt(s.velocity.normalized().dot(Vector2.from_angle(s.heading)), 0.99)


func test_capped_at_max_speed() -> void:
	var s := _run(Vector2.ZERO, 0.0, 1.0, 0.0, false, 10.0)
	assert_lte(s.velocity.length(), car.max_speed + 0.01)


func test_no_turn_when_stopped() -> void:
	var s := _run(Vector2.ZERO, 0.0, 0.0, 1.0, false, 1.0)
	assert_almost_eq(s.heading, 0.0, 0.0001)


func test_handbrake_keeps_more_lateral_slide() -> void:
	var grip := _run(Vector2(200, 0), 0.0, 0.0, 1.0, false, 0.5)
	car = CarModel.new()
	var drift := _run(Vector2(200, 0), 0.0, 0.0, 1.0, true, 0.5)
	var lat := func(s: Dictionary) -> float:
		return absf(s.velocity.dot(Vector2.from_angle(s.heading).orthogonal()))
	assert_gt(lat.call(drift), lat.call(grip))


func test_brake_stops() -> void:
	var s := _run(Vector2(200, 0), 0.0, -1.0, 0.0, false, 2.0)
	assert_lt(s.velocity.length(), 5.0)
	assert_gt(s.velocity.dot(Vector2.from_angle(s.heading)), -60.0)


func test_reverses_after_brake_released() -> void:
	var s := _run(Vector2(200, 0), 0.0, -1.0, 0.0, false, 2.0)
	s = _run(s.velocity, s.heading, 0.0, 0.0, false, 0.1)
	s = _run(s.velocity, s.heading, -1.0, 0.0, false, 1.0)
	assert_lt(s.velocity.dot(Vector2.from_angle(s.heading)), -10.0)
