extends BaseModal;
class_name SettingsModal;


const UI_CARD_SCENE: PackedScene = preload("res://shared/ui/components/ui_card.tscn");
const UI_SECTION_HEADER_SCENE: PackedScene = preload("res://shared/ui/components/ui_section_header.tscn");
const UI_BINDING_ROW_SCENE: PackedScene = preload("res://shared/ui/components/ui_binding_row.tscn");


var _is_syncing_controls: bool = false;
var _is_dirty: bool = false;
var _is_close_confirmation_pending: bool = false;
var _is_reset_bindings_confirmation_pending: bool = false;
var _pending_conflict_status_text: String = "";
var _binding_buttons: Dictionary = {};
var _monitor: OptionButton;
var _resolution: OptionButton;
var _subtitle_preview: UiSubtitle;
var _subtitles_enabled: CheckBox;
var _subtitle_size: HSlider;
var _subtitle_bold: CheckBox;
var _subtitle_background: HSlider;
var _mouse_sensitivity: HSlider;
var _gamepad_sensitivity: HSlider;
var _display_pending: bool = false;


@onready var settings_tabs = %SettingsTabs;
@onready var language_option_button: OptionButton = %LanguageOptionButton;
@onready var master_volume_slider: HSlider = %MasterVolumeRow.get_node("%Slider");
@onready var music_volume_slider: HSlider = %MusicVolumeRow.get_node("%Slider");
@onready var ui_volume_slider: HSlider = %UiVolumeRow.get_node("%Slider");
@onready var sfx_volume_slider: HSlider = %SfxVolumeRow.get_node("%Slider");
@onready var fullscreen_check_box: CheckBox = %FullscreenCheckBox;
@onready var vsync_check_box: CheckBox = %VSyncCheckBox;
@onready var autosave_enabled_check_box: CheckBox = %AutosaveEnabledCheckBox;
@onready var autosave_interval_spin_box: SpinBox = %AutosaveIntervalSpinBox;
@onready var autosave_on_exit_check_box: CheckBox = %AutosaveOnExitCheckBox;
@onready var autosave_on_checkpoint_check_box: CheckBox = %AutosaveOnCheckpointCheckBox;
@onready var autosave_score_step_spin_box: SpinBox = %AutosaveScoreStepSpinBox;
@onready var autosave_capture_thumbnail_check_box: CheckBox = %AutosaveCaptureThumbnailCheckBox;
@onready var bindings_container: VBoxContainer = %BindingsContainer;
@onready var bindings_status_label: Label = %BindingsStatusLabel;
@onready var reset_bindings_button: Button = %ResetBindingsButton;
@onready var apply_button: Button = %ApplyButton;
@onready var reset_button: Button = %ResetButton;


