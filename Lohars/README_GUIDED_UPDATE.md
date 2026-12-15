# Lohar's Forge 3D - Guided Sword Update

Open in Godot 4.8 and press F5. Default project is now the **Short Broadsword** ([B] cycles knife / dagger / sword).

## What changed (and why)
Problem: forging by free-form deformation could produce a jagged, shapeless blob (367 mm long, 0% outline match).

**1. The blade can no longer turn into a blob.** Forging is template-guided. The green outline on the anvil is the sword you are making, and every good hammer blow moves the metal toward it:
- Flat face: draws the blade out (thinner, longer) and spreads it toward the pattern width.
- Taper: pulls the outline in (shoulders, tip). Peen: starts the edge bevel.
- Length is capped at the pattern length; the outline is always symmetric and smooth.
- Nothing is random. Same actions, same result. Skill changes how *complete and clean* the blade is, not whether it is a lucky shape:
  - Hammering cold: almost no shaping, plus cracks (integrity drops).
  - Skipping parts of the blade: those parts stay raw bar, visibly unfinished.
  - Quench cracking is no longer a dice roll: it happens when the shown crack risk is 40% or more.
  - The hammer timing sweet spot now moves in a fixed, readable pattern.

**2. Guidance at every stage.**
- Step panel (bottom left): the current step, tick-boxes with live values, warnings, and a "next" line.
- Gold arrow over the blade and a progress strip show exactly where to hammer next (anvil) or file next (file bench).
- The blade feeds itself along the anvil to put the next spot under the hammer ([A]/[D] still override).
- Steps: Ingot -> Heat to orange -> Forge -> File the outline -> Harden (oil + temper) -> Grind -> Handle -> Display.

**3. Human hands.** Skin-toned hands with palm, four fingers, thumb and nails, gripping the hammer, tongs, file and rasp, on bare forearms with a rolled sleeve.

**4. Display** camera moved so the sword is not hidden by the report panel; leftover cradle pegs removed.

## Dev
`dev/SimTest.gd` (headless): `godot --headless --path . -s dev/SimTest.gd` checks that guided play always ends at 100% outline and cold play does not.
`LOHAR_AUTOPLAY=good` = player who follows the guide, `bad` = player who ignores it, `display` / `handle` jump to those stations.

## Not verified
Real-GPU frame rate, Forward+ effects, the Intel NPU/OpenVINO path, real mouse play feel (all tests are scripted, rendered with software GL). Hand poses were tuned by eye from screenshots and may need adjusting. Fold [R] was not re-tested in the new shaping model beyond the headless sim.
