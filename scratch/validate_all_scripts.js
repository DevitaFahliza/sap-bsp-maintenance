const fs = require('fs');

const content = fs.readFileSync('pages/mekanik_wo_detail/layout.htm', 'utf8');
const scriptMatches = content.match(/<script[\s\S]*?<\/script>/gi);

scriptMatches.forEach((scriptTag, idx) => {
    let js = scriptTag.replace(/<script[^>]*>/i, '').replace(/<\/script>/i, '');
    
    // Replace ABAP tags properly
    // Handle <% IF ... %> ... <% ENDIF. %>
    js = js.replace(/<%\s*IF[\s\S]*?ENDIF\.\s*%>/gi, '/* abap if */');
    js = js.replace(/<%=[\s\S]*?%>/g, '"dummy"');
    js = js.replace(/<%.*?%>/g, '/* abap */');

    try {
        new Function(js);
        console.log(`Script #${idx+1}: VALID!`);
    } catch (e) {
        console.error(`Script #${idx+1} ERROR:`, e.message);
    }
});
