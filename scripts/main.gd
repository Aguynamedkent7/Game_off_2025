extends Node2D

# Node references
@onready var subject_sprite = $Sprite2D
@onready var behind_sprite = $BehindCameraSprite
@onready var compliance_bar = $TextureProgressBar
@onready var status_label = $CanvasLayer/Label
@onready var battery_bar = $CanvasLayer/BatteryBar
@onready var flash_button = $CanvasLayer/FlashButton
@onready var creature_warning = $CanvasLayer/CreatureWarning
@onready var pause_menu = $PauseMenu

# Game state
var current_camera = 0
var subjects = [
	{"compliance": 100.0, "state": "normal"},
	{"compliance": 100.0, "state": "normal"},
	{"compliance": 100.0, "state": "normal"},
	{"compliance": 100.0, "state": "normal"}
]
var behind_camera_active = false
var game_time = 0.0
var current_night = 1
var battery_charge = 100.0
var creature_progress = 0.0
var is_game_over = false
var night_completed = false
var creature_cooldown = 0.0
var flash_cooldown = 0.0
var is_paused = false
var pause_cooldown = 0.0  # Add cooldown to prevent rapid toggling

# Night difficulty settings
var night_settings = {
	1: {"anomaly_rate": 20.0, "compliance_drain": 0.2, "battery_drain": 0.5, "creature_speed": 0.1, "duration": 300.0},
	2: {"anomaly_rate": 15.0, "compliance_drain": 0.3, "battery_drain": 0.7, "creature_speed": 0.15, "duration": 300.0},
	3: {"anomaly_rate": 12.0, "compliance_drain": 0.4, "battery_drain": 1.0, "creature_speed": 0.2, "duration": 300.0},
	4: {"anomaly_rate": 10.0, "compliance_drain": 0.5, "battery_drain": 1.3, "creature_speed": 0.25, "duration": 300.0},
	5: {"anomaly_rate": 8.0, "compliance_drain": 0.6, "battery_drain": 1.6, "creature_speed": 0.3, "duration": 300.0}
}

# Texture cache
var subject_textures = []
var empty_office_texture
var creature_behind_texture
var creature_warning_texture

func _ready():
	load_textures()
	show_camera(0)
	start_night(current_night)
	update_creature_warning()

func load_textures():
	subject_textures = []
	
	for i in range(4):
		var texture_path = "res://subject%d.jpg" % (i + 1)
		var texture = load(texture_path)
		if texture:
			subject_textures.append(texture)
		else:
			var fallback_texture = create_colored_texture(i)
			subject_textures.append(fallback_texture)
	
	empty_office_texture = load("res://empty_office.jpg")
	if not empty_office_texture:
		empty_office_texture = create_colored_texture(4)
	
	creature_behind_texture = load("res://creature_behind.jpg")
	if not creature_behind_texture:
		creature_behind_texture = create_colored_texture(5)
	
	creature_warning_texture = load("res://creature_warning.jpg")
	if not creature_warning_texture:
		var image = Image.create(200, 100, false, Image.FORMAT_RGB8)
		image.fill(Color.RED)
		creature_warning_texture = ImageTexture.create_from_image(image)

func create_colored_texture(type: int) -> ImageTexture:
	var image = Image.create(400, 300, false, Image.FORMAT_RGB8)
	var colors = [
		Color.RED, Color.BLUE, Color.GREEN, Color.YELLOW,
		Color.DARK_GRAY, Color.PURPLE
	]
	image.fill(colors[type])
	return ImageTexture.create_from_image(image)

func update_creature_warning():
	if creature_warning:
		creature_warning.visible = behind_camera_active and creature_cooldown <= 0
		if creature_warning.visible and creature_warning_texture:
			creature_warning.texture = creature_warning_texture

func start_night(night_number):
	current_night = night_number
	status_label.text = "NIGHT %d - SHIFT START" % current_night
	battery_charge = 100.0
	creature_progress = 0.0
	is_game_over = false
	night_completed = false
	game_time = 0.0
	creature_cooldown = 0.0
	flash_cooldown = 0.0
	behind_camera_active = false
	is_paused = false
	pause_cooldown = 0.0
	
	for i in range(4):
		subjects[i]["compliance"] = 100.0
		subjects[i]["state"] = "normal"
	
	update_creature_warning()
	
	var night_timer = get_tree().create_timer(night_settings[night_number]["duration"])
	night_timer.timeout.connect(_on_night_completed)
	
	var timer = get_tree().create_timer(night_settings[night_number]["anomaly_rate"])
	timer.timeout.connect(_trigger_random_anomaly)

