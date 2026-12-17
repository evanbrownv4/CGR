#!/usr/bin/env bash
# Renders the PBRT-v4 reference images used by the report (run from anywhere):
#   PBRT=/path/to/pbrt [IMGTOOL=/path/to/imgtool] source/tools/renderPbrtReferences.sh [--spp N]
# Currently: scenes/sampler_ref.pbrt -> output/sampler_ref_pbrt.pfm (+ .png preview, .log)
# for the sampler comparison (2.2.3). The reference is committed, so this only needs to
# be re-run if the sampler scene changes. Expect several minutes at 4096 spp.
set -u
cd "$(dirname "$0")/../.."
PBRT=${PBRT:-pbrt}
if ! command -v "$PBRT" >/dev/null 2>&1; then
    echo "error: PBRT-v4 executable '$PBRT' not found; set PBRT=/path/to/pbrt" >&2
    exit 1
fi
args=()
if [ "${1:-}" = "--spp" ] && [ -n "${2:-}" ]; then args=(--spp "$2"); fi
if [ -z "${IMGTOOL:-}" ]; then
    pbrt_dir=$(dirname "$(command -v "$PBRT")")
    for c in "$pbrt_dir/imgtool" "$HOME/pbrt-v4/build/imgtool"; do
        if [ -x "$c" ]; then IMGTOOL=$c; break; fi
    done
fi
mkdir -p output
failed=0
for scene in sampler_ref; do
    out="output/${scene}_pbrt"
    echo "== PBRT-v4: scenes/$scene.pbrt -> $out.pfm"
    start=$(date +%s)
    "$PBRT" "${args[@]}" --outfile "$out.pfm" "scenes/$scene.pbrt" > "$out.log" 2>&1
    code=$?
    echo "pbrt exit code: $code ($(( $(date +%s) - start )) s)" >> "$out.log"
    if [ $code -ne 0 ] || [ ! -f "$out.pfm" ]; then
        echo "   FAILED (exit code $code), see $out.log"
        failed=$((failed + 1))
        continue
    fi
    if [ -n "${IMGTOOL:-}" ] && [ -x "$IMGTOOL" ]; then
        "$IMGTOOL" convert "$out.pfm" --outfile "$out.png" >/dev/null 2>&1 || echo "   (imgtool could not write the PNG preview)"
    fi
    echo "   done in $(( $(date +%s) - start )) s"
done
exit $failed
