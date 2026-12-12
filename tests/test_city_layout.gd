extends GutTest

var L := CityLayout


func test_map_size() -> void:
	assert_eq(L.map_tiles(), L.BLOCKS * L.PERIOD + L.ROAD)


func test_tile_kinds() -> void:
	assert_eq(L.tile_at(Vector2i(0, 10)), L.TILE_ROAD, "left edge is road")
	assert_eq(L.tile_at(Vector2i(L.ROAD, L.ROAD + 5)), L.TILE_SIDEWALK, "first column past road is sidewalk")
	assert_eq(L.tile_at(Vector2i(10, 10)), L.TILE_LOT, "block interior is lot")
	assert_eq(L.tile_at(Vector2i(L.map_tiles() - 1, 10)), L.TILE_ROAD, "right edge is road")


func test_centre_line_on_vertical_road() -> void:
	assert_eq(L.tile_at(Vector2i(2, 10)), L.TILE_DASH_V)


func test_crosswalk_next_to_intersection() -> void:
	assert_eq(L.tile_at(Vector2i(1, L.ROAD)), L.TILE_CROSS_V)


func test_lot_rect_inside_sidewalks() -> void:
	var r := L.lot_rect(Vector2i(0, 0))
	assert_eq(r.position, Vector2(L.ROAD + 1, L.ROAD + 1) * L.TILE)
	assert_eq(r.size, Vector2(L.LOT, L.LOT) * L.TILE)


func test_traffic_loop_corners_on_road() -> void:
	for p in L.traffic_loop(Vector2i(1, 2)):
		assert_true(L.tile_at(Vector2i(p / L.TILE)) in [L.TILE_ROAD, L.TILE_DASH_H, L.TILE_DASH_V, L.TILE_CROSS_H, L.TILE_CROSS_V], "corner %s on road" % p)


func test_traffic_loop_clockwise() -> void:
	var c := L.traffic_loop(Vector2i(0, 0))
	assert_gt(c[1].x, c[0].x, "first leg heads east")
	assert_gt(c[2].y, c[1].y, "second leg heads south")


func test_sidewalk_ring_on_sidewalk() -> void:
	for p in L.sidewalk_ring(Vector2i(3, 1)):
		assert_eq(L.tile_at(Vector2i(p / L.TILE)), L.TILE_SIDEWALK)


func test_intersection_centre_is_road() -> void:
	var p := L.intersection(Vector2i(2, 3))
	assert_eq(L.tile_at(Vector2i(p / L.TILE)), L.TILE_ROAD)


func test_nearest_intersection_round_trips() -> void:
	var n := Vector2i(1, 3)
	assert_eq(L.nearest_intersection(L.intersection(n) + Vector2(30, -20)), n)


func test_nearest_intersection_clamped_to_grid() -> void:
	assert_eq(L.nearest_intersection(Vector2(-500, 99999)), Vector2i(0, L.BLOCKS))


func test_step_toward_moves_one_node() -> void:
	assert_eq(L.step_toward(Vector2i(0, 0), Vector2i(3, 2)), Vector2i(1, 0), "x first")
	assert_eq(L.step_toward(Vector2i(3, 0), Vector2i(3, 2)), Vector2i(3, 1))
	assert_eq(L.step_toward(Vector2i(3, 2), Vector2i(3, 2)), Vector2i(3, 2))
