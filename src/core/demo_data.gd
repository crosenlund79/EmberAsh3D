class_name DemoData
extends RefCounted
## Shared demonstration data: the ONE description of the workshop, its cast and
## their equipment that both visual directions are built from. Nothing here
## knows about meshes or voxels, mirroring how Ember & Ash's own simulation
## (Game.state, data/*.json) is independent of its sprites.
##
## Character `look` entries are copied verbatim from Ember & Ash
## game/data/characters.json; item ids and names come from game/data/items.json
## (a few presentation-only ids are marked "pilot").
##
## Coordinates: metres, interior floor at y = 0, room interior x -5..5,
## z -4..4 (back wall at z = -4, front wall with the door at z = +4).

const ROOM := {"x0": -5.0, "x1": 5.0, "z0": -4.0, "z1": 4.0, "h": 3.4, "wall": 0.36}
const DOOR := {"x": -1.6, "w": 1.25, "h": 2.25}

## Lights shared by both directions (same positions, colours, energies).
const LIGHTS := {
	"forge": {"pos": Vector3(-2.6, 1.15, -3.05), "col": Color(1.0, 0.5, 0.2), "energy": 4.2, "range": 9.0},
	"lantern_a": {"pos": Vector3(-0.9, 2.55, 0.2), "col": Color(1.0, 0.72, 0.42), "energy": 2.4, "range": 7.0},
	"lantern_b": {"pos": Vector3(2.7, 2.55, 0.9), "col": Color(1.0, 0.72, 0.42), "energy": 2.4, "range": 7.0},
	"street": {"pos": Vector3(-2.65, 2.5, 5.35), "col": Color(1.0, 0.68, 0.38), "energy": 2.2, "range": 6.0},
}

## FX emitters shared by both directions.
const FX := {
	"forge_fire": Vector3(-2.6, 0.92, -3.3),
	"chimney": Vector3(-2.6, 5.0, -4.12),
	"anvil": Vector3(-2.3, 0.86, -1.52),
	"grind": Vector3(0.62, 0.74, -2.38),
	"lantern_a": Vector3(-0.9, 2.5, 0.2),
	"lantern_b": Vector3(2.7, 2.5, 0.9),
	"street": Vector3(-2.65, 2.52, 5.35),
}

