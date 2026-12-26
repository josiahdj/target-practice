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
const TARGET_SLOWDOWN := 0.28  # stick speed multiplier on a target or bonus item; lower is stickier
const TRACKING := 1.3          # on a moving target, full tilt is at least this much faster than it
const STICK_HIT_BONUS := 1.18  # targets are this much larger for stick players


## Pixels per second. target_speed is how fast the target under the crosshair
## moves across the screen, so that slowing down never lets it get away.
static func stick_velocity(raw: Vector2, held: float, over_target: bool, target_speed := 0.0) -> Vector2:
	var tilt := raw.length()
	if tilt <= STICK_DEADZONE:
		return Vector2.ZERO
	var amount := clampf((tilt - STICK_DEADZONE) / (1.0 - STICK_DEADZONE), 0.0, 1.0)
	var curve := pow(amount, STICK_CURVE)
	var speed := STICK_SPEED * (1.0 + STICK_BOOST * clampf(held / BOOST_TIME, 0.0, 1.0))
	if over_target:
		# The boost does not count here, or it would cancel the slowdown.
		speed = clampf(target_speed * TRACKING, STICK_SPEED * TARGET_SLOWDOWN, speed)
	return raw.normalized() * speed * curve
