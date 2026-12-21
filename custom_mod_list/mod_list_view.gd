extends Node

# 1秒あたりのスクロール速度(px)
const SCROLL_SPEED := 260.0
# 縦スクロールバーの最小幅(px)
const SCROLLBAR_WIDTH := 2
# オーバーレイ背景(ColorRect)のアルファ値
const OVERLAY_BG_ALPHA := 0.80

const VIEW_SCENE_PATH := "res://mods/custom_mod_list/mod_list_view.tscn"

var _view_scene: PackedScene = null
var _target_info: Control = null
var _scroll: ScrollContainer = null

#####################################################################
# このスクリプトの生成時に発火するイベント
#####################################################################
## シーンツリーへのノード追加を監視し、対象画面の差し替えを登録する
func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	_view_scene = ResourceLoader.load(VIEW_SCENE_PATH, "PackedScene")
	get_tree().connect("node_added", self, "_on_node_added")

## 本Modの対象のノードかを判定し、対象のノードなら再構築する
func _on_node_added(node: Node) -> void:
	if _is_not_installed_mods_info_node(node):
		return
	call_deferred("_rebuild_mods_ui", node)

## InstalledModsInfoのノードか
func _is_installed_mods_info_node(node: Node) -> bool:
	if node.filename.ends_with("installed_mods_info.tscn") and node.name == "InstalledModsInfo":
		return true
	return false

## InstalledModsInfoのノードではないか
func _is_not_installed_mods_info_node(node: Node) -> bool:
	return not _is_installed_mods_info_node(node)

## 導入済みMod一覧をシーンインスタンスへ差し替え、Author別テーブルを構築する
func _rebuild_mods_ui(root_info: Control) -> void:
	var grouped_data := _collect_grouped_mods()
	if grouped_data.empty():
		return

	var mod_list_container := _adjust_legacy_ui(root_info)
	var view := _create_view_instance(mod_list_container)
	var scroll := _create_author_tables(view, grouped_data)

	_target_info = root_info
	_scroll = scroll

## Mod一覧を取得し、author昇順でグルーピングした辞書を返す
func _collect_grouped_mods() -> Dictionary:
	var mods_data := _get_mods_data()
	if mods_data.empty():
		return {}

	var grouped := _group_by_author(mods_data)
	var authors := grouped.keys()
	authors.sort()

	return {
		"grouped": grouped,
		"authors": authors,
	}

## Mod情報の一覧を取得する
func _get_mods_data() -> Array:
	var result := []
	for mod_id in VarsGlobal.mods_installed_info.keys():
		var entry: Dictionary = VarsGlobal.mods_installed_info[mod_id]
		result.append({
			"id": str(mod_id),
			"author": str(entry.get("author", "unknown")),
			"version": str(entry.get("version_string", "")),
			"description": str(entry.get("description", "")),
		})

	return result

## Mod情報の一覧をauthorごとの辞書にグルーピングする
func _group_by_author(mods_data: Array) -> Dictionary:
	var grouped := {}
	for item in mods_data:
		var author: String = item["author"]
		if not grouped.has(author):
			grouped[author] = []
		grouped[author].append(item)
	return grouped

## 既存UIの要素を操作し、差し替え先のMarginContainerを返す
func _adjust_legacy_ui(root_info: Control) -> Control:
	var mod_list_container := root_info.get_node("ColorRect/MarginContainer") as Control
	_apply_overlay_transparency(root_info)
	_hide_default_mod_list(mod_list_container)
	return mod_list_container

## オーバーレイの透過度を上げて背景が見えるようにする
func _apply_overlay_transparency(root_info: Control) -> void:
	var color_rect := root_info.get_node("ColorRect")
	var c = color_rect.color
	color_rect.color = Color(c.r, c.g, c.b, OVERLAY_BG_ALPHA)

## 既存のMod一覧画面を非表示にする
func _hide_default_mod_list(margin: Control) -> void:
	var old_flow := margin.get_node("HFlowContainer") as Control
	old_flow.visible = false

