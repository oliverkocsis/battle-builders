extends RefCounted

const STORAGE_KEY := "battle-builders-appearance-v1"
const MAX_NICKNAME_LENGTH := 16
const NICKNAME_COLORS := [
	"Black", "Blue", "Brown", "Coral", "Gold", "Gray", "Green", "Mint",
	"Orange", "Pink", "Purple", "Red", "Silver", "Teal", "White", "Yellow",
]
const NICKNAME_ANIMALS := [
	"Axolotl", "Capybara", "Dodo", "Dragon", "Fox", "Gecko", "Kraken", "Llama",
	"Monkey", "Otter", "Panda", "Raptor", "Shark", "Sloth", "Walrus", "Wolf",
]
const DEFAULT_SHIRT := "blue"
# Declaration order is also the fixed order of the swatches.
const SHIRTS := {
	"blue": ["Blauw", Color8(74, 124, 196)],
	"green": ["Groen", Color8(85, 163, 83)],
	"orange": ["Oranje", Color8(219, 126, 53)],
	"purple": ["Paars", Color8(151, 94, 193)],
	"yellow": ["Geel", Color8(231, 190, 64)],
}

static var _nickname_pattern := RegEx.create_from_string(
	"\\A(?=[ -]*[\\p{L}\\p{Nd}])(?:\\p{L}\\p{M}*|\\p{Nd}|[ -])+\\z"
)

var suggestion := ""
var nickname := ""
var shirt := DEFAULT_SHIRT


static func usable_nickname(value: Variant) -> String:
	if not value is String:
		return ""
	var trimmed: String = value.strip_edges()
	if trimmed.length() > MAX_NICKNAME_LENGTH or _nickname_pattern.search(trimmed) == null:
		return ""
	return trimmed


static func usable_shirt(value: Variant) -> String:
	return value if value is String and SHIRTS.has(value) else DEFAULT_SHIRT


func restore() -> void:
	var saved: Variant
	var saved_shirt: Variant
	if OS.has_feature("web"):
		var raw: Variant = JavaScriptBridge.eval(
			"try { localStorage.getItem('%s') } catch (_) { null }" % STORAGE_KEY
		)
		if raw is String:
			saved = JSON.parse_string(raw)
	if saved is Dictionary:
		suggestion = usable_nickname(saved.get("suggestion"))
		nickname = usable_nickname(saved.get("nickname"))
		saved_shirt = saved.get("shirt")
	if saved_shirt is String and SHIRTS.has(saved_shirt):
		shirt = saved_shirt
	else:
		shirt = SHIRTS.keys()[randi_range(0, SHIRTS.size() - 1)]
	if suggestion.is_empty():
		suggestion = "%s %s" % [NICKNAME_COLORS.pick_random(), NICKNAME_ANIMALS.pick_random()]
	if nickname.is_empty():
		nickname = suggestion
	save()


func save() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(
			"try { localStorage.setItem('%s', %s) } catch (_) {}" % [
				STORAGE_KEY, JSON.stringify(JSON.stringify({
					"suggestion": suggestion, "nickname": nickname, "shirt": shirt,
				})),
			]
		)
