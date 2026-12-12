extends GutTest

var w: WantedSystem


func before_each() -> void:
	w = WantedSystem.new()


func _tick(seconds: float, seen: bool) -> void:
	for i in int(round(seconds * 60.0)):
		w.tick(1.0 / 60.0, seen)


func test_heat_to_stars() -> void:
	w.add_heat(4)
	assert_eq(w.stars, 2)


func test_clamped() -> void:
	w.add_heat(100)
	assert_eq(w.stars, 3)
	_tick(120.0, false)
	assert_eq(w.stars, 0)
	assert_gte(w.heat, 0.0)


func test_no_decay_while_seen() -> void:
	w.add_heat(4)
	_tick(30.0, true)
	assert_eq(w.stars, 2)


func test_decay_after_unseen_5s() -> void:
	w.add_heat(4)
	_tick(4.9, false)
	assert_eq(w.stars, 2, "no decay before 5s unseen")
	_tick(1.0, false)
	assert_eq(w.stars, 1, "decays once 5s pass")


func test_stars_changed_signal() -> void:
	watch_signals(w)
	w.add_heat(1)
	assert_signal_emitted_with_parameters(w, "stars_changed", [1])


func test_game_autoload_cash() -> void:
	var before := Game.cash
	watch_signals(Game)
	Game.add_cash(50)
	assert_eq(Game.cash, before + 50)
	assert_signal_emitted(Game, "cash_changed")
	Game.cash = before


func test_game_ticks_wanted_decay() -> void:
	Game.wanted = WantedSystem.new()
	Game.police_sees_player = false
	Game.wanted.add_heat(1)
	await wait_seconds(WantedSystem.DECAY_DELAY + 2.5)
	assert_eq(Game.wanted.stars, 0, "Game decays heat while unseen")
