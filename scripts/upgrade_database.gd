class_name UpgradeDatabase

# ===========================================================
# アップグレードデータベース
# ===========================================================
# 各エントリのフィールド:
#   id    : 識別子 (String)
#   name  : カード上部に表示される名前 (String)
#   desc  : 説明文を返す Callable (func(ctx) -> String)
#   type  : 効果の種類 (String)  ← 下記 "type 一覧" 参照
#   key   : 対象のQTEキー (String)  ← atk/hits系のみ使用
#   value : 効果量を返す Callable (func(ctx) -> int)
#   icon  : テクスチャのリソースパス (String, "" でアイコン無し)
#
# type 一覧:
#   "atk"       : 特定QTEの攻撃力増加  (key = QTE種別)
#   "atk_all"   : 全QTEの攻撃力増加
#   "hits"      : 特定QTEのランチャー/攻撃回数増加  (key = QTE種別)
#   "hits_all"  : 全QTEのランチャー増加
#   "heal"      : HP回復  (amount 分だけ回復、最大HP上限あり)
#   "max_hp"    : 最大HP増加 + 同量HP回復
#   "full_heal" : HPを最大まで完全回復
#
# ctx 辞書のキー一覧 (Callableに渡される):
#   ctx["stage"]          : 現在のステージ番号 (int)
#   ctx["stats"]          : QTEステータス辞書 (Dictionary)
#   ctx["player_hp"]      : 現在のプレイヤーHP (int)
#   ctx["player_max_hp"]  : プレイヤーの最大HP (int)
#   ctx["enemy_type"]     : 敵タイプ ("mob" / "miniboss" / "boss")
# ===========================================================


# ----------------------------------------------------------
# 雑魚敵撃破プール
# ----------------------------------------------------------
static func mob_pool() -> Array:
	return [
		{
			"id":    "atk_single",
			"name":  "通常QTE\n攻撃力アップ",
			"desc":  func(_ctx): return "通常QTEの攻撃力\n+20",
			"type":  "atk", "key": "single",
			"value": func(_ctx): return 20,
			"icon":  "res://images/単押しQTE射出元仮.png"
		},
		{
			"id":    "atk_simultaneous",
			"name":  "同時押しQTE\n攻撃力アップ",
			"desc":  func(_ctx): return "同時押しQTEの攻撃力\n+30",
			"type":  "atk", "key": "simultaneous",
			"value": func(_ctx): return 30,
			"icon":  "res://images/同時押しQTE射出元仮.png"
		},
		{
			"id":    "atk_timing",
			"name":  "タイミングQTE\n攻撃力アップ",
			"desc":  func(_ctx): return "タイミングQTEの攻撃力\n+50",
			"type":  "atk", "key": "timing",
			"value": func(_ctx): return 50,
			"icon":  "res://images/タイミングQTE射出元仮.png"
		},
		{
			"id":    "atk_mash",
			"name":  "連打QTE\n攻撃力アップ",
			"desc":  func(_ctx): return "連打QTEの攻撃力\n+10",
			"type":  "atk", "key": "mash",
			"value": func(_ctx): return 10,
			"icon":  "res://images/連打QTE射出元仮.png"
		},
		{
			"id":    "atk_finish",
			"name":  "フィニッシュ\n攻撃力アップ",
			"desc":  func(_ctx): return "フィニッシュの攻撃力\n+100",
			"type":  "atk", "key": "finish",
			"value": func(_ctx): return 100,
			"icon":  "res://images/フィニッシュアイコン仮.png"
		},
		{
			"id":    "hits_single",
			"name":  "通常QTE\nランチャー増加",
			"desc":  func(_ctx): return "通常QTEのランチャー\n+1",
			"type":  "hits", "key": "single",
			"value": func(_ctx): return 1,
			"icon":  "res://images/単押しQTE射出元仮.png"
		},
		{
			"id":    "hits_simultaneous",
			"name":  "同時押しQTE\nランチャー増加",
			"desc":  func(_ctx): return "同時押しQTEのランチャー\n+1",
			"type":  "hits", "key": "simultaneous",
			"value": func(_ctx): return 1,
			"icon":  "res://images/同時押しQTE射出元仮.png"
		},
		{
			"id":    "hits_timing",
			"name":  "タイミングQTE\nランチャー増加",
			"desc":  func(_ctx): return "タイミングQTEのランチャー\n+1",
			"type":  "hits", "key": "timing",
			"value": func(_ctx): return 1,
			"icon":  "res://images/タイミングQTE射出元仮.png"
		},
		{
			"id":    "hits_mash",
			"name":  "連打QTE\nランチャー増加",
			"desc":  func(_ctx): return "連打QTEのランチャー\n+1",
			"type":  "hits", "key": "mash",
			"value": func(_ctx): return 1,
			"icon":  "res://images/連打QTE射出元仮.png"
		},
		{
			"id":    "hits_finish",
			"name":  "フィニッシュ\n攻撃回数増加",
			"desc":  func(_ctx): return "フィニッシュの攻撃回数\n+1",
			"type":  "hits", "key": "finish",
			"value": func(_ctx): return 1,
			"icon":  "res://images/フィニッシュアイコン仮.png"
		},
		{
			"id":    "heal_hp",
			"name":  "HP回復",
			"desc":  func(_ctx): return "HPを500回復する",
			"type":  "heal", "key": "hp",
			"value": func(_ctx): return 500,
			"icon":  "res://images/HP回復仮.png"
		},
	]


