# EMBER & ASH

## Game Design Constitution

**Version:** 0.2 — 8 December 2026  
**Status:** Foundational design baseline; evolving, not a feature-complete specification  
**Active development repository:** `crosenlund79/EmberAsh3D` (the future canonical game)  
**Legacy reference repository:** `crosenlund79/DNDBlacksmith` (read-only)

> Forge their weapons. Harvest their power. Inherit their world.

## 0. How to use this document

This document defines the game we intend to make. It supersedes the original heroic campaign premise wherever that premise conflicts with the new direction, but does not invalidate compatible existing systems. It is the authoritative design baseline for future planning and development, once adopted by the project owner. It is not authorization to implement all of the features described here at once.

- **Agreed direction:** Requirements and design principles accepted in the design discussion. Preserve these unless the project owner explicitly approves a change.
- **Working model:** A proposed way of satisfying the agreed direction, useful for analysis and prototypes but subject to refinement.
- **Open decision:** Not yet settled. Do not silently convert it into a production requirement.

Before each milestone, read this document, the current repository instructions and relevant implementation notes. Compare the requested scope with the constitution; report conflicts before implementing them. Only implement the explicitly authorized milestone. Do not add entirely new features or revise fundamental design decisions without approval. Update this document when the owner approves a design change; record the reason in the decision history. Keep implementation status and backlog in separate documents. If a design feature is not implemented, say so. Do not infer completion from its inclusion here.

## 1. Identity and premise — agreed direction

Ember & Ash is a dark medieval fantasy blacksmithing, living-world simulation and covert adventuring-party management game. The player is an undead necromancer masquerading as a human blacksmith: a respected craftsman in public and a feared figure of darkness in secret.

The player builds a legitimate business, makes and sells equipment, cultivates relationships, and participates in the human economy. In parallel, the player grows a covert undead operation, acquires supernatural essence, enchants equipment, recruits and equips undead hirelings, and dispatches parties against the powers that uphold Order.

The ultimate ambition is to overthrow Order and establish Chaos. This replaces the previous heroic goal of helping the world survive. It does not mean indiscriminately destroying the world: the human economy, population, adventuring culture and material supply are valuable foundations of the player's growth. The player benefits from prosperity while secretly seeking to overturn the structures that sustain it.

**The central contradiction:** the better the player becomes at supplying the heroes of civilization, the more capable those heroes may become of opposing the player's hidden ambitions.

**Brannoc Ironhand** remains the protagonist's public human identity: a friendly, slightly older, bearded blacksmith, approachable and trustworthy. His retired-adventurer history from the legacy game is not carried over by default.

The title remains **Ember & Ash**. Ember represents the warm public forge, craftsmanship and living civilization. Ash represents death, necromancy and the covert ambition beneath it.

## 2. Non-negotiable design pillars — agreed direction

| Pillar | Implication |
|---|---|
| Craftsmanship | Blacksmithing remains central, not a side activity funding an unrelated strategy game. |
| Dual identity | The respected smith and feared undead figure are the same player, but the world does not automatically know this. |
| Secrecy | Observation, suspicion and knowledge have believable causes and consequences. |
| Living world | Characters and institutions develop independently of the player. |
| Causality | Resources, knowledge, magical power and significant items have traceable origins. |
| Delegation | Undead adventuring parties, not player-controlled armies, carry out the main confrontations. |
| Preparation | Equipment, complementary abilities, experience and intelligence matter more than combat reflexes. |
| Freedom | Nemeses may be challenged at any time; difficulty comes from the world, not artificial level gates. |
| Recoverable failure | Failed expeditions cost resources, equipment and individuals, but do not inherently end the campaign. |
| Conservation | No infinite essence, equipment or economic duplication loops. |
| Victory | Overthrow Order and install Chaos. |

## 3. The two forms and secrecy — agreed direction

- **Smith / cozy mode:** Human-looking public identity. Run the forge, trade, fulfill commissions, interact with townsfolk and build respect.
- **Necromancer / darkness mode:** True undead form. Conduct forbidden rituals, manage the hidden operation and command undead followers. Its appearance and reputation should convey menace without becoming cartoonish.
- Townsfolk can witness a transformation; doing so raises suspicion. The player must manage the risk of exposure.
- Public respect and fear of the dark persona are distinct reputations. Neither is identical to suspicion.
- The necro-smith is the only indispensable character. Other characters should be persistent, with lives and histories, but not permanently protected from loss or replacement.

**Working model:** Each NPC holds individual observations, rumours and beliefs. A town-level suspicion indicator summarizes the risk of discovery rather than giving every citizen omniscient knowledge. Separately track the realm's perception of the general undead threat. Order can fear undead attacks while continuing to trust the public blacksmith.

