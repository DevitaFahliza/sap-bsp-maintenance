TYPES: tt_viaufks TYPE STANDARD TABLE OF viaufks.

TYPES: BEGIN OF ty_lookup,
         aufnr          TYPE aufnr,
         erfzeit        TYPE aufk-erfzeit,
         invnr          TYPE equi-invnr,
         eqktx          TYPE eqkt-eqktx,
         frontend_state TYPE string,
         mekanik_list   TYPE string,
         kategori       TYPE string,
         qmnum_clean    TYPE string,
         equnr_clean    TYPE string,
         aufnr_clean    TYPE string,
         tipe_teks      TYPE string,
         tipe_color     TYPE string,
         tipe_icon      TYPE string,
       END OF ty_lookup.

TYPES: ty_lookup_tt TYPE HASHED TABLE OF ty_lookup WITH UNIQUE KEY aufnr.
