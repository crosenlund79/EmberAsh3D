# Ember & Ash: design reconciliation

**Date:** 8 December 2026
**Baseline:** [`GAME_DESIGN.md`](GAME_DESIGN.md) (Game Design Constitution v0.2; this review was written against v0.1, and the rows changed by Operation 003 are marked)
**Scope:** documentation and design reconciliation only. No gameplay was changed.

This document compares the new constitution with:

- the existing EmberAsh3D documentation and code;
- the legacy Ember & Ash in `crosenlund79/DNDBlacksmith`, which is read-only.

It sorts what exists, what can be reused, what is agreed, what is only proposed, what is still open, and what is now obsolete. It is a review, not design authority. Where it disagrees with the constitution, the constitution wins.

The legacy repository was not modified. Its own documents still call the legacy canonical vision authoritative. **That authority now applies only to DNDBlacksmith as a historical project; for Ember & Ash development the constitution governs.**

## 1. Sources reviewed

**EmberAsh3D** (commit `82b3aaf`):

- `README.md`
- `docs/ASSESSMENT.md` (Pilot 001)
- `docs/PILOT_002.md`
- `docs/ASSET_LICENSING.md`
- `screenshots/*/README.md`
- the `src/` tree

**DNDBlacksmith** (read-only, `2e854af`, "Merge Run 0.1"; latest published release build-0.14.6):

- `CLAUDE.md`
- `docs/EMBER_ASH_CANONICAL_VISION.md` (Design Baseline 1.2), the roadmap and decision registers, and `docs/EMBER_ASH_CURRENT_STATUS.md`
- an inventory of `game/scripts/systems/`, `game/data/` and `game/tests/`, from reading the code. The legacy tests were not run.

## 2. Contradictions with the new direction

### 2.1 In EmberAsh3D documentation and pilot content

| # | Where | What it says or does | Conflict with the constitution | Resolution in this commit |
|---|---|---|---|---|
| C1 | `ASSESSMENT.md` §12 | Recommends keeping stylized Direction A alive as a comparison, and proposes "Pilot 002-A" with a licensed character pack | §10: detailed voxels are **selected**; the stylized 3D pilot "felt too toy-like" | Marked superseded in `ASSESSMENT.md`. Direction A code stays only as a historical comparison. |
| C2 | `README.md`, `ASSESSMENT.md`, `PILOT_002.md` | Treat DNDBlacksmith as "the game" and EmberAsh3D as a side pilot that "does not authorise converting Ember & Ash" | §11 and the header: EmberAsh3D is the **active development repository**. The ban on full migration without authorization still holds. | README reframed; pilot docs marked historical. |
| C3 | `ASSESSMENT.md` §1.3, §8; `PILOT_002.md` §10.5 | Legacy `scripts/systems/*` would "survive unchanged", with "gameplay staying in Ember & Ash's own systems" | §11: inspect compatible legacy systems before porting; "do not blindly copy obsolete assumptions from the previous heroic premise". Several systems need adapting (§3 below). | Marked superseded. Port strategy listed as open (Roadmap, Track M). |
| C4 | `ASSESSMENT.md` §1.1, legacy decision HA-001 | UI identity fixed at 80% Ink & Parchment / 20% Gothic Noir. Gothic Noir "only seasons" night and magic, and the village is "never horror-dark". | §10: Ink & Parchment / Gothic Noir is "a compatible direction to explore", not fixed. Night must be "genuinely dark". The necromancer form and the Underforge need menace (without being cartoonish). The warm, readable daytime part of HA-001 is still compatible. | Marked as no longer a fixed rule. Re-examination added to the roadmap backlog. |
| C5 | Pilot 002 village (`src/village/village_data.gd`, `village_sim.gd`, HUD text) | Invented village "Ashford" with tavern, miller, weaver, reeve, chandler, barn and cooper. Invented cast: watch, priest, hedge-wizard, hooded stranger. A smithy with no sealed door, no pond, no tunnel and no Underforge. | §10: purposeful buildings from the legacy town (shops, inn, card house, a separate brothel, docks, animal handlers), reconciled first. §4: the smithy has a sealed door and a pond tunnel. | **Superseded by Operation 003:** the main scene is now the market town built from legacy venues (`TOWN_INVENTORY.md`), with the sealed door, the pond passage and the Underforge. The Pilot 002 village remains only as a historical pilot (`--pilot002`); "Ashford" and its cast are not canon. |
| C6 | Pilot 002 magic (`equipment.gd`, `aura.gd`, relics) | Seven fixed elements (fire, frost, lightning, poison, holy, cursed, arcane). Named relics such as the dawn mace and the hollow blade. | §6: essence categories, compatibility and imbuement are **open decisions**. Auras should express an item's actual properties. | The element set is recorded as illustrative only. |
| C7 | Pilot 002 aura lights | Every enchanted item within 34 m gets its own shadowless point light | §10: "avoid making every enchanted item a costly dynamic light" | Measured as negligible, but on a software renderer only. A per-scene light budget should be checked on a GPU (Roadmap V1). |
| C8 | Pilot 002 diorama | One rectangular block (46 × 44 m). Larger settlements are copies of that block. | §10: "composed, potentially adjacent **square** dioramas" | **Resolved in Operation 003** (four square 48 m districts). |
| C9 | Pilot 002 LOD and interiors | Distant people are a rest-pose mesh that glides. Interior floors may Z-fight. | §10 records both as owner playtest observations | **Fixed in Operation 003** (causes found and fixed; `IMPLEMENTATION_STATUS.md` §3). |

