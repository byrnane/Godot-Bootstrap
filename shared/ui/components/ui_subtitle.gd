extends PanelContainer;
class_name UiSubtitle;

## Disable for embedded previews that use draft settings.
@export var follow_settings: bool = true;

var _line: String = "";
var _enabled: bool = true;
var _font_size: int = 26;
var _background := StyleBoxFlat.new();
var _bold_font := FontVariation.new();

@onready var _label: Label = $Margin/Line;


func _ready() -> void:
	_bold_font.base_font = _label.get_theme_default_font();
	_bold_font.variation_embolden = 0.8;
	add_theme_stylebox_override("panel", _background);
	get_viewport().size_changed.connect(_resize_text);
	if follow_settings:
		SettingsManager.settings_applied.connect(apply_style);
		apply_style(AppContext.settings);
	else:
		_refresh_line();


## Supply the localized line. The caller owns timing and placement.
func show_line(line: String) -> void:
	_line = line;
	if is_node_ready():
		_refresh_line();


func apply_style(settings: UserSettings) -> void:
	apply_options(settings.subtitles_enabled, settings.subtitle_size, settings.subtitle_bold, settings.subtitle_background);


func apply_options(enabled: bool, font_size: int, bold: bool, opacity: float) -> void:
	_enabled = enabled;
	_font_size = font_size;
	_background.bg_color = Color(0.0, 0.0, 0.0, opacity);
	if bold:
		_label.add_theme_font_override("font", _bold_font);
	else:
		_label.remove_theme_font_override("font");
	_resize_text();
	_refresh_line();


func _refresh_line() -> void:
	_label.text = _line;
	visible = _enabled and not _line.is_empty();


func _resize_text() -> void:
	var scale_factor: float = clampf(get_viewport_rect().size.y / 720.0, 0.5, 1.0);
	_label.add_theme_font_size_override("font_size", roundi(_font_size * scale_factor));
