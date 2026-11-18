const fs = require('fs');

const content = fs.readFileSync('pages/mekanik/layout.htm', 'utf8');

// Find all script tags
const scriptMatches = content.match(/<script[\s\S]*?<\/script>/gi);

if (scriptMatches) {
    scriptMatches.forEach((scriptTag, idx) => {
        console.log(`\n=== SCRIPT TAG #${idx+1} ===`);
        // Remove <script> and </script>
        const js = scriptTag.replace(/<script[^>]*>/i, '').replace(/<\/script>/i, '');
        // Replace ABAP tags like <%= ... %> with dummy values
        const cleanJs = js.replace(/<%=[\s\S]*?%>/g, '"dummy"');
        try {
            new Function(cleanJs);
            console.log('Valid JS syntax!');
        } catch (err) {
            console.error('Syntax Error:', err.message);
        }
    });
}
