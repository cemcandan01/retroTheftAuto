extends GutTest

const PlayerScene := preload("res://scenes/player.tscn")
const PoliceScene := preload("res://scenes/police_car.tscn")


func before_each() -> void:
	Game.wanted = WantedSystem.new()
	Game.cash = 0


func after_each() -> void:
	Game.wanted = WantedSystem.new()
	Game.police_sees_player = false


func _spawner(p: Player) -> PoliceSpawner:
	var s := PoliceSpawner.new()
	s.player = p
	s.spawn_points = [Vector2(900, 0), Vector2(-900, 0), Vector2(0, 900), Vector2(0, -900)]
	s.respawn_point = Vector2(50, 50)
	s.spawn_interval = 0.05
	return s


func test_spawner_keeps_two_per_star() -> void:
	var p: Player = add_child_autofree(PlayerScene.instantiate())
	var s: PoliceSpawner = add_child_autofree(_spawner(p))
	Game.wanted.add_heat(4)
	await wait_seconds(0.6)
	assert_eq(s.police_count(), 4)


func test_despawns_offscreen_at_zero_stars() -> void:
	var p: Player = add_child_autofree(PlayerScene.instantiate())
	var s: PoliceSpawner = add_child_autofree(_spawner(p))
	Game.wanted.add_heat(1)
	await wait_seconds(0.3)
	assert_eq(s.police_count(), 2)
	Game.wanted = WantedSystem.new()
	await wait_seconds(0.3)
	assert_eq(s.police_count(), 0)


func test_busted_on_foot_halves_cash_and_resets() -> void:
	var p: Player = add_child_autofree(PlayerScene.instantiate())
	var s: PoliceSpawner = add_child_autofree(_spawner(p))
	s.spawn_interval = 999.0
	Game.cash = 800
	Game.wanted.add_heat(1)
	var cop: Car = PoliceScene.instantiate()
	cop.position = Vector2(28, 0)
	s.adopt(cop)
	await wait_seconds(PoliceSpawner.BUST_TIME + 0.4)
	assert_eq(Game.cash, 400)
	assert_eq(Game.wanted.stars, 0)
	assert_eq(p.global_position, Vector2(50, 50))


func test_police_drives_toward_player() -> void:
	var p: Player = add_child_autofree(PlayerScene.instantiate())
	p.position = Vector2(500, 0)
	var cop: Car = PoliceScene.instantiate()
	(cop.get_node("Driver") as PoliceDriver).player = p
	add_child_autofree(cop)
	await wait_seconds(1.5)
	assert_lt(cop.position.distance_to(p.position), 350.0)


func test_siren_alternates() -> void:
	var cop: Car = add_child_autofree(PoliceScene.instantiate())
	var red: PointLight2D = cop.get_node("SirenRed")
	var first := red.visible
	await wait_seconds(0.2)  # 4 Hz → each colour lasts 0.125s
	assert_ne(red.visible, first)


func test_line_of_sight_marks_seen() -> void:
	var p: Player = add_child_autofree(PlayerScene.instantiate())
	var s: PoliceSpawner = add_child_autofree(_spawner(p))
	s.spawn_interval = 999.0
	Game.wanted.add_heat(1)
	var cop: Car = PoliceScene.instantiate()
	cop.position = Vector2(150, 0)
	s.adopt(cop)
	await wait_physics_frames(3)
	assert_true(Game.police_sees_player)
