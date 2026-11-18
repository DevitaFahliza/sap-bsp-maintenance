const fs = require('fs');

const content = fs.readFileSync('pages/viewer/layout.htm', 'utf8');

// Find all script blocks
const scriptRegex = /<script\b[^>]*>([\s\S]*?)<\/script>/gi;
let match;
let count = 0;
while ((match = scriptRegex.exec(content)) !== null) {
  count++;
  const jsCode = match[1];
  if (!jsCode.trim()) continue;
  
  // Replace BSP tags with harmless tokens
  const cleanedJs = jsCode
    .replace(/<%=[\s\S]*?%>/g, '"dummy"')
    .replace(/<%[\s\S]*?%>/g, '');
    
  try {
    new Function(cleanedJs);
    console.log(`Script block ${count} parsed OK (length: ${cleanedJs.length})`);
  } catch (err) {
    console.error(`Script block ${count} ERROR:`, err.message);
    // Find where the script starts in the file
    const fileUpToScript = content.substring(0, match.index);
    const startLine = fileUpToScript.split('\n').length;
    console.error(`Script block ${count} starts around file line: ${startLine}`);
  }
}
console.log(`Done scanning ${count} script blocks.`);
