const fs = require('fs');

let content = fs.readFileSync('pages/viewer/oninitialization.abap', 'utf8');
const isCrlf = content.includes('\r\n');
const eol = isCrlf ? '\r\n' : '\n';

// 1. Update ty_c_perf_raw to add objnr
const oldTy = `           erdat TYPE viaufks-erdat,${eol}           idat2 TYPE viaufks-idat2,${eol}         END OF ty_c_perf_raw.`;
const newTy = `           erdat TYPE viaufks-erdat,${eol}           idat2 TYPE viaufks-idat2,${eol}           objnr TYPE viaufks-objnr,${eol}         END OF ty_c_perf_raw.`;

if (!content.includes(oldTy)) {
  console.error('ERROR: oldTy not found');
  process.exit(1);
}
content = content.replace(oldTy, newTy);

// 2. Update SELECT queries for lt_c_perf_raw to include a~objnr
const oldSel1 = `SELECT a~aufnr, b~pernr, a~auart, a~equnr, a~erdat, a~idat2`;
const newSel1 = `SELECT a~aufnr, b~pernr, a~auart, a~equnr, a~erdat, a~idat2, a~objnr`;
content = content.replaceAll(oldSel1, newSel1);

// 3. Add AFRU appending and JEST TECO check right before "Tarik jam pembuatan WO (AUFK-ERFZEIT)"
const targetBeforeAufk = `  \" Tarik jam pembuatan WO (AUFK-ERFZEIT) untuk Response Time nyata`;
const insertionCode = `  \" Tarik juga WO yang teknisinya tercatat dari konfirmasi pengerjaan AFRU (misal Preventive Z002 yang pernr di AFVC kosong)${eol}` +
`  IF lv_active_plant = '1000' AND lr_c_k1_spec IS NOT INITIAL.${eol}` +
`    SELECT a~aufnr, b~pernr, a~auart, a~equnr, a~erdat, a~idat2, a~objnr${eol}` +
`      FROM viaufks AS a${eol}` +
`      INNER JOIN afru AS b ON a~aufnr = b~aufnr${eol}` +
`      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end${eol}` +
`        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )${eol}` +
`        AND a~equnr <> @space${eol}` +
`        AND b~stokz = @space${eol}` +
`        AND ( a~werks = '1000' OR${eol}` +
`            ( a~werks = '2000' AND b~pernr IN @lr_c_k1_spec ) )${eol}` +
`        AND b~pernr <> @space AND b~pernr <> '00000000'${eol}` +
`      APPENDING TABLE @lt_c_perf_raw.${eol}` +
`  ELSEIF lv_active_plant <> '1000' AND lr_c_k1_spec IS NOT INITIAL.${eol}` +
`    SELECT a~aufnr, b~pernr, a~auart, a~equnr, a~erdat, a~idat2, a~objnr${eol}` +
`      FROM viaufks AS a${eol}` +
`      INNER JOIN afru AS b ON a~aufnr = b~aufnr${eol}` +
`      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end${eol}` +
`        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )${eol}` +
`        AND a~equnr <> @space${eol}` +
`        AND b~stokz = @space${eol}` +
`        AND a~werks = @lv_active_plant${eol}` +
`        AND b~pernr NOT IN @lr_c_k1_spec${eol}` +
`        AND b~pernr <> @space AND b~pernr <> '00000000'${eol}` +
`      APPENDING TABLE @lt_c_perf_raw.${eol}` +
`  ELSE.${eol}` +
`    SELECT a~aufnr, b~pernr, a~auart, a~equnr, a~erdat, a~idat2, a~objnr${eol}` +
`      FROM viaufks AS a${eol}` +
`      INNER JOIN afru AS b ON a~aufnr = b~aufnr${eol}` +
`      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end${eol}` +
`        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )${eol}` +
`        AND a~equnr <> @space${eol}` +
`        AND b~stokz = @space${eol}` +
`        AND a~werks = @lv_active_plant${eol}` +
`        AND b~pernr <> @space AND b~pernr <> '00000000'${eol}` +
`      APPENDING TABLE @lt_c_perf_raw.${eol}` +
`  ENDIF.${eol}${eol}` +
`  SORT lt_c_perf_raw BY aufnr pernr.${eol}` +
`  DELETE ADJACENT DUPLICATES FROM lt_c_perf_raw COMPARING aufnr pernr.${eol}${eol}` +
`  \" Tarik status TECO (I0045) dari JEST jika IDAT2 kosong di VIAUFKS${eol}` +
`  TYPES: BEGIN OF ty_c_teco,${eol}` +
`           objnr TYPE jest-objnr,${eol}` +
`           stat  TYPE jest-stat,${eol}` +
`         END OF ty_c_teco.${eol}` +
`  DATA: lt_c_teco TYPE HASHED TABLE OF ty_c_teco WITH UNIQUE KEY objnr.${eol}${eol}` +
`  IF lt_c_perf_raw IS NOT INITIAL.${eol}` +
`    SELECT objnr, stat${eol}` +
`      FROM jest${eol}` +
`      FOR ALL ENTRIES IN @lt_c_perf_raw${eol}` +
`      WHERE objnr = @lt_c_perf_raw-objnr${eol}` +
`        AND stat = 'I0045'${eol}` +
`        AND inact = @space${eol}` +
`      INTO TABLE @DATA(lt_c_jest_raw).${eol}${eol}` +
`    LOOP AT lt_c_jest_raw INTO DATA(ls_c_jr).${eol}` +
`      INSERT VALUE #( objnr = ls_c_jr-objnr stat = ls_c_jr-stat ) INTO TABLE lt_c_teco.${eol}` +
`    ENDLOOP.${eol}` +
`  ENDIF.${eol}${eol}` +
`  \" Tarik jam pembuatan WO (AUFK-ERFZEIT) untuk Response Time nyata`;

