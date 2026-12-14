// Print upstream's spectrum pairs and foam texture checksums in the format of tests/parity_test.src.
const fs = require('fs'), path = require('path');
const load = (f, n) => Function(fs.readFileSync(path.join(__dirname, '../vendor/upstream', f), 'utf8') + ';return ' + n)();
const spec = load('spectrum.js', 'OceanSpectrum'), foam = load('foam.js', 'OceanFoam');
for (const [speed, heading, fetchKm, wavelength, automatic] of [[13, 45, 35, 38, false], [0, 0, 35, 38, false], [3, 200, 5, 1, false], [25, 315, 150, 200, false], [18, 90, 80, 38, true]]) {
  const { pairs, peakLength } = spec.generate({ speed, heading, fetchKm, wavelength, automatic });
  for (let i = 0; i < pairs.length; i++) process.stdout.write(pairs[i].toExponential(8) + '\n');
  console.log('peak ' + peakLength.toExponential(8));
}
foam.generate(256).forEach(b => console.log(b));
