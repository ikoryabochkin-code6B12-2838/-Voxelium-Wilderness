# VOXELIUM: WILDERNESS

An episodic open-world survival game built with **Unreal Engine 5** for Windows.

> One connected world. New regions, systems, and challenges unlock as development progresses.

## Current direction

- **Genre:** first-person survival / exploration / base building
- **Engine:** Unreal Engine 5
- **Platform:** Windows
- **Visual target:** realistic 3D environments with scalable graphics
- **World structure:** one connected world that expands through episodes
- **Launcher:** separate project in the `Voxelium` repository
- **Authentication:** Steam integration is planned; no credentials are stored by this game

## Episode 1 — Forest Survival

The first playable prototype focuses on a small, polished slice of the world:

1. Explore a forest, clearings, riverbanks, and a starting area.
2. Gather basic materials such as wood and stone.
3. Find food and clean water.
4. Craft simple tools.
5. Build a first shelter.
6. Experience a day/night cycle and changing weather.

## Future episodes

- **Episode 2 — Frozen Frontier:** snowy highlands, cold-weather preparation, and fuel.
- **Episode 3 — The Abandoned Reach:** abandoned structures, exploration, and rare materials.
- **Episode 4 — Lost Island:** tropical wilderness, coastal exploration, and new survival systems.

All episodes are planned as regions of the same world, not separate save games. The exact world layout and progression will be designed as the prototype develops.

## Development status

**Pre-production / prototype planning.** This repository currently contains project documentation. The Unreal project and playable systems still need to be created and tested in Unreal Editor on Windows.

## Getting started

1. Install a supported Unreal Engine 5 version through the Epic Games Launcher.
2. Create/open the Unreal project for this repository in Unreal Editor.
3. Start with the Episode 1 forest prototype.
4. Keep generated build products and large binary assets out of Git where possible; use Git LFS for assets that need version control.

## Design principles

- Build a small, playable experience before expanding the world.
- Keep graphics scalable from lower settings to high-end presets.
- Prefer readable survival systems over unnecessary complexity.
- Add features episode by episode without breaking existing saves.

See [Episode roadmap](docs/EPISODES.md) and [Technical plan](docs/TECHNICAL-PLAN.md).
