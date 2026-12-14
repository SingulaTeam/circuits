// Checks build/ against CHECKSUMS.
//
// A witness graph ends with its metadata and, in its last 8 bytes, the
// offset where the metadata starts. The metadata's map of input names comes
// out in a different order from build to build, so a graph is compared by
// everything before it: the nodes, which fix the computation.
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';

const sha256 = (bytes) => createHash('sha256').update(bytes).digest('hex');

function graphNodes(bytes) {
	const magic = 'wtns.graph.001';
	if (bytes.subarray(0, magic.length).toString() !== magic) {
		throw new Error('not a wtns.graph.001 witness graph');
	}
	const metadata = Number(bytes.readBigUInt64LE(bytes.length - 8));
	if (metadata <= magic.length || metadata > bytes.length - 8) {
		throw new Error('the graph has no metadata offset at its end');
	}
	return bytes.subarray(0, metadata);
}

let failed = false;
for (const line of readFileSync('CHECKSUMS', 'utf8').split('\n')) {
	if (line.trim() === '' || line.startsWith('#')) continue;
	const [want, file] = line.trim().split(/\s+/);
	const bytes = readFileSync(file);
	const got = sha256(file.endsWith('.graph') ? graphNodes(bytes) : bytes);
	const ok = got === want;
	failed ||= !ok;
	console.log(`${ok ? 'ok  ' : 'FAIL'} ${file}${ok ? '' : `: ${got}, expected ${want}`}`);
}
process.exit(failed ? 1 : 0);