## Furniture, architecture and clutter. type -> Props recipe; rot = Y degrees.
static func layout() -> Array:
	var L := []
	# --- diorama base, floors and walls ---
	L.append({"type": "base_slab", "pos": Vector3.ZERO})
	L.append({"type": "floor_planks", "pos": Vector3.ZERO})
	L.append({"type": "floor_flags", "pos": Vector3(-2.6, 0, -2.7)})
	L.append({"type": "cobbles", "pos": Vector3.ZERO})
	L.append({"type": "wall", "pos": Vector3(0, 0, -4.18), "rot": 0.0, "wall": "back",
		"params": {"len": 10.72, "windows": [2.1], "chimney": -2.6}})
	L.append({"type": "wall", "pos": Vector3(-5.18, 0, 0), "rot": 90.0, "wall": "left",
		"params": {"len": 8.0, "windows": [0.9], "seed": 3}})
	L.append({"type": "wall", "pos": Vector3(5.18, 0, 0), "rot": -90.0, "wall": "right",
		"params": {"len": 8.0, "windows": [-0.4], "seed": 5}})
	L.append({"type": "wall", "pos": Vector3(0, 0, 4.18), "rot": 180.0, "wall": "front",
		"params": {"len": 10.72, "windows": [-2.6], "door": DOOR["x"] * -1.0, "seed": 7}})
	L.append({"type": "beams", "pos": Vector3.ZERO})
	# --- the forge corner ---
	L.append({"type": "forge", "pos": Vector3(-2.6, 0, -3.42)})
	L.append({"type": "bellows", "pos": Vector3(-4.3, 0, -3.15), "rot": 90.0})
	L.append({"type": "anvil", "pos": Vector3(-2.3, 0, -1.55)})
	L.append({"type": "quench_trough", "pos": Vector3(-0.85, 0, -3.3)})
	L.append({"type": "coal_bin", "pos": Vector3(-4.45, 0, -1.75), "rot": 90.0})
	L.append({"type": "firewood", "pos": Vector3(-4.5, 0, -0.55), "rot": 90.0})
	L.append({"type": "tool_wall", "pos": Vector3(-0.45, 1.55, -3.97)})
	L.append({"type": "grindstone", "pos": Vector3(0.95, 0, -2.35)})
	L.append({"type": "grind_wheel", "pos": Vector3(0.95, 0.62, -2.35), "spin": "x"})
	L.append({"type": "bucket", "pos": Vector3(-1.75, 0, -2.6), "rot": 20.0})
	L.append({"type": "ingot_stack", "pos": Vector3(-1.35, 0, -1.25), "rot": 15.0})
	# --- workshop bench side (left wall) ---
	L.append({"type": "workbench", "pos": Vector3(-4.48, 0, 1.55), "rot": 90.0})
	L.append({"type": "wall_shelf", "pos": Vector3(-4.94, 1.75, 1.55), "rot": 90.0})
	L.append({"type": "stool", "pos": Vector3(-3.6, 0, 1.0), "rot": 25.0})
	L.append({"type": "barrel", "pos": Vector3(-4.4, 0, 3.4)})
	L.append({"type": "barrel", "pos": Vector3(-3.75, 0, 3.55), "params": {"seed": 2}})
	L.append({"type": "crate", "pos": Vector3(-4.35, 0, 2.7), "rot": 8.0})
	L.append({"type": "crate", "pos": Vector3(-4.35, 0.56, 2.72), "rot": -12.0, "params": {"size": 0.42, "seed": 4}})
	L.append({"type": "sacks", "pos": Vector3(-3.3, 0, 3.55), "rot": 30.0})
	# --- shop side (right) ---
	L.append({"type": "weapon_rack", "pos": Vector3(3.55, 0, -3.72)})
	L.append({"type": "armor_stand", "pos": Vector3(4.25, 0, -2.25), "rot": -55.0, "params": {"armour": "plate_full", "helm": "helm_iron"}})
	L.append({"type": "armor_stand", "pos": Vector3(4.35, 0, -0.75), "rot": -75.0, "params": {"armour": "chainmail", "helm": "helm_brinecap", "seed": 2}})
	L.append({"type": "display_table", "pos": Vector3(2.0, 0, 0.35)})
	L.append({"type": "weapon_barrel", "pos": Vector3(4.35, 0, 0.75)})
	L.append({"type": "shield_rack", "pos": Vector3(4.4, 0, 2.1), "rot": -90.0})
	L.append({"type": "counter", "pos": Vector3(2.4, 0, 2.95)})
	L.append({"type": "rug", "pos": Vector3(2.3, 0, 1.75)})
	L.append({"type": "barrel", "pos": Vector3(4.45, 0, 3.5), "params": {"seed": 5}})
	L.append({"type": "stool", "pos": Vector3(0.9, 0, 3.3), "rot": -20.0})
	L.append({"type": "lantern_hanging", "pos": Vector3(-0.9, 3.3, 0.2)})
	L.append({"type": "lantern_hanging", "pos": Vector3(2.7, 3.3, 0.9)})
	# --- outside ---
	L.append({"type": "street_lamp", "pos": Vector3(-3.1, 0, 5.35)})
	L.append({"type": "shop_sign", "pos": Vector3(-0.55, 2.6, 4.36)})
	L.append({"type": "crate", "pos": Vector3(1.6, -0.05, 5.2), "rot": 20.0, "params": {"seed": 9}})
	L.append({"type": "barrel", "pos": Vector3(2.3, -0.05, 5.0), "params": {"seed": 8}})
	L.append({"type": "grass_tufts", "pos": Vector3.ZERO})
	return L