### 2.2 In the legacy design (DNDBlacksmith canonical vision 1.2 and its code)

| # | Legacy position | Constitution position | Classification |
|---|---|---|---|
| L1 | "Forge something that matters." The player's influence comes through craft, trade, advice and relationships. There is no objective, and "ignoring the crisis is legitimate". | Covert undead necro-smith. The objective is to **overthrow Order and install Chaos** (§1, §2 Victory). | **Obsolete premise** |
| L2 | The smith is a human, the "retired adventurer" Brannoc Ironhand | An undead necromancer masquerading as a human smith, with two forms (§1, §3) | **Resolved in v0.2:** Brannoc Ironhand stays the public human identity; the retired-adventurer history is not carried over by default. |
| L3 | Two civilizations, a preventable war, no forced allegiance, no inevitable final-war questline (CV §1.2, §10, D15) | Order versus Chaos. A small set of nemeses (Sovereign, High Inquisitor, Lord Commander, Archmage, Champion) as a working framework (§9) | **Obsolete.** The legacy roadmap phases 7–10 and gates H and I are superseded. |
| L4 | "Not a combat hero, military commander, political ruler." No militia tactics. | Still not an army or tactics game; confrontations are delegated to undead parties (§7, §13). The player may personally confront specific mythical monsters (§8). | **Compatible in spirit.** The §8 exception is new and limited. |
| L5 | The Reliquary: "a workshop with a conscience"; "A sword was forged to be wielded" | The player exploits humans and monsters for power (§6) | **Tension.** The Reliquary is not in the constitution. Keep it as legacy design only, needing re-approval. |
| L6 | Magic comes from specialists (runesmith, arcanist, alchemist) and runestone sockets | Magic comes from **essence extracted from captives** and is applied in the Underforge (§6) | **Needs reconciliation** (design agenda D3). The legacy runestone and affix machinery is reusable; its source of magic is not. |
| L7 | Velvet Lantern rooms are upstairs in the Tipsy Wyvern (the inn) | "The inn and brothel are distinct establishments" (§10) | **Resolved in v0.2 / Operation 003:** two separate brothels, neither in the inn: The Velvet Lantern (discreet, nobles) on Lantern Row and The Gull's Nest (townsfolk and sailors) on the harbour. The Róisín romance chain stays unresolved (§11 v0.2) and is not built. |
| L8 | Hales' Menagerie sells creatures from a village cottage | Animal handlers "naturally located" at the docks (§10) | **Resolved in Operation 003 (presentation):** Hales' Menagerie stands on the harbour, with paddock and pens on the quay. |
| L9 | One village-wide reputation number | Separate public respect, fear of the dark persona, suspicion, and the realm's sense of undead threat (§3) | **Needs extension.** The single number is insufficient. |
| L10 | NPC daily positions come from `world.gd` (the rendering layer, `spot_for`) and venue hours | "Simulation state must remain independent of visibility" (§10) | **Technical conflict.** Routines must move into the simulation before the voxel world relies on them. |
| L11 | Roughly three human field hirelings | Persistent **undead** parties, about six members as the working target (§7) | Foundation reusable; premise changed |
| L12 | Godot 4.3, 2D, GL Compatibility; sprite generators; `template_*` PNG override contract | Godot 4.7 detailed voxels | **The rendering layer is obsolete.** The data and logic layers are mostly reusable. |
| L13 | Legacy save versions 0.11–0.14, with migrations | A premise change of this size probably breaks save continuity | **Open decision** (save policy) |

