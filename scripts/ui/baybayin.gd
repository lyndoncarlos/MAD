class_name Baybayin
extends RefCounted
## Every Baybayin string in the game (KAN-96), in one place so a reader of the script can check
## them. They are decoration: each one sits next to the same thing in Latin letters.
## NEEDS REVIEW by someone who reads Baybayin before release. Uses the krus-kudlit (U+1714).

const FONT_PATH := "res://assets/fonts/noto_sans_tagalog_regular.ttf"

const WORDS: Dictionary = {
	&"bahay_kubo": "\u170A\u1711\u170C\u1714 \u1703\u1713\u170A\u1713",  # ba-ha-y ku-bu
	&"sari_sari": "\u1710\u1707\u1712 \u1710\u1707\u1712",  # sa-ri sa-ri (ri written as di)
	&"sinag": "\u1710\u1712\u1708\u1704\u1714",  # si-na-g
	&"dilim": "\u1707\u1712\u170E\u1712\u170B\u1714",  # di-li-m
	&"umaga": "\u1702\u170B\u1704",  # u-ma-ga
	&"kalampag": "\u1703\u170E\u170B\u1714\u1709\u1704\u1714",  # ka-la-m-pa-g
}


static func font() -> Font:
	return load(FONT_PATH) as Font


static func label(key: StringName, font_size: int, color: Color = UiTheme.BRASS) -> Label:
	var result := Label.new()
	result.text = WORDS[key]
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.add_theme_font_override(&"font", font())
	result.add_theme_font_size_override(&"font_size", font_size)
	result.add_theme_color_override(&"font_color", color)
	return result