**Agreed direction (v0.2): opposing inner voices.** In human form the player hears the necromancer's inner voice; in undead form the player hears Brannoc's inner voice. For example, trying to enter an inaccessible private home in human form might prompt: *"Commoners... utterly beneath my stature."* The exact narrative relationship between the two personalities, and their backstories, remain open.

**Open decisions:** Exact transformation controls, where/when changes are possible, how evidence spreads, decay of suspicion, consequences of discovery, recovery options and whether exposure can cause a final loss. Do not assume darkness mode is restricted to nighttime.

## 4. The smithy and the Underforge — agreed direction

The public smithy is a normal, welcoming, functional establishment with a warm orange forge. Beneath it lies the secret dungeon and Underforge.

- **The public smithy is deliberately modest (v0.2).** It holds a traditional forge, an anvil and essential equipment, a customer area, storage and personal clutter, with Brannoc's private quarters upstairs. It leaves room for sensible later changes. It does not need every specialist workstation of the legacy design: much of the meaningful power progression will come from the Underforge.
- **The Underforge is an ancient occult sanctuary** that predates the public smithy and has been converted into a working necromantic workshop.

- A permanently blocked/locked door in the public smithy leads toward the underground area. It was sealed long ago to prevent access. A magical seal should be visible from the dungeon side. This is not the routine entrance.
- The actual hidden entrance is a tunnel dug near the small pond, concealed by shrubbery. It leads underground to the dungeon beneath the smithy.
- A glowing, enclosed purple furnace sits directly underneath the public forge. It is the visual and functional anchor of forbidden craftsmanship.
- Magically bound human and monster captives are held in the dungeon. Necromantic rituals extract properties from them; the Underforge uses these to imbue equipment.
- **The dungeon has exactly four holding cells (v0.2).** This is an intentional gameplay capacity constraint, not only an architectural detail: the player will have to decide what to do about occupied cells when particularly valuable captives become available. Prisoner-management rules remain open.
- **A modest initial undead accommodation** lies beneath the smithy. The operation is expected to outgrow it and may later expand into an external stronghold; that stronghold is a future possibility, not an approved feature. Keep the underground modular so it can grow without major reconstruction.
- Preserve the contrast: warm, lived-in public workshop above; restrained, ominous underground stonework and purple light below.

```text
                  PUBLIC SMITHY
              [Normal orange forge]       [Sealed door]
                        |                        X
  Ground ---------------------------------------------------
                        |                        X magical seal
              [Enclosed purple furnace]   [Dungeon / cells]
                      UNDERFORGE                 |
                                          Hidden tunnel ---> Pond / shrubs
```

The sketch expresses relationships, not a finalized floor plan. Interior reveal, underground access and hidden UI must not compromise the secret in the simulation. The exact dungeon layout, ritual stations, the use of the undead accommodation and unlock progression remain open. The cell count is fixed at four (above).

## 5. The Circle of Life — agreed direction and working model

The world ecosystem is the backbone of the game, not a collection of unrelated feature loops. Design its rules and feedback before committing to production implementations.

### 5.1 Interconnected populations

| Population / institution | Role in the ecosystem |
|---|---|
| Townsfolk | Work, trade, create demand, form relationships and supply future adventurers and other roles. |
| Human adventurers | Acquire equipment, undertake expeditions, gain experience, recover resources, and may retire, die or be captured. |
| Monsters | Inhabit regions and supply ordinary resources and supernatural properties; their availability is not unlimited. |
| Undead | Persistent hirelings and adventuring parties; obtain captives, resources and intelligence while risking losses. |
| Order | Institutions, elite defenders and power holders; protects civilization and responds to the growing undead threat. |
| Necro-smith | Connects the public and hidden economies through crafting, trade, essence, equipment, knowledge and party management. |

### 5.2 The primary feedback loop

1. A functioning civilization creates customers, wealth, trade and adventurers.
2. Adventurers buy equipment, travel, encounter monsters, earn resources and become more experienced.
3. The player's undead parties undertake expeditions, capture appropriate entities and obtain resources.
4. Captives arrive magically bound, avoiding direct player combat with adventurers.
5. Extraction rituals provide supernatural properties that can be used to imbue physical equipment.
6. The player chooses whether to sell, retain or assign the resulting equipment to undead hirelings.
7. Improved equipment, experience, intelligence and innate powers enable harder expeditions and eventually challenges against the nemeses.
8. The human economy and Order continue to evolve in response; aggressive exploitation may reduce the resources on which the operation depends.

