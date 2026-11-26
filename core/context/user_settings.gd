extends Resource;
class_name UserSettings;


const CURRENT_VERSION: int = 5;
const DEFAULT_LANGUAGE: String = "en";
const DEFAULT_MASTER_VOLUME: float = 0.15;
const DEFAULT_MUSIC_VOLUME: float = 1.0;
const DEFAULT_UI_VOLUME: float = 1.0;
const DEFAULT_SFX_VOLUME: float = 1.0;
const DEFAULT_AUTOSAVE_ENABLED: bool = true;
const DEFAULT_AUTOSAVE_INTERVAL_SECONDS: int = 120;
const DEFAULT_AUTOSAVE_ON_EXIT: bool = true;
const DEFAULT_AUTOSAVE_ON_CHECKPOINT: bool = true;
const DEFAULT_AUTOSAVE_SCORE_STEP: int = 100;
const DEFAULT_AUTOSAVE_CAPTURE_THUMBNAIL: bool = false;


@export var version: int = CURRENT_VERSION;
@export var language: String = DEFAULT_LANGUAGE;
@export_range(0.0, 1.0, 0.01) var master_volume: float = DEFAULT_MASTER_VOLUME;
@export_range(0.0, 1.0, 0.01) var music_volume: float = DEFAULT_MUSIC_VOLUME;
@export_range(0.0, 1.0, 0.01) var ui_volume: float = DEFAULT_UI_VOLUME;
@export_range(0.0, 1.0, 0.01) var sfx_volume: float = DEFAULT_SFX_VOLUME;
@export var fullscreen: bool = default_fullscreen();
@export var vsync_enabled: bool = true;
@export var display_monitor: int = -1;
@export var window_resolution: Vector2i = Vector2i.ZERO;
@export var subtitles_enabled: bool = true;
@export_range(18, 42, 1) var subtitle_size: int = 26;
@export var subtitle_bold: bool = false;
@export_range(0.0, 1.0, 0.01) var subtitle_background: float = 0.6;
@export_range(0.1, 3.0, 0.05) var mouse_sensitivity: float = 1.0;
@export_range(0.1, 3.0, 0.05) var gamepad_sensitivity: float = 1.0;
@export var autosave_enabled: bool = DEFAULT_AUTOSAVE_ENABLED;
@export_range(15, 3600, 5) var autosave_interval_seconds: int = DEFAULT_AUTOSAVE_INTERVAL_SECONDS;
@export var autosave_on_exit: bool = DEFAULT_AUTOSAVE_ON_EXIT;
@export var autosave_on_checkpoint: bool = DEFAULT_AUTOSAVE_ON_CHECKPOINT;
@export_range(1, 100000, 1) var autosave_score_step: int = DEFAULT_AUTOSAVE_SCORE_STEP;
@export var autosave_capture_thumbnail: bool = DEFAULT_AUTOSAVE_CAPTURE_THUMBNAIL;


static func default_fullscreen() -> bool:
	return int(ProjectSettings.get_setting("display/window/size/mode", 0)) in [3, 4];


func reset_to_defaults() -> void:
	version = CURRENT_VERSION;
	language = DEFAULT_LANGUAGE;
	master_volume = DEFAULT_MASTER_VOLUME;
	music_volume = DEFAULT_MUSIC_VOLUME;
	ui_volume = DEFAULT_UI_VOLUME;
	sfx_volume = DEFAULT_SFX_VOLUME;
	fullscreen = default_fullscreen();
	vsync_enabled = true;
	display_monitor = -1;
	window_resolution = Vector2i.ZERO;
	subtitles_enabled = true;
	subtitle_size = 26;
	subtitle_bold = false;
	subtitle_background = 0.6;
	mouse_sensitivity = 1.0;
	gamepad_sensitivity = 1.0;
	autosave_enabled = DEFAULT_AUTOSAVE_ENABLED;
	autosave_interval_seconds = DEFAULT_AUTOSAVE_INTERVAL_SECONDS;
	autosave_on_exit = DEFAULT_AUTOSAVE_ON_EXIT;
	autosave_on_checkpoint = DEFAULT_AUTOSAVE_ON_CHECKPOINT;
	autosave_score_step = DEFAULT_AUTOSAVE_SCORE_STEP;
	autosave_capture_thumbnail = DEFAULT_AUTOSAVE_CAPTURE_THUMBNAIL;