func _process(delta):
	# Update pause cooldown
	if pause_cooldown > 0:
		pause_cooldown = max(0.0, pause_cooldown - delta)
	
	if is_game_over or night_completed or is_paused:
		return
		
	game_time += delta
	
	if creature_cooldown > 0:
		creature_cooldown = max(0.0, creature_cooldown - delta)
		update_creature_warning()
	
	if flash_cooldown > 0:
		flash_cooldown = max(0.0, flash_cooldown - delta)
		update_flash_button()
	
	battery_charge = max(0.0, battery_charge - night_settings[current_night]["battery_drain"] * delta)
	if battery_bar:
		battery_bar.value = battery_charge
	
	if battery_charge <= 0:
		game_over("BATTERY DEPLETED")
		return
	
	for i in range(4):
		if i != current_camera:
			subjects[i]["compliance"] = max(0.0, subjects[i]["compliance"] - night_settings[current_night]["compliance_drain"] * delta)
	
	if behind_camera_active and creature_cooldown <= 0:
		var erratic_count = 0
		for subject in subjects:
			if subject["state"] == "erratic":
				erratic_count += 1
		
		var creature_speed_multiplier = 1.0 + (erratic_count * 0.5)
		creature_progress += night_settings[current_night]["creature_speed"] * creature_speed_multiplier * delta
		
		if creature_progress >= 100.0:
			game_over("CREATURE BREACHED CONTAINMENT")
			return
	
	var all_compliant = true
	for subject in subjects:
		if subject["compliance"] < 100.0 or subject["state"] == "erratic":
			all_compliant = false
			break
	
	if all_compliant and creature_progress > 0:
		creature_progress = max(0.0, creature_progress - delta * 10.0)
		if creature_progress <= 0:
			behind_camera_active = false
			update_creature_warning()
			if current_camera == 4:
				show_camera(4)
	
	update_display()

func update_flash_button():
	if flash_button:
		if flash_cooldown > 0:
			flash_button.text = "Flash(%.0f)" % flash_cooldown
			flash_button.disabled = true
		else:
			flash_button.text = "Flash"
			flash_button.disabled = false

func flash_creature():
	if behind_camera_active and flash_cooldown <= 0 and battery_charge >= 10:
		var total_compliance = 0.0
		for subject in subjects:
			total_compliance += subject["compliance"]
		var avg_compliance = total_compliance / 4.0
		
		behind_camera_active = false
		creature_progress = max(0.0, creature_progress - 10.0)
		
		var base_cooldown = 15.0
		var compliance_factor = avg_compliance / 100.0
		creature_cooldown = base_cooldown * compliance_factor
		
		flash_cooldown = 5.0
		battery_charge = max(0.0, battery_charge - 10.0)
		
		update_creature_warning()
		
		if current_camera == 4:
			show_camera(4)
		
		update_flash_button()

func _on_night_completed():
	if is_game_over or is_paused:
		return
		
	night_completed = true
	status_label.text = "NIGHT %d COMPLETED! Moving to next night..." % current_night
	
	var next_night_timer = get_tree().create_timer(3.0)
	next_night_timer.timeout.connect(advance_to_next_night)

func advance_to_next_night():
	if current_night < 5:
		current_night += 1
		start_night(current_night)
	else:
		status_label.text = "CONGRATULATIONS! ALL 5 NIGHTS COMPLETED!"
		is_game_over = true

func game_over(reason: String):
	is_game_over = true
	status_label.text = "NIGHT %d FAILED - %s" % [current_night, reason]
	
	var restart_timer = get_tree().create_timer(3.0)
	restart_timer.timeout.connect(restart_current_night)

func restart_current_night():
	start_night(current_night)

