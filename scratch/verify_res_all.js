const fs = require('fs');
const vm = require('vm');

// Check layout.htm
const layout = fs.readFileSync('pages/viewer/layout.htm', 'utf8');
const oDivs = (layout.match(/<div\b/gi) || []).length;
const cDivs = (layout.match(/<\/div>/gi) || []).length;
console.log('layout.htm div balance: Open=' + oDivs + ', Close=' + cDivs);

// Script 11 check
const scriptRegex = /<script\b[^>]*>([\s\S]*?)<\/script>/gi;
let match, count = 0;
while ((match = scriptRegex.exec(layout)) !== null) {
  count++;
  if (count === 11) {
    const cleaned = match[1].replace(/<%=[\s\S]*?%>/g, '"test"').replace(/<%[\s\S]*?%>/g, '');
    new vm.Script(cleaned);
    console.log('layout.htm Script 11 VM Syntax: OK');
  }
}

// Check oninitialization.abap
const abap = fs.readFileSync('pages/viewer/oninitialization.abap', 'utf8');
console.log('oninitialization.abap lines: ' + abap.split('\n').length);
console.log('Has res_rate calculation:', abap.includes("ls_cnc_tek_stat-res_rate = ( ls_tek_accum-cwo * 100 ) / ls_tek_accum-wo_total."));
console.log('Has Z001 response time check:', abap.includes("IF ls_cpr-auart = 'Z001'."));
console.log('Has MTTR 360 cap check:', abap.includes("IF lv_c_mnt_eff > 360. lv_c_mnt_eff = 360. ENDIF."));
console.log('Has JEST TECO I0045 check:', abap.includes("WHERE objnr = @lt_c_perf_raw-objnr"));
console.log('KPIS array check:');
const kpisMatch = layout.match(/var\s+KPIS\s*=\s*\[([\s\S]*?)\];/);
if (kpisMatch) console.log(kpisMatch[0]);
