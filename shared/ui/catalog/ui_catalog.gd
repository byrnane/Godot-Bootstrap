extends PanelContainer;

const ActionSample = preload("res://shared/ui/catalog/action_sample.gd");

var _action_sample: ActionSample;


func _ready() -> void:
	_action_sample = ActionSample.new();
	$Scroll/Margin/Content.add_child(_action_sample);
	$Scroll/Margin/Content.move_child(_action_sample, 1);
	if preload("res://shared/ui/theme/ui_density.gd").apply(self):
		for row: Node in $Scroll/Margin/Content.get_children():
			if row is BoxContainer and not row.vertical:
				row.vertical = true;
	%Result.configure(tr("UI_RESULT_WIN"), tr("UI_RESULT_MESSAGE"), {
		tr("UI_RESOURCE_HEALTH"): "80 / 100",
		tr("UI_RESOURCE_MANA"): "18 / 100",
		tr("UI_RESOURCE_STAMINA"): "0 / 100",
	}, tr("UI_CONTINUE"), tr("UI_BACK_TO_MENU"));
	%ToastButton.pressed.connect(func() -> void:
		UiFeedback.toast(tr("UI_RESULT_MESSAGE"), {"variant": "success"}));
	%DialogButton.pressed.connect(func() -> void:
		UiFeedback.confirm(tr("UI_RESULT_MESSAGE"), Callable(), Callable()));


func focus_default_control() -> void:
	_action_sample.focus_action();

