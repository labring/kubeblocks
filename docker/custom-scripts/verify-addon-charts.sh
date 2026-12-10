#!/usr/bin/env bash
#
# Verify that a charts directory contains every chart archive referenced by the
# Addon CRs that the KubeBlocks Helm chart renders.
#
# Syntax: ./verify-addon-charts.sh KB_CHART_DIR CHARTS_DIR

set -euo pipefail

if [ $# -ne 2 ]; then
  echo "Syntax: ./verify-addon-charts.sh KB_CHART_DIR CHARTS_DIR" >&2
  exit 1
fi

kb_chart_dir="$1"
charts_dir="$2"
manifest="$(mktemp)"
trap 'rm -f "${manifest}"' EXIT

helm template kubeblocks "${kb_chart_dir}" --set addonChartLocationBase=file:// >"${manifest}"

mapfile -t chart_urls < <(awk '$1 == "chartLocationURL:" { print $2 }' "${manifest}" | sort -u)
if [ "${#chart_urls[@]}" -eq 0 ]; then
  echo "no Addon chartLocationURL rendered from ${kb_chart_dir}" >&2
  exit 1
fi

missing=0
for url in "${chart_urls[@]}"; do
  case "${url}" in
    file:///*.tgz) ;;
    *)
      echo "unexpected Addon chartLocationURL: ${url}" >&2
      missing=1
      continue
      ;;
  esac
  archive="${url#file:///}"
  if [ ! -f "${charts_dir}/${archive}" ]; then
    echo "missing addon chart: ${archive}" >&2
    missing=1
  fi
done

if [ "${missing}" -ne 0 ]; then
  exit 1
fi
echo "verified ${#chart_urls[@]} addon chart archives in ${charts_dir}"
