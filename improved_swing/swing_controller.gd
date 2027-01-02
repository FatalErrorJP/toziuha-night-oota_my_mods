extends Node

const SWING_CHAIN_SCENE_PATH := "res://src/game_objects/swing_chain.tscn"

# 加速の1回あたり角速度加算量と間隔(小刻み・控えめ調整)
const COOLDOWN_IMPULSE_NORMAL := 0.007
const COOLDOWN_IMPULSE_SHORT := 0.005
const COOLDOWN_INTERVAL := 0.15

# 逆方向入力時の緩やかな減速係数(1フレームあたり)
const BRAKE_DAMPING := 0.96

# 静止状態とみなす角速度のしきい値(この範囲内なら左右どちらにも加速可能)
const STOP_VELOCITY_THRESHOLD := 0.005
const SHORT_ARM_LENGTH := 50.0

var _kick_cooldown_left: float = 0.0
var _holding_attack_virtually: bool = false

#####################################################################
# このファイルが読み込まれた時に発火するイベント
#####################################################################
## 常駐ノード起動時にシーン追加の監視を開始する
func _ready() -> void:
	get_tree().connect("node_added", self, "_on_node_added")

#####################################################################
# ノード追加時に発火するイベント
#####################################################################
## SwingChainの追加を検知してバニラのkick処理を無効化する
func _on_node_added(node: Node) -> void:
	if node.filename == SWING_CHAIN_SCENE_PATH:
		call_deferred("_disable_vanilla_kick", node)

## TimerCoolDownを常時稼働させ、バニラ側のkick()が発火しないようにする
func _disable_vanilla_kick(swing_chain: Node2D) -> void:
	if not is_instance_valid(swing_chain):
		return
	var cooldown_timer: Timer = swing_chain.get_node("TimerCoolDown")
	cooldown_timer.one_shot = false
	cooldown_timer.start(10.0)

#####################################################################
# 毎フレーム発火するイベント
#####################################################################
## スイング中はattackを仮想押下して継続させ、終了時に解除する
func _process(_delta: float) -> void:
	if _find_active_swing_chain() != null:
		_press_virtual_attack()
		return
	_release_virtual_attack()

## attack入力が離されていれば仮想的に押下する
func _press_virtual_attack() -> void:
	if Input.is_action_pressed("attack"):
		return
	Input.action_press("attack")
	_holding_attack_virtually = true

## Modが仮想的に押下しているattack入力を解除する
func _release_virtual_attack() -> void:
	if not _holding_attack_virtually:
		return
	Input.action_release("attack")
	_holding_attack_virtually = false

#####################################################################
# 物理フレームごとに発火するイベント
#####################################################################
## スイング中のジャンプ離脱と左右入力による加減速を制御する
func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return

	if _kick_cooldown_left > 0.0:
		_kick_cooldown_left -= delta

	var active_chain := _find_active_swing_chain()
	if active_chain == null:
		return

	if Input.is_action_just_pressed("jump"):
		call_deferred("_release_swing_by_jump", active_chain)
		return

	_update_pendulum_velocity(active_chain)

## ジャンプボタン離脱時に仮想押下を解除してスイングを終了する
func _release_swing_by_jump(swing_chain: Node2D) -> void:
	_release_virtual_attack()
	if not is_instance_valid(swing_chain) or not swing_chain._active:
		return
	swing_chain.stop_swing()

## 左右入力に応じて振り子の角速度を加速または減速する
func _update_pendulum_velocity(swing_chain: Node2D) -> void:
	if swing_chain._reached_limit:
		return

	var input_dir := _get_horizontal_input_dir()
	if input_dir == 0:
		return

	var pendulum = swing_chain.StartPendulum
	if not _is_same_direction_or_stopped(pendulum.angular_velocity, input_dir):
		pendulum.angular_velocity *= BRAKE_DAMPING
		return

	if _kick_cooldown_left > 0.0:
		return

	_kick_cooldown_left = COOLDOWN_INTERVAL
	pendulum.add_angular_velocity(input_dir * _calc_accel_impulse(pendulum))

## 左右の押下状態から入力方向(-1, 0, 1)を返す
func _get_horizontal_input_dir() -> int:
	var left := Input.is_action_pressed("ui_left")
	var right := Input.is_action_pressed("ui_right")
	if left and not right:
		return -1
	if right and not left:
		return 1
	return 0

## 現在の角速度に対して加速方向(同方向またはほぼ静止)かを判定する
func _is_same_direction_or_stopped(angular_velocity: float, input_dir: int) -> bool:
	if abs(angular_velocity) <= STOP_VELOCITY_THRESHOLD:
		return true
	return angular_velocity * input_dir > 0.0

## 鎖の長さに応じた1回あたりの加速量を返す
func _calc_accel_impulse(pendulum: Node2D) -> float:
	if pendulum.arm_length < SHORT_ARM_LENGTH:
		return COOLDOWN_IMPULSE_SHORT
	return COOLDOWN_IMPULSE_NORMAL

#####################################################################
# 共通処理
#####################################################################
## 現在スイング中(_active == true)のSwingChainを探して返す
func _find_active_swing_chain() -> Node2D:
	for node in get_tree().get_nodes_in_group("swing_chain"):
		if node._active:
			return node
	return null
