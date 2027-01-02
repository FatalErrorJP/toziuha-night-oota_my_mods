extends Node

const OVERLAY_SCENE := preload("res://mods/show_enemy_status_overlay/enemy_status_overlay.tscn")
const GAME_INTERFACE_SCENE_PATH := "res://src/game_objects/game_interface.tscn"

var _overlays_by_hurtbox: Dictionary = {}

#####################################################################
# このファイルが読み込まれた時に発火するイベント
#####################################################################
## 常駐ノード起動時にシーン追加の監視を開始する
func _ready() -> void:
	get_tree().connect("node_added", self, "_on_node_added")

#####################################################################
# ノード追加時に発火するイベント
#####################################################################
## GameInterfaceと敵のHurtbox追加を検知して必要な設定・接続を行う
func _on_node_added(node: Node) -> void:
	if node.filename == GAME_INTERFACE_SCENE_PATH:
		call_deferred("_hide_vanilla_enemy_info", node)
		return

	if node.is_in_group("enemy_hurtboxes"):
		_connect_hurtbox_signals(node)

## バニラ左下の敵情報UIを非表示にする
func _hide_vanilla_enemy_info(game_interface: Control) -> void:
	game_interface.get_node("AspectRatioContainer/HUD/ControlEnemyInfo").visible = false

## 敵のHurtboxに被弾・撃破・破棄シグナルを接続する
func _connect_hurtbox_signals(hurtbox: Area2D) -> void:
	_connect(hurtbox, "damaged", self, "_on_enemy_damaged", [hurtbox])
	_connect(hurtbox, "defeated", self, "_on_enemy_defeated", [hurtbox])
	_connect(hurtbox, "tree_exiting", self, "_on_enemy_tree_exiting", [hurtbox])

#####################################################################
# 敵の被弾・撃破・破棄時に発火するイベント
#####################################################################
## 敵がダメージを受けた際にオーバーレイを表示・更新する
func _on_enemy_damaged(hurtbox: Area2D) -> void:
	if not _should_show_status(hurtbox):
		return

	var overlay := _get_or_create_overlay(hurtbox)
	if overlay == null:
		return

	overlay.update_status(hurtbox.data_enemy, hurtbox.hp_now, hurtbox.hp_max)

## 敵のステータスを表示すべき条件を満たしているか判定する
func _should_show_status(hurtbox: Area2D) -> bool:
	if hurtbox.hp_now <= 0:
		return false
	if Config.get_value("difficulty", "enemyinforealtime", false) != true:
		return false
	return VarsGlobal.game_data["enemies_deaths"].has(hurtbox.identifier)

## 対象のHurtboxに紐づくオーバーレイを取得し、なければ新規作成する
func _get_or_create_overlay(hurtbox: Area2D) -> Node2D:
	if _overlays_by_hurtbox.has(hurtbox):
		var existing: Node2D = _overlays_by_hurtbox[hurtbox]
		if is_instance_valid(existing):
			return existing
		_overlays_by_hurtbox.erase(hurtbox)

	if VarsGlobal.GameScenario == null:
		return null

	var overlay := OVERLAY_SCENE.instance() as Node2D
	VarsGlobal.GameScenario.add_child(overlay)
	overlay.setup(hurtbox)
	_overlays_by_hurtbox[hurtbox] = overlay
	return overlay

## 敵が撃破された際にオーバーレイを削除する
func _on_enemy_defeated(hurtbox: Area2D) -> void:
	_remove_overlay(hurtbox)

## 敵のHurtboxがシーンから外れる際にオーバーレイを削除する
func _on_enemy_tree_exiting(hurtbox: Area2D) -> void:
	_remove_overlay(hurtbox)

#####################################################################
# 共通処理
#####################################################################
## 未接続の場合のみシグナルを接続する
func _connect(source: Object, signal_name: String, target: Object, method_name: String, binds: Array = []) -> void:
	if not source.is_connected(signal_name, target, method_name):
		source.connect(signal_name, target, method_name, binds)

## 指定したHurtboxに紐づくオーバーレイを破棄して管理辞書から外す
func _remove_overlay(hurtbox: Area2D) -> void:
	if not _overlays_by_hurtbox.has(hurtbox):
		return

	var overlay: Node2D = _overlays_by_hurtbox[hurtbox]
	_overlays_by_hurtbox.erase(hurtbox)
	if is_instance_valid(overlay):
		overlay.queue_free()
