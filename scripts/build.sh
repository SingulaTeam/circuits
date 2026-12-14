#!/usr/bin/env bash
# Builds each circuit's constraint system (.r1cs) and witness graph (.graph)
# into build/. Needs circom and build-circuit on PATH, at the versions the
# README names, and `npm ci` run first.
set -euo pipefail
cd "$(dirname "$0")/.."

libs=(-l node_modules/circomlib/circuits -l node_modules/@zk-kit/binary-merkle-root.circom/src)
mkdir -p build
for source in circuits/*.circom; do
    name=$(basename "$source" .circom)
    circom "$source" --r1cs --O2 "${libs[@]}" -o build
    build-circuit "$source" "build/$name.graph" "${libs[@]}"
done
