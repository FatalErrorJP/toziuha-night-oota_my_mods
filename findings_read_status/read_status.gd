extends Node

const DATA_KEY := "mod_marked_findings"
const UNREAD_COLOR := Color.burlywood
const READ_COLOR := Color.white

func _ready() -> void:
	get_tree().connect("node_added", self, "_on_node_added")

func _on_node_added(node: Node) -> void:
	var finding_id := _get_finding_id(node)
	if finding_id < 0:
		return
	if _is_not_game_data_ready():
		return

	if _is_unread(finding_id):
		_set_button_colors(node, UNREAD_COLOR)

	node.connect("focus_exited", self, "_on_finding_focus_exited", [node, finding_id])

## ボタン名から発見した文書のID(Enum定義順の番号)を抽出する。対象外の場合は-1を返す
func _get_finding_id(node: Node) -> int:
	# 発見した文書用のNodeは、BtnNote-xx(自動リネーム時は@BtnNote-xx@N)という名前のButtonとして生成される。
	# それ以外のNodeは本Modとは関係ないNodeなので無視する。
	if not (node is Button):
		return -1

	# BtnNote-xx(または@BtnNote-xx@N)という名前からxxの部分を抜き出す。
	# xxは発見した文書のEnumの定義順の番号に相当する。
	var btn_name: String = node.name
	if btn_name.begins_with("@"):
		btn_name = btn_name.substr(1)

	if btn_name.begins_with("BtnNote-"):
		return int(btn_name.replace("BtnNote-", "").split("@")[0])
	return -1

## フォーカスが外れた時のイベント処理
func _on_finding_focus_exited(btn: Button, finding_id: int) -> void:
	# 既に既読済の場合は何もしない
	if _is_read(finding_id):
		return

	# フォーカスが外れたタイミングで既読扱いに変更する
	_mark_as_read(finding_id)
	_set_button_colors(btn, READ_COLOR)

## ゲーム起動直後などだとまだメモリに展開されていない可能性があるので、念のための防止措置
func _is_game_data_ready() -> bool:
	return "game_data" in VarsGlobal and VarsGlobal.game_data is Dictionary

## ゲーム起動直後などだとまだメモリに展開されていない可能性があるので、念のための防止措置
func _is_not_game_data_ready() -> bool:
	return not _is_game_data_ready()

## 既読済か
func _is_read(finding_id: int) -> bool:
	if VarsGlobal.game_data.has(DATA_KEY):
		return VarsGlobal.game_data[DATA_KEY].has(finding_id)
	return false

## 未読か
func _is_unread(finding_id: int) -> bool:
	return not _is_read(finding_id)

## 既読にする
func _mark_as_read(finding_id: int) -> void:
	if _is_read(finding_id):
		return

	if VarsGlobal.game_data.has(DATA_KEY):
		VarsGlobal.game_data[DATA_KEY].append(finding_id)
	else:
		VarsGlobal.game_data[DATA_KEY] = [finding_id]

## ボタンの文字色を変更する
func _set_button_colors(btn: Button, color: Color) -> void:
	btn.add_color_override("font_color", color)
	btn.add_color_override("font_color_focus", color)
