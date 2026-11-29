# Main-8 anatomy upgrades (free tools: Blender 5 as a Python module + numpy/scipy/opencv)

Same characters, colours, proportions, rig (bones, pivots, facing) and budgets
(12000 triangles, 1024 textures). Run from a checkout that has the original toys in ORIG.

- rebuild.py <model> <out> : remesh, big-scale rounding toward a smoothed proxy (body a lot,
  face hardly, paws a little), painted-facet evening in the colour, new UVs, re-baked
  albedo/emit/normal, skin weights carried over from the original. Used for Remy.
- direct.py <model> <out> : keeps the toy's own mesh, UVs and textures (faces stay exact) and
  only moves vertices: shape changes from shapes.py, rounding, light smoothing. Used for Wanda.
- shapes.py : per-toy shape changes (dress flare, hat/hair growth).
- cfg.json : the settings each toy shipped with ("<model>" for rebuild.py, "<model>:direct" for direct.py).
