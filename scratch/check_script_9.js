
                // =================================================================
                // MODE SWITCHER (SINGLE VS BULK)
                // =================================================================
                function switchMode(mode) {
                    var vBulk = document.getElementById('viewBulkExcel');
                    var vSingle = document.getElementById('viewSingleAsset');
                    if (mode === 'bulk') {
                        if (vBulk) { vBulk.style.display = 'block'; vBulk.classList.remove('hidden'); }
                        if (vSingle) { vSingle.style.display = 'none'; vSingle.classList.add('hidden'); }
                        $('#tabBtnBulk').removeClass('border-slate-200 hover:border-slate-300 bg-white shadow-none')
                            .addClass('border-emerald-500 shadow-sm ring-2 ring-emerald-500/20 bg-emerald-50/20');
                        $('#tabBtnSingle').removeClass('border-blue-500 shadow-sm ring-2 ring-blue-500/20 bg-blue-50/20')
                            .addClass('border-slate-200 hover:border-slate-300 bg-white shadow-none');
                    } else {
                        if (vSingle) { vSingle.style.display = 'block'; vSingle.classList.remove('hidden'); }
                        if (vBulk) { vBulk.style.display = 'none'; vBulk.classList.add('hidden'); }
                        $('#tabBtnSingle').removeClass('border-slate-200 hover:border-slate-300 bg-white shadow-none')
                            .addClass('border-blue-500 shadow-sm ring-2 ring-blue-500/20 bg-blue-50/20');
                        $('#tabBtnBulk').removeClass('border-emerald-500 shadow-sm ring-2 ring-emerald-500/20 bg-emerald-50/20')
                            .addClass('border-slate-200 hover:border-slate-300 bg-white shadow-none');
                        updateSaStickerPreview();
                    }
                }

                // =================================================================
                // SINGLE ASSET REGISTRATION & LIVE QR STICKER
                // =================================================================
                function resetSingleAssetForm() {
                    $('#saName').val('');
                    $('#saCat').val('');
                    $('#saWc').val('');
                    $('#saFloc').val('');
                    $('#saCostCenter').val('');
                    $('#saManufacture').val('');
                    $('#saModel').val('');
                    $('#saSerial').val('');
                    $('#saYear').val('');
                    $('#saBarcode').val('');
                    updateSaStickerPreview();
                }

                function updateSaStickerPreview() {
                    var name = $('#saName').val().trim() || 'NAMA ASET';
                    var barcode = $('#saBarcode').val().trim();
                    var dispCode = barcode ? barcode : '[NOMOR SAP OTOMATIS]';

                    $('#saPreviewName').text(name);
                    $('#saPreviewCode').text(dispCode);

                    var container = document.getElementById('saPreviewQr');
                    if (container) {
                        container.innerHTML = '';
                        new QRCode(container, {
                            text: barcode ? barcode : 'SAMPLE-SAP-EQUNR',
                            width: 70,
                            height: 70,
                            colorDark: '#000000',
                            colorLight: '#ffffff',
                            correctLevel: QRCode.CorrectLevel.M
                        });
                    }
                }

                function submitSingleAsset() {
                    var name = $('#saName').val().trim();
                    if (!name) {
                        Swal.fire({
                            icon: 'warning',
                            title: 'Nama Mesin Wajib Diisi!',
                            text: 'Silakan isi nama atau deskripsi peralatan terlebih dahulu.',
                            confirmButtonColor: '#2563eb'
                        });
                        return;
                    }

                    var cat = $('#saCat').val();
                    if (!cat) {
                        Swal.fire({
                            icon: 'warning',
                            title: 'Kategori Mesin Wajib Dipilih!',
                            text: 'Silakan pilih Kategori Mesin / Aset terlebih dahulu, atau gunakan AI Scanner.',
                            confirmButtonColor: '#2563eb'
                        });
                        return;
                    }

                    var btn = $('#btnSubmitSingleAsset');
                    btn.prop('disabled', true).html('<i class="fas fa-spinner fa-spin"></i> Menyimpan ke SAP...');

                    var payload = {
                        name: name,
                        plant: $('#saPlant').val(),
                        cat: $('#saCat').val(),
                        floc: $('#saFloc').val(),
                        work_center: $('#saWc').val(),
                        costcenter: $('#saCostCenter').val().trim(),
                        manufacturer: $('#saManufacture').val().trim(),
                        model: $('#saModel').val().trim(),
                        serno: $('#saSerial').val().trim(),
                        year: $('#saYear').val().trim(),
                        barcode: $('#saBarcode').val().trim()
                    };

                    var formData = new FormData();
                    for (var key in payload) {
                        formData.append(key, payload[key]);
                    }

                    fetch('test_admin_asset_create.htm?ajax=create_asset', {
                        method: 'POST',
                        body: formData
                    })
                        .then(res => res.json())
                        .then(data => {
                            btn.prop('disabled', false).html('<i class="fas fa-check"></i> Simpan Aset ke SAP');
                            if (data.success) {
                                Swal.fire({
                                    icon: 'success',
                                    title: 'Aset Berhasil Disimpan ke SAP!',
                                    html: `
                            <div class="space-y-3 text-left p-3.5 bg-slate-50 rounded-xl border border-slate-200 mt-2 text-xs">
                                <div><span class="text-slate-400 font-bold uppercase text-[10px]">Nama Peralatan:</span><br><b class="text-slate-900">${data.name}</b></div>
                                <div class="grid grid-cols-2 gap-2 pt-2 border-t border-slate-200">
                                    <div><span class="text-slate-400 font-bold uppercase text-[10px]">Nomor Resmi SAP (EQUNR):</span><br><b class="font-mono text-emerald-600 text-sm">${data.clean_equnr}</b></div>
                                    <div><span class="text-slate-400 font-bold uppercase text-[10px]">Kode Barcode:</span><br><b class="font-mono text-blue-600 text-sm">${data.disp_code}</b></div>
                                </div>
                            </div>
                        `,
                                    showCancelButton: true,
                                    confirmButtonText: '<i class="fas fa-print"></i> Cetak Stiker QR',
                                    cancelButtonText: '<i class="fas fa-list"></i> Lihat Daftar Aset',
                                    confirmButtonColor: '#059669',
                                    cancelButtonColor: '#2563eb'
                                }).then((result) => {
                                    if (result.isConfirmed) {
                                        openDirectPrintSticker(data.name, data.disp_code);
                                    } else {
                                        window.location.href = 'test_admin_asset_list.htm';
                                    }
                                });
                            } else {
                                Swal.fire({
                                    icon: 'error',
                                    title: 'Gagal Menyimpan ke SAP',
                                    text: data.message || 'Terjadi kesalahan sistem SAP.'
                                });
                            }
                        })
                        .catch(err => {
                            btn.prop('disabled', false).html('<i class="fas fa-check"></i> Simpan Aset ke SAP');
                            Swal.fire({
                                icon: 'error',
                                title: 'Kesalahan Jaringan',
                                text: err.toString()
                            });
                        });
                }

                function openDirectPrintSticker(name, code) {
                    $('#directPrintName').text(name);
                    $('#directPrintCode').text(code);

                    var container = document.getElementById('directPrintQrContainer');
                    if (container) {
                        container.innerHTML = '';
                        new QRCode(container, {
                            text: code,
                            width: 140,
                            height: 140,
                            colorDark: '#000000',
                            colorLight: '#ffffff',
                            correctLevel: QRCode.CorrectLevel.M
                        });
                    }

                    var modal = document.getElementById('directPrintModal');
                    if (modal) {
                        modal.classList.remove('hidden', 'pointer-events-none', 'modal-closed');
                        modal.classList.add('flex', 'pointer-events-auto', 'modal-open');
                        modal.style.setProperty('display', 'flex', 'important');
                        modal.style.setProperty('pointer-events', 'auto', 'important');
                        modal.style.setProperty('visibility', 'visible', 'important');
                        modal.style.setProperty('opacity', '1', 'important');
                        modal.style.setProperty('z-index', '10005', 'important');
                    }
                }

                function closeDirectPrintModal() {
                    var modal = document.getElementById('directPrintModal');
                    if (modal) {
                        modal.classList.add('hidden', 'pointer-events-none', 'modal-closed');
                        modal.classList.remove('flex', 'pointer-events-auto', 'modal-open');
                        modal.style.setProperty('display', 'none', 'important');
                        modal.style.setProperty('pointer-events', 'none', 'important');
                        modal.style.setProperty('visibility', 'hidden', 'important');
                        modal.style.setProperty('opacity', '0', 'important');
                        modal.style.setProperty('z-index', '-99999', 'important');
                    }
                    window.location.href = 'test_admin_asset_list.htm';
                }

                function executeDirectPrint() {
                    var name = $('#directPrintName').text();
                    var code = $('#directPrintCode').text();
                    bulkPrintStickers([{ name: name, code: code }]);
                }

                // =================================================================
                // AI CAMERA SCANNER (POWERED BY GEMINI AI - PERSIS MEKANIK_WO_PROCESS)
                // =================================================================
                var videoStream = null;

                function openCamera() {
                    var modal = document.getElementById('cameraModal');
                    if (modal) {
                        modal.classList.remove('hidden', 'pointer-events-none', 'modal-closed');
                        modal.classList.add('flex', 'pointer-events-auto', 'modal-open');
                        modal.style.setProperty('display', 'flex', 'important');
                        modal.style.setProperty('pointer-events', 'auto', 'important');
                        modal.style.setProperty('visibility', 'visible', 'important');
                        modal.style.setProperty('opacity', '1', 'important');
                        modal.style.setProperty('z-index', '10005', 'important');
                    }

                    var video = document.getElementById('videoElement');
                    if (navigator.mediaDevices && navigator.mediaDevices.getUserMedia) {
                        navigator.mediaDevices.getUserMedia({ video: { facingMode: "environment" } })
                            .then(function (stream) {
                                videoStream = stream;
                                if (video) video.srcObject = stream;
                            })
                            .catch(function (err) {
                                console.warn('Akses kamera tidak dapat dibuka:', err);
                            });
                    }
                }

                function closeCamera() {
                    var modal = document.getElementById('cameraModal');
                    if (modal) {
                        modal.classList.add('hidden', 'pointer-events-none', 'modal-closed');
                        modal.classList.remove('flex', 'pointer-events-auto', 'modal-open');
                        modal.style.setProperty('display', 'none', 'important');
                        modal.style.setProperty('pointer-events', 'none', 'important');
                        modal.style.setProperty('visibility', 'hidden', 'important');
                        modal.style.setProperty('opacity', '0', 'important');
                        modal.style.setProperty('z-index', '-99999', 'important');
                    }
                    if (videoStream) {
                        try { videoStream.getTracks().forEach(track => track.stop()); } catch(e){}
                        videoStream = null;
                    }
                }

                async function capturePhotoAct() {
                    var video = document.getElementById('videoElement');
                    var canvas = document.getElementById('canvasElement');
                    var context = canvas.getContext('2d');

                    var MAX_WIDTH = 800;
                    var scale = 1;
                    if (video.videoWidth > MAX_WIDTH) {
                        scale = MAX_WIDTH / video.videoWidth;
                    }

                    canvas.width = (video.videoWidth || 640) * scale;
                    canvas.height = (video.videoHeight || 480) * scale;
                    context.drawImage(video, 0, 0, canvas.width, canvas.height);

                    var imageDataUrl = canvas.toDataURL('image/jpeg', 0.6);
                    var base64Image = imageDataUrl.split(',')[1];

                    closeCamera();
                    processAiNameplate(base64Image);
                }

                function handleAiFileUpload(input) {
                    if (input.files && input.files[0]) {
                        var file = input.files[0];
                        var reader = new FileReader();
                        reader.onload = function (e) {
                            var img = new Image();
                            img.onload = function () {
                                var canvas = document.getElementById('canvasElement');
                                var context = canvas.getContext('2d');
                                var MAX_WIDTH = 800;
                                var scale = 1;
                                if (img.width > MAX_WIDTH) {
                                    scale = MAX_WIDTH / img.width;
                                }
                                canvas.width = img.width * scale;
                                canvas.height = img.height * scale;
                                context.drawImage(img, 0, 0, canvas.width, canvas.height);
                                var imageDataUrl = canvas.toDataURL('image/jpeg', 0.6);
                                var base64Image = imageDataUrl.split(',')[1];
                                closeCamera();
                                processAiNameplate(base64Image);
                            };
                            img.src = e.target.result;
                        };
                        reader.readAsDataURL(file);
                    }
                }

                async function processAiNameplate(base64Image) {
                    Swal.fire({
                        title: 'AI Scanner Sedang Menganalisis...',
                        html: `
                    <p class="text-xs text-slate-500 mb-4">Membaca pelat spesifikasi mesin dengan Gemini AI</p>
                    <div class="w-16 h-16 mx-auto rounded-2xl bg-blue-50 text-blue-600 flex items-center justify-center text-3xl shadow-inner mb-3 animate-pulse">
                        <i class="fas fa-robot"></i>
                    </div>
                    <p class="text-[11px] text-slate-400">Mengekstrak Merk, Model, Serial Number, dan Tahun...</p>
                `,
                        showConfirmButton: false,
                        allowOutsideClick: false,
                        customClass: { popup: 'rounded-2xl' }
                    });

                    var aiPrompt = "Anda adalah asisten engineering ahli industri untuk membaca pelat nama / nameplate mesin produksi, utility, dan peralatan pabrik.\n" +
                        "Tugas Anda: Ekstrak data dari foto pelat nama ini menjadi objek JSON.\n\n" +
                        "ATURAN EKSTRAKSI DATA:\n" +
                        "1. 'name': Nama/Deskripsi Mesin yang jelas dan deskriptif " +
                        "(gabungan jenis peralatan + merk + model, contoh: 'AC PANASONIC 2PK', 'CNC ROUTER HEIAN NC-431', " +
                        "'FORKLIFT TOYOTA 3T FD30', 'POMPA AIR GRUNDFOS CR-5'). Maksimal 40 karakter standar SAP.\n" +
                        "2. 'category': Kode 1 huruf Kategori Aset Standar SAP (PILIH SALAH SATU YANG PALING SESUAI):\n" +
                        "   - 'C' : General Service Equipment / Utility / Fasilitas (AC/Pendingin udara, Chiller, " +
                        "Kipas angin/Exhaust, Kompresor, Genset/Generator, Lampu, Pompa Air, Komputer, Furniture kantor, Trafo listrik)\n" +
                        "   - 'M' : Machines Production (Mesin Produksi kayu/logam: CNC, Router, Saw/Gergaji, Mesin Potong, Bubut, Planer, Moulder, Sanding, Mesin Bor, Mesin Las pabrik)\n" +
                        "   - 'B' : Construction machinery / Alat Angkut (Forklift, Hand Pallet, Crane, Wheel Loader, Truk, Conveyor angkut)\n" +
                        "   - 'Q' : Test/measurement equipment (Alat Ukur, Kalibrasi, Sensor, Timbangan digital)\n" +
                        "   - 'T' : Tool Equipment (Perkakas tangan mekanik, Tooling khusus, Jig)\n" +
                        "   - 'P' : Production resources/tools\n" +
                        "3. 'manufacturer': Merk/Pabrikan (contoh: 'Panasonic', 'Daikin', 'Heian', 'Toyota', 'Bosch', 'Grundfos', 'Siemens').\n" +
                        "4. 'model': Tipe atau Model lengkap dari pelat (contoh: 'CS-YN18WKJ', 'NC-431P', 'FD30', 'GWS 060').\n" +
                        "5. 'serno': Nomor Seri Pabrik (Serial Number / S/N / No. Seri).\n" +
                        "6. 'year': Tahun Pembuatan mesin (4 digit angka tahun, contoh: '2023', jika tidak tertera di pelat kosongkan).\n\n" +
                        "OUTPUT WAJIB HANYA FORMAT JSON MURNI TANPA MARKDOWN / PENJELASAN:\n" +
                        "{\"name\":\"...\",\"category\":\"...\",\"manufacturer\":\"...\",\"model\":\"...\",\"serno\":\"...\",\"year\":\"...\"}";

                    var payload = {
                        "contents": [{
                            "parts": [
                                { "text": aiPrompt },
                                { "inlineData": { "mimeType": "image/jpeg", "data": base64Image } }
                            ]
                        }]
                    };

                    let maxRetries = 3;
                    let success = false;
                    let data = null;

                    while (maxRetries > 0 && !success) {
                        try {
                            const response = await fetch("/api/gemini/generate", {
                                method: "POST",
                                headers: { "Content-Type": "application/json" },
                                body: JSON.stringify(payload)
                            });
                            data = await response.json();

                            if (!response.ok) {
                                if (data.error && data.error.message && data.error.message.includes("high demand")) {
                                    maxRetries--;
                                    await new Promise(r => setTimeout(r, 2000));
                                    continue;
                                } else {
                                    throw new Error(data.error ? data.error.message : "API Error");
                                }
                            }
                            success = true;
                        } catch (error) {
                            if (maxRetries <= 1) {
                                Swal.fire({
                                    icon: 'error',
                                    title: 'Gagal Menghubungi AI Scanner',
                                    text: 'Tidak dapat menghubungi layanan Gemini AI: ' + error.message,
                                    confirmButtonColor: '#2563eb'
                                });
                                return;
                            }
                            maxRetries--;
                            await new Promise(r => setTimeout(r, 2000));
                        }
                    }

                    if (success && data && data.candidates && data.candidates.length > 0) {
                        try {
                            var rawText = data.candidates[0].content.parts[0].text;
                            rawText = rawText.replace(/```json/gi, '').replace(/```/g, '').trim();
                            var jsonStart = rawText.indexOf('{');
                            var jsonEnd = rawText.lastIndexOf('}');
                            if (jsonStart !== -1 && jsonEnd !== -1) {
                                rawText = rawText.substring(jsonStart, jsonEnd + 1);
                            }
                            var res = JSON.parse(rawText);

                            // Populate form fields
                            if (res.name) {
                                $('#saName').val(res.name.substring(0, 40));
                            }

                            // Otomatis tentukan & pilih Kategori Mesin / Aset
                            if (res.category) {
                                var catCode = res.category.toUpperCase().trim();
                                $('#saCat').val(catCode);
                            }

                            if (res.manufacturer) $('#saManufacture').val(res.manufacturer);
                            if (res.model) $('#saModel').val(res.model);
                            if (res.serno) $('#saSerial').val(res.serno);
                            if (res.year) $('#saYear').val(res.year);

                            updateSaStickerPreview();

                            var catLabel = $('#saCat option:selected').text();
                            if (!catLabel || catLabel.includes('-- Pilih')) {
                                catLabel = res.category ? 'Kategori ' + res.category : '-';
                            }

                            Swal.fire({
                                icon: 'success',
                                title: 'AI Berhasil Membaca Pelat Nama!',
                                html: `
                            <div class="text-left text-xs p-3.5 bg-slate-50 rounded-xl space-y-2 border border-slate-200 mt-2">
                                <div><span class="text-slate-400 font-bold uppercase text-[10px]">Nama Mesin Terdeteksi:</span><br><b class="text-slate-900">${res.name || '-'}</b></div>
                                <div class="p-2 bg-emerald-50 rounded-lg border border-emerald-200">
                                    <span class="text-slate-400 font-bold uppercase text-[10px]">Kategori Aset (Ditentukan AI):</span><br>
                                    <b class="text-emerald-700 font-bold">${catLabel}</b>
                                </div>
                                <div class="grid grid-cols-2 gap-2 pt-1 border-t border-slate-200">
                                    <div><span class="text-slate-400 font-bold uppercase text-[10px]">Merk:</span><br><b class="text-blue-600">${res.manufacturer || '-'}</b></div>
                                    <div><span class="text-slate-400 font-bold uppercase text-[10px]">Model:</span><br><b class="text-blue-600">${res.model || '-'}</b></div>
                                </div>
                                <div class="grid grid-cols-2 gap-2 pt-1 border-t border-slate-200">
                                    <div><span class="text-slate-400 font-bold uppercase text-[10px]">Serial Number:</span><br><b class="font-mono text-slate-800">${res.serno || '-'}</b></div>
                                    <div><span class="text-slate-400 font-bold uppercase text-[10px]">Tahun:</span><br><b class="text-slate-800">${res.year || '-'}</b></div>
                                </div>
                            </div>
                            <p class="text-[11px] text-slate-500 mt-3">Kolom formulir dan kategori telah otomatis diisi oleh AI. Silakan periksa kembali sebelum menyimpan.</p>
                        `,
                                confirmButtonColor: '#059669',
                                confirmButtonText: 'Sip, Lanjutkan',
                                didClose: function() {
                                    cleanupSweetAlert();
                                }
                            }).then(() => {
                                cleanupSweetAlert();
                            });
                        } catch (e) {
                            Swal.fire({
                                icon: 'info',
                                title: 'Hasil AI Diterima',
                                text: data.candidates[0].content.parts[0].text,
                                confirmButtonColor: '#2563eb',
                                didClose: function() { cleanupSweetAlert(); }
                            }).then(() => { cleanupSweetAlert(); });
                        }
                    } else {
                        Swal.fire({
                            icon: 'warning',
                            title: 'AI Tidak Mendeteksi Teks',
                            text: 'AI tidak dapat mendeteksi informasi pada pelat nama dengan jelas. Silakan ambil foto lebih dekat dan terang, atau ketik secara manual.',
                            confirmButtonColor: '#2563eb',
                            didClose: function() { cleanupSweetAlert(); }
                        }).then(() => { cleanupSweetAlert(); });
                    }
                }

                // =================================================================
                // BULK EXCEL TEMPLATE DOWNLOAD (11 KOLOM STANDAR IE01)
                // =================================================================
                function downloadExcelTemplate() {
                    const ws_data = [
                        [
                            "Description / Nama Peralatan *",
                            "Equipment Category *",
                            "Maintenance Plant *",
                            "Functional Location",
                            "Main Work Center",
                            "Cost Center",
                            "Manufacturer",
                            "Model Number",
                            "Manufacturer Serial No",
                            "Tahun Pembuatan (BAUJJ)",
                            "Inventory No / Barcode"
                        ],
                        ["Kereta Dorong Material A1", "C", ""ABAP_MOCK"", "", "PMKM002", "210100", "Lokal", "KD-300", "", "2023", ""],
                        ["Laptop MSI Modern 14 B11M", "C", ""ABAP_MOCK"", "", "PMKM002", "210200", "MSI", "Modern 14", "MSI-SN992831", "2024", ""],
                        ["Mesin Gerinda Tangan Bosch", "M", ""ABAP_MOCK"", "", "PMKM002", "", "Bosch", "GWS 060", "BSH-8821", "2022", "GRD-001"],
                        ["Forklift Toyota 3 Ton FD30", "B", ""ABAP_MOCK"", "", "PMKM002", "", "Toyota", "FD30", "TY-991200", "2021", "FL-014"],
                        ["Mesin Trafo Las Miller 400A", "M", ""ABAP_MOCK"", "", "PMKM002", "", "Miller", "Syncrowave", "MLR-5541", "2020", "WLD-002"],
                        ["Kereta Dorong Material A2", "C", ""ABAP_MOCK"", "", "PMKM002", "210100", "Lokal", "KD-300", "", "2023", ""]
                    ];
                    const wb = XLSX.utils.book_new();
                    const ws = XLSX.utils.aoa_to_sheet(ws_data);
                    ws['!cols'] = [
                        { wch: 32 }, { wch: 22 }, { wch: 18 }, { wch: 24 }, { wch: 18 }, { wch: 16 }, { wch: 18 }, { wch: 18 }, { wch: 24 }, { wch: 24 }, { wch: 25 }
                    ];
                    XLSX.utils.book_append_sheet(wb, ws, "Master_Aset_IE01");
                    XLSX.writeFile(wb, "Template_Upload_Aset_SAP_IE01.xlsx");
                }

                // =================================================================
                // BULK EXCEL PARSING & EXECUTION (500+ ASSETS)
                // =================================================================
                let bulkParsedRows = [];
                let bulkCreatedResults = [];

                const dropZone = document.getElementById('dropZone');
                if (dropZone) {
                    dropZone.addEventListener('click', () => document.getElementById('excelFileInput').click());
                    dropZone.addEventListener('dragover', (e) => {
                        e.preventDefault();
                        dropZone.classList.add('border-blue-500', 'bg-blue-50/50');
                    });
                    dropZone.addEventListener('dragleave', () => {
                        dropZone.classList.remove('border-blue-500', 'bg-blue-50/50');
                    });
                    dropZone.addEventListener('drop', (e) => {
                        e.preventDefault();
                        dropZone.classList.remove('border-blue-500', 'bg-blue-50/50');
                        if (e.dataTransfer.files.length) {
                            handleExcelFile(e.dataTransfer.files[0]);
                        }
                    });
                }

                function handleExcelFileSelect(input) {
                    if (input.files && input.files[0]) {
                        handleExcelFile(input.files[0]);
                    }
                }

                function handleExcelFile(file) {
                    $('#excelFileNameBadge').text(file.name);
                    const reader = new FileReader();

                    reader.onload = function (e) {
                        try {
                            const data = new Uint8Array(e.target.result);
                            const workbook = XLSX.read(data, { type: 'array' });
                            const firstSheetName = workbook.SheetNames[0];
                            const worksheet = workbook.Sheets[firstSheetName];
                            const rows = XLSX.utils.sheet_to_json(worksheet, { header: 1 });

                            if (rows.length < 2) {
                                Swal.fire({
                                    icon: 'warning',
                                    title: 'File Excel Kosong',
                                    text: 'File tidak memuat baris data aset. Pastikan baris 1 adalah header kolom dan baris 2 dst adalah data.'
                                });
                                return;
                            }

                            parseAndPreviewExcelRows(rows);
                        } catch (err) {
                            Swal.fire({
                                icon: 'error',
                                title: 'Gagal Membaca File Excel',
                                text: err.toString()
                            });
                        }
                    };

                    reader.readAsArrayBuffer(file);
                }

                function parseAndPreviewExcelRows(rows) {
                    bulkParsedRows = [];
                    const header = rows[0];
                    let autoBarcodeCount = 0;
                    let validCount = 0;

                    const tbody = document.getElementById('excelPreviewTbody');
                    tbody.innerHTML = '';

                    for (let i = 1; i < rows.length; i++) {
                        const r = rows[i];
                        if (!r || r.length === 0 || !r[0]) continue; // Skip empty rows

                        const name = (r[0] || '').toString().trim();
                        const cat = (r[1] || 'M').toString().trim().toUpperCase();
                        const plant = (r[2] || '"ABAP_MOCK"').toString().trim();
                        const floc = (r[3] || '').toString().trim();
                        const work_center = (r[4] || 'PMKM002').toString().trim().toUpperCase();
                        const costcenter = (r[5] || '').toString().trim();
                        const manufacturer = (r[6] || '').toString().trim();
                        const model = (r[7] || '').toString().trim();
                        const serno = (r[8] || '').toString().trim();
                        const year = (r[9] || '').toString().trim();
                        const barcode = (r[10] || '').toString().trim();

                        if (!name) continue;

                        validCount++;
                        if (!barcode) autoBarcodeCount++;

                        const rowObj = {
                            rowNum: validCount,
                            name: name,
                            cat: cat,
                            plant: plant,
                            floc: floc,
                            work_center: work_center,
                            costcenter: costcenter,
                            manufacturer: manufacturer,
                            model: model,
                            serno: serno,
                            year: year,
                            barcode: barcode
                        };
                        bulkParsedRows.push(rowObj);

                        // Render first 10 rows in preview table
                        if (validCount <= 10) {
                            const tr = document.createElement('tr');
                            tr.className = 'hover:bg-slate-50 transition-colors';
                            tr.innerHTML = `
                        <td class="p-2.5 text-center font-bold text-slate-400">${validCount}</td>
                        <td class="p-2.5 font-bold text-slate-900">${name}</td>
                        <td class="p-2.5 text-center"><span class="px-2 py-0.5 rounded text-[10px] font-bold bg-slate-100 text-slate-700">${cat}</span></td>
                        <td class="p-2.5 font-mono">${plant}</td>
                        <td class="p-2.5 text-slate-500">${floc || '<span class="text-slate-300">-</span>'}</td>
                        <td class="p-2.5 font-mono font-bold text-blue-600">${work_center}</td>
                        <td class="p-2.5 font-mono">${costcenter || '<span class="text-slate-300">-</span>'}</td>
                        <td class="p-2.5">${manufacturer || '<span class="text-slate-300">-</span>'}</td>
                        <td class="p-2.5">${model || '<span class="text-slate-300">-</span>'}</td>
                        <td class="p-2.5 font-mono text-[11px]">${serno || '<span class="text-slate-300">-</span>'}</td>
                        <td class="p-2.5">${year || '<span class="text-slate-300">-</span>'}</td>
                        <td class="p-2.5 font-mono text-[11px]">${barcode ? `<span class="text-blue-600 font-bold">${barcode}</span>` : '<span class="text-indigo-600 font-bold text-[10px] bg-indigo-50 px-2 py-0.5 rounded-full">Auto-SAP</span>'}</td>
                        <td class="p-2.5 text-center"><span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-emerald-50 text-emerald-700 border border-emerald-100"><i class="fas fa-check"></i> Siap</span></td>
                    `;
                            tbody.appendChild(tr);
                        }
                    }

                    if (validCount === 0) {
                        Swal.fire({
                            icon: 'warning',
                            title: 'Tidak Ada Data Valid',
                            text: 'Tidak ada baris data dengan "Description / Nama Peralatan" yang terisi.'
                        });
                        return;
                    }

                    $('#excelTotalRows').text(validCount + ' Aset');
                    $('#excelValidRows').text(validCount + ' Baris');
                    $('#excelAutoBarcodeRows').text(autoBarcodeCount + ' Baris');
                    $('#excelPreviewSection').removeClass('hidden');
                    $('#bulkResultSection').addClass('hidden');

                    // Scroll to preview smoothly
                    $('html, body').animate({
                        scrollTop: $("#excelPreviewSection").offset().top - 80
                    }, 400);
                }

                function resetBulkExcelForm() {
                    $('#excelFileInput').val('');
                    $('#excelPreviewSection').addClass('hidden');
                    $('#bulkUploadProgressContainer').addClass('hidden');
                    $('#bulkResultSection').addClass('hidden');
                    bulkParsedRows = [];
                    bulkCreatedResults = [];
                }

                // =================================================================
                // EXECUTE BATCH BULK UPLOAD TO SAP
                // =================================================================
                async function executeBulkUpload() {
                    if (!bulkParsedRows || bulkParsedRows.length === 0) return;

                    const total = bulkParsedRows.length;
                    const chunkSize = 20; // 20 items per HTTP chunk for optimal SAP timeout safety
                    const chunks = [];
                    for (let i = 0; i < total; i += chunkSize) {
                        chunks.push(bulkParsedRows.slice(i, i + chunkSize));
                    }

                    const btn = $('#btnExecuteBulkUpload');
                    btn.prop('disabled', true).html('<i class="fas fa-spinner fa-spin"></i> Memproses...');
                    $('#bulkUploadProgressContainer').removeClass('hidden');

                    bulkCreatedResults = [];
                    let processedCount = 0;
                    let successTotal = 0;
                    let failedTotal = 0;

                    for (let c = 0; c < chunks.length; c++) {
                        const chunk = chunks[c];
                        const pct = Math.round((processedCount / total) * 100);

                        $('#bulkProgressPercent').text(pct + '%');
                        $('#bulkProgressBar').css('width', pct + '%');
                        $('#bulkProgressDetail').text(`Memproses baris ${processedCount + 1} - ${Math.min(processedCount + chunk.length, total)} dari ${total}...`);

                        try {
                            const formData = new FormData();
                            formData.append('items_json', JSON.stringify(chunk));

                            const res = await fetch('test_admin_asset_create.htm?ajax=bulk_create_assets', {
                                method: 'POST',
                                body: formData
                            });
                            const resData = await res.json();

                            if (resData.success) {
                                // Backend mengembalikan key 'created' & 'failed'
                                successTotal += (resData.created || 0);
                                failedTotal += (resData.failed || 0);
                                if (resData.results && resData.results.length) {
                                    bulkCreatedResults = bulkCreatedResults.concat(resData.results);
                                }
                            } else {
                                failedTotal += chunk.length;
                            }
                        } catch (err) {
                            failedTotal += chunk.length;
                        }

                        processedCount += chunk.length;
                    }

                    // Finish
                    $('#bulkProgressPercent').text('100%');
                    $('#bulkProgressBar').css('width', '100%');
                    $('#bulkProgressDetail').text(`Selesai! Berhasil: ${successTotal}, Gagal: ${failedTotal}`);
                    btn.prop('disabled', false).html('<i class="fas fa-cloud-arrow-up"></i> Simpan Seluruh Aset ke SAP');

                    $('#bulkResultSummary').text(`Berhasil mendaftarkan ${successTotal} dari ${total} aset ke sistem SAP.`);
                    $('#bulkResultSection').removeClass('hidden');

                    Swal.fire({
                        icon: successTotal > 0 ? 'success' : 'error',
                        title: 'Upload Massal Selesai!',
                        html: `
                    <p class="text-xs text-slate-600 mb-2">Proses integrasi BAPI SAP telah selesai.</p>
                    <div class="grid grid-cols-2 gap-2 text-center text-xs p-3 bg-slate-50 rounded-xl border border-slate-200">
                        <div class="p-2 bg-emerald-50 rounded-lg border border-emerald-200">
                            <span class="text-[10px] uppercase font-bold text-emerald-600">Berhasil Disimpan</span>
                            <h4 class="text-lg font-black text-emerald-700">${successTotal}</h4>
                        </div>
                        <div class="p-2 bg-rose-50 rounded-lg border border-rose-200">
                            <span class="text-[10px] uppercase font-bold text-rose-600">Gagal / Error</span>
                            <h4 class="text-lg font-black text-rose-700">${failedTotal}</h4>
                        </div>
                    </div>
                `,
                        confirmButtonColor: '#059669',
                        confirmButtonText: 'OK, Lihat Opsi Cetak Stiker'
                    });

                    // Scroll to results
                    $('html, body').animate({
                        scrollTop: $("#bulkResultSection").offset().top - 80
                    }, 400);
                }

                // =================================================================
                // PRINT & ZIP GENERATION FOR BULK IMPORT RESULTS
                // =================================================================
                function printBulkImportResults() {
                    if (!bulkCreatedResults || bulkCreatedResults.length === 0) {
                        Swal.fire({ icon: 'info', title: 'Belum Ada Hasil', text: 'Silakan jalankan proses upload terlebih dahulu.' });
                        return;
                    }
                    const printList = bulkCreatedResults.filter(r => r.success).map(r => ({
                        name: r.name,
                        code: r.disp_code || r.clean_equnr
                    }));
                    bulkPrintStickers(printList);
                }

                function exportZipBulkImportResults() {
                    if (!bulkCreatedResults || bulkCreatedResults.length === 0) {
                        Swal.fire({ icon: 'info', title: 'Belum Ada Hasil', text: 'Silakan jalankan proses upload terlebih dahulu.' });
                        return;
                    }
                    const zipList = bulkCreatedResults.filter(r => r.success).map(r => ({
                        name: r.name,
                        code: r.disp_code || r.clean_equnr
                    }));
                    bulkExportZip(zipList);
                }

                function downloadResultExcel() {
                    if (!bulkCreatedResults || bulkCreatedResults.length === 0) return;

                    const ws_data = [
                        ["Status", "Nomor SAP (EQUNR)", "Kode Barcode", "Nama Peralatan", "Plant", "Work Center", "Pesan Sistem"]
                    ];
                    bulkCreatedResults.forEach(r => {
                        ws_data.push([
                            r.success ? "BERHASIL" : "GAGAL",
                            r.clean_equnr || "",
                            r.disp_code || "",
                            r.name || "",
                            r.plant || "",
                            r.work_center || "",
                            r.message || ""
                        ]);
                    });

                    const wb = XLSX.utils.book_new();
                    const ws = XLSX.utils.aoa_to_sheet(ws_data);
                    XLSX.utils.book_append_sheet(wb, ws, "Hasil_Upload_SAP");
                    XLSX.writeFile(wb, "Hasil_Upload_Aset_SAP_" + new Date().toISOString().slice(0, 10) + ".xlsx");
                }

                function bulkPrintStickers(items) {
                    if (!items || items.length === 0) return;

                    const printContainer = document.getElementById('printContainer');
                    printContainer.innerHTML = '';

                    items.forEach((item, idx) => {
                        const qrId = 'printQr_' + idx;
                        const card = document.createElement('div');
                        card.className = 'avoid-break';
                        card.style.cssText = 'border: 2px solid #000; border-radius: 8px; padding: 10px; text-align: center; background: white; margin-bottom: 10px;';
                        card.innerHTML = `
                    <div style="font-size: 8px; font-weight: 800; color: #555; border-bottom: 1px solid #ccc; padding-bottom: 2px; margin-bottom: 4px; display: flex; justify-content: space-between;">
                        <span>ASSET MANAGEMENT</span>
                        <span>"ABAP_MOCK"</span>
                    </div>
                    <div style="font-size: 11px; font-weight: 800; color: #000; margin-bottom: 4px; line-height: 1.2; height: 26px; overflow: hidden;">
                        ${item.name}
                    </div>
                    <div id="${qrId}" style="display: inline-block; padding: 2px;"></div>
                    <div style="font-size: 12px; font-family: monospace; font-weight: 900; color: #000; margin-top: 4px; letter-spacing: 0.05em;">
                        ${item.code}
                    </div>
                    <div style="font-size: 7px; color: #666; margin-top: 2px;">Scan via Mobile Maintenance</div>
                `;
                        printContainer.appendChild(card);

                        new QRCode(document.getElementById(qrId), {
                            text: item.code,
                            width: 100,
                            height: 100,
                            colorDark: '#000000',
                            colorLight: '#ffffff',
                            correctLevel: QRCode.CorrectLevel.M
                        });
                    });

                    $('#printSection').show();
                    setTimeout(function () {
                        window.print();
                        $('#printSection').hide();
                    }, 600);
                }

                function bulkExportZip(items) {
                    if (!items || items.length === 0) return;

                    var zip = new JSZip();
                    var total = items.length;
                    var processed = 0;
                    var tempDiv = document.getElementById('zipRenderContainer');

                    Swal.fire({
                        title: 'Menyiapkan File ZIP...',
                        html: '<b id="zipProgressText">Memproses 0 dari ' + total + ' gambar QR</b>',
                        allowOutsideClick: false,
                        didOpen: () => { Swal.showLoading(); }
                    });

                    function processItem(idx) {
                        if (idx >= total) {
                            Swal.update({ title: 'Mengompresi ke ZIP...', html: 'Hampir selesai...' });
                            zip.generateAsync({ type: "blob" }).then(function (content) {
                                saveAs(content, "QR_Codes_Aset_SAP_" + new Date().toISOString().slice(0, 10) + ".zip");
                                Swal.fire({
                                    icon: 'success',
                                    title: 'Ekspor ZIP Berhasil!',
                                    text: total + ' file gambar QR Code berhasil diunduh.',
                                    confirmButtonColor: '#2563eb'
                                });
                            });
                            return;
                        }

                        var item = items[idx];
                        $('#zipProgressText').text('Memproses ' + (idx + 1) + ' dari ' + total + ' (' + item.name + ')');

                        setTimeout(function () {
                            renderStickerToCanvas(item.name, item.code, tempDiv, function (canvas) {
                                var dataUrl = canvas.toDataURL('image/png');
                                var base64Data = dataUrl.replace(/^data:image\/png;base64,/, '');
                                var fileName = 'QR_' + item.code.replace(/[^a-zA-Z0-9_\-]/g, '_') + '.png';
                                zip.file(fileName, base64Data, { base64: true });

                                processItem(idx + 1);
                            });
                        }, 60);
                    }

                    processItem(0);
                }

                function renderStickerToCanvas(name, code, container, callback) {
                    container.innerHTML = `
                <div id="renderCard" style="width: 260px; background: white; padding: 14px; border: 3px solid #0f172a; border-radius: 12px; text-align: center; font-family: 'Plus Jakarta Sans', sans-serif;">
                    <div style="display: flex; justify-content: space-between; font-size: 8px; font-weight: 800; color: #475569; border-bottom: 1px solid #cbd5e1; padding-bottom: 4px; margin-bottom: 6px;">
                        <span>ASSET MANAGEMENT</span>
                        <span>"ABAP_MOCK"</span>
                    </div>
                    <div style="font-size: 11px; font-weight: 800; color: #0f172a; margin-bottom: 6px; line-height: 1.2; height: 26px; overflow: hidden; display: flex; align-items: center; justify-content: center;">
                        ${name}
                    </div>
                    <div id="canvasQrHolder" style="display: inline-block; padding: 4px; background: white; border: 1px solid #e2e8f0; border-radius: 8px;"></div>
                    <div style="font-size: 12px; font-family: monospace; font-weight: 900; color: #0f172a; margin-top: 6px; letter-spacing: 0.05em;">
                        ${code}
                    </div>
                    <div style="font-size: 8px; color: #94a3b8; font-weight: 600; margin-top: 2px;">Scan via Mobile Maintenance</div>
                </div>
            `;

                    new QRCode(document.getElementById('canvasQrHolder'), {
                        text: code,
                        width: 140,
                        height: 140,
                        colorDark: '#000000',
                        colorLight: '#ffffff',
                        correctLevel: QRCode.CorrectLevel.M
                    });

                    setTimeout(function () {
                        var qrImg = container.querySelector('#canvasQrHolder img');
                        var qrCanvasElem = container.querySelector('#canvasQrHolder canvas');

                        var canvas = document.createElement('canvas');
                        canvas.width = 280;
                        canvas.height = 310;
                        var ctx = canvas.getContext('2d');

                        ctx.fillStyle = '#ffffff';
                        ctx.fillRect(0, 0, canvas.width, canvas.height);

                        ctx.strokeStyle = '#0f172a';
                        ctx.lineWidth = 4;
                        ctx.strokeRect(10, 10, 260, 290);

                        ctx.fillStyle = '#64748b';
                        ctx.font = 'bold 9px sans-serif';
                        ctx.textAlign = 'left';
                        ctx.fillText('ASSET MANAGEMENT', 22, 30);
                        ctx.textAlign = 'right';
                        ctx.fillText('"ABAP_MOCK"', 258, 30);

                        ctx.strokeStyle = '#cbd5e1';
                        ctx.lineWidth = 1;
                        ctx.beginPath();
                        ctx.moveTo(22, 36);
                        ctx.lineTo(258, 36);
                        ctx.stroke();

                        ctx.fillStyle = '#0f172a';
                        ctx.font = 'bold 12px sans-serif';
                        ctx.textAlign = 'center';
                        var cleanName = name.length > 32 ? name.substring(0, 30) + '...' : name;
                        ctx.fillText(cleanName, 140, 56);

                        if (qrImg && qrImg.complete && qrImg.naturalWidth > 0) {
                            ctx.drawImage(qrImg, 70, 72, 140, 140);
                        } else if (qrCanvasElem) {
                            ctx.drawImage(qrCanvasElem, 70, 72, 140, 140);
                        }

                        ctx.font = '900 14px monospace';
                        ctx.fillStyle = '#0f172a';
                        ctx.fillText(code, 140, 240);

                        ctx.font = '600 9px sans-serif';
                        ctx.fillStyle = '#94a3b8';
                        ctx.fillText('Scan via Mobile Maintenance', 140, 260);

                        callback(canvas);
                    }, 60);
                }

                function cleanupSweetAlert() {
                    try {
                        $('.swal2-container').remove();
                        $('body').removeClass('swal2-shown swal2-height-auto');
                        document.body.style.overflow = '';
                    } catch(e) {}
                }

                // Initialize on load
                $(document).ready(function () {
                    // Pastikan semua modal tertutup rapat & tidak pernah menghalangi klik halaman
                    closeCamera();
                    var prnModal = document.getElementById('directPrintModal');
                    if (prnModal) {
                        prnModal.classList.add('hidden', 'pointer-events-none', 'modal-closed');
                        prnModal.classList.remove('flex', 'pointer-events-auto', 'modal-open');
                        prnModal.style.setProperty('display', 'none', 'important');
                        prnModal.style.setProperty('pointer-events', 'none', 'important');
                        prnModal.style.setProperty('visibility', 'hidden', 'important');
                        prnModal.style.setProperty('opacity', '0', 'important');
                        prnModal.style.setProperty('z-index', '-99999', 'important');
                    }
                    cleanupSweetAlert();

                    // Attach direct DOM event listeners to guarantee clicks fire
                    var tBulk = document.getElementById('tabBtnBulk');
                    if (tBulk) {
                        tBulk.addEventListener('click', function(e) {
                            e.preventDefault();
                            switchMode('bulk');
                        });
                    }
                    var tSingle = document.getElementById('tabBtnSingle');
                    if (tSingle) {
                        tSingle.addEventListener('click', function(e) {
                            e.preventDefault();
                            switchMode('single');
                        });
                    }
                    var aiBtn = document.getElementById('btnOpenAiScanner');
                    if (aiBtn) {
                        aiBtn.addEventListener('click', function(e) {
                            e.preventDefault();
                            openCamera();
                        });
                    }
                    var saSubBtn = document.getElementById('btnSubmitSingleAsset');
                    if (saSubBtn) {
                        saSubBtn.addEventListener('click', function(e) {
                            e.preventDefault();
                            submitSingleAsset();
                        });
                    }

                    var urlParams = new URLSearchParams(window.location.search);
                    var modeParam = urlParams.get('mode');
                    if (modeParam === 'bulk') {
                        switchMode('bulk');
                    } else {
                        switchMode('single');
                    }
                });
            
