class_name BoardThemes
extends RefCounted

const THEMES := {
	"classic_wood": {
		"name": "Classic Walnut",
		"light": Color(0.933, 0.855, 0.718, 1.0),
		"dark": Color(0.569, 0.388, 0.247, 1.0),
		"frame": Color(0.24, 0.15, 0.09, 1.0),
		"coord_light": Color(0.569, 0.388, 0.247, 0.9),
		"coord_dark": Color(0.933, 0.855, 0.718, 0.9),
		"select": Color(0.96, 0.80, 0.24, 0.58),
		"last_move": Color(0.86, 0.76, 0.25, 0.42),
		"legal_dot": Color(0.11, 0.14, 0.18, 0.38),
		"capture_ring": Color(0.85, 0.24, 0.24, 0.75),
		"check": Color(0.92, 0.16, 0.16, 0.68),
		"piece_white": Color(0.98, 0.96, 0.91, 1.0),
		"piece_white_stroke": Color(0.18, 0.14, 0.11, 1.0),
		"piece_black": Color(0.14, 0.13, 0.13, 1.0),
		"piece_black_stroke": Color(0.88, 0.82, 0.70, 0.9)
	},
	"emerald_slate": {
		"name": "Emerald Tournament",
		"light": Color(0.925, 0.937, 0.878, 1.0),
		"dark": Color(0.325, 0.514, 0.392, 1.0),
		"frame": Color(0.11, 0.18, 0.15, 1.0),
		"coord_light": Color(0.325, 0.514, 0.392, 0.9),
		"coord_dark": Color(0.925, 0.937, 0.878, 0.9),
		"select": Color(0.95, 0.84, 0.26, 0.58),
		"last_move": Color(0.82, 0.86, 0.28, 0.45),
		"legal_dot": Color(0.08, 0.16, 0.12, 0.36),
		"capture_ring": Color(0.88, 0.22, 0.22, 0.78),
		"check": Color(0.94, 0.18, 0.18, 0.70),
		"piece_white": Color(0.98, 0.99, 0.97, 1.0),
		"piece_white_stroke": Color(0.10, 0.15, 0.12, 1.0),
		"piece_black": Color(0.12, 0.15, 0.14, 1.0),
		"piece_black_stroke": Color(0.84, 0.90, 0.84, 0.9)
	},
	"midnight_blue": {
		"name": "Midnight Sapphire",
		"light": Color(0.831, 0.875, 0.925, 1.0),
		"dark": Color(0.286, 0.412, 0.553, 1.0),
		"frame": Color(0.08, 0.12, 0.19, 1.0),
		"coord_light": Color(0.286, 0.412, 0.553, 0.9),
		"coord_dark": Color(0.831, 0.875, 0.925, 0.9),
		"select": Color(0.98, 0.78, 0.25, 0.58),
		"last_move": Color(0.45, 0.76, 0.96, 0.42),
		"legal_dot": Color(0.08, 0.12, 0.20, 0.38),
		"capture_ring": Color(0.92, 0.26, 0.32, 0.78),
		"check": Color(0.95, 0.18, 0.24, 0.72),
		"piece_white": Color(0.96, 0.98, 1.0, 1.0),
		"piece_white_stroke": Color(0.10, 0.15, 0.24, 1.0),
		"piece_black": Color(0.11, 0.14, 0.20, 1.0),
		"piece_black_stroke": Color(0.76, 0.85, 0.96, 0.9)
	},
	"royal_marble": {
		"name": "Royal Obsidian",
		"light": Color(0.898, 0.882, 0.847, 1.0),
		"dark": Color(0.275, 0.259, 0.286, 1.0),
		"frame": Color(0.12, 0.10, 0.14, 1.0),
		"coord_light": Color(0.275, 0.259, 0.286, 0.9),
		"coord_dark": Color(0.898, 0.882, 0.847, 0.9),
		"select": Color(0.88, 0.69, 0.24, 0.60),
		"last_move": Color(0.85, 0.68, 0.28, 0.42),
		"legal_dot": Color(0.12, 0.10, 0.16, 0.38),
		"capture_ring": Color(0.92, 0.24, 0.24, 0.78),
		"check": Color(0.95, 0.15, 0.18, 0.72),
		"piece_white": Color(0.97, 0.94, 0.86, 1.0),
		"piece_white_stroke": Color(0.18, 0.14, 0.10, 1.0),
		"piece_black": Color(0.14, 0.12, 0.16, 1.0),
		"piece_black_stroke": Color(0.86, 0.74, 0.46, 0.92)
	}
}

const PIECE_STYLES := {
	"classic": "Classic Staunton",
	"royal": "Royal Crown",
	"minimalist": "Modern Minimalist"
}


static func get_theme(theme_id: String) -> Dictionary:
	if THEMES.has(theme_id):
		return THEMES[theme_id]
	return THEMES["classic_wood"]


static func get_theme_ids() -> Array[String]:
	var ids: Array[String] = []
	for k in THEMES.keys():
		ids.append(str(k))
	return ids


static func get_piece_style_ids() -> Array[String]:
	var ids: Array[String] = []
	for k in PIECE_STYLES.keys():
		ids.append(str(k))
	return ids
