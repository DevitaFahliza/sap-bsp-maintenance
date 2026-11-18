const fs = require('fs');

let content = fs.readFileSync('pages/viewer/oninitialization.abap', 'utf8');
const isCrlf = content.includes('\r\n');
const eol = isCrlf ? '\r\n' : '\n';

// 1. Update ty_cnc_tek_stat definition to add res_rate and wo_tot
const oldDef = `           av     TYPE p LENGTH 8 DECIMALS 1,${eol}           mtbf   TYPE i,${eol}         END OF ty_cnc_tek_stat.`;
const newDef = `           av       TYPE p LENGTH 8 DECIMALS 1,${eol}           mtbf     TYPE i,${eol}           res_rate TYPE i,${eol}           wo_tot   TYPE i,${eol}         END OF ty_cnc_tek_stat.`;

if (!content.includes(oldDef)) {
  console.error('ERROR: oldDef not found in oninitialization.abap');
  process.exit(1);
}
content = content.replace(oldDef, newDef);

// 2. Add calculation of res_rate right after ls_cnc_tek_stat-mtbf = lv_base_mtbf.
const oldCalc = `    ls_cnc_tek_stat-av   = lv_base_av.${eol}    ls_cnc_tek_stat-mtbf = lv_base_mtbf.${eol}${eol}    APPEND ls_cnc_tek_stat TO lt_cnc_tek_stat.`;
const newCalc = `    ls_cnc_tek_stat-av   = lv_base_av.${eol}    ls_cnc_tek_stat-mtbf = lv_base_mtbf.${eol}${eol}    \" 6. Tingkat Ketuntasan Tiket WO (Completed WO / Total WO Ditugaskan x 100%)${eol}    ls_cnc_tek_stat-wo_tot = ls_tek_accum-wo_total.${eol}    IF ls_tek_accum-wo_total > 0.${eol}      ls_cnc_tek_stat-res_rate = ( ls_tek_accum-cwo * 100 ) / ls_tek_accum-wo_total.${eol}    ELSE.${eol}      ls_cnc_tek_stat-res_rate = 100.${eol}    ENDIF.${eol}${eol}    APPEND ls_cnc_tek_stat TO lt_cnc_tek_stat.`;

if (!content.includes(oldCalc)) {
  console.error('ERROR: oldCalc not found in oninitialization.abap');
  process.exit(1);
}
content = content.replace(oldCalc, newCalc);

// 3. Fallbacks for missing technicians in K1 / K2 / other plant loops
const oldK1Fb = `        ls_cnc_tek_stat-av     = lv_base_av.${eol}        ls_cnc_tek_stat-mtbf   = lv_base_mtbf.${eol}        APPEND ls_cnc_tek_stat TO lt_k1_sorted.`;
const newK1Fb = `        ls_cnc_tek_stat-av       = lv_base_av.${eol}        ls_cnc_tek_stat-mtbf     = lv_base_mtbf.${eol}        ls_cnc_tek_stat-res_rate = 100.${eol}        ls_cnc_tek_stat-wo_tot   = 0.${eol}        APPEND ls_cnc_tek_stat TO lt_k1_sorted.`;
if (content.includes(oldK1Fb)) content = content.replace(oldK1Fb, newK1Fb);

const oldK2Fb = `        ls_cnc_tek_stat-av     = lv_base_av.${eol}        ls_cnc_tek_stat-mtbf   = lv_base_mtbf.${eol}        APPEND ls_cnc_tek_stat TO lt_k2_sorted.`;
const newK2Fb = `        ls_cnc_tek_stat-av       = lv_base_av.${eol}        ls_cnc_tek_stat-mtbf     = lv_base_mtbf.${eol}        ls_cnc_tek_stat-res_rate = 100.${eol}        ls_cnc_tek_stat-wo_tot   = 0.${eol}        APPEND ls_cnc_tek_stat TO lt_k2_sorted.`;
if (content.includes(oldK2Fb)) content = content.replace(oldK2Fb, newK2Fb);

const oldGenFb = `          ls_cnc_tek_stat-av     = lv_base_av.${eol}          ls_cnc_tek_stat-mtbf   = lv_base_mtbf.${eol}          APPEND ls_cnc_tek_stat TO lt_cnc_tek_stat.`;
const newGenFb = `          ls_cnc_tek_stat-av       = lv_base_av.${eol}          ls_cnc_tek_stat-mtbf     = lv_base_mtbf.${eol}          ls_cnc_tek_stat-res_rate = 100.${eol}          ls_cnc_tek_stat-wo_tot   = 0.${eol}          APPEND ls_cnc_tek_stat TO lt_cnc_tek_stat.`;
if (content.includes(oldGenFb)) content = content.replace(oldGenFb, newGenFb);

// 4. Update JSON serialization
const oldJsonT = `                 |\"av\": { ls_cnc_tek_stat-av }, \"mtbf\": { ls_cnc_tek_stat-mtbf } \\}|.`;
const newJsonT = `                 |\"av\": { ls_cnc_tek_stat-av }, \"mtbf\": { ls_cnc_tek_stat-mtbf }, | &&${eol}                 |\"res\": { ls_cnc_tek_stat-res_rate }, \"wo_tot\": { ls_cnc_tek_stat-wo_tot } \\}|.`;

if (!content.includes(oldJsonT)) {
  console.error('ERROR: oldJsonT not found in oninitialization.abap');
  process.exit(1);
}
content = content.replace(oldJsonT, newJsonT);

fs.writeFileSync('pages/viewer/oninitialization.abap', content, 'utf8');
console.log('SUCCESS: oninitialization.abap updated with res_rate (Tingkat Ketuntasan Tiket WO)!');
