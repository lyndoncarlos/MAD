class_name BalanceData
extends BaseData
## Numbers for the Balance meter (KAN-92). See Balance for the rules.

@export_group("Choices")
@export var start: int = 50
@export var blessing: int = 15
@export var trample: int = -20
@export var spare: int = 20
@export var banish: int = -20

@export_group("States")
## Below this is Unrest.
@export var unrest_below: int = 35
## From this value on it is Peace.
@export var peace_from: int = 65
## From this value on the higher pacify chance applies.
@export var deep_peace_from: int = 85

@export_group("Effects")
## Speed of pacifiable enemies during unrest.
@export var unrest_speed: float = 1.15
@export var pacify_chance: float = 0.25
@export var deep_pacify_chance: float = 0.4
@export var pacified_sinag_mult: float = 2.0
