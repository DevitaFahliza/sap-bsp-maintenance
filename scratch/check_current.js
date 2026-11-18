const fs = require('fs');

const content = fs.readFileSync('pages/viewer/layout.htm', 'utf8');
const lines = content.split('\n');

console.log('Total lines:', lines.length);
console.log('Total bytes:', Buffer.byteLength(content, 'utf8'));

// Check <div> tags
let openDivs = 0;
let closeDivs = 0;
for (let i = 0; i < lines.length; i++) {
  const line = lines[i];
  const opens = (line.match(/<div\b/gi) || []).length;
  const closes = (line.match(/<\/div>/gi) || []).length;
  openDivs += opens;
  closeDivs += closes;
}
console.log(`Open divs: ${openDivs}, Close divs: ${closeDivs}`);

// Check if openKpiHelpModal exists
const kpiHelpCount = (content.match(/openKpiHelpModal/g) || []).length;
console.log(`openKpiHelpModal occurrences: ${kpiHelpCount}`);

// Check if kpiHelpModal element exists
const kpiHelpModalCount = (content.match(/id="kpiHelpModal"/g) || []).length;
console.log(`id="kpiHelpModal" occurrences: ${kpiHelpModalCount}`);

// Check KPIS array
const kpisMatch = content.match(/var\s+KPIS\s*=\s*\[([\s\S]*?)\];/);
if (kpisMatch) {
  console.log('KPIS definition found:');
  console.log(kpisMatch[0]);
} else {
  console.log('KPIS definition NOT found');
}
