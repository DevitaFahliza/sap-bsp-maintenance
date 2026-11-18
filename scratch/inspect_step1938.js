const fs = require('fs');
const readline = require('readline');

async function checkStep1938Full() {
  const fileStream = fs.createReadStream('C:/Users/it-07/.gemini/antigravity-ide/brain/fb2c876a-1fb7-43be-889b-a1c321ca28b1/.system_generated/logs/transcript.jsonl');
  const rl = readline.createInterface({ input: fileStream, crlfDelay: Infinity });
  for await (const line of rl) {
    if (line.trim()) {
      try {
        const obj = JSON.parse(line);
        if (obj.step_index === 1938) {
          const tc = obj.tool_calls[0];
          const chunks = JSON.parse(tc.args.ReplacementChunks);
          chunks.forEach((c, idx) => {
            console.log('Chunk ' + (idx + 1) + ': StartLine=' + c.StartLine + ', EndLine=' + c.EndLine);
            console.log('TargetContent:\n' + c.TargetContent);
            console.log('ReplacementContent:\n' + c.ReplacementContent);
            console.log('---');
          });
        }
      } catch(e) { console.error(e); }
    }
  }
}
checkStep1938Full();
