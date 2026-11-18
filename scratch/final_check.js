const fs = require('fs');
const content = fs.readFileSync('pages/viewer/layout.htm', 'utf8');
const openDivs = (content.match(/<div\b/gi) || []).length;
const closeDivs = (content.match(/<\/div>/gi) || []).length;

console.log('File size:', content.length, 'bytes');
console.log('Lines:', content.split('\n').length);
console.log('Open divs:', openDivs, 'Close divs:', closeDivs);
console.log('Modal trigger button found:', content.includes('window.cncOpenKpiModal()'));
console.log('Modal element found:', content.includes('id="cnc_kpi_modal_overlay"'));
console.log('KPIS pillars match:');
const m = content.match(/var\s+KPIS\s*=\s*\[([\s\S]*?)\];/);
if (m) console.log(m[0]);
