extends Node
## Crash-safe atomic versioned JSON Save/Load manager (from `save-systems` skill).
## - Stamps integer `version` and stores 64-bit world seed as String (prevents JSON float rounding)
## - Atomic write via .tmp -> rotate existing to .bak -> rename into place
## - Automatic fallback to .bak if primary file is ever truncated/corrupted
## - Separate manual quicksave slot and Dawn autosave slot (autosave never clobbers manual slot)

const SAVE_VERSION: int = 1
const MANUAL_SAVE_PATH := "user://savegame.json"
const AUTOSAVE_PATH := "user://autosave.json"


func save_atomic(path: String, data: Dictionary) -> Error:
	var payload := data.duplicate(true)
	payload["version"] = SAVE_VERSION
	payload["saved_at_unix"] = int(Time.get_unix_time_from_system())

	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	if not f.store_string(JSON.stringify(payload)):
		f.close()
		return ERR_FILE_CANT_WRITE
	f.close()

	var abs_path := ProjectSettings.globalize_path(path)
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_bak := ProjectSettings.globalize_path(path + ".bak")

	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(abs_path, abs_bak)
	return DirAccess.rename_absolute(abs_tmp, abs_path)


func load_safe(path: String) -> Dictionary:
	# Try primary first, then .bak backup if primary was corrupted/truncated mid-crash
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var raw := FileAccess.get_file_as_string(candidate)
		var json := JSON.new()
		if json.parse(raw) != OK:
			continue
		var parsed = json.data
		if not (parsed is Dictionary):
			continue
		var data: Dictionary = parsed
		var v := int(data.get("version", 1))
		if v > SAVE_VERSION:
			GameState.notify("Save file is from a newer game version (v%d)!" % v, Color(1.0, 0.45, 0.42))
			continue
		data = _migrate(data, v)
		data["version"] = SAVE_VERSION
		return data
	return {}


func has_any_save() -> bool:
	return (
		FileAccess.file_exists(MANUAL_SAVE_PATH)
		or FileAccess.file_exists(MANUAL_SAVE_PATH + ".bak")
		or FileAccess.file_exists(AUTOSAVE_PATH)
	)


func _migrate(data: Dictionary, from_version: int) -> Dictionary:
	var v := from_version
	while v < SAVE_VERSION:
		# Future schema migrations plug in sequentially here (v -> v+1)
		v += 1
		data["version"] = v
	return data
