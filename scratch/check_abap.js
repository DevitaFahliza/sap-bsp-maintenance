const fs = require('fs');

const content = fs.readFileSync('pages/viewer/oninitialization.abap', 'utf8');
const lines = content.split('\n');

console.log('Total ABAP lines:', lines.length);

// Count IF / ENDIF
let openIfs = 0;
let closeIfs = 0;
let openLoops = 0;
let closeLoops = 0;
let openCases = 0;
let closeCases = 0;

lines.forEach((line) => {
  const l = line.trim();
  if (l.startsWith('"') || l.startsWith('*')) return;

  if (/\bIF\b/i.test(l) && !/\bENDIF\b/i.test(l) && !/\bELSEIF\b/i.test(l)) openIfs++;
  if (/\bENDIF\b/i.test(l)) closeIfs++;
  if (/\bLOOP\b/i.test(l) && !/\bENDLOOP\b/i.test(l)) openLoops++;
  if (/\bENDLOOP\b/i.test(l)) closeLoops++;
  if (/\bCASE\b/i.test(l) && !/\bENDCASE\b/i.test(l)) openCases++;
  if (/\bENDCASE\b/i.test(l)) closeCases++;
});

console.log(`IF statements: Open=${openIfs}, Close=${closeIfs}`);
console.log(`LOOP statements: Open=${openLoops}, Close=${closeLoops}`);
console.log(`CASE statements: Open=${openCases}, Close=${closeCases}`);
