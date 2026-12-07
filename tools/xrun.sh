#!/bin/sh
# Runs Godot under Xvfb with the software Vulkan driver (lavapipe) when no GPU
# is present (CI / cloud containers). Usage: tools/xrun.sh WxH <godot args...>
RES=${1:-1920x1080}; shift
[ -f /opt/lavapipe/lvp_icd.json ] && export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json
exec xvfb-run -a -s "-screen 0 ${RES}x24" ${GODOT:-godot} --path "$(dirname "$0")/.." --resolution "$RES" --rendering-method forward_plus "$@"