## Spots characters walk to. face = point they look at.
const POI := {
	"anvil": {"pos": Vector3(-2.3, 0, -2.22), "face": Vector3(-2.3, 0.8, -1.4), "anim": "hammer"},
	"forge": {"pos": Vector3(-2.6, 0, -2.42), "face": Vector3(-2.6, 0.9, -3.4), "anim": "heat"},
	"grind": {"pos": Vector3(0.95, 0, -3.05), "face": Vector3(0.95, 0.6, -2.3), "anim": "grind"},
	"rack": {"pos": Vector3(3.5, 0, -2.85), "face": Vector3(3.5, 1.3, -3.9), "anim": "try", "item_from": ["sword_steel", "axe_battle", "sword_great", "hammer_war"]},
	"plate": {"pos": Vector3(3.45, 0, -1.75), "face": Vector3(4.25, 1.2, -2.25), "anim": "inspect"},
	"mail": {"pos": Vector3(3.5, 0, -0.35), "face": Vector3(4.35, 1.2, -0.75), "anim": "inspect"},
	"table_n": {"pos": Vector3(1.75, 0, -0.42), "face": Vector3(1.9, 0.8, 0.35), "anim": "try", "item_from": ["sword_mithril", "dagger", "mace_flanged"]},
	"table_s": {"pos": Vector3(2.3, 0, 1.15), "face": Vector3(2.1, 0.8, 0.35), "anim": "try", "item_from": ["sword_emberwarden", "axe_hand", "sword_short"]},
	"barrel": {"pos": Vector3(3.6, 0, 1.25), "face": Vector3(4.35, 1.0, 0.75), "anim": "inspect"},
	"shields": {"pos": Vector3(3.55, 0, 2.15), "face": Vector3(4.4, 0.8, 2.1), "anim": "inspect"},
	"counter_a": {"pos": Vector3(1.8, 0, 2.3), "face": Vector3(1.8, 1.0, 2.95), "anim": "talk"},
	"counter_b": {"pos": Vector3(3.1, 0, 2.3), "face": Vector3(3.1, 1.0, 2.95), "anim": "idle"},
	"watch": {"pos": Vector3(-1.05, 0, -0.75), "face": Vector3(-2.3, 1.0, -1.7), "anim": "watch"},
	"watch2": {"pos": Vector3(-2.75, 0, -0.35), "face": Vector3(-2.3, 1.0, -1.7), "anim": "watch"},
	"bench": {"pos": Vector3(-3.75, 0, 1.75), "face": Vector3(-4.5, 0.9, 1.6), "anim": "inspect"},
	"centre": {"pos": Vector3(0.3, 0, 0.9), "face": Vector3(-1.0, 1.0, 0.0), "anim": "talk"},
	"door_in": {"pos": Vector3(-1.6, 0, 3.2), "face": Vector3(-1.6, 1.0, 0.0), "anim": "idle"},
	"street": {"pos": Vector3(-1.4, 0, 5.6), "face": Vector3(0.0, 1.0, 6.5), "anim": "idle"},
}

