#!/usr/bin/env bash
# Builds the circuits and checks that the build reproduces the published
# artifacts (CHECKSUMS), and that the witness graph and the constraint system
# agree on a real input. Needs circom, build-circuit and calc-witness on PATH.
set -euo pipefail
cd "$(dirname "$0")/.."

scripts/build.sh
node scripts/checksums.mjs

# The graph's witness for the test input must satisfy the constraints, with
# the public signals the test expects.
calc-witness build/singula-right.graph test/input.json build/test.wtns
npx --no-install snarkjs wtns check build/singula-right.r1cs build/test.wtns
npx --no-install snarkjs wtns export json build/test.wtns build/test.wtns.json
node scripts/public-signals.mjs build/test.wtns.json test/public.json

# The same leaf one second after its term: the constraints must refuse it.
calc-witness build/singula-right.graph test/lapsed.json build/lapsed.wtns
if npx --no-install snarkjs wtns check build/singula-right.r1cs build/lapsed.wtns > /dev/null 2>&1; then
    echo "FAIL a lapsed leaf satisfies the constraints"
    exit 1
fi
echo "ok   a lapsed leaf is refused"
