// Checks a witness's public signals: the outputs, then the public inputs,
// right after the constant one at index 0.
import { readFileSync } from 'node:fs';

const [witnessFile, expectedFile] = process.argv.slice(2);
const witness = JSON.parse(readFileSync(witnessFile, 'utf8'));
const expected = JSON.parse(readFileSync(expectedFile, 'utf8'));
const got = witness.slice(1, 1 + expected.length);
const ok = expected.every((value, i) => value === got[i]);
console.log(`${ok ? 'ok  ' : 'FAIL'} public signals${ok ? '' : `: ${JSON.stringify(got)}`}`);
process.exit(ok ? 0 : 1);
