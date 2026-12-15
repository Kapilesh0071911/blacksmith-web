# Lohar's Forge 3D - Final Version Notes

Open in Godot 4.8 and press F5 (GL Compatibility renderer by default; Forward+ adds SSAO/SSR/volumetric fog).

## Process (keys 0-7)
0 Smelt -> 1 Hearth -> 2 Anvil -> 3 File -> 4 Quench/Temper -> 5 Grind -> 6 Handle -> 7 Display

## What changed in this version
- **Forging**: volume is conserved. Flat blows flatten the bar and draw it out mostly toward the tip (the tang stays held by the tongs); some metal spreads sideways, more on the side you strike. [A]/[D] feed the work along the anvil.
- **Folding [R]**: layers double, thickness jumps and the metal is loose (low compaction). Hammer it hot to compact it; low compaction means hidden laminations, cracks and a worse score.
- **File bench (new, key 3)**: hammer gets you close, then file the edges down to the green outline. Over-filing is permanent.
- **Heat treatment**: [N] normalize at the critical temperature (refines grain, relieves stress), [O] water/oil quench with a live crack-risk readout, [E] temper ([ ] picks 150-400 C). Untempered blades are brittle.
- **Grinding**: the edge heats up; dunk with [C] or the temper is drawn soft.
- **Simple metals**: Soft Iron (cannot harden), Carbon Steel (all-rounder), Tool Steel (hard, brittle, narrow forging window).
- **Handles**: 5 grips, 5 guards, 4 pommels, 3 woods, 3 metals ([H] [G] [P] [M]). Wood block is rasped into the grip, then the pommel is peened.
- **Display (new, key 7)**: finished piece on a turntable stand with a spotlight; drag to turn, wheel to zoom. Quality report (outline, hardness, integrity, grain, finish, handle), praise and flaws, and a sale value for the future market.
- **Rainbow colour removed** from the blade.
- **Immersion**: larger smithy with outdoor views through windows, ash/soot/puddles/scale flakes/straw on the floor, horseshoes, finished swords on the wall, oil barrel, charcoal basket, firewood, apron, sconces, plus a procedural ambient fire and wind soundscape. Thermometer shows real smith colour names (dull red to white) and the critical temperature.

## Real-world logic included
Hot-work window (cold hits crack), decarburization and flux, forge welds, normalizing, quench medium, tempering, warp from uneven hammering, grinding heat, stock removal by file, handle fit and peening.

## Dev
`LOHAR_AUTOPLAY=1` runs a scripted playthrough (`dev/AutoPlay.gd`); `LOHAR_AUTOPLAY=display` or `handle` jump to those stations. Screenshots in `docs/screenshots` come from these runs (Godot 4.8, software GL).

## Not verified
Real-GPU frame rate, Forward+ effects, the Intel NPU/OpenVINO path, and hand-played balance. Numbers (rates, risks, thresholds) are first-pass and will need tuning by playing.