## 3. Legacy systems: reuse classification

All entries are **Legacy only**: they are implemented in DNDBlacksmith and none is ported. The verdicts are recommendations, not approval to port.

### Compatible: preserve the concept, port when authorized

| System | Legacy files (under `game/`) | Why it fits | Maturity |
|---|---|---|---|
| Item identity: uid registry, provenance, maker's marks, owner chain, Lore links, Unique one-of-one, Epic recognition | `scripts/systems/items.gd`, `item_registry.gd`, `provenance.gd`, `uniques.gd`, `lore.gd`, `recognition.gd`, `item_story.gd` | §6 explicitly preserves identity, maker's mark, provenance and history | Working; tested (`t_identity`, `t_provenance`) |
| Crafting: operations at physical stations, precision checks, weighted dice, five disciplines plus tailoring, skill tree, fatigue, minigames | `crafting.gd`, `dice.gd`, `skills.gd`, `skilltree.gd`, `vitality.gd`, `scripts/ui/minigames/`, `data/recipes.json` (95 recipes) | §2 Craftsmanship; §6 "preserve meaningful crafting depth" | Working; tested |
| Rarity and affixes, sockets, refinement, rework, upgrade and reforge that keep identity | `items.gd`, `refinement.gd`, `Crafting.socket` | §6 says these are "a useful foundation" (working model). Imbuement will replace the source of magic. | Working; tested |
| Economy with real payers, shop, repairs, commissions, contracts, Project Bench, pawnbroker, caravan, harbour, rival smith | `shop.gd`, `payments.gd`, `trade.gd`, `commerce.gd`, `contracts.gd`, `venues.gd` | §5 civilization as the economic base; §2 Conservation (no money from nowhere) | Working; tested |
| Living adventurers: goals, bonds, retirement, newcomers, companies, autonomous purchases, durability | `adventurers.gd`, `living.gd`, `companies.gd`, `companions.gd`, `data/characters.json` | §5.1 human adventurers in the Circle of Life; §9 the Champion may emerge from them | Working; tested (90-day soak) |
| Expedition resolution: parties, regions, round-by-round fights, death and missing members | `expeditions.gd`, `data/expeditions.json` | §7 working model: share resolution rules between human and undead parties | Working; tested |
| World sites: threat, resource depletion and regrowth, bosses that stay dead, lost gear | `world_sites.gd`, `regions.gd`, `loot.gd` | §5.3 conservation and monster ecology (working model) | Working |
| Simulation ticks independent of the player; headless soaks | `sim.gd`, `tests/soak.gd` | §5.3 and §10: the world continues when not rendered | Working; tested |
| Save system: slots, atomic writes, migrations | `autoload/saves.gd`, `save_migrations.gd` | Technique reusable; legacy save continuity is open (L13) | Working; tested |
| Apprentices, workshop specialists, Steward Mode | `apprentices.gd`, `steward.gd` | The public smithy runs as a legitimate business (§1, §4). Steward Mode is compatible but **not reaffirmed** by the constitution. | Working; tested |
| NPC familiarity, affection, memory, family ripple, rumours | `social.gd`, `talk.gd`, `personality.gd` | A foundation for per-NPC observations and beliefs (§3 working model) | Partial to working |
| Ironfront card game at Barnaby's | `ironfront.gd`, `data/ironfront.json` | §10 names a "card-playing establishment". There is no gambling in it. | Working; tested |
| Town venues: Ironhand Forge, Tipsy Wyvern, Pell's Provisions, Fennimore's Simples, Harbour, Brask Caravan, Three Brass Balls, Salt Anvil, Hales' Menagerie, Barnaby's, Notice Board, Chapel of the Dawn | `data/layout.json`, `venues.gd` | §10: bring across purposeful legacy buildings. The inventory still needs reconciling (L7, L8). | Working (2D) |
| Ink & Parchment UI kit, fonts, palette | `scripts/ui/uikit.gd`, `ink_icons.gd`, `assets/fonts` | §10 compatible direction. Fonts and palette are already reused here. | Working |

