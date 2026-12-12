class_name LampPost
extends Node2D
## Street lamp head; drawn unshaded so the bulb reads at night.


func _ready() -> void:
	material = CanvasItemMaterial.new()
	(material as CanvasItemMaterial).light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED


func _draw() -> void:
	draw_circle(Vector2.ZERO, 3.0, Color("0b0a14"))
	draw_circle(Vector2.ZERO, 1.5, Color("fff3a0"))