func show_camera(index):
	current_camera = index
	
	if index < 4:
		subject_sprite.visible = true
		behind_sprite.visible = false
		compliance_bar.visible = true
		
		if subject_textures.size() > index:
			subject_sprite.texture = subject_textures[index]
		
		compliance_bar.value = subjects[index]["compliance"]
		
	else:
		subject_sprite.visible = false
		compliance_bar.visible = false
		behind_sprite.visible = true
		
		if behind_camera_active and creature_cooldown <= 0:
			behind_sprite.texture = creature_behind_texture
		else:
			behind_sprite.texture = empty_office_texture
	
	update_display()

func update_display():
	if is_game_over:
		return
	if night_completed:
		return
	if is_paused:
		return
		
	var erratic_count = 0
	for subject in subjects:
		if subject["state"] == "erratic":
			erratic_count += 1
	
	var cooldown_info = ""
	if creature_cooldown > 0:
		cooldown_info = " - CREATURE CD: %.1fs" % creature_cooldown
	
	if current_camera < 4:
		var subject = subjects[current_camera]
		status_label.text = "NIGHT %d - SUBJECT %d: %d%% - ERRATIC: %d/4 - CREATURE: %d%% - BATTERY: %d%%%s" % [
			current_night, current_camera + 1, subject["compliance"], erratic_count, creature_progress, battery_charge, cooldown_info
		]
	else:
		status_label.text = "NIGHT %d - BEHIND CAMERA - ERRATIC: %d/4 - CREATURE: %d%% - BATTERY: %d%%%s" % [
			current_night, erratic_count, creature_progress, battery_charge, cooldown_info
		]

func _input(event):
	if is_game_over or night_completed:
		return
	
	# Add cooldown check for pause to prevent rapid toggling
	if event.is_action_pressed("ui_cancel") and pause_cooldown <= 0:
		toggle_pause()
		pause_cooldown = 0.3  # 300ms cooldown
		return  # Prevent other inputs when pausing
		
	if is_paused:
		return  # Don't process game inputs when paused
		
	if event.is_action_pressed("ui_left"):
		current_camera = wrapi(current_camera - 1, 0, 5)
		show_camera(current_camera)
	elif event.is_action_pressed("ui_right"):
		current_camera = wrapi(current_camera + 1, 0, 5)
		show_camera(current_camera)
	elif event.is_action_pressed("ui_accept"):
		acknowledge_current()
	elif event.is_action_pressed("flash"):
		flash_creature()

func toggle_pause():
	is_paused = !is_paused
	
	# REMOVED: get_tree().paused = is_paused - This was causing the input lag
	
	if is_paused:
		show_pause_menu()
	else:
		hide_pause_menu()

func show_pause_menu():
	if pause_menu:
		pause_menu.visible = true
		# Make sure pause menu can process input
		pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
		# Give focus to resume button for keyboard navigation
		if pause_menu.has_method("grab_focus"):
			pause_menu.grab_focus()
	else:
		status_label.text = "PAUSED - Press ESC to resume"

func hide_pause_menu():
	if pause_menu:
		pause_menu.visible = false
		pause_menu.process_mode = Node.PROCESS_MODE_INHERIT
	else:
		update_display()

func acknowledge_current():
	if current_camera < 4 and battery_charge > 0 and not is_paused:
		subjects[current_camera]["compliance"] = min(100.0, subjects[current_camera]["compliance"] + 15.0)
		subjects[current_camera]["state"] = "normal"
		battery_charge = max(0.0, battery_charge - 5.0)
		update_display()

func _trigger_random_anomaly():
	if is_game_over or night_completed or is_paused:
		return
		
	var target = randi() % 5
	if target < 4:
		subjects[target]["state"] = "erratic"
		subjects[target]["compliance"] = max(0.0, subjects[target]["compliance"] - 20.0)
	else:
		if creature_cooldown <= 0:
			behind_camera_active = true
			update_creature_warning()
	
	if current_camera == target:
		show_camera(current_camera)
	
	var next_timer = get_tree().create_timer(night_settings[current_night]["anomaly_rate"])
	next_timer.timeout.connect(_trigger_random_anomaly)

func _on_acknowledge_button_pressed():
	acknowledge_current()

func _on_log_button_pressed():
	print("EVENT LOGGED - Game Time: ", game_time)

func _on_flash_button_pressed():
	flash_creature()
