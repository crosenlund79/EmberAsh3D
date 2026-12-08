class_name Pal
extends RefCounted
## Shared colour and material vocabulary for both visual directions.
## Colours follow Ember & Ash's art direction (DNDBlacksmith decision register
## HA-004: parchment, brown ink, earth, leather, iron and soot, accented by
## ember, red-brown, muted gold, burgundy and charcoal) and the UI tokens of
## game/scripts/ui/uikit.gd.

# UI tokens (identical to Ember & Ash uikit.gd / assets.gd)
const INK := Color("#20140c")
const RUBRIC := Color("#7e2418")
const GILT := Color("#b8923e")
const PAPER := Color("#efe4cc")
const PARCH := Color("#dcc79a")
const PANEL := Color("#e6d4a8")
const DARK_PANEL := Color("#1e140c")
const EMBER := Color("#e6702a")
const EMBER_HOT := Color("#ffc070")
const SOOT := Color("#16100b")

## Material classes. pattern: 0 plain, 1 wood, 2 stone, 3 cloth, 4 metal,
## 5 leather, 6 skin, 7 hair, 8 glow, 9 plaster, 10 earth/ground, 11 glass.
## vox: voxel material byte (1 matte, 2 glossy metal, 3 forge glow, 4 glass,
## 5 lamp glow (night), 6 steady glow).
const MATERIALS := {
	"wood": {"col": "#8a5e3a", "rough": 0.78, "metal": 0.0, "pat": 1, "vox": 1, "jit": 0.05},
	"wood_dark": {"col": "#5a3c26", "rough": 0.8, "metal": 0.0, "pat": 1, "vox": 1, "jit": 0.05},
	"wood_pale": {"col": "#b08a5e", "rough": 0.8, "metal": 0.0, "pat": 1, "vox": 1, "jit": 0.05},
	"stone": {"col": "#837a6e", "rough": 0.92, "metal": 0.0, "pat": 2, "vox": 1, "jit": 0.07},
	"brick": {"col": "#8e5442", "rough": 0.9, "metal": 0.0, "pat": 2, "vox": 1, "jit": 0.07},
	"plaster": {"col": "#d2c4a6", "rough": 0.95, "metal": 0.0, "pat": 9, "vox": 1, "jit": 0.03},
	"iron": {"col": "#4a4a4c", "rough": 0.55, "metal": 0.75, "pat": 4, "vox": 2, "jit": 0.04},
	"steel": {"col": "#9aa0a4", "rough": 0.32, "metal": 0.9, "pat": 4, "vox": 2, "jit": 0.03},
	"brass": {"col": "#b08a3e", "rough": 0.38, "metal": 0.9, "pat": 4, "vox": 2, "jit": 0.03},
	"gold": {"col": "#d4a840", "rough": 0.3, "metal": 1.0, "pat": 4, "vox": 2, "jit": 0.03},
	"cloth": {"col": "#7a6a50", "rough": 0.95, "metal": 0.0, "pat": 3, "vox": 1, "jit": 0.035},
	"leather": {"col": "#6a4426", "rough": 0.7, "metal": 0.0, "pat": 5, "vox": 1, "jit": 0.04},
	"skin": {"col": "#d9a87e", "rough": 0.62, "metal": 0.0, "pat": 6, "vox": 1, "jit": 0.012},
	"hair": {"col": "#5a4030", "rough": 0.7, "metal": 0.0, "pat": 7, "vox": 1, "jit": 0.05},
	"glow": {"col": "#ff8a2a", "rough": 1.0, "metal": 0.0, "pat": 8, "vox": 3, "jit": 0.1},
	"coal": {"col": "#1e1a18", "rough": 0.9, "metal": 0.0, "pat": 2, "vox": 1, "jit": 0.12},
	"earth": {"col": "#5a4632", "rough": 1.0, "metal": 0.0, "pat": 10, "vox": 1, "jit": 0.08},
	"grass": {"col": "#5f7038", "rough": 1.0, "metal": 0.0, "pat": 10, "vox": 1, "jit": 0.1},
	"glass": {"col": "#9cb8b0", "rough": 0.1, "metal": 0.0, "pat": 11, "vox": 4, "jit": 0.02},
	"paper": {"col": "#e6d6b0", "rough": 0.9, "metal": 0.0, "pat": 0, "vox": 1, "jit": 0.02},
	"rope": {"col": "#a8905e", "rough": 0.95, "metal": 0.0, "pat": 3, "vox": 1, "jit": 0.06},
	"eye": {"col": "#1a1410", "rough": 0.2, "metal": 0.0, "pat": 0, "vox": 1, "jit": 0.0},
	"paint": {"col": "#7e2418", "rough": 0.7, "metal": 0.0, "pat": 0, "vox": 1, "jit": 0.03},
	"water": {"col": "#2a3a3a", "rough": 0.05, "metal": 0.0, "pat": 11, "vox": 4, "jit": 0.02},
	"rune": {"col": "#6ab8ff", "rough": 1.0, "metal": 0.0, "pat": 8, "vox": 6, "jit": 0.05},
	"lamp": {"col": "#ffb45a", "rough": 1.0, "metal": 0.0, "pat": 8, "vox": 5, "jit": 0.05},
	# Pilot 002 (village)
	"window": {"col": "#e8a24e", "rough": 1.0, "metal": 0.0, "pat": 8, "vox": 5, "jit": 0.08},
	"thatch": {"col": "#7a6844", "rough": 1.0, "metal": 0.0, "pat": 7, "vox": 1, "jit": 0.09},
	"slate": {"col": "#4c4a4e", "rough": 0.85, "metal": 0.0, "pat": 2, "vox": 1, "jit": 0.08},
	"shingle": {"col": "#5e4c3c", "rough": 0.9, "metal": 0.0, "pat": 1, "vox": 1, "jit": 0.08},
	"leaf": {"col": "#465630", "rough": 1.0, "metal": 0.0, "pat": 10, "vox": 1, "jit": 0.14},
	"bark": {"col": "#4a3a2c", "rough": 1.0, "metal": 0.0, "pat": 1, "vox": 1, "jit": 0.1},
}

## Item material tints (crafting.json materials of Ember & Ash).
const METAL_TINT := {
	"iron": Color("#5c5c60"), "steel": Color("#a2a8ac"), "mithril": Color("#b8d0e0"),
	"bronze": Color("#a8743a"), "adamantine": Color("#4a5a58"), "gold": Color("#d4a840"),
}

## Rarity border colours (Ember & Ash items.gd COL_BORDER).
const RARITY := {
	"common": Color("#6e6250"), "magic": Color("#3a64d8"), "rare": Color("#d4b020"),
	"legendary": Color("#ff7a1e"), "unique": Color("#a87a3a"), "set": Color("#3aa850"),
}


static func col(c, mat: String) -> Color:
	if c == null:
		return Color(MATERIALS.get(mat, MATERIALS["wood"])["col"])
	if c is String:
		return Color(c)
	return c


static func mat(name: String) -> Dictionary:
	return MATERIALS.get(name, MATERIALS["wood"])
