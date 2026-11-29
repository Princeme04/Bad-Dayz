class_name UiFont
extends RefCounted
## The game's UI font (XTypewriter). Every UI script asks this class, so the font is changed in
## one place. If the file is missing, Godot's default font is used instead.

const REGULAR_PATH := "res://assets/arts/font/TrueType (.ttf)/XTypewriter-Regular.ttf"
const BOLD_PATH := "res://assets/arts/font/TrueType (.ttf)/XTypewriter-Bold.ttf"

static var _regular: Font
static var _bold: Font


static func regular() -> Font:
	if _regular == null:
		_regular = _load(REGULAR_PATH)
	return _regular


static func bold() -> Font:
	if _bold == null:
		_bold = _load(BOLD_PATH)
		if _bold == null or _bold == ThemeDB.fallback_font:
			_bold = regular()
	return _bold


static func _load(path: String) -> Font:
	if ResourceLoader.exists(path):
		var f := load(path) as Font
		if f != null:
			return f
	return ThemeDB.fallback_font
