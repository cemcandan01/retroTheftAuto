class_name PoliceSpawner
extends Node
## Keeps 2 cruisers per wanted star alive, reports police line of sight to Game,
## and busts the player when a cop pins them on foot.

const PoliceScene := preload("res://scenes/police_car.tscn")
const PER_STAR := 2
const OFFSCREEN := 420.0
const SIGHT_RANGE := 320.0
const BUST_RANGE := 20.0  # from the cruiser's outline
const BUST_TIME := 1.5

var player: Player
var spawn_points: Array[Vector2] = []
var respawn_point := Vector2.ZERO
var spawn_interval := 1.0
var world: Node  # where cruisers live; defaults to our parent

var _police: Array[Car] = []
var _spawn_cd := 0.0
var _bust_t := 0.0


func _ready() -> void:
	if world == null:
		world = get_parent()


func police_count() -> int:
	_prune()
	return _police.size()


func adopt(car: Car) -> void:
	var drv := car.get_node(^"Driver") as PoliceDriver
	drv.player = player
	car.driver = drv
	_police.append(car)
	if car.get_parent() == null:
		world.add_child.call_deferred(car)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	_prune()
	var want := Game.wanted.stars * PER_STAR
	if _police.size() < want:
		_spawn_cd -= delta
		if _spawn_cd <= 0.0:
			_spawn_cd = spawn_interval
			_spawn()
	elif _police.size() > want:
		for c in _police:
			if c.global_position.distance_to(_player_pos()) > OFFSCREEN:
				_police.erase(c)
				c.queue_free()
				break
	Game.police_sees_player = _police.any(_sees)
	_check_bust(delta)


func _player_pos() -> Vector2:
	return player.car.global_position if player.is_driving() else player.global_position


func _prune() -> void:
	_police = _police.filter(_is_active_cop)


func _is_active_cop(c: Car) -> bool:
	return is_instance_valid(c) and not c.is_queued_for_deletion() and c.driver is PoliceDriver


func _spawn() -> void:
	var pos := _player_pos()
	var best := Vector2.INF
	for p in spawn_points:
		if p.distance_to(pos) > OFFSCREEN and (best == Vector2.INF or p.distance_to(pos) < best.distance_to(pos)):
			best = p
	if best == Vector2.INF:
		return
	var car: Car = PoliceScene.instantiate()
	car.position = best
	car.rotation = (pos - best).angle()
	adopt(car)


func _sees(c: Car) -> bool:
	if not c.is_inside_tree() or c.global_position.distance_to(_player_pos()) > SIGHT_RANGE:
		return false
	var q := PhysicsRayQueryParameters2D.create(c.global_position, _player_pos())
	q.exclude = [c.get_rid()]
	var hit: Object = c.get_world_2d().direct_space_state.intersect_ray(q).get("collider")
	return hit == null or hit == player or hit == player.car


func _check_bust(delta: float) -> void:
	var pinned := false
	if not player.is_driving():
		for c in _police:
			if c.is_inside_tree() and c.global_position.distance_to(player.global_position) - c.half_length() <= BUST_RANGE:
				pinned = true
				break
	_bust_t = _bust_t + delta if pinned else 0.0
	if _bust_t >= BUST_TIME:
		_bust()


func _bust() -> void:
	_bust_t = 0.0
	Game.add_cash(-Game.cash / 2)
	Game.wanted = WantedSystem.new()
	Game.police_sees_player = false
	player.global_position = respawn_point
	for c in _police:
		c.queue_free()
	_police.clear()
