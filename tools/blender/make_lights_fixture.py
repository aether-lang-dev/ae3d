"""Build the .blend the lights-and-emission export test runs against (#1233).

    blender --background --factory-startup --python tools/blender/make_lights_fixture.py -- --out tests/fixtures/lights.blend
    blender --background tests/fixtures/lights.blend --python tools/blender/ae3d_export.py -- --out tests/fixtures/exported_lights

The .blend it writes is committed, as spin.blend is, and so is its export.

A pit garage's bay, as a game's look-dev set has it, lit after dark:

  Floor   a 6 m square, matte grey.
  Strip   a fluorescent tube in the ceiling, 1.2 m by 5 cm by 5 cm, its
          material emitting white at strength 20.
  Tube    the strip's light: an area light 1.2 m by 0.1 m just under the
          strip, 40 W, facing down.
  Bulb    a point light of 100 W over the floor's far corner.
  Lamp    a spot light of 200 W, a 60 degree cone, blend 0.25, aimed down.
"""

import bpy
import argparse
import math
import sys


def emissive_material(name, strength):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (0.9, 0.9, 0.9, 1.0)
    glow = bsdf.inputs.get("Emission Color") or bsdf.inputs.get("Emission")
    glow.default_value = (1.0, 1.0, 1.0, 1.0)
    bsdf.inputs["Emission Strength"].default_value = strength
    return material


def matte_material(name, grey):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (grey, grey, grey, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.9
    return material


def main(argv):
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene

    bpy.ops.mesh.primitive_plane_add(size=6.0, location=(0.0, 0.0, 0.0))
    floor = bpy.context.active_object
    floor.name = "Floor"
    floor.data.materials.append(matte_material("Concrete", 0.5))

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 3.0))
    strip = bpy.context.active_object
    strip.name = "Strip"
    strip.scale = (1.2, 0.05, 0.05)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    strip.data.materials.append(emissive_material("Fluorescent", 20.0))

    tube = bpy.data.lights.new("Tube", type="AREA")
    tube.energy = 40.0
    tube.shape = "RECTANGLE"
    tube.size = 1.2
    tube.size_y = 0.1
    tube_object = bpy.data.objects.new("Tube", tube)
    tube_object.location = (0.0, 0.0, 2.95)
    scene.collection.objects.link(tube_object)

    bulb = bpy.data.lights.new("Bulb", type="POINT")
    bulb.energy = 100.0
    bulb_object = bpy.data.objects.new("Bulb", bulb)
    bulb_object.location = (2.0, 2.0, 2.5)
    scene.collection.objects.link(bulb_object)

    lamp = bpy.data.lights.new("Lamp", type="SPOT")
    lamp.energy = 200.0
    lamp.spot_size = math.radians(60.0)
    lamp.spot_blend = 0.25
    lamp_object = bpy.data.objects.new("Lamp", lamp)
    lamp_object.location = (-2.0, -2.0, 2.5)
    scene.collection.objects.link(lamp_object)

    bpy.ops.wm.save_as_mainfile(filepath=args.out)
    return 0


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    sys.exit(main(argv))