if (!content.includes(targetBeforeAufk)) {
  console.error('ERROR: targetBeforeAufk not found');
  process.exit(1);
}
content = content.replace(targetBeforeAufk, insertionCode);

// 4. Update Completed WO check and PM Compliance check to use lv_is_cwo_done
const oldCheck = `    \" Completed WO check${eol}` +
`    IF ls_cpr-idat2 IS NOT INITIAL AND ls_cpr-idat2 <> '00000000'.${eol}` +
`      <fs_ta>-cwo = <fs_ta>-cwo + 1.${eol}` +
`    ENDIF.`;

const newCheck = `    \" Completed WO check (Cek IDAT2 atau status TECO I0045 di JEST)${eol}` +
`    DATA(lv_is_cwo_done) = abap_false.${eol}` +
`    IF ls_cpr-idat2 IS NOT INITIAL AND ls_cpr-idat2 <> '00000000'.${eol}` +
`      lv_is_cwo_done = abap_true.${eol}` +
`    ELSE.${eol}` +
`      READ TABLE lt_c_teco WITH KEY objnr = ls_cpr-objnr TRANSPORTING NO FIELDS.${eol}` +
`      IF sy-subrc = 0.${eol}` +
`        lv_is_cwo_done = abap_true.${eol}` +
`      ENDIF.${eol}` +
`    ENDIF.${eol}${eol}` +
`    IF lv_is_cwo_done = abap_true.${eol}` +
`      <fs_ta>-cwo = <fs_ta>-cwo + 1.${eol}` +
`    ENDIF.`;

if (!content.includes(oldCheck)) {
  console.error('ERROR: oldCheck not found');
  process.exit(1);
}
content = content.replace(oldCheck, newCheck);

// 5. Update PM Compliance check to use lv_is_cwo_done
const oldPm = `    \" PM Compliance${eol}` +
`    IF ls_cpr-auart = 'Z002'.${eol}` +
`      <fs_ta>-pm_total = <fs_ta>-pm_total + 1.${eol}` +
`      IF ls_cpr-idat2 IS NOT INITIAL AND ls_cpr-idat2 <> '00000000'.${eol}` +
`        <fs_ta>-pm_done = <fs_ta>-pm_done + 1.${eol}` +
`      ENDIF.${eol}` +
`    ENDIF.`;

const newPm = `    \" PM Compliance (WO Preventive Z002 yang sudah TECO / IDAT2 terisi)${eol}` +
`    IF ls_cpr-auart = 'Z002'.${eol}` +
`      <fs_ta>-pm_total = <fs_ta>-pm_total + 1.${eol}` +
`      IF lv_is_cwo_done = abap_true.${eol}` +
`        <fs_ta>-pm_done = <fs_ta>-pm_done + 1.${eol}` +
`      ENDIF.${eol}` +
`    ENDIF.`;

if (!content.includes(oldPm)) {
  console.error('ERROR: oldPm not found');
  process.exit(1);
}
content = content.replace(oldPm, newPm);

fs.writeFileSync('pages/viewer/oninitialization.abap', content, 'utf8');
console.log('SUCCESS: oninitialization.abap updated cleanly!');
