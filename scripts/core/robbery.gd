class_name Robbery
extends RefCounted
## Shop hold-up: stay at the counter DURATION seconds to get paid; leaving cancels.
## After a payout the shop is closed for COOLDOWN seconds.

const DURATION := 4.0
const PAYOUT := 500
const COOLDOWN := 60.0

var progress: float = 0.0  # seconds held so far
var cooldown: float = 0.0


func is_active() -> bool:
	return progress > 0.0


func tick(dt: float, player_inside: bool) -> int:
	if cooldown > 0.0:
		cooldown = maxf(cooldown - dt, 0.0)
		return 0
	if not player_inside:
		progress = 0.0
		return 0
	progress += dt
	if progress >= DURATION:
		progress = 0.0
		cooldown = COOLDOWN
		return PAYOUT
	return 0
