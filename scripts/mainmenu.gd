extends Control

@onready var start_button = $Buttons/StartButton
@onready var how_to_play_button = $Buttons/HowToPlayButton
@onready var quit_button = $Buttons/QuitButton
@onready var animation_player = $AnimationPlayer  # Remove this line if no AnimationPlayer

func _ready():
	# Connect button signals
	start_button.connect("pressed", _on_start_button_pressed)
	how_to_play_button.connect("pressed", _on_how_to_play_button_pressed)
	quit_button.connect("pressed", _on_quit_button_pressed)
	
	# Remove animation call if no AnimationPlayer exists
	# animation_player.play("menu_enter")

func _on_start_button_pressed():
	# Remove animation calls if no AnimationPlayer
	# animation_player.play("menu_exit")
	# await animation_player.animation_finished
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_how_to_play_button_pressed():
	# Simple how-to-play popup instead of separate scene
	show_how_to_play()

func _on_quit_button_pressed():
	get_tree().quit()

func show_how_to_play():
	# Create a simple popup or just print instructions
	var instructions = """
	=== HOW TO PLAY ===
	
	CONTROLS:
	← → Arrow Keys - Switch cameras
	Space - Acknowledge subject (costs battery)
	F - Flash creature (when behind camera active)
	
	OBJECTIVE:
	- Survive each night (5 minutes)
	- Keep subjects compliant (100%)
	- Watch behind camera for creature
	- Manage battery carefully
	
	WIN: Complete all 5 nights
	LOSE: Creature attacks or battery dies
	"""
	print(instructions)

# Optional: Keyboard navigation
func _input(event):
	if event.is_action_pressed("ui_accept"):
		_on_start_button_pressed()
	elif event.is_action_pressed("ui_cancel"):
		_on_quit_button_pressed()