### Compatible, but needs adaptation before reuse

- **Reputation (L9):** one number. It needs to split into respect, fear, suspicion and realm threat.
- **NPC routines (L10):** they live in the rendering layer and must move into the simulation.
- **Field hirelings (L11):** human and capped at about three. Undead parties are a design agenda item (D2).
- **Specialist magic and runestones (L6):** the source of magic changes to essence.
- **Velvet Lantern (L7):** must become a separate establishment. The Róisín romance chain is an existing social mechanic; constitution §10 says not to add new social mechanics automatically. Whether to keep it is open.
- **`chronicle.gd` versus `lore.gd`:** two overlapping history feeds, a known legacy inconsistency. One should be the single source of truth.

### Obsolete for Ember & Ash

- The heroic and neutral premise, and "the smith need not become its hero" as the end state (L1).
- The two-civilization conflict and the related roadmap phases 7–10 and gates H–J as written (L3).
- The human retired-adventurer identity of the smith (L2).
- The 2D world view, sprite generators for world art, the `template_*` PNG override contract for world sprites, and the GL Compatibility renderer (L12).
- The legacy canonical vision's authority over Ember & Ash development. It remains authoritative for the legacy project's history only.

## 4. Existing implemented systems in EmberAsh3D

See [`IMPLEMENTATION_STATUS.md`](IMPLEMENTATION_STATUS.md). In short:

- **Implemented, pilot scope only:** the voxel rendering and presentation layer:
  - recipe-to-voxel baking with a cache;
  - measured LOD;
  - overview and street tiers;
  - single-building interior reveal with Esc to deselect;
  - culling of interior lights and shadows;
  - dark night with warm light pools;
  - element auras;
  - the diorama framing with UI in the deadspace;
  - the benchmark and capture tools.
- **No gameplay systems.** The villager "life" is presentation-only, although it already obeys the rule that the simulation does not depend on visibility.

## 5. Approved design direction (summary)

The constitution's "agreed direction" items. These may be relied on but **not implemented without a commissioned milestone**:

- **Identity:** a covert undead necro-smith; the objective is to overthrow Order and install Chaos (§1).
- **Pillars:** the eleven pillars in §2, including Conservation and Recoverable failure.
- **Two forms:** a public smith and a dark persona. Transformations can be witnessed. Respect, fear and suspicion are separate (§3).
- **Underground:** a public smithy with an orange forge. Below it, an Underforge with a purple enclosed furnace, a dungeon with bound captives, a sealed door from the smithy, and a hidden pond-side tunnel (§4).
- **Circle of Life:** interconnected populations, traceable origins, no respawning to serve the player, the world continuing unrendered (§5).
- **Crafting:** physical craft plus extracted magic, with item identity preserved (§6).
- **Delegated confrontations:** by undead adventuring parties, not armies. A nemesis can be challenged at any time, and failure is recoverable (§7).
- **Mythical powers:** kept by the player personally, in limited personal encounters (§8).
- **Nemeses:** concrete targets, with Order responding to events (§9).
- **Visual direction:** detailed voxels; dioramas; overview shows exteriors only; only the selected building's interior; measured LOD; a genuinely dark night; orange versus purple (§10).
- **Process:** EmberAsh3D is the active repository; the reference repositories are read-only; no migration without authorization (§11).
- **Exclusions:** no RTS, army, tactical or heroic action RPG (§13).

## 6. Proposed mechanics (working models: usable for analysis, not locked)

