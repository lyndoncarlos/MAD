class_name SfxData
extends BaseData
## How one sound plays (KAN-95). The file is audio/sfx/sfx_{id}.ogg, or .wav if there is no .ogg.

@export var volume_db: float = 0.0
## Seconds before the same sound may start again.
@export var min_gap: float = 0.0
## How many copies of this sound may play at once.
@export var max_voices: int = 2
## Random pitch spread: 0.08 = between 92% and 108%.
@export var pitch_jitter: float = 0.0
@export var bus: StringName = &"SFX"
