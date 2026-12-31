extends Reference

const MOD_KEY_HINT_ENABLED := "mod_quest_hint_enabled"
const MOD_KEY_LAST_HINT_ID := "mod_quest_hint_last_id"
const HINT_ENTRIES_JSON_PATH := "res://mods/quest_hint_guide/data/hint_entries.json"

const ENUM_CONDITION_MAP := {
	"inventory": {"data_key": "player_inventory", "enum_dict": GVar.INVENTORY_ITEM},
	"key_object": {"data_key": "player_key_objects", "enum_dict": GVar.KEYS_OBJECTS},
	"treasure": {"data_key": "player_treasures", "enum_dict": GVar.TREASURES},
	"note": {"data_key": "player_notes", "enum_dict": GVar.NOTES},
	"equipment": {"data_key": "player_equip_items", "enum_dict": GVar.EQUIPMENT},
	"ec_action": {"data_key": "player_ec_action", "enum_dict": GVar.EC_ACTION},
	"ec_ability": {"data_key": "player_ec_ability", "enum_dict": GVar.EC_ABILITY},
	"ec_subweapon": {"data_key": "player_ec_subweapon", "enum_dict": GVar.EC_SUBWEAPON},
	"alloy": {"data_key": "player_ec_alloy", "enum_dict": GVar.ALLOYS},
}

var _entries: Array = []

## インスタンス生成時にhint_entries.jsonを読み込んでキャッシュする
func _init() -> void:
	_entries = _load_hint_entries()

## セーブデータからヒント表示ON/OFFを取得する
func is_hint_enabled() -> bool:
	return VarsGlobal.game_data.get(MOD_KEY_HINT_ENABLED, true)

## セーブデータへヒント表示ON/OFFを保存する
func set_hint_enabled(enabled: bool) -> void:
	VarsGlobal.game_data[MOD_KEY_HINT_ENABLED] = enabled

## セーブデータから直前のヒントIDを取得する
func get_last_hint_id() -> String:
	return VarsGlobal.game_data.get(MOD_KEY_LAST_HINT_ID, "")

## セーブデータへ直前のヒントIDを保存する
func set_last_hint_id(hint_id: String) -> void:
	VarsGlobal.game_data[MOD_KEY_LAST_HINT_ID] = hint_id

## 現在のヒントを優先再チェックし、該当しなければキャッシュ済み配列を先頭から走査して1件返す
func select_active_hint(current_hint: Dictionary = {}) -> Dictionary:
	if not current_hint.empty() and _is_entry_candidate(current_hint):
		return current_hint

	for entry in _entries:
		if _is_entry_candidate(entry):
			return entry
	return {}

## hint_entries.jsonからヒント定義配列を読み込んで返す
func _load_hint_entries() -> Array:
	var file := File.new()
	if file.open(HINT_ENTRIES_JSON_PATH, File.READ) != OK:
		return []

	var text := file.get_as_text()
	file.close()

	var parsed := JSON.parse(text)
	if parsed.error != OK or not (parsed.result is Array):
		return []

	var result := []
	for raw_entry in parsed.result:
		if raw_entry is Dictionary:
			result.append(_normalize_entry(raw_entry))
	return result

## JSONの配列座標などをGodot用の型(Vector2)へ変換し、翻訳キーを補完する
func _normalize_entry(raw_entry: Dictionary) -> Dictionary:
	var entry := raw_entry.duplicate(true)
	var key_body: String = entry.get("id", "").replace("_", "-").to_upper()
	entry["title_key"] = "QHG_HINT_%s_TITLE" % key_body
	entry["hint_key"] = "QHG_HINT_%s_DESC" % key_body
	entry["map_cell"] = _array_to_vector2(entry.get("map_cell", [0, 0]))
	entry["map_offset"] = _array_to_vector2(entry.get("map_offset", [0, 0]))
	return entry

## [x, y] 形式の配列をVector2へ変換する
func _array_to_vector2(value) -> Vector2:
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2.ZERO

## 単一ヒントが表示条件を満たし、かつクリア条件未達成かを判定する
func _is_entry_candidate(entry: Dictionary) -> bool:
	var show_conditions: Array = entry.get("show_conditions", [])
	var clear_conditions: Array = entry.get("clear_conditions", [])

	if not _check_all_conditions(show_conditions):
		return false
	if not clear_conditions.empty() and _check_all_conditions(clear_conditions):
		return false
	return true

## 条件配列のすべてが真かを判定する
func _check_all_conditions(conditions: Array) -> bool:
	for cond in conditions:
		if not _evaluate_condition(cond):
			return false
	return true

## 条件配列のどれか1つでも真かを判定する
func _check_any_condition(conditions: Array) -> bool:
	for cond in conditions:
		if _evaluate_condition(cond):
			return true
	return false

## 辞書で記述された単一条件を評価する
func _evaluate_condition(cond: Dictionary) -> bool:
	var cond_type: String = cond.get("type", "")
	if ENUM_CONDITION_MAP.has(cond_type):
		return _evaluate_enum_condition(cond, ENUM_CONDITION_MAP[cond_type])

	match cond_type:
		"flag":
			var flag_name: String = cond.get("name", "")
			var expected: bool = cond.get("expected", true)
			return VarsGlobal.has_flag(flag_name) == expected
		"visited_room":
			var room_name: String = cond.get("room", "")
			var expected_room: bool = cond.get("expected", true)
			var visited_rooms: Array = VarsGlobal.game_data.get("visited_rooms", [])
			return visited_rooms.has(room_name) == expected_room
		"achievement":
			var ach_name: String = cond.get("name", "")
			var expected_ach: bool = cond.get("expected", true)
			return Achievments.is_ach_unlocked(ach_name) == expected_ach
		"any":
			var sub_conditions: Array = cond.get("conditions", [])
			return _check_any_condition(sub_conditions)
		_:
			return false

## GVarのenum定義に対応する所持・習得条件を評価する
func _evaluate_enum_condition(cond: Dictionary, mapping: Dictionary) -> bool:
	var enum_dict: Dictionary = mapping["enum_dict"]
	var item_name: String = cond.get("name", "")
	if not enum_dict.has(item_name):
		return false

	var item_id: int = enum_dict[item_name]
	var expected: bool = cond.get("expected", true)
	var container = VarsGlobal.game_data.get(mapping["data_key"], null)

	if container is Array:
		return container.has(item_id) == expected

	if container is Dictionary:
		var owned: bool = int(container.get(item_id, 0)) > 0
		return owned == expected

	return false
