# Synchronization validation, by the name the installed layer reads: layers
# of 1.4.341 on take VK_LAYER_VALIDATE_SYNC=1 and warn, once a suite, that
# VK_LAYER_ENABLES is deprecated; older ones know only VK_LAYER_ENABLES. The
# layer's manifest says which it is; where none is found, both names.
sync_layer_version() {
    local manifest dir paths
    local -a dirs
    paths="${VK_LAYER_PATH:-}"
    case "$paths" in
        [a-zA-Z]:*|*';'*) IFS=';' read -ra dirs <<< "$paths" ;;
        *) IFS=: read -ra dirs <<< "$paths" ;;
    esac
    if [ -z "$paths" ]; then
        dirs=(/usr/share/vulkan/explicit_layer.d \
                    /usr/local/share/vulkan/explicit_layer.d \
                    /etc/vulkan/explicit_layer.d)
    fi
    for dir in "${dirs[@]}"; do
        manifest="$dir/VkLayer_khronos_validation.json"
        [ -f "$manifest" ] || continue
        sed -n 's/.*"api_version" *: *"\([0-9.]*\)".*/\1/p' "$manifest" | head -1
        return
    done
}
SYNC_OLD="VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT"
SYNC_NEW="VK_LAYER_VALIDATE_SYNC=1"
case "$(sync_layer_version)" in
    "") SYNC_VALIDATION="$SYNC_OLD $SYNC_NEW" ;;
    1.[0-3].*|1.4.[0-9]|1.4.[0-9][0-9]|1.4.[0-2][0-9][0-9]|1.4.3[0-3][0-9]|1.4.340) SYNC_VALIDATION="$SYNC_OLD" ;;
    *) SYNC_VALIDATION="$SYNC_NEW" ;;
esac

# Aether, GCC/Clang and MSVC can all return success with diagnostics.
build_has_warnings() {
    grep -Eiq 'warning:|warning\[|warning [A-Z]+[0-9]+:'
}

# Some callbacks omit the Validation prefix or wrap the VUID onto a new line.
validation_messages() {
    grep -Ei 'Validation (Performance )?(Warning|Error)|VUID-|SYNC-HAZARD-|\[streamline\]\[(warn|error)\]|carries a custom GLSL shader, which the Vulkan backend cannot compile' || :
}
