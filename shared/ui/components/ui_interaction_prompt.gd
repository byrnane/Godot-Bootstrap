@tool
extends PanelContainer;
class_name UiInteractionPrompt;

@export var key_text: String = "E":
	set(value):
		key_text = value;
		_refresh();
@export var text: String = "":
	set(value):
		text = value;
		_refresh();

## A negative value hides the meter for a press action.
@export var hold_progress: float = -1.0:
	set(value):
		hold_progress = value;
		if is_node_ready():
			_refresh_progress();


func _ready() -> void:
	_refresh();

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh();

func _refresh() -> void:
	if is_node_ready():
		%Key.text = key_text;
		%Text.text = tr(text);
		_refresh_progress();


func _refresh_progress() -> void:
	%HoldProgress.visible = hold_progress >= 0.0;
	%HoldProgress.value = clampf(hold_progress, 0.0, 1.0);