### 5.3 Lifecycle and conservation

**Agreed principles:** Maintain persistent but replaceable characters, traceable resource origins, meaningful losses, and no unlimited self-feeding exploit loops. The world continues when not rendered. Do not make NPCs respawn solely to serve the player.

**Working model:** Ordinary people can become adventurers organically; their equipment and development persist across expeditions. Common creatures may be represented by regional population statistics while exceptional and mythical creatures retain individual identities. Businesses and institutions can replace lost role-holders. The world may respond to overhunting, excessive captures, trade disruption and growing undead activity. Preserve the existing unique item identity and provenance systems where compatible.

**Open decisions:** Births, aging, immigration, recruitment, retirement, death, succession, replenishment rates, monster ecology, timescale, population caps, economic flows, balancing safeguards and how to prevent both runaway growth and unrecoverable stagnation. These require explicit design, not arbitrary numerical assumptions.

## 6. Crafting, essence and item identity — agreed direction

Physical equipment is created through the public smithy's craft. Magical properties are extracted from captives and applied through the Underforge. The player can exploit both humans and monsters as sources of power.

- Stronger or more capable sources should offer more valuable opportunities for magical progression, subject to balance and the actual properties available.
- The player decides whether to sell powerful equipment to humans, equip undead hirelings, keep equipment for personal use or reserve it.
- Preserve meaningful crafting depth, materials, skills and equipment variation from the legacy design where compatible.
- Preserve unique item identity, maker's mark, provenance and history. Reworking an item should not silently replace it with a new unrelated item.
- Magical items should visibly express their properties through restrained auras, emissive materials or effects, especially at night.

**Working model:** Separate a source's intrinsic capabilities from temporary equipment bonuses to avoid repeatedly extracting the same magical value. Maintain provenance from source to extracted property to enchanted item when feasible. The existing affix/rarity concepts are a useful foundation; do not assume rarity alone determines visual effect or essence yield.

**Open decisions:** Essence categories, quantities, storage, ritual duration and cost, source depletion, compatibility rules, imbuement limits, extraction consequences, what happens to captives afterward, and how much the player knows before performing a ritual. Raising a former captive as an undead hireling is an intriguing proposal, not an approved mechanic.

## 7. Undead hirelings and expeditions — agreed direction

The player's forces are **undead adventuring parties**, not armies. The player recruits or otherwise acquires hirelings, equips them and chooses expeditions. The player does not directly fight human adventurers or individually control undead attacks against the nemeses.

- The intended elite party consists of roughly six complementary individuals; six is the working target, not a locked numerical balance rule.
- Persistent hirelings develop experience and capabilities and use real equipment. Losses matter.
- Composition and equipment must suit the challenge. A single universally optimal party should not be assumed.
- Expeditions can obtain magically bound captives, monster resources and useful intelligence.
- Challenges against nemeses are covert operations by such parties, not army invasions.
- A player may challenge a nemesis at any time. Defeat may be a major setback, but while the identity remains concealed it is not inherently a campaign loss.
- Failed attempts can provide insights through credible sources, such as returning hirelings or rumours. Information is not automatically perfect or complete.

**Working model:** Share compatible expedition-resolution rules between autonomous human parties and player-managed undead parties. Resolve combat from actual abilities, experience, equipment, composition and opposition. Let important encounters optionally be observed as autonomous voxel dioramas rather than requiring player input; routine encounters may be summarized.

**Open decisions:** Hireling origins, recruitment/creation costs, undead types, classes or classless development, party caps, concurrent expedition limits, recovery, death, equipment recovery, information channels, resolution math and the role of player participation. Optional observed combat is not yet a mandatory feature.

## 8. Mythical powers — agreed direction

Certain mythical creatures should provide extraordinary powers the necro-smith keeps personally, rather than selling or applying them as ordinary item affixes. The player's innate progression should improve the chance of overthrowing Order.

The player may personally confront specific monsters to obtain their resources; ordinary adventurer confrontations and nemesis attacks remain delegated. The form of these special encounters has not been decided. Do not use this exception to turn the game into a general action RPG.

**Working model:** Mythical powers can enhance enchantment capacity, support undead hirelings, or help overcome otherwise difficult supernatural defenses. Ancient dragons, phoenixes, basilisks and other extraordinary beings were discussed as illustrations only. Their identities, powers, acquisition conditions and permanence require a dedicated design decision.

## 9. Order, nemeses and victory — agreed direction

Overthrowing Order is the campaign objective. A small, identifiable set of major power holders and their elite defenders provides concrete targets. The player gains the knowledge and strength to assemble a suitably equipped undead party capable of defeating each target. There is no prescribed attack sequence.

