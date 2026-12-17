extends RefCounted
## The Sari-sari Store (KAN-86): card text and states, buying through the screen, refunds.

const Service := preload("res://scripts/core/save_service.gd")
const PATH := "user://save_unit_test_store/profile.json"


func run() -> Array:
	var failures: Array = []
	var all: Array = []
	for id in ["lucky_talisman", "spirit_agility", "spirit_awareness", "spirit_vitality"]:
		all.append(load("res://data/awakenings/%s.tres" % id) as AwakeningData)
	var talisman: AwakeningData = all[0]
	var vitality: AwakeningData = all[3]

	var save := SaveData.new()
	save.essence = 173
	save.awakenings = {"spirit_vitality": 2, "lucky_talisman": 3}
	if StoreScreen.buy_text(save, vitality) != "Need 77 more":
		failures.append("short of Essence: expected 'Need 77 more'")
	save.essence = 250
	if StoreScreen.buy_text(save, vitality) != "Buy - 250":
		failures.append("affordable: expected 'Buy - 250'")
	if StoreScreen.buy_text(save, talisman) != "Maxed":
		failures.append("top level: expected 'Maxed'")
	if StoreScreen.bonus_text(vitality, 2) != "+16% -> +24%":
		failures.append("Vitality 2 should read +16% -> +24%")
	if StoreScreen.bonus_text(talisman, 0) != "0 -> 1" or StoreScreen.bonus_text(talisman, 3) != "3":
		failures.append("the Talisman should read in whole rerolls")

	if Awakenings.spent(save, all) != 2225:
		failures.append("Vitality 2 and Talisman 3 should count as 2225 spent")
	if Awakenings.refund_all(save, all) != 2225 or save.essence != 2475 or not save.awakenings.is_empty():
		failures.append("a refund should return everything spent and clear the levels")
	if Awakenings.refund_all(save, all) != 0 or save.essence != 2475:
		failures.append("a refund with nothing owned should change nothing")

	_clear()
	var service := Service.new()
	service.open(PATH, true)
	service.data.essence = 623
	var store := StoreScreen.new()
	store.setup(service, all)
	store._buy(0)
	if service.data.essence != 548 or Awakenings.level_of(service.data, vitality) != 1:
		failures.append("the first card should buy a level of Vitality for 75")
	service.open(PATH, true)
	if service.data.essence != 548:
		failures.append("a purchase through the store should survive a reload")

	store._do_refund()
	if service.data.essence != 548:
		failures.append("a refund should not happen before it is confirmed")
	store._ask_refund()
	store._buy(1)
	if service.data.essence != 548:
		failures.append("nothing should be bought while the refund question is up")
	store._end_confirm()
	if service.data.essence != 548:
		failures.append("cancelling a refund should change nothing")
	store._ask_refund()
	store._do_refund()
	service.open(PATH, true)
	if service.data.essence != 623 or not service.data.awakenings.is_empty():
		failures.append("a confirmed refund should be saved")

	store.free()
	service.free()
	_clear()
	return failures


func _clear() -> void:
	for suffix in [".json", ".bak", ".tmp"]:
		var file: String = PATH.get_basename() + suffix
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
