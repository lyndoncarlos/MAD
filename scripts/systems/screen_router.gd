class_name ScreenRouter
extends RefCounted
## Decides what the main scene opens as (KAN-88). Pure logic, so it can be unit tested.

enum Screen { HUB, HERO_SELECT, RUN }


## `flag_hero` is the hero from "--hero=" ("" without the flag); `home` is true once the player
## has asked to go back to the house, which switches that flag off.
## Returns {"screen": Screen, "hero": StringName}; "hero" is only set for RUN.
static func resolve(flag_hero: StringName, chosen: StringName, selecting: bool, home: bool, headless: bool, default_hero: StringName) -> Dictionary:
	if flag_hero != &"" and not home:
		return {"screen": Screen.RUN, "hero": flag_hero}
	if chosen != &"":
		return {"screen": Screen.RUN, "hero": chosen}
	if headless:
		return {"screen": Screen.RUN, "hero": default_hero}
	return {"screen": Screen.HERO_SELECT if selecting else Screen.HUB, "hero": &""}
