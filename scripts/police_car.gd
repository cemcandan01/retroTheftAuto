class_name PoliceDriver
extends Node
## Cop behind the wheel: routes along the road grid toward the player, then rams.
## Also flashes the siren lights.

const DIRECT_RANGE := 160.0  # drive straight at the target inside this distance
const RAM_RANGE := 60.0
const RAM_LEAD := 0.3  # seconds of target motion to aim ahead when ramming
const NODE_REACHED := 40.0
const HANDBRAKE_ANGLE := deg_to_rad(60.0)
const STUCK_SPEED := 15.0
const STUCK_TIME := 1.0
const REVERSE_TIME := 0.7
const SIREN_HZ := 4.0
const PIN_RANGE := 18.0  # inside PoliceSpawner.BUST_RANGE

var player: Player

var _car: Car
var _node := Vector2i(-1, -1)
var _stuck := 0.0
var _reverse := 0.0
var _siren_t := 0.0


func _ready() -> void:
	_car = get_parent() as Car
	_car.model.max_speed = 280.0
	if _car.driver == null:
		_car.driver = self


func _process(delta: float) -> void:
	_siren_t += delta
	var red_on := int(_siren_t * SIREN_HZ * 2.0) % 2 == 0
	_car.get_node(^"SirenRed").visible = red_on
	_car.get_node(^"SirenBlue").visible = not red_on


func _physics_process(delta: float) -> void:
	if _car.driver != self or player == null:
		return
	var speed := _car.velocity.length()
	if not player.is_driving() and _car.global_position.distance_to(player.global_position) - _car.half_length() <= PIN_RANGE:
		# Suspect on foot and pinned: hold position so the bust can happen.
		_car.ai_throttle = -1.0
		_car.ai_handbrake = false
		_stuck = 0.0
		return
	if _reverse > 0.0:
		_reverse -= delta
		_car.ai_throttle = -1.0
		_car.ai_handbrake = false
		return
	_stuck = _stuck + delta if speed < STUCK_SPEED else 0.0
	if _stuck > STUCK_TIME:
		_stuck = 0.0
		_reverse = REVERSE_TIME
		_car.ai_steer = -_car.ai_steer
		return

	var to := _target_point() - _car.global_position
	var diff := wrapf(to.angle() - _car.rotation, -PI, PI)
	_car.ai_steer = clampf(diff * 3.0, -1.0, 1.0)
	_car.ai_throttle = 1.0
	_car.ai_handbrake = absf(diff) > HANDBRAKE_ANGLE and speed > 60.0


func _target_point() -> Vector2:
	var body: Node2D = player.car if player.is_driving() else player
	var tgt := body.global_position
	var d := _car.global_position.distance_to(tgt)
	if d < RAM_RANGE and body is Car:
		return tgt + (body as Car).velocity * RAM_LEAD
	if d < DIRECT_RANGE:
		return tgt
	var goal := CityLayout.nearest_intersection(tgt)
	if _node.x < 0:
		_node = CityLayout.nearest_intersection(_car.global_position)
	if _car.global_position.distance_to(CityLayout.intersection(_node)) < NODE_REACHED:
		if _node == goal:
			return tgt
		_node = CityLayout.step_toward(_node, goal)
	return CityLayout.intersection(_node)


## A cop pulled out of a stolen cruiser just leaves the scene.
func ejected_at(_spot: Vector2) -> void:
	queue_free()
