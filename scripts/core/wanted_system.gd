class_name WantedSystem
extends RefCounted
## Heat → wanted stars. Heat decays only after the player has been unseen a while.

signal stars_changed(stars: int)

const STAR_THRESHOLDS: Array[float] = [1.0, 4.0, 8.0]
const MAX_HEAT := 12.0
const DECAY_DELAY := 5.0
const DECAY_RATE := 0.5

var heat: float = 0.0
var stars: int = 0
var _unseen_time: float = 0.0


func add_heat(amount: float) -> void:
	heat = clampf(heat + amount, 0.0, MAX_HEAT)
	_update_stars()


func tick(dt: float, seen_by_police: bool) -> void:
	if seen_by_police:
		_unseen_time = 0.0
		return
	_unseen_time += dt
	if _unseen_time >= DECAY_DELAY and heat > 0.0:
		heat = maxf(heat - DECAY_RATE * dt, 0.0)
		_update_stars()


func _update_stars() -> void:
	var s := 0
	for t in STAR_THRESHOLDS:
		if heat >= t:
			s += 1
	if s != stars:
		stars = s
		stars_changed.emit(stars)
