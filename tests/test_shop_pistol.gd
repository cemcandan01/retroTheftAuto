extends GutTest

const ShopScene := preload("res://scenes/shop.tscn")
const PlayerScene := preload("res://scenes/player.tscn")
const PedScene := preload("res://scenes/pedestrian.tscn")


func before_each() -> void:
	Game.wanted = WantedSystem.new()
	Game.cash = 0


func test_standing_at_shop_door_robs_it() -> void:
	var shop: Shop = add_child_autofree(ShopScene.instantiate())
	var p: Player = add_child_autofree(PlayerScene.instantiate())
	p.position = shop.door_position()
	await wait_seconds(Robbery.DURATION + 0.5)
	assert_eq(Game.cash, Robbery.PAYOUT)
	assert_gte(Game.wanted.stars, 2, "robbery start adds 4 heat")


func test_pistol_drops_pedestrian_in_line_of_fire() -> void:
	var p: Player = add_child_autofree(PlayerScene.instantiate())
	var ped: Pedestrian = PedScene.instantiate()
	ped.position = Vector2(100, 0)
	add_child_autofree(ped)
	await wait_physics_frames(2)
	var hit := p.get_node("Pistol").fire(Vector2(200, 0)) as Object
	assert_eq(hit, ped)
	await wait_physics_frames(1)
	assert_true(ped.is_down())
	assert_gt(Game.wanted.heat, 0.0)


func test_pistol_shot_scares_nearby_pedestrians() -> void:
	var p: Player = add_child_autofree(PlayerScene.instantiate())
	var ped: Pedestrian = PedScene.instantiate()
	ped.position = Vector2(0, 80)
	add_child_autofree(ped)
	await wait_physics_frames(2)
	p.get_node("Pistol").fire(Vector2(-200, -200))
	await wait_physics_frames(20)
	assert_gt(ped.position.y, 90.0, "ran away from the shooter")
