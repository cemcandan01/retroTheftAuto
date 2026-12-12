extends GutTest

const DT := 1.0 / 60.0

var r: Robbery


func before_each() -> void:
	r = Robbery.new()


func _run(seconds: float, inside: bool) -> int:
	var paid := 0
	for i in int(round(seconds / DT)):
		paid += r.tick(DT, inside)
	return paid


func test_pays_after_duration() -> void:
	assert_eq(_run(Robbery.DURATION + 0.05, true), Robbery.PAYOUT)
	assert_eq(_run(10.0, true), 0, "pays only once")


func test_cancel_pays_nothing() -> void:
	assert_eq(_run(2.0, true), 0)
	assert_eq(_run(3.0, false), 0)
	assert_eq(r.progress, 0.0)


func test_cooldown_blocks() -> void:
	_run(Robbery.DURATION + 0.05, true)
	_run(0.5, false)
	assert_eq(_run(Robbery.DURATION + 0.05, true), 0, "blocked during cooldown")
	_run(Robbery.COOLDOWN, false)
	assert_eq(_run(Robbery.DURATION + 0.05, true), Robbery.PAYOUT, "available again after cooldown")


func test_started_reports_first_tick_only() -> void:
	assert_false(r.is_active())
	r.tick(DT, true)
	assert_true(r.is_active())
	r.tick(DT, false)
	assert_false(r.is_active())
