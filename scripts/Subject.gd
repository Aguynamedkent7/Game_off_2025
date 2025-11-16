# Subject.gd
class_name Subject
extends Resource

@export var subject_name: String = "Subject"
@export var compliance: float = 100.0
@export var current_state: String = "normal"
@export var texture_normal: Texture2D
@export var texture_erratic: Texture2D
# etc.
