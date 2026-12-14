import { readFileSync } from 'node:fs';

let highest = -1n;
for (const name of readFileSync(0, 'utf8').split(/\s+/)) {
  const match = /^v(\d+)\.(\d+)\.(\d+)$/.exec(name);
  if (!match) continue;
  const [, major, minor, patch] = match;
  if (minor.length !== 1 || patch.length !== 1) throw new Error(`Invalid decimal tag: ${name}`);
  const value = BigInt(major + minor + patch);
  if (value > highest) highest = value;
}
if (highest < 0n) throw new Error('No stable version tag found');
const next = highest + 1n;
console.log(`v${next / 100n}.${next / 10n % 10n}.${next % 10n}`);