The following five roles were accepted as a **working campaign framework**; their final titles, characters and encounter designs are not locked.

| Working nemesis | Pillar of Order | Distinct challenge to explore |
|---|---|---|
| The Sovereign | Political authority | Royal elite protection and physical defense |
| The High Inquisitor | Faith | Holy and anti-undead capabilities |
| The Lord Commander | Military strength | Disciplined veteran defenders |
| The Archmage | Magical knowledge | Magical protection and disruption |
| The Champion | Hope / heroism | A highly capable adventuring party |

Each target should differ in the capabilities required to overcome them. The player accumulates intelligence rather than discovering a single gear-score threshold. Order should respond to the world's actual events; it must not wait passively for the player.

**Working model:** A nemesis is a position held by a persistent but replaceable individual, consistent with the world simulation. Dossiers summarize what the player actually knows, prior attempts and unresolved questions. The Champion could emerge from the adventurer population, potentially carrying equipment the player crafted.

**Open decisions:** The exact victory conditions for each pillar; whether defeating a power holder is sufficient or whether its institution must also be weakened; succession rules that allow meaningful victory; how the world develops after Chaos is installed; and whether a defeated pillar may recover. Do not implement endless replacement bosses or irreversible campaign victory rules before these are resolved.

## 10. Visual identity and presentation — agreed direction

Detailed voxels are the selected visual direction. The conventional stylized 3D pilot felt too toy-like. Aim for serious, atmospheric medieval fantasy with believable proportions, earthy colours, strong silhouettes and richly detailed environments. Preserve the charm of a miniature diorama without making the world childish. The legacy Ink & Parchment / Gothic Noir interface identity remains a compatible direction to explore.

### Dioramas and rendering

- **The town (v0.2):** a prosperous medieval fantasy market town, shown in **autumn**. It is presented as adjacent, consistently sized square dioramas, each a district with its own architecture and atmosphere. Its true size stays deliberately unspecified: roads and composition imply that it continues beyond the districts shown. Only the currently viewed district needs full rendering.
- Present the town through composed, potentially adjacent square dioramas. Use surrounding screen space for contextual menus and information rather than covering the world unnecessarily.
- In overview mode, show exteriors and roofs only. Outdoor characters and relevant outdoor objects remain visible at appropriate detail.
- Selecting a building reveals **only that building's interior**. All other buildings remain exterior-only. Escape or deselection restores overview mode.
- **Multi-storey buildings (v0.2)** have selectable floors. Only the active floor's interior is rendered, chosen with a contextual floor selector.
- **The underground is a separate diorama** from the surface presentation.
- Reduce visual detail at distant zoom levels, including outdoor character detail where appropriate. Determine thresholds through measurement rather than guesswork.
- Disable or cull unnecessary interior geometry, animations, lighting, shadows and effects. A roof alone does not guarantee reduced rendering cost.
- Simulation state must remain independent of visibility. Characters continue their lives in unselected buildings and unrendered districts.
- Benchmark progressively larger populations, day/night scenes, camera zooms and selected-building states; report frame time, draw calls, memory and CPU/GPU bottlenecks where available.

### Light and magic

Night should be genuinely dark, not daytime with a blue tint. Use windows, street lanterns, candlelight, moonlight and forge glow to preserve readability. Magical equipment becomes conspicuous through property-specific effects; avoid making every enchanted item a costly dynamic light. The orange public forge and purple enclosed Underforge should form a distinctive visual contrast.

### Functional town expansion

Bring across relevant, purposeful buildings from the legacy prototype rather than filling the town with decorative shells. Include shops, the inn and its accommodation, a card-playing establishment (for future Ironfront play), and **two separate brothels (v0.2)**: an elegant, discreet house for nobles and wealthy clients, and a modest house for ordinary townsfolk and travellers. Their presentation stays mature, grounded and non-explicit. Expand toward the docks, with ordinary and exotic animal handlers located there. Every functional establishment has a recognisable exterior and a furnished interior; most private homes may stay inaccessible. The inn and the brothels are distinct establishments; do not automatically add new social mechanics or assume the final district map.

Playtest observations (v0.1): intermittent character gliding instead of walking, and Z-fighting on interior floors. They were investigated and fixed in Operation 003; see `docs/IMPLEMENTATION_STATUS.md`.

## 11. Technical and conversion strategy

The active project is `https://github.com/crosenlund79/EmberAsh3D`, and it is **the future canonical game (v0.2)**. Keep the original game untouched unless explicitly authorized otherwise.