## Cast. look = Ember & Ash characters.json; loadout = slot -> item id.
## anchor: a fixed workplace (smith, hireling); others browse the shop.
static func cast() -> Array:
	return [
		{"id": "player", "name": "Brannoc Ironhand", "title": "Master smith, retired adventurer", "cls": "Smith",
			"race": "Human", "anchor": "anvil", "alt": "forge",
			"look": {"build": "heavy", "female": false, "skin": "#d9a87e", "hair": "bald_fringe", "hair_col": "#a8a094", "beard": "braided", "beard_col": "#c8c2b4", "armor": "apron", "shirt": "#cdbd9a", "cloak": null, "back": "none", "hand": "hammer", "extras": ["eyepatch", "scalp_scar"]},
			"loadout": {"armour": "apron_smith", "main": "smith_hammer", "off": "tongs"}},
		{"id": "tobin", "name": "Tobin Dunmore", "title": "Hired hand at the grindstone", "cls": "Hireling",
			"race": "Human", "anchor": "grind",
			"look": {"build": "average", "female": false, "skin": "#c48a66", "hair": "short", "hair_col": "#2a1e16", "beard": "stubble", "armor": "apron", "shirt": "#7a6a50", "cloak": null, "back": "none", "hand": "hammer", "extras": []},
			"loadout": {"armour": "apron_smith", "main": "blade_blank"}},
		{"id": "sigrun", "name": "Sigrun Halvard", "title": "Shield-maiden", "cls": "Fighter", "race": "Human",
			"look": {"build": "average", "female": true, "skin": "#e8c8a8", "hair": "ponytail", "hair_col": "#d8c088", "beard": "none", "armor": "plate", "shirt": "#6a7486", "cloak": "#7e2c30", "back": "shield", "hand": "sword", "extras": []},
			"loadout": {"armour": "plate_half", "main": "sword_steel", "back": "shield_kite", "cloak": "cloak"}},
		{"id": "mira", "name": "Mira Pell", "title": "Ranger, grocer's daughter", "cls": "Ranger", "race": "Human",
			"look": {"build": "slim", "female": true, "skin": "#e2b48e", "hair": "braid", "hair_col": "#8a4a24", "beard": "none", "armor": "leather", "shirt": "#5e6e4a", "cloak": "#4e6a44", "back": "quiver", "hand": "bow", "extras": []},
			"loadout": {"armour": "jerkin_leather", "main": "bow_hunting", "back": "quiver", "cloak": "cloak", "head": "hood_leather"}},
		{"id": "elowen", "name": "Elowen Vey", "title": "Wizard, curious about arcane metal", "cls": "Wizard", "race": "Elf",
			"look": {"build": "slim", "female": true, "skin": "#f0dcc8", "hair": "long", "hair_col": "#d8d0c0", "beard": "none", "armor": "robe", "shirt": "#3e4a6e", "cloak": "#2e3450", "back": "none", "hand": "staff", "extras": ["pointed_ears"]},
			"loadout": {"armour": "robe_scholar", "main": "staff_ashwood", "head": "hat_wizard"}},
		{"id": "borin", "name": "Borin Flintbeard", "title": "Miner and procurer", "cls": "Fighter", "race": "Dwarf",
			"look": {"build": "dwarf", "female": false, "skin": "#c99a76", "hair": "short", "hair_col": "#7a3e22", "beard": "long", "beard_col": "#8a4a28", "armor": "leather", "shirt": "#6e5a44", "cloak": null, "back": "pack", "hand": "pick", "extras": ["helmet_miner"]},
			"loadout": {"armour": "armor_studded", "main": "pick_miner", "back": "pack", "head": "helmet_miner"}},
		{"id": "varn", "name": "Varn Ashfang", "title": "Breaks axes for fun", "cls": "Barbarian", "race": "Half-orc",
			"look": {"build": "orc", "female": false, "skin": "#8a9a72", "hair": "mohawk", "hair_col": "#1e1a16", "beard": "none", "armor": "leather", "shirt": "#5a3a26", "cloak": null, "back": "none", "hand": "axe", "extras": ["tusks"]},
			"loadout": {"armour": "armor_hide", "main": "axe_great"}},
		{"id": "pip", "name": "Pip Underbough", "title": "Collector of stories", "cls": "Bard", "race": "Halfling",
			"look": {"build": "halfling", "female": false, "skin": "#e0b48e", "hair": "curly", "hair_col": "#6a3e1e", "beard": "none", "armor": "leather", "shirt": "#7e5a8a", "cloak": "#5a3e6a", "back": "lute", "hand": "dagger", "extras": []},
			"loadout": {"armour": "gambeson", "main": "dagger", "back": "lute", "cloak": "cloak"}},
	]


