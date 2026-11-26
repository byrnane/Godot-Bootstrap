extends Node;

const RESULT_PATH: String = "user://phase0_smoke_result.txt";
const RESTART_MARKER: String = "user://display_preview_restart";
const ACCEPTED_SIZE := Vector2i(960, 540);
const TRIAL_SIZE := Vector2i(640, 360);
const RESIZED_SIZE := Vector2i(900, 510);
var failures: Array[String] = [];


func _ready() -> void:
	call_deferred("_run");


func _run() -> void:
	if OS.get_environment("GAME_TEMPLATE_SMOKE_ISOLATED") != "1" or not SettingsManager.can_preview_display():
		push_error("Display check requires an isolated, standalone Windows window.");
		get_tree().quit(1);
		return;
	if FileAccess.file_exists(RESTART_MARKER):
		_check(AppContext.settings.window_resolution == ACCEPTED_SIZE, "unconfirmed mode survived process restart");
		_check(DisplayServer.window_get_size() == ACCEPTED_SIZE, "startup did not restore accepted window size");
		_check(AppContext.settings.subtitle_size == 42 and AppContext.settings.subtitle_bold and is_zero_approx(AppContext.settings.subtitle_background), "subtitle style did not survive restart");
		_finish();
		return;

	SceneRouter.configure($SceneRoot);
	AppFlow.startup();
	if AppContext.state != AppState.Value.MAIN_MENU:
		await SceneRouter.scene_changed;
	AudioManager.stop_music(0.0);
	AppFlow.open_settings();
	await get_tree().create_timer(0.4).timeout;
	var modal: SettingsModal = UiShell.get_node("ModalLayer/SettingsModal");
	var feedback: FeedbackModal = UiShell.get_node("ModalLayer/FeedbackModal");
	modal.settings_tabs.set_current_tab(1);
	modal._subtitle_size.value = 42;
	modal._subtitle_bold.button_pressed = true;
	modal._subtitle_background.value = 0.0;
	modal.vsync_check_box.button_pressed = false;
	_select_size(modal, ACCEPTED_SIZE);
	modal._on_apply_button_pressed();
	await get_tree().create_timer(0.4).timeout;
	_check(feedback.visible and modal._display_pending, "display confirmation did not open");
	_check(DisplayServer.window_get_size() == ACCEPTED_SIZE, "preview did not change window size");
	_check(DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED, "preview did not keep applied VSync");
	_check(AppContext.settings.window_resolution != ACCEPTED_SIZE, "trial mode applied to saved settings too early");
	feedback.confirm_button.pressed.emit();
	await get_tree().create_timer(0.4).timeout;
	_check(AppContext.settings.window_resolution == ACCEPTED_SIZE, "confirmation did not commit mode");

	AppFlow.open_settings();
	await get_tree().create_timer(0.4).timeout;
	modal.settings_tabs.set_current_tab(1);
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED);
	await get_tree().create_timer(0.4).timeout;
	_check(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED, "rollback fixture did not maximize the window");
	modal.fullscreen_check_box.button_pressed = true;
	modal._on_apply_button_pressed();
	await get_tree().create_timer(0.4).timeout;
	_check(DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN] and modal._display_pending, "fullscreen preview did not start");
	feedback.cancel_button.pressed.emit();
	await get_tree().create_timer(0.4).timeout;
	_check(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED and not modal._display_pending, "cancel did not restore maximized mode");
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED);
	DisplayServer.window_set_size(RESIZED_SIZE);
	await get_tree().create_timer(0.4).timeout;
	var previous_position: Vector2i = DisplayServer.window_get_position();
	_check(DisplayServer.window_get_size() == RESIZED_SIZE, "rollback fixture did not resize the accepted window");
	_select_size(modal, TRIAL_SIZE);
	modal._on_apply_button_pressed();
	await get_tree().create_timer(0.4).timeout;
	feedback.cancel_button.pressed.emit();
	await get_tree().create_timer(0.4).timeout;
	_check(DisplayServer.window_get_size() == RESIZED_SIZE and DisplayServer.window_get_position() == previous_position and not modal._display_pending, "cancel did not restore actual pre-preview window");
	_select_size(modal, TRIAL_SIZE);
	modal._on_apply_button_pressed();
	await get_tree().create_timer(15.5).timeout;
	_check(DisplayServer.window_get_size() == RESIZED_SIZE and DisplayServer.window_get_position() == previous_position and not modal._display_pending, "timeout did not restore actual pre-preview window");

	modal.settings_tabs.set_current_tab(0);
	await get_tree().process_frame;
	modal.body_scroll.scroll_vertical = int(modal.body_scroll.get_v_scroll_bar().max_value);
	await get_tree().create_timer(0.3).timeout;
	get_viewport().get_texture().get_image().save_png("user://subtitle-preview.png");
	var catalog: Control = preload("res://shared/ui/catalog/ui_catalog.tscn").instantiate();
	var capture_layer := CanvasLayer.new();
	capture_layer.layer = 200;
	add_child(capture_layer);
	capture_layer.add_child(catalog);
	modal.hide();
	var sample = catalog.get_node("Scroll/Margin/Content").get_child(1);
	sample._hold.button_pressed = true;
	sample.get_child(0).button_pressed = true;
	sample._button.grab_focus();
	await get_tree().create_timer(0.4).timeout;
	get_viewport().get_texture().get_image().save_png("user://action-catalog.png");
	capture_layer.free();
	modal.show();
	modal.settings_tabs.set_current_tab(1);
	_select_size(modal, TRIAL_SIZE);
	modal._on_apply_button_pressed();
	await get_tree().create_timer(0.4).timeout;
	_check(DisplayServer.window_get_size() == TRIAL_SIZE and modal._display_pending, "restart fixture had no active preview");
	if failures.is_empty():
		FileAccess.open(RESTART_MARKER, FileAccess.WRITE).store_string("verify next launch");
	call_deferred("_finish");


func _select_size(modal: SettingsModal, target: Vector2i) -> void:
	for index: int in modal._resolution.item_count:
		if modal._resolution.get_item_metadata(index) == target:
			modal._resolution.select(index);
			modal._resolution.item_selected.emit(index);
			return;
	failures.append("missing test window size %s" % target);


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message);


func _finish() -> void:
	for failure: String in failures:
		push_error(failure);
	FileAccess.open(RESULT_PATH, FileAccess.WRITE).store_string("PASS" if failures.is_empty() else "FAIL");
	print("[DISPLAY_PREVIEW] ", "PASS" if failures.is_empty() else "FAIL");
	AudioManager.stop_music(0.0);
	AudioManager.call("_release_runtime_players");
	GameConfig.main_menu_music = null;
	await get_tree().process_frame;
	await get_tree().create_timer(0.1, true, false, true).timeout;
	get_tree().quit(0 if failures.is_empty() else 1);