- Per-NPC observations, rumours and beliefs, summarized by a town-level suspicion indicator. A separate realm-wide undead-threat perception (§3).
- Organic adventurer recruitment from the townsfolk. Regional statistics for common creatures and individual identities for exceptional ones. Institutions replace lost role-holders. The world reacts to overhunting (§5.3).
- A source's intrinsic capabilities kept separate from temporary equipment bonuses. Provenance from source to extracted property to enchanted item (§6).
- Shared expedition rules for human and undead parties. Optional observed voxel-diorama combat (§7).
- Mythical powers that boost enchantment capacity, support hirelings or counter supernatural defenses (§8).
- A nemesis as a position held by a replaceable individual. Dossiers of what is actually known. The Champion emerging from the adventurer population (§9).
- The five working nemesis roles. Their titles and designs are not locked (§9).
- About six members in an elite party, as a working target (§7).
- **Proposals, not mechanics:**
  - raising a former captive as an undead hireling (§6);
  - the candidate vertical slice (§12).

## 7. Unresolved design decisions (do not implement)

| Area | Open questions | Constitution |
|---|---|---|
| Secrecy | Transformation controls; where and when; evidence spread; suspicion decay; consequences of discovery; recovery; whether exposure can end the campaign. Darkness mode is **not** assumed to be night-only. | §3 |
| Underforge | Dungeon layout, cell capacity, ritual stations, unlock progression | §4 |
| Population lifecycle | Births, aging, immigration, recruitment, retirement, death, succession, replenishment, timescale, caps, economic flows, safeguards against runaway growth or stagnation | §5.3 |
| Essence | Categories, quantities, storage, ritual duration and cost, depletion, compatibility, imbuement limits, extraction consequences, the fate of captives, how much the player knows beforehand | §6 |
| Hirelings and expeditions | Origins, costs, undead types, classes, party caps, concurrent expeditions, recovery, death, equipment recovery, information channels, resolution maths, player participation | §7 |
| Mythical powers | Which creatures, what powers, acquisition conditions, permanence, the form of personal encounters | §8 |
| Victory | Per-pillar conditions, institution versus individual, succession, whether a pillar can recover, the world after Chaos | §9 |
| Town | Building inventory, names, interiors, district map, docks layout | §10 |
| Engineering (from this review) | Port versus rewrite of legacy systems; legacy save policy; whether the name Brannoc is kept; the future of Steward Mode, the Reliquary, heir restoration and the Róisín romance under the new premise | §11, this doc §2–§3 |

## 8. Obsolete assumptions, in one list

1. The player is a heroic or neutral human smith whose influence is indirect and who has no overarching objective.
2. Two civilizations and a preventable war form the campaign arc.
3. Stylized 3D remains a live visual option.
4. Gothic Noir must never become dark or menacing beyond seasoning.
5. Legacy gameplay systems can be carried over unchanged.
6. EmberAsh3D is only a visual pilot repository.
7. The inn and the brothel can share a building.
8. One reputation number describes how the world sees the smith.
9. NPC routines may be decided by the rendering layer.

## 9. Important dependencies

```text
Population lifecycle (D1)
  ├─> Undead creation and recruitment (D2)
  │     └─> Essence and magic (D3) ─┐
  ├─> Secrecy (D6)                  ├─> Expedition resolution (D4) ─> Nemeses and victory (D5)
  └─────────────────────────────────┘
Port strategy and save policy (M1) ─> state model and event bus (M2) ─> item identity port (M3)
Underforge visual study (V6) and GPU profiling (V1): independent of D1–D6
Candidate vertical slice: needs D2, D3, D4, part of D1 and D6, M1–M3, and V6
```

Technical prerequisites that come before any ported gameplay:

- **One serialisable world state** that rendering only observes. NPC routines must move out of the view layer (L10).
- **An engine upgrade path** from Godot 4.3 to 4.7 for any ported logic. It is mostly pure GDScript over dictionaries, so the risk is low, but it is not verified.
- **Real-GPU performance figures** (V1) before scaling up the town or population.

## 10. Questions for the owner

1. Should legacy designs not mentioned in the constitution be kept, adapted or dropped? These are:
   - Steward Mode;
   - the Reliquary;
   - heir restoration;
   - the Róisín romance;
   - the Ironfront card game as the card house's content.
2. Should the legacy save line be continued, or is there a clean break?
3. Port strategy: port the legacy logic systems to Godot 4.7, or rewrite them against the new premise using the legacy code as reference?
4. Is the protagonist still Brannoc Ironhand (now a disguise), or a new character?
5. Which first milestone: a design-agenda paper (D1), a visual track item (V1, V2 or V6), or the migration foundations (Track M)?