func _ready() -> void:
	super._ready();
	settings_tabs.tab_changed.connect(_on_settings_tab_changed);
	_on_settings_tab_changed(&"", settings_tabs.current_tab);
	if OS.has_feature("web"):
		vsync_check_box.get_parent().get_parent().hide();
		autosave_on_exit_check_box.get_parent().get_parent().hide();
	if not LocalizationManager.locale_changed.is_connected(_on_locale_changed):
		LocalizationManager.locale_changed.connect(_on_locale_changed);
	language_option_button.item_selected.connect(_on_controls_changed);
	master_volume_slider.value_changed.connect(_on_controls_changed);
	music_volume_slider.value_changed.connect(_on_controls_changed);
	ui_volume_slider.value_changed.connect(_on_controls_changed);
	sfx_volume_slider.value_changed.connect(_on_controls_changed);
	fullscreen_check_box.toggled.connect(_on_fullscreen_toggled);
	fullscreen_check_box.disabled = OS.has_feature("windows") and Engine.is_embedded_in_editor();
	vsync_check_box.toggled.connect(_on_controls_changed);
	autosave_enabled_check_box.toggled.connect(_on_controls_changed);
	autosave_interval_spin_box.value_changed.connect(_on_controls_changed);
	autosave_on_exit_check_box.toggled.connect(_on_controls_changed);
	autosave_on_checkpoint_check_box.toggled.connect(_on_controls_changed);
	autosave_score_step_spin_box.value_changed.connect(_on_controls_changed);
	autosave_capture_thumbnail_check_box.toggled.connect(_on_controls_changed);
	reset_bindings_button.pressed.connect(_on_reset_bindings_button_pressed);
	if not InputManager.bindings_changed.is_connected(_on_bindings_changed):
		InputManager.bindings_changed.connect(_on_bindings_changed);
	if not InputManager.rebind_started.is_connected(_on_rebind_started):
		InputManager.rebind_started.connect(_on_rebind_started);
	if not InputManager.rebind_completed.is_connected(_on_rebind_finished):
		InputManager.rebind_completed.connect(_on_rebind_finished);
	if not InputManager.rebind_canceled.is_connected(_on_rebind_finished):
		InputManager.rebind_canceled.connect(_on_rebind_finished);
	if not InputManager.rebind_conflicts_resolved.is_connected(_on_rebind_conflicts_resolved):
		InputManager.rebind_conflicts_resolved.connect(_on_rebind_conflicts_resolved);
	_build_bindings_ui();
	_build_extra_settings();
	_populate_locales();
	_refresh_tab_titles();
	_sync_from_settings();
	if preload("res://shared/ui/theme/ui_density.gd").is_compact(self):
		settings_tabs.set_sidebar(false);
		var general: Node = settings_tabs.pages_container.get_node("GeneralPage");
		general.get_node("Columns").vertical = true;
		general.get_node("LanguageTopSpace").custom_minimum_size.y = 0;
		general.get_node("LanguageBottomSpace").custom_minimum_size.y = 8;
		bindings_container.get_parent().custom_minimum_size.y = 112;
		get_node("%ResetButton").custom_minimum_size.x = 0;
		get_node("%ApplyButton").custom_minimum_size.x = 0;


func _exit_tree() -> void:
	if LocalizationManager.locale_changed.is_connected(_on_locale_changed):
		LocalizationManager.locale_changed.disconnect(_on_locale_changed);
	if InputManager.bindings_changed.is_connected(_on_bindings_changed):
		InputManager.bindings_changed.disconnect(_on_bindings_changed);
	if InputManager.rebind_started.is_connected(_on_rebind_started):
		InputManager.rebind_started.disconnect(_on_rebind_started);
	if InputManager.rebind_completed.is_connected(_on_rebind_finished):
		InputManager.rebind_completed.disconnect(_on_rebind_finished);
	if InputManager.rebind_canceled.is_connected(_on_rebind_finished):
		InputManager.rebind_canceled.disconnect(_on_rebind_finished);
	if InputManager.rebind_conflicts_resolved.is_connected(_on_rebind_conflicts_resolved):
		InputManager.rebind_conflicts_resolved.disconnect(_on_rebind_conflicts_resolved);


func open_modal() -> void:
	_is_close_confirmation_pending = false;
	_populate_locales();
	_sync_from_settings();
	super.open_modal();


func request_close() -> void:
	if _display_pending:
		return;
	InputManager.cancel_rebind();
	if not _is_dirty:
		close_requested.emit();
		return;
	if _is_close_confirmation_pending:
		return;

	_is_close_confirmation_pending = true;
	UiFeedback.confirm(
		tr("UI_SETTINGS_DISCARD_MESSAGE"),
		_on_confirm_close_with_unsaved_changes,
		_on_cancel_close_with_unsaved_changes,
		{
			"title": tr("UI_SETTINGS_DISCARD_TITLE"),
			"confirm_text": tr("UI_SETTINGS_DISCARD_CONFIRM"),
			"cancel_text": tr("UI_SETTINGS_DISCARD_CANCEL"),
			"close_on_backdrop": true,
			"close_on_cancel": true,
		}
	);


func _sync_ui_state() -> void:
	_refresh_action_state();
	_refresh_autosave_controls_state();
	_refresh_tab_titles();
	_refresh_bindings_ui();


