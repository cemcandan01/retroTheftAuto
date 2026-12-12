class_name Pedestrian
extends CharacterBody2D
## Walks a sidewalk ring; flees from crashes and gunfire; gets knocked down by cars.

signal knocked_down

const FLEE_SPEED := 100.0
const FLEE_TIME := 2.5
const ARRIVE := 4.0
const HIT_HEAT := 0.5
const MIN_HIT_SPEED := 40.0
const BODY_LINGER := 8.0

var route: Array[Vector2] = []

var _i := 0
var _dir := 1
var _speed := 35.0
var _flee_dir := Vector2.ZERO
var _flee_left := 0.0
var _down := false


func _ready() -> void:
	add_to_group(&"pedestrians")
	_speed = randf_range(28.0, 45.0)
	_dir = 1 if randf() < 0.5 else -1
	$Sprite.modulate = Color.from_hsv(randf(), randf_range(0.2, 0.6), randf_range(0.8, 1.0))
	if not route.is_empty():
		_i = _closest_corner()


func is_down() -> bool:
	return _down


func scare(from: Vector2) -> void:
	if _down:
		return
	_flee_dir = (global_position - from).normalized()
	if _flee_dir == Vector2.ZERO:
		_flee_dir = Vector2.RIGHT.rotated(randf() * TAU)
	_flee_left = FLEE_TIME


func hit_by_car(car: Car, impact_speed: float) -> void:
	if impact_speed >= MIN_HIT_SPEED:
		_knock_down(car.global_position)


func shot(from: Vector2) -> void:
	_knock_down(from)


func _knock_down(from: Vector2) -> void:
	if _down:
		return
	_down = true
	velocity = Vector2.ZERO
	$Shape.set_deferred(&"disabled", true)
	$Sprite.rotation = PI / 2 * signf(randf() - 0.5)
	$Sprite.modulate = $Sprite.modulate.darkened(0.35)
	z_index = -1
	Game.wanted.add_heat(HIT_HEAT)
	knocked_down.emit()
	for p in get_tree().get_nodes_in_group(&"pedestrians"):
		if p != self and (p as Node2D).global_position.distance_to(global_position) < 120.0:
			p.scare(from)
	get_tree().create_timer(BODY_LINGER).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	if _down:
		return
	if _flee_left > 0.0:
		_flee_left -= delta
		velocity = _flee_dir * FLEE_SPEED
		if _flee_left <= 0.0 and not route.is_empty():
			_i = _closest_corner()
	elif route.is_empty():
		velocity = Vector2.ZERO
	else:
		var to := route[_i] - global_position
		if to.length() < ARRIVE:
			_i = posmod(_i + _dir, route.size())
		velocity = to.normalized() * _speed if to.length() >= ARRIVE else Vector2.ZERO
	if velocity.x != 0.0:
		$Sprite.flip_h = velocity.x < 0.0
	move_and_slide()


func _closest_corner() -> int:
	var best := 0
	for i in route.size():
		if route[i].distance_to(global_position) < route[best].distance_to(global_position):
			best = i
	return best
