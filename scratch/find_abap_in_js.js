const fs = require('fs');

const content = fs.readFileSync('pages/mekanik_wo_detail/layout.htm', 'utf8');
const scriptMatches = content.match(/<script[\s\S]*?<\/script>/gi);
const js = scriptMatches[6].replace(/<script[^>]*>/i, '').replace(/<\/script>/i, '');

// Find where < is in js that is not part of string
const lines = js.split('\n');
lines.forEach((l, idx) => {
    if (l.includes('<%') || l.includes('<')) {
        console.log(`Line ${idx+1}: ${l}`);
    }
});
