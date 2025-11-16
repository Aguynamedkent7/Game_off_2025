extends CanvasLayer

@onready var resume_button = $MenuPanel/Buttons/ResumeButton
@onready var how_to_play_button = $MenuPanel/Buttons/HowToPlayButton
@onready var main_menu_button = $MenuPanel/Buttons/MainMenuButton
@onready var quit_button = $MenuPanel/Buttons/QuitButton

func _ready():
	# Connect button signals
	resume_button.connect("pressed", _on_resume_button_pressed)
	how_to_play_button.connect("pressed", _on_how_to_play_button_pressed)
	main_menu_button.connect("pressed", _on_main_menu_button_pressed)
	quit_button.connect("pressed", _on_quit_button_pressed)
	
	# Hide pause menu initially
	hide_pause_menu()
	# Make sure pause menu can always process input
	process_mode = Node.PROCESS_MODE_ALWAYS

func _input(event):
	if event.is_action_pressed("ui_cancel") and visible:  # Only handle ESC when visible
		# Let the main game handle the unpause
		_on_resume_button_pressed()

func show_pause_menu():
	visible = true
	# Give focus to resume button for keyboard navigation
	resume_button.grab_focus()

func hide_pause_menu():
	visible = false

func _on_resume_button_pressed():
	# Tell the main game to unpause
	var main = get_parent()
	if main and main.has_method("toggle_pause"):
		main.toggle_pause()
	else:
		# Fallback if main game reference is lost
		get_tree().paused = false
		hide_pause_menu()

func _on_how_to_play_button_pressed():
	show_how_to_play()

func _on_main_menu_button_pressed():
	# Unpause before changing scene
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _on_quit_button_pressed():
	get_tree().quit()

func show_how_to_play():
	var instructions = """
    === HOW TO PLAY ===
    
    CONTROLS:
    ← → Arrow Keys - Switch cameras (1-4 + behind)
    Space - Acknowledge subject (costs 5 battery)
    F - Flash creature (costs 10 battery)
    ESC - Pause menu
    
    OBJECTIVE:
    - Survive each night (5 minutes)
    - Keep all 4 subjects at 100% compliance
    - Watch behind camera for creature
    - Manage battery usage
    
    STRATEGY:
    - More erratic subjects = faster creature
    - Low compliance = shorter flash cooldown
    - All subjects at 100% = creature backs down
    
    Complete all 5 nights to win!
    """
	print(instructions)
