extends Node2D
## Throwaway driving sandbox: walled lot with blocks to drift around.

const SIZE := Vector2(1600, 1000)
const WALL := 24.0
const BLOCKS: Array[Rect2] = [
	Rect2(300, 250, 240, 160), Rect2(800, 200, 160, 320), Rect2(1150, 550, 260, 180),
	Rect2(450, 650, 200, 120),
]


func _ready() -> void:
	var floor_rect := ColorRect.new()
	floor_rect.size = SIZE
	floor_rect.color = Color("211d3a")
	floor_rect.z_index = -10
	add_child(floor_rect)
	for r in [
		Rect2(-WALL, -WALL, SIZE.x + WALL * 2, WALL), Rect2(-WALL, SIZE.y, SIZE.x + WALL * 2, WALL),
		Rect2(-WALL, 0, WALL, SIZE.y), Rect2(SIZE.x, 0, WALL, SIZE.y),
	]:
		_block(r, Color("40406e"))
	for r in BLOCKS:
		_block(r, Color("2e2a52"))
	# Parked car with an NPC behind the wheel, to try stealing.
	var npc := Node.new()
	npc.name = "Npc"
	$NpcCar.add_child(npc)
	$NpcCar.driver = npc


func _block(r: Rect2, color: Color) -> void:
	var body := StaticBody2D.new()
	body.position = r.get_center()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	body.add_child(shape)
	var vis := ColorRect.new()
	vis.size = r.size
	vis.position = -r.size / 2.0
	vis.color = color
	body.add_child(vis)
	add_child(body)
