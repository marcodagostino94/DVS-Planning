// The server independently computes this same closed set before approval.
function consuntiviMonthSnapshot(raw,dates) {
  const first=dates[0],last=dates[dates.length-1],adjacent=new Map();
  function add(a,b) {
    if(!adjacent.has(a)) adjacent.set(a,[]);
    adjacent.get(a).push(b);
  }
  for(const v of raw.variations) {
    add(v.source_id,v.target_id);
    add(v.target_id,v.source_id);
  }
  const ids=new Set(raw.shifts.filter(s=>s.shift_date>=first && s.shift_date<=last).map(s=>s.id));
  // Set iteration also visits newly discovered ids, once each.
  for(const id of ids) for(const next of adjacent.get(id)||[]) ids.add(next);
  return {shifts:raw.shifts.filter(s=>ids.has(s.id)),variations:raw.variations.filter(v=>ids.has(v.source_id))};
}
/* Consuntivi: read-only projection of shifts; approval is the only write. */
function consuntiviModel(allShifts, links, month) {
  const [year, m] = month.split('-').map(Number);
  const dates = planningDates(new Date(year,m-1,1)).map(isoFromDate);
  const groups = new Map(), incoming = new Map(links.map(v=>[String(v.target_id),v]));
  for(const s of schemaAccountingShifts(allShifts,links)) {
    if(!dates.includes(s.date)) continue;
    const production=String(s.production||'').trim(), program=String(s.film||'').trim();
    const key=JSON.stringify([production,program]);
    if(!groups.has(key)) groups.set(key,{key,production,program,items:[],dependencies:new Set(),dates,month});
    const g=groups.get(key), range=schemaTimeRange(s);
    const item={...s,range};g.items.push(item);
    let id=String(s.id);const visited=new Set();
    while(!visited.has(id)) {visited.add(id);g.dependencies.add(id);const link=incoming.get(id);if(!link)break;id=String(link.source_id);}
  }
  for(const g of groups.values()) {
    g.days=new Map();g.laneCount=0;g.minutes=0;g.errors=0;
    for(const date of dates) {
      const items=g.items.filter(s=>s.date===date).sort((a,b)=>(a.range.start||a.start).localeCompare(b.range.start||b.start)||String(a.id).localeCompare(String(b.id)));
      const ends=[], lanes=[];
      for(const s of items) {
        if(s.range.error) {g.errors++;s.lane=ends.length;ends.push(Infinity);}
        else {
          const toMinutes=t=>Number(t.slice(0,2))*60+Number(t.slice(3,5));
          const start=toMinutes(s.range.start), end=toMinutes(s.range.end);
          let lane=ends.findIndex(t=>t<=start);if(lane<0)lane=ends.length;
          ends[lane]=end;s.lane=lane;g.minutes+=s.range.minutes;
        }
        (lanes[s.lane] ||= []).push(s);
      }
      g.days.set(date,lanes);g.laneCount=Math.max(g.laneCount,ends.length);
    }
    // Stable visual rows prefer the same physical room across the month.
    // Their number still comes from peak concurrency, never distinct room IDs.
    const rooms=[...new Set(g.items.map(s=>s.room))].sort((a,b)=>String(a).localeCompare(String(b),'it',{numeric:true}));
    const preferred=new Map(rooms.map((room,i)=>[room,i%Math.max(1,g.laneCount)]));
    for(const date of dates) {
      const items=g.items.filter(s=>s.date===date).sort((a,b)=>(a.range.start||a.start).localeCompare(b.range.start||b.start)||String(a.room).localeCompare(String(b.room),'it',{numeric:true})||String(a.id).localeCompare(String(b.id)));
      const ends=Array(g.laneCount).fill(-Infinity),lanes=[];
      for(const item of items) {
        const minutes=t=>Number(t.slice(0,2))*60+Number(t.slice(3,5));
        const start=item.range.error?0:minutes(item.range.start),end=item.range.error?Infinity:minutes(item.range.end);
        const wanted=preferred.get(item.room);
        let lane=ends[wanted]<=start?wanted:ends.findIndex(t=>t<=start);
        if(lane<0)lane=ends.length;
        ends[lane]=end;item.lane=lane;(lanes[lane]||=[]).push(item);
      }
      g.days.set(date,lanes);
    }
    g.weeks=new Set(g.items.map(s=>Math.floor(dates.indexOf(s.date)/7))).size;
    g.nonExecuted=g.items.filter(isNotExecutedShift).length;
    g.double=g.items.filter(s=>s.isDoubleStation).length;
    g.provisional=g.items.filter(s=>s.status==='provvisorio').length;
    g.outside=g.items.filter(s=>s.date.slice(0,7)!==month).length;
    // Canonical snapshot: physical room/staff identity is deliberately not a metric.
    g.signature=JSON.stringify(g.items.map(s=>[s.id,s.date,s.range,s.production,s.film,s.workType,s.isVariable,s.isDoubleStation,s.isNotExecuted,s.status,s.color]).sort((a,b)=>String(a[0]).localeCompare(String(b[0]))));
  }
  return [...groups.values()].sort((a,b)=>Number(a.production.trim().toUpperCase()==='RAI')-Number(b.production.trim().toUpperCase()==='RAI')||a.production.localeCompare(b.production,'it')||a.program.localeCompare(b.program,'it'));
}
(()=>{
 const monthSelect=document.getElementById('consuntiviMonthSelect'), yearSelect=document.getElementById('consuntiviYearSelect'), programSelect=document.getElementById('consuntiviProgramSelect'), list=document.getElementById('consuntiviList');
 let approvals=[],ready=false,busy=false,request=0;
 const now=planningMonthForDate(new Date());
 let selectedMonth=`${now.getFullYear()}-${String(now.getMonth()+1).padStart(2,'0')}`;
 const visible=()=>document.getElementById('consuntiviView').classList.contains('active');
 const short=t=>String(t||'').replace(/:00$/,'').replace(/^0(?=\d)/,'');
 function controls(){
   const year=Number(selectedMonth.slice(0,4));
   const years=[year,now.getFullYear(),...shifts.map(s=>Number(s.date?.slice(0,4))).filter(Number.isFinite)];
   const lo=Math.min(...years)-1, hi=Math.max(...years)+1;
   yearSelect.innerHTML=Array.from({length:hi-lo+1},(_,i)=>`<option value="${lo+i}">${lo+i}</option>`).join('');
   yearSelect.value=String(year);monthSelect.value=selectedMonth.slice(5);
 }
 function card(s){
   const ne=isNotExecutedShift(s), provisional=s.status==='provvisorio';
   const emphasized=['GRAFICA','COLOR','SOUND'].includes(String(s.workType||'').trim().toUpperCase());
   const rgb=(FILM_COLORS[paletteKey(s.color)]||FILM_COLORS.blue).rgb;
   return `<article class="cons-card ${emphasized?'cons-emphasized':''} ${ne?'cons-ne':''} ${provisional?'cons-provisional':''}" style="--cons-rgb:${rgb}" title="${escapeHtml(s.range.error||planningCardNote(s))}"><span>${escapeHtml(s.workType||'EDIT')}</span>${s.isVariable?'<b>VARIABILE</b>':''}${s.isDoubleStation?'<b class="cons-dp">DP</b>':''}${ne?'<b class="cons-ne-label">NON<br>ESEGUITO</b>':''}${provisional?'<small title="Provvisorio">PROVV.</small>':''}${s.range.error?'<b>ORARIO DA VERIFICARE</b>':''}</article>`;
 }
 function render(){
   if(!visible())return;
   controls();const groups=consuntiviModel(shifts,variations,selectedMonth),old=programSelect.value;
   programSelect.innerHTML='<option value="">Tutti i programmi</option>'+groups.map(g=>`<option value="${escapeHtml(g.key)}">${escapeHtml(g.program||'Senza programma')} · ${escapeHtml(g.production)}</option>`).join('');
   programSelect.value=groups.some(g=>g.key===old)?old:'';
   const shown=groups.filter(g=>!programSelect.value||g.key===programSelect.value);
   list.innerHTML=(!ready?'<p class="cons-notice">Approvazioni non disponibili: verificare la connessione e applicare lo script 007_consuntivi.sql.</p>':'')+(shown.length?shown.map(g=>{
     const a=approvals.find(a=>a.month===selectedMonth&&a.production===g.production&&a.program===g.program);
     const approved=a&&!a.invalidated_at&&a.signature===g.signature;
     const status=approved?'Approvato':a?'Modificato dopo l’approvazione · Da riconfermare':'Da approvare';
     return `<section class="cons-program"><header class="cons-program-heading"><div><h2>${escapeHtml(g.program||'Senza programma')}</h2><span>${escapeHtml(g.production)}</span></div><div class="cons-approval ${approved?'approved':''}"><strong>${status}</strong>${a?`<small>${escapeHtml(a.approved_by)} · ${new Date(a.approved_at).toLocaleString('it-IT')}</small>`:''}<button type="button" class="primary-btn" data-cons-approve="${escapeHtml(g.key)}" ${!ready||busy||approved||g.errors?'disabled':''}>${approved?'Confermato':a?'Riconferma consuntivo':'Conferma consuntivo'}</button>${a?`<button type="button" class="cons-revoke" data-cons-revoke="${escapeHtml(g.key)}" ${busy?'disabled':''}>Annulla approvazione</button>`:''}</div></header>
     <div class="cons-scroll" tabindex="0" aria-label="Consuntivo mensile ${escapeHtml(g.program)}"><table class="cons-table" style="--days:${g.dates.length}"><thead><tr>${g.dates.filter((_,i)=>i%7===0).map((d,i)=>`<th colspan="7" class="cons-week">${d.slice(8)} ${new Date(d+'T12:00:00').toLocaleString('it-IT',{month:'short'})} – ${g.dates[i*7+6].slice(8)} ${new Date(g.dates[i*7+6]+'T12:00:00').toLocaleString('it-IT',{month:'short'})}</th>`).join('')}</tr><tr>${g.dates.map((d,i)=>`<th class="${i%7===0?'week-start ':''}${i%7>=5?'weekend':''}">${['LU','MA','ME','GI','VE','SA','DO'][i%7]}<strong>${d.slice(8)}</strong>${d.slice(0,7)!==selectedMonth?`<small>${new Date(d+'T12:00:00').toLocaleString('it-IT',{month:'short'})}</small>`:''}</th>`).join('')}</tr></thead><tbody>${Array.from({length:g.laneCount},(_,lane)=>`<tr>${g.dates.map((date,i)=>`<td class="${i%7===0?'week-start ':''}${i%7>=5?'weekend':''}">${(g.days.get(date)[lane]||[]).map(card).join('')}</td>`).join('')}</tr>`).join('')}</tbody></table></div>
     <footer class="cons-totals"><h3>TOTALI DEL MESE</h3><div><strong>${g.items.length}</strong> turni</div><div><strong>${schemaHours(g.minutes)}</strong> ore${g.errors?' (parziali)':''}</div><div><strong>${g.weeks}</strong> settimane</div><div><strong>${g.laneCount}</strong> massimo sale contemporanee</div><div><strong>${g.double}</strong> turni con doppia postazione</div><p>Inclusi ${g.nonExecuted} non eseguiti · ${g.provisional} provvisori${g.outside?` · ${g.outside} turni di altri mesi (${[...new Set(g.items.filter(s=>s.date.slice(0,7)!==selectedMonth).map(s=>s.date.slice(0,7)))].map(m=>`${g.items.filter(s=>s.date.slice(0,7)===m).length} di ${new Date(m+'-01T12:00:00').toLocaleString('it-IT',{month:'long',year:'numeric'})}`).join(', ')})`:''}</p></footer>${g.errors?'<p class="cons-notice">Correggere gli orari segnalati prima di confermare.</p>':''}</section>`;
   }).join(''):'<p class="cons-empty">Nessun turno in questo mese.</p>')+'<p class="cons-legend">DP = doppia postazione: una sala, due postazioni. / = non eseguito, incluso nei totali. Le sale contemporanee includono i turni fatturabili non eseguiti. Le variazioni seguono data e orario ufficiali; i provvisori restano riconoscibili. Le ore non sono raddoppiate dalla doppia postazione.</p>';
 }
 async function refresh(){
   if(!visible())return;
   const seq=++request;
   if(!db){ready=false;render();return;}
   const r=await db.from('consuntivo_approvals').select('*').eq('month',selectedMonth);
   if(seq!==request)return;ready=!r.error;approvals=r.data||[];render();
 }
 window.refreshConsuntivi=refresh;
 window.openConsuntivi=()=>{render();refresh();};
 for(const el of [monthSelect,yearSelect])el.addEventListener('change',()=>{selectedMonth=`${yearSelect.value}-${monthSelect.value}`;approvals=[];ready=false;render();refresh();});
 programSelect.addEventListener('change',render);
 list.addEventListener('click',async e=>{
   const revoke=e.target.closest('[data-cons-revoke]');
   if(revoke&&!busy) {
     const group=consuntiviModel(shifts,variations,selectedMonth).find(g=>g.key===revoke.dataset.consRevoke);
     const approval=group&&approvals.find(a=>a.month===selectedMonth&&a.production===group.production&&a.program===group.program);
     if(!approval||!db||!confirm('Annullare l’approvazione di questo consuntivo? I turni non saranno modificati.'))return;
     busy=true;render();
     try {
       const {error}=await db.rpc('revoke_consuntivo',{p_month:approval.month,p_production:approval.production,p_program:approval.program,p_approved_at:approval.approved_at});
       if(error)throw error;
       showToast('Approvazione annullata.');await refresh();
     }catch(error){showToast(`Annullamento non salvato: ${error.message}`);await refresh();}
     finally{busy=false;render();}return;
   }
   const button=e.target.closest('[data-cons-approve]');if(!button||busy)return;
   const g=consuntiviModel(shifts,variations,selectedMonth).find(g=>g.key===button.dataset.consApprove);
   if(!g||!db||!activeProfile||!ready||g.errors)return;
   if(pendingShiftWrites||unsavedShiftOverrides.size){showToast('Attendi il salvataggio dei turni prima di confermare.');return;}
   if(!confirm(`Confermare ${g.program} · ${selectedMonth}?\n${g.items.length} turni, ${schemaHours(g.minutes)} ore, inclusi ${g.nonExecuted} non eseguiti.\nL’approvazione sarà visibile a tutti con il tuo nome.`))return;
   busy=true;render();
   try {
     const raw=window.consuntiviRawSnapshot;
     if(!raw)throw new Error('Ricarica i dati prima di confermare.');
     const snapshot=consuntiviMonthSnapshot(raw,g.dates);
     const {error}=await db.rpc('approve_consuntivo_month',{p_month:selectedMonth,p_production:g.production,p_program:g.program,p_profile_id:String(activeProfile.id),p_signature:g.signature,p_dependencies:[...g.dependencies],p_expected_shifts:snapshot.shifts,p_expected_variations:snapshot.variations});
     if(error)throw error;
     showToast('Consuntivo approvato.');await refresh();
   }catch(error){showToast(`Approvazione non salvata: ${error.code==='57014'?'tempo scaduto. Verifica lo stato e riprova.':error.message}`);await loadSupabaseData();}
   finally{busy=false;render();}
 });
 // Refetch on returning to the app; do not rely solely on a live channel.
 document.addEventListener('visibilitychange',()=>{if(!document.hidden&&visible())loadSupabaseData().then(refresh);});
})();
