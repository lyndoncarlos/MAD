class_name SinagThief
extends RefCounted
## The Gatui's trick: take loose Sinag lying nearby. Shards already flying to the hero are safe.


## Moves every loose shard within the thief's steal radius into `thief.stolen_xp`.
## `pickups` may hold any pickup nodes; only SinagPickup counts. Returns the amount taken.
static func steal(thief: Enemy, pickups: Array) -> float:
	if thief.is_fleeing():
		return 0.0  # already running with its haul
	var taken := 0.0
	for node in pickups:
		var shard := node as SinagPickup
		if shard == null or shard.is_queued_for_deletion() or shard.is_attracted():
			continue
		if shard.position.distance_to(thief.position) > thief.data.steal_radius:
			continue
		taken += shard.value
		shard.queue_free()
	if taken > 0.0:
		thief.stolen_xp += taken
		thief.queue_redraw()
	return taken
