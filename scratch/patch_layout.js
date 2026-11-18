const fs = require('fs');
const vm = require('vm');

let content = fs.readFileSync('pages/viewer/layout.htm', 'utf8');
const isCrlf = content.includes('\r\n');
const eol = isCrlf ? '\r\n' : '\n';

// 1. Update KPIS array
const oldKpis = `  var KPIS = [${eol}` +
`    {${eol}` +
`      k: "Availability",${eol}` +
`      key: "av",${eol}` +
`      w: 25,${eol}` +
`      tgt: 97,${eol}` +
`      floor: 92,${eol}` +
`      hi: true,${eol}` +
`      u: "%",${eol}` +
`    },${eol}` +
`    {${eol}` +
`      k: "PM Compliance",${eol}` +
`      key: "pm",${eol}` +
`      w: 20,${eol}` +
`      tgt: 95,${eol}` +
`      floor: 80,${eol}` +
`      hi: true,${eol}` +
`      u: "%",${eol}` +
`    },${eol}` +
`    {${eol}` +
`      k: "MTTR (Minutes)",${eol}` +
`      key: "mttr",${eol}` +
`      w: 15,${eol}` +
`      tgt: 45,${eol}` +
`      floor: 90,${eol}` +
`      hi: false,${eol}` +
`      u: "m",${eol}` +
`    },${eol}` +
`    {${eol}` +
`      k: "Response Time",${eol}` +
`      key: "resp",${eol}` +
`      w: 10,${eol}` +
`      tgt: 10,${eol}` +
`      floor: 30,${eol}` +
`      hi: false,${eol}` +
`      u: "m",${eol}` +
`    },${eol}` +
`    {${eol}` +
`      k: "MTBF (Jam)",${eol}` +
`      key: "mtbf",${eol}` +
`      w: 10,${eol}` +
`      tgt: 250,${eol}` +
`      floor: 120,${eol}` +
`      hi: true,${eol}` +
`      u: "j",${eol}` +
`    },${eol}` +
`    {${eol}` +
`      k: "Repeat Failure",${eol}` +
`      key: "repeat",${eol}` +
`      w: 10,${eol}` +
`      tgt: 3,${eol}` +
`      floor: 15,${eol}` +
`      hi: false,${eol}` +
`      u: "%",${eol}` +
`    },${eol}` +
`    {${eol}` +
`      k: "Disiplin Log Data",${eol}` +
`      key: "data",${eol}` +
`      w: 10,${eol}` +
`      tgt: 95,${eol}` +
`      floor: 80,${eol}` +
`      hi: true,${eol}` +
`      u: "%",${eol}` +
`    },${eol}` +
`  ];`;

const newKpis = `  var KPIS = [${eol}` +
`    {${eol}` +
`      k: "Availability",${eol}` +
`      key: "av",${eol}` +
`      w: 25,${eol}` +
`      tgt: 95,${eol}` +
`      floor: 70,${eol}` +
`      hi: true,${eol}` +
`      u: "%",${eol}` +
`    },${eol}` +
`    {${eol}` +
`      k: "PM Compliance",${eol}` +
`      key: "pm",${eol}` +
`      w: 20,${eol}` +
`      tgt: 90,${eol}` +
`      floor: 0,${eol}` +
`      hi: true,${eol}` +
`      u: "%",${eol}` +
`    },${eol}` +
`    {${eol}` +
`      k: "MTTR (Minutes)",${eol}` +
`      key: "mttr",${eol}` +
`      w: 15,${eol}` +
`      tgt: 60,${eol}` +
`      floor: 360,${eol}` +
`      hi: false,${eol}` +
`      u: "m",${eol}` +
`    },${eol}` +
`    {${eol}` +
`      k: "Response Time",${eol}` +
`      key: "resp",${eol}` +
`      w: 10,${eol}` +
`      tgt: 15,${eol}` +
`      floor: 120,${eol}` +
`      hi: false,${eol}` +
`      u: "m",${eol}` +
`    },${eol}` +
`    {${eol}` +
`      k: "MTBF (Jam)",${eol}` +
`      key: "mtbf",${eol}` +
`      w: 10,${eol}` +
`      tgt: 250,${eol}` +
`      floor: 80,${eol}` +
`      hi: true,${eol}` +
`      u: "j",${eol}` +
`    },${eol}` +
`    {${eol}` +
`      k: "Repeat Failure",${eol}` +
`      key: "repeat",${eol}` +
`      w: 10,${eol}` +
`      tgt: 3,${eol}` +
`      floor: 20,${eol}` +
`      hi: false,${eol}` +
`      u: "%",${eol}` +
`    },${eol}` +
`    {${eol}` +
`      k: "Disiplin Log Data",${eol}` +
`      key: "data",${eol}` +
`      w: 10,${eol}` +
`      tgt: 95,${eol}` +
`      floor: 50,${eol}` +
`      hi: true,${eol}` +
`      u: "%",${eol}` +
`    },${eol}` +
`  ];`;

