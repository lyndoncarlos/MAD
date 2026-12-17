class_name EssenceData
extends BaseData
## How much Anito Essence a finished run pays out (KAN-84). See EssenceReward.

@export_group("Time")
@export var per_minute: int = 5
@export var time_cap: int = 100

@export_group("Kills")
@export var kills_per_essence: int = 100
@export var kills_cap: int = 100

@export_group("Bosses")
## Paid once the boss is resolved, whichever way (spared, banished or defeated).
@export var white_lady: int = 40
@export var sisters: int = 60
@export var manananggal: int = 200