func _populate_locales() -> void:
	var selected_locale: String = LocalizationManager.normalize_locale(_get_selected_locale_value());
	if selected_locale.is_empty():
		selected_locale = LocalizationManager.normalize_locale(AppContext.settings.language);
	_is_syncing_controls = true;
	language_option_button.clear();
	for locale: String in LocalizationManager.get_supported_locales():
		language_option_button.add_item(LocalizationManager.get_display_name(locale));
		var item_index: int = language_option_button.item_count - 1;
		language_option_button.set_item_metadata(item_index, locale);
		if locale == selected_locale:
			language_option_button.select(item_index);
	_is_syncing_controls = false;


func _sync_from_settings() -> void:
	_is_syncing_controls = true;
	var selected_locale: String = LocalizationManager.normalize_locale(AppContext.settings.language);
	for item_index: int in range(language_option_button.item_count):
		if String(language_option_button.get_item_metadata(item_index)) == selected_locale:
			language_option_button.select(item_index);
			break;
	master_volume_slider.value = AppContext.settings.master_volume;
	music_volume_slider.value = AppContext.settings.music_volume;
	ui_volume_slider.value = AppContext.settings.ui_volume;
	sfx_volume_slider.value = AppContext.settings.sfx_volume;
	fullscreen_check_box.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN if OS.has_feature("web") else AppContext.settings.fullscreen;
	vsync_check_box.button_pressed = AppContext.settings.vsync_enabled;
	_sync_display_choices();
	_subtitles_enabled.button_pressed = AppContext.settings.subtitles_enabled;
	_subtitle_size.value = AppContext.settings.subtitle_size;
	_subtitle_bold.button_pressed = AppContext.settings.subtitle_bold;
	_subtitle_background.value = AppContext.settings.subtitle_background;
	_refresh_subtitle_preview();
	if _mouse_sensitivity != null:
		_mouse_sensitivity.value = AppContext.settings.mouse_sensitivity;
		_gamepad_sensitivity.value = AppContext.settings.gamepad_sensitivity;
	autosave_enabled_check_box.button_pressed = AppContext.settings.autosave_enabled;
	autosave_interval_spin_box.value = AppContext.settings.autosave_interval_seconds;
	autosave_on_exit_check_box.button_pressed = AppContext.settings.autosave_on_exit;
	autosave_on_checkpoint_check_box.button_pressed = AppContext.settings.autosave_on_checkpoint;
	autosave_score_step_spin_box.value = AppContext.settings.autosave_score_step;
	autosave_capture_thumbnail_check_box.button_pressed = AppContext.settings.autosave_capture_thumbnail;
	_is_syncing_controls = false;
	_is_dirty = false;
	_refresh_action_state();
	_refresh_autosave_controls_state();


func _apply_values() -> bool:
	AppContext.settings.language = _get_selected_locale_value();
	AppContext.settings.master_volume = float(master_volume_slider.value);
	AppContext.settings.music_volume = float(music_volume_slider.value);
	AppContext.settings.ui_volume = float(ui_volume_slider.value);
	AppContext.settings.sfx_volume = float(sfx_volume_slider.value);
	var display: UserSettings = AppContext.settings.duplicate();
	display.fullscreen = AppContext.settings.fullscreen if fullscreen_check_box.disabled else fullscreen_check_box.button_pressed;
	if _monitor != null:
		display.display_monitor = _monitor.get_selected_metadata();
		display.window_resolution = _resolution.get_selected_metadata();
	AppContext.settings.subtitles_enabled = _subtitles_enabled.button_pressed;
	AppContext.settings.subtitle_size = int(_subtitle_size.value);
	AppContext.settings.subtitle_bold = _subtitle_bold.button_pressed;
	AppContext.settings.subtitle_background = _subtitle_background.value;
	if _mouse_sensitivity != null:
		AppContext.settings.mouse_sensitivity = _mouse_sensitivity.value;
		AppContext.settings.gamepad_sensitivity = _gamepad_sensitivity.value;
	AppContext.settings.vsync_enabled = vsync_check_box.button_pressed;
	AppContext.settings.autosave_enabled = autosave_enabled_check_box.button_pressed;
	AppContext.settings.autosave_interval_seconds = int(autosave_interval_spin_box.value);
	AppContext.settings.autosave_on_exit = autosave_on_exit_check_box.button_pressed;
	AppContext.settings.autosave_on_checkpoint = autosave_on_checkpoint_check_box.button_pressed;
	AppContext.settings.autosave_score_step = int(autosave_score_step_spin_box.value);
	AppContext.settings.autosave_capture_thumbnail = autosave_capture_thumbnail_check_box.button_pressed;
	return _apply_with_display(display, true);


