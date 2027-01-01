## Formato v1: somente células editadas sobre a geração procedural do chunk.
## Arquivo por coordenada e mundo em user://; checksum detecta truncamento/alteração.
extends RefCounted

const VERSION := 1
const MAX_BYTES := 262144

static func _valid_world_id(world_id: String) -> bool:
	if world_id.is_empty() or world_id.length() > 64:
		return false
	for character in world_id:
		if not (character >= "a" and character <= "z" or character >= "A" and character <= "Z" or character >= "0" and character <= "9" or character == "_" or character == "-"):
			return false
	return true

static func chunk_path(world_id: String, cc: Vector3i) -> String:
	if not _valid_world_id(world_id):
		return ""
	return "user://moacraft/worlds/%s/chunks/%d_%d_%d.json" % [world_id, cc.x, cc.y, cc.z]

static func index_from_offset(off: Vector3i, size: int) -> int:
	return (off.x * size + off.y) * size + off.z

static func offset_from_index(index: int, size: int) -> Vector3i:
	return Vector3i(index / (size * size), (index / size) % size, index % size)

static func load_deltas(world_id: String, cc: Vector3i, block_data: Dictionary, size: int) -> Dictionary:
	var path := chunk_path(world_id, cc)
	if path.is_empty():
		return {"ok": false, "edits": {}}
	if not FileAccess.file_exists(path):
		return {"ok": true, "edits": {}}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "edits": {}}
	if file.get_length() > MAX_BYTES:
		file.close()
		return {"ok": false, "edits": {}}
	var text := file.get_as_text()
	file.close()
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return {"ok": false, "edits": {}}
	var envelope = parser.data
	if not (envelope is Dictionary) or not (envelope.get("payload") is String) or not (envelope.get("sha256") is String):
		return {"ok": false, "edits": {}}
	var payload_text: String = envelope.payload
	if payload_text.sha256_text() != envelope.sha256:
		return {"ok": false, "edits": {}}
	if parser.parse(payload_text) != OK:
		return {"ok": false, "edits": {}}
	var payload = parser.data
	if not (payload is Dictionary):
		return {"ok": false, "edits": {}}
	if payload.get("version") != VERSION or not (payload.get("coord") is Array) or not (payload.get("edits") is Array):
		return {"ok": false, "edits": {}}
	var coord: Array = payload.coord
	if coord.size() != 3 or coord[0] != cc.x or coord[1] != cc.y or coord[2] != cc.z:
		return {"ok": false, "edits": {}}
	var entries: Array = payload.edits
	if entries.size() > size * size * size:
		return {"ok": false, "edits": {}}
	var edits := {}
	for entry in entries:
		if not (entry is Array) or entry.size() != 2:
			return {"ok": false, "edits": {}}
		var index = entry[0]
		var type_id = entry[1]
		if not (index is int or index is float) or index != int(index) or index < 0 or index >= size * size * size or edits.has(int(index)):
			return {"ok": false, "edits": {}}
		if not (type_id is String) or (type_id != "" and (type_id == "air" or not block_data.has(type_id))):
			return {"ok": false, "edits": {}}
		edits[int(index)] = type_id
	return {"ok": true, "edits": edits}

static func save_deltas(world_id: String, cc: Vector3i, edits: Dictionary, size: int) -> bool:
	var path := chunk_path(world_id, cc)
	if path.is_empty():
		return false
	var indices := edits.keys()
	indices.sort()
	var entries := []
	for index in indices:
		if not (index is int) or index < 0 or index >= size * size * size or not (edits[index] is String):
			return false
		entries.append([index, edits[index]])
	var payload := {"version": VERSION, "coord": [cc.x, cc.y, cc.z], "edits": entries}
	var payload_text := JSON.stringify(payload)
	var envelope := {"payload": payload_text, "sha256": payload_text.sha256_text()}
	var text := JSON.stringify(envelope)
	if text.length() > MAX_BYTES:
		return false
	var absolute := ProjectSettings.globalize_path(path)
	var directory := absolute.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return false
	var temporary := absolute + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(temporary)
		return false
	if DirAccess.rename_absolute(temporary, absolute) != OK:
		DirAccess.remove_absolute(temporary)
		return false
	return true
