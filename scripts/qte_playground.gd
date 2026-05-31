extends Control

# Groups for QTE button selection
const GROUP_ABXY = ["qte_a", "qte_b", "qte_x", "qte_y"]
const GROUP_DIR = ["qte_up", "qte_down", "qte_left", "qte_right"]
const GROUP_L_SHOULDER = ["qte_l1", "qte_l2"]
const GROUP_R_SHOULDER = ["qte_r1", "qte_r2"]
const ALL_BUTTONS = GROUP_ABXY + GROUP_DIR + GROUP_L_SHOULDER + GROUP_R_SHOULDER

# Gameplay tracking variables
var active_qte_queue: Array = []
var active_qte_index: int = -1
var is_active: bool = false
var sequence_duration: float = 6.0
var time_left: float = 6.0

# Node references
@onready var qte_display: QTEDisplay = $MarginContainer/VBoxContainer/QTEDisplay
@onready var status_label: Label = $MarginContainer/VBoxContainer/StatusLabel
@onready var generate_button: Button = $MarginContainer/VBoxContainer/HBoxContainer/GenerateButton
@onready var difficulty_label: Label = $MarginContainer/VBoxContainer/HBoxContainer/DifficultyLabel

func _ready() -> void:
	_init_inputs()
	
	# Initial clean state
	status_label.text = "QTEデバッグプレイグラウンド\n下のボタンを押してQTEを生成してください"
	status_label.add_theme_color_override("font_color", Color(0.29, 0.208, 0.145, 1.0)) # Espresso Brown
	
	# Connect button signal
	generate_button.pressed.connect(_on_generate_button_pressed)
	
	# 1. Style playground background
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.96, 0.949, 0.922, 1.0) # Warm cream background
	add_theme_stylebox_override("panel", bg)
	
	# 2. Style GenerateButton
	var btn_normal = StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.937, 0.918, 0.847, 1.0) # Light cream
	btn_normal.border_color = Color(0.29, 0.208, 0.145, 1.0) # Espresso Brown outline
	btn_normal.set_border_width_all(2)
	btn_normal.set_corner_radius_all(8)
	
	var btn_hover = StyleBoxFlat.new()
	btn_hover.bg_color = Color(1.0, 0.992, 0.969, 1.0) # Bright warm cream
	btn_hover.border_color = Color(0.835, 0.545, 0.263, 1.0) # Caramel focus border
	btn_hover.set_border_width_all(2)
	btn_hover.set_corner_radius_all(8)
	btn_hover.shadow_color = Color(0.835, 0.545, 0.263, 0.1)
	btn_hover.shadow_size = 4
	
	var btn_pressed = StyleBoxFlat.new()
	btn_pressed.bg_color = Color(0.89, 0.855, 0.788, 1.0) # Darker pressed cream
	btn_pressed.border_color = Color(0.29, 0.208, 0.145, 1.0)
	btn_pressed.set_border_width_all(2)
	btn_pressed.set_corner_radius_all(8)
	
	generate_button.add_theme_stylebox_override("normal", btn_normal)
	generate_button.add_theme_stylebox_override("hover", btn_hover)
	generate_button.add_theme_stylebox_override("pressed", btn_pressed)
	generate_button.add_theme_stylebox_override("focus", btn_hover)
	
	generate_button.add_theme_color_override("font_color", Color(0.29, 0.208, 0.145, 1.0))
	generate_button.add_theme_color_override("font_hover_color", Color(0.835, 0.545, 0.263, 1.0))
	generate_button.add_theme_color_override("font_pressed_color", Color(0.29, 0.208, 0.145, 1.0))
	generate_button.add_theme_color_override("font_focus_color", Color(0.835, 0.545, 0.263, 1.0))

