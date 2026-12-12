extends Node
## Autoload `Game`: run-wide state shared by scenes.

signal cash_changed(cash: int)

var cash: int = 0
var wanted := WantedSystem.new()


func add_cash(n: int) -> void:
	cash += n
	cash_changed.emit(cash)
