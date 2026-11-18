const fs = require('fs');
const content = fs.readFileSync('pages/viewer/layout.htm', 'utf8');

// Find all <script> tags
const scripts = content.match(/<script>([\s\S]*?)<\/script>/gi);
console.log('Total scripts found:', scripts ? scripts.length : 0);

if (scripts) {
  scripts.forEach((s, idx) => {
    let code = s.replace(/<script>/i, '').replace(/<\/script>/i, '');
    // remove BSP tags for validation
    code = code.replace(/<%[\s\S]*?%>/g, 'null');
    try {
      new Function(code);
      console.log(`Script ${idx + 1}: VALID`);
    } catch (e) {
      console.log(`Script ${idx + 1}: ERROR ->`, e.message);
    }
  });
}
