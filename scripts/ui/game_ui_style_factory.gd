class_name GameUiStyleFactory
extends RefCounted

## Creates the shared dark game-panel style.
static func make_panel_style(border_color: Color = Color(0.64, 0.57, 0.36, 0.52)) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.042, 0.038, 0.96)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = border_color
	return style

## Creates a compact item-slot style using the supplied accent.
static func make_slot_style(item_color: Color) -> StyleBoxFlat:
	var style := make_panel_style(Color(item_color.r, item_color.g, item_color.b, 0.48))
	style.bg_color = Color(0.045, 0.052, 0.048, 0.92)
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	return style

## Creates a command or selection button style.
static func make_button_style(background_color: Color, border_color: Color, border_alpha: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background_color
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(border_color.r, border_color.g, border_color.b, border_alpha)
	return style

## Applies matching normal, hover, pressed, and disabled styles to a button.
static func style_button(button: Button, accent_color: Color) -> void:
	button.add_theme_stylebox_override("normal", make_button_style(Color(0.08, 0.09, 0.085, 0.96), accent_color, 0.36))
	button.add_theme_stylebox_override("hover", make_button_style(Color(0.12, 0.13, 0.12, 0.98), accent_color, 0.72))
	button.add_theme_stylebox_override("pressed", make_button_style(Color(0.17, 0.16, 0.12, 1.0), accent_color, 0.90))
	button.add_theme_stylebox_override("disabled", make_button_style(Color(0.06, 0.065, 0.06, 0.88), Color(0.30, 0.30, 0.29), 0.28))
