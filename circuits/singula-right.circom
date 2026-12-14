pragma circom 2.1.5;

include "babyjub.circom";
include "poseidon.circom";
include "binary-merkle-root.circom";
include "comparators.circom";
include "bitify.circom";

// SingulaRight: a slot's right to one day of service, proved anonymously.
//
// The subscriber registry keeps every slot's identity in a Lean incremental
// Merkle tree, each leaf carrying its subscription's term in service time:
//
//     leaf = Poseidon3(identityCommitment, start, end)
//
// A proof shows that the prover knows the secret behind some leaf of the
// tree whose term covers the window being claimed,
//
//     start < windowEnd <= end
//
// where windowEnd is the service time at the end of the window, which the
// settlement contract computes itself. It reveals the tree's root and a
// nullifier, Poseidon2(scope, secret), and nothing about which leaf: one
// nullifier per slot per window, unlinkable across windows.
//
// A holder's subscriptions follow one another ([s1, e1), [e1, e2), ...), so
// for any windowEnd at most one leaf per slot is alive; a renewal may carry
// a new identity without giving two rights in one window. Leaves are never
// removed: a lapsed leaf stays in the tree and simply stops proving.
//
// Everything else is Semaphore v4: the identity (a Baby Jubjub key, its
// commitment Poseidon2 of the public key), the tree and the nullifier.
// `message` is bound into the proof unconstrained, as in Semaphore; the
// settlement sets it to a hash of the right's key and tag commitment, so
// nobody can attach their own to another's proof.
//
// Public signals, in order: merkleRoot, nullifier (outputs), then message,
// scope, windowEnd.
template SingulaRight(MAX_DEPTH) {
    signal input secret;
    signal input start, end;
    signal input merkleProofLength, merkleProofIndex, merkleProofSiblings[MAX_DEPTH];
    signal input message;
    signal input scope;
    signal input windowEnd;

    signal output merkleRoot, nullifier;

    // As in Semaphore: the secret scalar is below Baby Jubjub's subgroup order.
    var l = 2736030358979909402780800718157159386076813972158567259200215660948447373041;
    component isLessThan = LessThan(251);
    isLessThan.in <== [secret, l];
    isLessThan.out === 1;

    var Ax, Ay;
    (Ax, Ay) = BabyPbk()(secret);
    var identityCommitment = Poseidon(2)([Ax, Ay]);

    var leaf = Poseidon(3)([identityCommitment, start, end]);
    merkleRoot <== BinaryMerkleRoot(MAX_DEPTH)(leaf, merkleProofLength, merkleProofIndex, merkleProofSiblings);

    // All three fit 64 bits, so the comparisons cannot wrap around the field.
    _ = Num2Bits(64)(start);
    _ = Num2Bits(64)(end);
    _ = Num2Bits(64)(windowEnd);
    component started = LessThan(64);
    started.in <== [start, windowEnd];
    started.out === 1;
    component alive = GreaterEqThan(64);
    alive.in <== [end, windowEnd];
    alive.out === 1;

    nullifier <== Poseidon(2)([scope, secret]);

    // Binds the message into the proof, as Semaphore does.
    signal dummySquare <== message * message;
}

component main {public [message, scope, windowEnd]} = SingulaRight(32);