func _apply_with_display(display: UserSettings, close_after: bool) -> bool:
	var settings: UserSettings = AppContext.settings;
	var changed: bool = settings.fullscreen != display.fullscreen or settings.display_monitor != display.display_monitor or settings.window_resolution != display.window_resolution;
	var can_preview: bool = SettingsManager.can_preview_display();
	var preview: bool = changed and can_preview;
	if not preview:
		SettingsManager.copy_display(display, settings);
	# The Windows preview owns changes to the window. Preserve the actual state for its rollback.
	SettingsManager.apply_settings(can_preview);
	if not SettingsManager.save_settings():
		return false;
	_is_dirty = false;
	_refresh_action_state();
	if not preview:
		return true;
	if not SettingsManager.preview_display(display):
		UiFeedback.toast(tr("UI_DISPLAY_PREVIEW_FAILED"), {"variant": "error"});
		_sync_from_settings();
		return false;
	_display_pending = true;
	UiFeedback.confirm(
		tr("UI_DISPLAY_CONFIRM_BODY"),
		_finish_display.bind(true, close_after),
		_finish_display.bind(false, false),
		{
			"title": tr("UI_DISPLAY_CONFIRM_TITLE"),
			"confirm_text": tr("UI_DISPLAY_KEEP"),
			"cancel_text": tr("UI_DISPLAY_REVERT"),
			"deadline_ms": Time.get_ticks_msec() + 15000,
		}
	);
	return false;


func _finish_display(accepted: bool, close_after: bool) -> void:
	_display_pending = false;
	var kept: bool = SettingsManager.finish_display_preview(accepted);
	_sync_from_settings();
	if kept and close_after:
		close_requested.emit();


func _get_selected_locale_value() -> String:
	var selected_index: int = language_option_button.selected;
	if selected_index < 0:
		return LocalizationManager.normalize_locale(AppContext.settings.language);
	return LocalizationManager.normalize_locale(String(language_option_button.get_item_metadata(selected_index)));


func _refresh_action_state() -> void:
	apply_button.disabled = not _is_dirty;
	reset_button.disabled = _is_syncing_controls;
	%DirtyLabel.visible = _is_dirty;


func _on_settings_tab_changed(_tab_id: StringName, index: int) -> void:
	reset_bindings_button.visible = index == 2;


func _refresh_autosave_controls_state() -> void:
	var autosave_enabled: bool = autosave_enabled_check_box.button_pressed;
	autosave_interval_spin_box.editable = autosave_enabled;
	autosave_on_exit_check_box.disabled = not autosave_enabled;
	autosave_on_checkpoint_check_box.disabled = not autosave_enabled;
	autosave_score_step_spin_box.editable = autosave_enabled and autosave_on_checkpoint_check_box.button_pressed;
	autosave_capture_thumbnail_check_box.disabled = not autosave_enabled;


func _refresh_tab_titles() -> void:
	if settings_tabs == null:
		return;
	settings_tabs.refresh_titles();


func _build_bindings_ui() -> void:
	for child: Node in bindings_container.get_children():
		bindings_container.remove_child(child);
		child.queue_free();

	_binding_buttons.clear();
	for group_key: StringName in InputManager.get_action_groups():
		var group_actions: Array[StringName] = InputManager.get_actions_for_group(group_key);
		if group_actions.is_empty():
			continue;

		var group_card = UI_CARD_SCENE.instantiate();
		if group_card == null:
			continue;

		group_card.elevated = false;
		group_card.inner_padding = 0;
		group_card.theme_type_variation = &"UiTransparent";
		bindings_container.add_child(group_card);
		var group_content: VBoxContainer = group_card.get_node("%Content") as VBoxContainer;
		var group_header = UI_SECTION_HEADER_SCENE.instantiate();
		group_header.title_key = String(group_key);
		group_content.add_child(group_header);

		for action_name: StringName in group_actions:
			var row: UiBindingRow = UI_BINDING_ROW_SCENE.instantiate() as UiBindingRow;
			row.title_key = InputManager.get_action_label_key(action_name);
			row.binding_requested.connect(func(slot: int) -> void: _on_binding_button_pressed(action_name, slot));
			group_content.add_child(row);
			_binding_buttons[action_name] = row.get_binding_buttons();

	_refresh_bindings_ui();


