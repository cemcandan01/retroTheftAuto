extends Node2D
## Builds the neighborhood at runtime from CityLayout: ground tiles, buildings, shops,
## street lamps, traffic, pedestrians, player and camera.

const CarScene := preload("res://scenes/car.tscn")
const PlayerScene := preload("res://scenes/player.tscn")
const PedScene := preload("res://scenes/pedestrian.tscn")
const GLOW := preload("res://art/lights/glow.png")
const SHOP_TEXTURES: Array[Texture2D] = [preload("res://art/style/building_mart.png"), preload("res://art/style/building_stop.png")]
const SHOP_NORMALS: Array[Texture2D] = [preload("res://art/style/building_mart_n.png"), preload("res://art/style/building_stop_n.png")]

const SHOP_BLOCKS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 3)]
const TRAFFIC_BLOCKS: Array[Vector2i] = [Vector2i(1, 2), Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 3), Vector2i(0, 2), Vector2i(2, 0)]
const PEDESTRIANS := 20
const ALLEY := 16.0

var _world: Node2D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1986
	_build_ground()
	_world = Node2D.new()
	_world.name = "World"
	_world.y_sort_enabled = true
	add_child(_world)
	_build_bounds()
	for by in CityLayout.BLOCKS:
		for bx in CityLayout.BLOCKS:
			var b := Vector2i(bx, by)
			if b in SHOP_BLOCKS:
				_build_shop_lot(b)
			else:
				_build_buildings(b)
			_build_lamps(b)
	_spawn_traffic()
	_spawn_pedestrians()
	_spawn_player()
	add_child(DayNight.new())


func _build_ground() -> void:
	var src := TileSetAtlasSource.new()
	src.texture = preload("res://art/tiles/city.png")
	src.texture_region_size = Vector2i.ONE * CityLayout.TILE
	for i in 7:
		src.create_tile(Vector2i(i, 0))
	var ts := TileSet.new()
	ts.tile_size = Vector2i.ONE * CityLayout.TILE
	ts.add_source(src, 0)
	var layer := TileMapLayer.new()
	layer.name = "Ground"
	layer.tile_set = ts
	layer.z_index = -10
	var n := CityLayout.map_tiles()
	for y in n:
		for x in n:
			layer.set_cell(Vector2i(x, y), 0, Vector2i(CityLayout.tile_at(Vector2i(x, y)), 0))
	add_child(layer)


func _build_bounds() -> void:
	var m := CityLayout.map_rect()
	var edges: Array[Rect2] = [
		Rect2(m.position.x - 32, m.position.y - 32, m.size.x + 64, 32),
		Rect2(m.position.x - 32, m.end.y, m.size.x + 64, 32),
		Rect2(m.position.x - 32, m.position.y, 32, m.size.y),
		Rect2(m.end.x, m.position.y, 32, m.size.y),
	]
	for r in edges:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = r.size
		shape.shape = rect
		shape.position = r.get_center()
		body.add_child(shape)
		add_child(body)


func _build_buildings(b: Vector2i) -> void:
	var lot := CityLayout.lot_rect(b)
	var pieces: Array[Rect2] = []
	match _rng.randi() % 3:
		0:
			pieces = _split(lot, true)
		1:
			pieces = _split(lot, false)
		_:
			for half in _split(lot, true):
				pieces.append_array(_split(half, false))
	for p in pieces:
		var bld := Building.new()
		bld.setup(p, _rng.randi())
		_world.add_child(bld)


func _split(r: Rect2, vertical: bool) -> Array[Rect2]:
	var t := _rng.randf_range(0.35, 0.65)
	if vertical:
		var w := roundf((r.size.x - ALLEY) * t)
		return [Rect2(r.position, Vector2(w, r.size.y)), Rect2(r.position + Vector2(w + ALLEY, 0), Vector2(r.size.x - w - ALLEY, r.size.y))]
	var h := roundf((r.size.y - ALLEY) * t)
	return [Rect2(r.position, Vector2(r.size.x, h)), Rect2(r.position + Vector2(0, h + ALLEY), Vector2(r.size.x, r.size.y - h - ALLEY))]


