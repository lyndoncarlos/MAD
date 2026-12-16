class_name BossScaling
extends RefCounted
## Boss HP follows the build's strength on arrival (KAN-82), within limits, so weak builds can
## still win and strong ones do not delete bosses.
##
## Estimated DPS understates the real gap between builds (evolved and area weapons land more of
## their damage on a boss than a single-target estimate suggests), so HP follows DPS to
## a power (BossData.hp_scaling_power, 1.4 by default) rather than in proportion. The values
## came from boss_sim runs on 2026-12-12: they keep weak, middle, strong and maxed builds within
## the target fight lengths.

const MIN_MULT := 0.25
const MAX_MULT := 6.0
const DEFAULT_POWER := 1.4


## `reference_dps` is the estimated DPS at which the authored HP applies (0 turns scaling off).
static func hp_mult(dps: float, reference_dps: float, power: float = DEFAULT_POWER) -> float:
	if reference_dps <= 0.0:
		return 1.0
	return clampf(pow(maxf(dps, 0.0) / reference_dps, power), MIN_MULT, MAX_MULT)
