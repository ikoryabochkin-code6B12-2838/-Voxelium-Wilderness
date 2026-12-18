# VOXELIUM: WILDERNESS

An episodic first-person survival game for Windows, developed through a remote GitHub workflow.

> One connected world. New regions, systems, and challenges unlock as development progresses.

## Current technical direction

- **Genre:** first-person survival / exploration / base building
- **Desktop platform:** Windows x64
- **3D renderer:** Three.js with a WebGL2 baseline; WebGPU will be evaluated as an optional future path
- **Desktop shell:** Electron
- **Build system:** Vite + electron-builder + GitHub Actions
- **Visual target:** high-quality natural environments, physically based materials, custom shaders, atmospheric lighting, and scalable performance
- **World structure:** one connected world that expands through episodes
- **Launcher:** separate project in the Voxelium repository

## Current prototype

The repository now contains the first remote-built Windows prototype:

- Procedural forest terrain and vegetation
- Atmospheric sky, fog, directional sunlight, and soft shadows
- First-person camera with WASD movement and mouse look
- Electron desktop shell
- GitHub Actions workflow for building a Windows installer

This is an early visual and technical foundation, not a finished game. The forest currently uses generated placeholder geometry. Production-quality environment assets, sound, animation, and gameplay systems will be added and tested in later milestones.

## Episode 1 — Forest Survival

1. Explore a forest, clearings, and riverbanks.
2. Gather wood, stone, and other basic materials.
3. Find food and clean water.
4. Craft simple tools.
5. Build a first shelter.
6. Experience a day/night cycle and changing weather.

## Settlement and character story (planned)

The world roadmap includes an original settlement where the player can eventually live and help rebuild homes. Villagers will have distinct identities, relationships, personal quest lines, and story consequences. Major moments are planned as in-engine 3D cutscenes rather than static dialogue portraits. The current village landmark is an early visual scene element; settlement simulation, construction, NPC schedules, relationship persistence, and full cutscene direction are not implemented yet.

## Future episodes

- **Episode 2 — Frozen Frontier:** snowy highlands, cold-weather preparation, and fuel.
- **Episode 3 — The Abandoned Reach:** abandoned structures, exploration, and rare materials.
- **Episode 4 — Lost Island:** tropical wilderness, coastal exploration, and new survival systems.

All episodes are planned as regions of the same world, not separate save games.

## Remote development

The owner does not need to install a game engine or build tools locally. Source changes are stored in GitHub. GitHub Actions runs on a Windows runner and uploads the generated installer as a workflow artifact.

A successful cloud build confirms packaging only; it does not replace testing on the target PC and GPU. See [Remote development](docs/REMOTE-DEVELOPMENT.md).

## Design principles

- Build a small, playable experience before expanding the world.
- Prioritize visual quality while keeping graphics scalable.
- Profile performance instead of promising a fixed frame rate.
- Add features episode by episode without breaking existing saves.

See [Episode roadmap](docs/EPISODES.md) and [Technical plan](docs/TECHNICAL-PLAN.md).
