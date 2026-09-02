oke mantapp, sekarang lanjut ketika aku start kenapa loadingnya lamaa banget yaa, harusnya kan bisa cepet, tolong cek masalahnya itu dimana 

ini mekanik wo process:
<%@page language="abap"%>
<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Proses Work Order - Mekanik</title>
    <link rel="icon" type="image/png" href="logo_pm.png">
    <link rel="shortcut icon" type="image/png" href="logo_pm.png">

    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">

    <script src="https://cdn.jsdelivr.net/npm/sweetalert2@11"></script>
    <script src="https://cdn.tailwindcss.com"></script>

    <script>
        tailwind.config = {
            theme: { extend: { colors: { brand: { 50: '#ecfdf5', 100: '#d1fae5', 500: '#10b981', 600: '#059669', 700: '#047857' } }, fontFamily: { sans: ['"Plus Jakarta Sans"', 'sans-serif'] } } }
        }
    </script>

    <style>
        ::-webkit-scrollbar { width: 8px; } ::-webkit-scrollbar-track { background: transparent; } ::-webkit-scrollbar-thumb { background: #cbd5e1; border-radius: 10px; }
        .animate-pulse-slow { animation: pulse 2s cubic-bezier(0.4, 0, 0.6, 1) infinite; }
    </style>
</head>
<body class="bg-slate-50 text-slate-800 flex h-screen overflow-hidden antialiased">

    <% IF gv_message IS NOT INITIAL. %>
        <script>
            document.addEventListener("DOMContentLoaded", function() {
                var msg = '<%= gv_message %>';
                var isError = msg.includes("GAGAL");
                Swal.fire({
                    icon: isError ? 'error' : 'success',
                    title: isError ? 'Terjadi Kesalahan' : 'Berhasil',
                    text: msg,
                    confirmButtonColor: '#3b82f6',
                    customClass: { popup: 'rounded-xl', confirmButton: 'rounded-lg font-bold' }
                }).then((result) => {
                    if (!isError) {
                        localStorage.removeItem('cartParts_<%= gv_aufnr %>');
                        window.location.href = 'mekanik_task_list.htm?nik=<%= gv_pernr %>';
                    }
                });
            });
        </script>
    <% ENDIF. %>

    <%@include file="sidebar.htm" %>

    <div id="cameraModal" class="fixed inset-0 z-[9999] bg-slate-900/80 backdrop-blur-sm hidden items-center justify-center p-4">
        <div class="bg-white rounded-2xl shadow-2xl p-6 w-full max-w-md text-center relative border border-slate-200">
            <button type="button" class="absolute top-4 right-4 text-slate-400 hover:text-rose-500 text-xl transition-colors" onclick="closeCamera()"><i class="fas fa-times"></i></button>
            <div id="camTitle" class="text-brand-600 font-bold text-xl mb-1 flex items-center justify-center gap-2"><i class="fas fa-camera text-2xl"></i> Kamera</div>
            <p id="camSubtitle" class="text-slate-500 text-sm mb-5 font-medium">Ambil gambar</p>

            <div class="bg-slate-100 rounded-xl p-2 border-2 border-dashed border-blue-300 mb-5">
                <video id="videoElement" class="w-full rounded-lg bg-black" autoplay playsinline></video>
                <canvas id="canvasElement" class="hidden"></canvas>
            </div>

            <button type="button" id="btnCaptureAction" class="w-full bg-brand-600 hover:bg-brand-700 text-white py-3 rounded-xl font-bold text-lg shadow-lg shadow-brand-500/30 transition-all flex items-center justify-center gap-2"
onclick="capturePhotoAct()">
                <i class="fas fa-camera"></i> Ambil Foto
            </button>
        </div>
    </div>

    <div id="partDetailModal" class="fixed inset-0 z-[9999] bg-slate-900/80 backdrop-blur-sm hidden items-center justify-center p-4">
        <div class="bg-white rounded-2xl shadow-2xl w-full max-w-lg overflow-hidden flex flex-col max-h-[90vh] animate-fade-in">
            <div class="px-6 py-4 border-b border-slate-100 flex justify-between items-center bg-slate-50">
                <h3 class="font-bold text-lg text-slate-800"><i class="fas fa-info-circle text-blue-500 mr-2"></i> Component Detail Purch.</h3>
                <button type="button" class="text-slate-400 hover:text-rose-500 transition-colors" onclick="closePartDetail()"><i class="fas fa-times text-xl"></i></button>
            </div>
            <div class="p-6 overflow-y-auto relative">
                <div class="grid grid-cols-2 gap-y-5 gap-x-6 text-sm">
                    <div class="col-span-2 bg-slate-50 p-4 rounded-lg border border-slate-200">
                        <label class="text-xs font-bold text-slate-500 uppercase">Material Description</label>
                        <div class="font-extrabold text-slate-800 text-lg mt-1" id="mdl_desc">-</div>
                    </div>
                    <div>
                        <label class="text-xs font-bold text-slate-500 uppercase">Requirement Qty</label>
                        <div class="font-bold text-slate-800 mt-1 bg-amber-50 text-amber-700 px-2 py-1 rounded inline-block" id="mdl_qty">-</div>
                    </div>
                    <div>
                        <label class="text-xs font-bold text-slate-500 uppercase">Item Category</label>
                        <div class="font-bold text-slate-800 mt-1" id="mdl_cat">-</div>
                    </div>
                    <div>
                        <label class="text-xs font-bold text-slate-500 uppercase">Est. Price</label>
                        <div class="font-bold text-slate-800 mt-1" id="mdl_price">-</div>
                    </div>
                    <div>
                        <label class="text-xs font-bold text-slate-500 uppercase">G/L Account</label>
                        <div class="font-bold text-slate-800 mt-1" id="mdl_gl">-</div>
                    </div>
                    <div>
                        <label class="text-xs font-bold text-slate-500 uppercase">Material Group</label>
                        <div class="font-bold text-slate-800 mt-1" id="mdl_matkl">-</div>
                    </div>
                    <div>
                        <label class="text-xs font-bold text-slate-500 uppercase">Purch. Group</label>
                        <div class="font-bold text-slate-800 mt-1" id="mdl_purgrp">-</div>
                    </div>
                    <div>
                        <label class="text-xs font-bold text-slate-500 uppercase">Plant</label>
                        <div class="font-bold text-slate-800 mt-1" id="mdl_plant">-</div>
                    </div>

                    <div class="col-span-2 border-t border-slate-200 pt-4 mt-2">
                        <label class="text-xs font-bold text-slate-500 uppercase"><i class="fas fa-file-invoice text-amber-500 mr-1"></i> Actual Data: Purchase Req.</label>
                        <div class="font-black text-blue-600 text-base mt-1 flex items-center gap-2" id="mdl_pr">-</div>
                        <p class="text-xs text-slate-400 mt-1" id="mdl_pr_status">-</p>
                    </div>

                    <div class="col-span-2 border-t border-slate-200 pt-4 mt-2" id="mdl_photo_section" style="display: none;">
                        <label class="text-xs font-bold text-slate-500 uppercase mb-2 block"><i class="fas fa-camera text-blue-500 mr-1"></i> Foto Spare Part</label>
                        <div class="flex gap-3 overflow-x-auto pb-2">
                            <img id="mdl_photo_1" src="" class="h-32 w-48 object-cover rounded-lg border border-slate-300 shadow-sm hidden cursor-pointer hover:opacity-80 transition-opacity" onclick="openImagePreview(this.src)" title="Klik untuk
memperbesar">
                            <img id="mdl_photo_2" src="" class="h-32 w-48 object-cover rounded-lg border border-slate-300 shadow-sm hidden cursor-pointer hover:opacity-80 transition-opacity" onclick="openImagePreview(this.src)" title="Klik untuk
memperbesar">
                        </div>
                        <p id="mdl_photo_empty" class="text-xs text-slate-400 italic hidden">Tidak ada foto terlampir di sistem.</p>
                    </div>

                    <div class="col-span-2 border-t border-slate-200 pt-4 mt-2" id="mdl_note_section" style="display: none;">
                        <label class="text-xs font-bold text-slate-500 uppercase mb-2 block"><i class="fas fa-pen text-amber-500 mr-1"></i> Catatan Spesifikasi Part</label>
                        <div class="bg-amber-50/50 p-3 rounded-lg border border-amber-100 text-slate-700 text-sm font-medium whitespace-pre-wrap" id="mdl_note_text">-</div>
                    </div>
                </div>
            </div>
            <div class="px-6 py-4 border-t border-slate-100 bg-slate-50 text-right flex justify-between items-center">
                <button type="button" id="btnFetchLive" class="text-blue-600 hover:text-blue-800 font-bold text-sm hidden transition-colors"><i class="fas fa-sync-alt mr-1"></i> Fetch Live PR</button>
                <button type="button" class="bg-slate-800 hover:bg-slate-900 text-white px-6 py-2 rounded-lg font-bold transition-colors ml-auto" onclick="closePartDetail()">Tutup</button>
            </div>
        </div>
    </div>

    <div id="imagePreviewModal" class="fixed inset-0 z-[10000] bg-slate-900/95 backdrop-blur-sm hidden items-center justify-center p-4" onclick="closeImagePreview()">
        <button type="button" class="absolute top-6 right-6 text-white hover:text-rose-500 text-3xl transition-colors bg-black/30 hover:bg-black/60 w-12 h-12 rounded-full flex items-center justify-center" onclick="closeImagePreview()">
            <i class="fas fa-times"></i>
        </button>
        <img id="fullPreviewImage" src="" class="max-w-full max-h-[90vh] object-contain rounded-lg shadow-2xl animate-fade-in" onclick="event.stopPropagation()">
    </div>

    <main class="flex-1 flex flex-col overflow-y-auto bg-slate-50">
        <%@include file="header.htm" %>

        <div class="p-6 md:p-10 pb-24">
            <div class="bg-white rounded-xl shadow-sm border border-slate-200 overflow-hidden relative">
                <div class="h-1 w-full bg-amber-500"></div>

                <div class="p-6 md:p-8">
                    <div class="flex items-center justify-between border-b border-slate-100 pb-5 mb-6 flex-wrap gap-4">
                        <div class="flex items-center gap-3">
                            <div class="w-10 h-10 rounded-lg bg-amber-50 border border-amber-100 flex items-center justify-center">
                                <i class="fas fa-hammer text-lg text-amber-500"></i>
                            </div>
                            <h2 class="text-xl font-bold text-slate-800">Proses Pengerjaan WO</h2>
                        </div>
                        <span class="bg-amber-50 text-amber-600 border border-amber-200 px-4 py-1.5 rounded-full text-sm font-bold tracking-wide"><%= gv_aufnr %></span>
                    </div>

                    <form method="post" action="" id="processForm">
                        <input type="hidden" name="aufnr" id="aufnrField" value="<%= gv_aufnr %>">
                        <input type="hidden" name="pernr" value="<%= gv_pernr %>">
                        <input type="hidden" name="parts_data" id="partsDataField" value="">
                        <input type="hidden" name="wo_result" id="woResultField">

                        <div class="mb-6 bg-slate-50 p-5 rounded-xl border border-slate-200">
                            <label class="block text-sm font-extrabold text-slate-700 mb-3"><i class="fas fa-tasks text-blue-600 mr-2"></i> Update Status Pekerjaan</label>
                            <select id="statusPekerjaan" name="status_wo" class="w-full px-4 py-3 rounded-lg border border-slate-300 bg-white text-slate-800 font-bold focus:outline-none focus:ring-2 focus:ring-blue-500 cursor-pointer shadow-sm"
onchange="togglePartSection()">
                                <option value="selesai" selected>Ajukan Selesai</option>
                                <option value="hold">On Hold</option>
                            </select>
                        </div>

                        <div id="partRequestSection" class="mb-8 hidden">
                            <label class="block text-amber-500 font-bold mb-1 flex items-center gap-2"><i class="fas fa-boxes"></i> Request Components Spare Part</label>
                            <p class="text-xs font-medium text-slate-500 mb-4">Gunakan AI Camera untuk mendeteksi dan memilih komponen secara otomatis.</p>

                            <button type="button" id="btnScanCam" class="bg-blue-600 hover:bg-blue-700 text-white px-4 py-2 rounded-lg text-sm font-bold shadow-sm transition-colors flex items-center gap-2 mb-4" onclick="openCamera('AI', 0)">
                                <i class="fas fa-camera"></i> Gunakan AI Scanner
                            </button>

                            <div class="grid grid-cols-1 md:grid-cols-12 gap-4 bg-amber-50/50 p-4 rounded-xl border border-amber-200/50 mb-4">
                                <div class="md:col-span-12 relative">
                                   <div class="flex flex-col sm:flex-row justify-between items-start sm:items-center gap-3 mb-2">
                                       <label class="block text-xs font-bold text-slate-600">Nama / Deskripsi Komponen <span class="text-rose-500">*</span></label>

                                       <button type="button" id="btnToggleManual" onclick="toggleManualInput()" class="w-full sm:w-auto bg-slate-200 hover:bg-slate-300 text-slate-700 px-4 py-2 rounded-lg text-xs font-bold shadow-sm transition-colors
flex items-center justify-center gap-2 border border-slate-300">
                                           <i class="fas fa-keyboard text-base"></i> Aktifkan Ketik Manual
                                       </button>
                                   </div>

                                   <div class="relative w-full">
                                       <input type="hidden" id="matnrField" value="">
                                       <input type="text" id="sparepartField" class="w-full pl-3 pr-10 py-2.5 rounded-lg border border-slate-300 bg-slate-100 text-slate-500 text-sm font-bold focus:outline-none focus:ring-2 focus:ring-blue-500
transition-all shadow-sm placeholder-slate-400 disabled:cursor-not-allowed disabled:opacity-70" placeholder="Pilih lewat AI Scanner atau klik tombol 'Aktifkan Ketik Manual'..." autocomplete="off" disabled data-selected="false">

                                       <button type="button" id="btnClearPart" onclick="clearSparePart()" class="absolute right-3 top-2.5 text-slate-400 hover:text-rose-500 hidden transition-colors" title="Hapus / Kosongkan">
                                           <i class="fas fa-times-circle text-xl"></i>
                                       </button>

                                       <div id="autocompleteResults" class="absolute z-[100] w-full bg-white rounded-xl shadow-2xl border border-slate-200 mt-1 hidden max-h-64 overflow-y-auto divide-y divide-slate-100">
                                       </div>
                                   </div>
                               </div>

                                <div id="extraFieldsSection" class="md:col-span-12 grid grid-cols-1 md:grid-cols-12 gap-4 hidden mt-2">
                                    <div class="md:col-span-2">
                                        <label class="block text-xs font-bold text-slate-600 mb-1">Req Qty <span class="text-rose-500">*</span></label>
                                        <input type="number" id="qtyField" class="w-full px-3 py-2 rounded-md border border-slate-300 bg-white text-sm focus:outline-none focus:border-blue-500" placeholder="0">
                                    </div>
                                    <div class="md:col-span-2">
                                        <label class="block text-xs font-bold text-slate-600 mb-1">UM</label>
                                        <select id="umField" class="w-full px-3 py-2 rounded-md border border-slate-300 bg-white text-sm focus:outline-none focus:border-blue-500">
                                            <option value="PC">PC</option>
                                            <option value="KG">KG</option>
                                            <option value="M">M</option>
                                            <option value="L">L</option>
                                            <option value="SET">SET</option>
                                            <option value="UN">UN</option>
                                            <option value="PAI">PAI</option>
                                        </select>
                                    </div>
                                    <div class="md:col-span-2">
                                         <label class="block text-xs font-bold text-slate-600 mb-1">Plant <span class="text-rose-500">*</span></label>
                                         <select id="plantField" class="w-full px-3 py-2 rounded-md border border-slate-300 bg-white text-sm font-bold focus:outline-none focus:border-blue-500 cursor-pointer shadow-sm">
                                             <option value="1000">1000</option>
                                             <option value="1200" selected>1200</option>
                                             <option value="2000">2000</option>
                                             <option value="3000">3000</option>
                                         </select>
                                     </div>

                                    <div class="md:col-span-6">
                                        <label class="block text-xs font-bold text-slate-600 mb-1">G/L Account <span class="text-rose-500">*</span></label>
                                        <select id="glField" class="w-full px-3 py-2 rounded-md border border-slate-300 bg-white text-sm focus:outline-none focus:border-blue-500 cursor-pointer">
                                            <option value="" disabled selected>-- Pilih Aktivitas --</option>
                                            <option value="5214000004">5214000004 - Spare Part Consumptive</option>
                                            <option value="5214000002">5214000002 - Preventive</option>
                                        </select>
                                    </div>

                                    <div class="md:col-span-4">
                                        <label class="block text-xs font-bold text-slate-600 mb-1">Est. Price (IDR) <span class="text-rose-500">*</span></label>
                                        <div class="flex">
                                            <span class="inline-flex items-center px-3 rounded-l-md border border-r-0 border-slate-300 bg-slate-100 text-slate-500 text-sm font-bold">Rp</span>
                                            <input type="number" id="priceField" class="w-full px-3 py-2 rounded-r-md border border-slate-300 bg-white text-sm focus:outline-none focus:border-blue-500" placeholder="10000">
                                        </div>
                                    </div>

                                    <div class="md:col-span-5">
                                        <label class="block text-xs font-bold text-slate-600 mb-1">Material Group <span class="text-rose-500">*</span></label>
                                        <select id="matklField" class="w-full px-3 py-2 rounded-md border border-slate-300 bg-white text-sm focus:outline-none focus:border-blue-500 cursor-pointer">
                                            <option value="" disabled selected>-- Pilih Group --</option>
                                            <%= gv_matkl_options %>
                                        </select>
                                    </div>

                                    <div class="md:col-span-3">
                                        <label class="block text-xs font-bold text-slate-600 mb-1">Purch. Group</label>
                                        <input type="text" class="w-full px-3 py-2 rounded-md border border-slate-300 bg-slate-100 text-slate-500 text-sm font-bold cursor-not-allowed" value="K03 / 1000" readonly title="Auto Default K03">
                                        <input type="hidden" id="purgrpField" value="K03">
                                    </div>

                                    <div class="md:col-span-4 relative">
                                        <label class="block text-xs font-bold text-slate-600 mb-1">Vendor <span class="text-rose-500">*</span></label>
                                        <div class="relative">
                                            <button type="button" id="vendorDropdownBtn" onclick="toggleVendorDropdown()" class="w-full px-3 py-2 rounded-md border border-slate-300 bg-white text-sm text-left focus:outline-none focus:border-blue-500
cursor-pointer flex items-center justify-between">
                                                <span id="vendorDisplayText" class="text-slate-400 truncate">-- Pilih Vendor --</span>
                                                <i class="fas fa-chevron-down text-slate-400 text-xs ml-2"></i>
                                            </button>
                                            <input type="hidden" id="vendorField" value="">
                                            <div id="vendorDropdown" class="absolute z-[100] w-full bg-white rounded-xl shadow-2xl border border-slate-200 mt-1 hidden">
                                                <div class="sticky top-0 bg-white p-2 border-b border-slate-200 rounded-t-xl">
                                                    <div class="relative">
                                                        <i class="fas fa-search absolute left-3 top-1/2 -translate-y-1/2 text-slate-400 text-xs"></i>
                                                        <input type="text" id="vendorSearchInput" class="w-full pl-8 pr-3 py-2 rounded-lg border border-slate-300 text-sm focus:outline-none focus:border-blue-500" placeholder="Cari vendor..."
autocomplete="off">
                                                    </div>
                                                </div>
                                                <div id="vendorListContainer" class="max-h-56 overflow-y-auto divide-y divide-slate-100">
                                                    <div class="p-3 text-center text-sm text-slate-500"><i class="fas fa-spinner fa-spin text-blue-500 mr-2"></i>Memuat vendor...</div>
                                                </div>
                                            </div>
                                        </div>
                                    </div>

                                    <div class="md:col-span-12 mt-2">
                                        <button type="button" onclick="addPartToCart()" class="w-full bg-slate-800 hover:bg-slate-900 text-white px-4 py-3 rounded-xl text-sm font-bold shadow-md shadow-slate-800/20 transition-all flex items-center
justify-center gap-2 hover:scale-[1.01]">
                                            <i class="fas fa-plus-circle text-lg"></i> Tambah Part ke Keranjang (Sementara)
                                        </button>
                                    </div>
                                </div>
                            </div>
                            <div id="cartContainer" class="flex flex-col gap-3 mb-2"></div>

                            <div id="photoAttachmentSection" class="mt-6 mb-2 bg-white p-5 rounded-xl border border-slate-200 shadow-sm hidden animate-fade-in">
                                <label class="block text-sm font-extrabold text-slate-700 mb-2"><i class="fas fa-images text-blue-500 mr-2"></i> Bukti Visual Perbaikan (Maks 2 Foto)</label>
                                <p class="text-xs font-medium text-slate-500 mb-4 leading-relaxed">Berikan foto komponen yang rusak atau lokasi perbaikan untuk mempermudah identifikasi oleh tim Purchasing. <span class="font-bold text-brand-600">Sistem
akan mengkompresi foto secara otomatis untuk menghemat memori.</span></p>
                                <div class="flex gap-4">
                                    <div class="w-1/2 h-32 md:h-40 border-2 border-dashed border-slate-300 rounded-xl flex flex-col items-center justify-center cursor-pointer hover:bg-slate-50 relative overflow-hidden transition-colors"
onclick="selectPhotoSource(1)">
                                        <img id="imgPreview1" src="" class="absolute inset-0 w-full h-full object-cover hidden">
                                        <i class="fas fa-camera text-2xl text-slate-400 mb-2" id="icon1"></i>
                                        <span class="text-xs font-bold text-slate-500" id="text1">Tap untuk Foto 1</span>
                                        <button type="button" class="absolute top-2 right-2 bg-rose-500 text-white rounded-full w-8 h-8 flex items-center justify-center hidden z-10 hover:bg-rose-600 shadow-sm" id="btnDel1"
onclick="event.stopPropagation(); deletePhoto(1)"><i class="fas fa-trash-alt text-xs"></i></button>
                                    </div>
                                    <div class="w-1/2 h-32 md:h-40 border-2 border-dashed border-slate-300 rounded-xl flex flex-col items-center justify-center cursor-pointer hover:bg-slate-50 relative overflow-hidden transition-colors"
onclick="selectPhotoSource(2)">
                                        <img id="imgPreview2" src="" class="absolute inset-0 w-full h-full object-cover hidden">
                                        <i class="fas fa-camera text-2xl text-slate-400 mb-2" id="icon2"></i>
                                        <span class="text-xs font-bold text-slate-500" id="text2">Tap untuk Foto 2</span>
                                        <button type="button" class="absolute top-2 right-2 bg-rose-500 text-white rounded-full w-8 h-8 flex items-center justify-center hidden z-10 hover:bg-rose-600 shadow-sm" id="btnDel2"
onclick="event.stopPropagation(); deletePhoto(2)"><i class="fas fa-trash-alt text-xs"></i></button>
                                    </div>
                                </div>

                                <input type="file" id="galleryInput1" accept="image/*" class="hidden" onchange="processGalleryImage(this, 1)">
                                <input type="file" id="galleryInput2" accept="image/*" class="hidden" onchange="processGalleryImage(this, 2)">
                                <textarea name="wo_photo_1" id="wo_photo_1" class="hidden"></textarea>
                                <textarea name="wo_photo_2" id="wo_photo_2" class="hidden"></textarea>

                                <div class="mt-5 border-t border-slate-100 pt-5">
                                    <label class="block text-xs font-bold text-slate-600 mb-2"><i class="fas fa-pen text-brand-500 mr-1"></i> Catatan Tambahan / Spesifikasi Part</label>
                                    <textarea name="wo_note" id="wo_note" rows="3" class="w-full px-4 py-3 rounded-xl border border-slate-300 bg-slate-50 text-slate-700 text-sm font-medium focus:outline-none focus:ring-2 focus:ring-brand-500
focus:bg-white transition-all shadow-sm" placeholder="Ketik spesifikasi detail part, alasan request, atau catatan tambahan di sini..."></textarea>
                                </div>
                            </div>

                            <div id="hintSubmit" class="hidden mt-4 bg-amber-50 border border-amber-300 p-4 rounded-xl flex items-start gap-3 shadow-inner animate-pulse-slow">
                                <div class="bg-amber-200 p-2 rounded-full text-amber-600"><i class="fas fa-arrow-down"></i></div>
                                <div>
                                    <h4 class="font-bold text-amber-800 text-sm">Tindakan Diperlukan!</h4>
                                    <p class="text-xs text-amber-700 font-medium mt-1 leading-relaxed">
                                        Daftar part di atas <b>belum terkirim</b> ke SAP. Anda wajib menekan tombol <b class="bg-amber-500 text-white px-1.5 py-0.5 rounded">Request Part & Pending WO</b> di pojok kanan bawah agar data masuk ke sistem.
                                    </p>
                                </div>
                            </div>
                        </div>

                        <%
                          " PROSES ABAP UNTUK MENAMPILKAN RIWAYAT & FOTO
                          DATA: lt_history     TYPE TABLE OF resb,
                                ls_history     TYPE resb,
                                lv_auf_hist    TYPE aufnr,
                                lv_rsnum_hist  TYPE rsnum,
                                lv_qty_int     TYPE i,
                                lv_meins_disp  TYPE string,
                                lv_saknr_clean TYPE string,
                                lv_banfn_clean TYPE string,
                                lv_bnfpo_clean TYPE string,
                                lv_real_price  TYPE p DECIMALS 0,
                                lv_price_str   TYPE string,
                                lt_lines       TYPE TABLE OF tline,
                                ls_line        TYPE tline,
                                lv_text_name   TYPE thead-tdname,
                                lv_full_desc_layout TYPE string.

                          lv_auf_hist = gv_aufnr.
                          CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_auf_hist IMPORTING output = lv_auf_hist.

                          SELECT SINGLE rsnum FROM afko INTO lv_rsnum_hist WHERE aufnr = lv_auf_hist.
                          IF sy-subrc = 0 AND lv_rsnum_hist IS NOT INITIAL.
                            SELECT * FROM resb INTO TABLE lt_history WHERE rsnum = lv_rsnum_hist AND xloek = space.
                          ENDIF.

                          " === AMBIL SEMUA FOTO & NOTES UNTUK WO INI ===
                          DATA: lt_photos TYPE TABLE OF zwo_photo,
                                ls_photo_row TYPE zwo_photo.

                          SELECT * FROM zwo_photo INTO TABLE lt_photos WHERE aufnr = lv_auf_hist.

                          LOOP AT lt_photos INTO ls_photo_row.
                            IF ls_photo_row-photo_id = '01'.
                              lv_b64_1 = ls_photo_row-photo_b64.
                              lv_db_note = ls_photo_row-photo_note.
                            ELSEIF ls_photo_row-photo_id = '02'.
                              lv_b64_2 = ls_photo_row-photo_b64.
                            ENDIF.
                          ENDLOOP.
                        %>
                        <input type="hidden" id="b64_db_1" value="<%= lv_b64_1 %>">
                        <input type="hidden" id="b64_db_2" value="<%= lv_b64_2 %>">
                        <input type="hidden" id="db_photo_note" value="<%= lv_db_note %>">
                        <input type="hidden" id="has_history_flag" value="<% IF lt_history[] IS NOT INITIAL. %>X<% ENDIF. %>">
                            <% IF lt_history[] IS NOT INITIAL. %>
                            <div class="mb-6 bg-slate-50 p-5 rounded-xl border border-slate-200">
                                <div class="flex justify-between items-center mb-4">
                                    <label class="block text-sm font-extrabold text-slate-700"><i class="fas fa-history text-blue-500 mr-2"></i> Riwayat Komponen (Telah Terdaftar di SAP)</label>
                                </div>
                                <div class="flex flex-col gap-3">
                                    <% LOOP AT lt_history INTO ls_history.
                                         lv_qty_int = ls_history-bdmng.
                                         lv_meins_disp = ls_history-meins.
                                         IF lv_meins_disp = 'ST'. lv_meins_disp = 'PC'. ENDIF.

                                         IF ls_history-waers = 'IDR' OR ls_history-waers IS INITIAL.
                                           lv_real_price = ls_history-gpreis * 100.
                                         ELSE.
                                           lv_real_price = ls_history-gpreis.
                                         ENDIF.
                                         lv_price_str = lv_real_price. CONDENSE lv_price_str NO-GAPS.

                                         lv_saknr_clean = ls_history-saknr. SHIFT lv_saknr_clean LEFT DELETING LEADING '0'.
                                         lv_banfn_clean = ls_history-banfn. SHIFT lv_banfn_clean LEFT DELETING LEADING '0'. CONDENSE lv_banfn_clean NO-GAPS.
                                         lv_bnfpo_clean = ls_history-bnfpo. SHIFT lv_bnfpo_clean LEFT DELETING LEADING '0'. CONDENSE lv_bnfpo_clean NO-GAPS.

                                         CLEAR lt_lines.
                                         CLEAR lv_full_desc_layout.
                                         lv_text_name = ls_history-rsnum && ls_history-rspos.

                                         CALL FUNCTION 'READ_TEXT'
                                           EXPORTING
                                             id        = 'RM'
                                             language  = sy-langu
                                             name      = lv_text_name
                                             object    = 'RESB'
                                           TABLES
                                             lines     = lt_lines
                                           EXCEPTIONS
                                             OTHERS    = 8.

                                         IF sy-subrc = 0 AND lt_lines[] IS NOT INITIAL.
                                           LOOP AT lt_lines INTO ls_line.
                                             lv_full_desc_layout = lv_full_desc_layout && ls_line-tdline.
                                           ENDLOOP.
                                         ELSE.
                                           lv_full_desc_layout = ls_history-potx1.
                                         ENDIF.

                                         DATA: lv_item_b64_1 TYPE string,
                                               lv_item_b64_2 TYPE string,
                                               lv_item_note  TYPE string.

                                         CLEAR: lv_item_b64_1, lv_item_b64_2, lv_item_note.
                                         LOOP AT lt_photos INTO ls_photo_row WHERE rspos = ls_history-rspos.
                                           IF ls_photo_row-photo_id = '01'.
                                             lv_item_b64_1 = ls_photo_row-photo_b64.
                                             lv_item_note  = ls_photo_row-photo_note.
                                           ELSEIF ls_photo_row-photo_id = '02'.
                                             lv_item_b64_2 = ls_photo_row-photo_b64.
                                           ENDIF.
                                         ENDLOOP.
                                    %>
                                    <div class="flex justify-between items-center bg-white p-4 rounded-lg border-l-4 border-l-blue-500 shadow-sm border border-slate-200 cursor-pointer hover:bg-blue-50 transition-colors group"
                                         data-rsnum="<%= ls_history-rsnum %>" data-rspos="<%= ls_history-rspos %>"
                                         onclick="showPartDetail('<%= ls_history-rsnum %>', '<%= ls_history-rspos %>', '<%= lv_full_desc_layout %>', '<%= lv_qty_int %>', '<%= lv_meins_disp %>', '<%= lv_price_str %>', '<%= ls_history-matkl %>', '<%=
ls_history-ekgrp %>', '<%= lv_saknr_clean %>', '<%= ls_history-werks %>', '<%= lv_banfn_clean %>', '<%= lv_bnfpo_clean %>', '<%= ls_history-postp %>', '<%= lv_item_b64_1 %>', '<%= lv_item_b64_2 %>', '<%= lv_item_note %>')">
                                        <div>
                                            <p class="text-sm font-extrabold text-slate-800"><%= lv_full_desc_layout %></p>
                                            <p class="text-xs text-slate-500 font-medium mt-1">
                                                <span class="bg-blue-100 px-2 py-0.5 rounded text-blue-700 font-bold mr-1"><%= lv_qty_int %> <%= lv_meins_disp %></span>
                                                Klik untuk melihat No. Purchase Req.
                                            </p>
                                        </div>
                                        <div class="flex items-center gap-3">
                                            <span class="text-[10px] font-bold text-blue-600 bg-blue-50 px-2.5 py-1.5 rounded-md border border-blue-200 uppercase tracking-wider hidden sm:block"><i class="fas fa-check-circle mr-1"></i> Recorded</span>
                                            <span class="text-slate-300 group-hover:text-blue-500 transition-colors"><i class="fas fa-chevron-right text-lg"></i></span>
                                        </div>
                                    </div>
                                    <% ENDLOOP. %>
                                </div>
                            </div>
                        <% ENDIF. %>

                        <div class="flex flex-col md:flex-row justify-between items-center mt-8 pt-5 border-t border-slate-100 gap-4">
                            <a href="mekanik_task_list.htm?nik=<%= gv_pernr %>" class="w-full md:w-auto px-6 py-2.5 bg-white border border-slate-300 text-slate-700 font-bold rounded-lg hover:bg-slate-50 transition-colors flex justify-center items-center
gap-2">
                                <i class="fas fa-arrow-left"></i> Batal / Kembali
                            </a>

                            <div class="flex flex-col md:flex-row w-full md:w-auto gap-3">
                                <button type="button" id="btnCreatePR" class="hidden w-full md:w-auto bg-amber-500 hover:bg-amber-600 text-white px-6 py-2.5 rounded-lg font-bold shadow-sm transition-colors items-center justify-center gap-2"
onclick="confirmPR()">
                                    <i class="fas fa-paper-plane"></i> Request Part & Pending WO
                                </button>

                                <button type="button" id="btnSelesai" class="w-full md:w-auto bg-brand-500 hover:bg-brand-600 text-white px-6 py-2.5 rounded-lg font-bold shadow-sm transition-colors flex items-center justify-center gap-2"
onclick="triggerSelesai()">
                                    <i class="fas fa-check-double"></i> Ajukan Selesai (Ke Admin)
                                </button>
                            </div>
                        </div>
                    </form>
                </div>
            </div>
        </div>
    </main>

    <script>
        const STORAGE_KEY = 'cartParts_<%= gv_aufnr %>';
        let cartParts = [];
        try {
            let savedCart = localStorage.getItem(STORAGE_KEY);
            if(savedCart) {
                cartParts = JSON.parse(savedCart);
            }
        } catch(e) {
            cartParts = [];
        }

        let currentCameraMode = 'AI';
        let currentTargetPhoto = 1;
        let videoStream = null;

        document.addEventListener("DOMContentLoaded", function() {
            var urlParams = new URLSearchParams(window.location.search);
            var action = urlParams.get('action');

            if (action && action.toLowerCase() === 'hold') {
                document.getElementById('statusPekerjaan').value = 'hold';
            } else if (action && action.toLowerCase() === 'selesai') {
                document.getElementById('statusPekerjaan').value = 'selesai';
            }

            togglePartSection();
            renderCartUI();

            if (urlParams.get('autocamera') === 'X') {
                openCamera('AI', 0);
            }

            var openRsnum = localStorage.getItem('OPEN_MODAL_RSNUM');
            var openRspos = localStorage.getItem('OPEN_MODAL_RSPOS');
            if (openRsnum && openRspos) {
                localStorage.removeItem('OPEN_MODAL_RSNUM');
                localStorage.removeItem('OPEN_MODAL_RSPOS');
                var rowToClick = document.querySelector(`div[data-rsnum='${openRsnum}'][data-rspos='${openRspos}']`);
                if (rowToClick) { rowToClick.click(); }
            }
        });

        function togglePartSection() {
            var status = document.getElementById("statusPekerjaan").value;
            var partSection = document.getElementById("partRequestSection");
            var btnPR = document.getElementById("btnCreatePR");
            var btnSelesai = document.getElementById("btnSelesai");
            var photoSection = document.getElementById("photoAttachmentSection");

            if (status === 'hold') {
                partSection.classList.remove("hidden");
                btnPR.classList.remove("hidden");
                btnPR.classList.add("flex");
                btnSelesai.classList.add("hidden");
                btnSelesai.classList.remove("flex");
                if (cartParts.length > 0) photoSection.classList.remove("hidden");
            } else {
                partSection.classList.add("hidden");
                btnPR.classList.add("hidden");
                btnPR.classList.remove("flex");
                btnSelesai.classList.remove("hidden");
                btnSelesai.classList.add("flex");
                photoSection.classList.add("hidden");
            }
        }

        function checkSparePart() {
            var inputPart = document.getElementById("sparepartField").value.trim();
            var btnScanCam = document.getElementById("btnScanCam");
            var btnClearPart = document.getElementById("btnClearPart");
            var extraFields = document.getElementById("extraFieldsSection");
            var btnToggle = document.getElementById("btnToggleManual");

            if (inputPart.length > 0) {
                btnClearPart.classList.remove("hidden");
                btnClearPart.classList.add("block");

                btnScanCam.classList.add("opacity-80", "bg-slate-500", "hover:bg-slate-600");
                btnScanCam.classList.remove("bg-blue-600", "hover:bg-blue-700");
                btnScanCam.innerHTML = '<i class="fas fa-lock"></i> Scanner Terkunci';
                btnScanCam.onclick = function() { openCamera('AI', 0); };

                extraFields.classList.remove("hidden");

                // LOGIKA BARU: Kunci form dan sembunyikan tombol ketik manual jika part sah dipilih
                if (document.getElementById("sparepartField").dataset.selected === "true") {
                    document.getElementById("sparepartField").disabled = true;
                    document.getElementById("sparepartField").classList.add("bg-slate-100", "text-slate-500");
                    document.getElementById("sparepartField").classList.remove("bg-white", "text-slate-800");

                    // Sembunyikan tombol toggle ketik manual
                    btnToggle.classList.add("hidden");
                }

            } else {
                btnClearPart.classList.add("hidden");
                btnClearPart.classList.remove("block");

                btnScanCam.classList.remove("opacity-80", "bg-slate-500", "hover:bg-slate-600");
                btnScanCam.classList.add("bg-blue-600", "hover:bg-blue-700");
                btnScanCam.innerHTML = '<i class="fas fa-camera"></i> Gunakan AI Scanner';

                extraFields.classList.add("hidden");

                // KEMBALIKAN UI KE SEMULA JIKA KOSONG (DI-CLEAR)
                btnToggle.classList.remove("hidden");
                btnToggle.classList.replace("bg-blue-100", "bg-slate-200");
                btnToggle.classList.replace("text-blue-700", "text-slate-700");
                btnToggle.classList.replace("border-blue-300", "border-slate-300");
                btnToggle.innerHTML = '<i class="fas fa-keyboard text-base"></i> Aktifkan Ketik Manual';

                document.getElementById("sparepartField").disabled = true;
                document.getElementById("sparepartField").classList.add("bg-slate-100", "text-slate-500");
                document.getElementById("sparepartField").classList.remove("bg-white", "text-slate-800");
            }
        }

        function clearSparePart() {
            document.getElementById("matnrField").value = "";
            document.getElementById("sparepartField").value = "";

            // Reset Flag Validasi
            document.getElementById("sparepartField").dataset.selected = "false";

            document.getElementById("qtyField").value = "";
            document.getElementById("glField").value = "";
            document.getElementById("matklField").value = "";
            document.getElementById("priceField").value = "";
            document.getElementById("plantField").value = "1200";

            checkSparePart();

            // Sembunyikan dropdown auto-suggest kalau masih kebuka
            let autocompleteResults = document.getElementById('autocompleteResults');
            if(autocompleteResults) {
                autocompleteResults.classList.add('hidden');
            }

            // Buka kunci tombol scanner AI
            document.getElementById("btnScanCam").classList.remove("opacity-80", "bg-slate-500", "hover:bg-slate-600");
            document.getElementById("btnScanCam").classList.add("bg-blue-600", "hover:bg-blue-700");
            document.getElementById("btnScanCam").innerHTML = '<i class="fas fa-camera"></i> Gunakan AI Scanner';
        }

        function addPartToCart() {
            var matnr = document.getElementById("matnrField").value.trim();
            var desc = document.getElementById("sparepartField").value.trim();
            var qty = document.getElementById("qtyField").value;
            var um = document.getElementById("umField").value;
            var plant = document.getElementById("plantField").value;
            var gl = document.getElementById("glField").value;
            var price = document.getElementById("priceField").value;
            var matkl = document.getElementById("matklField").value;
            var purgrp = document.getElementById("purgrpField").value;
            var vendor = document.getElementById("vendorField").value.trim();

            if(!desc || !qty || qty <= 0 || !gl || !price || !matkl || !vendor) {
                Swal.fire({
                    icon: 'warning', title: 'Data Belum Lengkap',
                    text: 'Pastikan kolom Qty, G/L, Price, Material Group, dan Vendor sudah terisi sebelum di-Tambah.',
                    confirmButtonColor: '#f59e0b', customClass: { popup: 'rounded-2xl', confirmButton: 'rounded-lg font-bold' }
                });
                return;
            }

            cartParts.push({ matnr, desc, qty, um, plant, gl, price, matkl, purgrp, vendor });
            localStorage.setItem(STORAGE_KEY, JSON.stringify(cartParts));
            renderCartUI();
            clearSparePart();

            document.getElementById("photoAttachmentSection").classList.remove("hidden");
        }

        window.removePart = function(index) {
            Swal.fire({
                title: 'Hapus Komponen?',
                text: "Anda yakin ingin menghapus komponen ini dari daftar request?",
                icon: 'warning',
                showCancelButton: true,
                confirmButtonColor: '#ef4444',
                cancelButtonColor: '#94a3b8',
                confirmButtonText: 'Ya, Hapus',
                cancelButtonText: 'Batal',
                customClass: { popup: 'rounded-2xl', confirmButton: 'rounded-lg font-bold', cancelButton: 'rounded-lg font-bold' }
            }).then((result) => {
                if (result.isConfirmed) {
                    cartParts.splice(index, 1);
                    localStorage.setItem(STORAGE_KEY, JSON.stringify(cartParts));
                    renderCartUI();
                    if(cartParts.length === 0) {
                        document.getElementById("photoAttachmentSection").classList.add("hidden");
                    }
                }
            });
        }

        window.showCartItemDetail = function(index) {
            var p = cartParts[index];

            var formHtml = `
                <div class="text-left text-sm mt-2">
                    <div class="mb-4 border-b border-slate-200 pb-3">
                        <label class="text-xs font-bold text-slate-500 uppercase">Material Description</label>
                        <div class="font-extrabold text-slate-800 text-base mt-1">${p.desc}</div>
                        ${p.matnr ? `<div class="text-xs text-blue-600 font-bold mt-1">Material ID: ${p.matnr}</div>` : ''}
                    </div>
                    <div class="grid grid-cols-2 gap-4">
                        <div>
                            <label class="block text-xs font-bold text-slate-600 mb-1">Req Qty <span class="text-rose-500">*</span></label>
                            <input type="number" id="edit_qty" value="${p.qty}" class="w-full px-3 py-2 rounded-md border border-slate-300 focus:outline-none focus:border-blue-500 bg-white">
                        </div>
                        <div>
                            <label class="block text-xs font-bold text-slate-600 mb-1">UM</label>
                            <select id="edit_um" class="w-full px-3 py-2 rounded-md border border-slate-300 focus:outline-none focus:border-blue-500 bg-white cursor-pointer">
                                <option value="PC">PC</option>
                                <option value="KG">KG</option>
                                <option value="M">M</option>
                                <option value="L">L</option>
                                <option value="SET">SET</option>
                                <option value="UN">UN</option>
                                <option value="PAI">PAI</option>
                            </select>
                        </div>
                        <div>
                            <label class="block text-xs font-bold text-slate-600 mb-1">Plant <span class="text-rose-500">*</span></label>
                            <select id="edit_plant" class="w-full px-3 py-2 rounded-md border border-slate-300 focus:outline-none focus:border-blue-500 bg-white cursor-pointer">
                                <option value="1000">1000</option>
                                <option value="1200">1200</option>
                                <option value="2000">2000</option>
                                <option value="3000">3000</option>
                            </select>
                        </div>
                        <div>
                            <label class="block text-xs font-bold text-slate-600 mb-1">G/L Account <span class="text-rose-500">*</span></label>
                            <select id="edit_gl" class="w-full px-3 py-2 rounded-md border border-slate-300 focus:outline-none focus:border-blue-500 bg-white cursor-pointer">
                                <option value="5214000004">5214000004 - Spare Part Consumptive</option>
                                <option value="5214000002">5214000002 - Preventive</option>
                            </select>
                        </div>
                        <div>
                            <label class="block text-xs font-bold text-slate-600 mb-1">Est. Price <span class="text-rose-500">*</span></label>
                            <input type="number" id="edit_price" value="${p.price}" class="w-full px-3 py-2 rounded-md border border-slate-300 focus:outline-none focus:border-blue-500 bg-white">
                        </div>
                        <div class="col-span-2">
                            <label class="block text-xs font-bold text-slate-600 mb-1">Material Group <span class="text-rose-500">*</span></label>
                            <select id="edit_matkl" class="w-full px-3 py-2 rounded-md border border-slate-300 focus:outline-none focus:border-blue-500 bg-white cursor-pointer">
                                <%= gv_matkl_options %>
                            </select>
                        </div>
                    </div>
                </div>
            `;

            Swal.fire({
                title: '<div class="text-lg font-bold text-slate-800 border-b pb-2"><i class="fas fa-edit text-brand-500 mr-2"></i>Edit Part di Keranjang</div>',
                html: formHtml,
                showCancelButton: true,
                confirmButtonText: '<i class="fas fa-save mr-1"></i> Simpan Perubahan',
                cancelButtonText: 'Batal',
                confirmButtonColor: '#3b82f6',
                customClass: { popup: 'rounded-2xl', confirmButton: 'rounded-lg font-bold shadow-md', cancelButton: 'rounded-lg font-bold' },
                didOpen: () => {
                    document.getElementById('edit_um').value = p.um;
                    document.getElementById('edit_plant').value = p.plant;
                    document.getElementById('edit_gl').value = p.gl;
                    document.getElementById('edit_matkl').value = p.matkl;
                },
                preConfirm: () => {
                    let qty = document.getElementById('edit_qty').value;
                    let um = document.getElementById('edit_um').value;
                    let plant = document.getElementById('edit_plant').value;
                    let gl = document.getElementById('edit_gl').value;
                    let price = document.getElementById('edit_price').value;
                    let matkl = document.getElementById('edit_matkl').value;

                    if (!qty || qty <= 0 || !gl || !price || !matkl) {
                        Swal.showValidationMessage('Pastikan Qty, G/L, Price, dan Material Group terisi!');
                        return false;
                    }
                    return { qty, um, plant, gl, price, matkl };
                }
            }).then((result) => {
                if (result.isConfirmed) {
                    cartParts[index].qty = result.value.qty;
                    cartParts[index].um = result.value.um;
                    cartParts[index].plant = result.value.plant;
                    cartParts[index].gl = result.value.gl;
                    cartParts[index].price = result.value.price;
                    cartParts[index].matkl = result.value.matkl;

                    localStorage.setItem(STORAGE_KEY, JSON.stringify(cartParts));
                    renderCartUI();

                    Swal.fire({
                        icon: 'success', title: 'Tersimpan', text: 'Perubahan pada komponen berhasil disimpan.',
                        timer: 1500, showConfirmButton: false, customClass: { popup: 'rounded-2xl' }
                    });
                }
            });
        }

        function renderCartUI() {
            var container = document.getElementById("cartContainer");
            var hint = document.getElementById("hintSubmit");
            var listHTML = "";

            cartParts.forEach((part, index) => {
                listHTML += `
                    <div class="flex justify-between items-center bg-white p-4 rounded-xl border-l-4 border-l-amber-500 border-y border-y-slate-200 border-r border-r-slate-200 shadow-sm animate-fade-in cursor-pointer hover:bg-amber-50 transition-colors
group"
                        onclick="showCartItemDetail(${index})">
                        <div>
                            <p class="text-sm font-extrabold text-slate-800">${part.desc}</p>
                            <p class="text-xs text-slate-500 font-medium mt-1">
                                <span class="bg-slate-100 px-2 py-0.5 rounded text-slate-600 font-bold mr-1">${part.qty} ${part.um}</span>
                                <span class="hidden sm:inline">Rp${part.price} | G/L: ${part.gl}</span>
                                <span class="sm:hidden text-[10px] italic text-blue-500 group-hover:underline">Klik untuk edit</span>
                            </p>
                        </div>
                        <button type="button" onclick="event.stopPropagation(); removePart(${index})" class="text-rose-400 hover:bg-rose-50 hover:text-rose-600 p-2.5 rounded-lg transition-colors shadow-sm border border-slate-100 relative z-10">
                            <i class="fas fa-trash-alt"></i>
                        </button>
                    </div>
                `;
            });

            if (cartParts.length > 0) {
                hint.classList.remove("hidden");
                document.getElementById("photoAttachmentSection").classList.remove("hidden");
            } else {
                hint.classList.add("hidden");
                document.getElementById("photoAttachmentSection").classList.add("hidden");
            }

            container.innerHTML = listHTML;
            var stringData = cartParts.map(p => `${p.matnr}|${p.desc}|${p.qty}|${p.um}|${p.plant}|${p.gl}|${p.price}|${p.matkl}|${p.purgrp}|${p.vendor}`).join('^');
            document.getElementById("partsDataField").value = stringData;
        }

        function showPartDetail(rsnum, rspos, desc, qty, um, price, matkl, purgrp, gl, plant, banfn, bnfpo, postp, itemPhoto1, itemPhoto2, itemNote) {
            var parsedPrice = parseFloat(price);
            var formattedPrice = isNaN(parsedPrice) ? price : new Intl.NumberFormat('id-ID').format(parsedPrice);

            document.getElementById('mdl_desc').innerText = desc || '-';
            document.getElementById('mdl_qty').innerText = qty + ' ' + um;
            document.getElementById('mdl_cat').innerText = postp || 'N';
            document.getElementById('mdl_price').innerText = 'IDR ' + formattedPrice;
            document.getElementById('mdl_gl').innerText = gl || '-';
            document.getElementById('mdl_matkl').innerText = matkl || '-';
            document.getElementById('mdl_purgrp').innerText = (purgrp || 'K03') + ' / 1000';
            document.getElementById('mdl_plant').innerText = plant || '-';

            var btnFetch = document.getElementById('btnFetchLive');
            var cleanBanfn = (banfn || '').replace(/^0+/, '').trim();

            if (cleanBanfn !== '' && cleanBanfn !== '0') {
                document.getElementById('mdl_pr').innerHTML = cleanBanfn + ' <span class="text-slate-400 font-normal">/ ' + parseInt(bnfpo, 10) + '</span>';
                document.getElementById('mdl_pr_status').innerText = "Sudah diteruskan ke tim Purchasing";
                document.getElementById('mdl_pr').className = "font-black text-blue-600 text-base mt-1 flex items-center gap-2";
                if(btnFetch) btnFetch.classList.add('hidden');
            } else {
                document.getElementById('mdl_pr').innerHTML = 'Sedang Diproses <i class="fas fa-spinner fa-spin ml-1 text-sm"></i>';
                document.getElementById('mdl_pr_status').innerText = "SAP butuh waktu untuk mencetak PR. Klik Fetch Live PR untuk mengecek.";
                document.getElementById('mdl_pr').className = "font-bold text-amber-500 text-base mt-1 italic flex items-center gap-2";

                if(btnFetch) {
                    btnFetch.classList.remove('hidden');
                    btnFetch.onclick = function() { fetchLivePR(rsnum, rspos); };
                }
            }

            var photoSec = document.getElementById('mdl_photo_section');
            var p1 = document.getElementById('mdl_photo_1');
            var p2 = document.getElementById('mdl_photo_2');
            var pEmpty = document.getElementById('mdl_photo_empty');

            photoSec.style.display = 'block';

            if (itemPhoto1 || itemPhoto2) {
                pEmpty.classList.add('hidden');
                if (itemPhoto1) {
                    p1.src = "data:image/jpeg;base64," + itemPhoto1;
                    p1.classList.remove('hidden');
                } else { p1.classList.add('hidden'); }

                if (itemPhoto2) {
                    p2.src = "data:image/jpeg;base64," + itemPhoto2;
                    p2.classList.remove('hidden');
                } else { p2.classList.add('hidden'); }
            } else {
                p1.classList.add('hidden');
                p2.classList.add('hidden');
                pEmpty.classList.remove('hidden');
            }

            var noteSec = document.getElementById('mdl_note_section');
            var noteText = document.getElementById('mdl_note_text');
            noteSec.style.display = 'block';

            if (itemNote && itemNote.trim() !== '') {
                noteText.innerText = itemNote;
                noteText.classList.remove('text-slate-400', 'italic');
            } else {
                noteText.innerText = '(Tidak ada catatan khusus untuk part ini)';
                noteText.classList.add('text-slate-400', 'italic');
            }

            document.getElementById('partDetailModal').style.display = 'flex';
        }

        function fetchLivePR(rsnum, rspos) {
            Swal.fire({
                title: 'Mengecek Database SAP...', text: 'Mencari nomor Purchase Requisition terbaru.',
                allowOutsideClick: false, showConfirmButton: false, didOpen: () => { Swal.showLoading(); }
            });
            localStorage.setItem('OPEN_MODAL_RSNUM', rsnum);
            localStorage.setItem('OPEN_MODAL_RSPOS', rspos);
            var form = document.getElementById('processForm');
            form.action = 'mekanik_wo_process.htm?aufnr=<%= gv_aufnr %>&nik=<%= gv_pernr %>';
            var inputEvent = document.createElement('input');
            inputEvent.type = 'hidden'; inputEvent.name = 'OnInputProcessing'; inputEvent.value = 'refresh_page';
            form.appendChild(inputEvent);
            form.submit();
        }

        function closePartDetail() {
            document.getElementById('partDetailModal').style.display = 'none';
        }

        function openCamera(mode, targetIndex) {
            currentCameraMode = mode;
            currentTargetPhoto = targetIndex;

            if (mode === 'AI') {
                var inputPart = document.getElementById("sparepartField").value.trim();
                if (inputPart.length > 0) {
                    Swal.fire({
                        icon: 'info', title: 'Scanner Terkunci',
                        text: 'Silakan klik tombol silang (x) di dalam kolom Deskripsi untuk menghapus data lama sebelum scan ulang.',
                        confirmButtonColor: '#3b82f6', customClass: { popup: 'rounded-2xl', confirmButton: 'rounded-lg font-bold' }
                    });
                    return;
                }
                document.getElementById('camTitle').innerHTML = '<i class="fas fa-robot text-2xl"></i> AI Part Recognition';
                document.getElementById('camSubtitle').innerText = 'Arahkan kamera ke spare part yang rusak';
                document.getElementById('btnCaptureAction').innerHTML = '<i class="fas fa-search"></i> Scan Part';
            } else {
                document.getElementById('camTitle').innerHTML = '<i class="fas fa-camera text-2xl"></i> Foto Kondisi / Part';
                document.getElementById('camSubtitle').innerText = `Ambil gambar sebagai bukti (Lampiran ${targetIndex})`;
                document.getElementById('btnCaptureAction').innerHTML = '<i class="fas fa-check"></i> Gunakan Foto Ini';
            }

            var modal = document.getElementById('cameraModal');
            var video = document.getElementById('videoElement');
            modal.style.display = 'flex';

            if (navigator.mediaDevices && navigator.mediaDevices.getUserMedia) {
                navigator.mediaDevices.getUserMedia({ video: { facingMode: "environment" } })
                .then(function(stream) {
                    videoStream = stream;
                    video.srcObject = stream;
                })
                .catch(function(err) {
                    Swal.fire('Akses Kamera Gagal', 'Tidak dapat mengakses perangkat kamera. Pastikan izin telah diberikan.', 'error');
                    closeCamera();
                });
            }
        }

        function closeCamera() {
            document.getElementById('cameraModal').style.display = 'none';
            if (videoStream) { videoStream.getTracks().forEach(track => track.stop()); }
        }

        async function capturePhotoAct() {
            var video = document.getElementById('videoElement');
            var canvas = document.getElementById('canvasElement');
            var context = canvas.getContext('2d');

            var MAX_WIDTH = 500; // Sebelumnya 800
            var scale = 1;
            if (video.videoWidth > MAX_WIDTH) {
                scale = MAX_WIDTH / video.videoWidth;
            }

            canvas.width = video.videoWidth * scale;
            canvas.height = video.videoHeight * scale;
            context.drawImage(video, 0, 0, canvas.width, canvas.height);

            // UBAH NILAI INI
            var imageDataUrl = canvas.toDataURL('image/jpeg', 0.3);
            var base64Image = imageDataUrl.split(',')[1];

            closeCamera();

            if (currentCameraMode === 'AI') {
                // ==============================================================
                // TAMBAHAN: OTOMATIS MASUKKAN GAMBAR HASIL SCAN AI KE FOTO 1
                // ==============================================================
                document.getElementById('imgPreview1').src = imageDataUrl;
                document.getElementById('imgPreview1').classList.remove('hidden');
                document.getElementById('icon1').classList.add('hidden');
                document.getElementById('text1').classList.add('hidden');
                document.getElementById('btnDel1').classList.remove('hidden');
                document.getElementById('wo_photo_1').value = base64Image;
                Swal.fire({
                    title: 'Sistem Sedang Memproses...',
                    html: '<p class="text-sm text-slate-500 mb-4">Menganalisis gambar</p><i class="fas fa-robot fa-spin fa-3x text-blue-500"></i>',
                    showConfirmButton: false, allowOutsideClick: false, customClass: { popup: 'rounded-2xl' }
                });

                var equipmentContext = "<%= gv_eqktx %>";
                var promptClue = "";
                if (equipmentContext && equipmentContext.trim() !== "") {
                    promptClue = "Konteks Penting: Spare part ini adalah komponen yang berasal dari mesin/equipment bernama '" + equipmentContext + "'. Gunakan informasi mesin ini untuk membantu mempersempit jenis part yang sedang discan.\n\n";
                }

                var aiPrompt = "Anda adalah asisten mekanik industri ahli. Identifikasi spare part utama pada gambar.\n\n" +
                               promptClue +
                               "ATURAN KETAT OUTPUT:\n" +
                               "1. JANGAN PERNAH menambahkan kalimat penjelasan, alasan, atau basa-basi (DILARANG KERAS menulis 'Tidak ada tulisan', 'Gambar buram', dsb).\n" +
                               "2. Jika ADA tulisan/kode di fisik barang, formatnya: [Nama Barang] - [Kode/Tulisan]. Contoh: 'Bearing - 35 162339420'.\n" +
                               "3. Jika TIDAK ADA tulisan/kode, berikan NAMA BARANGNYA SAJA tanpa embel-embel apapun. Contoh: 'Mounting Bracket' atau 'O-Ring Karet'.\n\n" +
                               "Keluarkan jawaban langsung berupa teks akhirnya saja dalam 1 baris.";

                var payload = { "contents": [{ "parts": [ { "text": aiPrompt }, { "inlineData": { "mimeType": "image/jpeg", "data": base64Image } } ] }] };

                let maxRetries = 3; let success = false; let data = null;

                while (maxRetries > 0 && !success) {
                    try {
                        const response = await fetch("/api/gemini/generate", {
                            method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(payload)
                        });
                        data = await response.json();

                        if (!response.ok) {
                            if (data.error && data.error.message.includes("high demand")) {
                                maxRetries--; await new Promise(r => setTimeout(r, 2000)); continue;
                            } else {
                                throw new Error(data.error ? data.error.message : "API Error");
                            }
                        }
                        success = true;
                    } catch (error) {
                        if (maxRetries <= 1) throw error;
                        maxRetries--; await new Promise(r => setTimeout(r, 2000));
                    }
                }

                try {
                    if (success && data.candidates && data.candidates.length > 0) {
                        var aiResult = data.candidates[0].content.parts[0].text.replace(/[*#-]/g, ' ').replace(/\s+/g, ' ').trim();
                        var keyword = aiResult;

                        Swal.fire({
                            title: 'Mencari di Database SAP...',
                            html: '<p class="text-sm text-slate-500 mb-4">Memindai stok untuk: <br><b class="text-amber-600">'+keyword+'</b></p><i class="fas fa-database fa-spin fa-3x text-amber-500"></i>',
                            showConfirmButton: false, allowOutsideClick: false, customClass: { popup: 'rounded-2xl' }
                        });

                        let formData = new FormData();
                        formData.append('OnInputProcessing', 'search_mat');
                        formData.append('keyword', keyword);

                        fetch('mekanik_wo_process.htm?aufnr=<%= gv_aufnr %>&nik=<%= gv_pernr %>', {
                            method: 'POST',
                            body: formData
                        })
                        .then(response => response.json())
                        .then(sapMaterials => {
                            let hasSapMatch = (sapMaterials && sapMaterials.length > 0);
                            let optionsHtml = `<div class="text-left mt-4 max-h-[400px] overflow-y-auto space-y-2 pr-1">`;

                            optionsHtml += `
                                <label class="flex items-center p-3 rounded-lg border border-brand-200 bg-brand-50 cursor-pointer hover:bg-brand-100 transition-colors shadow-sm">
                                    <input type="radio" name="part_selection" value="|${aiResult}" class="w-5 h-5 text-brand-600 border-slate-300 focus:ring-brand-500" ${!hasSapMatch ? 'checked' : ''}>
                                    <div class="ml-3">
                                        <span class="block text-sm font-bold text-slate-800">${aiResult}</span>
                                        <span class="block text-xs font-medium text-brand-600 mt-0.5"><i class="fas fa-robot mr-1"></i> Hasil Asli Scan AI (Luar SAP)</span>
                                    </div>
                                </label>
                            `;

                            if (hasSapMatch) {
                                optionsHtml += `
                                    <div class="bg-blue-50 border border-blue-200 rounded-lg p-3 mt-4 mb-2 text-left shadow-sm">
                                        <p class="text-xs text-blue-700 leading-relaxed">
                                            <i class="fas fa-info-circle mr-1"></i> <b>Spare part ditemukan!</b> Sistem telah otomatis memilih opsi yang paling sesuai dari SAP. <b>Mohon cek dan konfirmasi</b> apakah pilihan di bawah ini sudah tepat.
                                        </p>
                                    </div>
                                    <div class="text-xs font-bold text-slate-500 uppercase mt-4 mb-3 pl-1 flex items-center gap-2">
                                        <i class="fas fa-database text-amber-500"></i> Ditemukan di SAP (Plant 1200)
                                    </div>
                                `;

                                sapMaterials.forEach((mat, index) => {
                                    let safeDesc = mat.maktx.replace(/"/g, '&quot;');
                                    let cleanStock = parseFloat(mat.stock);
                                    let isOutOfStock = cleanStock <= 0;

                                    let stockBadge = isOutOfStock
                                        ? `<span class="bg-rose-100 text-rose-700 px-2 py-0.5 rounded font-bold text-[10px] ml-1">KOSONG</span>`
                                        : `<span class="bg-amber-100 text-amber-700 px-2 py-0.5 rounded font-bold text-[10px] ml-1">${cleanStock} ${mat.meins}</span>`;

                                    let isChecked = (index === 0) ? 'checked' : '';

                                    optionsHtml += `
                                        <label class="flex items-center p-3 rounded-lg border border-slate-200 bg-white cursor-pointer hover:bg-slate-50 transition-colors shadow-sm ${isOutOfStock ? 'opacity-70' : ''}">
                                            <input type="radio" name="part_selection" value="${mat.matnr}|${safeDesc}" class="w-5 h-5 text-blue-600 border-slate-300 focus:ring-blue-500" ${isChecked}>
                                            <div class="ml-3 w-full">
                                                <span class="block text-sm font-bold text-slate-800">${safeDesc}</span>
                                                <div class="flex items-center justify-between mt-1">
                                                    <span class="text-xs font-medium text-slate-500">Mat: ${mat.matnr}</span>
                                                    <span class="text-xs font-medium text-slate-500 flex items-center">Stok: ${stockBadge}</span>
                                                </div>
                                            </div>
                                        </label>
                                    `;
                                });
                            } else {
                                optionsHtml += `<div class="bg-slate-100 text-slate-500 text-xs text-center p-3 rounded-lg mt-3 italic border border-slate-200">Tidak ada material di SAP yang cocok dengan deteksi.</div>`;
                            }
                            optionsHtml += `</div>`;

                            Swal.fire({
                                title: '<i class="fas fa-list-check text-blue-500 mr-2"></i> Pilih Komponen',
                                html: optionsHtml,
                                showCancelButton: true,
                                confirmButtonText: '<i class="fas fa-check-circle mr-1"></i> Konfirmasi & Lanjut',
                                cancelButtonText: 'Batal',
                                confirmButtonColor: '#3b82f6',
                                customClass: { popup: 'rounded-2xl', confirmButton: 'rounded-lg font-bold shadow-md shadow-blue-500/30', cancelButton: 'rounded-lg font-bold' },
                                preConfirm: () => {
                                    let selected = document.querySelector('input[name="part_selection"]:checked');
                                    if (!selected) {
                                        Swal.showValidationMessage('Silakan pilih salah satu komponen!');
                                        return false;
                                    }
                                    return selected.value;
                                }
                            }).then((result) => {
                                if (result.isConfirmed) {
                                    let parseValue = result.value.split('|');
                                    document.getElementById("matnrField").value = parseValue[0];
                                    document.getElementById("sparepartField").value = parseValue[1];

                                    // ---> INI OBATNYA BOS: Tandai bahwa input ini valid dari AI <---
                                    document.getElementById("sparepartField").dataset.selected = "true";

                                    checkSparePart();
                                    setTimeout(() => document.getElementById("qtyField").focus(), 300);
                                }
                            });
                        })
                        .catch(err => {
                            document.getElementById("matnrField").value = "";
                            document.getElementById("sparepartField").value = aiResult;

                            // ---> INI OBATNYA JUGA: Tandai bahwa input ini valid dari fallback AI <---
                            document.getElementById("sparepartField").dataset.selected = "true";

                            checkSparePart();
                            Swal.fire({
                                icon: 'success', title: 'Scan Berhasil!', text: 'Komponen terdeteksi: ' + aiResult + ' (Gagal meload opsi SAP)',
                                timer: 2000, showConfirmButton: false, customClass: { popup: 'rounded-2xl' }
                            });
                            setTimeout(() => document.getElementById("qtyField").focus(), 300);
                        });

                    } else {
                        throw new Error("Gagal mengenali gambar.");
                    }
                } catch (finalError) {
                    Swal.fire({
                        icon: 'warning', title: 'Layanan Sibuk',
                        text: 'Sistem sedang memproses permintaan dalam jumlah besar. Silakan coba tekan tombol Scan Part kembali.',
                        confirmButtonColor: '#f59e0b', customClass: { popup: 'rounded-2xl', confirmButton: 'rounded-lg font-bold' }
                    });
                }

            } else if (currentCameraMode === 'PHOTO') {
                document.getElementById('imgPreview' + currentTargetPhoto).src = imageDataUrl;
                document.getElementById('imgPreview' + currentTargetPhoto).classList.remove('hidden');
                document.getElementById('icon' + currentTargetPhoto).classList.add('hidden');
                document.getElementById('text' + currentTargetPhoto).classList.add('hidden');
                document.getElementById('btnDel' + currentTargetPhoto).classList.remove('hidden');

                document.getElementById('wo_photo_' + currentTargetPhoto).value = base64Image;
            }
        }

        function selectPhotoSource(index) {
            Swal.fire({
                title: 'Pilih Metode Lampiran',
                text: `Silakan tentukan cara mengambil gambar untuk Foto Bukti ${index}:`,
                icon: 'question',
                showCancelButton: true,
                showDenyButton: true,
                confirmButtonText: '<i class="fas fa-camera mr-1"></i> Kamera Langsung',
                denyButtonText: '<i class="fas fa-image mr-1"></i> Ambil Dari Galeri',
                cancelButtonText: 'Batal',
                confirmButtonColor: '#3b82f6',
                denyButtonColor: '#10b981',
                cancelButtonColor: '#94a3b8',
                customClass: {
                    popup: 'rounded-2xl',
                    confirmButton: 'rounded-lg font-bold py-2.5 px-4',
                    denyButton: 'rounded-lg font-bold py-2.5 px-4',
                    cancelButton: 'rounded-lg font-bold py-2.5 px-4'
                }
            }).then((result) => {
                if (result.isConfirmed) {
                    openCamera('PHOTO', index);
                } else if (result.isDenied) {
                    document.getElementById('galleryInput' + index).click();
                }
            });
        }

        function processGalleryImage(input, index) {
            if (!input.files || !input.files[0]) return;

            Swal.fire({
                title: 'Memproses Gambar...',
                html: '<p class="text-sm text-slate-500 mb-2">Sedang membaca dan mengompresi ukuran file galeri.</p><i class="fas fa-spinner fa-spin fa-2x text-emerald-500"></i>',
                allowOutsideClick: false, showConfirmButton: false, customClass: { popup: 'rounded-2xl' }
            });

            try {
                const file = input.files[0];

                if (!file.type.startsWith('image/')) {
                    throw new Error('File yang Anda pilih bukan format gambar (JPEG/PNG) yang valid.');
                }

                const reader = new FileReader();
                reader.onload = function(e) {
                    try {
                        const img = new Image();
                        img.onload = function() {
                            try {
                                const canvas = document.createElement('canvas');
                                const context = canvas.getContext('2d');

                                // UBAH NILAI INI
                                var MAX_WIDTH = 500; // Sebelumnya 800
                                var scale = 1;
                                if (img.width > MAX_WIDTH) {
                                    scale = MAX_WIDTH / img.width;
                                }

                                canvas.width = img.width * scale;
                                canvas.height = img.height * scale;
                                context.drawImage(img, 0, 0, canvas.width, canvas.height);

                                // UBAH NILAI INI
                                var imageDataUrl = canvas.toDataURL('image/jpeg', 0.3); // Sebelumnya 0.6
                                var base64Image = imageDataUrl.split(',')[1];

                                if (!base64Image || base64Image.length === 0) {
                                    throw new Error('Gagal mengekstrak binary stream data dari gambar.');
                                }

                                document.getElementById('imgPreview' + index).src = imageDataUrl;
                                document.getElementById('imgPreview' + index).classList.remove('hidden');
                                document.getElementById('icon' + index).classList.add('hidden');
                                document.getElementById('text' + index).classList.add('hidden');
                                document.getElementById('btnDel' + index).classList.remove('hidden');

                                document.getElementById('wo_photo_' + index).value = base64Image;

                                input.value = '';
                                Swal.close();

                            } catch (canvasErr) {
                                handleGalleryError('Kompresi Canvas Gagal: ' + canvasErr.message, input);
                            }
                        };
                        img.onerror = function() {
                            handleGalleryError('File gambar yang dipilih korup atau rusak sehingga tidak dapat dirender sistem.', input);
                        };
                        img.src = e.target.result;

                    } catch (loadErr) {
                        handleGalleryError('Gagal memuat file stream ke runtime image object: ' + loadErr.message, input);
                    }
                };
                reader.onerror = function() {
                    handleGalleryError('Sistem operasi perangkat menolak izin pembacaan file local storage.', input);
                };
                reader.readAsDataURL(file);

            } catch (globalErr) {
                handleGalleryError(globalErr.message, input);
            }
        }

        function handleGalleryError(errorMessage, inputElement) {
            if (inputElement) inputElement.value = '';
            Swal.fire({
                icon: 'error',
                title: 'Gagal Memuat File',
                text: errorMessage,
                confirmButtonColor: '#ef4444',
                customClass: { popup: 'rounded-2xl', confirmButton: 'rounded-lg font-bold' }
            });
        }

        function deletePhoto(index) {
            document.getElementById('imgPreview' + index).src = '';
            document.getElementById('imgPreview' + index).classList.add('hidden');
            document.getElementById('icon' + index).classList.remove('hidden');
            document.getElementById('text' + index).classList.remove('hidden');
            document.getElementById('btnDel' + index).classList.add('hidden');
            document.getElementById('wo_photo_' + index).value = '';
        }

        function confirmPR() {
           var inputPart = document.getElementById("sparepartField").value.trim();
           if (inputPart.length > 0) {
               Swal.fire({
                   icon: 'warning', title: 'Ada Part Yang Belum Ditambah',
                   text: 'Anda mengisi deskripsi part tapi belum menekan tombol "+ Tambah Part". Silakan klik Tambah terlebih dahulu.',
                   confirmButtonColor: '#f59e0b', customClass: { popup: 'rounded-2xl', confirmButton: 'rounded-lg font-bold' }
               });
               return;
           }

           if(cartParts.length === 0) {
               Swal.fire({
                   icon: 'warning', title: 'Daftar Kosong',
                   text: 'Anda belum menambahkan satupun komponen ke daftar request.',
                   confirmButtonColor: '#f59e0b', customClass: { popup: 'rounded-2xl', confirmButton: 'rounded-lg font-bold' }
               });
               return;
           }

           var photo1 = document.getElementById("wo_photo_1").value.trim();
           var photo2 = document.getElementById("wo_photo_2").value.trim();
           var hasHistory = document.getElementById("has_history_flag") ? document.getElementById("has_history_flag").value : "";

           if (hasHistory === "X") {
               Swal.fire({
                   title: 'Kirim Request Part Tambahan?',
                   text: `Sistem akan membuat PR untuk ${cartParts.length} komponen tambahan ke dalam WO ini.`,
                   icon: 'question',
                   showCancelButton: true,
                   confirmButtonColor: '#f59e0b',
                   cancelButtonColor: '#94a3b8',
                   confirmButtonText: 'Ya, Request Part',
                   cancelButtonText: 'Batal',
                   customClass: { popup: 'rounded-2xl', confirmButton: 'rounded-lg font-bold', cancelButton: 'rounded-lg font-bold' },
                   showLoaderOnConfirm: true,
                   preConfirm: () => {
                       return true;
                   }
               }).then((result) => {
                   if (result.isConfirmed) {
                       processSubmitPR("SKIP_UPDATE");
                   }
               });
           } else {
               Swal.fire({
                   title: 'Kirim Request & Hold WO?',
                   text: `Sistem akan membuat PR untuk ${cartParts.length} komponen. Silakan tuliskan alasan mengapa WO ini di-Hold:`,
                   icon: 'question',
                   input: 'textarea',
                   inputPlaceholder: 'Misal: Menunggu spare part bearing dari vendor...',
                   showCancelButton: true,
                   confirmButtonColor: '#f59e0b',
                   cancelButtonColor: '#94a3b8',
                   confirmButtonText: 'Ya, Hold & Request',
                   cancelButtonText: 'Batal',
                   customClass: {
                       popup: 'rounded-2xl', confirmButton: 'rounded-lg font-bold', cancelButton: 'rounded-lg font-bold',
                       input: 'rounded-lg border-slate-300 focus:ring-amber-500 focus:border-amber-500'
                   },
                   showLoaderOnConfirm: true,
                   preConfirm: (reason) => {
                       if (!reason || reason.trim() === '') {
                           Swal.showValidationMessage('Alasan On Hold wajib diisi!');
                           return false;
                       }
                       Swal.getInput().setAttribute('readonly', true);
                       return reason;
                   }
               }).then((result) => {
                   if (result.isConfirmed) {
                       processSubmitPR(result.value);
                   }
               });
           }
        }

        function processSubmitPR(reasonValue) {
            var btn = document.getElementById('btnCreatePR');
            if (btn) {
                btn.disabled = true;
                btn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Sedang Memproses...';
                btn.classList.remove('hover:bg-amber-600');
                btn.classList.add('opacity-50', 'cursor-not-allowed', 'pointer-events-none');
            }

            let form = document.getElementById('processForm');
            let hiddenReason = document.createElement('input');
            hiddenReason.type = 'hidden';
            hiddenReason.name = 'hold_reason';
            hiddenReason.value = reasonValue;
            form.appendChild(hiddenReason);

            Swal.fire({
                title: 'Mengirim Data ke SAP...',
                html: 'Mohon tunggu, memproses Purchase Requisition & Status.',
                allowOutsideClick: false,
                allowEscapeKey: false,
                showConfirmButton: false,
                didOpen: () => { Swal.showLoading(); }
            });

            form.action = 'mekanik_wo_process.htm?aufnr=<%= gv_aufnr %>&nik=<%= gv_pernr %>';
            var inputEvent = document.createElement('input');
            inputEvent.type = 'hidden';
            inputEvent.name = 'OnInputProcessing';
            inputEvent.value = 'request_part';
            form.appendChild(inputEvent);
            form.submit();
        }

        // ========================================================================
        // ROUTER KLIK TOMBOL SELESAI
        // ========================================================================
        function triggerSelesai() {
            var isPrev   = '<%= gv_is_preventive %>';
            var orderType = '<%= gv_auart %>';

            if (isPrev === 'X') {
                openPreventiveModal();
            } else if (orderType === 'Z004') {
                confirmSelesaiRelocation();
            } else {
                confirmSelesai();
            }
        }

        function confirmSelesaiRelocation() {
            Swal.fire({
                title: '<div class="text-lg font-bold text-slate-800 border-b pb-2"><i class="fas fa-clipboard-check text-brand-500 mr-2"></i>Konfirmasi Penyelesaian Relocation</div>',
                html: `
                    <div class="text-left mt-4">
                        <p class="text-sm text-slate-600 mb-2">Pastikan proses relokasi sudah <b>100% selesai</b> dan equipment sudah terpasang di lokasi baru.</p>
                    </div>
                `,
                showCancelButton: true,
                confirmButtonColor: '#10b981',
                cancelButtonColor: '#94a3b8',
                confirmButtonText: '<i class="fas fa-check-double mr-1"></i> Ya, Ajukan Selesai',
                cancelButtonText: 'Batal',
                customClass: {
                    popup: 'rounded-2xl',
                    confirmButton: 'rounded-lg font-bold',
                    cancelButton: 'rounded-lg font-bold'
                }
            }).then((result) => {
                if (result.isConfirmed) {
                    var btn = document.getElementById('btnSelesai');
                    if (btn) {
                        btn.disabled = true;
                        btn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Sedang Memproses...';
                        btn.classList.add('opacity-50', 'cursor-not-allowed');
                    }

                    Swal.fire({
                        title: 'Mengirim ke SAP...',
                        html: 'Mohon tunggu, memproses penyelesaian WO Relocation.',
                        allowOutsideClick: false,
                        allowEscapeKey: false,
                        showConfirmButton: false,
                        didOpen: () => { Swal.showLoading(); }
                    });

                    var form = document.getElementById('processForm');

                    // planner_grp diisi default 'RW' otomatis -- mekanik tidak perlu pilih apapun.
                    // Backend ajukan_selesai mewajibkan field ini terisi, jadi kita isi paksa di sini.
                    var inputKategori = document.createElement('input');
                    inputKategori.type = 'hidden';
                    inputKategori.name = 'planner_grp';
                    inputKategori.value = 'RW';
                    form.appendChild(inputKategori);

                    form.action = 'mekanik_wo_process.htm?aufnr=<%= gv_aufnr %>&nik=<%= gv_pernr %>';

                    var inputEvent = document.createElement('input');
                    inputEvent.type = 'hidden';
                    inputEvent.name = 'OnInputProcessing';
                    inputEvent.value = 'ajukan_selesai';
                    form.appendChild(inputEvent);

                    form.submit();
                }
            });
        }

        // --- GLOBAL HELPER UNTUK MULTIPLE CHECKBOX ---
        window.updateChecklist = function(id) {
            let checked = [];
            document.querySelectorAll('.chk-opt-' + id + ':checked').forEach(chk => checked.push(chk.value));
            document.getElementById('ans_' + id).value = checked.join(', ');
        };

        function openPreventiveModal() {
            var rawJson = '<%= gv_proc_fields_json %>';
            var orderType = '<%= gv_auart %>';
            var isRelocation = (orderType === 'Z004');

            if(!rawJson || rawJson === '[]' || rawJson === '') {
                var errMsg = isRelocation
                    ? 'Prosedur Relocation belum disetting untuk Work Order ini!'
                    : 'Prosedur Preventive belum disetting untuk Work Order ini!';
                Swal.fire('Error', errMsg, 'error');
                return;
            }

            var fields = JSON.parse(rawJson);
            var grouped = {};

            // Grouping berdasarkan section
            fields.forEach(f => {
                if(!grouped[f.sec]) grouped[f.sec] = [];
                grouped[f.sec].push(f);
            });

            var htmlContent = `<div class="text-left w-full max-h-[60vh] overflow-y-auto px-2 space-y-4">
                <div class="bg-amber-50 border border-amber-200 rounded-lg p-3 mb-4 text-xs text-amber-700 font-medium">
                    <i class="fas fa-info-circle"></i> Pastikan semua prosedur di bawah ini diperiksa sebelum WO diselesaikan.
                </div>`;

            // Render Form Builder Dinamis Sesuai Type
            Object.keys(grouped).forEach(sec => {
                htmlContent += `
                <div class="border border-slate-200 rounded-lg bg-white shadow-sm overflow-hidden mb-3">
                    <div class="bg-slate-100 p-3 font-bold text-sm text-slate-700 border-b border-slate-200"><i class="fas fa-folder text-blue-500 mr-2"></i> ${sec}</div>
                    <div class="p-3 space-y-3 bg-slate-50">
                `;

                grouped[sec].forEach(f => {
                    let reqMark = f.req === 'X' ? '<span class="text-rose-500">*</span>' : '';
                    let inputHtml = '';

                    // 1. Tipe Pass/Flag/Fail atau Yes/No/N/A
                    if(f.type === 'inspection_check' || f.type === 'yes_no_na') {
                        let opts = f.type === 'inspection_check' ? ['Pass', 'Flag', 'Fail'] : ['Yes', 'No', 'N/A'];
                        let colors = ['bg-emerald-50 text-emerald-700 border-emerald-500', 'bg-amber-50 text-amber-700 border-amber-500', 'bg-rose-50 text-rose-700 border-rose-500'];

                        inputHtml += `<div class="flex gap-2 mb-2">`;
                        opts.forEach((o, i) => {
                            inputHtml += `<button type="button" class="flex-1 py-2 rounded border border-slate-200 bg-white text-xs font-bold text-slate-500 transition-all btn-opt-${f.id}" onclick="selectDynamicOpt(this, '${f.id}', '${o}',
'${colors[i]}')">${o}</button>`;
                        });

                        inputHtml += `</div>
                        <input type="hidden" id="ans_${f.id}" class="proc-ans" data-id="${f.id}" data-req="${f.req}">

                        <div id="dyn_${f.id}" class="hidden flex-col gap-3 mt-3 border-t border-slate-100 pt-3">
                            <div id="btn_grp_${f.id}" class="flex gap-4 text-xs font-bold text-blue-600 hidden">
                                <button type="button" onclick="document.getElementById('note_grp_${f.id}').classList.remove('hidden'); this.classList.add('hidden')">+ Tambah catatan</button>
                                <button type="button" onclick="document.getElementById('photo_grp_${f.id}').classList.remove('hidden'); this.classList.add('hidden')">+ Tambah Foto/File</button>
                            </div>

                            <div id="photo_grp_${f.id}" class="hidden border border-blue-200 border-dashed bg-blue-50 rounded-lg p-4 text-center cursor-pointer hover:bg-blue-100 transition-colors" onclick="document.getElementById('file_${f.id}').click()">
                                <i class="fas fa-image text-blue-500 text-xl mb-1"></i>
                                <div class="text-xs font-bold text-blue-600">Tambah Foto/File</div>
                                <img id="prev_img_${f.id}" class="hidden w-full mt-2 rounded border border-slate-200 object-contain max-h-32">
                                <input type="file" id="file_${f.id}" class="hidden" accept="image/*" onchange="processDynamicPhoto(this, '${f.id}')">
                                <input type="hidden" id="b64_${f.id}">
                            </div>

                            <div id="note_grp_${f.id}" class="hidden">
                                <textarea id="note_val_${f.id}" rows="2" class="w-full p-2 border border-slate-300 rounded-lg text-xs focus:ring-blue-500 focus:border-blue-500 outline-none" placeholder="Masukkan catatan..."></textarea>
                            </div>

                            <label id="followup_grp_${f.id}" class="hidden flex items-center gap-2 text-[10px] font-bold text-rose-700 bg-rose-50 p-2 rounded-lg border border-rose-200 cursor-pointer uppercase">
                                <input type="checkbox" id="flag_${f.id}" class="w-4 h-4 text-rose-600 border-slate-300 rounded focus:ring-rose-500">
                                Tandai untuk work order lanjutan
                            </label>
                        </div>
                        `;
                    }
                    // 2. Tipe Multiple Choice (Satu Pilihan Dropdown)
                    else if(f.type === 'multiple_choice') {
                        let opts = f.opt ? f.opt.split(',') : [];
                        inputHtml += `<select id="ans_${f.id}" class="w-full p-2 border border-slate-300 rounded-lg text-sm proc-ans focus:ring-brand-500 focus:border-brand-500 outline-none cursor-pointer" data-id="${f.id}" data-req="${f.req}">
                            <option value="">-- Pilih --</option>`;
                        opts.forEach(o => {
                            if(o.trim() !== '') inputHtml += `<option value="${o.trim()}">${o.trim()}</option>`;
                        });
                        inputHtml += `</select>`;
                    }
                    // 3. Tipe Checklist (Bisa Pilih Banyak - Checkboxes)
                    else if(f.type === 'checklist') {
                        let opts = f.opt ? f.opt.split(',') : [];
                        inputHtml += `<div class="space-y-2 mt-1">`;
                        opts.forEach((o, i) => {
                            let optVal = o.trim();
                            if (optVal !== '') {
                                inputHtml += `<label class="flex items-center gap-2 text-sm text-slate-700 cursor-pointer">
                                    <input type="checkbox" class="chk-opt-${f.id} w-4 h-4 text-brand-600 rounded border-slate-300 focus:ring-brand-500 cursor-pointer" value="${optVal}" onchange="updateChecklist('${f.id}')">
                                    ${optVal}
                                </label>`;
                            }
                        });
                        inputHtml += `</div><input type="hidden" id="ans_${f.id}" class="proc-ans" data-id="${f.id}" data-req="${f.req}">`;
                    }
                    // 4. Tipe Single Checkbox (Konfirmasi)
                    else if (f.type === 'checkbox') {
                        inputHtml += `<label class="flex items-center gap-2 text-sm text-slate-700 cursor-pointer mt-1">
                            <input type="checkbox" onchange="document.getElementById('ans_${f.id}').value = this.checked ? 'Checked' : ''" class="w-5 h-5 text-brand-600 rounded border-slate-300 focus:ring-brand-500 cursor-pointer">
                            <span class="italic text-slate-500">Centang konfirmasi / validasi</span>
                        </label>
                        <input type="hidden" id="ans_${f.id}" class="proc-ans" data-id="${f.id}" data-req="${f.req}">`;
                    }
                    // 5. Tipe Date
                    else if (f.type === 'date') {
                        inputHtml += `<input type="date" id="ans_${f.id}" class="w-full p-2 border border-slate-300 rounded-lg text-sm proc-ans focus:ring-brand-500 focus:border-brand-500 outline-none" data-id="${f.id}" data-req="${f.req}">`;
                    }
                    // 6. Tipe Amount / Meter Reading (Angka dengan awalan/akhiran unit)
                    else if (f.type === 'amount' || f.type === 'meter_reading') {
                        inputHtml += `<div class="flex">
                            ${f.type === 'amount' ? `<span class="inline-flex items-center px-3 rounded-l-lg border border-r-0 border-slate-300 bg-slate-100 text-slate-500 text-sm font-bold">Rp</span>` : ''}
                            <input type="number" id="ans_${f.id}" class="w-full p-2 border border-slate-300 ${f.type === 'amount' ? 'rounded-r-lg' : (f.type === 'meter_reading' ? 'rounded-l-lg' : 'rounded-lg')} text-sm proc-ans focus:ring-brand-500
focus:border-brand-500 outline-none" data-id="${f.id}" data-req="${f.req}" placeholder="0">
                            ${f.type === 'meter_reading' ? `<span class="inline-flex items-center px-3 rounded-r-lg border border-l-0 border-slate-300 bg-slate-100 text-slate-500 text-sm font-bold">UNIT</span>` : ''}
                        </div>`;
                    }
                    // 7. Tipe Gambar / Tanda Tangan
                    else if (f.type === 'picture' || f.type === 'signature') {
                        inputHtml += `<input type="file" accept="image/*" id="ans_file_${f.id}" class="w-full p-1.5 border border-slate-300 rounded-lg text-sm bg-white focus:ring-brand-500 focus:border-brand-500 outline-none cursor-pointer"
                    onchange="processDynamicPhoto(this, '${f.id}', true)">
                        <input type="hidden" id="b64_${f.id}">
                        <input type="hidden" id="ans_${f.id}" class="proc-ans" data-id="${f.id}" data-req="${f.req}">`;
                    }
                    // 8. Default (Text / Number biasa)
                    else {
                        let inpType = f.type === 'number' ? 'number' : 'text';
                        inputHtml += `<input type="${inpType}" id="ans_${f.id}" class="w-full p-2 border border-slate-300 rounded-lg text-sm proc-ans focus:ring-brand-500 focus:border-brand-500 outline-none" data-id="${f.id}" data-req="${f.req}"
placeholder="Ketik jawaban...">`;
                    }

                    htmlContent += `
                    <div class="bg-white p-3 rounded-xl border border-slate-200 shadow-sm">
                        <label class="block text-[11px] uppercase tracking-wide font-bold text-slate-600 mb-2">${f.lbl} ${reqMark}</label>
                        ${inputHtml}
                    </div>`;
                });
                htmlContent += `</div></div>`;
            });

            htmlContent += `</div>`;

            Swal.fire({
                title: isRelocation ? 'KIRIM LAPORAN RELAYOUT' : 'KIRIM LAPORAN PREVENTIVE',
                html: htmlContent,
                showCancelButton: true,
                confirmButtonText: 'Ajukan Selesai',
                cancelButtonText: 'Batal',
                confirmButtonColor: isRelocation ? '#3b82f6' : '#10b981',
                width: '34rem',
                customClass: { popup: 'rounded-2xl', confirmButton: 'rounded-lg font-bold', cancelButton: 'rounded-lg font-bold' },
                preConfirm: () => {
                    let answersJSON = [];
                    let isValid = true;

                    document.querySelectorAll('.proc-ans').forEach(inp => {
                        let id = inp.getAttribute('data-id');
                        let val = inp.value;
                        let isReq = inp.getAttribute('data-req') === 'X';

                        if(isReq && (!val || val.trim() === '')) isValid = false;

                        if(val) {
                            // Cek jika field dinamis ini punya elemen tambahan note/foto/flag
                            let noteEl = document.getElementById('note_val_' + id);
                            let flagEl = document.getElementById('flag_' + id);
                            let b64El = document.getElementById('b64_' + id);

                            answersJSON.push({
                                item_no: id,
                                answer: val,
                                note: noteEl ? noteEl.value : "",
                                is_followup: (flagEl && flagEl.checked) ? "X" : "",
                                photo_b64: b64El ? b64El.value : ""
                            });
                        }
                    });

                    if(!isValid) { Swal.showValidationMessage('Semua kolom bertanda bintang (*) wajib diisi/dijawab!'); return false; }
                    return JSON.stringify(answersJSON);
                }
            }).then((res) => {
                if(res.isConfirmed) {
                    document.getElementById('woResultField').value = res.value;
                    executeSubmitSelesai();
                }
            });
        }

        // Helper memproses dan mengompres foto dari modal dinamis
        window.processDynamicPhoto = function(inputElement, fieldId, isMainAnswer = false) {
            if (!inputElement.files || !inputElement.files[0]) return;
            const file = inputElement.files[0];
            const reader = new FileReader();

            reader.onload = function(e) {
                const img = new Image();
                img.onload = function() {
                    const canvas = document.createElement('canvas');
                    const context = canvas.getContext('2d');
                    // UBAH NILAI INI
                    var MAX_WIDTH = 500; // Sebelumnya 800
                    var scale = 1;
                    if (img.width > MAX_WIDTH) scale = MAX_WIDTH / img.width;
                    canvas.width = img.width * scale;
                    canvas.height = img.height * scale;
                    context.drawImage(img, 0, 0, canvas.width, canvas.height);

                    // UBAH NILAI INI
                    var base64Image = canvas.toDataURL('image/jpeg', 0.3).split(',')[1]; // Sebelumnya 0.6

                    if (isMainAnswer) {
                        document.getElementById('b64_' + fieldId).value = "data:image/jpeg;base64," + base64Image;
                        document.getElementById('ans_' + fieldId).value = "PHOTO_ATTACHED";
                    } else {
                        document.getElementById('b64_' + fieldId).value = "data:image/jpeg;base64," + base64Image;
                        let previewImg = document.getElementById('prev_img_' + fieldId);
                        previewImg.src = "data:image/jpeg;base64," + base64Image;
                        previewImg.classList.remove('hidden');
                    }
                };
                img.src = e.target.result;
            };
            reader.readAsDataURL(file);
        }

        window.selectDynamicOpt = function(btn, fieldId, val, activeClass) {
            document.querySelectorAll('.btn-opt-' + fieldId).forEach(b => {
                b.className = `flex-1 py-2 rounded border border-slate-200 bg-white text-xs font-bold text-slate-500 transition-all btn-opt-${fieldId}`;
            });
            btn.className = `flex-1 py-2 rounded border-2 transition-all btn-opt-${fieldId} ${activeClass}`;
            document.getElementById('ans_' + fieldId).value = val;

            let dynContainer = document.getElementById('dyn_' + fieldId);
            let btnGrp = document.getElementById('btn_grp_' + fieldId);
            let noteGrp = document.getElementById('note_grp_' + fieldId);
            let photoGrp = document.getElementById('photo_grp_' + fieldId);
            let followUpGrp = document.getElementById('followup_grp_' + fieldId);

            dynContainer.classList.remove('hidden');
            dynContainer.classList.add('flex');

            btnGrp.classList.add('hidden');
            noteGrp.classList.add('hidden');
            photoGrp.classList.add('hidden');
            followUpGrp.classList.add('hidden');

            if(val === 'Pass' || val === 'Yes') {
                btnGrp.classList.remove('hidden');
                if(document.getElementById('note_val_'+fieldId).value) noteGrp.classList.remove('hidden');
                if(document.getElementById('b64_'+fieldId).value) photoGrp.classList.remove('hidden');
            } else {
                noteGrp.classList.remove('hidden');
                photoGrp.classList.remove('hidden');
                followUpGrp.classList.remove('hidden');
                followUpGrp.classList.add('flex');
            }
        }

        // Eksekusi asli menembak backend
        function executeSubmitSelesai() {
            var form = document.getElementById('processForm');
            var orderType = '<%= gv_auart %>';

            var inputKategori = document.createElement('input');
            inputKategori.type = 'hidden';
            inputKategori.name = 'planner_grp';
            // Z004 pakai 'RW' (konsisten sama confirmSelesaiRelocation), Z002 pakai 'PREV'
            inputKategori.value = (orderType === 'Z004') ? 'RW' : 'PREV';
            inputKategori.value = 'PREV';
            form.appendChild(inputKategori);

            form.action = 'mekanik_wo_process.htm?aufnr=<%= gv_aufnr %>&nik=<%= gv_pernr %>';
            var inputEvent = document.createElement('input');
            inputEvent.type = 'hidden';
            inputEvent.name = 'OnInputProcessing';
            inputEvent.value = 'ajukan_selesai';
            form.appendChild(inputEvent);

            Swal.fire({
                title: 'Mengirim Data...',
                html: 'Menyimpan hasil checklist Preventive ke SAP.',
                allowOutsideClick: false,
                didOpen: () => { Swal.showLoading(); }
            });

            form.submit();
        }

        function confirmSelesai() {
           var woNumber = document.getElementById("aufnrField").value;
           var defaultVal = "<%= gv_plant %>" === "1000" ? "10" :
                            "<%= gv_plant %>" === "2000" ? "20" :
                            "<%= gv_plant %>" === "3000" ? "30" : "";

           Swal.fire({
               title: '<div class="text-lg font-bold text-slate-800 border-b pb-2"><i class="fas fa-clipboard-check text-brand-500 mr-2"></i>Konfirmasi Penyelesaian Pekerjaan</div>',
               html: `
                   <div class="text-left mt-4">
                       <p class="text-sm text-slate-600 mb-4">Pastikan perbaikan sudah <b>100% selesai</b> dan mesin siap beroperasi.</p>
                       <div class="bg-amber-50 border border-amber-200 rounded-xl p-4 mb-4">
                           <label class="block text-xs font-bold text-slate-600 mb-2 uppercase">
                               <i class="fas fa-tag text-amber-500 mr-1"></i> Kategori Kerusakan <span class="text-rose-500">*</span>
                           </label>
                           <select id="kategoriSelect" class="w-full px-3 py-2.5 rounded-lg border border-slate-300 bg-white text-sm font-bold focus:outline-none focus:ring-2 focus:ring-amber-500 cursor-pointer">
                               <%= gv_kategori_opts %>
                           </select>
                           <p class="text-xs text-slate-500 mt-2 font-medium">
                               Default kategori sesuai plant. Ubah jika kerusakan berbeda dari yang ditugaskan.
                           </p>
                       </div>
                   </div>
               `,
               showCancelButton: true,
               confirmButtonColor: '#10b981',
               cancelButtonColor: '#94a3b8',
               confirmButtonText: '<i class="fas fa-check-double mr-1"></i> Ya, Ajukan Selesai',
               cancelButtonText: 'Batal',
               customClass: {
                   popup: 'rounded-2xl',
                   confirmButton: 'rounded-lg font-bold',
                   cancelButton: 'rounded-lg font-bold'
               },
               didOpen: () => {
                   var sel = document.getElementById('kategoriSelect');
                   if (sel && "<%= gv_plant %>" !== "") {
                       sel.value = defaultVal;
                   }
               },
               preConfirm: () => {
                   var kategori = document.getElementById('kategoriSelect').value;
                   if (!kategori) {
                       Swal.showValidationMessage('Kategori kerusakan wajib dipilih!');
                       return false;
                   }
                   return kategori;
               }
           }).then((result) => {
               if (result.isConfirmed) {
                   var btn = document.getElementById('btnSelesai');
                   if (btn) {
                       btn.disabled = true;
                       btn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Sedang Memproses...';
                       btn.classList.add('opacity-50', 'cursor-not-allowed');
                   }

                   Swal.fire({
                       title: 'Mengirim ke SAP...',
                       html: 'Mohon tunggu, memproses penyelesaian WO.',
                       allowOutsideClick: false,
                       allowEscapeKey: false,
                       showConfirmButton: false,
                       didOpen: () => { Swal.showLoading(); }
                   });

                   var form = document.getElementById('processForm');

                   var inputKategori = document.createElement('input');
                   inputKategori.type = 'hidden';
                   inputKategori.name = 'planner_grp';
                   inputKategori.value = result.value;
                   form.appendChild(inputKategori);

                   form.action = 'mekanik_wo_process.htm?aufnr=<%= gv_aufnr %>&nik=<%= gv_pernr %>';

                   var inputEvent = document.createElement('input');
                   inputEvent.type = 'hidden';
                   inputEvent.name = 'OnInputProcessing';
                   inputEvent.value = 'ajukan_selesai';
                   form.appendChild(inputEvent);

                   form.submit();
               }
           });
        }

        window.openImagePreview = function(src) {
            document.getElementById('fullPreviewImage').src = src;
            document.getElementById('imagePreviewModal').style.display = 'flex';
        };

        window.closeImagePreview = function() {
            document.getElementById('imagePreviewModal').style.display = 'none';
            setTimeout(() => { document.getElementById('fullPreviewImage').src = ''; }, 300);
        };

        // --- FITUR AUTO-SUGGEST (PENCARIAN MANUAL) ---
        let searchTimeout;
        const sparepartInput = document.getElementById('sparepartField');
        const autocompleteResults = document.getElementById('autocompleteResults');


        // ===========================================
        // VENDOR DROPDOWN WITH SEARCH
        // ===========================================
        const vendorDropdownBtn = document.getElementById('vendorDropdownBtn');
        const vendorDropdown = document.getElementById('vendorDropdown');
        const vendorSearchInput = document.getElementById('vendorSearchInput');
        const vendorListContainer = document.getElementById('vendorListContainer');
        const vendorDisplayText = document.getElementById('vendorDisplayText');
        const vendorField = document.getElementById('vendorField');
        let vendorDataLoaded = false;
        let vendorSearchTimeout;

        function toggleVendorDropdown() {
            if (vendorDropdown.classList.contains('hidden')) {
                vendorDropdown.classList.remove('hidden');
                vendorSearchInput.focus();
                if (!vendorDataLoaded) {
                    loadVendorList('');
                }
            } else {
                vendorDropdown.classList.add('hidden');
            }
        }

        function loadVendorList(keyword) {
            vendorListContainer.innerHTML = '<div class="p-3 text-center text-sm text-slate-500"><i class="fas fa-spinner fa-spin text-blue-500 mr-2"></i>Memuat vendor...</div>';

            let formData = new FormData();
            formData.append('OnInputProcessing', 'search_vendor');
            formData.append('keyword', keyword || '');

            fetch('mekanik_wo_process.htm?aufnr=<%= gv_aufnr %>&nik=<%= gv_pernr %>', {
                method: 'POST',
                body: formData
            })
            .then(response => response.json())
            .then(data => {
                vendorDataLoaded = true;
                if (data && data.length > 0) {
                    renderVendorList(data);
                } else {
                    vendorListContainer.innerHTML = '<div class="p-3 text-center text-sm text-slate-500"><i class="fas fa-exclamation-circle text-amber-500 mr-2"></i>Vendor tidak ditemukan</div>';
                }
            })
            .catch(err => {
                vendorListContainer.innerHTML = '<div class="p-3 text-center text-sm text-rose-500"><i class="fas fa-times-circle mr-2"></i>Gagal memuat vendor</div>';
            });
        }

        function renderVendorList(data) {
            let html = '';
            data.forEach(item => {
                html += '<div class="vendor-option px-3 py-2 hover:bg-blue-50 cursor-pointer transition-colors flex flex-col" data-lifnr="' + item.lifnr + '" data-name1="' + item.name1 + '">';
                html += '<div class="font-bold text-slate-800 text-sm">' + item.lifnr + '</div>';
                html += '<div class="text-xs text-slate-500 truncate">' + item.name1 + '</div>';
                html += '</div>';
            });
            vendorListContainer.innerHTML = html;

            document.querySelectorAll('.vendor-option').forEach(option => {
                option.addEventListener('click', function() {
                    const lifnr = this.dataset.lifnr;
                    const name1 = this.dataset.name1;
                    vendorDisplayText.textContent = lifnr + ' - ' + name1;
                    vendorDisplayText.classList.remove('text-slate-400');
                    vendorDisplayText.classList.add('text-slate-800');
                    vendorField.value = lifnr;
                    vendorDropdown.classList.add('hidden');
                });
            });
        }

        if (vendorSearchInput) {
            vendorSearchInput.addEventListener('input', function() {
                clearTimeout(vendorSearchTimeout);
                const keyword = this.value.trim();
                vendorSearchTimeout = setTimeout(() => {
                    vendorDataLoaded = false;
                    loadVendorList(keyword);
                }, 400);
            });
        }

        document.addEventListener('click', function(e) {
            if (vendorDropdownBtn && vendorDropdown && !vendorDropdownBtn.contains(e.target) && !vendorDropdown.contains(e.target)) {
                vendorDropdown.classList.add('hidden');
            }
        });

        sparepartInput.addEventListener('input', function() {
            clearTimeout(searchTimeout);
            const keyword = this.value.trim();

            // Munculkan tombol silang jika ada isinya
            if (keyword.length > 0) {
                document.getElementById("btnClearPart").classList.remove("hidden");
                document.getElementById("extraFieldsSection").classList.remove("hidden");
            } else {
                clearSparePart();
                autocompleteResults.classList.add('hidden');
                return;
            }

            // Mulai pencarian jika minimal 3 huruf
            if (keyword.length < 3) {
                autocompleteResults.classList.add('hidden');
                return;
            }

            // Tampilkan loading UI di dropdown
            autocompleteResults.innerHTML = '<div class="p-4 text-center text-sm text-slate-500 font-medium"><i class="fas fa-circle-notch fa-spin text-blue-500 mr-2 text-lg"></i>Mencari di database SAP...</div>';
            autocompleteResults.classList.remove('hidden');

            // Debounce: Tunggu user selesai ngetik selama 800ms sebelum nembak backend
            searchTimeout = setTimeout(() => {
                let formData = new FormData();
                formData.append('OnInputProcessing', 'search_mat'); // Pakai event ABAP yang sudah ada
                formData.append('keyword', keyword);

                fetch('mekanik_wo_process.htm?aufnr=<%= gv_aufnr %>&nik=<%= gv_pernr %>', {
                    method: 'POST',
                    body: formData
                })
                .then(response => response.json())
                .then(sapData => {
                    if (sapData && sapData.length > 0) {
                        // JIKA KETEMU DI SAP, TAMPILKAN
                        renderAutocompleteUI(sapData, keyword, 'SAP');
                    } else {
                        // JIKA KOSONG DI SAP, MINTA BANTUAN GEMINI AI SEBAGAI SUGGESTION LUAR
                        autocompleteResults.innerHTML = '<div class="p-4 text-center text-sm text-slate-500 font-medium"><i class="fas fa-robot fa-spin text-amber-500 mr-2 text-lg"></i>Mencari referensi dari AI...</div>';
                        fetchExternalSuggestion(keyword);
                    }
                })
                .catch(err => {
                    autocompleteResults.innerHTML = '<div class="p-3 text-center text-sm text-rose-500">Gagal terhubung ke database.</div>';
                });
            }, 800);
        });

        // Fungsi nembak Gemini untuk cari ide nama part
        async function fetchExternalSuggestion(keyword) {
            var equipmentContext = "<%= gv_eqktx %>";
            var promptClue = equipmentContext ? `pada mesin industri '${equipmentContext}'` : "pada mesin industri umum";

            var aiPrompt = `Saya sedang mencari nama spare part ${promptClue} yang berawalan atau berkaitan dengan kata kunci "${keyword}".
            Tolong berikan 3 nama spesifik spare part yang paling relevan dan masuk akal.
            ATURAN KETAT: Keluarkan format daftar yang dipisahkan oleh tanda koma saja (contoh: Bearing SKF 6204, O-Ring Karet 12mm, V-Belt B-42). Jangan beri teks pengantar apapun.`;

            var payload = { "contents": [{ "parts": [ { "text": aiPrompt } ] }] };

            try {
                const response = await fetch("/api/gemini/generate", {
                    method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(payload)
                });
                const data = await response.json();

                if (data.candidates && data.candidates.length > 0) {
                    let aiResultText = data.candidates[0].content.parts[0].text;
                    let suggestions = aiResultText.split(',').map(item => item.trim()).filter(item => item.length > 0);

                    // Format ulang agar sesuai dengan struktur render UI
                    let formattedData = suggestions.map(s => ({ matnr: "", maktx: s, stock: "N/A" }));
                    renderAutocompleteUI(formattedData, keyword, 'AI');
                } else {
                    autocompleteResults.innerHTML = `<div class="p-4 text-sm text-slate-500 italic text-center">Part tidak ditemukan di SAP maupun referensi sistem. Lanjutkan mengetik untuk input manual.</div>`;
                }
            } catch (e) {
                autocompleteResults.innerHTML = `<div class="p-4 text-sm text-slate-500 italic text-center">Tidak ditemukan di SAP. (Gagal memuat AI Suggestion). Lanjutkan input manual.</div>`;
            }
        }

        // Fungsi Render HTML ke Dropdown (Sudah Diperbaiki)
         function renderAutocompleteUI(data, keyword, source) {
             let html = '<ul class="py-2 divide-y divide-slate-100">';

             // Cek apakah ada maktx di SAP yang sama persis dengan ketikan user (Case Insensitive)
             let hasExactMatch = data.some(item => item.maktx.toUpperCase() === keyword.toUpperCase());

             // JIKA SUMBER DARI SAP DAN TIDAK ADA YANG COCOK PERSIS, SUNTIK OPSI DARURAT DI ATAS
             if (source === 'SAP' && !hasExactMatch) {
                 let safeKeyword = keyword.replace(/'/g, "\\'").replace(/"/g, '&quot;');

                 html += `
                     <li class="px-4 py-2.5 bg-blue-50/70 hover:bg-blue-100 cursor-pointer flex items-center gap-3 transition-colors group"
                         onclick="selectSuggestedPart('', '${safeKeyword}')">
                         <div class="flex-shrink-0 w-8 h-8 rounded-full bg-blue-200 flex items-center justify-center group-hover:scale-110 transition-transform">
                             <i class="fas fa-pen text-blue-600 text-sm"></i>
                         </div>
                         <div class="flex-1 min-w-0">
                             <span class="block text-sm font-bold text-blue-800 truncate">Gunakan: "${keyword}"</span>
                             <span class="block text-[10px] text-blue-600 font-medium">Bypass SAP → Daftarkan sebagai Part Non-SAP</span>
                         </div>
                         <span class="text-[10px] font-bold bg-blue-600 text-white px-2 py-0.5 rounded-md uppercase">Pilih Ini</span>
                     </li>

                     <li class="px-4 py-2.5 bg-amber-50/70 hover:bg-amber-100 cursor-pointer flex items-center gap-3 transition-colors group"
                         onclick="event.stopPropagation(); document.getElementById('autocompleteResults').innerHTML = '<div class=\'p-4 text-center text-sm text-slate-500 font-medium\'><i class=\'fas fa-robot fa-spin text-amber-500 mr-2
text-lg\'></i>Mencari referensi dari AI...</div>'; fetchExternalSuggestion('${safeKeyword}')">
                         <div class="flex-shrink-0 w-8 h-8 rounded-full bg-amber-200 flex items-center justify-center group-hover:scale-110 transition-transform">
                             <i class="fas fa-robot text-amber-700 text-sm"></i>
                         </div>
                         <div class="flex-1 min-w-0">
                             <span class="block text-sm font-bold text-amber-900">Tidak ada yang cocok? Cari via Gemini AI ✨</span>
                             <span class="block text-[10px] text-amber-600 font-medium">Minta bantuan AI untuk cari spesifikasi alternatif</span>
                         </div>
                         <span class="text-[10px] font-bold bg-amber-500 text-white px-2 py-0.5 rounded-md uppercase">Tanya AI</span>
                     </li>
                 `;
             }

             // TAMPILKAN DATA ASLI (BAIK DARI SAP ATAUPUN HASIL GEMINI)
             data.forEach(item => {
                 let isSap = source === 'SAP';
                 let icon = isSap ? '<i class="fas fa-database text-amber-500 text-lg"></i>' : '<i class="fas fa-globe text-blue-500 text-lg"></i>';
                 let badge = isSap
                     ? `<span class="text-[10px] font-bold bg-amber-100 text-amber-700 px-2 py-1 rounded-md border border-amber-200 uppercase">Stok: ${item.stock}</span>`
                     : `<span class="text-[10px] font-bold bg-blue-50 text-blue-600 px-2 py-1 rounded-md border border-blue-200 uppercase"><i class="fas fa-magic mr-1"></i>Ide AI</span>`;

                 // Escape string untuk Maktx yang ada tanda kutipnya
                 let safeMaktx = item.maktx.replace(/'/g, "\\'").replace(/"/g, '&quot;');

                 html += `
                     <li class="px-4 py-3 hover:bg-slate-50 cursor-pointer flex items-start gap-3 transition-colors group" onclick="selectSuggestedPart('${item.matnr}', '${safeMaktx}')">
                         <div class="flex-shrink-0 w-8 h-8 rounded-full bg-slate-100 flex items-center justify-center group-hover:scale-110 transition-transform mt-1">
                             ${icon}
                         </div>
                         <div class="flex-1 flex flex-col min-w-0">
                             <span class="text-sm font-bold text-slate-800 break-words whitespace-normal leading-tight">${item.maktx}</span>
                             ${isSap ? `<span class="text-xs text-slate-500 font-medium font-mono mt-0.5">${item.matnr}</span>` : '<span class="text-[10px] text-slate-400 mt-0.5">Part Non-SAP (Request Baru)</span>'}
                         </div>
                         <div class="flex-shrink-0 ml-1">
                             ${badge}
                         </div>
                     </li>
                 `;
             });
             html += '</ul>';
             autocompleteResults.innerHTML = html;
         }

        // Eksekusi ketika user klik salah satu opsi dari dropdown
        window.selectSuggestedPart = function(matnr, desc) {
            document.getElementById('matnrField').value = matnr;
            document.getElementById('sparepartField').value = desc;
            autocompleteResults.classList.add('hidden');

            // Matikan/Kunci kamera manual setelah terpilih
            document.getElementById("btnScanCam").classList.add("opacity-80", "bg-slate-500", "hover:bg-slate-600");
            document.getElementById("btnScanCam").classList.remove("bg-blue-600", "hover:bg-blue-700");
            document.getElementById("btnScanCam").innerHTML = '<i class="fas fa-lock"></i> Scanner Terkunci';

            setTimeout(() => document.getElementById("qtyField").focus(), 150);
        }

        // Tutup dropdown kalau diklik di luar area
        document.addEventListener('click', function(e) {
            if (!sparepartInput.contains(e.target) && !autocompleteResults.contains(e.target)) {
                autocompleteResults.classList.add('hidden');
            }
        });

        // Modifikasi existing function clearSparePart
        const _originalClearPart = clearSparePart;
        clearSparePart = function() {
            _originalClearPart(); // Jalankan yg lama
            autocompleteResults.classList.add('hidden');

            // Buka kunci tombol scanner
            document.getElementById("btnScanCam").classList.remove("opacity-80", "bg-slate-500", "hover:bg-slate-600");
            document.getElementById("btnScanCam").classList.add("bg-blue-600", "hover:bg-blue-700");
            document.getElementById("btnScanCam").innerHTML = '<i class="fas fa-camera"></i> Gunakan AI Scanner';
        }

        // Fungsi untuk buka/tutup kunci input manual
        function toggleManualInput() {
            var inputField = document.getElementById("sparepartField");
            var btnToggle = document.getElementById("btnToggleManual");

            if (inputField.disabled) {
                // Aktifkan Field
                inputField.disabled = false;
                inputField.classList.remove("bg-slate-100", "text-slate-500", "disabled:cursor-not-allowed", "disabled:opacity-70");
                inputField.classList.add("bg-white", "text-slate-800");

                btnToggle.classList.replace("bg-slate-200", "bg-blue-100");
                btnToggle.classList.replace("text-slate-700", "text-blue-700");
                btnToggle.classList.replace("border-slate-300", "border-blue-300");
                btnToggle.innerHTML = '<i class="fas fa-keyboard text-lg"></i> Ketik Manual Aktif';

                inputField.focus();
            } else {
                // Kunci Kembali
                inputField.disabled = true;
                inputField.classList.add("bg-slate-100", "text-slate-500", "disabled:cursor-not-allowed", "disabled:opacity-70");
                inputField.classList.remove("bg-white", "text-slate-800");

                btnToggle.classList.replace("bg-blue-100", "bg-slate-200");
                btnToggle.classList.replace("text-blue-700", "text-slate-700");
                btnToggle.classList.replace("border-blue-300", "border-slate-300");
                btnToggle.innerHTML = '<i class="fas fa-keyboard text-lg"></i> Aktifkan Ketik Manual';

                clearSparePart(); // Bersihkan isi jika dinonaktifkan
            }
        }

        // Reset flag data-selected saat teknisi mengetik ulang
        document.getElementById('sparepartField').addEventListener('input', function() {
            this.dataset.selected = "false";
        });

        // LOGIKA HAPUS TEKS NGAWUR JIKA KLIK DI LUAR
        document.addEventListener('click', function(e) {
            const sparepartInput = document.getElementById('sparepartField');
            const autocompleteResults = document.getElementById('autocompleteResults');

            if (!sparepartInput.contains(e.target) && !autocompleteResults.contains(e.target)) {
                autocompleteResults.classList.add('hidden');

                // Cek jika input ada isinya tapi belum diverifikasi (diklik dari list)
                let currentText = sparepartInput.value.trim();
                if (currentText !== "" && sparepartInput.dataset.selected !== "true") {
                    clearSparePart();

                    Swal.fire({
                        icon: 'warning',
                        title: 'Pilihan Tidak Valid',
                        text: 'Anda wajib memilih komponen dari daftar (SAP/AI) yang muncul di bawah kolom pencarian.',
                        timer: 3000,
                        showConfirmButton: false,
                        customClass: { popup: 'rounded-2xl' }
                    });
                }
            }
        });

        // Pastikan mengupdate flag saat item dari list dipilih
        window.selectSuggestedPart = function(matnr, desc) {
            document.getElementById('matnrField').value = matnr;
            document.getElementById('sparepartField').value = desc;
            document.getElementById('sparepartField').dataset.selected = "true"; // TANDAI SUDAH DIPILIH SAH

            autocompleteResults.classList.add('hidden');
            checkSparePart();
            setTimeout(() => document.getElementById("qtyField").focus(), 150);
        }
    </script>
</body>
</html>




oninit:
* =================================================================
* PROTEKSI AUTHENTICATION & AUTHORIZATION (KHUSUS MEKANIK)
* =================================================================
DATA: lv_secure_nik TYPE string,
      lv_role       TYPE string,
      lv_session    TYPE string.

lv_session = runtime->session_id.
cl_bsp_server_side_cookie=>get_server_cookie(
  EXPORTING
    name                  = 'AUTH_COOKIE'
    application_name      = runtime->application_name
    application_namespace = runtime->application_namespace
    username              = space
    session_id            = lv_session
    data_name             = 'USER_NIK'
  CHANGING
    data_value            = lv_secure_nik
).

IF lv_secure_nik IS INITIAL.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

SELECT SINGLE user_role FROM zuser_maint INTO @lv_role WHERE nik = @lv_secure_nik.
IF lv_role <> 'MEKANIK'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* PROSES DATA
* =================================================================
" 1. TANGKAP PARAMETER URL & SET DEFAULT
DATA: lv_aufnr TYPE aufnr,
      lv_equnr TYPE equnr.

gv_aufnr = request->get_form_field( 'aufnr' ).
gv_pernr = lv_secure_nik. " <--- NIK DIKUNCI DARI COOKIE

lv_aufnr = gv_aufnr.
CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
  EXPORTING input  = lv_aufnr
  IMPORTING output = lv_aufnr.

IF lv_aufnr IS NOT INITIAL.
  " --- MODIFIKASI DISINI: Tambahkan lv_equnr untuk di-select ---
  SELECT SINGLE werks equnr
    FROM viaufks
    INTO (gv_plant, lv_equnr)
    WHERE aufnr = lv_aufnr.

  " === DETEKSI PREVENTIVE & AMBIL SOAL PROCEDURE ===
  DATA: lv_auart TYPE auart.
  SELECT SINGLE auart INTO lv_auart FROM viaufks WHERE aufnr = lv_aufnr.

  gv_auart = lv_auart.

  IF lv_auart = 'Z002' OR lv_auart = 'Z004'.
    DATA: lv_proc_id TYPE char10.

    " Tarik mapping procedure dari ZPM_WO_MAP
    SELECT SINGLE proc_id INTO lv_proc_id FROM zpm_wo_map WHERE aufnr = lv_aufnr.

    " gv_is_preventive BARU diset X kalau proc_id beneran ada
    IF lv_proc_id IS NOT INITIAL.
      gv_is_preventive = 'X'.
      DATA: lt_dtl TYPE TABLE OF zpm_proc_dtl,
            ls_dtl TYPE zpm_proc_dtl.

      " FIX: Gunakan ASCENDING (ABAP Syntax), bukan ASC
      SELECT * INTO TABLE lt_dtl FROM zpm_proc_dtl WHERE proc_id = lv_proc_id ORDER BY task_id ASCENDING.

      " Rangkai String JSON Manual agar aman untuk JS
      gv_proc_fields_json = '['.
      LOOP AT lt_dtl INTO ls_dtl.
        IF sy-tabix > 1. gv_proc_fields_json = gv_proc_fields_json && ','. ENDIF.

        gv_proc_fields_json = gv_proc_fields_json &&
        |\{"id":"{ ls_dtl-task_id }","sec":"{ ls_dtl-section_nm }","lbl":"{ ls_dtl-task_label }","type":"{ ls_dtl-task_type }","req":"{ ls_dtl-is_req }","opt":"{ ls_dtl-options }"\}|.
      ENDLOOP.
      gv_proc_fields_json = gv_proc_fields_json && ']'.
    ENDIF.
  ENDIF.

  " --- TAMBAHAN BARU: Tarik Nama Equipment (EQKTX) dari tabel EQKT ---
  CLEAR gv_eqktx.
  IF lv_equnr IS NOT INITIAL.
    SELECT SINGLE eqktx
      FROM eqkt
      INTO gv_eqktx
      WHERE equnr = lv_equnr
        AND spras = sy-langu.
  ENDIF.
ENDIF.

" 2. TARIK MATERIAL GROUP (ESP) BIAR DROPDOWN GAK KOSONG
TYPES: BEGIN OF ty_matkl,
         matkl TYPE matkl,
         wgbez TYPE wgbez,
       END OF ty_matkl.

DATA: lt_matkl TYPE TABLE OF ty_matkl,
      ls_matkl TYPE ty_matkl.

SELECT matkl wgbez FROM t023t
  INTO TABLE lt_matkl
  WHERE spras = sy-langu
    AND matkl LIKE 'ESP%'.

CLEAR gv_matkl_options.
LOOP AT lt_matkl INTO ls_matkl.
  CONCATENATE gv_matkl_options
              '<option value="' ls_matkl-matkl '">' ls_matkl-matkl ' - ' ls_matkl-wgbez '</option>'
              INTO gv_matkl_options.
ENDLOOP.

" =================================================================
" STEP 3: BANGUN DROPDOWN KATEGORI KERUSAKAN BERDASARKAN PLANT
" =================================================================
CLEAR gv_kategori_opts.
CASE gv_plant.
  WHEN '1000'.
    CONCATENATE gv_kategori_opts
      '<option value="">-- Pilih Kategori Kerusakan --</option>'
      '<option value="11">11 - AIRMATIC BREAKDOWN</option>'
      '<option value="12">12 - ELECTRICAL BREAKDOWN</option>'
      '<option value="13">13 - MECHANIC BREAKDOWN</option>'
      '<option value="14">14 - ELECTRONIC BREAKDOWN</option>'
      '<option value="15">15 - ELECTROMETER BREAKDOWN</option>'
    INTO gv_kategori_opts.
  WHEN '2000'.
    CONCATENATE gv_kategori_opts
      '<option value="">-- Pilih Kategori Kerusakan --</option>'
      '<option value="21">21 - AIRMATIC BREAKDOWN</option>'
      '<option value="22">22 - ELECTRICAL BREAKDOWN</option>'
      '<option value="23">23 - MECHANIC BREAKDOWN</option>'
      '<option value="24">24 - ELECTRONIC BREAKDOWN</option>'
      '<option value="25">25 - ELECTROMETER BREAKDOWN</option>'
    INTO gv_kategori_opts.
  WHEN '3000'.
    CONCATENATE gv_kategori_opts
      '<option value="">-- Pilih Kategori Kerusakan --</option>'
      '<option value="31">31 - AIRMATIC BREAKDOWN</option>'
      '<option value="32">32 - ELECTRICAL BREAKDOWN</option>'
      '<option value="33">33 - MECHANIC BREAKDOWN</option>'
      '<option value="34">34 - ELECTRONIC BREAKDOWN</option>'
      '<option value="35">35 - ELECTROMETER BREAKDOWN</option>'
    INTO gv_kategori_opts.
  WHEN OTHERS.
    CONCATENATE gv_kategori_opts
      '<option value="">-- Plant tidak dikenali --</option>'
    INTO gv_kategori_opts.
ENDCASE.


oninput:
DATA: lv_b64_1   TYPE string,
      lv_b64_2   TYPE string,
      lv_db_note TYPE string.

DATA: lv_event        TYPE string,
      lv_aufnr_conv   TYPE aufnr,
      lv_aufpl        TYPE co_aufpl,
      lv_vornr        TYPE vornr,
      lv_act_type     TYPE afvc-larnt.

DATA: lv_parts_data  TYPE string,
      lt_rows        TYPE TABLE OF string,
      lv_row         TYPE string,
      lt_cols        TYPE TABLE OF string,
      lv_part_matnr  TYPE string,
      lv_part_desc   TYPE string,
      lv_part_qty    TYPE string,
      lv_part_um     TYPE string,
      lv_part_plant  TYPE string,
      lv_part_gl     TYPE string,
      lv_part_price  TYPE string,
      lv_part_matkl  TYPE string,
      lv_part_purgrp TYPE string,
      lv_part_vendor TYPE string,
      lv_qty_sap     TYPE menge_d,
      lv_error_found TYPE c VALUE ''.

DATA: lt_methods     TYPE TABLE OF bapi_alm_order_method,
      ls_method      TYPE bapi_alm_order_method,
      lt_component   TYPE TABLE OF bapi_alm_order_component,
      ls_component   TYPE bapi_alm_order_component,
      lt_comp_up     TYPE TABLE OF bapi_alm_order_component_up,
      ls_comp_up     TYPE bapi_alm_order_component_up,
      lt_return      TYPE TABLE OF bapiret2,
      ls_return      TYPE bapiret2.

DATA: lt_text        TYPE TABLE OF bapi_alm_text,
      ls_text        TYPE bapi_alm_text,
      lt_text_lines  TYPE TABLE OF bapi_alm_text_lines,
      ls_text_lines  TYPE bapi_alm_text_lines,
      lv_item_no     TYPE n LENGTH 4 VALUE 10.

DATA: lt_methods_hold  TYPE TABLE OF bapi_alm_order_method,
      ls_method_hold  TYPE bapi_alm_order_method,
      lt_userstat_hold TYPE TABLE OF bapi_alm_order_usrstat,
      ls_userstat_hold TYPE bapi_alm_order_usrstat,
      lt_return_hold   TYPE TABLE OF bapiret2.

DATA: lt_timetickets   TYPE TABLE OF bapi_alm_timeconfirmation,
      ls_timeticket    TYPE bapi_alm_timeconfirmation,
      ls_return_conf   TYPE bapiret2,
      lt_detail_return TYPE TABLE OF bapi_alm_return,
      ls_detail_return TYPE bapi_alm_return.

" Deklarasi Variabel Helper BAPI & Text
DATA: lv_ref_no      TYPE bapi_alm_order_method-refnumber,
      lv_temp_um     TYPE string,
      lv_short_text  TYPE c LENGTH 40,
      lv_comp_idx    TYPE i VALUE 0,
      lv_text_idx    TYPE i VALUE 0.

" Tangkap Trigger dari Frontend
lv_event = request->get_form_field( 'OnInputProcessing' ).
gv_aufnr = request->get_form_field( 'aufnr' ).
gv_pernr = request->get_form_field( 'pernr' ).

" BYPASS AUTHORIZATION USER EXIT UNTUK MEKANIK
DATA: lv_tiket_bypass TYPE c VALUE 'X'.
EXPORT flag = lv_tiket_bypass TO MEMORY ID 'Z_WEB_BYPASS'.

" =========================================================================
" EVENT AJAX SEARCH MATERIAL DARI GEMINI AI (PLANT 1200, ERSA/FHMI)
" =========================================================================
IF lv_event = 'search_mat'.
  DATA: lv_keyword   TYPE string,
        lv_json_res TYPE string.

  lv_keyword = request->get_form_field( 'keyword' ).
  TRANSLATE lv_keyword TO UPPER CASE.

  TYPES: BEGIN OF ty_mat_search,
           matnr TYPE mara-matnr,
           maktx TYPE makt-maktx,
           meins TYPE mara-meins,
           stock TYPE mard-labst,
           score TYPE i,
         END OF ty_mat_search.

  DATA: lt_mat_search TYPE TABLE OF ty_mat_search,
        ls_mat_search TYPE ty_mat_search,
        lv_stock_str  TYPE string.

  DATA: lt_words TYPE TABLE OF string,
        lv_word  TYPE string,
        lv_where TYPE string,
        lv_first TYPE c VALUE 'X'.

  SPLIT lv_keyword AT space INTO TABLE lt_words.

  lv_where = ''.
  LOOP AT lt_words INTO lv_word.
    CONDENSE lv_word.
    IF strlen( lv_word ) > 2.
      IF lv_first = 'X'.
        lv_where = |( t~maktx LIKE '%{ lv_word }%'|.
        lv_first = ' '.
      ELSE.
        lv_where = lv_where && | OR t~maktx LIKE '%{ lv_word }%'|.
      ENDIF.
    ENDIF.
  ENDLOOP.

  IF lv_first = ' '.
    lv_where = lv_where && ' )'.
  ELSE.
    lv_where = |t~maktx LIKE '%{ lv_keyword }%'|.
  ENDIF.

  SELECT DISTINCT m~matnr t~maktx m~meins
    INTO CORRESPONDING FIELDS OF TABLE lt_mat_search
    FROM marc AS c
    INNER JOIN mara AS m ON c~matnr = m~matnr
    INNER JOIN makt AS t ON m~matnr = t~matnr
    WHERE c~werks = '1200'
      AND m~mtart IN ('ERSA', 'FHMI')
      AND t~spras = sy-langu
      AND (lv_where).

  LOOP AT lt_mat_search INTO ls_mat_search.
    SELECT SUM( labst ) INTO ls_mat_search-stock
      FROM mard
      WHERE matnr = ls_mat_search-matnr
        AND werks = '1200'.

    IF ls_mat_search-meins = 'ST'.
      ls_mat_search-meins = 'PC'.
    ENDIF.

    ls_mat_search-score = 0.
    LOOP AT lt_words INTO lv_word.
      CONDENSE lv_word.
      IF strlen( lv_word ) > 2.
        DATA: lv_search_word TYPE string.
        lv_search_word = |*{ lv_word }*|.
        IF ls_mat_search-maktx CP lv_search_word.
          ls_mat_search-score = ls_mat_search-score + 1.
        ENDIF.
      ENDIF.
    ENDLOOP.
    MODIFY lt_mat_search FROM ls_mat_search.
  ENDLOOP.

  SORT lt_mat_search BY score DESCENDING stock DESCENDING.

  lv_json_res = '['.
  LOOP AT lt_mat_search INTO ls_mat_search.
    IF sy-tabix > 1.
      lv_json_res = lv_json_res && ','.
    ENDIF.

    lv_stock_str = ls_mat_search-stock.
    CONDENSE lv_stock_str NO-GAPS.

    SHIFT ls_mat_search-matnr LEFT DELETING LEADING '0'.
    REPLACE ALL OCCURRENCES OF '"' IN ls_mat_search-maktx WITH '\"'.

    lv_json_res = lv_json_res && |\{"matnr":"{ ls_mat_search-matnr }", "maktx":"{ ls_mat_search-maktx }", "stock":"{ lv_stock_str }", "meins":"{ ls_mat_search-meins }"\}|.
  ENDLOOP.
  lv_json_res = lv_json_res && ']'.

  CALL METHOD _m_response->set_cdata EXPORTING data = lv_json_res.
  CALL METHOD _m_response->set_header_field EXPORTING name = 'Content-Type' value = 'application/json'.
  navigation->response_complete( ).

  FREE MEMORY ID 'Z_WEB_BYPASS'.

  RETURN.

" =========================================================================
" EVENT: SEARCH VENDOR (DROPDOWN WITH SEARCH)
" =========================================================================
ELSEIF lv_event = 'search_vendor'.
  DATA: lv_vendor_keyword TYPE string,
        lv_vendor_pattern TYPE c LENGTH 100,
        lv_vendor_json    TYPE string.

  lv_vendor_keyword = request->get_form_field( 'keyword' ).
  TRANSLATE lv_vendor_keyword TO UPPER CASE.

  CONCATENATE '%' lv_vendor_keyword '%' INTO lv_vendor_pattern.

  TYPES: BEGIN OF ty_vendor_search,
           lifnr TYPE lfa1-lifnr,
           name1 TYPE lfa1-name1,
         END OF ty_vendor_search.

  DATA: lt_vendor_search TYPE TABLE OF ty_vendor_search,
        ls_vendor_search TYPE ty_vendor_search.

  SELECT lifnr name1
    INTO CORRESPONDING FIELDS OF TABLE lt_vendor_search
    FROM lfa1
    UP TO 200 ROWS
    WHERE lifnr LIKE lv_vendor_pattern
       OR name1 LIKE lv_vendor_pattern.

  lv_vendor_json = '['.
  LOOP AT lt_vendor_search INTO ls_vendor_search.
    IF sy-tabix > 1.
      lv_vendor_json = lv_vendor_json && ','.
    ENDIF.

    SHIFT ls_vendor_search-lifnr LEFT DELETING LEADING '0'.
    REPLACE ALL OCCURRENCES OF '"' IN ls_vendor_search-name1 WITH '"'.

    CONCATENATE lv_vendor_json '{"lifnr":"' ls_vendor_search-lifnr '", "name1":"' ls_vendor_search-name1 '"}' INTO lv_vendor_json.
  ENDLOOP.
  lv_vendor_json = lv_vendor_json && ']'.

  CALL METHOD _m_response->set_cdata EXPORTING data = lv_vendor_json.
  CALL METHOD _m_response->set_header_field EXPORTING name = 'Content-Type' value = 'application/json'.
  navigation->response_complete( ).

  FREE MEMORY ID 'Z_WEB_BYPASS'.

  RETURN.

ELSEIF lv_event = 'refresh_page'.
  gv_message = ''.

" =========================================================================
" EVENT 1: REQUEST SPARE PART (ON HOLD) - FIXED MULTI-INDEX & LONG TEXT BAPI
" =========================================================================
ELSEIF lv_event = 'request_part'.

  lv_aufnr_conv = gv_aufnr.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_aufnr_conv IMPORTING output = lv_aufnr_conv.

  SELECT SINGLE aufpl FROM afko INTO lv_aufpl WHERE aufnr = lv_aufnr_conv.
  IF sy-subrc = 0. SELECT SINGLE vornr FROM afvc INTO lv_vornr WHERE aufpl = lv_aufpl. ENDIF.
  IF lv_vornr IS INITIAL. lv_vornr = '0010'. ENDIF.

  CLEAR lv_act_type.
  SELECT SINGLE larnt INTO lv_act_type FROM afvc WHERE aufpl = lv_aufpl AND vornr = lv_vornr.

  DATA: lv_rsnum_old TYPE afko-rsnum,
        lt_resb_old  TYPE TABLE OF resb.
  SELECT SINGLE rsnum FROM afko INTO lv_rsnum_old WHERE aufnr = lv_aufnr_conv.
  IF lv_rsnum_old IS NOT INITIAL.
    SELECT * FROM resb INTO TABLE lt_resb_old WHERE rsnum = lv_rsnum_old.
  ENDIF.

  " >>> BAPI KOMPONEN <<<
  lv_parts_data = request->get_form_field( 'parts_data' ).
  SPLIT lv_parts_data AT '^' INTO TABLE lt_rows.

  DATA: lv_max_posnr TYPE n LENGTH 4 VALUE '0000',
        ls_resb_tmp  TYPE resb.

  IF lt_resb_old[] IS NOT INITIAL.
    LOOP AT lt_resb_old INTO ls_resb_tmp.
      IF ls_resb_tmp-posnr > lv_max_posnr.
        lv_max_posnr = ls_resb_tmp-posnr.
      ENDIF.
    ENDLOOP.
  ENDIF.

  lv_item_no = lv_max_posnr + 10.
  IF lv_item_no = '0000'. lv_item_no = '0010'. ENDIF.

  " Reset Counter Terpisah Sebelum Looping
  lv_comp_idx = 0.
  lv_text_idx = 0.

  " === LOOPING SPARE PART ===
  LOOP AT lt_rows INTO lv_row.
    CHECK lv_row IS NOT INITIAL.

    " CLEAR semua variabel per item
    CLEAR: lv_part_matnr, lv_part_desc, lv_part_qty, lv_part_um,
           lv_part_plant, lv_part_gl, lv_part_price, lv_part_matkl,
           lv_part_purgrp, lv_part_vendor, lv_short_text, lv_qty_sap, lv_temp_um.

    SPLIT lv_row AT '|' INTO TABLE lt_cols.

    " Parsing kolom presisi sesuai urutan JS (matnr|desc|qty|um|plant|gl|price|matkl|purgrp|vendor)
    READ TABLE lt_cols INTO lv_part_matnr  INDEX 1.
    READ TABLE lt_cols INTO lv_part_desc   INDEX 2.
    READ TABLE lt_cols INTO lv_part_qty    INDEX 3.
    READ TABLE lt_cols INTO lv_part_um     INDEX 4.
    READ TABLE lt_cols INTO lv_part_plant  INDEX 5.
    READ TABLE lt_cols INTO lv_part_gl     INDEX 6.
    READ TABLE lt_cols INTO lv_part_price  INDEX 7.
    READ TABLE lt_cols INTO lv_part_matkl  INDEX 8.
    READ TABLE lt_cols INTO lv_part_purgrp INDEX 9.
    READ TABLE lt_cols INTO lv_part_vendor INDEX 10.

    lv_qty_sap = lv_part_qty.
    IF lv_part_um = 'PC'. lv_part_um = 'ST'. ENDIF.

    " Potong Short Text Max 40 Karakter
    IF strlen( lv_part_desc ) > 40.
      lv_short_text = lv_part_desc(40).
    ELSE.
      lv_short_text = lv_part_desc.
    ENDIF.

    IF lv_part_matnr IS NOT INITIAL.
      CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
        EXPORTING input  = lv_part_matnr
        IMPORTING output = lv_part_matnr
        EXCEPTIONS OTHERS = 1.
    ENDIF.

    " -----------------------------------------------------------------
    " 1. COMPONENT METHOD & DATA (Pakai Counter Khusus COMPONENT)
    " -----------------------------------------------------------------
    lv_comp_idx = lv_comp_idx + 1.
    lv_ref_no   = lv_comp_idx.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_ref_no IMPORTING output = lv_ref_no.

    CLEAR ls_method.
    ls_method-refnumber   = lv_ref_no. " Ref 000001 = Baris 1 it_component, Ref 000002 = Baris 2, dst.
    ls_method-objecttype = 'COMPONENT'.
    ls_method-method     = 'CREATE'.
    CONCATENATE lv_aufnr_conv lv_vornr INTO ls_method-objectkey.
    APPEND ls_method TO lt_methods.

    CLEAR ls_component. CLEAR ls_comp_up.
    ls_component-activity              = lv_vornr.
    ls_component-item_number           = lv_item_no.
    ls_component-item_cat              = 'N'.

    IF lv_part_matnr IS NOT INITIAL.
      ls_component-material            = lv_part_matnr.
      ls_comp_up-material              = 'X'.
    ENDIF.

    ls_component-requirement_quantity  = lv_qty_sap.
    ls_component-requirement_quantity_unit = lv_part_um.
    ls_component-plant                 = lv_part_plant.
    ls_component-matl_group            = lv_part_matkl.
    ls_component-pur_group             = lv_part_purgrp.
    ls_component-gl_account            = lv_part_gl.
    IF lv_part_vendor IS NOT INITIAL.
      ls_component-vendor_no           = lv_part_vendor.
    ENDIF.
    ls_component-item_text1            = lv_short_text.
    ls_component-purch_org             = '1000'.

    IF lv_part_price IS NOT INITIAL. ls_component-price = lv_part_price. ELSE. ls_component-price = '1'. ENDIF.
    ls_component-price_unit = '1'. ls_component-currency = 'IDR'.
    APPEND ls_component TO lt_component.

    ls_comp_up-activity = 'X'. ls_comp_up-item_cat = 'X'. ls_comp_up-item_text1 = 'X'.
    ls_comp_up-item_number = 'X'.
    ls_comp_up-requirement_quantity = 'X'. ls_comp_up-requirement_quantity_unit = 'X'.
    ls_comp_up-plant = 'X'. ls_comp_up-purch_org = 'X'. ls_comp_up-matl_group = 'X'.
    ls_comp_up-pur_group = 'X'. ls_comp_up-gl_account = 'X'.
    IF lv_part_vendor IS NOT INITIAL.
      ls_comp_up-vendor_no = 'X'.
    ENDIF.
    ls_comp_up-price = 'X'. ls_comp_up-price_unit = 'X'. ls_comp_up-currency = 'X'.
    APPEND ls_comp_up TO lt_comp_up.

    " -----------------------------------------------------------------
    " 2. TEXT METHOD & DATA (Pakai Counter Khusus TEXT)
    " -----------------------------------------------------------------
    IF strlen( lv_part_desc ) > 40.
      lv_text_idx = lv_text_idx + 1. " Indeks terpisah khusus tabel it_text!
      lv_ref_no   = lv_text_idx.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_ref_no IMPORTING output = lv_ref_no.

      CLEAR ls_method.
      ls_method-refnumber   = lv_ref_no. " Ref 000001 = Baris 1 it_text, Ref 000002 = Baris 2 it_text, dst.
      ls_method-objecttype = 'TEXT'.
      ls_method-method     = 'CREATE'.

      CLEAR ls_method-objectkey.
      ls_method-objectkey+0(12)  = lv_aufnr_conv.
      ls_method-objectkey+12(4)  = lv_vornr.
      ls_method-objectkey+16(4)  = lv_item_no.
      APPEND ls_method TO lt_methods.

      DATA: lv_line_cnt TYPE i.
      DESCRIBE TABLE lt_text_lines LINES lv_line_cnt.

      CLEAR ls_text.
      ls_text-orderid    = lv_aufnr_conv.
      ls_text-activity   = lv_vornr.
      ls_text-res_item   = lv_item_no.
      ls_text-langu      = sy-langu.
      ls_text-textstart  = lv_line_cnt + 1.
      ls_text-textend    = lv_line_cnt + 1.
      APPEND ls_text TO lt_text.

      CLEAR ls_text_lines.
      ls_text_lines-tdformat = '*'.
      ls_text_lines-tdline   = lv_part_desc.
      APPEND ls_text_lines TO lt_text_lines.
    ENDIF.

    lv_item_no = lv_item_no + 10.
  ENDLOOP.

  " -----------------------------------------------------------------
  " 3. SAVE METHOD (Cukup 1 Baris di Luar Loop)
  " -----------------------------------------------------------------
  CLEAR ls_method.
  ls_method-refnumber   = '000001'.
  ls_method-objecttype = ''.
  ls_method-method     = 'SAVE'.
  ls_method-objectkey  = lv_aufnr_conv.
  APPEND ls_method TO lt_methods.

  CLEAR lv_error_found.

  TRY.
      CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
        TABLES
          it_methods      = lt_methods
          it_component    = lt_component
          it_component_up = lt_comp_up
          it_text         = lt_text
          it_text_lines   = lt_text_lines
          return          = lt_return.

    CATCH cx_sy_message_in_plugin_mode.
      gv_message = 'GAGAL! Proses diblokir oleh validasi User Exit SAP (ZXC01U23). Pastikan G/L Account & Plant sudah sesuai.'.
      lv_error_found = 'X'.
    CATCH cx_root INTO DATA(lx_root).
      gv_message = |GAGAL SYSTEM: { lx_root->get_text( ) }|.
      lv_error_found = 'X'.
  ENDTRY.

  IF lv_error_found IS INITIAL.
    LOOP AT lt_return INTO ls_return WHERE type = 'E' OR type = 'A'.
      gv_message = |GAGAL! Pesan SAP: { ls_return-message }|. lv_error_found = 'X'. EXIT.
    ENDLOOP.
  ENDIF.

  IF lv_error_found IS INITIAL.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

    DATA: lv_photo_1 TYPE string,
          lv_photo_2 TYPE string,
          lv_note    TYPE string,
          ls_photo   TYPE zwo_photo,
          lv_ts      TYPE string.

    lv_photo_1 = request->get_form_field( 'wo_photo_1' ).
    lv_photo_2 = request->get_form_field( 'wo_photo_2' ).
    lv_note    = request->get_form_field( 'wo_note' ).
    lv_ts = sy-datum && sy-uzeit.

    DATA: lv_first_new_item TYPE rspos.
    CLEAR lv_first_new_item.

    DATA: lv_rsnum_new TYPE afko-rsnum,
          lt_resb_new  TYPE TABLE OF resb,
          ls_resb_new  TYPE resb.
    SELECT SINGLE rsnum FROM afko INTO lv_rsnum_new WHERE aufnr = lv_aufnr_conv.
    IF lv_rsnum_new IS NOT INITIAL.
      SELECT * FROM resb INTO TABLE lt_resb_new WHERE rsnum = lv_rsnum_new.
    ENDIF.

    LOOP AT lt_resb_new INTO ls_resb_new.
      READ TABLE lt_resb_old WITH KEY rspos = ls_resb_new-rspos TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        IF lv_first_new_item IS INITIAL.
          lv_first_new_item = ls_resb_new-rspos.
        ENDIF.

        IF lv_photo_1 IS NOT INITIAL OR lv_note IS NOT INITIAL.
          CLEAR ls_photo.
          ls_photo-mandt      = sy-mandt.
          ls_photo-aufnr      = lv_aufnr_conv.
          ls_photo-rspos      = ls_resb_new-rspos.
          ls_photo-photo_id   = '01'.
          ls_photo-timestamp  = lv_ts.
          ls_photo-uploader   = gv_pernr.
          ls_photo-photo_b64  = lv_photo_1.
          ls_photo-photo_note = lv_note.
          MODIFY zwo_photo FROM ls_photo.
        ENDIF.

        IF lv_photo_2 IS NOT INITIAL.
          CLEAR ls_photo.
          ls_photo-mandt      = sy-mandt.
          ls_photo-aufnr      = lv_aufnr_conv.
          ls_photo-rspos      = ls_resb_new-rspos.
          ls_photo-photo_id   = '02'.
          ls_photo-timestamp  = lv_ts.
          ls_photo-uploader   = gv_pernr.
          ls_photo-photo_b64  = lv_photo_2.
          MODIFY zwo_photo FROM ls_photo.
        ENDIF.
      ENDIF.
    ENDLOOP.

    DATA: lv_start_date_h TYPE datum, lv_start_time_h TYPE uzeit,
          lv_end_date_h   TYPE datum, lv_end_time_h   TYPE uzeit,
          lv_duration_h   TYPE i, lv_start_sec_h  TYPE i, lv_end_sec_h    TYPE i.

    lv_end_date_h = sy-datum. lv_end_time_h = sy-uzeit.

    SELECT iedd iedz INTO (lv_start_date_h, lv_start_time_h) FROM afru
      WHERE aufnr = lv_aufnr_conv AND stokz = space
      ORDER BY rueck DESCENDING rmzhl DESCENDING.
      EXIT.
    ENDSELECT.

    IF sy-subrc = 0 AND lv_start_date_h IS NOT INITIAL.
      lv_duration_h = ( lv_end_date_h - lv_start_date_h ) * 1440.
      lv_start_sec_h = ( lv_start_time_h(2) * 3600 ) + ( lv_start_time_h+2(2) * 60 ) + lv_start_time_h+4(2).
      lv_end_sec_h   = ( lv_end_time_h(2) * 3600 ) + ( lv_end_time_h+2(2) * 60 ) + lv_end_time_h+4(2).

      lv_duration_h = lv_duration_h + ( ( lv_end_sec_h - lv_start_sec_h ) / 60 ).
      IF lv_duration_h <= 0. lv_duration_h = 1. ENDIF.
    ELSE.
      lv_start_date_h = lv_end_date_h. lv_start_time_h = lv_end_time_h. lv_duration_h = 1.
    ENDIF.

    DATA: lv_reason_frontend TYPE string.
    lv_reason_frontend = request->get_form_field( 'hold_reason' ).

    IF lv_reason_frontend <> 'SKIP_UPDATE'.
      CLEAR lt_timetickets. CLEAR ls_timeticket.
      ls_timeticket-orderid         = lv_aufnr_conv.
      ls_timeticket-operation       = lv_vornr.
      ls_timeticket-act_work        = lv_duration_h.
      ls_timeticket-un_work         = 'MIN'.
      ls_timeticket-act_type        = lv_act_type.
      ls_timeticket-exec_start_date = lv_start_date_h.
      ls_timeticket-exec_start_time = lv_start_time_h.
      ls_timeticket-exec_fin_date   = lv_end_date_h.
      ls_timeticket-exec_fin_time   = lv_end_time_h.
      ls_timeticket-fin_conf        = space.

      IF lv_reason_frontend IS NOT INITIAL.
        IF strlen( lv_reason_frontend ) > 40.
          ls_timeticket-conf_text = lv_reason_frontend(40).
        ELSE.
          ls_timeticket-conf_text = lv_reason_frontend.
        ENDIF.
      ELSE.
        ls_timeticket-conf_text = 'ON_HOLD (MENUNGGU PART)'.
      ENDIF.

      ls_timeticket-clear_res       = space.
      ls_timeticket-pers_no         = gv_pernr.
      APPEND ls_timeticket TO lt_timetickets.

      CALL FUNCTION 'BAPI_ALM_CONF_CREATE' TABLES timetickets = lt_timetickets.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
    ENDIF.

    CLEAR lt_methods_hold. CLEAR lt_userstat_hold.
    CLEAR ls_method_hold.
    ls_method_hold-refnumber  = '000001'.
    ls_method_hold-objecttype = 'USERSTATUS'.
    ls_method_hold-method     = 'CHANGE'.
    ls_method_hold-objectkey  = lv_aufnr_conv.
    APPEND ls_method_hold TO lt_methods_hold.

    CLEAR ls_method_hold.
    ls_method_hold-refnumber  = '000001'.
    ls_method_hold-objecttype = ''.
    ls_method_hold-method     = 'SAVE'.
    ls_method_hold-objectkey  = lv_aufnr_conv.
    APPEND ls_method_hold TO lt_methods_hold.

    CLEAR ls_userstat_hold.
    ls_userstat_hold-user_st_text = 'HOLD'.
    ls_userstat_hold-langu        = sy-langu.
    APPEND ls_userstat_hold TO lt_userstat_hold.

    CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN' TABLES it_methods = lt_methods_hold it_userstatus = lt_userstat_hold.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

    gv_message = 'BERHASIL! Waktu dihentikan, Spare part diajukan & Status On Hold.'.

    TYPES: BEGIN OF ty_push_user,
             sub_endpoint TYPE string,
             sub_p256dh   TYPE string,
             sub_auth     TYPE string,
           END OF ty_push_user.

    DATA: lt_push_users   TYPE TABLE OF ty_push_user,
          ls_push_user    TYPE ty_push_user,
          lo_client       TYPE REF TO if_http_client,
          lv_json_payload TYPE string,
          lv_wo_clean_pr  TYPE string,
          lv_target_url   TYPE string.

    lv_wo_clean_pr = lv_aufnr_conv.
    SHIFT lv_wo_clean_pr LEFT DELETING LEADING '0'.

    lv_target_url = |https://fiori-maintenance.kayumebel.net/sap(bD1lbiZjPTMwMA==)/bc/bsp/sap/z_maint_app/purchasing_req_detail.htm?wo_no={ lv_wo_clean_pr }&item_no={ lv_first_new_item }|.

    SELECT sub_endpoint sub_p256dh sub_auth
      INTO TABLE lt_push_users
      FROM zuser_maint
      WHERE user_role = 'PURCHASING'.

    LOOP AT lt_push_users INTO ls_push_user.
      IF ls_push_user-sub_endpoint IS NOT INITIAL.
        CLEAR lv_json_payload.
        CONCATENATE
          `{`
          `"endpoint":"` ls_push_user-sub_endpoint `",`
          `"p256dh":"` ls_push_user-sub_p256dh `",`
          `"auth":"` ls_push_user-sub_auth `",`
          `"title":"PR Baru - WO ` lv_wo_clean_pr `",`
          `"body":"Mekanik membutuhkan Spare Part. Segera proses Purchase Requisition di SAP.",`
          `"url":"` lv_target_url `"`
          `}` INTO lv_json_payload.

        CALL METHOD cl_http_client=>create_by_url
          EXPORTING
            url                 = 'http://192.168.254.167:3000/kirim-notif'
          IMPORTING
            client              = lo_client.

        IF lo_client IS BOUND.
          lo_client->request->set_method( 'POST' ).
          lo_client->request->set_content_type( 'application/json' ).
          lo_client->request->set_cdata( lv_json_payload ).

          lo_client->send( ).
          lo_client->receive( ).
          lo_client->close( ).
        ENDIF.
      ENDIF.
    ENDLOOP.

  ELSE.
    CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
  ENDIF.

" =========================================================================
" EVENT 1.5: LANJUTKAN WO (RESET HOLD & START TIMER LAGI)
" =========================================================================
ELSEIF lv_event = 'lanjut_wo'.

  lv_aufnr_conv = request->get_form_field( 'aufnr' ).
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_aufnr_conv IMPORTING output = lv_aufnr_conv.

  SELECT SINGLE aufpl FROM afko INTO lv_aufpl WHERE aufnr = lv_aufnr_conv.
  IF sy-subrc = 0. SELECT SINGLE vornr FROM afvc INTO lv_vornr WHERE aufpl = lv_aufpl. ENDIF.
  IF lv_vornr IS INITIAL. lv_vornr = '0010'. ENDIF.

  CLEAR lv_act_type.
  SELECT SINGLE larnt INTO lv_act_type FROM afvc WHERE aufpl = lv_aufpl AND vornr = lv_vornr.

  IF lv_act_type IS INITIAL.
    lv_act_type = 'F001'.
  ENDIF.

  CLEAR lt_methods_hold. CLEAR lt_userstat_hold. CLEAR lt_return_hold.
  CLEAR ls_method_hold.
  ls_method_hold-refnumber  = '000001'.
  ls_method_hold-objecttype = 'USERSTATUS'.
  ls_method_hold-method     = 'CHANGE'.
  ls_method_hold-objectkey  = lv_aufnr_conv.
  APPEND ls_method_hold TO lt_methods_hold.

  CLEAR ls_method_hold.
  ls_method_hold-refnumber  = '000001'.
  ls_method_hold-objecttype = ''.
  ls_method_hold-method     = 'SAVE'.
  ls_method_hold-objectkey  = lv_aufnr_conv.
  APPEND ls_method_hold TO lt_methods_hold.

  CLEAR ls_userstat_hold.
  ls_userstat_hold-user_st_text = 'HOLD'.
  ls_userstat_hold-inactive     = 'X'.
  ls_userstat_hold-langu        = sy-langu.
  APPEND ls_userstat_hold TO lt_userstat_hold.

  CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN' TABLES it_methods = lt_methods_hold it_userstatus = lt_userstat_hold.
  CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

  CLEAR lt_timetickets. CLEAR ls_timeticket.
  ls_timeticket-orderid         = lv_aufnr_conv.
  ls_timeticket-operation       = lv_vornr.
  ls_timeticket-act_work        = '1'.
  ls_timeticket-un_work         = 'MIN'.
  ls_timeticket-act_type        = lv_act_type.
  ls_timeticket-exec_start_date = sy-datum.
  ls_timeticket-exec_start_time = sy-uzeit.
  ls_timeticket-exec_fin_date   = sy-datum.
  ls_timeticket-exec_fin_time   = sy-uzeit.
  ls_timeticket-fin_conf        = space.
  ls_timeticket-conf_text       = 'RESUMED'.
  ls_timeticket-clear_res       = space.
  ls_timeticket-pers_no         = gv_pernr.
  APPEND ls_timeticket TO lt_timetickets.

  CALL FUNCTION 'BAPI_ALM_CONF_CREATE' TABLES timetickets = lt_timetickets detail_return = lt_detail_return.

  CLEAR lv_error_found.
  LOOP AT lt_detail_return INTO ls_detail_return WHERE type = 'E' OR type = 'A'.
    gv_message = |GAGAL! Pesan SAP: { ls_detail_return-message }|. lv_error_found = 'X'. EXIT.
  ENDLOOP.

  IF lv_error_found IS INITIAL.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
    gv_message = 'BERHASIL! Waktu pengerjaan mulai dihitung kembali.'.
  ELSE.
    CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
  ENDIF.

" =========================================================================
" EVENT 1.6: ON HOLD TANPA SPARE PART - KHUSUS RELOCATION (Z004)
" =========================================================================
ELSEIF lv_event = 'hold_no_part'.

  DATA: lv_reason_nopart TYPE string.
  lv_reason_nopart = request->get_form_field( 'hold_reason' ).

  IF lv_reason_nopart IS INITIAL.
    gv_message = 'GAGAL! Alasan On Hold wajib diisi.'.
  ELSE.

    lv_aufnr_conv = request->get_form_field( 'aufnr' ).
    IF lv_aufnr_conv IS INITIAL. lv_aufnr_conv = gv_aufnr. ENDIF.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_aufnr_conv IMPORTING output = lv_aufnr_conv.

    DATA: lv_auart_check TYPE auart.
    CLEAR lv_auart_check.
    SELECT SINGLE auart FROM viaufks INTO lv_auart_check WHERE aufnr = lv_aufnr_conv.

    IF lv_auart_check <> 'Z004'.
      gv_message = 'GAGAL! On Hold tanpa spare part hanya berlaku untuk Order Type Relocation (Z004).'.
    ELSE.

      SELECT SINGLE aufpl FROM afko INTO lv_aufpl WHERE aufnr = lv_aufnr_conv.
      IF sy-subrc = 0. SELECT SINGLE vornr FROM afvc INTO lv_vornr WHERE aufpl = lv_aufpl. ENDIF.
      IF lv_vornr IS INITIAL. lv_vornr = '0010'. ENDIF.

      CLEAR lv_act_type.
      SELECT SINGLE larnt INTO lv_act_type FROM afvc WHERE aufpl = lv_aufpl AND vornr = lv_vornr.
      IF lv_act_type IS INITIAL.
        lv_act_type = 'F001'.
      ENDIF.

      DATA: lv_start_date_hnp TYPE datum, lv_start_time_hnp TYPE uzeit,
            lv_end_date_hnp   TYPE datum, lv_end_time_hnp   TYPE uzeit,
            lv_duration_hnp   TYPE i, lv_start_sec_hnp TYPE i, lv_end_sec_hnp TYPE i.

      lv_end_date_hnp = sy-datum. lv_end_time_hnp = sy-uzeit.

      SELECT iedd iedz INTO (lv_start_date_hnp, lv_start_time_hnp) FROM afru
        WHERE aufnr = lv_aufnr_conv AND stokz = space
        ORDER BY rueck DESCENDING rmzhl DESCENDING.
        EXIT.
      ENDSELECT.

      IF sy-subrc = 0 AND lv_start_date_hnp IS NOT INITIAL.
        lv_duration_hnp = ( lv_end_date_hnp - lv_start_date_hnp ) * 1440.
        lv_start_sec_hnp = ( lv_start_time_hnp(2) * 3600 ) + ( lv_start_time_hnp+2(2) * 60 ) + lv_start_time_hnp+4(2).
        lv_end_sec_hnp   = ( lv_end_time_hnp(2) * 3600 ) + ( lv_end_time_hnp+2(2) * 60 ) + lv_end_time_hnp+4(2).
        lv_duration_hnp = lv_duration_hnp + ( ( lv_end_sec_hnp - lv_start_sec_hnp ) / 60 ).
        IF lv_duration_hnp <= 0. lv_duration_hnp = 1. ENDIF.
      ELSE.
        lv_start_date_hnp = lv_end_date_hnp. lv_start_time_hnp = lv_end_time_hnp. lv_duration_hnp = 1.
      ENDIF.

      CLEAR lt_timetickets. CLEAR ls_timeticket. CLEAR lt_detail_return.
      ls_timeticket-orderid         = lv_aufnr_conv.
      ls_timeticket-operation       = lv_vornr.
      ls_timeticket-act_work        = lv_duration_hnp.
      ls_timeticket-un_work         = 'MIN'.
      ls_timeticket-act_type        = lv_act_type.
      ls_timeticket-exec_start_date = lv_start_date_hnp.
      ls_timeticket-exec_start_time = lv_start_time_hnp.
      ls_timeticket-exec_fin_date   = lv_end_date_hnp.
      ls_timeticket-exec_fin_time   = lv_end_time_hnp.
      ls_timeticket-fin_conf        = space.

      IF strlen( lv_reason_nopart ) > 40.
        ls_timeticket-conf_text = lv_reason_nopart(40).
      ELSE.
        ls_timeticket-conf_text = lv_reason_nopart.
      ENDIF.

      ls_timeticket-clear_res       = space.
      ls_timeticket-pers_no         = gv_pernr.
      APPEND ls_timeticket TO lt_timetickets.

      CALL FUNCTION 'BAPI_ALM_CONF_CREATE' TABLES timetickets = lt_timetickets detail_return = lt_detail_return.

      CLEAR lv_error_found.
      LOOP AT lt_detail_return INTO ls_detail_return WHERE type = 'E' OR type = 'A'.
        gv_message = |GAGAL! Pesan SAP: { ls_detail_return-message }|. lv_error_found = 'X'. EXIT.
      ENDLOOP.

      IF lv_error_found IS INITIAL.
        CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
        gv_message = 'BERHASIL! WO Relocation di-Hold tanpa request spare part.'.
      ELSE.
        CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
      ENDIF.

    ENDIF.

  ENDIF.

" =========================================================================
" EVENT 2: MULAI WO (MENGIRIM TIKET PCNF 1 MENIT)
" =========================================================================
ELSEIF lv_event = 'mulai_wo'.

  lv_aufnr_conv = request->get_form_field( 'aufnr' ).
  IF lv_aufnr_conv IS INITIAL. lv_aufnr_conv = gv_aufnr. ENDIF.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_aufnr_conv IMPORTING output = lv_aufnr_conv.

  SELECT SINGLE aufpl FROM afko INTO lv_aufpl WHERE aufnr = lv_aufnr_conv.
  IF sy-subrc = 0. SELECT SINGLE vornr FROM afvc INTO lv_vornr WHERE aufpl = lv_aufpl. ENDIF.
  IF lv_vornr IS INITIAL. lv_vornr = '0010'. ENDIF.

  CLEAR lv_act_type.
  SELECT SINGLE larnt INTO lv_act_type FROM afvc WHERE aufpl = lv_aufpl AND vornr = lv_vornr.

  IF lv_act_type IS INITIAL.
    lv_act_type = 'F001'.
  ENDIF.

  CLEAR lt_timetickets. CLEAR ls_timeticket.
  ls_timeticket-orderid         = lv_aufnr_conv.
  ls_timeticket-operation       = lv_vornr.
  ls_timeticket-act_work        = '1'.
  ls_timeticket-un_work         = 'MIN'.
  ls_timeticket-act_type        = lv_act_type.
  ls_timeticket-exec_start_date = sy-datum.
  ls_timeticket-exec_start_time = sy-uzeit.
  ls_timeticket-exec_fin_date   = sy-datum.
  ls_timeticket-exec_fin_time   = sy-uzeit.
  ls_timeticket-fin_conf        = space.
  ls_timeticket-conf_text       = 'STARTED'.
  ls_timeticket-clear_res       = space.
  ls_timeticket-pers_no         = gv_pernr.
  APPEND ls_timeticket TO lt_timetickets.

  CALL FUNCTION 'BAPI_ALM_CONF_CREATE'
    IMPORTING return = ls_return_conf
    TABLES timetickets = lt_timetickets detail_return = lt_detail_return.

  CLEAR lv_error_found.
  LOOP AT lt_detail_return INTO ls_detail_return WHERE type = 'E' OR type = 'A'.
    gv_message = |GAGAL! Pesan SAP: { ls_detail_return-message }|. lv_error_found = 'X'. EXIT.
  ENDLOOP.

  IF lv_error_found IS INITIAL.
    IF ls_return_conf-type = 'E' OR ls_return_conf-type = 'A'.
      gv_message = |GAGAL! Pesan SAP: { ls_return_conf-message }|.
    ELSE.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
      gv_message = 'BERHASIL! Pekerjaan Dimulai.'.
    ENDIF.
  ENDIF.

" =========================================================================
" EVENT 3: SELESAI WO
" =========================================================================
ELSEIF lv_event = 'selesai_wo'.

  lv_aufnr_conv = request->get_form_field( 'aufnr' ).
  IF lv_aufnr_conv IS INITIAL. lv_aufnr_conv = gv_aufnr. ENDIF.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_aufnr_conv IMPORTING output = lv_aufnr_conv.

  SELECT SINGLE aufpl FROM afko INTO lv_aufpl WHERE aufnr = lv_aufnr_conv.
  IF sy-subrc = 0. SELECT SINGLE vornr FROM afvc INTO lv_vornr WHERE aufpl = lv_aufpl. ENDIF.
  IF lv_vornr IS INITIAL. lv_vornr = '0010'. ENDIF.

  CLEAR lv_act_type.
  SELECT SINGLE larnt INTO lv_act_type FROM afvc WHERE aufpl = lv_aufpl AND vornr = lv_vornr.

  DATA: lv_start_date_f TYPE datum, lv_start_time_f TYPE uzeit,
        lv_end_date_f   TYPE datum, lv_end_time_f   TYPE uzeit,
        lv_duration_f   TYPE i,    lv_start_sec_f  TYPE i,    lv_end_sec_f TYPE i.

  lv_end_date_f = sy-datum. lv_end_time_f = sy-uzeit.

  SELECT iedd iedz INTO (lv_start_date_f, lv_start_time_f) FROM afru
    WHERE aufnr = lv_aufnr_conv AND stokz = space
    ORDER BY rueck DESCENDING rmzhl DESCENDING.
    EXIT.
  ENDSELECT.

  IF sy-subrc = 0 AND lv_start_date_f IS NOT INITIAL.
    lv_duration_f = ( lv_end_date_f - lv_start_date_f ) * 1440.
    lv_start_sec_f = ( lv_start_time_f(2) * 3600 ) + ( lv_start_time_f+2(2) * 60 ) + lv_start_time_f+4(2).
    lv_end_sec_f   = ( lv_end_time_f(2) * 3600 ) + ( lv_end_time_f+2(2) * 60 ) + lv_end_time_f+4(2).
    lv_duration_f  = lv_duration_f + ( ( lv_end_sec_f - lv_start_sec_f ) / 60 ).
    IF lv_duration_f <= 0. lv_duration_f = 1. ENDIF.
  ELSE.
    lv_start_date_f = lv_end_date_f. lv_start_time_f = lv_end_time_f. lv_duration_f = 1.
  ENDIF.

  CLEAR lt_timetickets. CLEAR ls_timeticket.
  ls_timeticket-orderid         = lv_aufnr_conv.
  ls_timeticket-operation       = lv_vornr.
  ls_timeticket-act_work        = lv_duration_f.
  ls_timeticket-un_work         = 'MIN'.
  ls_timeticket-act_type        = lv_act_type.
  ls_timeticket-exec_start_date = lv_start_date_f.
  ls_timeticket-exec_start_time = lv_start_time_f.
  ls_timeticket-exec_fin_date   = lv_end_date_f.
  ls_timeticket-exec_fin_time   = lv_end_time_f.
  ls_timeticket-fin_conf        = 'X'.
  ls_timeticket-conf_text       = 'COMPLETED'.
  ls_timeticket-clear_res       = 'X'.
  ls_timeticket-pers_no         = gv_pernr.
  APPEND ls_timeticket TO lt_timetickets.

  CALL FUNCTION 'BAPI_ALM_CONF_CREATE'
    IMPORTING return = ls_return_conf
    TABLES timetickets   = lt_timetickets
           detail_return = lt_detail_return.

  CLEAR lv_error_found.
  LOOP AT lt_detail_return INTO ls_detail_return WHERE type = 'E' OR type = 'A'.
    gv_message = |GAGAL! Pesan SAP: { ls_detail_return-message }|. lv_error_found = 'X'. EXIT.
  ENDLOOP.

  IF lv_error_found IS INITIAL.
    IF ls_return_conf-type = 'E' OR ls_return_conf-type = 'A'.
      gv_message = |GAGAL! Pesan SAP: { ls_return_conf-message }|.
    ELSE.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
      gv_message = |BERHASIL! Pekerjaan Selesai (Durasi sesi terakhir: { lv_duration_f } Menit).|.
    ENDIF.
  ENDIF.

" =========================================================================
" EVENT 4: AJUKAN SELESAI - PILIH KATEGORI KERUSAKAN / SAVE PREVENTIVE
" =========================================================================
ELSEIF lv_event = 'ajukan_selesai'.

  DATA: lv_planner_input TYPE ingrp,
        lv_aufnr_aj      TYPE aufnr.

  lv_aufnr_aj      = request->get_form_field( 'aufnr' ).
  lv_planner_input = request->get_form_field( 'planner_grp' ).

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_aufnr_aj
    IMPORTING output = lv_aufnr_aj.

  DATA: lv_aufpl_aj   TYPE co_aufpl,
        lv_vornr_aj   TYPE vornr,
        lv_acttype_aj TYPE afvc-larnt.

  SELECT SINGLE aufpl FROM afko INTO lv_aufpl_aj WHERE aufnr = lv_aufnr_aj.
  IF sy-subrc = 0.
    SELECT SINGLE vornr FROM afvc INTO lv_vornr_aj WHERE aufpl = lv_aufpl_aj.
  ENDIF.
  IF lv_vornr_aj IS INITIAL. lv_vornr_aj = '0010'. ENDIF.

  SELECT SINGLE larnt INTO lv_acttype_aj FROM afvc
    WHERE aufpl = lv_aufpl_aj AND vornr = lv_vornr_aj.

  IF lv_planner_input IS INITIAL.
    gv_message = 'ERROR: Kategori kerusakan wajib dipilih!'.
  ELSE.

    CLEAR lv_error_found.

    " STEP 1: KIRIM TIME CONFIRMATION FINAL (CNF)
    DATA: lv_start_date_aj TYPE datum, lv_start_time_aj TYPE uzeit,
          lv_end_date_aj   TYPE datum, lv_end_time_aj   TYPE uzeit,
          lv_duration_aj   TYPE i,
          lv_start_sec_aj  TYPE i,
          lv_end_sec_aj    TYPE i.

    lv_end_date_aj = sy-datum.
    lv_end_time_aj = sy-uzeit.

    SELECT iedd iedz INTO (lv_start_date_aj, lv_start_time_aj) FROM afru
      WHERE aufnr = lv_aufnr_aj AND stokz = space
      ORDER BY rueck DESCENDING rmzhl DESCENDING.
      EXIT.
    ENDSELECT.

    IF sy-subrc = 0 AND lv_start_date_aj IS NOT INITIAL.
      lv_duration_aj  = ( lv_end_date_aj - lv_start_date_aj ) * 1440.
      lv_start_sec_aj = ( lv_start_time_aj(2) * 3600 ) + ( lv_start_time_aj+2(2) * 60 ) + lv_start_time_aj+4(2).
      lv_end_sec_aj   = ( lv_end_time_aj(2) * 3600 ) + ( lv_end_time_aj+2(2) * 60 ) + lv_end_time_aj+4(2).
      lv_duration_aj  = lv_duration_aj + ( ( lv_end_sec_aj - lv_start_sec_aj ) / 60 ).
      IF lv_duration_aj <= 0. lv_duration_aj = 1. ENDIF.
    ELSE.
      lv_start_date_aj = lv_end_date_aj.
      lv_start_time_aj = lv_end_time_aj.
      lv_duration_aj   = 1.
    ENDIF.

    DATA: lt_tt_aj   TYPE TABLE OF bapi_alm_timeconfirmation,
          ls_tt_aj   TYPE bapi_alm_timeconfirmation,
          ls_ret_aj  TYPE bapiret2,
          lt_dret_aj TYPE TABLE OF bapi_alm_return,
          ls_dret_aj TYPE bapi_alm_return.

    CLEAR ls_tt_aj.
    ls_tt_aj-orderid         = lv_aufnr_aj.
    ls_tt_aj-operation       = lv_vornr_aj.
    ls_tt_aj-act_work        = lv_duration_aj.
    ls_tt_aj-un_work         = 'MIN'.
    ls_tt_aj-act_type        = lv_acttype_aj.
    ls_tt_aj-exec_start_date = lv_start_date_aj.
    ls_tt_aj-exec_start_time = lv_start_time_aj.
    ls_tt_aj-exec_fin_date   = lv_end_date_aj.
    ls_tt_aj-exec_fin_time   = lv_end_time_aj.
    ls_tt_aj-fin_conf        = 'X'.
    ls_tt_aj-conf_text       = 'AJUKAN SELESAI'.
    ls_tt_aj-clear_res       = 'X'.
    ls_tt_aj-pers_no         = gv_pernr.
    APPEND ls_tt_aj TO lt_tt_aj.

    CALL FUNCTION 'BAPI_ALM_CONF_CREATE'
      IMPORTING return = ls_ret_aj
      TABLES timetickets   = lt_tt_aj
             detail_return = lt_dret_aj.

    LOOP AT lt_dret_aj INTO ls_dret_aj WHERE type = 'E' OR type = 'A'.
      gv_message = |GAGAL Time Confirmation: { ls_dret_aj-message }|.
      lv_error_found = 'X'.
      EXIT.
    ENDLOOP.

    IF lv_error_found IS INITIAL.
      IF ls_ret_aj-type = 'E' OR ls_ret_aj-type = 'A'.
        gv_message = |GAGAL Time Confirmation: { ls_ret_aj-message }|.
        lv_error_found = 'X'.
      ENDIF.
    ENDIF.

    IF lv_error_found IS INITIAL.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

      " STEP 2: UPDATE PLANNER GROUP DI TABEL AFIH
      TRY.
          DATA: ls_afih_read TYPE afih.

          SELECT SINGLE * FROM afih INTO ls_afih_read
            WHERE aufnr = lv_aufnr_aj.

          IF sy-subrc = 0.
            ls_afih_read-ingpr = lv_planner_input.
            MODIFY afih FROM ls_afih_read.
            IF sy-subrc = 0.
              COMMIT WORK AND WAIT.
            ENDIF.
          ENDIF.

        CATCH cx_root.
      ENDTRY.

      IF sy-subrc = 0.
        COMMIT WORK AND WAIT.
      ENDIF.

      " STEP 3: SIMPAN KE Z-TABLE UNTUK REPORTING
      DATA: ls_zmaint_aj TYPE zmaint_wo_breakd.

      CLEAR ls_zmaint_aj.
      ls_zmaint_aj-aufnr       = lv_aufnr_aj.
      ls_zmaint_aj-werks       = gv_plant.
      ls_zmaint_aj-planner_grp = lv_planner_input.
      ls_zmaint_aj-nik_teknisi = gv_pernr.
      ls_zmaint_aj-tgl_submit  = sy-datum.
      ls_zmaint_aj-jam_submit  = sy-uzeit.
      ls_zmaint_aj-created_by  = sy-uname.

      INSERT zmaint_wo_breakd FROM ls_zmaint_aj.
      IF sy-subrc <> 0.
        UPDATE zmaint_wo_breakd
          SET planner_grp = lv_planner_input
              nik_teknisi = gv_pernr
              tgl_submit  = sy-datum
              jam_submit  = sy-uzeit
              created_by  = sy-uname
          WHERE aufnr = lv_aufnr_aj.
      ENDIF.
      COMMIT WORK AND WAIT.

      " STEP 4: UPDATE USER STATUS WO -> AJUKAN SELESAI
      DATA: lt_meth_st  TYPE TABLE OF bapi_alm_order_method,
            ls_meth_st  TYPE bapi_alm_order_method,
            lt_ustat_st TYPE TABLE OF bapi_alm_order_usrstat,
            ls_ustat_st TYPE bapi_alm_order_usrstat.

      CLEAR ls_meth_st.
      ls_meth_st-refnumber  = '000001'.
      ls_meth_st-objecttype = 'USERSTATUS'.
      ls_meth_st-method     = 'CHANGE'.
      ls_meth_st-objectkey  = lv_aufnr_aj.
      APPEND ls_meth_st TO lt_meth_st.

      CLEAR ls_meth_st.
      ls_meth_st-refnumber  = '000001'.
      ls_meth_st-objecttype = ''.
      ls_meth_st-method     = 'SAVE'.
      ls_meth_st-objectkey  = lv_aufnr_aj.
      APPEND ls_meth_st TO lt_meth_st.

      CLEAR ls_ustat_st.
      ls_ustat_st-user_st_text = 'AJUKAN SELESAI'.
      ls_ustat_st-langu        = sy-langu.
      APPEND ls_ustat_st TO lt_ustat_st.

      CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
        TABLES
          it_methods    = lt_meth_st
          it_userstatus = lt_ustat_st.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

      " STEP 5: SIMPAN JAWABAN PREVENTIVE KE ZPM_PROC_ANS (KHUSUS Z002)
      DATA: lv_proc_result TYPE string,
            lv_proc_id_ans TYPE char10,
            ls_proc_ans    TYPE zpm_proc_ans.

      TYPES: BEGIN OF ty_ans_json,
               item_no     TYPE string,
               answer      TYPE string,
               note        TYPE string,
               is_followup TYPE string,
               photo_b64   TYPE string,
             END OF ty_ans_json.

      DATA: lt_ans_json TYPE TABLE OF ty_ans_json,
            ls_ans_json TYPE ty_ans_json.

      lv_proc_result = request->get_form_field( 'wo_result' ).

      IF lv_proc_result IS NOT INITIAL.
        SELECT SINGLE proc_id INTO lv_proc_id_ans FROM zpm_wo_map WHERE aufnr = lv_aufnr_aj.

        IF lv_proc_id_ans IS NOT INITIAL.
          /ui2/cl_json=>deserialize( EXPORTING json = lv_proc_result CHANGING data = lt_ans_json ).

          LOOP AT lt_ans_json INTO ls_ans_json.
            CLEAR ls_proc_ans.
            ls_proc_ans-mandt       = sy-mandt.
            ls_proc_ans-aufnr       = lv_aufnr_aj.
            ls_proc_ans-proc_id     = lv_proc_id_ans.
            ls_proc_ans-item_no     = ls_ans_json-item_no.
            ls_proc_ans-answer      = ls_ans_json-answer.
            ls_proc_ans-note        = ls_ans_json-note.
            ls_proc_ans-is_followup = ls_ans_json-is_followup.
            ls_proc_ans-photo_b64   = ls_ans_json-photo_b64.
            ls_proc_ans-uploader    = gv_pernr.
            ls_proc_ans-timestamp   = sy-datum && sy-uzeit.

            MODIFY zpm_proc_ans FROM ls_proc_ans.
          ENDLOOP.
          COMMIT WORK AND WAIT.
        ENDIF.
      ENDIF.

      gv_message = 'BERHASIL! Pekerjaan diajukan selesai ke Admin.'.

    ELSE.
      CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
    ENDIF.

  ENDIF.

ENDIF.

FREE MEMORY ID 'Z_WEB_BYPASS'.