const fs = require('fs');
const vm = require('vm');

let content = fs.readFileSync('pages/viewer/layout.htm', 'utf8');
const isCrlf = content.includes('\r\n');
const eol = isCrlf ? '\r\n' : '\n';

// 1. Update K2 mapping
const oldK2Map = `      var sMtbf = found ? (typeof found.mtbf !== 'undefined' ? found.mtbf : 350) : 350;${eol}` +
`      return {${eol}` +
`        nik: found ? found.nik || ("K2_" + (idx + 1)) : "K2_" + (idx + 1),${eol}` +
`        name: offName,${eol}` +
`        pm: sPm,${eol}` +
`        resp: sResp,${eol}` +
`        data: sData,${eol}` +
`        safety: sSafety,${eol}` +
`        mttr: sMttr,${eol}` +
`        repeat: sRepeat,${eol}` +
`        av: sAv,${eol}` +
`        mtbf: sMtbf,${eol}` +
`        cwo: sCwo,${eol}` +
`        mnt: sMnt,${eol}` +
`      };`;

const newK2Map = `      var sMtbf = found ? (typeof found.mtbf !== 'undefined' ? found.mtbf : 350) : 350;${eol}` +
`      var sRes = found ? (typeof found.res !== 'undefined' ? found.res : 100) : 100;${eol}` +
`      var sWoTot = found ? found.wo_tot || 0 : 0;${eol}` +
`      return {${eol}` +
`        nik: found ? found.nik || ("K2_" + (idx + 1)) : "K2_" + (idx + 1),${eol}` +
`        name: offName,${eol}` +
`        pm: sPm,${eol}` +
`        resp: sResp,${eol}` +
`        data: sData,${eol}` +
`        safety: sSafety,${eol}` +
`        mttr: sMttr,${eol}` +
`        repeat: sRepeat,${eol}` +
`        av: sAv,${eol}` +
`        mtbf: sMtbf,${eol}` +
`        cwo: sCwo,${eol}` +
`        res: sRes,${eol}` +
`        wo_tot: sWoTot,${eol}` +
`        mnt: sMnt,${eol}` +
`      };`;

if (!content.includes(oldK2Map)) {
  console.error('ERROR: oldK2Map not found in layout.htm');
  process.exit(1);
}
content = content.replace(oldK2Map, newK2Map);

// 2. Update general plant mapping
const oldGenMap = `      var sMtbf = typeof t.mtbf !== 'undefined' ? t.mtbf : 350;${eol}` +
`      return {${eol}` +
`        nik: t.nik,${eol}` +
`        name: t.name,${eol}` +
`        pm: sPm,${eol}` +
`        resp: sResp,${eol}` +
`        data: sData,${eol}` +
`        safety: sSafety,${eol}` +
`        mttr: sMttr,${eol}` +
`        repeat: sRepeat,${eol}` +
`        av: sAv,${eol}` +
`        mtbf: sMtbf,${eol}` +
`        cwo: sCwo,${eol}` +
`        mnt: sMnt,${eol}` +
`      };`;

const newGenMap = `      var sMtbf = typeof t.mtbf !== 'undefined' ? t.mtbf : 350;${eol}` +
`      var sRes = typeof t.res !== 'undefined' ? t.res : 100;${eol}` +
`      var sWoTot = t.wo_tot || 0;${eol}` +
`      return {${eol}` +
`        nik: t.nik,${eol}` +
`        name: t.name,${eol}` +
`        pm: sPm,${eol}` +
`        resp: sResp,${eol}` +
`        data: sData,${eol}` +
`        safety: sSafety,${eol}` +
`        mttr: sMttr,${eol}` +
`        repeat: sRepeat,${eol}` +
`        av: sAv,${eol}` +
`        mtbf: sMtbf,${eol}` +
`        cwo: sCwo,${eol}` +
`        res: sRes,${eol}` +
`        wo_tot: sWoTot,${eol}` +
`        mnt: sMnt,${eol}` +
`      };`;

if (!content.includes(oldGenMap)) {
  console.error('ERROR: oldGenMap not found in layout.htm');
  process.exit(1);
}
content = content.replace(oldGenMap, newGenMap);

// 3. Update KPIS array
const oldKpiItem = `    {${eol}` +
`      k: \"Volume WO Selesai\",${eol}` +
`      key: \"cwo\",${eol}` +
`      w: 15,${eol}` +
`      tgt: 100,${eol}` +
`      floor: 20,${eol}` +
`      hi: true,${eol}` +
`      u: \" WO\",${eol}` +
`    },`;

