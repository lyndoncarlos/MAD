class_name ProjectileWeapon
extends WeaponBase
## Fires a (possibly fanned) volley at the nearest enemy in range.

const SPREAD_RADIANS := 0.2

var _cooldown_left: float = 0.0


func _physics_process(delta: float) -> void:
	if data == null or hero == null:
		return
	_cooldown_left -= delta
	if _cooldown_left > 0.0:
		return
	var target := Targeting.nearest_enemy(hero.enemies, hero.position, data.target_range)
	if target == null:
		return  # stay ready; fire as soon as something comes into range
	_fire_volley((target.position - hero.position).normalized())
	_cooldown_left = data.cooldown


func _fire_volley(direction: Vector2) -> void:
	var count: int = current_projectile_count()
	for i in count:
		var offset: float = (float(i) - float(count - 1) / 2.0) * SPREAD_RADIANS
		_launch(hero.position, direction.rotated(offset))


## Creates one shot from this weapon's numbers and adds it to the world (the hero's parent).
func _launch(start: Vector2, direction: Vector2) -> Projectile:
	var shot := Projectile.new()
	shot.setup(
		hero.enemies,
		start,
		direction,
		data.projectile_speed,
		current_damage(),
		data.duration,
		data.hit_radius,
		data.pierce
	)
	shot.knockback = data.knockback
	shot.length = data.shot_length
	shot.color = data.color
	if not data.sprite_path.is_empty():
		shot.sprite = load(data.sprite_path)
	hero.get_parent().add_child(shot)
	return shot
