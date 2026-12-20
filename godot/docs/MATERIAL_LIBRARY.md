# VOXELIUM material library — Wilderness

This folder contains original procedural PBR-style shader materials authored for VOXELIUM. They are not ripped from Source 2 or another commercial game.

## Materials
- `shaders/forest_ground_pbr.gdshader`: layered soil, moss, small stones and dampness variation.
- `shaders/tree_bark_pbr.gdshader`: longitudinal bark grain, fine roughness variation, cracks and knot-like details.
- `shaders/canopy_leaf_pbr.gdshader`: leaf mottling, central vein, side-vein pattern and subtle wind deformation.

## Integration note
These shader resources are authored as reusable material assets. The current procedural scene script still assigns some materials inline; the next integration pass must assign these resources to the ground, trunk and leaf meshes and validate shader compilation in the target Godot version.

## Art direction
Use original materials with non-uniform color and surface detail. Do not copy proprietary Source 2 textures. For a production-quality result, combine these shaders with licensed 2K/4K albedo, normal, roughness and ambient-occlusion texture maps, then add mipmaps and anisotropic filtering. Keep 1K/2K material variants and reduced fog/texture settings available for the GTX/RTX 1660-class target.
