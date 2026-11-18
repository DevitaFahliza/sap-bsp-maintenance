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
                    const targetPlant = wo.plant || '"1000"';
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