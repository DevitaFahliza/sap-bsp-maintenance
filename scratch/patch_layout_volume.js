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

const newKpis = `  var KPIS = [${eol}` +
`    {${eol}` +
`      k: "Availability Mesin",${eol}` +
`      key: "av",${eol}` +
`      w: 20,${eol}` +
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
`      k: "Volume WO Selesai",${eol}` +
`      key: "cwo",${eol}` +
`      w: 15,${eol}` +
`      tgt: 100,${eol}` +
`      floor: 20,${eol}` +
`      hi: true,${eol}` +
`      u: " WO",${eol}` +
`    },${eol}` +
`    {${eol}` +
`      k: "MTTR (Rata Durasi)",${eol}` +
`      key: "mttr",${eol}` +
`      w: 15,${eol}` +
`      tgt: 60,${eol}` +
`      floor: 360,${eol}` +
`      hi: false,${eol}` +
`      u: "m",${eol}` +
`    },${eol}` +
`    {${eol}` +
`      k: "Response Time (Z001)",${eol}` +
`      key: "resp",${eol}` +
`      w: 10,${eol}` +
`      tgt: 15,${eol}` +
`      floor: 120,${eol}` +
`      hi: false,${eol}` +
`      u: "m",${eol}` +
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

// 2. Add cwo to actualVal calculation
const oldActual = `      if (k.key === "av") actualVal = typeof cur.av !== "undefined" ? cur.av : 98.5;${eol}` +
`      else if (k.key === "pm") actualVal = typeof cur.pm !== "undefined" ? cur.pm : 100;${eol}` +
`      else if (k.key === "resp") actualVal = typeof cur.resp !== "undefined" ? cur.resp : 10;`;

const newActual = `      if (k.key === "av") actualVal = typeof cur.av !== "undefined" ? cur.av : 98.5;${eol}` +
`      else if (k.key === "pm") actualVal = typeof cur.pm !== "undefined" ? cur.pm : 100;${eol}` +
`      else if (k.key === "cwo") actualVal = typeof cur.cwo !== "undefined" ? cur.cwo : 0;${eol}` +
`      else if (k.key === "resp") actualVal = typeof cur.resp !== "undefined" ? cur.resp : 10;`;

if (!content.includes(oldActual)) {
  console.error('ERROR: oldActual not found in layout.htm');
  process.exit(1);
}
content = content.replace(oldActual, newActual);

// 3. Update the Modal content to reflect the new Volume WO Selesai pillar
const oldModalPillars = `        <!-- 5. MTBF -->${eol}` +
`        <div class="p-3 rounded-xl border border-purple-200 bg-purple-50/40">${eol}` +
`          <div class="flex justify-between items-center mb-1">${eol}` +
`            <span class="font-extrabold text-slate-800 flex items-center gap-1.5">${eol}` +
`              <span class="w-2 h-2 rounded-full bg-purple-500"></span>${eol}` +
`              5. MTBF (Mean Time Between Failures)${eol}` +
`            </span>${eol}` +
`            <span class="px-2 py-0.5 rounded text-[10px] font-bold bg-purple-100 text-purple-800">Bobot 10%</span>${eol}` +
`          </div>${eol}` +
`          <p class="text-slate-600 text-[11px] leading-relaxed">${eol}` +
`            <b>Arti:</b> Keandalan mesin / rata-rata durasi mesin mampu beroperasi normal tanpa mengalami kerusakan breakdown.<br>${eol}` +
`            <b>Rumus:</b> <span class="font-mono bg-white px-1.5 py-0.5 rounded border border-slate-200 text-slate-700">Total Jam Operasi Bersih Mesin / Frekuensi Kejadian Breakdown</span><br>${eol}` +
`            <b>Standar:</b> Target 250 Jam | Floor 80 Jam (Data Riil SAP PM)${eol}` +
`          </p>${eol}` +
`        </div>`;

const newModalPillars = `        <!-- 3. Volume WO Selesai (Produktivitas) -->${eol}` +
`        <div class="p-3 rounded-xl border border-purple-200 bg-purple-50/40">${eol}` +
`          <div class="flex justify-between items-center mb-1">${eol}` +
`            <span class="font-extrabold text-slate-800 flex items-center gap-1.5">${eol}` +
`              <span class="w-2 h-2 rounded-full bg-purple-500"></span>${eol}` +
`              3. Volume WO Selesai (Produktivitas &amp; Beban Kerja)${eol}` +
`            </span>${eol}` +
`            <span class="px-2 py-0.5 rounded text-[10px] font-bold bg-purple-100 text-purple-800">Bobot 15%</span>${eol}` +
`          </div>${eol}` +
`          <p class="text-slate-600 text-[11px] leading-relaxed">${eol}` +
`            <b>Arti:</b> Apresiasi kuantitas kerja nyata teknisi yang rajin menyelesaikan tiket penanganan mesin (menghilangkan Volume Penalty).<br>${eol}` +
`            <b>Rumus:</b> <span class="font-mono bg-white px-1.5 py-0.5 rounded border border-slate-200 text-slate-700">Total Work Order Selesai TECO / CNF</span><br>${eol}` +
`            <b>Standar:</b> Target 100 WO | Floor 20 WO (Data Riil SAP PM)${eol}` +
`          </p>${eol}` +
`        </div>`;

if (!content.includes(oldModalPillars)) {
  console.error('ERROR: oldModalPillars not found in layout.htm');
  process.exit(1);
}
content = content.replace(oldModalPillars, newModalPillars);

// Update weight in Availability to 20% in modal
content = content.replace(
  `<span class="px-2 py-0.5 rounded text-[10px] font-bold bg-emerald-100 text-emerald-800">Bobot 25%</span>`,
  `<span class="px-2 py-0.5 rounded text-[10px] font-bold bg-emerald-100 text-emerald-800">Bobot 20%</span>`
);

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
console.log('SUCCESS: pages/viewer/layout.htm updated with Volume WO reward!');
