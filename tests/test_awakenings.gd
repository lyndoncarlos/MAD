extends RefCounted
## Spirit Awakening upgrades (KAN-85): data, purchases, saving, stat application and rerolls.

const Service := preload("res://scripts/core/save_service.gd")
const PATH := "user://save_unit_test_awakenings/profile.json"


func run() -> Array:
	var failures: Array = []
	var all: Array = []
	for id in ["lucky_talisman", "spirit_agility", "spirit_awareness", "spirit_vitality"]:
		all.append(load("res://data/awakenings/%s.tres" % id) as AwakeningData)
	var talisman: AwakeningData = all[0]
	var vitality: AwakeningData = all[3]

	var total := 0
	for item in all:
		for price in (item as AwakeningData).prices:
			total += price
	if total != 6500:
		failures.append("maxing Tier 1 should cost 6500, costs %d" % total)

	var save := SaveData.new()
	save.essence = 74
	if Awakenings.buy(save, vitality) or save.essence != 74 or not save.awakenings.is_empty():
		failures.append("a purchase without enough Essence should change nothing")
	save.essence = 225
	if not Awakenings.buy(save, vitality) or not Awakenings.buy(save, vitality):
		failures.append("75 then 150 should buy two levels of Vitality")
	if save.essence != 0 or Awakenings.level_of(save, vitality) != 2:
		failures.append("two levels should leave no Essence and level 2")
	save.essence = 100000
	for i in 3:
		Awakenings.buy(save, talisman)
	if Awakenings.buy(save, talisman) or Awakenings.level_of(save, talisman) != 3 or save.essence != 98000:
		failures.append("the Talisman should stop at level 3 and not charge past it")
	if Awakenings.next_price(save, talisman) != -1:
		failures.append("a maxed upgrade has no next price")

	var from_v2 := SaveData.from_dict({"version": 2, "essence": 623, "stats": {"runs": 3}})
	if from_v2.essence != 623 or from_v2.runs != 3 or not from_v2.awakenings.is_empty():
		failures.append("a v2 save should migrate with its Essence intact and nothing owned")

	_clear()
	var service := Service.new()
	service.open(PATH, true)
	service.data.essence = 400
	if not service.buy_awakening(vitality):
		failures.append("the service should buy an affordable upgrade")
	service.open(PATH, true)
	if service.data.essence != 325 or Awakenings.level_of(service.data, vitality) != 1:
		failures.append("a purchase and its cost should survive a reload")
	service.free()
	_clear()

	var maxed: Dictionary = Awakenings.parse_levels("vitality:5,agility:5,awareness:5,talisman:3", all)
	var bonus: Dictionary = Awakenings.bonuses(all, maxed)
	var expected: Dictionary = {&"max_hp_mult": 0.4, &"move_speed_mult": 0.15, &"pickup_radius_mult": 0.5, &"rerolls": 3.0}
	for stat in expected:
		if not is_equal_approx(bonus.get(stat, 0.0), expected[stat]):
			failures.append("%s at max should be %s, got %s" % [stat, expected[stat], bonus.get(stat)])
	if Awakenings.bonuses(all, {"spirit_vitality": 99}).get(&"max_hp_mult") != bonus[&"max_hp_mult"]:
		failures.append("an owned level above the max should count as the max")

	var state := RunState.new(LevelCurveData.new())
	state.base_stats = bonus
	var bakya := load("res://data/upgrades/passive_bakya.tres") as UpgradeData
	state.set_passive(bakya, 1)
	if not is_equal_approx(state.stat_mult(&"move_speed_mult"), 1.23):
		failures.append("Agility 5 should add to Bakya 1 (1.23)")
	if state.stat_mult(&"damage_mult") != 1.0:
		failures.append("awakenings should not change damage")

	var data := HeroData.new()
	data.max_hp = 100.0
	var hero := Hero.new()
	hero.max_hp_mult = 1.0 + bonus[&"max_hp_mult"]
	hero.setup(data)
	if not is_equal_approx(hero.current_hp, 140.0) or data.max_hp != 100.0:
		failures.append("Vitality 5 should start the hero at 140 HP without changing HeroData")
	hero.current_hp = 10.0
	hero.heal(999.0)
	if not is_equal_approx(hero.current_hp, 140.0):
		failures.append("a full heal should reach the boosted max")
	hero.free()

	var menu := LevelUpMenu.new()
	menu._ready()
	var options: Array[Dictionary] = [LevelUpPool.heal_option()]
	var asked: Array = []
	menu.reroll_requested.connect(func() -> void: asked.append(true))
	menu.present(options, 2)
	menu._request_reroll()
	if not asked.is_empty():
		failures.append("a menu shown without rerolls (chest, boss choice) should not reroll")
	menu.present(options, 2, "", 0, 2)
	menu._request_reroll()
	if asked.size() != 1:
		failures.append("a menu shown with rerolls left should ask for one")
	menu.free()

	var bad := AwakeningData.new()
	bad.id = &"bad"
	bad.display_name = "Bad"
	bad.stat = &"damage_mult"
	var problems: Array[String] = DataValidator.validate([{"category": &"awakenings", "path": "res://data/awakenings/bad.tres", "resource": bad}])
	if problems.size() < 2:
		failures.append("the validator should reject a damage awakening with no prices")
	return failures


func _clear() -> void:
	for suffix in [".json", ".bak", ".tmp"]:
		var file: String = PATH.get_basename() + suffix
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
