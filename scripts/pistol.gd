class_name Pistol
extends Node2D
## Hitscan pistol used on foot. Every shot scares people nearby; witnessed shots raise heat.

const RANGE := 320.0
const FIRE_COOLDOWN := 0.25
const WITNESS_RADIUS := 200.0
const HEAT_PER_SHOT := 1.0
const FLASH_TIME := 0.06

var _cool := 0.0
var _flash_left := 0.0

@onready var _player: Player = get_parent() as Player
@onready var _flash: PointLight2D = $Flash
@onready var _tracer: Line2D = $Tracer


func _ready() -> void:
	_flash.visible = false
	_tracer.top_level = true
	_tracer.visible = false


func _physics_process(delta: float) -> void:
	_cool -= delta
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_flash.visible = false
			_tracer.visible = false
	if _player != null and not _player.is_driving() and Input.is_action_just_pressed(&"shoot") and _cool <= 0.0:
		fire(get_global_mouse_position())


## Fires toward `target`; returns what the bullet hit, or null.
func fire(target: Vector2) -> Object:
	_cool = FIRE_COOLDOWN
	var from := global_position
	var end := from + (target - from).normalized() * RANGE
	var q := PhysicsRayQueryParameters2D.create(from, end)
	if _player != null:
		q.exclude = [_player.get_rid()]
	var res := get_world_2d().direct_space_state.intersect_ray(q)
	var hit: Object = res.get("collider")
	if not res.is_empty():
		end = res.position

	_tracer.points = PackedVector2Array([from, end])
	_tracer.visible = true
	_flash.visible = true
	_flash_left = FLASH_TIME

	var witnessed := false
	for p in get_tree().get_nodes_in_group(&"pedestrians"):
		var ped := p as Pedestrian
		if ped.is_down() or ped.global_position.distance_to(from) > WITNESS_RADIUS:
			continue
		witnessed = true
		ped.scare(from)
	if hit is Pedestrian:
		(hit as Pedestrian).shot(from)
	if witnessed:
		Game.wanted.add_heat(HEAT_PER_SHOT)
	return hit
