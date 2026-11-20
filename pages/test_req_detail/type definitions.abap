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