func _init_inputs() -> void:
	var input_mappings = {
		"qte_up": [
			{"type": "key", "code": KEY_UP},
			{"type": "key", "code": KEY_W},
			{"type": "joy", "button": JOY_BUTTON_DPAD_UP}
		],
		"qte_down": [
			{"type": "key", "code": KEY_DOWN},
			{"type": "key", "code": KEY_S},
			{"type": "joy", "button": JOY_BUTTON_DPAD_DOWN}
		],
		"qte_left": [
			{"type": "key", "code": KEY_LEFT},
			{"type": "key", "code": KEY_A},
			{"type": "joy", "button": JOY_BUTTON_DPAD_LEFT}
		],
		"qte_right": [
			{"type": "key", "code": KEY_RIGHT},
			{"type": "key", "code": KEY_D},
			{"type": "joy", "button": JOY_BUTTON_DPAD_RIGHT}
		],
		"qte_a": [
			{"type": "key", "code": KEY_K},
			{"type": "key", "code": KEY_Z},
			{"type": "key", "code": KEY_SPACE},
			{"type": "joy", "button": JOY_BUTTON_A}
		],
		"qte_b": [
			{"type": "key", "code": KEY_L},
			{"type": "key", "code": KEY_X},
			{"type": "joy", "button": JOY_BUTTON_B}
		],
		"qte_x": [
			{"type": "key", "code": KEY_J},
			{"type": "key", "code": KEY_C},
			{"type": "joy", "button": JOY_BUTTON_X}
		],
		"qte_y": [
			{"type": "key", "code": KEY_I},
			{"type": "key", "code": KEY_V},
			{"type": "joy", "button": JOY_BUTTON_Y}
		],
		"qte_l1": [
			{"type": "key", "code": KEY_Q},
			{"type": "joy", "button": JOY_BUTTON_LEFT_SHOULDER}
		],
		"qte_l2": [
			{"type": "key", "code": KEY_1},
			{"type": "joy_axis", "axis": JOY_AXIS_TRIGGER_LEFT}
		],
		"qte_r1": [
			{"type": "key", "code": KEY_E},
			{"type": "joy", "button": JOY_BUTTON_RIGHT_SHOULDER}
		],
		"qte_r2": [
			{"type": "key", "code": KEY_3},
			{"type": "joy_axis", "axis": JOY_AXIS_TRIGGER_RIGHT}
		]
	}

	for action in input_mappings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		else:
			InputMap.action_erase_events(action)
			
		for mapping in input_mappings[action]:
			if mapping["type"] == "key":
				var ev = InputEventKey.new()
				ev.keycode = mapping["code"]
				InputMap.action_add_event(action, ev)
			elif mapping["type"] == "joy":
				var ev = InputEventJoypadButton.new()
				ev.button_index = mapping["button"]
				InputMap.action_add_event(action, ev)
			elif mapping["type"] == "joy_axis":
				var ev = InputEventJoypadMotion.new()
				ev.axis = mapping["axis"]
				ev.axis_value = 1.0
				InputMap.action_add_event(action, ev)

func _process(delta: float) -> void:
	if not is_active:
		return
		
	time_left -= delta
	qte_display.update_timer(time_left)
	
	if time_left <= 0.0:
		fail_sequence("タイムアップ！")

