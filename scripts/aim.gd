extends RefCounted
## Aim tuning. Mouse and gyro move the crosshair directly; a stick sets its speed.

const MIN_AIM_SPEED := 0.4
const MAX_AIM_SPEED := 2.5
const EDGE_MARGIN := 34.0     # keeps the whole crosshair on screen
const STICK_DEADZONE := 0.14
const STICK_CURVE := 1.7
const STICK_SPEED := 820.0
const STICK_BOOST := 0.75      # extra speed after holding the stick at full tilt
const BOOST_TIME := 0.45
const TARGET_SLOWDOWN := 0.5   # stick speed multiplier while over a target
const STICK_HIT_BONUS := 1.18  # targets are this much larger for stick players


static func stick_velocity(raw: Vector2, held: float, over_target: bool) -> Vector2:
	var tilt := raw.length()
	if tilt <= STICK_DEADZONE:
		return Vector2.ZERO
	var amount := clampf((tilt - STICK_DEADZONE) / (1.0 - STICK_DEADZONE), 0.0, 1.0)
	var speed := STICK_SPEED * pow(amount, STICK_CURVE)
	speed *= 1.0 + STICK_BOOST * clampf(held / BOOST_TIME, 0.0, 1.0)
	if over_target:
		speed *= TARGET_SLOWDOWN
	return raw.normalized() * speed
