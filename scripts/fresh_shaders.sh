#!/usr/bin/env bash
# Writes every generated shader file as the sources now call for it, and
# leaves what changed as one patch, shaders.patch, in the directory given:
#
#   ./scripts/fresh_shaders.sh <directory>
#
# CI runs it where its check finds the checked-in files out of date
# (ci.sh, "Vulkan shaders regenerated"), and keeps the patch with the job's
# artifact, parity-diag. So a change to a shader can be pushed from a machine
# that cannot run the generators, and finished with
#
#   git apply shaders.patch
#
# It is run from the repository root, with glslang on PATH (scripts/glslang.sh).
# What it writes stays written: the suites after it run on the right shaders.
# The check that called it has failed the run already.
set -u
out="${1:?usage: fresh_shaders.sh <directory>}"
mkdir -p "$out"
status=0

# The generator, then the lit shaders with hooks in, which are made from what
# it wrote; then the texts the suites hold the generated GLSL against, which
# those suites write themselves.
for tool in generate_shaders impostor_spirv lit_hooks_test_spirv wheat_field_spirv; do
    if ./build.sh "tools/$tool.ae" "fresh_$tool" >"$out/$tool.log" 2>&1 && "./build/fresh_$tool" >>"$out/$tool.log" 2>&1; then
        rm -f "$out/$tool.log"
    else
        echo "fresh_shaders: $tool failed, see $tool.log"
        status=1
    fi
done
for suite in test_gpu_lit test_gpu_depth test_gpu_pick test_gpu_crowd test_gpu_ssr test_gpu_resolve; do
    if ./build.sh "tests/$suite.ae" "fresh_$suite" >"$out/$suite.log" 2>&1; then
        AE3D_GPU_WRITE_GOLDEN=1 "./build/fresh_$suite" >>"$out/$suite.log" 2>&1
        rm -f "$out/$suite.log"
    else
        echo "fresh_shaders: $suite does not build, see $suite.log"
        status=1
    fi
done

# New files too: a new shader has files git does not know yet.
git add --intent-to-add src tests examples >/dev/null 2>&1
git diff --binary -- src tests examples >"$out/shaders.patch"
echo "fresh_shaders: $(git diff --name-only -- src tests examples | wc -l | tr -d ' ') files in shaders.patch"
exit "$status"
