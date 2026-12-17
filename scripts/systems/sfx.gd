class_name Sfx
extends RefCounted
## Game code plays sounds through here. Does nothing until AudioService registers itself,
## so tests and headless runs stay silent.

static var service: Node = null


static func play(id: StringName) -> void:
	if service != null and is_instance_valid(service):
		service.play(id)


## The file at `base` + ".ogg", else ".wav", else null. Replacing a sound is dropping in a file.
static func find_stream(base: String) -> AudioStream:
	for extension in [".ogg", ".wav"]:
		if ResourceLoader.exists(base + extension):
			return load(base + extension) as AudioStream
	return null
