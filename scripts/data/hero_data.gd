class_name HeroData
extends BaseData

enum Lineage { WARRIOR, BABAYLAN, HUNTER }

@export var lineage: Lineage = Lineage.WARRIOR
## Regional title shown in the UI, e.g. "Babaylan", "Mumbaki".
@export var regional_title: String = ""
@export var max_hp: float = 100.0
@export var move_speed: float = 180.0
@export var pickup_radius: float = 60.0
@export var starting_weapon_id: StringName = &""
## Grey-box colour used until real art exists.
@export var body_color: Color = Color.WHITE
## Folder with this character's art (see SpriteSet). Empty = grey-box shape.
@export_dir var sprite_dir: String = ""

@export_group("Trait")
## What makes this hero different besides the numbers and starting weapon.
## SPIRIT_SUMMON: a spirit wisp follows and shoots. LIGHTNING: periodic chain strike.
## SHADOW_STEP: when hurt, briefly untouchable and faster.
enum Trait { NONE, SPIRIT_SUMMON, LIGHTNING, SHADOW_STEP }
@export var hero_trait: Trait = Trait.NONE
## One line shown on the hero select screen.
@export var trait_description: String = ""
## SUMMON / LIGHTNING: damage at level 1 (grows 10% per level, and with damage passives).
@export var trait_damage: float = 0.0
## Seconds between summon shots or strikes, or before SHADOW_STEP can trigger again.
@export var trait_cooldown: float = 1.0
## SUMMON / LIGHTNING: how far it can reach.
@export var trait_range: float = 300.0
## LIGHTNING: how many extra enemies the strike jumps to.
@export var trait_chain: int = 0
## SHADOW_STEP: how long it lasts, and the speed multiplier meanwhile.
@export var trait_duration: float = 0.0
@export var trait_speed_mult: float = 1.0


## Trait damage at a hero level, with damage passives.
func trait_damage_at(level: int, damage_mult: float = 1.0) -> float:
	return trait_damage * (1.0 + 0.1 * float(level - 1)) * damage_mult
