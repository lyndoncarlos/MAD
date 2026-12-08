class_name SisterData
extends BossData
## One of the Mangkukulam Sisters: a BossData with one element-specific attack.

enum Element { FIRE, SHADOW, POISON }

@export var element: Element = Element.FIRE
## Said when she kneels.
@export var kneel_line: String = ""
## She drifts toward the hero until this close.
@export var preferred_range: float = 170.0
@export var windup_seconds: float = 0.9
@export var attack_damage: float = 10.0
## Burn patch radius, shadow line half-width or poison cloud radius.
@export var attack_radius: float = 55.0
## How long a burn patch or poison cloud stays.
@export var hazard_seconds: float = 4.0
## Poison cloud drift speed.
@export var drift_speed: float = 55.0
## Length of the shadow line.
@export var line_length: float = 520.0
