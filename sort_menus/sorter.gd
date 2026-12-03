extends Node

var _last_paused: bool = false

## 独自ルールに則ってソートを実施するための補助クラス
## order_listには、ソート順を優先したいものを指定する
class CustomSorter:
	const UNLISTED_RANK_OFFSET := 10000

	var order_list: Array
	var invert: bool

	func _init(p_order_list: Array = [], p_invert: bool = false) -> void:
		order_list = p_order_list
		invert = p_invert

	## ランク付け。order_listにないものはオフセット値を足して大きい数字にすることで表示順を後ろにする
	func _rank(id: int) -> int:
		if order_list.empty():
			return id

		var index := order_list.find(id)
		if index != -1:
			return index

		return id + UNLISTED_RANK_OFFSET

	## invert = trueを指定するとソート順が逆になる
	func compare(a: int, b: int) -> bool:
		var rank_a := _rank(a)
		var rank_b := _rank(b)

		if invert:
			return rank_a > rank_b
		else:
			return rank_a < rank_b

var _sort_rules := {
	# INVENTORY（インベントリ）
	"player_inventory": CustomSorter.new([
		# 体力回復ポーション系（ヒールポーション, ハイポーション）
		GVar.INVENTORY_ITEM.POTION_HEALTH, GVar.INVENTORY_ITEM.SUPERPOTIONHEALTH,
		# マナ回復ポーション系（マナポーション, ハイマナポーション）
		GVar.INVENTORY_ITEM.POTION_MANA, GVar.INVENTORY_ITEM.SUPERPOTIONMANA,
		# 状態異常回復（救急箱, 解毒剤）
		GVar.INVENTORY_ITEM.FIRST_AID_KIT, GVar.INVENTORY_ITEM.POTION_POISON,
		# 状態異常回復（解呪薬, チチャ飲料）
		GVar.INVENTORY_ITEM.POTION_CURSE, GVar.INVENTORY_ITEM.CHICHA,
		# 食料系（一切れのパン, チキンレッグ, ビールジョッキ）
		GVar.INVENTORY_ITEM.PAN, GVar.INVENTORY_ITEM.CHIKEN_LEG, GVar.INVENTORY_ITEM.BEER,
		# 食料系（メロンパン, 腐ったチキンレッグ, 悪臭を放つ肉）
		GVar.INVENTORY_ITEM.MELONPAN, GVar.INVENTORY_ITEM.ROTTEN_CHIKEN_LEG, GVar.INVENTORY_ITEM.STINKING_FLESH,
		# 料理系（ガロピント, ナカタマル）
		GVar.INVENTORY_ITEM.GALLOPINTO, GVar.INVENTORY_ITEM.NACATAMAL,
		# 料理系（ビゴロン, ピノリージョ）
		GVar.INVENTORY_ITEM.VIGORON, GVar.INVENTORY_ITEM.PINOL,
		# エリア専用（コーヒー, めまい薬）
		GVar.INVENTORY_ITEM.COFEE, GVar.INVENTORY_ITEM.DIZZY_MEDICINE,
		# 特殊アイテム系（カルパティシア, 精製カルパティシア, 銀板写真のプレート）
		GVar.INVENTORY_ITEM.CARPATITIA, GVar.INVENTORY_ITEM.SUPERCARPATITIA, GVar.INVENTORY_ITEM.DAGERROPLATE,
		# 写真（写真, グアルダバランコの写真, ケツァールの写真）
		GVar.INVENTORY_ITEM.FOTOGRAPHY, GVar.INVENTORY_ITEM.FOTOGRAPHY_A, GVar.INVENTORY_ITEM.FOTOGRAPHY_B,
		# 写真（トロゴズの写真, グアカマヤの写真, イグイーロの写真）
		GVar.INVENTORY_ITEM.FOTOGRAPHY_C, GVar.INVENTORY_ITEM.FOTOGRAPHY_D, GVar.INVENTORY_ITEM.FOTOGRAPHY_E,
		# 難易度調整系（甘いキャンディ, サワーキャンディ）
		GVar.INVENTORY_ITEM.CANDYDIFF, GVar.INVENTORY_ITEM.CANDYDIFFB,
		# 素材(汎用)（試験管, 硫酸）
		GVar.INVENTORY_ITEM.TEST_TUBE, GVar.INVENTORY_ITEM.ACIDSULFUR,
		# 素材(鉱物)（鉄鉱石, 銅鉱石, 銀鉱石）
		GVar.INVENTORY_ITEM.MINERAL_FE, GVar.INVENTORY_ITEM.MINERAL_CU, GVar.INVENTORY_ITEM.MINERAL_AG,
		# 素材(鉱物)（辰砂, 金塊, 錫石）
		GVar.INVENTORY_ITEM.MINERAL_HG, GVar.INVENTORY_ITEM.MINERAL_AU, GVar.INVENTORY_ITEM.MINERAL_SN,
		# 素材(鉱物)（ガレナ, 銑鉄）
		GVar.INVENTORY_ITEM.MINERAL_PB, GVar.INVENTORY_ITEM.PIGIRON,
		# 素材(その他)（アホイゼテスの仮面, ガスマスク用フィルター, 破損したガスマスク）
		GVar.INVENTORY_ITEM.AHUIZOTEMASK, GVar.INVENTORY_ITEM.GASMASKFILTER, GVar.INVENTORY_ITEM.GASMASKBROKEN,
		# 素材(高純度)（高純度の鉛, 高純度の水銀, 高純度の金）
		GVar.INVENTORY_ITEM.PB_ELEMT, GVar.INVENTORY_ITEM.HG_ELEMT, GVar.INVENTORY_ITEM.AU_ELEMT,
		# 素材(高純度)（高純度の錫, 高純度の銀）
		GVar.INVENTORY_ITEM.SN_ELEMT, GVar.INVENTORY_ITEM.AG_ELEMT,
		# 素材(高純度)（高純度の銅, 高純度の鉄）
		GVar.INVENTORY_ITEM.CU_ELEMT, GVar.INVENTORY_ITEM.FE_ELEMT,
		# イベントアイテム（鋼鉄の歯車, ヘスペリデスのコイン, カロンのコイン）
		GVar.INVENTORY_ITEM.GEARIRON, GVar.INVENTORY_ITEM.APPLECOIN, GVar.INVENTORY_ITEM.CARONTECOIN,
		# イベントアイテム（宝石の装飾品, アミノメタン化合物, カラベラの果実）
		GVar.INVENTORY_ITEM.ORNAMENT_GEMSTONE, GVar.INVENTORY_ITEM.METIL, GVar.INVENTORY_ITEM.CALAVERAFRUIT,
		# 鍵（翡翠の鍵, アメジストの鍵）
		GVar.INVENTORY_ITEM.JADEKEY, GVar.INVENTORY_ITEM.AMETHYSTKEY,
	]),
	# ALLOYS（元素結合）
	"player_ec_alloy": CustomSorter.new([
		GVar.ALLOYS.C,  # 炭素（無）
		GVar.ALLOYS.H,  # 水素（水）
		GVar.ALLOYS.P,  # リン（火）
		GVar.ALLOYS.N,  # 窒素（氷）
		GVar.ALLOYS.O,  # 酸素（風）
		GVar.ALLOYS.AG, # 銀（雷）
		GVar.ALLOYS.MG, # マグネシウム（光）
		GVar.ALLOYS.XE, # キセノン（闇）
	]),
	# EC_ACTION（アクションスキル）
	"player_ec_action": CustomSorter.new([
		# 無属性（鉄の斧, 鉄の斧・改）
		GVar.EC_ACTION.FERRUM_ASCIA, GVar.EC_ACTION.FERRUM_ASCIA_MERIO,
		# 無属性（手裏剣, 手裏剣・改）
		GVar.EC_ACTION.FERRUM_STELLA, GVar.EC_ACTION.FERRUM_STELLA_MERIO,
		# 無属性（ブラッドスピア, ブラッドレイン）
		GVar.EC_ACTION.SANGRI_IMPALIA, GVar.EC_ACTION.PLUVIA_SANGRI,
		# 無属性（紅き竜, 重力反転）
		GVar.EC_ACTION.RUBRUS_DRACO, GVar.EC_ACTION.CONTRARIUS_GRAVITAS,
		# 水属性（アクアブラスト, アクアトルネード）
		GVar.EC_ACTION.AQUA_FLUERE, GVar.EC_ACTION.VOLTUSA,
		# 火属性（フレイムショット, フレイムショット・改, フレイムフィールド）
		GVar.EC_ACTION.PYRO_PROIECTUM, GVar.EC_ACTION.PYRO_PROIECTUM_MERIO, GVar.EC_ACTION.PERMETRI_CALORIS,
		# 氷属性（アイスピラー, アイスピラー・改, 凍結の波動）
		GVar.EC_ACTION.FRIGUS_PILAR, GVar.EC_ACTION.FRIGUS_PILAR_MERIO, GVar.EC_ACTION.CONGELATIO,
		# 風属性（疾走, エアブレード, エアブレード・改）
		GVar.EC_ACTION.RAPIS_MOTUS, GVar.EC_ACTION.AETHERIS_GLADIO, GVar.EC_ACTION.AETHERIS_GLADIO_MERIO,
		# 雷属性（ライトニングスフィア）
		GVar.EC_ACTION.ELECTRO_SPHAERA,
		# 光属性（光の石碑, 光の石碑・改, 闇を照らす光）
		GVar.EC_ACTION.LUX_PILAR, GVar.EC_ACTION.LUX_PILAR_MERIO, GVar.EC_ACTION.LUX_TENEBRIS,
		# 闇属性（ガンマ・レイ）
		GVar.EC_ACTION.DISSOLVIO_RADIUM,
	]),
	# ABILITY（パッシブスキル）
	"player_ec_ability": CustomSorter.new(),
	# EQUIP（装備）
	"player_equip_items": CustomSorter.new(),
	# KEYS_OBJECTS（キーアイテム）
	"player_key_objects": CustomSorter.new([
		# 鍵（青銅の鍵, 銀の鍵, 黄金の鍵, 髑髏の鍵）
		GVar.KEYS_OBJECTS.BRONZE_KEY, GVar.KEYS_OBJECTS.SILVER_KEY, GVar.KEYS_OBJECTS.GOLD_KEY, GVar.KEYS_OBJECTS.SKULLKEY,
		# 元素メダル（水素, 窒素, 酸素, ケイ素）
		GVar.KEYS_OBJECTS.MEDALLION_H, GVar.KEYS_OBJECTS.MEDALLION_N, GVar.KEYS_OBJECTS.MEDALLION_O, GVar.KEYS_OBJECTS.MEDALLION_SI,
		# 元素メダル（硫黄, 塩素, 鉄）
		GVar.KEYS_OBJECTS.MEDALLION_S, GVar.KEYS_OBJECTS.MEDALLION_CL, GVar.KEYS_OBJECTS.MEDALLION_FE,
	]),
	# FINDINGS（発見した文書）
	# 本体側の UI 表示時に invert() されるため、ここでは降順（true）でソートする
	"player_notes": CustomSorter.new([
		# 用語・世界観（錬金術師, 錬金術協会, デーモン, トジウハ, トジウハの夜）
		GVar.NOTES.ALCHEMIST, GVar.NOTES.THEORDER, GVar.NOTES.DEMON, GVar.NOTES.TOZIUHA, GVar.NOTES.ABOUTTOZIUHANIGHT,
		# 用語・世界観（アホイゼテス, 使徒, イクスクィクの加護）
		GVar.NOTES.AHUIZOTE, GVar.NOTES.ADEPTIS, GVar.NOTES.ABOUTIXQUICCIRCUIT,
		# 用語・世界観（シュトラールソンドとキャベンディッシュ, タハウアテペトル諸島, 火山の有毒ガス）
		GVar.NOTES.ABOUT_STRALSUND, GVar.NOTES.TAHUATEPETL, GVar.NOTES.ABOUT_VOLCAN_GAS,
		# 登場人物（アレッサ, レイチェル, マーガレット, ガブリエル, オーラ）
		GVar.NOTES.ALESSA, GVar.NOTES.RACHEL, GVar.NOTES.MARGARET, GVar.NOTES.GABRIEL, GVar.NOTES.AURA,
		# 登場人物（キャベンディッシュ姉弟, シール, エリシア, 族長ディリアン）
		GVar.NOTES.CAVENDISH_BROTHERS, GVar.NOTES.SHEAL, GVar.NOTES.ELISIAADEPTIS, GVar.NOTES.ABOUTDIRIAN,
	], true),
	# TREASURES（宝物）
	"player_treasures": CustomSorter.new(),
}

