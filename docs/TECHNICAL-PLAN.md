# Technical plan

## Engine and platform

- Unreal Engine 5
- Windows development and target platform
- Blueprint-first prototype; introduce C++ for systems that benefit from it
- First-person camera

## Visual direction

Target a realistic natural environment while keeping performance scalable.

Potential UE features to evaluate in the actual project:
- Lumen for dynamic global illumination and reflections
- Nanite for suitable high-detail environment meshes
- Virtual Shadow Maps
- Volumetric fog and atmospheric effects
- Niagara for rain, leaves, and ambient particles
- Material instances and post-process settings

These features must be profiled on the target hardware. Provide Low, Medium, High, and Epic/Cinematic scalability presets where practical. Do not assume every feature is suitable for every device.

## First prototype systems

1. Player movement and camera
2. Interactable resource objects
3. Inventory data model and UI
4. Basic gathering
5. Starter crafting
6. Shelter placement
7. Save/load
8. Day/night cycle
9. Basic weather presentation

## Suggested content layout

- Content/VOXELIUM/Core
- Content/VOXELIUM/Characters
- Content/VOXELIUM/Environment/Forest
- Content/VOXELIUM/Items
- Content/VOXELIUM/UI
- Content/VOXELIUM/Audio
- Content/VOXELIUM/Maps/Episode01_Forest

## Repository practices

- Commit source files and project configuration.
- Use Git LFS for large binary assets that must be versioned.
- Do not commit packaged builds, DerivedDataCache, Intermediate, Saved, or local editor data.
- Keep the launcher in its own repository.
- Record the exact Unreal Engine version once the project is created.

## Steam

Steam sign-in is a planned integration, not part of the first gameplay prototype. Use the official Steamworks/Online Subsystem flow and validate identity server-side when online services are introduced. Never ask players to enter their Steam password into the game.
