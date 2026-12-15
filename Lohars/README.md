# Lohar's Forge 3D — Dynamic Shifting Rhythm & 3D Sculpting Edition (Godot 4.8)

## Fixes & Upgrades
1. **Dynamic Shifting Rhythm Bar (`RhythmBar2D.gd` + `BilletSim3D.gd`):**
   - Uses the continuous oscillating rhythm bar from the earlier build, **now dynamically shifting the green/amber target zone position and needle tempo after every single strike** so players must read and adapt to the changing rhythm.
2. **Visible 3D Metal Sculpting & Impact Ring (`BladeMesh3D.gd` + `Forge3D.gd`):**
   - A 3D glowing **Impact Zone Ring** tracks your cursor directly across the blade mesh, color-coded to your active hammer mode (`Scroll Wheel`):
     - **1. Flat Spread (Gold Ring):** Flattens spine thickness and visibly spreads metal outward & lengthens the blade.
     - **2. Bevel Peen (Cyan Ring):** Thins the cutting edge into a sharp wedge and flares the blade edge.
     - **3. Profile Taper (Green Ring):** Carves the tang shoulder and tapers the blade tip inward to match the glowing green **3D Blueprint Silhouette** (`[B]` cycles Hunter Knife / Dagger / Broadsword).
