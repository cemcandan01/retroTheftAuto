class_name Car
extends CharacterBody2D
## Drivable car. Rules live in CarModel; this node feeds it input and resolves collisions.

signal entered(by: Node)
signal impact(strength: float)

const BOUNCE := 0.4  # share of into-wall speed kept, reflected
const WALL_FRICTION := 0.8  # share of along-wall speed kept on a hit
const PED_DRAG := 0.85  # speed kept when running someone over
const CRASH_SCARE_SPEED := 80.0
const SCARE_RADIUS := 120.0
const SKID_LATERAL := 60.0
const MAX_SKID_LINES := 40
const EXIT_OFFSET := 22.0
const EXIT_CLEARANCE := 6.0  # radius that must be free where the driver steps out
const RAM_TRANSFER := 0.6  # share of into-speed passed to a car we hit

var model := CarModel.new()
var driver: Node = null
# Non-player control (traffic, police, tests).
var ai_throttle: float = 0.0
var ai_steer: float = 0.0
var ai_handbrake: bool = false

var _exit_probe := CircleShape2D.new()  # a person's footprint, a bit larger than the player's
var _skid: Line2D = null
var _skid_lines: Array[Line2D] = []

@onready var _shape: CollisionShape2D = $Shape


func _init() -> void:
	_exit_probe.radius = EXIT_CLEARANCE


func half_length() -> float:
	return (_shape.shape as RectangleShape2D).size.x / 2.0


func is_player_driven() -> bool:
	return driver is Player


func enter(p: Node) -> void:
	if driver != null and driver != p:
		_eject_npc(driver)
		Game.wanted.add_heat(1)
	driver = p
	ai_throttle = 0.0
	ai_steer = 0.0
	ai_handbrake = false
	entered.emit(p)


## Frees the driver seat and returns a spot beside the car (left, right, then back) where a
## person fits. Returns Vector2.INF and keeps the driver if the car is boxed in.
func exit() -> Vector2:
	var fwd := Vector2.from_angle(rotation)
	var side := fwd.orthogonal()
	var space := get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _exit_probe
	q.exclude = [get_rid()]
	for offset in [-side * EXIT_OFFSET, side * EXIT_OFFSET, -fwd * (half_length() + 10.0)]:
		q.transform = Transform2D(0.0, global_position + offset)
		if space.intersect_shape(q, 1).is_empty():
			driver = null
			return q.transform.origin
	return Vector2.INF


func _physics_process(delta: float) -> void:
	var throttle := ai_throttle
	var steer := ai_steer
	var handbrake := ai_handbrake
	if is_player_driven():
		throttle = Input.get_axis(&"brake", &"accelerate")
		steer = Input.get_axis(&"steer_left", &"steer_right")
		handbrake = Input.is_action_pressed(&"handbrake")

	var r := model.step(velocity, rotation, throttle, steer, handbrake, delta)
	velocity = r.velocity
	rotation = r.heading
	var before := velocity
	move_and_slide()
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var n := col.get_normal()
		var into := -before.dot(n)
		var hit := col.get_collider()
		if hit is Pedestrian:
			(hit as Pedestrian).hit_by_car(self, before.length())
			velocity = before * PED_DRAG
			continue
		if into > 0.0:
			if hit is Car:
				(hit as Car).velocity -= n * into * RAM_TRANSFER
			var along := before + n * into
			velocity = along * WALL_FRICTION + n * into * BOUNCE
			impact.emit(into)
			if into > CRASH_SCARE_SPEED:
				_scare_pedestrians()
			break
	_update_skids(handbrake)


func _update_skids(handbrake: bool) -> void:
	var lateral := absf(velocity.dot(Vector2.from_angle(rotation).orthogonal()))
	if lateral > SKID_LATERAL or handbrake and velocity.length() > SKID_LATERAL:
		if _skid == null:
			_skid = Line2D.new()
			_skid.top_level = true
			_skid.width = 3.0
			_skid.default_color = Color(0.04, 0.04, 0.08, 0.55)
			_skid.z_index = -1
			add_child(_skid)
			_skid_lines.append(_skid)
			if _skid_lines.size() > MAX_SKID_LINES:
				_skid_lines.pop_front().queue_free()
		_skid.add_point(global_position - Vector2.from_angle(rotation) * half_length() * 0.6)
	else:
		_skid = null


func _eject_npc(npc: Node) -> void:
	var spot := exit()
	if spot == Vector2.INF:
		spot = global_position
	if npc.has_method("ejected_at"):
		npc.call("ejected_at", spot)
	elif npc.get_parent() == self:
		npc.queue_free()


func _scare_pedestrians() -> void:
	for p in get_tree().get_nodes_in_group(&"pedestrians"):
		if (p as Node2D).global_position.distance_to(global_position) < SCARE_RADIUS:
			p.scare(global_position)
