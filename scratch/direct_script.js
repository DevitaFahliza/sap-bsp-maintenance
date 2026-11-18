        window.eqWoDataMap = {};
        try {
            var rawEqElem = document.getElementById('raw_eq_wo_json');
            if (rawEqElem && rawEqElem.textContent && rawEqElem.textContent.trim()) {
                window.eqWoDataMap = JSON.parse(rawEqElem.textContent.trim());
            }
        } catch (err) {
            console.error("Failed to parse eqWoDataMap JSON:", err);
            window.eqWoDataMap = {};
        }

        function openEquipmentWoModal(cleanEq, eqName, invnr, totalCount, filterType) {
            const modal = document.getElementById('eqWoModal');
            const modalCard = document.getElementById('eqWoModalCard');
            const title = document.getElementById('eqWoModalTitle');
            const subtitle = document.getElementById('eqWoModalSubtitle');
            const container = document.getElementById('eqWoModalContent');
            const searchInput = document.getElementById('eqWoSearchInput');
            const badgeCount = document.getElementById('eqWoBadgeCount');
            const footerCount = document.getElementById('eqWoFooterCount');

            if (searchInput) searchInput.value = '';

            title.innerText = eqName || 'Machine Breakdown';
            const invTxt = invnr ? `Aset: ${invnr} &bull; ` : '';

            const cleanKey = (cleanEq || '').replace(/^0+/, '');
            const rawItems = (window.eqWoDataMap && (window.eqWoDataMap[cleanKey] || window.eqWoDataMap[cleanEq])) || [];

            let filteredItems = rawItems.slice();
            let filterLabel = 'Insiden Breakdown';
            let badgeLabel = 'Breakdown';
            let badgeClass = 'text-rose-700 bg-rose-50 border-rose-200';

            if (filterType === 'ACTIVE') {
                filteredItems = rawItems.filter(wo => wo.is_act == 1 || wo.is_act === true || wo.is_act === '1');
                filterLabel = 'Insiden Breakdown Aktif';
                badgeLabel = 'Breakdown Aktif';
                badgeClass = 'text-rose-800 bg-rose-100 border-rose-300 font-black';
            } else if (filterType === 'COMPLETED') {
                filteredItems = rawItems.filter(wo => !wo.is_act || wo.is_act == 0 || wo.is_act === false || wo.is_act === '0');
                filterLabel = 'Insiden Breakdown Selesai';
                badgeLabel = 'Breakdown Selesai';
                badgeClass = 'text-emerald-800 bg-emerald-100 border-emerald-300 font-bold';
            }

            const dispCount = filteredItems.length;
            subtitle.innerHTML = `${invTxt}Rincian ${dispCount} ${filterLabel}`;
            badgeCount.innerText = `${dispCount} ${badgeLabel}`;
            badgeCount.className = `px-2.5 py-1 rounded-lg border text-xs ${badgeClass}`;

            const items = filteredItems.sort((a, b) => {
                const durA = parseFloat(a.dur) || 0;
                const durB = parseFloat(b.dur) || 0;
                if (durB !== durA) return durB - durA;
                return (b.aufnr || b.qmnum || '').localeCompare(a.aufnr || a.qmnum || '');
            });

            const suffix = filterType === 'ACTIVE' ? 'active breakdown incidents' : (filterType === 'COMPLETED' ? 'completed breakdown incidents' : 'breakdown incidents');

            if (items.length === 0) {
                const emptyMsg = filterType === 'ACTIVE'
                    ? 'Tidak ada rincian insiden breakdown aktif untuk mesin ini.'
                    : (filterType === 'COMPLETED'
                        ? 'Tidak ada rincian insiden breakdown yang sudah selesai untuk mesin ini.'
                        : 'Tidak ada rincian data breakdown untuk mesin ini pada rentang tanggal terpilih.');
                container.innerHTML = `
                    <div class="p-8 text-center text-slate-400 flex flex-col items-center justify-center gap-2">
                        <i class="fas fa-inbox text-3xl opacity-40"></i>
                        <p class="text-xs font-bold">${emptyMsg}</p>
                    </div>
                `;
                footerCount.innerText = 'Showing 0 ' + suffix;
            } else {
                let html = '';
                items.forEach((wo) => {
                    const targetPlant = wo.plant || '<%= lv_disp_plant %>';
                    const plantLabel = targetPlant === '1000' ? 'KMI 1' : (targetPlant === '2000' ? 'KMI 2' : (targetPlant === '3000' ? 'KMI 3' : ''));
                    const plantBadge = plantLabel ? `<span class="px-1.5 py-0.5 rounded text-[9px] font-black uppercase tracking-wider bg-slate-100 text-slate-600 border border-slate-300 flex items-center gap-1"><i class="fas fa-industry text-[8px] text-slate-400"></i>${plantLabel}</span>` : '';

                    const startDate = document.querySelector('input[name="filter_start"]')?.value || '';
                    const endDate = document.querySelector('input[name="filter_end"]')?.value || '';

                    let woNoHtml = '';
                    let detailBtnHtml = '';
                    if (wo.aufnr) {
                        woNoHtml = `<span class="font-mono font-black text-xs text-slate-800">#${wo.aufnr}</span>`;
                        if (wo.qmnum) {
                            woNoHtml += `<span class="text-[10px] font-mono text-slate-400 font-medium">(Notif #${wo.qmnum})</span>`;
                        }
                        let woUrl = 'viewer.htm?tab=WORKORDER&plant=' + encodeURIComponent(targetPlant) + '&search=' + encodeURIComponent(wo.aufnr);
                        if (startDate) woUrl += '&filter_start=' + encodeURIComponent(startDate);
                        if (endDate) woUrl += '&filter_end=' + encodeURIComponent(endDate);
                        detailBtnHtml = `
                            <a href="${woUrl}" target="_blank"
                               onclick="document.cookie = 'ACTIVE_PLANT=' + encodeURIComponent('${targetPlant}') + '; path=/; max-age=86400';"
                               class="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-blue-600 hover:bg-blue-700 text-white shadow-xs hover:shadow transition-all group/btn">
                               <span>Detail WO</span>
                               <i class="fas fa-arrow-up-right-from-square text-[9px] group-hover/btn:translate-x-0.5 group-hover/btn:-translate-y-0.5 transition-transform"></i>
                            </a>
                        `;
                    } else if (wo.qmnum) {
                        woNoHtml = `<span class="font-mono font-black text-xs text-amber-700 bg-amber-50 border border-amber-200 px-1.5 py-0.5 rounded">Notif #${wo.qmnum}</span>`;
                        detailBtnHtml = `
                            <span class="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg text-[10px] font-bold bg-slate-100 text-slate-500 border border-slate-200 italic">
                                <i class="fas fa-bell text-[9px] text-slate-400"></i> Notifikasi PM
                            </span>
                        `;
                    }

                    const isAct = (wo.is_act == 1 || wo.is_act === true || wo.is_act === '1');
                    const actBadge = isAct
                        ? `<span class="px-2 py-0.5 rounded-md text-[10px] font-black border bg-rose-100 text-rose-800 border-rose-300 flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-rose-500 animate-pulse"></span>Aktif</span>`
                        : `<span class="px-2 py-0.5 rounded-md text-[10px] font-bold border bg-emerald-50 text-emerald-700 border-emerald-200 flex items-center gap-1"><i class="fas fa-check text-[9px]"></i>Selesai</span>`;

                    const catBadge = wo.cat_name ? `<span class="px-2 py-0.5 rounded-md text-[10px] font-bold border bg-slate-100 text-slate-600 border-slate-200">${wo.cat_name}</span>` : '';
                    const subKatBadge = (wo.sub_kat && wo.sub_kat.trim() !== '') ? `<span class="px-2 py-0.5 rounded-md text-[10px] font-bold border bg-indigo-50 text-indigo-700 border-indigo-200 flex items-center gap-1 shadow-2xs"><i class="fas fa-tag text-[8px] text-indigo-500"></i>${wo.sub_kat}</span>` : '';
                    const catatanHtml = (wo.catatan && wo.catatan.trim() !== '') ? `<p class="text-[11px] text-amber-800 bg-amber-50 border border-amber-200/80 rounded-lg px-2.5 py-1 mt-1.5 font-medium flex items-center gap-1.5"><i class="fas fa-wrench text-[10px] text-amber-500 shrink-0"></i><span>${wo.catatan}</span></p>` : '';

                    html += `
                    <div class="eq-wo-item p-3.5 rounded-xl bg-white hover:bg-rose-50/40 border border-slate-200/80 hover:border-rose-300 transition-all flex flex-col sm:flex-row sm:items-center justify-between gap-3 group shadow-2xs"
                         data-aufnr="${wo.aufnr || ''}" data-qmnum="${wo.qmnum || ''}" data-ktext="${wo.ktext || ''}" data-cat="${wo.cat_name || ''}" data-tech="${wo.tech || ''}">
                        <div class="min-w-0 flex-1">
                            <div class="flex items-center gap-2 flex-wrap mb-1">
                                ${woNoHtml}
                                ${plantBadge}
                                <span class="px-2 py-0.5 rounded-md text-[10px] font-extrabold border bg-rose-50 text-rose-700 border-rose-200 flex items-center gap-1">
                                    <i class="fas fa-triangle-exclamation text-[9px]"></i> Breakdown
                                </span>
                                ${actBadge}
                                ${catBadge}
                                ${subKatBadge}
                                ${wo.date && wo.date !== '-' ? `<span class="text-[11px] text-slate-400 font-medium"><i class="far fa-clock mr-1"></i>${wo.date}</span>` : ''}
                            </div>
                            <h4 class="text-xs font-bold text-slate-800 leading-snug group-hover:text-rose-600 transition-colors">${wo.ktext}</h4>
                            ${catatanHtml}
                            <p class="text-[11px] text-slate-600 font-semibold mt-1 flex items-center gap-1.5">
                                <i class="fas fa-user-gear text-slate-400 text-[10px]"></i>
                                <span class="text-slate-700">${wo.tech && wo.tech !== '-' ? wo.tech : 'Belum Ditugaskan'}</span>
                            </p>
                        </div>
                        <div class="flex sm:flex-col items-center sm:items-end justify-between sm:justify-center gap-2 shrink-0 border-t sm:border-t-0 pt-2 sm:pt-0 border-slate-100">
                            <span class="font-mono font-black text-xs text-rose-700 bg-rose-50 border border-rose-100 px-2.5 py-1 rounded-lg">
                                ${wo.dur} Jam
                            </span>
                            ${detailBtnHtml}
                        </div>
                    </div>`;
                });
                container.innerHTML = html;
                footerCount.innerText = 'Showing ' + items.length + ' ' + suffix;
            }

            modal.classList.remove('hidden');
            modal.classList.add('flex');
            setTimeout(() => {
                modal.classList.remove('opacity-0');
                modalCard.classList.remove('scale-95');
                modalCard.classList.add('scale-100');
            }, 10);
        }

        function closeEquipmentWoModal() {
            const modal = document.getElementById('eqWoModal');
            const modalCard = document.getElementById('eqWoModalCard');
            modal.classList.add('opacity-0');
            modalCard.classList.remove('scale-100');
            modalCard.classList.add('scale-95');
            setTimeout(() => {
                modal.classList.remove('flex');
                modal.classList.add('hidden');
            }, 200);
        }

        function filterEqWoItems() {
            const query = (document.getElementById('eqWoSearchInput').value || '').toUpperCase();
            const items = document.querySelectorAll('#eqWoModalContent .eq-wo-item');
            let visibleCount = 0;

            items.forEach(function(el) {
                const aufnr = (el.getAttribute('data-aufnr') || '').toUpperCase();
                const qmnum = (el.getAttribute('data-qmnum') || '').toUpperCase();
                const ktext = (el.getAttribute('data-ktext') || '').toUpperCase();
                const cat = (el.getAttribute('data-cat') || '').toUpperCase();
                const tech = (el.getAttribute('data-tech') || '').toUpperCase();
                if (aufnr.includes(query) || qmnum.includes(query) || ktext.includes(query) || cat.includes(query) || tech.includes(query)) {
                    el.style.display = 'flex';
                    visibleCount++;
                } else {
                    el.style.display = 'none';
                }
            });

            document.getElementById('eqWoFooterCount').innerText = 'Showing ' + visibleCount + ' breakdown incidents';
        }

        // ============================================================
        // QUICK PERIOD SELECTOR & DATE HELPERS
        // ============================================================
        function fmtDateYMD(d) {
            var y = d.getFullYear();
            var m = ('0' + (d.getMonth() + 1)).slice(-2);
            var day = ('0' + d.getDate()).slice(-2);
            return y + '-' + m + '-' + day;
        }

        function applyQuickPeriod(val) {
            if (!val || val === 'custom') return;
            var fStart = document.querySelector('input[name="filter_start"]');
            var fEnd = document.querySelector('input[name="filter_end"]');
            if (!fStart || !fEnd) return;

            var sStr = '', eStr = '';
            var curYear = new Date().getFullYear();

            if (val === 'rolling') {
                var endD = new Date();
                var startD = new Date();
                startD.setDate(endD.getDate() - 30);
                sStr = fmtDateYMD(startD);
                eStr = fmtDateYMD(endD);
            } else if (val.indexOf('m') === 0) {
                var mIdx = parseInt(val.substring(1), 10);
                var startD = new Date(curYear, mIdx - 1, 1);
                var endD = new Date(curYear, mIdx, 0);
                sStr = fmtDateYMD(startD);
                eStr = fmtDateYMD(endD);
            } else if (val === 'year') {
                var startD = new Date(curYear, 0, 1);
                var endD = new Date(curYear, 11, 31);
                sStr = fmtDateYMD(startD);
                eStr = fmtDateYMD(endD);
            }

            if (sStr && eStr) {
                fStart.value = sStr;
                fEnd.value = eStr;
                if (typeof handleViewerFilterSubmit === 'function') {
                    handleViewerFilterSubmit(fStart.form);
                }
                if (typeof showLoading === 'function') showLoading();
                fStart.form.submit();
            }
        }

        function onManualDateChange() {
            var sel = document.getElementById('quickPeriodSelect');
            if (sel) sel.value = 'custom';
        }

                function exportViewerDataToExcel() {
            var activeTab = '<%= gv_tab %>';
            var cards = document.querySelectorAll('.wo-card');

            if (cards && cards.length > 0 &&
                (activeTab === 'DASHBOARD' || activeTab === 'WORKORDER' ||
                 activeTab === 'OPERASIONAL')) {
                var excelData = [];
                var idx = 1;
                cards.forEach(function(card) {
                    if (card.offsetParent !== null) {
                        excelData.push({
                            'No': idx++,
                            'No. Work Order': card.getAttribute('data-aufnr') ?
                                ('#' + card.getAttribute('data-aufnr')) : '-',
                            'Deskripsi': card.getAttribute('data-ktext') || '-',
                            'Area Kanban': card.getAttribute('data-area') || '-',
                            'Status': card.getAttribute('data-status') || '-',
                            'Requester': card.getAttribute('data-requester') || '-',
                            'Teknisi': card.getAttribute('data-teknisi') || '-',
                            'Waktu Mulai': card.getAttribute('data-start') || '-',
                            'Waktu Selesai': card.getAttribute('data-end') || '-',
                            'Durasi Kerja':
                                card.getAttribute('data-durasi') || '-',
                            'Durasi Purch':
                                card.getAttribute('data-durasi-purch') || '-',
                            'Tipe WO': card.getAttribute('data-wo-type') || '-',
                            'Lokasi (TPLNR)': card.getAttribute('data-tplnr') || '-',
                            'No. Equipment': card.getAttribute('data-equnr') || '-',
                            'No. Inventaris': card.getAttribute('data-invnr') || '-',
                            'Nama Equipment': card.getAttribute('data-eqktx') || '-',
                            'Notif Time': card.getAttribute('data-notif-time') || '-'
                        });
                    }
                });

                if (excelData.length === 0) {
                    Swal.fire({
                        icon: 'warning',
                        title: 'Data Kosong',
                        text: 'Tidak ada data kartu yang tampil sesuai filter.',
                        confirmButtonColor: '#059669'
                    });
                    return;
                }

                var plantC = (typeof getCookie === 'function' ?
                              getCookie('ACTIVE_PLANT') : '') || '2000';
                var dStr = new Date().toISOString().slice(0, 10);
                var fName = 'Viewer_WO_' + plantC + '_' +
                            dStr + '.xlsx';

                if (typeof XLSX !== 'undefined') {
                    var ws = XLSX.utils.json_to_sheet(excelData);
                    ws['!cols'] = [
                        { wch: 6 },  { wch: 18 }, { wch: 45 }, { wch: 15 },
                        { wch: 15 }, { wch: 20 }, { wch: 22 }, { wch: 18 },
                        { wch: 18 }, { wch: 18 }, { wch: 18 }, { wch: 12 },
                        { wch: 20 }, { wch: 16 }, { wch: 18 }, { wch: 30 },
                        { wch: 18 }
                    ];
                    var wb = XLSX.utils.book_new();
                    XLSX.utils.book_append_sheet(wb, ws, 'Work Orders');
                    XLSX.writeFile(wb, fName);
                } else {
                    var keys = Object.keys(excelData[0]);
                    var csv = '\uFEFF' + keys.join(';') + '\r\n';
                    excelData.forEach(function(r) {
                        var l = keys.map(function(k) {
                            var val = '' + (r[k] || '');
                            return '"' + val.replace(/"/g, '""') + '"';
                        }).join(';');
                        csv += l + '\r\n';
                    });
                    var blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
                    var a = document.createElement('a');
                    a.href = URL.createObjectURL(blob);
                    a.download = fName.replace('.xlsx', '.csv');
                    a.click();
                }

                Swal.fire({
                    icon: 'success',
                    title: 'Export Berhasil!',
                    text: excelData.length +
                          ' data Work Order berhasil di-export.',
                    timer: 2000,
                    showConfirmButton: false
                });
                return;
            }

            var tableEl = document.querySelector('table.dataTable') ||
                          document.querySelector('table');
            if (tableEl && typeof XLSX !== 'undefined') {
                var wb = XLSX.utils.table_to_book(tableEl, { sheet: activeTab });
                var dStr = new Date().toISOString().slice(0, 10);
                var fName = 'Viewer_' + activeTab + '_' + dStr + '.xlsx';
                XLSX.writeFile(wb, fName);
                Swal.fire({
                    icon: 'success',
                    title: 'Export Berhasil!',
                    text: 'Tabel ' + activeTab +
                          ' berhasil di-export ke Excel.',
                    timer: 2000,
                    showConfirmButton: false
                });
            } else {
                Swal.fire({
                    icon: 'info',
                    title: 'Info Export',
                    text: 'Tab ini tidak memiliki data tabel untuk diekspor.',
                    confirmButtonColor: '#059669'
                });
            }
        }

        
        function formatIndoDate(dateStr) {
            if (!dateStr) return '';
            var p = dateStr.split('-');
            if (p.length !== 3) return dateStr;
            var mNames = [
                '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
                'Juli', 'Agustus', 'September', 'Oktober', 'November',
                'Desember'
            ];
            var mIdx = parseInt(p[1], 10);
            var mName = mNames[mIdx] || p[1];
            return p[2] + ' ' + mName + ' ' + p[0];
        }

        // ==========================================
        // BREAKDOWN CATEGORIES & SUB-CATEGORIES DIAGRAM
        // ==========================================
        window.distCategoriesData = [];
        try {
            var distJsonEl = document.getElementById('dist_subcat_json');
            if (distJsonEl && distJsonEl.textContent) {
                window.distCategoriesData = JSON.parse(distJsonEl.textContent.trim());
            }
        } catch (e) {
            console.error("Failed to parse dist_subcat_json:", e);
        }

        function switchCategoryDiagram(catId) {
            var tabs = document.querySelectorAll('.cat-dist-tab');
            tabs.forEach(function(t) {
                t.classList.remove('bg-purple-600', 'text-white', 'shadow-xs');
                t.classList.add('bg-slate-100', 'text-slate-700');
            });
            var activeTab = document.getElementById('tab_cat_' + catId);
            if (activeTab) {
                activeTab.classList.remove('bg-slate-100', 'text-slate-700');
                activeTab.classList.add('bg-purple-600', 'text-white', 'shadow-xs');
            }

            var allContainer = document.getElementById('catDistAllContainer');
            var specContainer = document.getElementById('catDistSpecificContainer');
            if (!allContainer || !specContainer) return;

            if (catId === 'ALL') {
                allContainer.classList.remove('hidden');
                specContainer.classList.add('hidden');
                return;
            }

            if (!window.distCategoriesData || window.distCategoriesData.length === 0) {
                try {
                    var el = document.getElementById('dist_subcat_json');
                    if (el && el.textContent) window.distCategoriesData = JSON.parse(el.textContent.trim());
                } catch (err) {}
            }

            var cat = (window.distCategoriesData || []).find(function(c) { return String(c.id) === String(catId); });
            if (!cat) return;

            allContainer.classList.add('hidden');
            specContainer.classList.remove('hidden');

            var subs = cat.subs || [];
            var maxSubDown = 1;
            subs.forEach(function(s) { if (s.down > maxSubDown) maxSubDown = s.down; });

            var totalSubHours = cat.down || 0;
            var totalSubCount = cat.count || 0;

            var html = '';
            html += '<div class="p-3 rounded-xl border flex items-center justify-between" style="background-color: ' + cat.color + '10; border-color: ' + cat.color + '30;">';
            html += '  <div class="flex items-center gap-2">';
            html += '    <div class="w-8 h-8 rounded-lg flex items-center justify-center text-white text-xs shadow-xs" style="background-color: ' + cat.color + ';">';
            html += '      <i class="fas ' + cat.icon + '"></i>';
            html += '    </div>';
            html += '    <div>';
            html += '      <h4 class="text-xs font-black text-slate-800">' + cat.name + ' Breakdown</h4>';
            html += '      <p class="text-[10px] text-slate-500 font-medium">Rincian Komponen / Sub-Kategori Kerusakan</p>';
            html += '    </div>';
            html += '  </div>';
            html += '  <div class="text-right">';
            html += '    <div class="text-xs font-black font-mono" style="color: ' + cat.color + ';">' + totalSubHours.toFixed(1) + ' Jam</div>';
            html += '    <div class="text-[10px] text-slate-500 font-bold">' + totalSubCount + ' Insiden WO</div>';
            html += '  </div>';
            html += '</div>';

            if (subs.length === 0) {
                html += '<div class="p-6 text-center text-slate-400 text-xs font-semibold"><i class="fas fa-circle-info mr-1"></i>Belum ada data sub-komponen untuk kategori ini.</div>';
            } else {
                html += '<div class="space-y-2.5 mt-2">';
                subs.forEach(function(s) {
                    var pct = maxSubDown > 0 ? Math.max(5, Math.round((s.down / maxSubDown) * 100)) : 5;
                    var sharePct = totalSubHours > 0 ? Math.round((s.down / totalSubHours) * 100) : 0;
                    html += '<div class="flex items-center gap-3">';
                    html += '  <div class="w-44 text-xs font-bold text-slate-700 truncate text-right shrink-0" title="' + s.name + '">' + s.name + '</div>';
                    html += '  <div class="flex-1 bg-slate-100 rounded-full h-3 overflow-hidden border border-slate-200">';
                    html += '    <div class="h-full rounded-full transition-all duration-500" style="width: ' + pct + '%; background-color: ' + cat.color + ';"></div>';
                    html += '  </div>';
                    html += '  <div class="w-28 text-xs font-extrabold text-slate-700 text-right shrink-0 font-mono">';
                    html += '    ' + s.down.toFixed(1) + ' Jam <span class="text-[10px] text-slate-400 font-normal">(' + s.count + 'x &bull; ' + sharePct + '%)</span>';
                    html += '  </div>';
                    html += '</div>';
                });
                html += '</div>';
            }

            html += '<div class="pt-2 border-t border-slate-100 flex items-center justify-between text-[11px]">';
            html += '  <button type="button" onclick="switchCategoryDiagram(\'ALL\')" class="text-slate-500 hover:text-purple-600 font-bold flex items-center gap-1 cursor-pointer transition-colors"><i class="fas fa-arrow-left text-[9px]"></i> Kembali ke Semua Kategori</button>';
            html += '  <button type="button" onclick="openAllCategoryDiagramsModal()" class="text-purple-600 hover:text-purple-700 font-bold flex items-center gap-1 cursor-pointer transition-colors"><i class="fas fa-th-large text-[9px]"></i> Lihat Semua Diagram Terpisah</button>';
            html += '</div>';

            specContainer.innerHTML = html;
        }

        function openAllCategoryDiagramsModal() {
            var modal = document.getElementById('categoryMultiDiagramModal');
            var grid = document.getElementById('catMultiDiagramGrid');
            if (!modal || !grid) return;

            if (!window.distCategoriesData || window.distCategoriesData.length === 0) {
                try {
                    var el = document.getElementById('dist_subcat_json');
                    if (el && el.textContent) window.distCategoriesData = JSON.parse(el.textContent.trim());
                } catch (err) {}
            }

            var cats = window.distCategoriesData || [];
            var activeCats = cats.filter(function(c) { return c.count > 0 || c.down > 0; });

            if (activeCats.length === 0) {
                grid.innerHTML = '<div class="p-8 text-center text-slate-400 text-xs font-bold col-span-full">Tidak ada data breakdown kategori pada periode ini.</div>';
            } else {
                var gridHtml = '';
                activeCats.forEach(function(c) {
                    var subs = c.subs || [];
                    var maxDown = 1;
                    subs.forEach(function(s) { if (s.down > maxDown) maxDown = s.down; });
                    var totH = c.down || 0;

                    gridHtml += '<div class="bg-white rounded-2xl p-4 border border-slate-200/90 shadow-xs hover:shadow-md transition-all flex flex-col justify-between">';
                    gridHtml += '  <div>';
                    gridHtml += '    <div class="flex items-center justify-between pb-3 border-b border-slate-100 mb-3">';
                    gridHtml += '      <div class="flex items-center gap-2">';
                    gridHtml += '        <div class="w-8 h-8 rounded-xl flex items-center justify-center text-white text-xs shadow-xs" style="background-color: ' + c.color + ';">';
                    gridHtml += '          <i class="fas ' + c.icon + '"></i>';
                    gridHtml += '        </div>';
                    gridHtml += '        <div>';
                    gridHtml += '          <h4 class="text-xs font-black text-slate-800">' + c.name + '</h4>';
                    gridHtml += '          <span class="text-[10px] text-slate-400 font-medium">' + subs.length + ' Sub-Kategori</span>';
                    gridHtml += '        </div>';
                    gridHtml += '      </div>';
                    gridHtml += '      <div class="text-right">';
                    gridHtml += '        <span class="px-2 py-0.5 rounded-lg text-xs font-black font-mono" style="background-color: ' + c.color + '15; color: ' + c.color + ';">' + totH.toFixed(1) + ' Jam</span>';
                    gridHtml += '        <div class="text-[10px] text-slate-400 font-bold mt-0.5">' + c.count + ' Insiden</div>';
                    gridHtml += '      </div>';
                    gridHtml += '    </div>';

                    if (subs.length === 0) {
                        gridHtml += '    <p class="text-xs text-slate-400 italic py-4 text-center">Belum ada rincian sub-komponen.</p>';
                    } else {
                        gridHtml += '    <div class="space-y-2.5">';
                        subs.forEach(function(s) {
                            var pct = maxDown > 0 ? Math.max(6, Math.round((s.down / maxDown) * 100)) : 6;
                            var share = totH > 0 ? Math.round((s.down / totH) * 100) : 0;
                            gridHtml += '    <div>';
                            gridHtml += '      <div class="flex items-center justify-between text-[11px] mb-1 font-semibold text-slate-700">';
                            gridHtml += '        <span class="truncate max-w-[200px]" title="' + s.name + '">' + s.name + '</span>';
                            gridHtml += '        <span class="font-mono font-bold shrink-0">' + s.down.toFixed(1) + 'j (' + share + '%)</span>';
                            gridHtml += '      </div>';
                            gridHtml += '      <div class="w-full bg-slate-100 rounded-full h-2 overflow-hidden border border-slate-200/80">';
                            gridHtml += '        <div class="h-full rounded-full transition-all duration-500" style="width: ' + pct + '%; background-color: ' + c.color + ';"></div>';
                            gridHtml += '      </div>';
                            gridHtml += '    </div>';
                        });
                        gridHtml += '    </div>';
                    }
                    gridHtml += '  </div>';
                    gridHtml += '</div>';
                });
                grid.innerHTML = gridHtml;
            }

            modal.classList.remove('hidden');
            setTimeout(function() {
                modal.classList.remove('opacity-0');
                var card = modal.querySelector('#catMultiModalCard');
                if (card) {
                    card.classList.remove('scale-95');
                    card.classList.add('scale-100');
                }
            }, 10);
        }

        function closeAllCategoryDiagramsModal() {
            var modal = document.getElementById('categoryMultiDiagramModal');
            if (!modal) return;
            modal.classList.add('opacity-0');
            var card = modal.querySelector('#catMultiModalCard');
            if (card) {
                card.classList.remove('scale-100');
                card.classList.add('scale-95');
            }
            setTimeout(function() {
                modal.classList.add('hidden');
            }, 300);
        }

        function downloadDistChartAsPng(containerId, title) {
            var container = document.getElementById(containerId);
            if (!container) {
                Swal.fire({
                    icon: 'warning',
                    title: 'Grafik Tidak Ditemukan',
                    text: 'Elemen kategori belum siap untuk di-download.',
                    confirmButtonColor: '#059669'
                });
                return;
            }

            var rows = container.children;
            var items = [];
            var maxVal = 0;
            var totalHours = 0;
            var totalCount = 0;

            for (var i = 0; i < rows.length; i++) {
                var row = rows[i];
                var nameEl = row.querySelector('.w-36');
                var barEl = row.querySelector('.flex-1 > div');
                var valEl = row.querySelector('.w-24');

                if (!nameEl) continue;

                var name = nameEl.innerText.trim();
                var color = barEl ?
                    (barEl.style.backgroundColor || '#8b5cf6') : '#8b5cf6';
                var valText = valEl ? valEl.innerText.trim() : '';

                var match = valText.match(/([0-9.]+)\s*Jam\s*\((\d+)\)/i);
                var hours = match ? parseFloat(match[1]) : 0;
                var count = match ? parseInt(match[2], 10) : 0;

                if (hours > maxVal) maxVal = hours;
                totalHours += hours;
                totalCount += count;

                items.push({
                    name: name,
                    color: color,
                    hours: hours,
                    count: count,
                    text: valText
                });
            }

            if (items.length === 0) {
                Swal.fire({
                    icon: 'warning',
                    title: 'Data Kosong',
                    text: 'Tidak ada data kategori gangguan untuk di-download.',
                    confirmButtonColor: '#059669'
                });
                return;
            }

            var cardWidth = 840;
            var padX = 36;
            var headerHeight = 92;
            var rowHeight = 36;
            var chartAreaHeight = (items.length * rowHeight) + 20;
            var summaryHeight = 60;
            var cardHeight = headerHeight + chartAreaHeight +
                             summaryHeight + 30;

            var mem = document.createElement('canvas');
            mem.width = cardWidth;
            mem.height = cardHeight;
            var ctx = mem.getContext('2d');

            ctx.fillStyle = '#ffffff';
            ctx.fillRect(0, 0, cardWidth, cardHeight);

            ctx.strokeStyle = '#e2e8f0';
            ctx.lineWidth = 2;
            ctx.strokeRect(1, 1, cardWidth - 2, cardHeight - 2);

            ctx.fillStyle = '#f8fafc';
            ctx.fillRect(2, 2, cardWidth - 4, headerHeight - 4);

            var displayTitle = (title || 'BREAKDOWN DOWNTIME CATEGORIES')
                .replace(/^Grafik_/, '')
                .replace(/_/g, ' ')
                .toUpperCase();

            ctx.fillStyle = '#0f172a';
            ctx.font = 'bold 17px "Plus Jakarta Sans", Arial, sans-serif';
            ctx.fillText(displayTitle, padX, 36);

            var fStart = document.querySelector('input[name="filter_start"]');
            var fEnd = document.querySelector('input[name="filter_end"]');
            var sVal = fStart ? fStart.value : '';
            var eVal = fEnd ? fEnd.value : '';
            var periodText = (sVal && eVal) ?
                (formatIndoDate(sVal) + ' s/d ' +
                 formatIndoDate(eVal)) :
                'Semua Periode Tanggal';

            var plantC = (typeof getCookie === 'function' ?
                          getCookie('ACTIVE_PLANT') : '') || '2000';
            var plantLabel = 'Plant ' + plantC;
            if (plantC === '1000') {
                plantLabel = 'Plant 1000 (KMI 1 - Sidoarjo)';
            } else if (plantC === '2000') {
                plantLabel = 'Plant 2000 (KMI 2 - Sidoarjo)';
            } else if (plantC === '3000') {
                plantLabel = 'Plant 3000 (KMI 3 - Semarang)';
            }

            ctx.fillStyle = '#475569';
            ctx.font = '600 11.5px "Plus Jakarta Sans", Arial, sans-serif';
            var subText = 'Plant: ' + plantLabel + '   |   Periode: ' +
                          periodText + '   |   Distribusi Jam Kerusakan';
            ctx.fillText(subText, padX, 58);

            ctx.fillStyle = '#f5f3ff';
            ctx.strokeStyle = '#ddd6fe';
            ctx.lineWidth = 1;
            var badgeW = 160, badgeH = 24;
            var badgeX = cardWidth - padX - badgeW, badgeY = 22;
            if (ctx.roundRect) {
                ctx.beginPath();
                ctx.roundRect(badgeX, badgeY, badgeW, badgeH, 6);
                ctx.fill();
                ctx.stroke();
            } else {
                ctx.fillRect(badgeX, badgeY, badgeW, badgeH);
                ctx.strokeRect(badgeX, badgeY, badgeW, badgeH);
            }
            ctx.fillStyle = '#7c3aed';
            ctx.font = 'bold 10px "Plus Jakarta Sans", Arial, sans-serif';
            ctx.fillText('DOWNTIME CATEGORIES', badgeX + 10, badgeY + 16);

            ctx.strokeStyle = '#e2e8f0';
            ctx.lineWidth = 1;
            ctx.beginPath();
            ctx.moveTo(2, headerHeight);
            ctx.lineTo(cardWidth - 2, headerHeight);
            ctx.stroke();

            var startY = headerHeight + 24;
            var labelW = 160;
            var valW = 140;
            var barW = cardWidth - (padX * 2) - labelW - valW - 20;

            for (var j = 0; j < items.length; j++) {
                var it = items[j];
                var curY = startY + (j * rowHeight);

                ctx.fillStyle = '#334155';
                ctx.font = 'bold 11.5px "Plus Jakarta Sans", Arial, sans-serif';
                ctx.textAlign = 'right';
                ctx.fillText(it.name, padX + labelW, curY + 12);

                var trackX = padX + labelW + 14;
                var trackY = curY + 2;
                var trackH = 12;

                ctx.fillStyle = '#f1f5f9';
                if (ctx.roundRect) {
                    ctx.beginPath();
                    ctx.roundRect(trackX, trackY, barW, trackH, 6);
                    ctx.fill();
                } else {
                    ctx.fillRect(trackX, trackY, barW, trackH);
                }

                var fillPct = maxVal > 0 ? (it.hours / maxVal) : 0;
                if (fillPct < 0.02 && it.hours > 0) fillPct = 0.02;
                var fillW = Math.max(Math.round(barW * fillPct),
                                     (it.hours > 0 ? 8 : 0));

                if (fillW > 0) {
                    ctx.fillStyle = it.color;
                    if (ctx.roundRect) {
                        ctx.beginPath();
                        ctx.roundRect(trackX, trackY, fillW, trackH, 6);
                        ctx.fill();
                    } else {
                        ctx.fillRect(trackX, trackY, fillW, trackH);
                    }
                }

                ctx.textAlign = 'left';
                ctx.fillStyle = '#0f172a';
                ctx.font = 'bold 11.5px monospace, Arial, sans-serif';
                var hrStr = it.hours.toFixed(1) + ' Jam ';
                ctx.fillText(hrStr, trackX + barW + 12, curY + 12);

                var hrMetrics = ctx.measureText(hrStr);
                ctx.fillStyle = '#94a3b8';
                ctx.font = 'normal 10.5px "Plus Jakarta Sans", Arial, sans-serif';
                ctx.fillText('(' + it.count + ')',
                             trackX + barW + 12 + hrMetrics.width, curY + 12);
            }

            ctx.textAlign = 'left';

            var sumY = startY + (items.length * rowHeight) + 10;
            var sumBoxW = cardWidth - (padX * 2);
            ctx.fillStyle = '#f8fafc';
            ctx.strokeStyle = '#e2e8f0';
            ctx.lineWidth = 1;
            if (ctx.roundRect) {
                ctx.beginPath();
                ctx.roundRect(padX, sumY, sumBoxW, 42, 8);
                ctx.fill();
                ctx.stroke();
            } else {
                ctx.fillRect(padX, sumY, sumBoxW, 42);
                ctx.strokeRect(padX, sumY, sumBoxW, 42);
            }

            ctx.fillStyle = '#64748b';
            ctx.font = 'bold 11px "Plus Jakarta Sans", Arial, sans-serif';
            ctx.fillText('TOTAL GANGGUAN DOWNTIME:', padX + 16, sumY + 26);

            ctx.fillStyle = '#7c3aed';
            ctx.font = 'bold 13px "Plus Jakarta Sans", Arial, sans-serif';
            ctx.fillText(totalHours.toFixed(1) + ' Jam', padX + 210, sumY + 26);

            ctx.fillStyle = '#64748b';
            ctx.font = 'bold 11px "Plus Jakarta Sans", Arial, sans-serif';
            ctx.fillText('TOTAL FREKUENSI (INCIDENTS):', padX + 340, sumY + 26);

            ctx.fillStyle = '#0f172a';
            ctx.font = 'bold 13px "Plus Jakarta Sans", Arial, sans-serif';
            ctx.fillText(totalCount + ' Kasus', padX + 560, sumY + 26);

            var dStr = new Date().toISOString().slice(0, 10);
            var fName = (title || 'Grafik_Breakdown_Downtime_Categories') +
                        '_Plant_' + plantC + '_' + dStr + '.png';
            var a = document.createElement('a');
            a.download = fName;
            a.href = mem.toDataURL('image/png');
            a.click();

            Swal.fire({
                icon: 'success',
                title: 'Gambar Berhasil Di-Download!',
                text: fName + ' siap digunakan.',
                timer: 2000,
                showConfirmButton: false
            });
        }

        function downloadChartAsPng(canvasId, title) {
            var canvas = document.getElementById(canvasId);
            if (!canvas) {
                Swal.fire({
                    icon: 'warning',
                    title: 'Grafik Tidak Ditemukan',
                    text: 'Elemen grafik belum siap untuk di-download.',
                    confirmButtonColor: '#059669'
                });
                return;
            }

            var chart = (typeof Chart !== 'undefined' && Chart.getChart) ?
                Chart.getChart(canvas) : null;
            var items = [];
            var totalVal = 0;
            var isCost = (canvasId === 'finPieChart');
            var isDur = (canvasId === 'perfDurChart');

            if (chart && chart.data && chart.data.labels &&
                chart.data.labels.length > 0) {
                var labels = chart.data.labels;
                var ds = (chart.data.datasets && chart.data.datasets[0]) || {};
                var dArr = ds.data || [];
                var cArr = ds.backgroundColor || [];

                for (var i = 0; i < labels.length; i++) {
                    totalVal += (Number(dArr[i]) || 0);
                }

                for (var i = 0; i < labels.length; i++) {
                    var v = Number(dArr[i]) || 0;
                    var col = Array.isArray(cArr) ?
                        (cArr[i] || '#3b82f6') : (cArr || '#3b82f6');
                    var pct = (!isDur && totalVal > 0) ?
                        ((v / totalVal) * 100).toFixed(1) : '';
                    items.push({
                        label: String(labels[i]),
                        val: v,
                        pct: pct,
                        color: col
                    });
                }
            } else if (canvasId === 'wcScatterPlot') {
                items = [
                    { label: 'Critical Risk', val: '<%= gv_wc_risk_crit %>',
                      color: '#ef4444' },
                    { label: 'Warning Risk', val: '<%= gv_wc_risk_warn %>',
                      color: '#f59e0b' },
                    { label: 'Normal Risk', val: '<%= gv_wc_risk_norm %>',
                      color: '#3b82f6' },
                    { label: 'Good Health', val: '<%= gv_wc_risk_good %>',
                      color: '#10b981' }
                ];
            }

            var fStart = document.querySelector('input[name="filter_start"]');
            var fEnd = document.querySelector('input[name="filter_end"]');
            var sVal = fStart ? fStart.value : '';
            var eVal = fEnd ? fEnd.value : '';
            var periodText = (sVal && eVal) ?
                (formatIndoDate(sVal) + ' s/d ' +
                 formatIndoDate(eVal)) :
                'Semua Periode Tanggal';

            var plantC = (typeof getCookie === 'function' ?
                          getCookie('ACTIVE_PLANT') : '') || '2000';
            var plantLabel = 'Plant ' + plantC;
            if (plantC === '1000') {
                plantLabel = 'Plant 1000 (KMI 1 - Sidoarjo)';
            } else if (plantC === '2000') {
                plantLabel = 'Plant 2000 (KMI 2 - Sidoarjo)';
            } else if (plantC === '3000') {
                plantLabel = 'Plant 3000 (KMI 3 - Semarang)';
            }

            var displayTitle = (title || 'GRAFIK')
                .replace(/^Grafik_/, '')
                .replace(/_/g, ' ')
                .toUpperCase();
            if (canvasId === 'finPieChart') {
                displayTitle = 'KOMPOSISI BIAYA AKTUAL (MATERIAL VS JASA)';
            } else if (canvasId === 'pmChart') {
                displayTitle = 'PM SCHEDULE OVERVIEW';
            } else if (canvasId === 'wcScatterPlot') {
                displayTitle = 'RISK MATRIX (FREKUENSI VS DOWNTIME)';
            } else if (canvasId === 'perfBarChart') {
                displayTitle = 'JUMLAH WORK ORDER PER TEKNISI';
            } else if (canvasId === 'perfDurChart') {
                displayTitle = 'RATA-RATA DURASI KERJA PER TEKNISI (JAM)';
            } else if (canvasId === 'perfReqChart') {
                displayTitle = 'TREN REQUEST KERUSAKAN';
            }

            var cardWidth = Math.max(canvas.width + 80, 780);
            var padX = 32;
            var headerHeight = 90;
            var chartHeight = canvas.height;
            var statsBoxHeight = 0;

            if (items.length > 0) {
                var rowsCount = Math.ceil(items.length / 2);
                statsBoxHeight = 44 + (rowsCount * 28) + 14;
            }

            var cardHeight = headerHeight + chartHeight + statsBoxHeight + 65;

            var mem = document.createElement('canvas');
            mem.width = cardWidth;
            mem.height = cardHeight;
            var ctx = mem.getContext('2d');

            ctx.fillStyle = '#ffffff';
            ctx.fillRect(0, 0, cardWidth, cardHeight);

            ctx.strokeStyle = '#e2e8f0';
            ctx.lineWidth = 2;
            ctx.strokeRect(1, 1, cardWidth - 2, cardHeight - 2);

            ctx.fillStyle = '#f8fafc';
            ctx.fillRect(2, 2, cardWidth - 4, headerHeight - 4);

            ctx.fillStyle = '#0f172a';
            ctx.font = 'bold 17px "Plus Jakarta Sans", Arial, sans-serif';
            ctx.fillText(displayTitle, padX, 36);

            ctx.fillStyle = '#475569';
            ctx.font = '600 11.5px "Plus Jakarta Sans", Arial, sans-serif';
            var subLine = 'Plant: ' + plantLabel + '   |   Periode: ' +
                          periodText;
            ctx.fillText(subLine, padX, 58);

            ctx.fillStyle = '#eff6ff';
            ctx.strokeStyle = '#bfdbfe';
            ctx.lineWidth = 1;
            var badgeW = 150, badgeH = 24;
            var badgeX = cardWidth - padX - badgeW, badgeY = 22;
            if (ctx.roundRect) {
                ctx.beginPath();
                ctx.roundRect(badgeX, badgeY, badgeW, badgeH, 6);
                ctx.fill();
                ctx.stroke();
            } else {
                ctx.fillRect(badgeX, badgeY, badgeW, badgeH);
                ctx.strokeRect(badgeX, badgeY, badgeW, badgeH);
            }
            ctx.fillStyle = '#1d4ed8';
            ctx.font = 'bold 10px "Plus Jakarta Sans", Arial, sans-serif';
            ctx.fillText('SAP MAINTENANCE REPORT', badgeX + 10, badgeY + 16);

            ctx.strokeStyle = '#e2e8f0';
            ctx.lineWidth = 1;
            ctx.beginPath();
            ctx.moveTo(2, headerHeight);
            ctx.lineTo(cardWidth - 2, headerHeight);
            ctx.stroke();

            var chartX = Math.round((cardWidth - canvas.width) / 2);
            var chartY = headerHeight + 15;
            ctx.drawImage(canvas, chartX, chartY);

            if (items.length > 0) {
                var boxY = chartY + chartHeight + 15;
                var boxW = cardWidth - (padX * 2);

                ctx.fillStyle = '#f8fafc';
                ctx.strokeStyle = '#e2e8f0';
                ctx.lineWidth = 1;
                if (ctx.roundRect) {
                    ctx.beginPath();
                    ctx.roundRect(padX, boxY, boxW, statsBoxHeight, 8);
                    ctx.fill();
                    ctx.stroke();
                } else {
                    ctx.fillRect(padX, boxY, boxW, statsBoxHeight);
                    ctx.strokeRect(padX, boxY, boxW, statsBoxHeight);
                }

                ctx.fillStyle = '#475569';
                ctx.font = 'bold 11px "Plus Jakarta Sans", Arial, sans-serif';
                ctx.fillText('RINGKASAN DATA & ANGKA DETAIL', padX + 16, boxY + 24);

                var totLabel = isCost ?
                    ('TOTAL BIAYA: Rp ' +
                     Math.round(totalVal).toLocaleString('id-ID')) :
                    (isDur ? 'RATA-RATA DURASI KERJA' :
                     ('TOTAL: ' + totalVal.toLocaleString('id-ID') +
                      ' WORK ORDERS'));
                if (canvasId === 'wcScatterPlot') {
                    totLabel = 'MATRIKS RESIKO WORK CENTER';
                }

                ctx.fillStyle = '#0f172a';
                ctx.font = 'bold 11.5px "Plus Jakarta Sans", Arial, sans-serif';
                var totW = ctx.measureText(totLabel).width;
                ctx.fillText(totLabel, padX + boxW - totW - 16, boxY + 24);

                ctx.strokeStyle = '#e2e8f0';
                ctx.beginPath();
                ctx.moveTo(padX + 12, boxY + 34);
                ctx.lineTo(padX + boxW - 12, boxY + 34);
                ctx.stroke();

                var colW = (boxW - 32) / 2;
                for (var idx = 0; idx < items.length; idx++) {
                    var itm = items[idx];
                    var colIdx = idx % 2;
                    var rowIdx = Math.floor(idx / 2);
                    var itmX = padX + 16 + (colIdx * colW);
                    var itmY = boxY + 54 + (rowIdx * 28);

                    ctx.fillStyle = itm.color || '#3b82f6';
                    ctx.beginPath();
                    ctx.arc(itmX + 6, itmY - 4, 5, 0, 2 * Math.PI);
                    ctx.fill();

                    ctx.fillStyle = '#334155';
                    ctx.font = '600 12px "Plus Jakarta Sans", Arial, sans-serif';
                    var lblStr = itm.label + ': ';
                    ctx.fillText(lblStr, itmX + 18, itmY);
                    var lblW = ctx.measureText(lblStr).width;

                    var valFormatted = '';
                    if (isCost) {
                        valFormatted = 'Rp ' +
                            Math.round(itm.val).toLocaleString('id-ID');
                    } else if (isDur) {
                        valFormatted = itm.val + ' Jam';
                    } else if (itm.pct !== undefined && itm.pct !== '') {
                        valFormatted = itm.val.toLocaleString('id-ID') +
                            ' WO (' + itm.pct + '%)';
                    } else {
                        valFormatted = itm.val + ' WC';
                    }

                    ctx.fillStyle = '#0f172a';
                    ctx.font = 'bold 12px "Plus Jakarta Sans", Arial, sans-serif';
                    ctx.fillText(valFormatted, itmX + 18 + lblW, itmY);
                }
            }

            var nowStr = new Date().toISOString().slice(0, 10);
            ctx.fillStyle = '#94a3b8';
            ctx.font = '500 10px "Plus Jakarta Sans", Arial, sans-serif';
            ctx.fillText('Generated on ' + nowStr +
                         ' • PT Kayu Mebel Indonesia (Fiori Maintenance)',
                         padX, cardHeight - 14);

            var dStr = new Date().toISOString().slice(0, 10);
            var safeTitle = (title || 'Grafik_' + canvasId)
                .replace(/[^a-zA-Z0-9_-]/g, '_');
            var fName = safeTitle + '_Plant_' + plantC + '_' + dStr + '.png';

            var a = document.createElement('a');
            a.href = mem.toDataURL('image/png', 1.0);
            a.download = fName;
            document.body.appendChild(a);
            a.click();
            document.body.removeChild(a);

            if (typeof Swal !== 'undefined') {
                Swal.fire({
                    icon: 'success',
                    title: 'Grafik Berhasil Diunduh!',
                    text: fName + ' berhasil disimpan dengan informasi lengkap.',
                    timer: 2000,
                    showConfirmButton: false
                });
            }
        }

        function syncQuickPeriodDropdown() {
            var sel = document.getElementById('quickPeriodSelect');
            var fStart = document.querySelector('input[name="filter_start"]');
            var fEnd = document.querySelector('input[name="filter_end"]');
            if (!sel || !fStart || !fEnd) return;

            var s = fStart.value;
            var e = fEnd.value;
            if (!s || !e) return;

            var curYear = new Date().getFullYear();
            if (s === curYear + '-01-01' && e === curYear + '-12-31') {
                sel.value = 'year';
                return;
            }

            for (var m = 1; m <= 12; m++) {
                var mStr = ('0' + m).slice(-2);
                var startM = curYear + '-' + mStr + '-01';
                var lastDay = new Date(curYear, m, 0).getDate();
                var endM = curYear + '-' + mStr + '-' + ('0' + lastDay).slice(-2);
                if (s === startM && e === endM) {
                    sel.value = 'm' + m;
                    return;
                }
            }

            var dS = new Date(s), dE = new Date(e);
            var diff = Math.round((dE - dS) / (1000 * 3600 * 24));
            if (diff >= 28 && diff <= 32) {
                sel.value = 'rolling';
            } else {
                sel.value = 'custom';
            }
        }

        function handleViewerFilterSubmit(form) {
            if (typeof showLoading === 'function') showLoading();
            var curTab = '<%= gv_tab %>';
            if (curTab === 'CNC_SUITE') {
                var st = localStorage.getItem('cnc_suite_subtab') || 'live';
                var hInp = document.getElementById('header_form_subtab');
                if (hInp) hInp.value = st;
                form.action = 'viewer.htm?tab=CNC_SUITE&subtab=' + encodeURIComponent(st);
            }
        }