**Migration decisions (v0.2):**

- **Legacy saves will not be supported.**
- Proven legacy systems will eventually be **selectively migrated, adapted or replaced** according to their compatibility with the new premise. Migration begins only when a milestone authorizes it.
- **Retain where compatible:** Ironfront (the card game), Steward Mode, item provenance, the crafting minigames, the adventurer simulation and workshop specialists.
- **Obsolete:** heir restoration (ancestral restoration and the heir's claim) and the original heroic main storyline.
- **Unresolved:** the Reliquary and the romance systems. Inspect compatible legacy systems before porting or replacing them; do not blindly copy obsolete assumptions from the previous heroic premise.

Read-only reference repositories:

- `https://github.com/crosenlund79/DNDBlacksmith` — original Ember & Ash gameplay and design.
- `https://github.com/crosenlund79/VoxelRacing` — voxel technology and asset production.
- `https://github.com/crosenlund79/SirensWentQuiet` — voxel environments and characters.
- `https://github.com/crosenlund79/SirenVoxelLibrary` — potential reusable voxel assets and tooling.
- `https://github.com/crosenlund79/HorrorHospital` — 3D environmental construction and atmospheric lighting.

Reuse proven techniques where appropriate, verify licenses, and avoid wholesale imports. No paid assets or external credit spending without approval. Prioritize a sustainable modular asset pipeline and simulation/presentation separation. Avoid full migration until its scope is authorized. This document does not establish which systems already work in the new repository; inspect the code and current builds to determine that.

## 12. Design agenda — not an implementation backlog

Resolve these in coherent order before large-scale gameplay work:

1. **Population lifecycle:** persistent identities, demographics, progression, replacement and economic constraints.
2. **Undead creation and recruitment:** sources, costs, development and what becomes of extracted captives.
3. **Essence and magic:** resource conservation, extraction, storage, affixes, imbuement and innate powers.
4. **Expedition resolution:** shared world rules, composition, equipment, experience, losses and credible intelligence.
5. **Nemesis progression and victory:** targets, institutions, succession, difficulty, failure and permanent victory conditions.
6. **Secrecy:** transformation, individual knowledge, suspicion, public reputation, shadow reputation, realm threat and exposure consequences.

A small vertical slice may be proposed once these dependencies are sufficiently understood. A candidate slice would connect a public craft transaction, a dispatched undead expedition, a returned bound captive, one extraction/imbuement cycle and a resulting equipment decision. This is a proposal, not a commissioned milestone.

## 13. Explicit exclusions and scope discipline

Do not silently expand the game into a traditional RTS, army-command game, player-controlled tactical combat game, or conventional heroic action RPG. Do not assume all named example creatures, undead classes, magical effects, progression acts, UI mockups or numerical examples are accepted mechanics. Do not replace emergent persistent-world causality with scripted conveniences simply because they are easier to implement. Do not regard this document as permission to build everything immediately.

When a trade-off arises, preserve the core identity: the player is a covert undead necro-smith whose power comes through craftsmanship, knowledge, essence, preparation and delegated parties.

## 14. Decision history

| Version | Date | Change |
|---|---|---|
| 0.1 | 2026-12-08 | Consolidated the agreed voxel direction, dual identity, Underforge, undead allegiance, Circle of Life, delegated nemesis challenges, mythical powers and Chaos victory objective. Marked implementation details and unresolved decisions separately. |
| 0.2 | 2026-12-08 | Owner-approved decisions from the Operation 003 brief ("Beneath the Surface"). EmberAsh3D is the future canonical game; DNDBlacksmith stays a read-only legacy reference; legacy saves are not supported; legacy systems are migrated selectively (Ironfront, Steward Mode, provenance, crafting minigames, adventurer simulation and workshop specialists retained where compatible). Heir restoration and the heroic main storyline are obsolete; the Reliquary and romance systems are unresolved. Brannoc Ironhand is the public identity. Opposing inner voices (relationship unresolved). Modest public smithy with quarters upstairs; the Underforge is an ancient sanctuary; exactly four cells as a capacity constraint; modest undead accommodation, future stronghold not approved. Town as adjacent square district dioramas of an autumn market town of unspecified size; two brothels of different social class; docks with ordinary and exotic animal handlers; selectable floors with only the active floor rendered; underground as a separate diorama. Reason: the owner is constructing the physical world while gameplay rules are designed separately. Approved by the project owner in the Operation 003 brief. |

Future revisions should record what changed, why it changed, and the owner's approval. Keep this constitution concise enough to remain useful; put detailed balancing, algorithms and subsystem specifications into linked documents as they are approved.
