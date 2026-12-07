class_name SpawnCurveData
extends BaseData
## A chapter's spawn plan plus how strongly it reacts to the player's growth.
##
## pressure = 1 + level_bonus_per_level * (level - 1)
##              + power_bonus * (sqrt(player_dps / starting_dps) - 1)
## then clamped to [min_pressure, max_pressure]. Pressure multiplies BOTH the spawn rate
## and the alive cap of every wave. Pack size grows with time only.

@export var duration_minutes: float = 20.0
@export var waves: Array[SpawnWave] = []
@export_group("Pressure")
## Extra pressure per player level above 1 (0.02 = +2% per level).
@export var level_bonus_per_level: float = 0.02
## How much your build's damage output raises pressure. 0 turns it off.
@export var power_bonus: float = 0.15
@export var min_pressure: float = 1.0
@export var max_pressure: float = 2.0

@export_group("Late game")
## From this minute, non-elite enemies grow tougher and hit harder, in a straight ramp that
## reaches the two multipliers at the end of the run.
@export var late_start_minute: float = 8.0
@export var late_hp_mult: float = 1.0
@export var late_damage_mult: float = 1.0
## Extra enemy HP for each evolved weapon the hero holds (0.15 = +15% each).
@export var evolution_hp_bonus: float = 0.0


## 0.0 until `late_start_minute`, 1.0 at the end of the run.
func late_progress(minute: float) -> float:
	return clampf((minute - late_start_minute) / maxf(duration_minutes - late_start_minute, 0.01), 0.0, 1.0)


func enemy_hp_mult(minute: float, evolutions: int = 0) -> float:
	return lerpf(1.0, late_hp_mult, late_progress(minute)) * (1.0 + evolution_hp_bonus * float(evolutions))


func enemy_damage_mult(minute: float) -> float:
	return lerpf(1.0, late_damage_mult, late_progress(minute))
