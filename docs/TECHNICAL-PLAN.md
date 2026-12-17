# Technical plan

## Architecture

- Three.js for real-time 3D rendering.
- WebGL2 as the stable initial renderer for desktop compatibility.
- Evaluate Three.js WebGPU renderer after the baseline is stable.
- Electron for the Windows desktop application.
- Vite for bundling and electron-builder for Windows packaging.
- GitHub Actions Windows runners for remote builds.

## Visual direction

The target is a detailed, atmospheric wilderness rather than a low-detail or voxel look.

Planned visual systems:
- Physically based materials with roughness, normal, and detail maps.
- Custom GLSL/TSL shaders for terrain, foliage, water, and atmosphere.
- High-quality directional lighting and cascaded/filtered shadow approaches where supported.
- Atmospheric fog, sky scattering approximation, color grading, and post-processing.
- Dense but optimized vegetation using instancing and level-of-detail.
- Quality presets with scalable shadow resolution, foliage density, render scale, and effects.

Do not assume every effect is supported or performant on every GPU. The final settings must be profiled on target hardware. Maximum visual quality does not imply a guaranteed frame rate.

## Current prototype systems

1. Procedural rolling terrain with vertex colors.
2. Procedural forest canopy and understory.
3. Instanced grass.
4. Atmospheric sky and fog.
5. Directional sunlight and shadows.
6. First-person camera and basic desktop controls.
7. Electron Windows application shell.

## Gameplay milestones

1. Interactable resource objects.
2. Gathering and inventory.
3. Starter crafting.
4. Shelter placement.
5. Save/load.
6. Day/night cycle and weather.
7. Audio and environmental ambience.

## Content roadmap

- Replace placeholder procedural tree and ground meshes with optimized production assets.
- Add terrain texture layers, rocks, roots, fallen logs, flowers, and water.
- Add a first-person character rig and animation.
- Build a compact polished Episode 1 play area before expanding world size.

## Remote build workflow

GitHub Actions installs dependencies on a Windows runner, builds the Vite app, packages Electron, and uploads the Windows installer. A successful build validates packaging, not runtime performance. The installer must eventually be tested on the target PC.

## Repository practices

- Commit source files and configuration.
- Keep generated build products and node_modules out of Git.
- Use Git LFS for large binary assets if needed.
- Keep the launcher in its own repository.
- Do not store credentials or API keys in source files.
