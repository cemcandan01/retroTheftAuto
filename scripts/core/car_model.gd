class_name CarModel
extends RefCounted
## Arcade top-down car: velocity split into forward/lateral parts,
## lateral grip drops on handbrake for drifts.

@export var max_speed: float = 260.0
@export var accel: float = 400.0
@export var brake_force: float = 600.0
@export var turn_rate: float = 3.2  # rad/s at full grip
@export var grip: float = 8.0
@export var drift_grip: float = 1.5

const ROLLING_DRAG := 0.5  # fraction of forward speed lost per second
const REVERSE_FACTOR := 0.3
const FULL_TURN_SPEED := 80.0
const STOP_EPSILON := 1.0

# Holding brake from forward motion stops the car; reverse needs a fresh press.
var _brake_hold := false


func step(velocity: Vector2, heading: float, throttle: float, steer: float, handbrake: bool, dt: float) -> Dictionary:
	var forward := Vector2.from_angle(heading)
	var right := forward.orthogonal()
	var fwd_speed := velocity.dot(forward)
	var lat_speed := velocity.dot(right)

	heading += steer * turn_rate * clampf(fwd_speed / FULL_TURN_SPEED, -1.0, 1.0) * dt

	if throttle < 0.0 and fwd_speed > STOP_EPSILON:
		_brake_hold = true
	elif throttle >= 0.0:
		_brake_hold = false

	if throttle > 0.0 and fwd_speed < 0.0 or throttle < 0.0 and fwd_speed > 0.0:
		var braked := move_toward(fwd_speed, 0.0, brake_force * absf(throttle) * dt)
		fwd_speed = braked
	elif throttle < 0.0 and _brake_hold:
		fwd_speed = 0.0
	else:
		fwd_speed += throttle * accel * dt

	fwd_speed -= fwd_speed * ROLLING_DRAG * dt
	fwd_speed = clampf(fwd_speed, -max_speed * REVERSE_FACTOR, max_speed)
	lat_speed *= exp(-(drift_grip if handbrake else grip) * dt)

	# Velocity keeps the old frame; next step sees it as lateral to the new
	# heading, and grip bleeds that off — that's what makes turns bite or slide.
	return {"velocity": forward * fwd_speed + right * lat_speed, "heading": heading}