if (!content.includes(oldKpis)) {
  console.error('ERROR: oldKpis not found in layout.htm');
  process.exit(1);
}
content = content.replace(oldKpis, newKpis);

// 2. Update modal descriptions
const oldModalTexts = [
  { from: `Target 97% | Floor 92% (Data Riil SAP PM)`, to: `Target 95% | Floor 70% (Data Riil SAP PM)` },
  { from: `Target 95% | Floor 80% (Data Riil SAP PM)`, to: `Target 90% | Floor 0% (Skor Berjenjang Adil, Data Riil SAP PM)` },
  { from: `Target 45 Menit | Floor 90 Menit (Makin cepat makin bagus, Data Riil SAP AFRU)`, to: `Target 60 Menit | Floor 360 Menit / 6 Jam (Data Riil SAP AFRU)` },
  { from: `Target 10 Menit | Floor 30 Menit (Makin cepat makin bagus, Data Riil SAP PM)`, to: `Target 15 Menit | Floor 120 Menit / 2 Jam (Data Riil SAP PM)` },
  { from: `Target 250 Jam | Floor 120 Jam (Makin tinggi makin baik, Data Riil SAP PM)`, to: `Target 250 Jam | Floor 80 Jam (Data Riil SAP PM)` },
  { from: `Target 3% | Floor 15% (Makin rendah makin baik, Data Riil SAP PM)`, to: `Target 3% | Floor 20% (Data Riil SAP PM)` },
  { from: `Target 95% | Floor 80% (Data Riil SAP PM)`, to: `Target 95% | Floor 50% (Data Riil SAP PM)` },
];

oldModalTexts.forEach(({ from, to }) => {
  if (content.includes(from)) {
    content = content.replace(from, to);
    console.log(`Replaced: ${from}`);
  } else {
    console.warn(`Warning: text not found: ${from}`);
  }
});

// VALIDATE TAG BALANCE
const openDivs = (content.match(/<div\b/gi) || []).length;
const closeDivs = (content.match(/<\/div>/gi) || []).length;
console.log('Open divs:', openDivs, 'Close divs:', closeDivs);
if (openDivs !== closeDivs) {
  console.error('FATAL: Div mismatch in layout.htm!');
  process.exit(1);
}

// VALIDATE SCRIPT 11 SYNTAX
const scriptRegex = /<script\b[^>]*>([\s\S]*?)<\/script>/gi;
let match, count = 0;
while ((match = scriptRegex.exec(content)) !== null) {
  count++;
  if (count === 11) {
    const cleaned = match[1].replace(/<%=[\s\S]*?%>/g, '"test"').replace(/<%[\s\S]*?%>/g, '');
    try {
      new vm.Script(cleaned);
      console.log('Script 11 validated with ZERO errors!');
    } catch(err) {
      console.error('FATAL: Script 11 error:', err.message);
      process.exit(1);
    }
  }
}

fs.writeFileSync('pages/viewer/layout.htm', content, 'utf8');
console.log('SUCCESS: pages/viewer/layout.htm updated and verified!');