# ----------------------------------------------------------
# 中ボス撃破プール
# ----------------------------------------------------------
static func miniboss_pool() -> Array:
	return [
		{
			"id":    "mb_atk_all",
			"name":  "全QTE\n攻撃力アップ",
			"desc":  func(_ctx): return "全QTEの攻撃力\n+15",
			"type":  "atk_all", "key": "",
			"value": func(_ctx): return 15,
			"icon":  ""
		},
		{
			"id":    "mb_max_hp",
			"name":  "最大HP増加",
			"desc":  func(_ctx): return "最大HPを300増加\nHPも300回復",
			"type":  "max_hp", "key": "hp",
			"value": func(_ctx): return 300,
			"icon":  ""
		},
		{
			"id":    "mb_heal_large",
			"name":  "HP大回復",
			"desc":  func(_ctx): return "HPを800回復する",
			"type":  "heal", "key": "hp",
			"value": func(_ctx): return 800,
			"icon":  ""
		},
		{
			"id":    "mb_atk_finish",
			"name":  "フィニッシュ\n大幅強化",
			"desc":  func(_ctx): return "フィニッシュの攻撃力\n+150",
			"type":  "atk", "key": "finish",
			"value": func(_ctx): return 150,
			"icon":  ""
		},
		{
			"id":    "mb_hits_all",
			"name":  "全ランチャー増加",
			"desc":  func(_ctx): return "全QTEのランチャー\n+1",
			"type":  "hits_all", "key": "",
			"value": func(_ctx): return 1,
			"icon":  ""
		},
	]


# ----------------------------------------------------------
# 大ボス撃破プール
# ----------------------------------------------------------
static func boss_pool() -> Array:
	return [
		{
			"id":    "boss_atk_all_large",
			"name":  "全QTE\n攻撃力大幅アップ",
			"desc":  func(_ctx): return "全QTEの攻撃力\n+30",
			"type":  "atk_all", "key": "",
			"value": func(_ctx): return 30,
			"icon":  ""
		},
		{
			"id":    "boss_max_hp_large",
			"name":  "最大HP大幅増加",
			"desc":  func(_ctx): return "最大HPを600増加\nHPも600回復",
			"type":  "max_hp", "key": "hp",
			"value": func(_ctx): return 600,
			"icon":  ""
		},
		{
			"id":    "boss_full_heal",
			"name":  "HP完全回復",
			"desc":  func(_ctx): return "HPを最大まで完全回復する",
			"type":  "full_heal", "key": "hp",
			"value": func(_ctx): return 0,
			"icon":  ""
		},
		{
			"id":    "boss_atk_single_large",
			"name":  "通常QTE\n超強化",
			"desc":  func(_ctx): return "通常QTEの攻撃力\n+50",
			"type":  "atk", "key": "single",
			"value": func(_ctx): return 50,
			"icon":  ""
		},
		{
			"id":    "boss_hits_all_large",
			"name":  "全ランチャー大増加",
			"desc":  func(_ctx): return "全QTEのランチャー\n+2",
			"type":  "hits_all", "key": "",
			"value": func(_ctx): return 2,
			"icon":  ""
		},
	]


# ----------------------------------------------------------
# 敵タイプに応じたプールを返す
# ----------------------------------------------------------
static func get_pool(enemy_type: String) -> Array:
	match enemy_type:
		"miniboss": return miniboss_pool()
		"boss":     return boss_pool()
		_:          return mob_pool()
