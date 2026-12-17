extends RefCounted
## Kalampag (KAN-90): rhythm windows, cooldown, and what each beat does to enemies and shots.

const World := preload("res://tests/weapon_test_world.gd")
const DATA: KalampagData = preload("res://data/kalampag/kalampag_default.tres")


## Presses at each time in `presses` (seconds after the first strike) and returns the hit flags.
func _play(presses: Array) -> Array:
	var k := Kalampag.new(DATA)
	var hits: Array = []
	for beat in k.press():
		hits.append(beat["hit"])
	var now := 0.0
	for at: float in presses:
		for beat in k.tick(at - now):
			hits.append(beat["hit"])
		now = at
		for beat in k.press():
			hits.append(beat["hit"])
	for beat in k.tick(5.0):
		hits.append(beat["hit"])
	return hits


func run() -> Array:
	var failures: Array = []
	var cases := [
		[[], [true, false, false], "no more presses"],
		[[0.6, 1.2], [true, true, true], "both exactly on time"],
		[[0.5, 1.1], [true, true, true], "both slightly early"],
		[[0.7, 1.3], [true, true, true], "both slightly late"],
		[[0.6], [true, true, false], "only the second beat"],
		[[1.2], [true, false, true], "only the third beat"],
		[[0.3, 0.6, 1.2], [true, false, true], "a press off the beat spoils that beat only"],
		[[0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.1, 1.2], [true, false, false], "mashing"],
	]
	for case: Array in cases:
		var got: Array = _play(case[0])
		if got != case[1]:
			failures.append("%s: expected %s, got %s" % [case[2], case[1], got])

	# Cooldown starts after the last beat; presses during it do nothing.
	var k := Kalampag.new(DATA)
	k.press()
	k.tick(2.0)
	if k.state != Kalampag.State.COOLDOWN or not k.press().is_empty() or k.uses != 1:
		failures.append("Kalampag should be on cooldown after its three beats")
	k.tick(DATA.cooldown_seconds - 0.5)
	if k.state != Kalampag.State.COOLDOWN:
		failures.append("the cooldown ended early")
	k.tick(1.0)
	if k.state != Kalampag.State.READY or k.press().size() != 1 or k.uses != 2:
		failures.append("Kalampag should be usable again after the cooldown")

	# Effects: a missed last beat pushes only, a hit one also slows and damages.
	for hit: bool in [false, true]:
		var w := World.new()
		w.hero.position = Vector2.ZERO
		var near: Enemy = w.spawn(World.dummy(10.0), Vector2(100, 0))
		var far: Enemy = w.spawn(World.dummy(10.0), Vector2(600, 0))
		var elite: Enemy = w.spawn(World.dummy(10.0, true), Vector2(0, 120))
		var burrowed: Enemy = w.spawn(World.dummy(10.0, false, true), Vector2(-100, 0))
		var caster := KalampagCaster.new()
		caster.setup(DATA, w.hero, w.manager)
		caster.apply({"index": 2, "hit": hit})
		var push: float = DATA.hit_push[2] if hit else DATA.miss_push[2]
		if not is_equal_approx(near.knockback.x, push):
			failures.append("hit=%s: a near enemy should be pushed at %.0f, got %.1f" % [hit, push, near.knockback.x])
		if not is_equal_approx(elite.knockback.y, push * Enemy.ELITE_KNOCKBACK_SCALE):
			failures.append("hit=%s: an elite should take a quarter of the push" % hit)
		if far.knockback != Vector2.ZERO or burrowed.knockback != Vector2.ZERO:
			failures.append("hit=%s: far and burrowed enemies should be untouched" % hit)
		if not is_equal_approx(World.damage_taken(near), 60.0 if hit else 0.0):
			failures.append("hit=%s: wrong damage %.1f" % [hit, World.damage_taken(near)])
		if not is_equal_approx(near.speed_mult(), 0.5 if hit else 1.0):
			failures.append("hit=%s: wrong slow %.2f" % [hit, near.speed_mult()])
		caster.free()
		w.free_all()

	# Bosses are immune; only the first beat clears enemy shots.
	var w := World.new()
	var boss_data := BossData.new()
	boss_data.id = &"dummy_boss"
	boss_data.max_hp = 1000.0
	var boss: BossEnemy = w.manager.add_boss(BossEnemy.new(), boss_data, Vector2(80, 0))
	w.refresh_grid()
	var shot := EnemyShot.new()
	w.manager.add_child(shot)
	var caster := KalampagCaster.new()
	caster.setup(DATA, w.hero, w.manager)
	caster.apply({"index": 2, "hit": true})
	if boss.hp != 1000.0:
		failures.append("a boss should take no Kalampag damage")
	if shot.is_queued_for_deletion():
		failures.append("only the first beat should clear enemy shots")
	caster.apply({"index": 0, "hit": true})
	if not shot.is_queued_for_deletion():
		failures.append("the first beat should clear enemy shots")
	caster.free()
	w.free_all()
	return failures
