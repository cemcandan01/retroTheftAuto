class_name Player
extends CharacterBody2D
## On-foot player. Walks, enters/steals cars, rides hidden inside the car while driving.

const SPEED := 90.0
const ENTER_REACH := 24.0  # from the car's outline, not its centre

var car: Car = null


func is_driving() -> bool:
	return car != null


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"interact"):
		if is_driving():
			_leave_car()
		else:
			_try_enter_car()
		return
	if is_driving():
		global_position = car.global_position
		return
	velocity = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down") * SPEED
	move_and_slide()


func _try_enter_car() -> void:
	var best: Car = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group(&"cars"):
		var c := node as Car
		var d := global_position.distance_to(c.global_position) - c.half_length()
		if d <= ENTER_REACH and d < best_d:
			best = c
			best_d = d
	if best == null:
		return
	car = best
	visible = false
	$Shape.set_deferred(&"disabled", true)
	car.enter(self)


func _leave_car() -> void:
	var spot := car.exit()
	if spot == Vector2.INF:
		return  # boxed in; stay put
	global_position = spot
	car = null
	visible = true
	$Shape.set_deferred(&"disabled", false)
