const fs = require('fs');
const readline = require('readline');

async function printSteps() {
  const fileStream = fs.createReadStream('C:/Users/it-07/.gemini/antigravity-ide/brain/fb2c876a-1fb7-43be-889b-a1c321ca28b1/.system_generated/logs/transcript.jsonl');
  const rl = readline.createInterface({ input: fileStream, crlfDelay: Infinity });
  for await (const line of rl) {
    if (line.trim()) {
      try {
        const obj = JSON.parse(line);
        if (obj.step_index >= 2070 && obj.step_index <= 2200) {
          console.log(`[${obj.step_index}] ${obj.type}: ${(obj.content || '').substring(0, 150)}`);
          if (obj.tool_calls) {
            console.log('  tools:', obj.tool_calls.map(t => t.function.name).join(', '));
          }
        }
      } catch (e) {}
    }
  }
}
printSteps();