func _refresh_bindings_ui() -> void:
	for action_name_variant: Variant in _binding_buttons.keys():
		var action_name: StringName = StringName(action_name_variant);
		var buttons: Variant = _binding_buttons.get(action_name, []);
		if not (buttons is Array):
			continue;
		for binding_slot: int in range((buttons as Array).size()):
			var button: Button = buttons[binding_slot] as Button;
			if button == null:
				continue;
			if InputManager.is_rebinding_slot(action_name, binding_slot):
				button.text = tr("UI_INPUT_WAITING");
			else:
				button.text = InputManager.get_action_binding_text(action_name, binding_slot);
			button.disabled = InputManager.is_rebinding() and not InputManager.is_rebinding_slot(action_name, binding_slot);
	_align_binding_columns();

	if InputManager.is_rebinding():
		var pending_action: StringName = InputManager.get_pending_rebind_action();
		var action_label: String = tr(InputManager.get_action_label_key(pending_action));
		bindings_status_label.text = tr("UI_INPUT_REBIND_HINT_ACTION").format({
			"action": action_label,
		});
	else:
		bindings_status_label.text = tr("UI_INPUT_BINDINGS_HINT");
	reset_bindings_button.disabled = InputManager.is_rebinding();


func _align_binding_columns() -> void:
	var width: float = 100.0 if preload("res://shared/ui/theme/ui_density.gd").is_compact(self) else 144.0;
	for buttons: Array in _binding_buttons.values():
		for button: Button in buttons:
			width = maxf(width, button.get_minimum_size().x);
	for buttons: Array in _binding_buttons.values():
		for button: Button in buttons:
			button.custom_minimum_size.x = width;


func _on_apply_button_pressed() -> void:
	InputManager.cancel_rebind();
	if _apply_values():
		close_requested.emit();


func _on_reset_button_pressed() -> void:
	var previous: UserSettings = AppContext.settings.duplicate();
	AppContext.settings.reset_to_defaults();
	var display: UserSettings = AppContext.settings.duplicate();
	SettingsManager.copy_display(previous, AppContext.settings);
	if fullscreen_check_box.disabled:
		SettingsManager.copy_display(previous, display);
	if OS.has_feature("web"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED);
	var saved: bool = _apply_with_display(display, false);
	_populate_locales();
	_sync_from_settings();
	if not saved and not _display_pending:
		_is_dirty = true;
		_refresh_action_state();


func _on_close_button_pressed() -> void:
	request_close();


func _on_fullscreen_toggled(enabled: bool) -> void:
	if OS.has_feature("web") and not _is_syncing_controls:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED);
	if _resolution != null:
		_resolution.disabled = enabled;
	_on_controls_changed(enabled);


func _on_controls_changed(_value: Variant = null) -> void:
	if _is_syncing_controls:
		return;
	_is_dirty = true;
	_refresh_action_state();
	_refresh_autosave_controls_state();
	_refresh_subtitle_preview();


func _on_locale_changed(_locale: String) -> void:
	_populate_locales();
	_refresh_tab_titles();
	_build_bindings_ui();
	_refresh_subtitle_preview();


