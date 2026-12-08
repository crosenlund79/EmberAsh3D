# Ember & Ash: town, district and building inventory (Operation 003)

**Generated from the build's own data** (`src/town/town_data.gd`, `src/town/underforge_data.gd`) by `tools/inventory_town.gd`; the tables below match what the build contains. Design intent lives in [`GAME_DESIGN.md`](GAME_DESIGN.md) v0.2; status in [`IMPLEMENTATION_STATUS.md`](IMPLEMENTATION_STATUS.md).

**Everything here is presentation.** Establishments have a recognisable exterior, a furnished interior per floor and people at their places, but **no gameplay function**: nothing can be bought, hired, rented, played or visited for an effect. Names and roles come from the legacy game (DNDBlacksmith) where one existed and are a **working model**.

## Layout

The town is shown as four adjacent square dioramas of the same size (48 × 48 m), laid edge to edge:

```
              North Road (to the upper town)
                     |
   High Street ======+==========================  High Street (on, east)
   |  Market Cross   |   Lantern Row         |
   |  (0,0)          |   (1,0)               |
   +-----------------+-----------------------+
   |  Ironhand Lane  |   The Harbour         |
   |  (0,1)  pond,   |   (1,1)  quays, sea   |
   |  smithy         |                       |
   Smith's Lane (to the fields, south)   Quay Street (on, east)
```

Roads run off every outer edge: the town's true size is deliberately unspecified (constitution v0.2, §10). The Underforge is a separate diorama below Ironhand Lane, reached through the thicket on the pond's bank.

## Districts and establishments

### Market Cross (`market`)

The square, the shops and the chapel at the heart of the town. Diorama 48 × 48 m, cell (0, 0).

| Establishment | Id | Role | Keeper | Storeys | Floors (interior template) |
|---|---|---|---|---|---|
| Pell's Provisions | `pell` | Provisioner | Pell | 2 | Shop (`shop`); The Pells' rooms (`home`) |
| Fennimore's Simples | `fennimore` | Herbalist | Maud Fennimore | 2 | Shop (`herbalist`); Drying loft and bedroom (`loft_herbs`) |
| Chapel of the Dawn | `chapel` | Chapel | Father Oswin | 1 | Nave (`chapel`) |
| The Three Brass Balls | `pawn` | Pawnbroker | Silas Quell | 3 | Shop (`pawn`); Silas's rooms (`home`); Unredeemed pledges (`storage`) |
| Wick & Tallow Chandlery | `chandlery` | Chandler | the chandler | 1 | Workshop and shop (`chandlery`) |
| Martha's Cottage | `martha` | Residence | Martha | 1 | Cottage (`cottage`) |

Private houses (exterior only): 4. Named outdoor places: Notice Board, Brask Caravan.

### Lantern Row (`lantern`)

Inns, card rooms and the houses that keep late hours. Diorama 48 × 48 m, cell (1, 0).

| Establishment | Id | Role | Keeper | Storeys | Floors (interior template) |
|---|---|---|---|---|---|
| The Tipsy Wyvern | `inn` | Inn and tavern | Hilde Brask | 3 | Taproom (`taproom`); Guest rooms (`guest_rooms`); Garret rooms (`guest_rooms`) |
| Barnaby's | `barnaby` | Card house | Barnaby Quill | 2 | Card room (`card_room`); Private room and office (`card_private`) |
| The Velvet Lantern | `velvet` | Discreet house (nobles) | Madam Rosalind | 3 | Salon (`salon_fine`); Private chambers (`rooms_fine`); Madam's apartment (`home`) |
| Jory's Lodgings | `jory` | Residence | Jory | 2 | Kitchen (`kitchen`); Jory's room (`home`) |

Private houses (exterior only): 5. Named outdoor places: none.

### Ironhand Lane (`ironhand`)

Craftsmen's quarter on the edge of the fields — Brannoc's smithy. Diorama 48 × 48 m, cell (0, 1).

| Establishment | Id | Role | Keeper | Storeys | Floors (interior template) |
|---|---|---|---|---|---|
| Ironhand Forge | `smithy` | Blacksmith | Brannoc Ironhand | 2 | Forge and shop (`smithy`); Brannoc's quarters (`smith_quarters`) |
| Coopers' Workshop | `cooper` | Cooper | the coopers | 1 | Workshop (`cooper`) |
| Brindle Stable | `stable` | Stable and livery | the ostler | 1 | Stalls (`stable`) |
| Tobin's House | `tobin` | Residence | Tobin | 2 | Hall (`home_ground`); Sleeping loft (`loft`) |

