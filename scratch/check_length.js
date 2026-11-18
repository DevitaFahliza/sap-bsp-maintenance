const fs = require('fs');
const lines = fs.readFileSync('pages/mekanik/layout.htm', 'utf8').split('\n');

console.log('Total lines:', lines.length);
lines.forEach((l, idx) => {
    if (l.length > 200) {
        console.log(`Line ${idx+1} length=${l.length}: ${l.substring(0, 80)}...`);
    }
    // Also check for non-ascii characters
    for (let c of l) {
        if (c.charCodeAt(0) > 127) {
            console.log(`Line ${idx+1} has non-ascii char: code ${c.charCodeAt(0)} ('${c}') in line: ${l.trim().substring(0, 80)}`);
            break;
        }
    }
});