func _build_extra_settings() -> void:
	var pages: Node = settings_tabs.pages_container;
	var general: Node = pages.get_node("GeneralPage");
	var subtitle_card = UI_CARD_SCENE.instantiate();
	general.add_child(subtitle_card);
	var subtitle_content: VBoxContainer = subtitle_card.get_node("ContentMargin/Content");
	var subtitle_header = UI_SECTION_HEADER_SCENE.instantiate();
	subtitle_header.title_key = "UI_SUBTITLES";
	subtitle_content.add_child(subtitle_header);
	_subtitles_enabled = _add_setting_toggle(subtitle_content, "UI_SUBTITLES_ENABLED");
	_subtitle_size = _add_setting_slider(subtitle_content, "UI_SUBTITLE_SIZE", 18.0, 42.0, 1.0);
	_subtitle_bold = _add_setting_toggle(subtitle_content, "UI_SUBTITLE_BOLD");
	_subtitle_background = _add_setting_slider(subtitle_content, "UI_SUBTITLE_BACKGROUND", 0.0, 1.0, 0.01);
	_subtitle_preview = preload("res://shared/ui/components/ui_subtitle.tscn").instantiate();
	_subtitle_preview.follow_settings = false;
	subtitle_content.add_child(_subtitle_preview);
	if SettingsManager.can_preview_display():
		var graphics: Node = fullscreen_check_box.get_parent().get_parent().get_parent();
		_monitor = OptionButton.new();
		_add_setting_row(graphics, "UI_DISPLAY_MONITOR", _monitor);
		_monitor.item_selected.connect(_on_monitor_selected);
		_resolution = OptionButton.new();
		_add_setting_row(graphics, "UI_DISPLAY_RESOLUTION", _resolution);
		_resolution.item_selected.connect(_on_controls_changed);
	if bool(ProjectSettings.get_setting("game_template/input/look_sensitivity", false)):
		var controls: Node = pages.get_node("ControlsPage/ControlsCard/ContentMargin/Content");
		_mouse_sensitivity = _add_setting_slider(controls, "UI_MOUSE_SENSITIVITY", 0.1, 3.0, 0.05);
		_gamepad_sensitivity = _add_setting_slider(controls, "UI_GAMEPAD_SENSITIVITY", 0.1, 3.0, 0.05);


func _add_setting_row(parent: Node, caption: String, control: Control) -> void:
	var row = preload("res://shared/ui/components/ui_form_row.tscn").instantiate();
	row.compact = preload("res://shared/ui/theme/ui_density.gd").is_compact(self);
	row.title_key = caption;
	parent.add_child(row);
	row.get_node("Content").add_child(control);


func _add_setting_toggle(parent: Node, caption: String) -> CheckBox:
	var toggle := CheckBox.new();
	_add_setting_row(parent, caption, toggle);
	toggle.toggled.connect(_on_controls_changed);
	return toggle;


func _add_setting_slider(parent: Node, caption: String, minimum: float, maximum: float, step: float) -> HSlider:
	var slider := HSlider.new();
	slider.min_value = minimum;
	slider.max_value = maximum;
	slider.step = step;
	slider.custom_minimum_size.x = 110.0;
	_add_setting_row(parent, caption, slider);
	slider.value_changed.connect(_on_controls_changed);
	return slider;


func _refresh_subtitle_preview() -> void:
	if _subtitle_preview == null:
		return;
	_subtitle_preview.show_line(tr("UI_SUBTITLE_PREVIEW"));
	_subtitle_preview.apply_options(_subtitles_enabled.button_pressed, int(_subtitle_size.value), _subtitle_bold.button_pressed, _subtitle_background.value);


func _sync_display_choices() -> void:
	if _monitor == null:
		return;
	_monitor.clear();
	_monitor.add_item("UI_DISPLAY_DEFAULT");
	_monitor.set_item_metadata(0, -1);
	for screen: int in range(DisplayServer.get_screen_count()):
		_monitor.add_item(str(screen + 1));
		_monitor.set_item_metadata(screen + 1, screen);
	var monitor_index: int = AppContext.settings.display_monitor + 1;
	_monitor.select(monitor_index if monitor_index < _monitor.item_count else 0);
	_populate_resolutions(AppContext.settings.window_resolution);
	_resolution.disabled = fullscreen_check_box.button_pressed;


func _on_monitor_selected(index: int) -> void:
	_populate_resolutions(_resolution.get_selected_metadata());
	_on_controls_changed(index);