func _process(_delta: float) -> void:
	if not _is_game_data_ready():
		return

	# ポーズ中に何度もソート処理が呼ばれないように制御する
	var is_paused: bool = get_tree().paused
	if is_paused and not _last_paused:
		_sort_game_data()
		_refresh_ui()
	_last_paused = is_paused

func _sort_game_data() -> void:
	var game_data: Dictionary = VarsGlobal.game_data

	for category_key in _sort_rules.keys():
		if not game_data.has(category_key):
			continue

		var sorter: CustomSorter = _sort_rules[category_key]
		var target = game_data[category_key]

		# 基本はArray
		if target is Array:
			target.sort_custom(sorter, "compare")
		# INVENTORY（インベントリ）とALLOYS（元素結合）はDictionary
		elif target is Dictionary:
			var item_ids: Array = target.keys()
			item_ids.sort_custom(sorter, "compare")
			var sorted_dict := {}
			for item_id in item_ids:
				sorted_dict[item_id] = target[item_id]
			game_data[category_key] = sorted_dict

# メニュー画面を開いた直後はまだソート処理が反映されていないため、画面を再描画する
func _refresh_ui() -> void:
	if not _is_game_interface_ready():
		return

	var game_interface = VarsGlobal.GameInterface
	if game_interface.CtrlPauseEquip.visible:
		game_interface._on_EquipTabContainer_tab_changed(0)
	elif game_interface.CtrlMap.visible:
		game_interface._on_MapTabContainer_tab_changed(0)

# ゲーム起動直後などだとまだメモリに展開されていない可能性があるので、念のための防止措置
func _is_game_data_ready() -> bool:
	return "game_data" in VarsGlobal and VarsGlobal.game_data is Dictionary

# ゲーム起動直後などだとまだメモリに展開されていない可能性があるので、念のための防止措置
func _is_game_interface_ready() -> bool:
	return "GameInterface" in VarsGlobal and is_instance_valid(VarsGlobal.GameInterface)
