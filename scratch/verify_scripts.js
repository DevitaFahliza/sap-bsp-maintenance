const fs = require('fs');
const vm = require('vm');

const content = fs.readFileSync('pages/viewer/layout.htm', 'utf8');
const scriptRegex = /<script\b[^>]*>([\s\S]*?)<\/script>/gi;
let match, count = 0;
let errors = 0;

while ((match = scriptRegex.exec(content)) !== null) {
  count++;
  const jsCode = match[1];
  if (!jsCode.trim()) continue;

  // Clean BSP expressions
  // <%= ... %> -> "string"
  // <% ... %> -> ""
  const cleaned = jsCode
    .replace(/<%=[\s\S]*?%>/g, '"test"')
    .replace(/<%[\s\S]*?%>/g, '');

  try {
    new vm.Script(cleaned);
    console.log(`Script ${count} OK (length: ${cleaned.length})`);
  } catch (err) {
    errors++;
    console.error(`Script ${count} Syntax Error: ${err.message}`);
    // Find approximate line
    const pre = content.substring(0, match.index);
    const startLine = pre.split('\n').length;
    console.error(`Starts at line ${startLine}`);
  }
}

console.log(`Verification finished. Total scripts: ${count}, Errors: ${errors}`);