## Equipment catalogue. slot: head, armour, main, off, back, cloak.
## kind selects the Equipment recipe; mat the metal; rarity per Ember & Ash.
const ITEMS := {
	# weapons (items.json ids)
	"sword_iron": {"name": "Iron Longsword", "slot": "main", "kind": "longsword", "mat": "iron", "rarity": "common"},
	"sword_steel": {"name": "Steel Longsword", "slot": "main", "kind": "longsword", "mat": "steel", "rarity": "common"},
	"sword_mithril": {"name": "Mithril Runeblade", "slot": "main", "kind": "runeblade", "mat": "mithril", "rarity": "rare", "ench": "arcane"},
	"sword_emberwarden": {"name": "Emberwarden Longsword", "slot": "main", "kind": "emberblade", "mat": "steel", "rarity": "legendary", "ench": "fire"},
	# Pilot 002: one enchanted item per element (presentation-only ids)
	"sword_frostbite": {"name": "Frostbite Longsword (pilot)", "slot": "main", "kind": "longsword", "mat": "mithril", "rarity": "rare", "ench": "frost"},
	"axe_cinder": {"name": "Cinderbite Axe (pilot)", "slot": "main", "kind": "battle_axe", "mat": "steel", "rarity": "magic", "ench": "fire"},
	"hammer_storm": {"name": "Stormcaller Warhammer (pilot)", "slot": "main", "kind": "warhammer", "mat": "steel", "rarity": "rare", "ench": "lightning"},
	"dagger_venom": {"name": "Adder's Kiss (pilot)", "slot": "main", "kind": "dagger", "mat": "steel", "rarity": "magic", "ench": "poison"},
	"mace_dawn": {"name": "Dawnbringer Mace (pilot)", "slot": "main", "kind": "mace", "mat": "gold", "rarity": "rare", "ench": "holy"},
	"blade_hollow": {"name": "Hollow Oath (pilot)", "slot": "main", "kind": "shortsword", "mat": "adamantine", "rarity": "legendary", "ench": "cursed"},
	"sword_short": {"name": "Shortsword", "slot": "main", "kind": "shortsword", "mat": "steel", "rarity": "common"},
	"sword_great": {"name": "Steel Greatsword", "slot": "main", "kind": "greatsword", "mat": "steel", "rarity": "common"},
	"axe_hand": {"name": "Hand Axe", "slot": "main", "kind": "hand_axe", "mat": "iron", "rarity": "common"},
	"axe_battle": {"name": "Steel Battle Axe", "slot": "main", "kind": "battle_axe", "mat": "steel", "rarity": "magic"},
	"axe_great": {"name": "Steel Great Axe", "slot": "main", "kind": "great_axe", "mat": "steel", "rarity": "common"},
	"mace_flanged": {"name": "Flanged Mace", "slot": "main", "kind": "mace", "mat": "iron", "rarity": "common"},
	"hammer_war": {"name": "Steel Warhammer", "slot": "main", "kind": "warhammer", "mat": "steel", "rarity": "magic"},
	"dagger": {"name": "Dagger", "slot": "main", "kind": "dagger", "mat": "steel", "rarity": "common"},
	"bow_hunting": {"name": "Hunting Bow", "slot": "main", "kind": "bow", "mat": "wood", "rarity": "common", "hand": "l"},
	"staff_ashwood": {"name": "Ashwood Staff (pilot)", "slot": "main", "kind": "staff", "mat": "wood", "rarity": "magic", "hand": "l", "ench": "arcane"},
	"pick_miner": {"name": "Miner's Pick (pilot)", "slot": "main", "kind": "pick", "mat": "iron", "rarity": "common"},
	"smith_hammer": {"name": "Brannoc's Hammer (pilot)", "slot": "main", "kind": "smith_hammer", "mat": "iron", "rarity": "unique"},
	"blade_blank": {"name": "Unfinished blade (pilot)", "slot": "main", "kind": "blank", "mat": "steel", "rarity": "common"},
	# off hand
	"tongs": {"name": "Tongs with hot bar (pilot)", "slot": "off", "kind": "tongs", "mat": "iron", "rarity": "common"},
	"shield_round": {"name": "Round Shield", "slot": "off", "kind": "round_shield", "mat": "iron", "rarity": "common"},
	"shield_kite": {"name": "Kite Shield", "slot": "off", "kind": "kite_shield", "mat": "steel", "rarity": "common"},
	"shield_buckler": {"name": "Buckler", "slot": "off", "kind": "buckler", "mat": "steel", "rarity": "common"},
	"shield_tower": {"name": "Steel Tower Shield", "slot": "off", "kind": "tower_shield", "mat": "steel", "rarity": "magic"},
	# heads
	"helm_iron": {"name": "Iron Helm", "slot": "head", "kind": "nasal_helm", "mat": "iron", "rarity": "common"},
	"helm_brinecap": {"name": "Brine-Cap Helm", "slot": "head", "kind": "kettle_hat", "mat": "steel", "rarity": "magic"},
	"helm_great": {"name": "Steel Barbute (pilot)", "slot": "head", "kind": "barbute", "mat": "steel", "rarity": "rare"},
	"hood_leather": {"name": "Leather Hood", "slot": "head", "kind": "hood", "mat": "leather", "rarity": "common"},
	"hood_wool": {"name": "Felted Hood", "slot": "head", "kind": "hood", "mat": "cloth", "rarity": "common"},
	"hat_wizard": {"name": "Wizard's Hat (pilot)", "slot": "head", "kind": "wizard_hat", "mat": "cloth", "rarity": "magic"},
	"helmet_miner": {"name": "Miner's Helmet (pilot)", "slot": "head", "kind": "miner_helm", "mat": "brass", "rarity": "common"},
	# body
	"apron_smith": {"name": "Smith's Apron (pilot)", "slot": "armour", "kind": "apron", "mat": "leather", "rarity": "common"},
	"tunic_linen": {"name": "Linen Tunic", "slot": "armour", "kind": "tunic", "mat": "cloth", "rarity": "common"},
	"gambeson": {"name": "Quilted Gambeson", "slot": "armour", "kind": "gambeson", "mat": "cloth", "rarity": "common"},
	"jerkin_leather": {"name": "Leather Jerkin", "slot": "armour", "kind": "jerkin", "mat": "leather", "rarity": "common"},
	"armor_studded": {"name": "Studded Leather", "slot": "armour", "kind": "studded", "mat": "leather", "rarity": "common"},
	"armor_hide": {"name": "Hide Armour", "slot": "armour", "kind": "hide", "mat": "leather", "rarity": "common"},
	"chainmail": {"name": "Chain Hauberk", "slot": "armour", "kind": "chainmail", "mat": "steel", "rarity": "common"},
	"cuirass_steel": {"name": "Steel Cuirass", "slot": "armour", "kind": "cuirass", "mat": "steel", "rarity": "common"},
	"plate_half": {"name": "Steel Half-Plate", "slot": "armour", "kind": "half_plate", "mat": "steel", "rarity": "magic"},
	"plate_full": {"name": "Full Plate Harness", "slot": "armour", "kind": "full_plate", "mat": "steel", "rarity": "rare"},
	"robe_scholar": {"name": "Scholar's Robe", "slot": "armour", "kind": "robe", "mat": "cloth", "rarity": "common"},
	# back
	"spear": {"name": "Ash Spear (pilot)", "slot": "main", "kind": "spear", "mat": "iron", "rarity": "common"},
	"quiver": {"name": "Quiver (pilot)", "slot": "back", "kind": "quiver", "mat": "leather", "rarity": "common"},
	"pack": {"name": "Travel Pack (pilot)", "slot": "back", "kind": "pack", "mat": "leather", "rarity": "common"},
	"lute": {"name": "Lute (pilot)", "slot": "back", "kind": "lute", "mat": "wood", "rarity": "common"},
	# cloak (colour from the character's look)
	"cloak": {"name": "Travelling Cloak", "slot": "cloak", "kind": "cloak", "mat": "cloth", "rarity": "common"},
}