const newKpiItem = `    {${eol}` +
`      k: \"Ketuntasan WO\",${eol}` +
`      key: \"res\",${eol}` +
`      w: 15,${eol}` +
`      tgt: 95,${eol}` +
`      floor: 70,${eol}` +
`      hi: true,${eol}` +
`      u: \"%\",${eol}` +
`    },`;

if (!content.includes(oldKpiItem)) {
  console.error('ERROR: oldKpiItem not found in layout.htm');
  process.exit(1);
}
content = content.replace(oldKpiItem, newKpiItem);

// 4. Update actualVal mapping
const oldActualVal = `      else if (k.key === \"cwo\") actualVal = typeof cur.cwo !== \"undefined\" ? cur.cwo : 0;`;
const newActualVal = `      else if (k.key === \"res\") actualVal = typeof cur.res !== \"undefined\" ? cur.res : 100;`;

if (!content.includes(oldActualVal)) {
  console.error('ERROR: oldActualVal not found in layout.htm');
  process.exit(1);
}
content = content.replace(oldActualVal, newActualVal);

// 5. Update modal text for Pillar 3
const oldModalP3 = `        <!-- 3. Volume WO Selesai (Produktivitas) -->${eol}` +
`        <div class=\"p-3 rounded-xl border border-purple-200 bg-purple-50/40\">${eol}` +
`          <div class=\"flex justify-between items-center mb-1\">${eol}` +
`            <span class=\"font-extrabold text-slate-800 flex items-center gap-1.5\">${eol}` +
`              <span class=\"w-2 h-2 rounded-full bg-purple-500\"></span>${eol}` +
`              3. Volume WO Selesai (Produktivitas &amp; Beban Kerja)${eol}` +
`            </span>${eol}` +
`            <span class=\"px-2 py-0.5 rounded text-[10px] font-bold bg-purple-100 text-purple-800\">Bobot 15%</span>${eol}` +
`          </div>${eol}` +
`          <p class=\"text-slate-600 text-[11px] leading-relaxed\">${eol}` +
`            <b>Arti:</b> Apresiasi kuantitas kerja nyata teknisi yang rajin menyelesaikan tiket penanganan mesin (menghilangkan Volume Penalty).<br>${eol}` +
`            <b>Rumus:</b> <span class=\"font-mono bg-white px-1.5 py-0.5 rounded border border-slate-200 text-slate-700\">Total Work Order Selesai TECO / CNF</span><br>${eol}` +
`            <b>Standar:</b> Target 100 WO | Floor 20 WO (Data Riil SAP PM)${eol}` +
`          </p>${eol}` +
`        </div>`;

const newModalP3 = `        <!-- 3. Ketuntasan WO (Resolution Rate) -->${eol}` +
`        <div class=\"p-3 rounded-xl border border-purple-200 bg-purple-50/40\">${eol}` +
`          <div class=\"flex justify-between items-center mb-1\">${eol}` +
`            <span class=\"font-extrabold text-slate-800 flex items-center gap-1.5\">${eol}` +
`              <span class=\"w-2 h-2 rounded-full bg-purple-500\"></span>${eol}` +
`              3. Ketuntasan WO (Resolution Rate)${eol}` +
`            </span>${eol}` +
`            <span class=\"px-2 py-0.5 rounded text-[10px] font-bold bg-purple-100 text-purple-800\">Bobot 15%</span>${eol}` +
`          </div>${eol}` +
`          <p class=\"text-slate-600 text-[11px] leading-relaxed\">${eol}` +
`            <b>Arti:</b> Persentase penyelesaian seluruh Work Order yang ditugaskan kepada teknisi (mengukur ketuntasan dan tanggung jawab menutup tiket, bukan sekadar jumlah kerusakan).<br>${eol}` +
`            <b>Rumus:</b> <span class=\"font-mono bg-white px-1.5 py-0.5 rounded border border-slate-200 text-slate-700\">(WO Selesai TECO / Total WO Ditugaskan) x 100%</span><br>${eol}` +
`            <b>Standar:</b> Target 95% | Floor 70% (Data Riil SAP PM)${eol}` +
`          </p>${eol}` +
`        </div>`;

if (!content.includes(oldModalP3)) {
  console.error('ERROR: oldModalP3 not found in layout.htm');
  process.exit(1);
}
content = content.replace(oldModalP3, newModalP3);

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
    const cleaned = match[1].replace(/<%=[\s\S]*?%>/g, '\"test\"').replace(/<%[\s\S]*?%>/g, '');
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
console.log('SUCCESS: pages/viewer/layout.htm updated with Ketuntasan WO (Resolution Rate)!');
