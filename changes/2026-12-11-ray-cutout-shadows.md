### Ray shadows: cut-out surfaces cast their holes by ray (#1421), and shadows off are off by ray (#1431)

- A cut-out surface (an alpha-tested material) cast a solid shadow by ray: every instance went into the structure as opaque. Its instance is now not opaque, and the shadow ray tests each of its triangles against the texture's coverage. The coverage is one bit per texel at the mip level nearest 512, kept by `vktexture`. The triangles' UVs and the coverage are in a new storage buffer at binding 5 of the world set (`ae3d.vkcuts`), so the shader needs no new texture binding.
- New shader intrinsics for a ray query's candidate hit: `ray_query_candidate_triangle`, `ray_query_candidate_custom_index`, `ray_query_candidate_primitive`, `ray_query_candidate_barycentrics`, `ray_query_confirm`.
- With the backend's shadows switched off, the rays stopped casting too. Before, the scene block still asked every pixel to trace (#1431).
- `test_alpha_mask` runs its cut-card shadow checks by ray: the cut card's shadow is 2723 of 5446 pixels, half the whole card, as the map's is (2795 of 5483).
