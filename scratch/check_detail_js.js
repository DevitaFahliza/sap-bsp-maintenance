const fs = require('fs');

const content = fs.readFileSync('pages/mekanik_wo_detail/layout.htm', 'utf8');
const scriptMatches = content.match(/<script[\s\S]*?<\/script>/gi);

if (scriptMatches) {
    scriptMatches.forEach((scriptTag, idx) => {
        console.log(`\n=== SCRIPT TAG #${idx+1} ===`);
        const js = scriptTag.replace(/<script[^>]*>/i, '').replace(/<\/script>/i, '');
        const cleanJs = js.replace(/<%=[\s\S]*?%>/g, '"dummy"').replace(/<%.*?%>/g, '');
        try {
            new Function(cleanJs);
            console.log('Valid JS syntax!');
        } catch (err) {
            console.error('Syntax Error:', err.message);
        }
    });
}
