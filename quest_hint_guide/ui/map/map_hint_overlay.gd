extends Control

const MIN_MARKER_SCALE := 0.1
const MAX_MARKER_SCALE := 1.5
const MARKER_FIT_RATIO := 0.7
const MOD_MARKER_NODE_NAME := "QuestHintMarkerSprite"
const HINT_MARKER_TEXTURE := preload("res://mods/quest_hint_guide/assets/icons/hint_marker.png")

onready var _info_panel: PanelContainer = $HintInfoPanel
onready var _title_label: Label = $HintInfoPanel/VBoxContainer/TitleLabel
onready var _desc_label: Label = $HintInfoPanel/VBoxContainer/DescLabel

## マップ上のヒントパネルとマーカーを現在の状態へ同期する
func sync_display(enabled: bool, active_hint: Dictionary) -> void:
	var ctrl_map := get_parent() as Control
	var node_map := ctrl_map.get_node("%NodeMap") as Node2D
	var bg_tilemap := node_map.find_node("BgColorTileMap", true, false) as TileMap
	var mark_tilemap := node_map.find_node("MarkTileMap", true, false) as TileMap

	if not _should_display(enabled, active_hint, ctrl_map):
		_hide_all(mark_tilemap)
		return

	_update_panel(active_hint)
	_update_marker(bg_tilemap, mark_tilemap, active_hint)

## ヒントパネルとマーカーを表示すべき状態かを判定する
func _should_display(enabled: bool, active_hint: Dictionary, ctrl_map: Control) -> bool:
	if not enabled or active_hint.empty():
		return false
	if not ctrl_map.visible:
		return false

	var tab_container := ctrl_map.get_node("%MapTabContainer") as TabContainer
	if tab_container.get_current_tab_control().name != "MAP":
		return false

	var popup := ctrl_map.get_node("%PopupMarkerMenu") as Control
	if popup.visible:
		return false

	return true

## ヒントパネルとマーカーをまとめて非表示にする
func _hide_all(mark_tilemap: TileMap) -> void:
	_info_panel.visible = false
	_hide_marker(mark_tilemap)

## MarkTileMap配下の既存マーカーを非表示にする
func _hide_marker(mark_tilemap: TileMap) -> void:
	if mark_tilemap == null:
		return
	var marker := mark_tilemap.get_node_or_null(MOD_MARKER_NODE_NAME) as Sprite
	if marker != null:
		marker.visible = false

## ヒントパネルの文言と表示状態を更新する
func _update_panel(active_hint: Dictionary) -> void:
	var next_title := tr(active_hint.get("title_key", ""))
	var next_desc := tr(active_hint.get("hint_key", ""))
	if _title_label.text != next_title or _desc_label.text != next_desc:
		_title_label.text = next_title
		_desc_label.text = next_desc
		_info_panel.rect_size = Vector2.ZERO
	_info_panel.visible = true

## マーカーアイコンの作成・位置とスケールの更新を行う
func _update_marker(bg_tilemap: TileMap, mark_tilemap: TileMap, active_hint: Dictionary) -> void:
	var marker := _get_or_create_marker(mark_tilemap)
	marker.texture = HINT_MARKER_TEXTURE
	marker.centered = true
	marker.offset = Vector2.ZERO
	marker.position = _calc_marker_position(bg_tilemap, mark_tilemap, active_hint)
	marker.scale = _calc_marker_scale(bg_tilemap, HINT_MARKER_TEXTURE)
	marker.visible = true

## MarkTileMap配下の既存マーカーを取得し、なければ新規作成して追加する
func _get_or_create_marker(mark_tilemap: TileMap) -> Sprite:
	var existing := mark_tilemap.get_node_or_null(MOD_MARKER_NODE_NAME) as Sprite
	if existing != null:
		return existing

	var marker := Sprite.new()
	marker.name = MOD_MARKER_NODE_NAME
	#marker.z_index = 20
	mark_tilemap.add_child(marker)
	return marker

## ヒントのセル座標からMarkTileMap基準のマーカー配置座標を計算する
func _calc_marker_position(bg_tilemap: TileMap, mark_tilemap: TileMap, active_hint: Dictionary) -> Vector2:
	var cell: Vector2 = active_hint.get("map_cell", Vector2.ZERO)
	var offset: Vector2 = active_hint.get("map_offset", Vector2.ZERO)
	var bg_local_pos := bg_tilemap.map_to_world(cell) + (bg_tilemap.cell_size * 0.5) + offset
	var global_pos := bg_tilemap.to_global(bg_local_pos)
	return mark_tilemap.to_local(global_pos)

## タイル幅とテクスチャ幅からマーカーの表示スケールを計算する
func _calc_marker_scale(bg_tilemap: TileMap, texture: Texture) -> Vector2:
	var tile_px_width: float = max(bg_tilemap.cell_size.x, 1.0)
	var tex_width: float = max(texture.get_size().x, 1.0)
	var target_scale: float = (tile_px_width * MARKER_FIT_RATIO) / tex_width
	return Vector2.ONE * clamp(target_scale, MIN_MARKER_SCALE, MAX_MARKER_SCALE)
