extends RefCounted
## Aim tuning. A mouse or light gun puts the crosshair where it points; a stick
## sets its speed, since a stick springs back to the middle when let go.

const EDGE_MARGIN := 34.0     # the stick keeps the whole crosshair on screen
const STICK_DEADZONE := 0.14
const STICK_CURVE := 1.7
const STICK_SPEED := 820.0
const STICK_BOOST := 0.75      # extra speed after holding the stick at full tilt
const BOOST_TIME := 0.45
const BOOST_FROM := 0.9        # tilt that starts building the extra speed
const BOOST_KEEP := 0.75       # tilt below which it is lost; a thumb wavers
const GRIP_TIME := 0.1         # seconds for the slowdown on a target to take hold or let go
const TARGET_SLOWDOWN := 0.28  # stick speed multiplier on a target or bonus item; lower is stickier
const TRACKING := 1.3          # on a moving target, full tilt is at least this much faster than it
const STICK_HIT_BONUS := 1.18  # targets are this much larger for stick players

## The aim assist setting: how much of its speed the stick keeps on a target,
## and how much larger targets are for stick players.
const ASSIST := {
	"Off": {"slowdown": 1.0, "hit_bonus": 1.0},
	"Low": {"slowdown": 0.55, "hit_bonus": 1.08},
	"Normal": {"slowdown": TARGET_SLOWDOWN, "hit_bonus": STICK_HIT_BONUS},
	"High": {"slowdown": 0.18, "hit_bonus": 1.3},
}


## How much of its speed the stick keeps while the scope is up. 1 is no slowdown.
## This matches how the scope felt when it turned the view: the further a level
## zooms, the finer the aim.
static func scoped_stick_scale(scope_fov: float, normal_fov: float) -> float:
	return scope_fov / normal_fov


## Pixels per second. target_speed is how fast the target under the crosshair
## moves across the screen, so that slowing down never lets it get away.
## speed_scale is the stick speed setting, and slowdown comes from ASSIST.
static func stick_velocity(raw: Vector2, held: float, over_target: bool, target_speed := 0.0, speed_scale := 1.0, slowdown := TARGET_SLOWDOWN) -> Vector2:
	var tilt := raw.length()
	if tilt <= STICK_DEADZONE:
		return Vector2.ZERO
	var amount := clampf((tilt - STICK_DEADZONE) / (1.0 - STICK_DEADZONE), 0.0, 1.0)
	var curve := pow(amount, STICK_CURVE)
	var top := STICK_SPEED * speed_scale
	var speed := top * (1.0 + STICK_BOOST * clampf(held / BOOST_TIME, 0.0, 1.0))
	if over_target:
		# The boost does not count here, or it would cancel the slowdown.
		speed = clampf(target_speed * TRACKING, top * slowdown, speed)
	return raw.normalized() * speed * curve
