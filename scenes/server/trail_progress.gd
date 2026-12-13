extends RefCounted

# A separate record per private browser ticket, inside its world's save.
# Copy before editing so a failed disk write cannot publish half a purchase
# or both retain a pickup and increase the balance.
static func copy_for(records: Dictionary, ticket: String) -> Dictionary:
	return records.get(ticket, {"coins": 0, "owned": ["wood"], "equipped": "wood", "pickups": {}}).duplicate(true)


static func now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


static func view(records: Dictionary, ticket: String) -> Dictionary:
	var record := copy_for(records, ticket)
	var now := now_ms()
	for pickup: Dictionary in record.pickups.values():
		pickup.delay = maxf(0.0, (pickup.ready_at - now) / 1000.0)
		pickup.erase("ready_at")
	return record
