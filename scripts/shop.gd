class_name Shop
extends StaticBody2D
## Robbable shop. Standing on the door mat runs a Robbery; starting one raises heat.

signal robbery_progress(ratio: float)
signal robbed(amount: int)

const TEXTURES: Array[Texture2D] = [preload("res://art/style/building_mart.png"), preload("res://art/style/building_stop.png")]
const NORMALS: Array[Texture2D] = [preload("res://art/style/building_mart_n.png"), preload("res://art/style/building_stop_n.png")]
const NEON: Array[Color] = [Color("e63e6d"), Color("39c5ff")]
const START_HEAT := 4.0

@export_range(0, 1) var variant: int = 0

var robbery := Robbery.new()
var _player_inside := false


func _ready() -> void:
	add_to_group(&"shops")
	var tex := CanvasTexture.new()
	tex.diffuse_texture = TEXTURES[variant]
	tex.normal_texture = NORMALS[variant]
	$Sprite.texture = tex
	$Neon.color = NEON[variant]
	$Door.body_entered.connect(func(b: Node2D) -> void: if b is Player: _player_inside = true)
	$Door.body_exited.connect(func(b: Node2D) -> void: if b is Player: _player_inside = false)


func door_position() -> Vector2:
	return $Door.global_position


func _physics_process(delta: float) -> void:
	var was_active := robbery.is_active()
	var paid := robbery.tick(delta, _player_inside)
	if robbery.is_active() and not was_active:
		Game.wanted.add_heat(START_HEAT)
	if paid > 0:
		Game.add_cash(paid)
		robbed.emit(paid)
	if robbery.is_active() or was_active:
		robbery_progress.emit(robbery.progress / Robbery.DURATION)