func generate_qte_sequence(length: int = 4) -> void:
	active_qte_queue.clear()
	
	# Calculate sequence time based on length and difficulty rules
	sequence_duration = length * 1.5
	time_left = sequence_duration
	
	# Generate individual QTE data dicts
	for i in range(length):
		var qte_data = {}
		
		# Decide type:
		# For debugging, the last element MUST always be MASH to test stacked button peel-off.
		# Other elements are weighted: SINGLE 60%, SIMULTANEOUS 20%, TIMING 20%
		var chosen_type
		if i == length - 1:
			# 最後のスロット: SINGLE30% / SIMULTANEOUS10% / TIMING10% / MASH50%
			var last_allowed = [
				QTEUnit.QTEType.SINGLE,
				QTEUnit.QTEType.SINGLE,
				QTEUnit.QTEType.SINGLE,
				QTEUnit.QTEType.SIMULTANEOUS,
				QTEUnit.QTEType.TIMING,
				QTEUnit.QTEType.MASH,
				QTEUnit.QTEType.MASH,
				QTEUnit.QTEType.MASH,
				QTEUnit.QTEType.MASH,
				QTEUnit.QTEType.MASH,
			]
			chosen_type = last_allowed[randi() % last_allowed.size()]
		else:
			var allowed_types: Array
			if i == 0:
				# タイミングQTEは最初には出ない
				allowed_types = [
					QTEUnit.QTEType.SINGLE,
					QTEUnit.QTEType.SINGLE,
					QTEUnit.QTEType.SINGLE,
					QTEUnit.QTEType.SIMULTANEOUS,
				]
			else:
				allowed_types = [
					QTEUnit.QTEType.SINGLE,
					QTEUnit.QTEType.SINGLE,
					QTEUnit.QTEType.SINGLE,
					QTEUnit.QTEType.SIMULTANEOUS,
					QTEUnit.QTEType.TIMING
				]
			chosen_type = allowed_types[randi() % allowed_types.size()]
			
		qte_data["type"] = chosen_type
		
		# Configure buttons based on chosen type rules
		match chosen_type:
			QTEUnit.QTEType.SINGLE:
				var btn = ALL_BUTTONS[randi() % ALL_BUTTONS.size()]
				qte_data["buttons"] = [btn]
				
			QTEUnit.QTEType.SIMULTANEOUS:
				var groups = [GROUP_ABXY, GROUP_DIR, GROUP_L_SHOULDER, GROUP_R_SHOULDER]
				groups.shuffle()
				var btn1 = groups[0][randi() % groups[0].size()]
				var btn2 = groups[1][randi() % groups[1].size()]
				qte_data["buttons"] = [btn1, btn2]
				
			QTEUnit.QTEType.TIMING:
				var btn = GROUP_ABXY[randi() % GROUP_ABXY.size()]
				qte_data["buttons"] = [btn]
				qte_data["timing_duration"] = 1.4
				
			QTEUnit.QTEType.MASH:
				var allowed_mash = GROUP_ABXY + ["qte_l1", "qte_r1"] # 6ボタン (方向キー・L2/R2除外)
				var btn = allowed_mash[randi() % allowed_mash.size()]
				qte_data["buttons"] = [btn]
				qte_data["mash_count"] = randi_range(4, 7)
				
		active_qte_queue.append(qte_data)
		
	# Populate QTEDisplay UI with sequence data
	qte_display.setup_sequence(active_qte_queue, sequence_duration)
	
	# Connect resolution signals from the newly generated nodes inside QTE display
	for k in range(qte_display.qte_units.size()):
		var unit = qte_display.qte_units[k]
		# Disconnect any old connections first (precautionary)
		if unit.qte_resolved.is_connected(_on_unit_resolved):
			unit.qte_resolved.disconnect(_on_unit_resolved)
		unit.qte_resolved.connect(_on_unit_resolved.bind(k))
		
	# Start sequence
	is_active = true
	active_qte_index = 0
	status_label.text = "QTE入力中... 最初のをクリアしてください！"
	status_label.add_theme_color_override("font_color", Color(0.29, 0.208, 0.145, 1.0)) # Espresso Brown
	
	# Activate the first node inside display
	qte_display.qte_units[0].activate()

func _on_unit_resolved(success: bool, index: int) -> void:
	if not is_active or index != active_qte_index:
		return
		
	if not success:
		fail_sequence("QTE押しミス！")
		return
		
	# Proceed to next QTE
	active_qte_index += 1
	if active_qte_index >= qte_display.qte_units.size():
		success_sequence()
	else:
		status_label.text = "成功！ 次の入力をどうぞ（%d/%d）" % [active_qte_index + 1, qte_display.qte_units.size()]
		status_label.add_theme_color_override("font_color", Color(0.29, 0.208, 0.145, 1.0)) # Espresso Brown
		
		# Update active index in visual UI
		qte_display.update_active_index(active_qte_index)

func success_sequence() -> void:
	is_active = false
	status_label.text = "★ QTE成功！ 敵に大ダメージ！ ★"
	status_label.add_theme_color_override("font_color", Color(0.32, 0.494, 0.365, 1.0)) # Sage Green
	
	# Trigger visual success FX on display (box flash & scale bounce)
	qte_display.play_success_fx()
	
	# Scale punch-up text effect
	var tween = create_tween()
	tween.tween_property(status_label, "scale", Vector2(1.2, 1.2), 0.1)
	tween.tween_property(status_label, "scale", Vector2(1.0, 1.0), 0.1)

func fail_sequence(reason: String) -> void:
	is_active = false
	status_label.text = "★ QTE失敗 (%s) プレイヤー被弾！ ★" % reason
	status_label.add_theme_color_override("font_color", Color(0.72, 0.333, 0.278, 1.0)) # Terracotta Red
	
	# Set currently active to failed if it hasn't resolved
	if active_qte_index >= 0 and active_qte_index < qte_display.qte_units.size():
		var active_unit = qte_display.qte_units[active_qte_index]
		if active_unit.status == QTEUnit.Status.ACTIVE:
			active_unit.resolve(false)
			
	# Trigger visual failed FX on display (red box flash & box shake)
	qte_display.play_failed_fx()

func _on_generate_button_pressed() -> void:
	generate_button.release_focus()
	var length = randi_range(3, 5)
	difficulty_label.text = "難易度: %d連打" % length
	generate_qte_sequence(length)
