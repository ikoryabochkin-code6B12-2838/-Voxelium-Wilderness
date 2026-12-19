# VOXELIUM visual direction

## Episode 01 — Wilderness
The forest should feel alive, tactile and layered rather than like a field of simple primitives.

- Tree trunks: irregular silhouette, exposed roots, vertical bark grain, cracks, knots and warm/cool color variation.
- Distant landscape: custom triangulated 3D mountain ridges with multiple peaks, gullies, noise-shaped slopes and rock color variation; no flat mountain billboards or sphere placeholders.
- Canopy: overlapping leaf masses with different green values, subtle wind response and soft silhouette breakup.
- Forest floor: moss, fern clusters, grass in varied heights, fallen branches, stones, damp soil and leaf litter.
- Atmosphere: warm directional sunlight, long soft shadows, depth-based aerial haze and volumetric fog that gathers between tree trunks and softens distant mountain silhouettes; drifting three-dimensional leaves.
- Falling leaves: curled leaf mesh with a central rib and smaller veins; gentle turbulence, rotation and varied ochre/amber/olive tones.

## Episode 01 story pacing

- Part 1 focuses only on the player and Mira. The opening cinematic shows one small camp and Mira; no other survivor is visible or mentioned.
- Let the player spend time establishing trust with Mira through exploration and practical survival tasks: gather branches, prepare the campfire, find food and secure shelter.
- Part 2 introduces the second survivor only after the first section has had room to breathe (for example, after the first night and a new trail or distant signal is discovered). The reveal should feel earned and mysterious, not like another character appears immediately at the opening camp.
- Keep the second survivor out of the opening cinematic, camp layout and early dialogue. Build anticipation with environmental clues first; do not reveal their identity before the planned encounter.

## Episode 02 — Frozen Frontier
Keep snowfall out of Wilderness. The winter episode will have its own weather profile:
- small snowflakes at different depths and speeds;
- wind gusts that change particle direction;
- frost on branches and rocks;
- snow accumulation on the ground and tree crowns;
- colder sky, blue ambient fill and denser mountain fog.

## Asset quality target
Use Godot Forward+ for volumetric atmosphere on compatible desktop GPUs; keep quality scalable and provide a lighter fog profile if performance requires it. Prefer authored, reusable 3D assets with physically based materials over flat colored primitives. Use LODs, instancing and scalable shadow/particle settings to keep the scene practical on mid-range PCs.