Private houses (exterior only): 3. Named outdoor places: A thicket by the pond.

### The Harbour (`harbour`)

Quays, warehouses, ships and the Hales' menagerie. Diorama 48 × 48 m, cell (1, 1).

| Establishment | Id | Role | Keeper | Storeys | Floors (interior template) |
|---|---|---|---|---|---|
| Hales' Menagerie | `menagerie` | Animal handlers | Bram and Ellery Hale | 2 | Curious creatures (`menagerie`); The Hales' rooms (`home`) |
| Brask Warehouse | `warehouse` | Warehouse | the Brask company clerk | 2 | Goods floor (`warehouse`); Loft (`warehouse_loft`) |
| Harbourmaster's House | `harbourmaster` | Harbourmaster | Captain Hal Brackwater | 2 | Office (`harbour_office`); The captain's rooms (`home`) |
| The Gull's Nest | `gulls` | Brothel (townsfolk and sailors) | Old Nell | 3 | Common room (`parlour_plain`); Rooms (`rooms_plain`); Rooms under the roof (`rooms_plain`) |
| The Salt Anvil | `saltanvil` | Import smith | a foreign smith | 1 | Shop (`salt_anvil`) |

Private houses (exterior only): 2. Named outdoor places: The Brine Hart (a trading cog), Harbour crane, Bram Hale's paddock, Goat and pig pen, A bear in a travelling cage.

**Totals:** 19 functional establishments with furnished interiors, 14 private houses (exterior only).

### The Underforge (separate diorama, below Ironhand Lane)

| Room | Purpose (working model) |
|---|---|
| The old sanctuary | An occult sanctuary far older than the town: carved reliefs, a ritual ring in the floor. Now a necromancer's study. |
| The furnace chamber | The enclosed furnace burns with a cold purple fire directly beneath the forge above. |
| The holding cells | Four cells. No more. |
| The servants' niches | Where the undead servants stand when there is no work: niches cut in the rock, nothing more. |
| Unfinished gallery | Half-dug, propped with timber. Room for whatever comes next. |

Holding cells: 4 (fixed capacity). The enclosed furnace stands beneath the smithy's forge at world (-8.4, -7.0, 42.6); the sealed door is at (-10.61, -0.25, 39.1); the passage starts under the pond thicket at (-19.5, 0.0, 26.6).

## Notes on particular establishments

- **Ironhand Forge (Brannoc's smithy):** modest; ground floor with the orange forge, anvil, quench trough, grindstone, tool wall, a customer counter, a rack of finished work and clutter; Brannoc's quarters upstairs. In the back wall is an **old door, permanently sealed**: rubble infill, planks, a bar, chain and padlock on the smithy side. It is not an entrance. From below, the same door shows a restrained purple seal.
- **The pond (Ironhand Lane, west of the smithy):** reeds and a dense thicket on the north-west bank hide an earth opening; an ancient stone passage, older than the smithy, runs down from it to the Underforge. Clicking the thicket (or pressing G with Brannoc) is the way down. No detection or discovery mechanics.
- **The Tipsy Wyvern** (inn and tavern): taproom with bar, kegs, tables and a musician's corner; two upper floors of guest rooms.
- **Barnaby's** (card house): card tables on the ground floor, a private room and office upstairs. Prepared as a future home for Ironfront play; no card game is implemented.
- **The Velvet Lantern** (discreet house for nobles and wealthy clients) and **The Gull's Nest** (house for townsfolk and sailors): two separate establishments of different social class, mature, grounded and **non-explicit**: salons, parlours, curtained private rooms, dressed people standing and talking. No mechanics of any kind.
- **Hales' Menagerie** (exotic animal handlers) with Bram Hale's paddock, the goat and pig pen, kennel, hens, a cow, a bear in a travelling cage and a falcon's perch outside (ordinary animal handling on the quays).
- **Harbour:** quay wall, two piers, the trading cog *The Brine Hart*, rowboats, a harbour crane, bollards, stacked cargo, nets, the Brask Warehouse and the Harbourmaster's House.
- **Private houses** are exterior only. A few residences (Martha's Cottage, Jory's Lodgings, Tobin's House) are open and furnished.

## Floors

Every storey of an accessible building is a separate floor in the floor selector. Only the active floor is built (furniture, lights, people); the floors above are hidden (they keep casting the sun's shadow) and the floors below show their exterior shell. See `src/town/town_building.gd`.
