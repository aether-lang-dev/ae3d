### A ground layer's roughness and scale change while it is drawn (#2118)

`core.model_set_layer_roughness(m, k, roughness)` and `core.model_set_layer_scale(m, k, scale)`, and the same of a material, change that number alone. The only way was `model_set_layer`, which names the layer's maps again and has the renderer read them and build its array anew, so a road could not be made wetter frame by frame.
