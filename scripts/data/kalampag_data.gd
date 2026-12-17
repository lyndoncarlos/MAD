class_name KalampagData
extends BaseData
## Numbers for the Kalampag panic button (KAN-90). See Kalampag (rhythm) and KalampagCaster (effects).
## Every array has one entry per beat.

@export_group("Rhythm")
@export var cooldown_seconds: float = 45.0
@export var beat_interval: float = 0.6
## A press this close to a beat (before or after) hits it.
@export var hit_window: float = 0.15

@export_group("On the beat")
@export var hit_radius: PackedFloat32Array = PackedFloat32Array([220.0, 280.0, 360.0])
@export var hit_push: PackedFloat32Array = PackedFloat32Array([450.0, 520.0, 600.0])
@export var hit_damage: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 60.0])
## Speed multiplier given to enemies (1 = no slow).
@export var hit_slow: PackedFloat32Array = PackedFloat32Array([1.0, 0.5, 0.5])
@export var slow_seconds: float = 2.0

@export_group("Missed")
@export var miss_radius: PackedFloat32Array = PackedFloat32Array([220.0, 220.0, 280.0])
@export var miss_push: PackedFloat32Array = PackedFloat32Array([450.0, 450.0, 520.0])


func beats() -> int:
	return hit_radius.size()
