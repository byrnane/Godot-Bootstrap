extends BaseModal;
class_name FeedbackModal;

signal confirmed(request_id: int);
signal canceled(request_id: int);


var _request_id: int = -1;
var _is_alert_mode: bool = false;
var _deadline_ms: int = 0;
var _message: String = "";


@onready var status_badge = %StatusBadge;
@onready var header = %Header;
@onready var message_label: Label = %MessageLabel;
@onready var confirm_button: Button = %ConfirmButton;
@onready var cancel_button: Button = %CancelButton;


func configure_confirm(request_id: int, payload: Dictionary) -> void:
	_request_id = request_id;
	_is_alert_mode = false;
	_apply_payload(payload, tr("UI_FEEDBACK_CONFIRM_TITLE"), "warning");
	confirm_button.text = String(payload.get("confirm_text", tr("UI_FEEDBACK_CONFIRM_BUTTON")));
	cancel_button.text = String(payload.get("cancel_text", tr("UI_FEEDBACK_CANCEL_BUTTON")));
	cancel_button.show();


func configure_alert(request_id: int, payload: Dictionary) -> void:
	_request_id = request_id;
	_is_alert_mode = true;
	_apply_payload(payload, tr("UI_FEEDBACK_ALERT_TITLE"), "info");
	confirm_button.text = String(payload.get("confirm_text", tr("UI_FEEDBACK_OK_BUTTON")));
	cancel_button.hide();


func request_close() -> void:
	if _request_id < 0:
		return;
	if _is_alert_mode:
		confirmed.emit(_request_id);
		return;
	canceled.emit(_request_id);


func _on_confirm_button_pressed() -> void:
	if _request_id < 0:
		return;
	if _deadline_ms > 0 and Time.get_ticks_msec() >= _deadline_ms:
		canceled.emit(_request_id);
		return;
	confirmed.emit(_request_id);


func _process(_delta: float) -> void:
	if _deadline_ms == 0 or not visible or _is_closing:
		return;
	var remaining: int = _deadline_ms - Time.get_ticks_msec();
	if remaining <= 0:
		canceled.emit(_request_id);
		return;
	var message: String = _message.format({"seconds": ceili(remaining / 1000.0)});
	if message_label.text != message:
		message_label.text = message;


func _on_cancel_button_pressed() -> void:
	if _request_id < 0:
		return;
	canceled.emit(_request_id);


func _apply_payload(payload: Dictionary, fallback_title: String, fallback_variant: String) -> void:
	confirm_button.theme_type_variation = &"UiButtonDanger" if bool(payload.get("destructive", false)) else &"UiButtonPrimary";
	close_on_backdrop = bool(payload.get("close_on_backdrop", true));
	close_on_cancel = bool(payload.get("close_on_cancel", true));
	status_badge.variant = StringName(payload.get("variant", fallback_variant));
	status_badge.set_badge_text("", false);
	header.title_key = "";
	header.description_key = "";
	header.title_label.text = String(payload.get("title", fallback_title));
	_message = String(payload.get("message", ""));
	_deadline_ms = int(payload.get("deadline_ms", 0));
	message_label.text = _message.format({"seconds": ceili(maxi(0, _deadline_ms - Time.get_ticks_msec()) / 1000.0)}) if _deadline_ms > 0 else _message;
