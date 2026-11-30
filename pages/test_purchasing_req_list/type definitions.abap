TYPES: BEGIN OF ty_pr_list,
         aufnr TYPE aufnr, " No. Work Order (Order)
         ktext TYPE string, " Nama / Judul Work Order
         rspos TYPE rspos, " Item Number (0010)
         potx1 TYPE potx1, " Deskripsi (Bearing - BNFA VEX 45-1)
         saknr TYPE saknr, " G/L Account (SC4307)
         bdmng TYPE string, " <--- UBAH JADI STRING DI SINI BIAR BISA DIPOTONG NOL NYA
         meins TYPE meins, " Unit of Measure (PC)
         banfn TYPE banfn, " No. Purchase Requisition (2800003416)
         objek  TYPE string, " GEDUNG / MESIN
         lokasi TYPE string, " Nama area gedung (IFLOTX)
       END OF ty_pr_list.

TYPES: tt_pr_list TYPE STANDARD TABLE OF ty_pr_list.