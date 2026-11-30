TYPES: ty_desimal TYPE p LENGTH 8 DECIMALS 1.

TYPES: BEGIN OF ty_report,
         aufnr             TYPE aufnr,
         ktext             TYPE string,
         nik               TYPE string,
         nama_teknisi      TYPE string,
         start_time        TYPE string,
         end_time          TYPE string,
         durasi_jam        TYPE ty_desimal,
         durasi_teks       TYPE string,
         durasi_wo_teks    TYPE string,
         status_teks       TYPE string,
         durasi_purch_jam  TYPE ty_desimal,
         durasi_purch_teks TYPE string,
         nama_requester TYPE string,
         objek          TYPE string,
       END OF ty_report.

TYPES: tt_report TYPE STANDARD TABLE OF ty_report.