func _populate_resolutions(selected_size: Vector2i) -> void:
	var screen: int = _monitor.get_selected_metadata();
	if screen < 0:
		screen = DisplayServer.window_get_current_screen();
	var limit: Vector2i = DisplayServer.screen_get_usable_rect(screen).size - Vector2i(64, 80);
	_resolution.clear();
	_resolution.add_item("UI_DISPLAY_DEFAULT");
	_resolution.set_item_metadata(0, Vector2i.ZERO);
	_resolution.select(0);
	var sizes: Array[Vector2i] = [Vector2i(640, 360), Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)];
	if selected_size != Vector2i.ZERO and selected_size not in sizes:
		sizes.append(selected_size);
	for dimensions: Vector2i in sizes:
		if dimensions.x > limit.x or dimensions.y > limit.y:
			continue;
		_resolution.add_item("%d × %d" % [dimensions.x, dimensions.y]);
		_resolution.set_item_metadata(_resolution.item_count - 1, dimensions);
		if dimensions == selected_size:
			_resolution.select(_resolution.item_count - 1);


func _on_binding_button_pressed(action_name: StringName, binding_slot: int) -> void:
	InputManager.start_rebind(action_name, binding_slot);
	_refresh_bindings_ui();


func _on_reset_bindings_button_pressed() -> void:
	if _is_reset_bindings_confirmation_pending:
		return;
	_is_reset_bindings_confirmation_pending = true;
	UiFeedback.confirm(
		tr("UI_INPUT_RESET_BINDINGS_CONFIRM_MESSAGE"),
		_on_confirm_reset_bindings,
		_on_cancel_reset_bindings,
		{
			"title": tr("UI_INPUT_RESET_BINDINGS_CONFIRM_TITLE"),
			"confirm_text": tr("UI_INPUT_RESET_BINDINGS_CONFIRM"),
			"cancel_text": tr("UI_INPUT_RESET_BINDINGS_CANCEL"),
			"close_on_backdrop": true,
			"close_on_cancel": true,
		}
	);


func _on_bindings_changed(_action_name: StringName) -> void:
	_refresh_bindings_ui();


func _on_rebind_started(_action_name: StringName) -> void:
	_refresh_bindings_ui();


func _on_rebind_finished(_action_name: StringName) -> void:
	_refresh_bindings_ui();
	if not _pending_conflict_status_text.is_empty():
		bindings_status_label.text = _pending_conflict_status_text;
		_pending_conflict_status_text = "";


func _on_rebind_conflicts_resolved(action_name: StringName, replaced_actions: Array[StringName]) -> void:
	var formatted_actions: String = _format_action_labels(replaced_actions);
	var status_text: String = tr("UI_INPUT_CONFLICT_RESOLVED").format({
		"action": tr(InputManager.get_action_label_key(action_name)),
		"replaced_actions": formatted_actions,
	});
	_pending_conflict_status_text = status_text;
	UiFeedback.toast(status_text, {
		"variant": "warning",
		"duration": 3.0,
	});


func _on_confirm_reset_bindings() -> void:
	_is_reset_bindings_confirmation_pending = false;
	var saved: bool = InputManager.reset_to_defaults();
	_refresh_bindings_ui();
	if not saved:
		UiFeedback.toast(tr("UI_INPUT_SAVE_FAILED"), {"variant": "error"});
		return;
	UiFeedback.toast(tr("UI_INPUT_BINDINGS_RESET_DONE"), {
		"variant": "success",
		"duration": 2.4,
	});


func _on_cancel_reset_bindings() -> void:
	_is_reset_bindings_confirmation_pending = false;
	_refresh_bindings_ui();


func _format_action_labels(actions: Array[StringName]) -> String:
	var labels: PackedStringArray = [];
	for action_name: StringName in actions:
		labels.append(tr(InputManager.get_action_label_key(action_name)));
	return ", ".join(labels);


func _on_confirm_close_with_unsaved_changes() -> void:
	_is_close_confirmation_pending = false;
	_populate_locales();
	_sync_from_settings();
	close_requested.emit();


func _on_cancel_close_with_unsaved_changes() -> void:
	_is_close_confirmation_pending = false;
	focus_default_control();
