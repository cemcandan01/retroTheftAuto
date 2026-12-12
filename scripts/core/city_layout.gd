class_name CityLayout
extends RefCounted
## Grid of square blocks separated by 4-tile roads. Each block: sidewalk ring around a lot.
## Pure layout math, shared by the city builder, traffic and pedestrians.

const TILE := 16
const ROAD := 4
const LOT := 18
const PERIOD := ROAD + 1 + LOT + 1
const BLOCKS := 4

# Atlas column in art/tiles/city.png.
const TILE_ROAD := 0
const TILE_DASH_H := 1
const TILE_DASH_V := 2
const TILE_SIDEWALK := 3
const TILE_LOT := 4
const TILE_CROSS_V := 5
const TILE_CROSS_H := 6


static func map_tiles() -> int:
	return BLOCKS * PERIOD + ROAD


static func map_rect() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2.ONE * map_tiles() * TILE)


static func tile_at(c: Vector2i) -> int:
	var mx := c.x % PERIOD
	var my := c.y % PERIOD
	var road_x := mx < ROAD  # inside a vertical road
	var road_y := my < ROAD  # inside a horizontal road
	if road_x and road_y:
		return TILE_ROAD
	if road_x:
		if my == ROAD or my == PERIOD - 1:
			return TILE_CROSS_V
		return TILE_DASH_V if mx == ROAD / 2 else TILE_ROAD
	if road_y:
		if mx == ROAD or mx == PERIOD - 1:
			return TILE_CROSS_H
		return TILE_DASH_H if my == ROAD / 2 else TILE_ROAD
	if mx == ROAD or mx == PERIOD - 1 or my == ROAD or my == PERIOD - 1:
		return TILE_SIDEWALK
	return TILE_LOT


static func lot_rect(block: Vector2i) -> Rect2:
	var origin := Vector2(block * PERIOD + Vector2i.ONE * (ROAD + 1)) * TILE
	return Rect2(origin, Vector2.ONE * LOT * TILE)


## Clockwise loop around a block in the right-hand lanes: east on top, south on the right,
## west on the bottom, north on the left. Corners only.
static func traffic_loop(block: Vector2i) -> Array[Vector2]:
	var left := float(block.x * PERIOD + 3) * TILE
	var right := float((block.x + 1) * PERIOD + 1) * TILE
	var top := float(block.y * PERIOD + 3) * TILE
	var bottom := float((block.y + 1) * PERIOD + 1) * TILE
	return [Vector2(left, top), Vector2(right, top), Vector2(right, bottom), Vector2(left, bottom)]


## Corners of the sidewalk ring around a block, clockwise from top-left, tile centres.
static func sidewalk_ring(block: Vector2i) -> Array[Vector2]:
	var half := TILE / 2.0
	var left := float(block.x * PERIOD + ROAD) * TILE + half
	var right := float((block.x + 1) * PERIOD - 1) * TILE + half
	var top := float(block.y * PERIOD + ROAD) * TILE + half
	var bottom := float((block.y + 1) * PERIOD - 1) * TILE + half
	return [Vector2(left, top), Vector2(right, top), Vector2(right, bottom), Vector2(left, bottom)]


## Centre of the road crossing at grid node n (0..BLOCKS on each axis).
static func intersection(n: Vector2i) -> Vector2:
	return (Vector2(n * PERIOD) + Vector2.ONE * ROAD / 2.0) * TILE


static func nearest_intersection(p: Vector2) -> Vector2i:
	var g := (p / TILE - Vector2.ONE * ROAD / 2.0) / PERIOD
	return Vector2i(g.round()).clamp(Vector2i.ZERO, Vector2i.ONE * BLOCKS)


## Next grid node from `from` toward `to`, moving along x first. Every grid edge is a road.
static func step_toward(from: Vector2i, to: Vector2i) -> Vector2i:
	if from.x != to.x:
		return from + Vector2i(signi(to.x - from.x), 0)
	if from.y != to.y:
		return from + Vector2i(0, signi(to.y - from.y))
	return from


static func all_intersections() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for y in BLOCKS + 1:
		for x in BLOCKS + 1:
			out.append(intersection(Vector2i(x, y)))
	return out
