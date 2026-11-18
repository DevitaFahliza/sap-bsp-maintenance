const fs = require('fs');
const content = fs.readFileSync('pages/viewer/layout.htm', 'utf8');

// Let's see all <% IF ... %> and <% ELSEIF ... %> and <% ENDIF %>
const lines = content.split('\n');
console.log('Total lines:', lines.length);

// Let's check lines around 3000-8000
for (let i = 0; i < lines.length; i++) {
  const line = lines[i];
  if (line.includes('gv_tab') || line.includes('openKpiHelpModal') || line.includes('kpiHelpModal')) {
    console.log(`${i + 1}: ${line}`);
  }
}