## Parking lot with a shop at the back and a parked car out front.
func _build_shop_lot(b: Vector2i) -> void:
	var lot := CityLayout.lot_rect(b)
	var i := SHOP_BLOCKS.find(b)
	var shop := StaticBody2D.new()
	shop.add_to_group(&"shops")
	shop.position = Vector2(lot.get_center().x, lot.position.y + 56)
	var tex := CanvasTexture.new()
	tex.diffuse_texture = SHOP_TEXTURES[i]
	tex.normal_texture = SHOP_NORMALS[i]
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.scale = Vector2(2, 2)
	shop.add_child(spr)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(80, 72)
	shape.shape = rect
	shop.add_child(shape)
	var neon := PointLight2D.new()
	neon.texture = GLOW
	neon.color = Color("e63e6d") if i == 0 else Color("39c5ff")
	neon.energy = 1.6
	neon.texture_scale = 2.0
	neon.position = Vector2(0, 50)
	neon.add_to_group(&"night_lights")
	shop.add_child(neon)
	_world.add_child(shop)
	var car: Car = CarScene.instantiate()
	car.position = lot.get_center() + Vector2(-60, 60)
	car.rotation = -PI / 2
	_world.add_child(car)


func _build_lamps(b: Vector2i) -> void:
	var ring := CityLayout.sidewalk_ring(b)
	for corner in [ring[0], ring[2]]:
		var lamp := PointLight2D.new()
		lamp.texture = GLOW
		lamp.texture_scale = 3.2
		lamp.color = Color("ffc94a")
		lamp.energy = 1.5
		lamp.shadow_enabled = true
		lamp.shadow_filter = Light2D.SHADOW_FILTER_PCF5
		lamp.position = corner
		lamp.add_to_group(&"night_lights")
		_world.add_child(lamp)
		var post := LampPost.new()
		post.position = corner
		_world.add_child(post)


func _spawn_traffic() -> void:
	for b in TRAFFIC_BLOCKS:
		var route := CityLayout.traffic_loop(b)
		var car: Car = CarScene.instantiate()
		car.position = route[0].lerp(route[1], 0.3)
		car.rotation = (route[1] - route[0]).angle()
		var drv := TrafficDriver.new()
		drv.name = "Driver"
		drv.route = route
		car.add_child(drv)
		car.driver = drv
		_world.add_child(car)


func _spawn_pedestrians() -> void:
	for i in PEDESTRIANS:
		var b := Vector2i(_rng.randi() % CityLayout.BLOCKS, _rng.randi() % CityLayout.BLOCKS)
		var ring := CityLayout.sidewalk_ring(b)
		var k := _rng.randi() % 4
		var ped: Pedestrian = PedScene.instantiate()
		ped.route = ring
		ped.position = ring[k].lerp(ring[(k + 1) % 4], _rng.randf())
		_world.add_child(ped)


func _spawn_player() -> void:
	var ring := CityLayout.sidewalk_ring(Vector2i(0, 0))
	var p: Player = PlayerScene.instantiate()
	p.position = ring[0].lerp(ring[1], 0.5)
	_world.add_child(p)
	var parked: Car = CarScene.instantiate()
	parked.position = Vector2(p.position.x, float(CityLayout.ROAD - 1) * CityLayout.TILE)
	_world.add_child(parked)
	var cam := GameCamera.new()
	cam.player = p
	var m := CityLayout.map_rect()
	cam.limit_left = int(m.position.x)
	cam.limit_top = int(m.position.y)
	cam.limit_right = int(m.end.x)
	cam.limit_bottom = int(m.end.y)
	add_child(cam)
	cam.make_current()
