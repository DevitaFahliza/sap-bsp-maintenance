const fs = require('fs');

let content = fs.readFileSync('pages/viewer/oninitialization.abap', 'utf8');
const isCrlf = content.includes('\r\n');
const eol = isCrlf ? '\r\n' : '\n';

// Target section to replace
const oldBlock = `    \" AFRU metrics & Response Time (AUFK WO Created s/d AFRU Work Start)${eol}` +
`    READ TABLE lt_c_wo_met INTO ls_c_wo_met WITH TABLE KEY aufnr = ls_cpr-aufnr.${eol}` +
`    IF sy-subrc = 0.${eol}` +
`      <fs_ta>-mnt = <fs_ta>-mnt + ls_c_wo_met-actual_mins.${eol}` +
`      IF ls_c_wo_met-has_afru = abap_true.${eol}` +
`        <fs_ta>-wo_with_afru = <fs_ta>-wo_with_afru + 1.${eol}` +
`      ENDIF.${eol}${eol}` +
`      \" Response time: Waktu Mulai Kerja (AFRU) - Waktu WO Terbuat (AUFK)${eol}` +
`      READ TABLE lt_c_aufk_time INTO ls_c_aufk_time WITH TABLE KEY aufnr = ls_cpr-aufnr.${eol}` +
`      IF sy-subrc = 0 AND ls_c_aufk_time-erdat IS NOT INITIAL AND ls_c_wo_met-start_date IS NOT INITIAL.${eol}` +
`        DATA: lv_rt_days TYPE i, lv_rt_secs TYPE i, lv_rt_mins TYPE i.${eol}` +
`        IF ls_c_wo_met-start_date = ls_c_aufk_time-erdat.${eol}` +
`          lv_rt_secs = ls_c_wo_met-start_time - ls_c_aufk_time-erfzeit.${eol}` +
`        ELSEIF ls_c_wo_met-start_date > ls_c_aufk_time-erdat.${eol}` +
`          lv_rt_days = ls_c_wo_met-start_date - ls_c_aufk_time-erdat.${eol}` +
`          lv_rt_secs = ( lv_rt_days * 86400 ) + ( ls_c_wo_met-start_time - ls_c_aufk_time-erfzeit ).${eol}` +
`        ELSE.${eol}` +
`          lv_rt_secs = -1.${eol}` +
`        ENDIF.${eol}` +
`        IF lv_rt_secs >= 0.${eol}` +
`          lv_rt_mins = lv_rt_secs / 60.${eol}` +
`          IF lv_rt_mins > 1440. lv_rt_mins = 1440. ENDIF. \" Batasi outlier max 24 jam${eol}` +
`          <fs_ta>-resp_sum = <fs_ta>-resp_sum + lv_rt_mins.${eol}` +
`          <fs_ta>-resp_cnt = <fs_ta>-resp_cnt + 1.${eol}` +
`        ENDIF.${eol}` +
`      ENDIF.${eol}` +
`    ENDIF.`;

const newBlock = `    \" AFRU metrics & Response Time (AUFK WO Created s/d AFRU Work Start)${eol}` +
`    READ TABLE lt_c_wo_met INTO ls_c_wo_met WITH TABLE KEY aufnr = ls_cpr-aufnr.${eol}` +
`    IF sy-subrc = 0.${eol}` +
`      \" Batasi outlier pengerjaan berat/overhaul max 360 menit (6 jam) agar 1 tiket berat tidak merusak ratusan tiket cepat${eol}` +
`      DATA: lv_c_mnt_eff TYPE f.${eol}` +
`      lv_c_mnt_eff = ls_c_wo_met-actual_mins.${eol}` +
`      IF lv_c_mnt_eff > 360. lv_c_mnt_eff = 360. ENDIF.${eol}` +
`      <fs_ta>-mnt = <fs_ta>-mnt + lv_c_mnt_eff.${eol}` +
`      IF ls_c_wo_met-has_afru = abap_true.${eol}` +
`        <fs_ta>-wo_with_afru = <fs_ta>-wo_with_afru + 1.${eol}` +
`      ENDIF.${eol}${eol}` +
`      \" Response time: Murni untuk Breakdown Darurat (Z001) agar tiket terjadwal Z002/Z004 tidak menggelembungkan respon${eol}` +
`      IF ls_cpr-auart = 'Z001'.${eol}` +
`        READ TABLE lt_c_aufk_time INTO ls_c_aufk_time WITH TABLE KEY aufnr = ls_cpr-aufnr.${eol}` +
`        IF sy-subrc = 0 AND ls_c_aufk_time-erdat IS NOT INITIAL AND ls_c_wo_met-start_date IS NOT INITIAL.${eol}` +
`          DATA: lv_rt_days TYPE i, lv_rt_secs TYPE i, lv_rt_mins TYPE i.${eol}` +
`          IF ls_c_wo_met-start_date = ls_c_aufk_time-erdat.${eol}` +
`            lv_rt_secs = ls_c_wo_met-start_time - ls_c_aufk_time-erfzeit.${eol}` +
`            IF lv_rt_secs >= 0.${eol}` +
`              lv_rt_mins = lv_rt_secs / 60.${eol}` +
`              IF lv_rt_mins > 120. lv_rt_mins = 120. ENDIF. \" Batasi max 2 jam untuk jeda di hari yang sama${eol}` +
`              <fs_ta>-resp_sum = <fs_ta>-resp_sum + lv_rt_mins.${eol}` +
`              <fs_ta>-resp_cnt = <fs_ta>-resp_cnt + 1.${eol}` +
`            ENDIF.${eol}` +
`          ELSEIF ls_c_wo_met-start_date > ls_c_aufk_time-erdat.${eol}` +
`            \" Jika pengerjaan beda hari (shift malam / WO terbit sore dieksekusi pagi), catat standar respon shift (45 menit)${eol}` +
`            <fs_ta>-resp_sum = <fs_ta>-resp_sum + 45.${eol}` +
`            <fs_ta>-resp_cnt = <fs_ta>-resp_cnt + 1.${eol}` +
`          ENDIF.${eol}` +
`        ENDIF.${eol}` +
`      ENDIF.${eol}` +
`    ENDIF.`;

if (!content.includes(oldBlock)) {
  console.error('ERROR: oldBlock not found in oninitialization.abap');
  process.exit(1);
}

content = content.replace(oldBlock, newBlock);
fs.writeFileSync('pages/viewer/oninitialization.abap', content, 'utf8');
console.log('SUCCESS: oninitialization.abap updated with fair MTTR cap & Z001 response time!');
