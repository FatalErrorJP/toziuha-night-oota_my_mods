extends Node

const GAME_INTERFACE_SCENE_PATH := "res://src/game_objects/game_interface.tscn"
const POISON_DAMAGE_RATIO := 0.02

#####################################################################
# このファイルが読み込まれた時に発火するイベント
#####################################################################
## 常駐ノード起動時にシーン追加の監視を開始する
func _ready() -> void:
	get_tree().connect("node_added", self, "_on_node_added")

#####################################################################
# ノード追加時に発火するイベント
#####################################################################
## GameInterfaceの追加を検知してタイマーのシグナル接続を差し替える
func _on_node_added(node: Node) -> void:
	if node.filename == GAME_INTERFACE_SCENE_PATH:
		call_deferred("_patch_game_interface", node)

## 毒・呪い・MP自然回復の各タイマー接続をMod仕様へ差し替える
func _patch_game_interface(game_interface: Control) -> void:
	if not is_instance_valid(game_interface):
		return

	_replace_poison_timer(game_interface)
	_disable_curse_mp_drain_timer(game_interface)
	_replace_mana_recover_timer(game_interface)

## 毒ダメージ用タイマーの接続をMod側の半減処理へ差し替える
func _replace_poison_timer(game_interface: Control) -> void:
	var timer: Timer = game_interface.TimerReduceHPByPoison
	_disconnect(timer, "timeout", game_interface, "_on_TimerReduceHPByPoison_timeout")
	_connect(timer, "timeout", self, "_on_poison_timer_timeout", [game_interface])

## 呪いによるMP減少用タイマーのバニラ接続を解除する
func _disable_curse_mp_drain_timer(game_interface: Control) -> void:
	var timer: Timer = game_interface.TimerReduceMPByCurse
	_disconnect(timer, "timeout", game_interface, "_on_TimerReduceMPByCurse_timeout")

## MP自然回復用タイマーの接続を呪い判定付きの処理へ差し替える
func _replace_mana_recover_timer(game_interface: Control) -> void:
	var timer: Timer = game_interface.TimerRecoverMana
	_disconnect(timer, "timeout", game_interface, "_on_TimerRecoverMana_timeout")
	_connect(timer, "timeout", self, "_on_mana_recover_timer_timeout", [game_interface])

#####################################################################
# 差し替え後のタイマー処理
#####################################################################
## 毒状態時のスリップダメージを最大HPの2%(最低1)に抑えて適用する
func _on_poison_timer_timeout(game_interface: Control) -> void:
	if VarsGlobal.game_data["player_hp_now"] <= 1:
		return

	var damage_poison := int(VarsGlobal.game_data["player_hp_max"] * POISON_DAMAGE_RATIO)
	if damage_poison < 1:
		damage_poison = 1

	VarsGlobal.Player.HurtBox.reduce_hp(damage_poison)

	if VarsGlobal.game_data["player_hp_now"] == 0:
		VarsGlobal.game_data["player_hp_now"] = 1

	game_interface.update_hud_values(true)

	if VarsGlobal.game_data["player_poisoned"] == false:
		game_interface.TimerReduceHPByPoison.stop()

## 呪い状態でない場合のみバニラのMP自然回復処理を実行する
func _on_mana_recover_timer_timeout(game_interface: Control) -> void:
	if VarsGlobal.game_data["player_cursed"]:
		return
	game_interface._on_TimerRecoverMana_timeout()

#####################################################################
# 共通処理
#####################################################################
## 指定したシグナルが接続済みの場合のみ切断する
func _disconnect(source: Object, signal_name: String, target: Object, method_name: String) -> void:
	if source.is_connected(signal_name, target, method_name):
		source.disconnect(signal_name, target, method_name)

## 指定したシグナルが未接続の場合のみ接続する
func _connect(source: Object, signal_name: String, target: Object, method_name: String, binds: Array = []) -> void:
	if not source.is_connected(signal_name, target, method_name):
		source.connect(signal_name, target, method_name, binds)
