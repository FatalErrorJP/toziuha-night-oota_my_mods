extends CanvasLayer

signal hint_dialog_answered(enabled)

onready var _dialog: PanelContainer = $HintDialog
onready var _prompt_label: Label = $HintDialog/VBoxContainer/PromptLabel
onready var _yes_button: Button = $HintDialog/VBoxContainer/ButtonsHBox/YesButton
onready var _no_button: Button = $HintDialog/VBoxContainer/ButtonsHBox/NoButton

#####################################################################
# このファイルが読み込まれた時に発火するイベント
#####################################################################
## ダイアログ起動時にポーズ設定・文言設定・ボタンシグナル接続を行う
func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	update_texts()
	_yes_button.connect("pressed", self, "_on_yes_pressed")
	_no_button.connect("pressed", self, "_on_no_pressed")

## 現在の言語設定に合わせてダイアログの文言を更新する
func update_texts() -> void:
	_prompt_label.text = tr("QHG_SHELF_PROMPT")
	_yes_button.text = tr("QHG_CHOICE_YES")
	_no_button.text = tr("QHG_CHOICE_NO")

## はい/いいえ のいずれかのボタンへフォーカスを移す
func focus_dialog_button(is_yes: bool) -> void:
	var target: Button = _no_button
	if is_yes:
		target = _yes_button
	target.call_deferred("grab_focus")

## ダイアログボタンのフォーカスを外して初期未選択状態にする
func clear_dialog_focus() -> void:
	get_viewport().gui_release_focus()

## ダイアログの表示状態を切り替える
func set_dialog_visible(is_visible: bool) -> void:
	if is_visible:
		update_texts()
	_dialog.visible = is_visible

## ダイアログが表示中かどうかを返す
func is_dialog_visible() -> bool:
	return _dialog.visible

## 「はい」ボタン押下時の通知
func _on_yes_pressed() -> void:
	emit_signal("hint_dialog_answered", true)

## 「いいえ」ボタン押下時の通知
func _on_no_pressed() -> void:
	emit_signal("hint_dialog_answered", false)
