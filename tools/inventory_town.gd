extends SceneTree
## Writes the district and building inventory (docs/TOWN_INVENTORY.md body)
## straight from TownData / UnderforgeData, so the document matches the build.
##   godot --headless --path . -s tools/inventory_town.gd -- --out=docs/TOWN_INVENTORY.generated.md

func _init() -> void:
	var out := "res://docs/TOWN_INVENTORY.generated.md"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var L := []
	var all := TownData.buildings()
	var n_acc := 0
	var n_priv := 0
	for did in TownData.ORDER:
		var D: Dictionary = TownData.DISTRICTS[did]
		L.append("### %s (`%s`)\n" % [D["name"], did])
		L.append("%s. Diorama %d × %d m, cell %s.\n" % [D["sub"], int(TownData.S), int(TownData.S), str(D["cell"])])
		L.append("| Establishment | Id | Role | Keeper | Storeys | Floors (interior template) |")
		L.append("|---|---|---|---|---|---|")
		var priv := 0
		for b in all:
			if b["district"] != did:
				continue
			if not TownData.accessible(b):
				priv += 1
				continue
			n_acc += 1
			var fl := []
			for f in b["floors"]:
				fl.append("%s (`%s`)" % [f["name"], f["tpl"]])
			L.append("| %s | `%s` | %s | %s | %d | %s |" % [b["name"], b["id"], b.get("role", ""), b.get("keeper", ""), (b["spec"]["storeys"] as Array).size(), "; ".join(fl)])
		n_priv += priv
		var named := []
		for e in TownData.props(did):
			if e.has("name") and not (e["name"] in named):
				named.append(e["name"])
		L.append("\nPrivate houses (exterior only): %d. Named outdoor places: %s.\n" % [priv, ", ".join(named) if not named.is_empty() else "none"])
	L.append("**Totals:** %d functional establishments with furnished interiors, %d private houses (exterior only).\n" % [n_acc, n_priv])
	L.append("### The Underforge (separate diorama, below Ironhand Lane)\n")
	L.append("| Room | Purpose (working model) |")
	L.append("|---|---|")
	for r in UnderforgeData.ROOMS:
		L.append("| %s | %s |" % [r["name"], r["blurb"]])
	L.append("\nHolding cells: %d (fixed capacity). The enclosed furnace stands beneath the smithy's forge at world %s; the sealed door is at %s; the passage starts under the pond thicket at %s.\n" % [
		TownWorld.CELLS, str(UnderforgeData.forge_xz()), str(UnderforgeData.seal_xz()), str(TownData.HIDDEN_ENTRANCE)])
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(L))
	f.close()
	printerr("wrote ", out)
	quit()
