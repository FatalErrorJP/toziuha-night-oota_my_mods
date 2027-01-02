extends Node2D

const ATTR_ICON_SCENE := preload("res://src/ui_elements/attrb_icon_elemental.tscn")

const ATTR_INDEX_MAP := {
	"aqua": 0,
	"pyro": 1,
	"frigo": 2,
	"aeria": 3,
	"electro": 4,
	"lux": 5,
	"tenebris": 6
}

onready var _hitbox_guide: ReferenceRect = $HitboxGuide
onready var _content: VBoxContainer = $Content
onready var _attr_icons: HBoxContainer = $Content/AttrIcons
onready var _health_bar: TextureProgress = $Content/HealthBar
onready var _anim_show: AnimationPlayer = $AnimShow

var _target_hurtbox: Area2D = null
var _anchor_ratio: Vector2 = Vector2(0.5, 0.75)
var _icons_built: bool = false

#####################################################################
# このファイルが読み込まれた時に発火するイベント
#####################################################################
## エディタ上のガイド枠に対する相対位置比率を算出し、実行開始時は透明にしておく
func _ready() -> void:
	_init_anchor_ratio_from_guide()
	_content.modulate.a = 0.0

## HitboxGuideとContentの配置から相対比率を求め、Contentの原点を上端中央へ揃える
func _init_anchor_ratio_from_guide() -> void:
	var guide_rect := _hitbox_guide.get_rect()
	var content_width := _content.rect_size.x * _content.rect_scale.x
	var content_center_x := _content.rect_position.x + (content_width * 0.5)
	var content_top_y := _content.rect_position.y

	_anchor_ratio = Vector2(
		(content_center_x - guide_rect.position.x) / guide_rect.size.x,
		(content_top_y - guide_rect.position.y) / guide_rect.size.y
	)
	_content.rect_position = Vector2(-content_width * 0.5, 0.0)

#####################################################################
# 毎フレーム発火するイベント
#####################################################################
## 追従対象のHurtboxのヒットボックス矩形に合わせてオーバーレイを移動する
func _process(_delta: float) -> void:
	if not is_instance_valid(_target_hurtbox):
		queue_free()
		return

	_sync_position_to_hurtbox()

#####################################################################
# 外部から呼び出される制御処理
#####################################################################
## 追従対象のHurtboxを設定して初期位置を合わせる
func setup(hurtbox: Area2D) -> void:
	_target_hurtbox = hurtbox
	_sync_position_to_hurtbox()

## HPバーと属性アイコンを更新してフェード表示アニメーションを再生する
func update_status(enemy_data: Dictionary, hp_now: int, hp_max: int) -> void:
	if not _icons_built:
		_build_attr_icons(enemy_data)
		_icons_built = true

	_health_bar.max_value = hp_max
	_health_bar.value = hp_now

	_anim_show.stop(true)
	_anim_show.play("RESET")
	_anim_show.play("show")

## 敵データから属性アイコン一覧を生成して配置する
func _build_attr_icons(enemy_data: Dictionary) -> void:
	for child in _attr_icons.get_children():
		child.queue_free()

	_append_attr_icons(enemy_data["weak"], 1)
	_append_attr_icons(enemy_data["strong"], 2)
	_append_attr_icons(enemy_data["invulnerable"], 3)
	_append_attr_icons(enemy_data["absorb"], 4)

## 指定した属性文字列リストからアイコンを生成して追加する
func _append_attr_icons(attr_csv: String, icon_type: int) -> void:
	if attr_csv == "*":
		return

	for attr_name in attr_csv.split(",", false):
		if not ATTR_INDEX_MAP.has(attr_name):
			continue
		var icon := ATTR_ICON_SCENE.instance() as Control
		icon.type = icon_type
		icon.attrb_elemental = ATTR_INDEX_MAP[attr_name]
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_attr_icons.add_child(icon)

#####################################################################
# 共通処理
#####################################################################
## 対象Hurtboxのヒットボックス矩形内の相対位置へノードを配置する
func _sync_position_to_hurtbox() -> void:
	var hitbox_rect := _calc_hurtbox_global_rect(_target_hurtbox)
	global_position = hitbox_rect.position + Vector2(
		hitbox_rect.size.x * _anchor_ratio.x,
		hitbox_rect.size.y * _anchor_ratio.y
	)

## Hurtbox配下の有効なCollisionShape2Dからワールド座標の矩形を計算する
func _calc_hurtbox_global_rect(hurtbox: Area2D) -> Rect2:
	var has_rect := false
	var merged_rect := Rect2()

	for child in hurtbox.get_children():
		if not (child is CollisionShape2D):
			continue
		if child.disabled or child.shape == null:
			continue

		var shape_rect := _calc_collision_shape_rect(child)
		if not has_rect:
			merged_rect = shape_rect
			has_rect = true
		else:
			merged_rect = merged_rect.merge(shape_rect)

	if has_rect:
		return merged_rect
	return Rect2(hurtbox.global_position, Vector2.ZERO)

## 単一のCollisionShape2Dのワールド座標における外接矩形を計算する
func _calc_collision_shape_rect(col: CollisionShape2D) -> Rect2:
	var local_size := Vector2.ZERO
	var shape := col.shape

	if shape is RectangleShape2D:
		local_size = shape.extents * 2.0
	elif shape is CapsuleShape2D:
		local_size = Vector2(shape.radius * 2.0, shape.height + (shape.radius * 2.0))
	elif shape is CircleShape2D:
		local_size = Vector2(shape.radius * 2.0, shape.radius * 2.0)

	var world_size := Vector2(
		local_size.x * abs(col.global_scale.x),
		local_size.y * abs(col.global_scale.y)
	)
	return Rect2(col.global_position - (world_size * 0.5), world_size)
