class_name SteelPresets
extends RefCounted

const STEELS: Dictionary = {
	"iron": {
		"name": "Soft Iron",
		"ore_name": "Iron Ore + Charcoal",
		"carbon": 0.12, "impurity": 0.05, "hardenability": 0.10,
		"melt_c": 1380.0, "fmin": 750.0, "fmax": 1300.0, "tough": 92.0,
		"blurb": "Forgiving and tough, but too little carbon to harden. Good for learning."
	},
	"steel": {
		"name": "Carbon Steel",
		"ore_name": "Iron Ore + Charcoal",
		"carbon": 0.70, "impurity": 0.02, "hardenability": 0.55,
		"melt_c": 1320.0, "fmin": 800.0, "fmax": 1200.0, "tough": 68.0,
		"blurb": "The honest all-rounder: hardens well and holds an edge."
	},
	"tool": {
		"name": "Tool Steel",
		"ore_name": "Iron Ore + Charcoal + Bone Ash",
		"carbon": 1.05, "impurity": 0.03, "hardenability": 0.80,
		"melt_c": 1290.0, "fmin": 820.0, "fmax": 1100.0, "tough": 40.0,
		"blurb": "Very hard, but brittle and fussy: narrow forging window, cracks easily."
	}
}

const BLUEPRINTS: Dictionary = {
	"knife": {"name": "Hunter Knife", "length": 205.0, "max_w": 36.0, "tang_frac": 0.25, "tap_start": 0.64, "tap_pow": 1.45, "hrc_lo": 57.0, "hrc_hi": 61.0, "base_value": 60, "t_tang": 6.0, "t_base": 5.0, "t_tip": 2.8},
	"dagger": {"name": "Double-Edge Dagger", "length": 240.0, "max_w": 38.0, "tang_frac": 0.22, "tap_start": 0.34, "tap_pow": 1.15, "hrc_lo": 55.0, "hrc_hi": 59.0, "base_value": 90, "t_tang": 6.0, "t_base": 5.2, "t_tip": 2.8},
	"sword": {"name": "Short Broadsword", "length": 295.0, "max_w": 42.0, "tang_frac": 0.20, "tap_start": 0.60, "tap_pow": 1.40, "hrc_lo": 52.0, "hrc_hi": 57.0, "base_value": 180, "t_tang": 6.5, "t_base": 5.5, "t_tip": 3.0}
}

# Handle fittings. "value" multiplies the sale price, "grip_scale" shapes the cross-section.
const GRIPS: Array = [
	{"key": "oval", "name": "Straight oval grip", "value": 1.0},
	{"key": "hourglass", "name": "Hourglass grip", "value": 1.1},
	{"key": "octagon", "name": "Octagonal grip", "value": 1.15},
	{"key": "wrapped", "name": "Leather-cord wrap", "value": 1.2},
	{"key": "swell", "name": "Swelled palm grip", "value": 1.1}
]
const GUARDS: Array = [
	{"key": "none", "name": "No guard (hidden tang)", "value": 0.9},
	{"key": "bar", "name": "Straight crossguard", "value": 1.0},
	{"key": "curved", "name": "Curved quillons", "value": 1.2},
	{"key": "disc", "name": "Round disc guard", "value": 1.15},
	{"key": "knuckle", "name": "Knuckle bow", "value": 1.3}
]
const POMMELS: Array = [
	{"key": "ball", "name": "Ball pommel", "value": 1.0},
	{"key": "disc", "name": "Disc pommel", "value": 1.05},
	{"key": "wheel", "name": "Wheel pommel", "value": 1.15},
	{"key": "cap", "name": "Flat cap", "value": 0.95}
]

const HANDLE_WOODS: Dictionary = {
	"rosewood": {"name": "Indian Rosewood (Sheesham)", "color": Color(0.28, 0.11, 0.07)},
	"ebony": {"name": "Charred Ebony", "color": Color(0.11, 0.10, 0.11)},
	"ivory_ash": {"name": "Spalted Ash", "color": Color(0.58, 0.45, 0.29)}
}

const GUARD_METALS: Dictionary = {
	"brass": {"name": "Forged Brass", "color": Color(0.84, 0.66, 0.24), "metallic": 0.92},
	"steel": {"name": "Brushed Steel", "color": Color(0.68, 0.72, 0.76), "metallic": 0.95},
	"copper": {"name": "Hammered Copper", "color": Color(0.82, 0.42, 0.26), "metallic": 0.90}
}
