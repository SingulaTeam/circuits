# Singula circuits

The zero-knowledge circuits of the [Singula](https://singula.network) protocol, and a build that shows the artifacts in use were made from them.

Clients prove with these circuits, the Rust SDK ships their compiled forms, and the settlement contract checks the proofs on chain. Anyone can rebuild the artifacts here and compare their hashes with the published ones.

## SingulaRight

[`circuits/singula-right.circom`](circuits/singula-right.circom) proves a slot's right to one day of service without saying whose slot it is.

The subscriber registry keeps every slot's identity in a Lean incremental Merkle tree. Each leaf carries the subscription's term in service time:

```text
leaf = Poseidon3(identityCommitment, start, end)
```

A proof shows that the prover knows the secret behind some leaf whose term covers the window, `start < windowEnd ≤ end`. It reveals the tree's root and a nullifier, one per slot per window, and nothing about which leaf it is. Two windows' nullifiers cannot be linked. Leaves are never removed: a lapsed leaf stays in the tree and simply stops proving.

The identity, the tree and the nullifier are Semaphore v4's.

| Signal | | |
| --- | --- | --- |
| `secret` | private | The identity's Baby Jubjub secret scalar. |
| `start`, `end` | private | The leaf's term, in service time. |
| `merkleProofLength`, `merkleProofIndex`, `merkleProofSiblings[32]` | private | The leaf's path to the root. |
| `merkleRoot` | public output | The registry's root the proof is for. |
| `nullifier` | public output | `Poseidon2(scope, secret)`. |
| `message` | public input | Bound into the proof. The settlement sets it to `keccak256("singula-right-v4" ‖ scope ‖ 0x02 ‖ x ‖ y ‖ tagCommit) >> 8`, which ties the proof to the right's P-256 key and tag commitment. |
| `scope` | public input | `3 · 2¹²⁸ + window · 2⁶⁴`. |
| `windowEnd` | public input | The service time at the end of the window, which the settlement computes itself. |

The public signals are in that order: `merkleRoot, nullifier, message, scope, windowEnd`. The tree is 32 levels deep, and the circuit has 9 964 constraints.

## Artifacts

| Artifact | SHA-256 | |
| --- | --- | --- |
| `singula-right.r1cs` | `7ec194ca8ba1f1a9f7b7c74fc20834aa3e7b175546f66a957d9aef6d67597baa` | Built here. |
| `singula-right.graph` | `fcf2a6a33df8d6eee603bf79d424d5c863e40796d70e5ab785acb55c16a8944e`, over its nodes | Built here. The Rust SDK ships it as `zk/singula-right-32.graph`. |
| Proving key | `40867ee28572e088db2e880ce86cc728ae2181e66789f617210240f160f4e637` | The key the network launched with. It ships with the Rust SDK as `zk/singula-right-32.zkey`. |

The settlement names the proving key for every window on chain: `RightVerifiers.verifierAt(window).provingKeyHash()` is the SHA-256 of the zkey file. A new key takes effect from a window on, without a new release of anything that proves.

Every key is published as a release of this repository, at an address made from its hash:

```text
https://github.com/SingulaTeam/circuits/releases/download/key-<sha256>/singula-right-32.zkey
```

`<sha256>` is the hash the chain names, in lowercase hex. A client that does not carry the key a window needs downloads it from there once and keeps it. The Rust SDK does this by itself, and an application can point it at a mirror instead. The source need not be trusted: a client checks the file against the hash on chain before it proves with it.

A witness graph ends with metadata whose order of input names differs from one build to the next, so a graph is compared by its nodes. [`scripts/checksums.mjs`](scripts/checksums.mjs) shows how.

## Building and checking

You need:

- Node 22;
- [circom](https://github.com/iden3/circom) 2.2.2;
- `build-circuit` and `calc-witness` from [circom-witnesscalc](https://github.com/iden3/circom-witnesscalc) at `build-circuit/v0.1.1`. That is the last release that writes the `wtns.graph.001` format the SDKs read. Building it needs `protoc` and `libclang`.

```sh
cargo install --locked --git https://github.com/iden3/circom --tag v2.2.2 circom
cargo install --locked --git https://github.com/iden3/circom-witnesscalc --rev 2369d75454d74db4fd00e558b558e8c2c4287d85 build-circuit
cargo install --locked --git https://github.com/iden3/circom-witnesscalc --rev 2369d75454d74db4fd00e558b558e8c2c4287d85 circom-witnesscalc --bin calc-witness

npm ci --ignore-scripts
scripts/check.sh
```

[`scripts/check.sh`](scripts/check.sh) builds every circuit into `build/` and checks three things:

- the build matches [`CHECKSUMS`](CHECKSUMS);
- the graph's witness for [`test/input.json`](test/input.json) satisfies the constraints, with the public signals in [`test/public.json`](test/public.json);
- the same leaf one second after its term ([`test/lapsed.json`](test/lapsed.json)) does not satisfy them.

CI runs the same script on every pull request.

## Changing a circuit

A change to a circuit's constraints makes a new constraint system. It then needs a new trusted setup, a new verifier on chain and a new graph in every SDK. Renaming things or rewording comments leaves the constraint system as it is. `scripts/check.sh` tells the two kinds of change apart: if `CHECKSUMS` still matches, the constraints did not change.

## License

Licensed under either of [Apache License, Version 2.0](LICENSE-APACHE) or [MIT license](LICENSE-MIT) at your option. The libraries the build takes from npm keep their own licenses. [NOTICE](NOTICE) names the work this repository builds on.

Unless you explicitly state otherwise, any contribution intentionally submitted for inclusion in this repository by you, as defined in the Apache-2.0 license, shall be dual licensed as above, without any additional terms or conditions.
