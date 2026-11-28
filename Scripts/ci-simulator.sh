#!/usr/bin/env bash
# Imprime el UDID del simulador para las pruebas de CI: el "iPhone 17" del iOS más nuevo
# (tiene Dynamic Island, como el iPhone 15) o, si no está, el primer iPhone de ese iOS.
set -euo pipefail

pick=$(xcrun simctl list devices available --json | jq -r '
  [ .devices | to_entries[]
    | select(.key | test("\\.SimRuntime\\.iOS-[0-9]+(-[0-9]+)*$"))
    | (.key | sub(".*\\.iOS-"; "")) as $v
    | { version: ($v | split("-") | map(tonumber)),
        label: ($v | gsub("-"; ".")),
        phones: [ .value[] | select(.name | startswith("iPhone")) ] }
    | select(.phones | length > 0) ]
  | sort_by(.version) | last // empty
  | .label as $label
  | ([ .phones[] | select(.name == "iPhone 17") ] + .phones) | first
  | "\(.udid)\t\(.name)\t\($label)"')

if [ -z "$pick" ]; then
  echo "error: no hay ningún simulador de iPhone disponible (xcrun simctl list devices available)" >&2
  exit 1
fi
IFS=$'\t' read -r udid name ios <<<"$pick"
echo "Simulador: $name, iOS $ios ($udid)" >&2
echo "$udid"
