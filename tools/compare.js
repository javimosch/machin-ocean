// compare two dumps line by line: relative tolerance (libm differs in the last bit), and amplitudes under
// 1e-7 m count as zero (waves running dead against the wind: cos^2s of a rounding residue)
const fs = require('fs');
const [a, b] = process.argv.slice(2).map(f => fs.readFileSync(f, 'utf8').trim().split('\n'));
let bad = 0, worst = 0, exact = 0;
for (let i = 0; i < Math.max(a.length, b.length); i++) {
  const x = Number(String(a[i]).replace('peak ', '')), y = Number(String(b[i]).replace('peak ', ''));
  const d = x === y || (Math.abs(x) < 1e-7 && Math.abs(y) < 1e-7) ? 0 : Math.abs(x - y) / Math.max(Math.abs(x), Math.abs(y));
  if (d === 0) exact++;
  if (!(d <= 3e-7)) bad++; else worst = Math.max(worst, d);
}
console.log(`parity: ${a.length} values, ${exact} exact, worst ${worst.toExponential(1)}, ${bad} mismatches`);
process.exit(bad || a.length !== b.length ? 1 : 0);
