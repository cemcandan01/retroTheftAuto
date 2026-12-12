extends Node
## Autoload `Game`: run-wide state shared by scenes.

signal cash_changed(cash: int)

var cash: int = 0
var wanted := WantedSystem.new()
# Set by police each frame they can see the player (Task 7).
var police_sees_player := false


func add_cash(n: int) -> void:
	cash += n
	cash_changed.emit(cash)


func _process(delta: float) -> void:
	wanted.tick(delta, police_sees_player)
