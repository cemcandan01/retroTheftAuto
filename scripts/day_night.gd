class_name DayNight
extends CanvasModulate
## Night tint by default; `toggle_daynight` flips to day and hides night-only lights.

const NIGHT := Color("2a2a55")
const DAY := Color("f2ecdf")

var night := true


func _ready() -> void:
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_daynight"):
		night = not night
		_apply()


func _apply() -> void:
	color = NIGHT if night else DAY
	for n in get_tree().get_nodes_in_group(&"night_lights"):
		(n as CanvasItem).visible = night
