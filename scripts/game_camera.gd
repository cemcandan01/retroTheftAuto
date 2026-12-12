class_name GameCamera
extends Camera2D
## Follows the player (or the car they drive), zooms out with speed, shakes on impacts.

const ZOOM_SMOOTH := 3.0
const SHAKE_DECAY := 6.0
const SHAKE_PER_IMPACT := 0.04

@export var player: Player

var _shake: float = 0.0
var _watched: Car = null


func _process(delta: float) -> void:
	if player == null:
		return
	var car := player.car
	if car != _watched:
		if _watched != null:
			_watched.impact.disconnect(_on_impact)
		_watched = car
		if car != null:
			car.impact.connect(_on_impact)
	global_position = car.global_position if car != null else player.global_position

	var t := 0.0
	if car != null:
		t = clampf(car.velocity.length() / car.model.max_speed, 0.0, 1.0)
	var target := lerpf(1.0, 0.7, t)
	zoom = zoom.lerp(Vector2(target, target), 1.0 - exp(-ZOOM_SMOOTH * delta))

	_shake = maxf(_shake - SHAKE_DECAY * delta, 0.0)
	offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 8.0


func _on_impact(strength: float) -> void:
	_shake = minf(_shake + strength * SHAKE_PER_IMPACT / 10.0, 1.5)