## Walkable-area obstacles per furniture type (local footprint, metres).
const FOOT := {
	"forge": Vector2(2.4, 1.3), "bellows": Vector2(0.8, 1.2), "anvil": Vector2(0.75, 0.6), "quench_trough": Vector2(1.2, 0.6),
	"coal_bin": Vector2(1.0, 0.7), "firewood": Vector2(0.9, 0.8), "grindstone": Vector2(0.7, 0.9), "bucket": Vector2(0.35, 0.35),
	"ingot_stack": Vector2(0.4, 0.4), "workbench": Vector2(2.3, 0.8), "stool": Vector2(0.4, 0.4), "barrel": Vector2(0.62, 0.62),
	"crate": Vector2(0.6, 0.6), "sacks": Vector2(1.3, 0.5), "weapon_rack": Vector2(1.9, 0.45), "armor_stand": Vector2(0.6, 0.6),
	"display_table": Vector2(1.75, 0.9), "weapon_barrel": Vector2(0.65, 0.65), "shield_rack": Vector2(0.8, 1.4), "counter": Vector2(2.35, 0.7),
	"street_lamp": Vector2(0.4, 0.4),
}

const SLOTS := ["head", "armour", "main", "off", "back", "cloak"]
const SLOT_NAMES := {"head": "Head", "armour": "Body", "main": "Main hand", "off": "Off hand", "back": "Back", "cloak": "Cloak"}


static func items_for_slot(slot: String) -> Array:
	var out := [""]
	for id in ITEMS:
		var s: String = ITEMS[id]["slot"]
		if s == slot or (slot == "back" and s == "off" and ITEMS[id]["kind"].ends_with("shield")):
			if not (id in ["smith_hammer", "blade_blank", "tongs"]):
				out.append(id)
	return out
