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

