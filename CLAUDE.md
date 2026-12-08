# Ember & Ash (EmberAsh3D): instructions for Claude Code

This repository, `crosenlund79/EmberAsh3D`, is the **active development repository** of Ember & Ash. It is a Godot 4.7 (Forward+) project at the repository root (`project.godot`). It currently contains voxel visual and technical pilots and the Operation 003 presentation demo, not the game.

## 1. Verify the repository first

Before you change any file, and again after a context compaction or a new session:

1. Verify:
   - the working directory;
   - the Git remote (`crosenlund79/EmberAsh3D`);
   - the active branch;
   - the Godot project (`project.godot` at the root).
2. If anything is wrong or ambiguous, **stop** and ask.
3. Never change files of another project.

## 2. The Game Design Constitution is mandatory

**[`docs/GAME_DESIGN.md`](docs/GAME_DESIGN.md) is the authoritative design baseline.** It defines the game we are making. It replaces the legacy heroic premise of DNDBlacksmith wherever the two conflict.

1. **Read it in full before every milestone,** and before planning or writing code. Read it again after a compaction or a new session. Also read:
   - this file;
   - [`docs/IMPLEMENTATION_STATUS.md`](docs/IMPLEMENTATION_STATUS.md);
   - [`docs/ROADMAP.md`](docs/ROADMAP.md);
   - [`docs/DESIGN_RECONCILIATION.md`](docs/DESIGN_RECONCILIATION.md);
   - the implementation notes relevant to the task.
2. **Classify every request** against the constitution before you start, and state the classification in your reply:

   | Class | Meaning | What to do |
   |---|---|---|
   | **ALIGNED** | Compatible with agreed direction | Proceed **only** with what the owner explicitly asked for. Aligned does not mean authorized. |
   | **WORKING MODEL** | Builds on a "working model" in the constitution | Proceed only if the milestone authorizes it. Keep it changeable and label it a working model in code and docs. |
   | **UNRESOLVED** | Touches an "open decision" | **Do not implement.** Name the decision, offer options, and ask. |
   | **NEW SCOPE** | Adds a feature or system the constitution does not describe | Name each addition and get explicit approval before building it. |
   | **CONFLICT** | Contradicts agreed direction (§1–§11, §13) | Quote the passage, explain the conflict, and **stop** until the owner resolves it. |

3. **Do not silently reinterpret or contradict agreed decisions,** in code, data, UI text or documents. Recommend changes; never make them quietly.
4. **The constitution is not a backlog.** Its contents do not authorize implementing everything it describes. Implement only the milestone the owner explicitly authorized.
5. **No new features without approval.** No gameplay mechanics, systems or content beyond the authorized scope. Technical work (refactors, tests, tooling, performance) is allowed only within authorized work, and must preserve the design.
6. **Changing the constitution** requires the owner's explicit approval. When a change is approved:
   - increment the version in its header;
   - add a row to its §14 decision history (what changed, why, the owner's approval, the date);
   - update the documents affected by the change.
7. **Keep design intent separate from status.**
   - `docs/GAME_DESIGN.md` says what the game should be.
   - `docs/IMPLEMENTATION_STATUS.md` says what exists and how it was verified.
   - `docs/ROADMAP.md` holds proposed sequencing and backlog.

   Never report a feature as done because it is designed or was requested. Pilot and presentation-only code is not a gameplay system.

## 3. Legacy and reference repositories (read-only)

- **`crosenlund79/DNDBlacksmith`** is the original Ember & Ash, with Godot 4.3, gameplay systems, data and the legacy canonical vision.
  - It is a **read-only legacy reference.** Never modify, commit to or push it.
  - Its `docs/EMBER_ASH_CANONICAL_VISION.md` and its registers are **historical design** for this project. Where they conflict with the constitution, the constitution wins (see `docs/DESIGN_RECONCILIATION.md`).
  - Before porting any of its systems, inspect it and reconcile it with the constitution. Do not carry over assumptions from the heroic premise.
- **Technique references, also read-only:**
  - `VoxelRacing`
  - `SirensWentQuiet`
  - `SirenVoxelLibrary`
  - `HorrorHospital`
- Reuse proven techniques where appropriate. Never import a whole system blindly, and verify licences.

## 4. Standing constraints

- **No full migration** of gameplay systems until its scope is explicitly authorized.
- **No paid assets** and no spending external credits (asset stores, generation services, audio or voice APIs) without approval.
- **Keep simulation separate from presentation.** Simulation state never depends on what is rendered or selected.
- **Report honestly.** Say what was verified, how it was verified, and what was not. Frame times measured in the cloud container come from a software renderer and are relative only.

## 5. Practical notes

- **Engine:** Godot 4.7.2, Forward+. The main scene is `src/town/town_main.tscn` (Operation 003). Pilot 002 starts with `-- --pilot002`, Pilot 001 with `-- --pilot001`.
- **Compile check:**

  ```
  godot --headless --path . -s tools/check.gd
  ```

  After adding `class_name` scripts, refresh the class cache with:

  ```
  godot --headless --editor --quit --path .
  ```
- **Headless rendering:**

  ```
  tools/xrun.sh WxH -s <script.gd> -- <args>
  ```

  This uses Xvfb and lavapipe. The tools are `tools/capture_town.gd` and `tools/bench_town.gd` (Pilot 002: `tools/capture_village.gd`, `tools/bench_village.gd`).
- **Windows export:**

  ```
  godot --headless --path . --export-release "Windows Desktop" build/windows/EmberAsh3D_ArtOfAsh.exe
  ```

  The packaged zip goes in `dist/`.
- `tools/`, `docs/`, `screenshots/` and `build/` are excluded from the export.
- Do not commit, push or publish unless the owner asks for it.
