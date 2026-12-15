extends RefCounted
# Immutable world-space locations, mutable gameplay state remains in the
# original arrays. Query returns original indices in deterministic order.
const CELL: float = 64.0
var buckets: Dictionary = {}

static func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.y/CELL))

func build(items: Array) -> void:
	buckets.clear()
	for i in range(items.size()):
		var key: Vector2i = cell_at(items[i]["p"])
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(i)

func query(center: Vector2, half: Vector2) -> Array[int]:
	var candidates: Array[int] = []
	var lo: Vector2i = cell_at(center-half)
	var hi: Vector2i = cell_at(center+half)
	for x in range(lo.x,hi.x+1):
		for y in range(lo.y,hi.y+1):
			var key := Vector2i(x,y)
			if buckets.has(key):
				candidates.append_array(buckets[key])
	# Neighboring cells may contain interleaved indices. Keep collection,
	# rewards, cues and checkpoint flags in the authored order.
	candidates.sort()
	return candidates
