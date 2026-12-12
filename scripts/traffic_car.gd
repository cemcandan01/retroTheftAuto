class_name TrafficDriver
extends Node
## NPC behind the wheel of a Car: follows a looping route, brakes for things ahead.
## Ejected as a fleeing pedestrian when the car is stolen.

const CRUISE := 110.0
const CORNER_SPEED := 55.0
const ARRIVE := 26.0
const LOOK_AHEAD := 46.0
const PedScene := preload("res://scenes/pedestrian.tscn")

var route: Array[Vector2] = []
var target_index := 1

var _car: Car
var _ray: RayCast2D


func _ready() -> void:
	_car = get_parent() as Car
	_ray = RayCast2D.new()
	_ray.target_position = Vector2(LOOK_AHEAD, 0)
	_ray.add_exception(_car)
	_car.add_child.call_deferred(_ray)


func _physics_process(_delta: float) -> void:
	if _car == null or _car.driver != self:
		if _car != null and _car.driver != null and not _car.is_player_driven():
			_car.ai_throttle = 0.0
			_car.ai_steer = 0.0
		return
	if route.size() < 2:
		return
	var to := route[target_index] - _car.global_position
	if to.length() < ARRIVE:
		target_index = (target_index + 1) % route.size()
		to = route[target_index] - _car.global_position
	var diff := wrapf(to.angle() - _car.rotation, -PI, PI)
	_car.ai_steer = clampf(diff * 2.5, -1.0, 1.0)
	var speed := _car.velocity.length()
	var want := CRUISE if absf(diff) < 0.3 and to.length() > 90.0 else CORNER_SPEED
	if _ray.is_inside_tree() and _ray.is_colliding():
		_car.ai_throttle = -1.0 if speed > 5.0 else 0.0
	else:
		_car.ai_throttle = 1.0 if speed < want else 0.0


func ejected_at(spot: Vector2) -> void:
	var ped: Pedestrian = PedScene.instantiate()
	var b := Vector2i((spot / (CityLayout.TILE * CityLayout.PERIOD)).floor())
	b = b.clamp(Vector2i.ZERO, Vector2i.ONE * (CityLayout.BLOCKS - 1))
	ped.route = CityLayout.sidewalk_ring(b)
	ped.position = spot
	_car.get_parent().add_child.call_deferred(ped)
	ped.ready.connect(ped.scare.bind(_car.global_position), CONNECT_ONE_SHOT)
	queue_free()
