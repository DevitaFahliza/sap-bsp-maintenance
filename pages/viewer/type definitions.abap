TYPES: ty_decimal TYPE p LENGTH 8 DECIMALS 1.

TYPES: BEGIN OF ty_report,
        aufnr   TYPE aufnr,
        auart   TYPE auart,
        ingpr   TYPE ingrp,
        gewrk   TYPE viaufks-gewrk,
        arbpl   TYPE crhd-arbpl,
        pic_nik TYPE string,
        pic_name TYPE string,
        wc_members_html TYPE string,
        ktext   TYPE string,
        nik     TYPE string,
        nama_teknisi TYPE string,
        start_time TYPE string,
        end_time TYPE string,
        durasi_jam TYPE ty_decimal,
        durasi_teks TYPE string,
        durasi_wo_teks TYPE string,
        status_teks TYPE string,
        durasi_purch_jam TYPE ty_decimal,
        durasi_purch_teks TYPE string,
        nama_requester TYPE string,
        tplnr      TYPE string,
        kanban_area TYPE string,
      END OF ty_report.

TYPES: tt_report TYPE STANDARD TABLE OF ty_report.