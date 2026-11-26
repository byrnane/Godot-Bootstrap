extends VBoxContainer;

const PROMPT = preload("res://shared/ui/components/ui_interaction_prompt.tscn");
const HOLD_SECONDS: float = 0.5;

var _prompt: UiInteractionPrompt;
var _button: Button;
var _hold: CheckBox;
var _scanlines: ColorRect;
var _status: Label;
var _seconds: float = 0.0;
var _active: bool = false;
var _completed: bool = false;


func _ready() -> void:
	var style := CheckBox.new();
	style.text = "UI_CATALOG_SIGNAL_STYLE";
	style.toggled.connect(_set_signal_style);
	add_child(style);
	_hold = CheckBox.new();
	_hold.text = "UI_CATALOG_HOLD";
	_hold.toggled.connect(func(_enabled: bool) -> void: _stop());
	add_child(_hold);
	var rebind := Button.new();
	rebind.text = "UI_CATALOG_REBIND";
	rebind.pressed.connect(func() -> void: InputManager.start_rebind(&"ui_accept"));
	add_child(rebind);
	_prompt = PROMPT.instantiate();
	_prompt.text = "UI_CATALOG_TRY_ACTION";
	add_child(_prompt);
	_button = Button.new();
	_button.text = "UI_CATALOG_TRY_ACTION";
	_button.theme_type_variation = &"UiButtonPrimary";
	_button.custom_minimum_size.y = 48.0;
	_button.button_down.connect(_start);
	_button.button_up.connect(_stop);
	add_child(_button);
	_scanlines = ColorRect.new();
	_scanlines.material = preload("res://shared/ui/catalog/action_signal_material.tres");
	_scanlines.mouse_filter = Control.MOUSE_FILTER_IGNORE;
	_button.add_child(_scanlines);
	_scanlines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);
	_scanlines.hide();
	_status = Label.new();
	add_child(_status);
	InputManager.device_changed.connect(_refresh_hint);
	InputManager.bindings_changed.connect(func(_action: StringName) -> void: _refresh_hint());
	_refresh_hint();


func focus_action() -> void:
	UiFocus.restore(_button);


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_hint();
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_stop();


func _process(delta: float) -> void:
	if _active and not _completed:
		_seconds += delta;
		if _seconds >= HOLD_SECONDS:
			_complete();
	_prompt.hold_progress = _seconds / HOLD_SECONDS if _hold.button_pressed else -1.0;


func _refresh_hint() -> void:
	_prompt.key_text = InputManager.get_action_hint(&"ui_accept");


func _start() -> void:
	if InputManager.is_rebinding():
		return;
	_seconds = 0.0;
	_active = _hold.button_pressed;
	_completed = false;
	_status.text = "";
	if not _active:
		_complete();


func _stop() -> void:
	_active = false;
	_seconds = 0.0;


func _complete() -> void:
	_completed = true;
	_status.text = "UI_CATALOG_ACTION_DONE";
	if _scanlines.visible:
		_button.self_modulate = Color(1.3, 1.1, 0.8);
		create_tween().tween_property(_button, "self_modulate", Color.WHITE, 0.18);


func _set_signal_style(enabled: bool) -> void:
	_scanlines.visible = enabled;
	for role: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		_button.remove_theme_color_override(role);
		if enabled:
			_button.add_theme_color_override(role, Color("#fff3dc"));
	for state: String in ["normal", "hover", "pressed", "focus"]:
		_button.remove_theme_stylebox_override(state);
		if not enabled:
			continue;
		var box := StyleBoxFlat.new();
		box.bg_color = Color("#241c17") if state == "normal" else Color("#975b22");
		box.border_color = Color("#f2ae4b");
		box.set_border_width_all(1);
		if state == "focus":
			box.draw_center = false;
			box.set_border_width_all(2);
		_button.add_theme_stylebox_override(state, box);
