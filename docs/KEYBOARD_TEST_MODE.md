# Keyboard-only Test Mode

A **development and playtesting utility**. It is not a game option, an alternative control scheme or an accessibility feature. It exists so that the build can be tested where the mouse cannot be captured, such as a cloud PC streamed in a browser (Shadow PC).

While the mode is on:

- Nothing depends on the mouse position, on mouse capture or on mouse clicks.
- There is no virtual cursor.
- A mouse still works if one is there.

When the mode is off, the standard controls are exactly as they were.

## Turning it on

1. Press **Esc** until the game pauses. Each press backs out one level, and at the top level it opens the **Paused · Settings** panel. The panel also has a **Settings (Esc)** button.
2. The panel focuses **Resume**. Press **Tab** to reach **Keyboard-only test mode**, then press **Enter**.
3. Press **Tab** to reach **Keyboard look sensitivity**. **← / →** change it from 0.25× to 3.00×, in steps of 0.05.
4. Press **Esc** or **Enter** on **Resume** to close the panel.

The choice and the sensitivity are saved to `user://settings.cfg`, in section `[dev]`, keys `keyboard_test_mode` and `keyboard_look_sensitivity`. They apply on the next start and in the pilots. On Windows that file is `%APPDATA%\Godot\app_userdata\Ember & Ash - The Art of Ash\settings.cfg`.

## Layout: Operation 003 (the playable build)

| Key | Keyboard test mode | Standard (unchanged) |
|---|---|---|
| **← →** | turn the camera (hold for a smooth, continuous turn) | — |
| **↑ ↓** | tilt the camera: up flattens the view, down looks more steeply down | — |
| **W A S D** | pan | pan |
| **Z X** | zoom (zooming in on a building opens it; zooming out closes it) | zoom |
| **F** | **primary action**: what a left click does, at the aim point (see below) | transform |
| **Q** / **Shift+Q** | **secondary action**: aim at the next / previous thing that F can act on | turn left |
| **E** | — | turn right |
| **B** | transform: Brannoc ↔ the Necro-smith (moved from F) | — |
| **Tab** / **Shift+Tab** | move focus through the interface buttons (focus shows as an ember frame) | — |
| **Enter** | press the focused button | — |
| **Esc** | back: person → floor/building → district overview; at the top level, pause and open the settings | same |
| **1–4** | travel to a district | same |
| **Page Up / Page Down** | floors | same |
| **G** | go below to the Underforge, or back up | same |
| **N** / **T** / **H** | night / tilt-shift / hide the interface | same |
| **Space** | pause life (also while a button has focus) | same |
| **F3** | developer performance overlay on / off (saved) | same |
| **F12** | screenshot | same |

### Aiming without a cursor

The **aim point** is the camera's orbit centre: the point the arrows turn around and that **W A S D** move. **F** acts on whatever is drawn there, in the same order of priority as a click:

1. a person (when close enough, inside, or below ground);
2. the passage or the thicket by the pond;
3. a building.

The hover label sits at the aim point and names what F will act on, including a person's name.

**Q** saves panning. It moves the aim to the next target, sweeping left to right across the current view. **Shift+Q** goes back. The targets are:

- **District:** the open establishments and the way down, plus the people when zoomed in.
- **Inside a building:** the people on the open floor.
- **The Underforge:** its named places, including the passage up, and the people.

When Q aims at a person, the camera follows them, so F still finds them as they walk. Panning, opening a building and Esc all stop the follow.

### What Tab reaches

- the town map (the four districts and the Underforge);
- **Back to the overview**;
- the floor selector (focus stays on it as floors change);
- **Transform**, **Go below / up**, **Night / Day** and **Settings**.

The settings panel can be reached from the keyboard in both profiles.

### Conflicts and how they were resolved

| Conflict | Resolution |
|---|---|
| **F** was transform | F becomes the primary action, and transform moves to **B**. The button reads "(B)". |
| **Q / E** turned the camera | The arrows turn the camera instead. Q is the secondary action, and E is unused. |
| The arrows also move GUI focus (`ui_left` …) | In this mode the arrows are taken out of the `ui_*` focus actions, so they only turn the camera. They come back while the settings panel is open, for the slider. |
| **Space** presses a focused button (`ui_accept`) | In this mode Space is taken out of `ui_accept`, so it still pauses. **Enter** presses. |
| **Esc** reset the overview at the top level | It still does when the camera has moved. Only when the camera is already at rest does Esc open the pause panel, in both profiles. |

All other keys keep their standard meaning.

## The pilots (`--pilot001`, `--pilot002`)

The saved setting applies there too, with lighter coverage:

- **Both pilots:**
  - Arrow look and sensitivity work, and Q / E do not turn the camera.
  - Tab / Shift+Tab / Enter work the interface buttons, with the ember focus frame.
  - Space still pauses.
  - The settings panel exists only in Operation 003.
- **Pilot 002 (village):**
  - **F** is the primary action at the aim point: open a building, pick a person.
  - The hover label follows the aim point.
  - Esc closes a building, as before.
  - Q has no secondary action there.
- **Pilot 001 (workshop):**
  - Characters were already keyboard-selectable (**C**), and **F** keeps "follow", **K** random kit.
  - The equipment slots (‹ › on the character card), Random kit and Follow are reached with **Tab** and pressed with **Enter**.
  - **Tab** moves focus instead of switching direction. **1 / 2** still switch.

Screenshots (software renderer, 1280 × 720):

- [`01_settings_panel.png`](../screenshots/keyboard_test_mode/01_settings_panel.png): the pause / settings panel with the switch focused.
- [`02_focus_and_aim.png`](../screenshots/keyboard_test_mode/02_focus_and_aim.png): in play, with the focus frame on a map button. One Q has aimed at Tobin's House, and the hover label names it at the aim point.

## Implementation

- `src/core/dev_settings.gd`: the setting, its persistence and the `ui_*` action adjustments.
- `src/core/camera_rig.gd`: arrow look and `aim_point()`.
- `src/ui/hud.gd`: the focus frame and `focus_first()`.
- `src/town/town_hud.gd`: focusable buttons, the settings panel, help text.
- `src/town/town_main.gd`: `escape()`, `kb_primary()`, `kb_secondary()`, and the hover at the aim point.
- The pilots: `src/main/main.gd` and `src/village/village_main.gd`.

The mode changes no simulation state. It only changes which keys drive the presentation, the camera and the interface.

**Verification:** `godot --headless --path . -s tools/test_keyboard.gd` drives the town with key events only and never sends a mouse event. It covers:

- the settings panel and its persistence;
- arrow look and sensitivity;
- Q/F on an establishment, a floor, a person and the passage;
- Tab/Enter on the floor selector;
- Space with focus;
- B, Esc, and switching the mode back off.

The script turns the mode off when it ends. The town runs in a 1280 × 720 sub-viewport inside the test, because `--headless` fixes the window at 64 × 64 px, where screen-space picking means nothing. The pilots' keyboard paths are compile-checked only, not driven.
