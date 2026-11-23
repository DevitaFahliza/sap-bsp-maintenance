TYPES: BEGIN OF ty_history,
         sort_date   TYPE sy-datum,
         sort_time   TYPE sy-uzeit,
         title       TYPE string,
         status      TYPE string,
         actor       TYPE string,
         datetime    TYPE string,
         duration    TYPE string,
         note        TYPE string,
         icon        TYPE string,
         icon_class  TYPE string,
         badge_class TYPE string,
       END OF ty_history.
TYPES: tt_history TYPE STANDARD TABLE OF ty_history.

TYPES: BEGIN OF ty_chat,
         aufnr     TYPE aufnr,
         timestamp TYPE string,
         sender    TYPE string,
         role      TYPE string,
         message   TYPE string,
         is_mine   TYPE c LENGTH 1,
         time_fmt  TYPE string,
       END OF ty_chat.
TYPES: tt_chat TYPE STANDARD TABLE OF ty_chat.

TYPES: BEGIN OF ty_proc_result,
         section_nm          TYPE string,
         task_label          TYPE string,
         task_type           TYPE string,
         options             TYPE string,
         answer              TYPE string,
         answer_raw          TYPE string,
         uploader            TYPE string,
         timestamp           TYPE string,
         is_first_in_section TYPE abap_bool,
         section_idx         TYPE i,
         section_count       TYPE i,
         " --- TAMBAHAN FIELD BARU ---
         note                TYPE string,
         photo_b64           TYPE string,
         is_followup         TYPE string,
       END OF ty_proc_result.
TYPES: tt_proc_result TYPE STANDARD TABLE OF ty_proc_result.

" (Khusus Mekanik WO Detail, tambahkan ini jika belum ada)
TYPES: tt_zpm_proc_dtl TYPE STANDARD TABLE OF zpm_proc_dtl.
