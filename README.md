# Lohar's Forge 3D

> A 3D blacksmithing simulator where every blade is shaped, heat-treated, finished, assembled, and judged by the player.

[![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478CBF?logo=godot-engine&logoColor=white)](https://godotengine.org/)
[![GDScript](https://img.shields.io/badge/Language-GDScript-478CBF)](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/index.html)
[![Python](https://img.shields.io/badge/Optional%20AI-Python-3776AB?logo=python&logoColor=white)](https://www.python.org/)
[![OpenVINO](https://img.shields.io/badge/AI%20Runtime-OpenVINO-0071C5)](https://www.intel.com/content/www/us/en/developer/tools/openvino-toolkit/overview.html)

**Repository:** [github.com/hydra241005/BlackSmith](https://github.com/hydra241005/BlackSmith)

---

## Table of contents

- [Overview](#overview)
- [Gameplay](#gameplay)
- [Screenshots](#screenshots)
- [Features](#features)
- [Controls](#controls)
- [Requirements](#requirements)
- [Getting started](#getting-started)
- [Optional AI service](#optional-ai-service)
- [Project structure](#project-structure)
- [Testing and development](#testing-and-development)
- [Current status and roadmap](#current-status-and-roadmap)
- [Troubleshooting](#troubleshooting)
- [Contributing](#contributing)
- [License](#license)

---

## Overview

**Lohar's Forge 3D** is a blacksmithing simulator built with **Godot 4.8**. The player takes raw material through a complete workshop process: melting and casting an ingot, heating and forging the billet, filing the blade profile, hardening and tempering the steel, grinding the edge, assembling the handle, and displaying the finished weapon.

The game combines hands-on workshop interaction with a guided workflow. Forging is not just a progress bar: the player aims at the workpiece, manages heat, follows a moving rhythm target, selects hammer modes, and works toward a blade blueprint. Heat-treatment and finishing decisions affect the final quality report.

The project also contains an **experimental Python/OpenVINO AI companion**. Its current implementation is a prototype using manually specified model weights and heuristic fallback logic; it should not yet be treated as a trained or experimentally validated machine-learning model.

## Gameplay

The workshop is organised into eight stations. Use the number keys to move between them; the on-screen checklist explains the current objective and the next suggested action.

| Key | Station | Main activity |
|---:|---|---|
| `0` | Smelt | Heat the crucible and cast an ingot. |
| `1` | Hearth | Reheat the billet, manage the forge temperature, and normalize the steel. |
| `2` | Anvil | Forge the blade toward its selected blueprint using rhythm-based hammer strikes. |
| `3` | File | Remove material to clean the blade outline. |
| `4` | Quench / Temper | Select a quench medium, harden the blade, and temper it. |
| `5` | Grind | Refine the edge and polish the blade while managing grinding heat. |
| `6` | Handle | Select fittings and shape/assemble the grip. |
| `7` | Display | Inspect the completed weapon and its quality report. |

### Forging workflow

1. **Smelt and cast:** raise the crucible temperature with the bellows, then pour the molten metal into an ingot.
2. **Heat:** bring the billet into its recommended hot-working range. Flux can help protect the surface.
3. **Forge:** aim at the highlighted area and release the hammer in the moving rhythm target. Different hammer modes shape the stock in different ways.
4. **File:** refine the blade's outline. Removing too much material can reduce the final quality.
5. **Heat-treat:** normalize when appropriate, select oil or water for quenching, then temper the hardened blade.
6. **Grind:** sharpen and polish the edge. Cool the blade when grinding heat builds up.
7. **Assemble:** choose the grip, guard, pommel, and handle materials, then complete the assembly steps.
8. **Display:** review the finished weapon's quality breakdown, flaws, praise, and estimated value.

### Materials and blueprints

The current game data defines three steel choices:

- **Soft Iron** — forgiving and tough, but it does not harden like carbon steel.
- **Carbon Steel** — the general-purpose option.
- **Tool Steel** — higher hardenability and hardness potential, with a narrower working window.

The available blade patterns are:

- Hunter Knife
- Double-Edge Dagger
- Short Broadsword

Handle customization includes multiple grip shapes, guards, pommels, woods, and fitting metals.

## Screenshots

The repository includes gameplay captures in [`docs/screenshots/`](docs/screenshots/).

| Smelting | Forging at the anvil |
|---|---|
| ![Smelting station](docs/screenshots/1-smelt.png) | ![Anvil station](docs/screenshots/3-anvil.png) |
| **Quenching and heat treatment** | **Finished weapon display** |
| ![Quench station](docs/screenshots/6-quench.png) | ![Weapon display station](docs/screenshots/8-display.png) |

Additional captures include folding, filing, grinding, and guided-play examples.

## Features

- **3D workshop environment** with a sequence of interactive workstations.
- **Blueprint-guided blade shaping** for a knife, dagger, or short broadsword.
- **Dynamic rhythm-based hammering** with a moving timing zone and hit grades.
- **Three hammer modes** for spreading, beveling, and profile tapering.
- **Heat and material simulation**, including a working-temperature range, decarburization, grain changes, and cold-work damage.
- **Folding and forge-weld workflow** with layer and compaction tracking.
- **Filing and grinding** with over-filing and edge-heat consequences.
- **Heat treatment** with normalization, oil/water quenching, crack-risk feedback, hardness, and tempering.
- **Handle construction** with selectable fittings and materials.
- **Quality report** covering shape, hardness, integrity, grain, finish, and handle quality.
- **Guided checklist and in-game coaching** to explain the current step and next action.
- **Experimental Python/OpenVINO integration** over local UDP, with a built-in fallback when the service is unavailable.
- **Headless simulation test** and scripted autoplay tools for development.

## Controls

The on-screen help strip is the in-game reference. The main controls are summarised below.

| Input | Action | Context |
|---|---|---|
| `0`–`7` | Change workshop station | Any station |
| `Space` | Pump bellows | Smelt / Hearth |
| `Space` | Advance handle assembly | Handle |
| Hold `LMB` | Pour molten metal | Smelt |
| Hold `LMB` | Charge hammer; release to strike | Anvil |
| Hold `LMB` and move | File the blade | File |
| Hold `LMB` and move | Grind the blade | Grind |
| Mouse wheel | Cycle hammer mode | Anvil |
| `RMB` | Flip the billet | Anvil |
| `A` / `D` or arrow keys | Feed the billet along the anvil | Anvil |
| `R` | Fold the billet | Anvil |
| `F` | Apply flux | Workshop / hot-work process |
| `N` | Normalize | Hearth |
| `O` | Toggle oil/water quench choice | Quench |
| `Q` | Quench | Quench |
| `[` / `]` | Decrease / increase temper temperature | Quench |
| `E` | Temper | Quench |
| `C` | Cool the blade | Grind |
| `T` | Perform cut test | Grind |
| `B` | Cycle blade blueprint and restart the billet | Any station |
| `M` | Cycle steel type | Outside Handle |
| `H` | Cycle grip | Handle |
| `G` | Cycle guard | Handle |
| `P` | Cycle pommel | Handle |
| `M` | Cycle handle wood and fitting metal | Handle |
| `Tab` | Toggle blueprint guide | Any station |
| `Backspace` | Start a new blade | Any station |
| Drag `LMB` | Rotate displayed weapon | Display |
| Mouse wheel | Zoom displayed weapon | Display |

**Anvil tip:** hold the left mouse button to charge the hammer, aim at the highlighted area, and release when the rhythm cursor is inside the target zone. The target position changes after strikes, so keep watching the rhythm bar.

## Requirements

### Required

- **Godot Engine 4.8** (the project is configured for Godot 4.8).
- Windows, Linux, or macOS capable of running Godot 4.8.

The project uses the **GL Compatibility** renderer by default.

### Optional AI service

- Python 3
- `openvino`
- `numpy`

The Godot game can run without the optional Python service; the AI director has a fallback path.

## Getting started

### 1. Clone the repository

```bash
git clone https://github.com/hydra241005/BlackSmith.git
cd BlackSmith
```

### 2. Open the project in Godot

1. Launch Godot 4.8.
2. Choose **Import** or **Scan**.
3. Select the folder containing `project.godot`.
4. Import and open the project.
5. Press **F5** to run the game.

The main scene is configured as `res://scenes/Forge3D.tscn`.

### 3. Run from the command line (optional)

If the Godot executable is available on your `PATH`, run this command from the project root:

```bash
godot --path .
```

On Windows, use the path to your Godot executable if the `godot` command is not recognised.

## Optional AI service

The prototype AI service communicates with Godot through **UDP on `127.0.0.1:8765`**.

### Install dependencies

Run from the project root:

```bash
python -m pip install openvino numpy
```

### Start the AI service

In a terminal, run:

```bash
python ai/openvino_smith_ai.py
```

Then launch the Godot game. The service checks the available OpenVINO devices and selects an NPU when available; otherwise, it uses the CPU.

### Current AI limitations

- The checked-in `openvino_smith_ai.py` constructs a small network with **manually specified weights**. It does not load a model trained from the supplied gameplay datasets.
- The current Godot message sends eight normalized features over UDP.
- The current crack-risk, hardness, and coaching outputs are prototype estimates, not validated metallurgical predictions.
- A future trained-model integration must keep preprocessing identical between training and runtime and must pass any additional context fields required by the crack-risk and hardness models.

Starter training datasets, when used, are **synthetic examples**. They are useful for verifying a training pipeline but are not real player data, steel tests, or laboratory measurements. Keep synthetic data separate from telemetry collected during actual play.

## Project structure

```text
BlackSmith/
├── ai/
│   ├── IntelSmithDirector.gd       # Godot-side AI feature extraction and UDP client
│   └── openvino_smith_ai.py         # Optional Python/OpenVINO prototype service
├── autoload/
│   └── AudioSynth.gd                # Procedural sound helper
├── core/
│   ├── BilletSim3D.gd               # Core billet, forging, and heat-treatment simulation
│   ├── GuideCoach.gd                # Guided workshop checklist
│   └── SteelPresets.gd              # Steel, blade, and handle presets
├── dev/
│   ├── AutoPlay.gd                  # Scripted gameplay helper
│   ├── Probe.gd                     # Development probe
│   ├── SimTest.gd                   # Headless simulation test
│   └── WorkshopTest.gd              # Workshop test scene/script
├── docs/
│   └── screenshots/                 # Gameplay screenshots
├── scenes/
│   ├── Forge3D.tscn                 # Main game scene
│   ├── Forge3D.gd                   # Main scene controller
│   ├── BladeMesh3D.gd               # Procedural blade mesh
│   ├── GrindInspector2D.gd
│   └── RhythmBar2D.gd                # Rhythm timing UI
├── shaders/                         # Environment, metal, blade, and VFX shaders
├── ui/
│   └── Hud.gd                        # In-game HUD
├── visual/                           # Workshop, tools, character rig, materials, effects
├── project.godot
└── README.md
```

## Testing and development

### Headless simulation test

From the project root, run:

```bash
godot --headless --path . -s dev/SimTest.gd
```

This test exercises the knife, dagger, and sword blueprints across scripted forging styles and prints the resulting hit count, blade length, outline accuracy, forging progress, and crack information. It also runs a fold-and-reforge scenario.

### Scripted autoplay

The project includes an autoplay helper that can be enabled with the `LOHAR_AUTOPLAY` environment variable. Supported modes are defined by `dev/AutoPlay.gd`; the guided update notes describe `good`, `bad`, `display`, and `handle` scenarios.

Example (PowerShell):

```powershell
$env:LOHAR_AUTOPLAY = "good"
godot --path .
Remove-Item Env:LOHAR_AUTOPLAY
```

### Development notes

- Screenshots in `docs/screenshots/` were included with the project archive.
- The simulation and balance values are first-pass game logic and should be play-tested before being presented as real-world metallurgical guidance.
- Hardware-specific GPU performance and Intel NPU behaviour depend on the host machine and driver/runtime installation.

## Current status and roadmap

### Present in the checked project source

- Eight-stage blacksmithing workflow.
- Procedural 3D workshop, tools, hands/rig, blade mesh, materials, effects, and ambient audio.
- Template-guided forging and a dynamic rhythm mechanic.
- Steel and blade presets, heat treatment, finishing, handle assembly, and quality report.
- Experimental local OpenVINO/Python prototype and Godot fallback coaching.
- Developer simulation and autoplay tools.

### Planned / in development

- A fully trained AI model using a documented dataset and reproducible training pipeline.
- Runtime integration of trained crack-risk, hardness, and coaching models, including consistent feature preprocessing.
- Gameplay telemetry collection and validation against actual in-game outcomes.
- Player accounts, profiles, and persistent save/resume functionality.
- Backend deployment for shared online accounts and cloud saves.

Features in the planned section should not be considered available until their implementation is merged into the repository and tested.

## Troubleshooting

| Problem | What to check |
|---|---|
| Godot cannot find the project | Open the folder containing `project.godot`, not a parent folder or the ZIP file. |
| Project reports a renderer or version issue | Open it with Godot 4.8 and keep the configured GL Compatibility renderer initially. |
| AI service does not connect | Start `python ai/openvino_smith_ai.py` before or while the game is running. Confirm UDP port `8765` is not blocked or already in use. |
| `python` is not recognised | Install Python and enable the option to add it to `PATH`, or use the Python launcher (`py`). |
| `godot` is not recognised in a terminal | Launch the project from the Godot editor or use the full path to the Godot executable. |
| Headless test command fails | Confirm the command is run from the project root with Godot 4.8. |

## Contributing

Contributions, bug reports, and suggestions are welcome.

1. Fork the repository.
2. Create a feature branch: `git checkout -b feature/your-change`.
3. Keep gameplay changes isolated and test the affected station(s).
4. Run the headless simulation test when changing forging or billet logic.
5. Commit your changes and open a pull request with a clear description and screenshots where useful.

Please do not commit local virtual environments, generated Godot cache files, API secrets, or personal account databases.

## License

No license file is currently included in the checked project source. Until a `LICENSE` file is added, reuse and redistribution permissions have not been formally granted. Add the license you choose to the repository root before describing the project as open source.

---

<p align="center">
  <strong>Forge with patience. Shape with precision. Finish with pride.</strong>
</p>
