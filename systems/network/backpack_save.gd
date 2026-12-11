extends RefCounted

const MATERIALS := {
	"wood": preload("res://data/resource_wood.tres"),
	"stone": preload("res://data/resource_stone.tres"),
	"soil": preload("res://data/resource_soil.tres"),
}
const STORAGE_PREFIX := "battle-builders-backpack-v1-"

var inventory := Inventory.new()
var pending: Dictionary = {}
var _storage_key := ""
var _storage: JavaScriptObject


static func install_browser_bridge() -> JavaScriptObject:
	# eval cannot return a JavaScript object through Godot's bridge.
	JavaScriptBridge.eval("""window.battleBuildersBackpack = {
		read(key) {
			try { return localStorage.getItem(key); }
			catch (_) { return false; }
		},
		write(key, record) {
			try { localStorage.setItem(key, record); return "saved"; }
			catch (_) { return "failed"; }
		},
		loadTicket(callback, fallback) {
			const key = 'battle-builders-backpack-ticket-v1';
			function readOrCreate() {
				try {
					const saved = localStorage.getItem(key);
					if (/^[a-f0-9]{32}$/.test(saved)) return saved;
					localStorage.setItem(key, fallback);
				} catch (_) {}
				return fallback;
			}
			const ticket = navigator.locks
				? navigator.locks.request(key, readOrCreate).catch(readOrCreate)
				: Promise.resolve(readOrCreate());
			ticket.then(callback);
		},
		claim(key, callback) {
			let unlock;
			let released = false;
			const held = new Promise(resolve => { unlock = resolve; });
			function acquired() {
				if (!released) callback();
				return held;
			}
			if (navigator.locks) navigator.locks.request(key, acquired).catch(acquired);
			else Promise.resolve().then(acquired);
			return { release() { released = true; unlock(); } };
		}
	};""")
	return JavaScriptBridge.get_interface("battleBuildersBackpack")


func restore(world: String) -> bool:
	if not OS.has_feature("web"):
		return false
	_storage = JavaScriptBridge.get_interface("battleBuildersBackpack")
	var key := STORAGE_PREFIX + world
	var raw: Variant = _storage.read(key)
	if raw is bool:
		return false
	_storage_key = key
	if raw is String:
		_decode(raw)
	return true


func begin_action(kind: String, material: ResourceType, amount: int, id: String) -> bool:
	if not MATERIALS.has(material.id):
		return false
	pending = {"kind": kind, "material": material.id, "amount": amount, "id": id}
	if _persist():
		return true
	pending = {}
	return false


func settle(result: Dictionary) -> bool:
	if not pending.is_empty() and pending.id == result.get("id") and result.ok:
		var material: ResourceType = MATERIALS[pending.material]
		if pending.kind == "collect":
			inventory.add_items(material, result.amount)
		elif pending.amount < 0:
			inventory.consume(material, -pending.amount)
		else:
			inventory.add_items(material, pending.amount)
	pending = {}
	return _persist()


func _persist() -> bool:
	if _storage_key.is_empty():
		return true
	return _storage.write(_storage_key, _encode()) == "saved"


func _encode() -> String:
	var materials := {}
	for id: String in MATERIALS:
		var count := inventory.get_quantity(MATERIALS[id])
		if count > 0:
			materials[id] = count
	return JSON.stringify({"materials": materials, "pending": pending})


func _decode(raw: String) -> void:
	var data: Variant = JSON.parse_string(raw)
	if not data is Dictionary or not data.get("materials") is Dictionary:
		return
	for id: String in MATERIALS:
		var count: Variant = data.materials.get(id, 0)
		var material: ResourceType = MATERIALS[id]
		if (count is float or count is int) and count >= 0 and count <= Inventory.SLOT_COUNT * material.stack_limit:
			inventory.add_items(material, int(count))
	var action: Variant = data.get("pending")
	if action is Dictionary and action.get("kind") in ["collect", "build", "dismantle"] and MATERIALS.has(action.get("material")):
		var id: Variant = action.get("id")
		var amount: Variant = action.get("amount")
		if id is String and id.length() == 32 and (amount is float or amount is int) and absf(amount) <= 2147483647:
			action.amount = int(amount)
			pending = action