## Mod一覧ビューを生成して配置する
func _create_view_instance(mod_list_container: Control) -> Control:
	var view := _view_scene.instance() as Control
	view.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	view.visible = true
	mod_list_container.add_child(view)
	return view

## Author別テーブルを構築して追加し、対象のScrollContainerを返す
func _create_author_tables(view: Control, grouped_data: Dictionary) -> ScrollContainer:
	var scroll := view.get_node("ModTableCenter/ModTableScroll") as ScrollContainer
	var outer_vbox := view.get_node("ModTableCenter/ModTableScroll/TableMargin/OuterVBox") as VBoxContainer
	var section_tmpl := outer_vbox.get_node("TemplateAuthorSection") as VBoxContainer
	section_tmpl.visible = false

	_configure_scrollbar(scroll)

	var grouped: Dictionary = grouped_data["grouped"]
	var authors: Array = grouped_data["authors"]
	for author in authors:
		outer_vbox.add_child(_build_author_section(section_tmpl, str(author), grouped[author]))

	return scroll

## 縦スクロールバーの最小幅を揃える
func _configure_scrollbar(scroll: ScrollContainer) -> void:
	var vbar := scroll.get_v_scrollbar()
	vbar.rect_min_size = Vector2(SCROLLBAR_WIDTH, 0)
	vbar.visible = true

## シーン内のテンプレートを複製してAuthor別セクションを組み立てる
func _build_author_section(section_tmpl: VBoxContainer, author: String, entries: Array) -> VBoxContainer:
	var section := section_tmpl.duplicate() as VBoxContainer
	section.visible = true
	var header := section.get_node("HeaderLabel") as Label
	header.text = "Author: %s" % author

	var rows_vbox := section.get_node("RowsVBox") as VBoxContainer
	var row_tmpl := rows_vbox.get_node("TemplateRow") as HBoxContainer
	row_tmpl.visible = false

	for item in entries:
		var row := row_tmpl.duplicate() as HBoxContainer
		row.visible = true
		(row.get_node("CellId/CellLabel") as Label).text = item["id"]
		(row.get_node("CellVersion/CellLabel") as Label).text = item["version"]
		(row.get_node("CellDesc/CellLabel") as Label).text = item["description"]
		rows_vbox.add_child(row)

	return section

#####################################################################
# フレーム毎に発火するイベント
#####################################################################
## 一覧が開いている間、左スティックと十字キーの上下方向の入力で全体をスクロールする
func _process(delta: float) -> void:
	if not _is_list_visible():
		return

	var scroll_dir := _get_scroll_dir()
	if scroll_dir == 0.0:
		return

	_scroll.scroll_vertical += int(scroll_dir * SCROLL_SPEED * delta)

## Mod一覧画面が表示されているか
func _is_list_visible() -> bool:
	if not is_instance_valid(_target_info) or not is_instance_valid(_scroll):
		return false
	var color_rect := _target_info.get_node("ColorRect")
	return color_rect.visible

## 左スティックと十字キーの上下方向の縦スクロール量を返す(-1.0〜1.0)
func _get_scroll_dir() -> float:
	var joy_dir := _get_action_axis("ui_joy_up", "ui_joy_down")
	var ui_dir := _get_action_axis("ui_up", "ui_down")
	var dir := ui_dir
	if abs(joy_dir) >= abs(ui_dir):
		dir = joy_dir
	return clamp(dir, -1.0, 1.0)

## 指定した負/正アクションの差分を返す(未定義アクションは0.0扱い)
func _get_action_axis(negative_action: String, positive_action: String) -> float:
	var neg := 0.0
	if InputMap.has_action(negative_action):
		neg = Input.get_action_strength(negative_action)

	var pos := 0.0
	if InputMap.has_action(positive_action):
		pos = Input.get_action_strength(positive_action)

	return pos - neg
