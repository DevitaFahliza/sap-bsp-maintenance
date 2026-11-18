const fs = require('fs');
const content = fs.readFileSync('pages/mekanik_wo_detail/layout.htm', 'utf8');

const scriptMatches = content.match(/<script[\s\S]*?<\/script>/gi);
if (scriptMatches) {
    scriptMatches.forEach((scriptTag, idx) => {
        console.log(`\n=== SCRIPT TAG #${idx+1} ===`);
        const js = scriptTag.replace(/<script[^>]*>/i, '').replace(/<\/script>/i, '');
        // Check for lines with regex
        const lines = js.split('\n');
        lines.forEach((l, lIdx) => {
            if (l.includes('/') && !l.trim().startsWith('//') && !l.trim().startsWith('/*') && !l.trim().startsWith('*')) {
                // Potential regex or division
                if (l.match(/\/[^\/\s]/)) {
                    console.log(`Line ${lIdx+1} (len ${l.length}): ${l.trim()}`);
                }
            }
        });
    });
}
