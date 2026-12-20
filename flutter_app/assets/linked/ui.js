
'use strict';
const $=s=>document.querySelector(s);
const paths={
 download:'M12 3v12m-5-5 5 5 5-5M4 16v4h16v-4',
 bookmark:'M6 4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v17l-6-4-6 4Z',
 book:'M12 6Q7 3 2 5v15q5-2 10 1 5-3 10-1V5q-5-2-10 1v15',
 cal:'M5 5h14q2 0 2 2v12q0 2-2 2H5q-2 0-2-2V7q0-2 2-2ZM7 3v4m10-4v4M3 10h18M8 14h1m3 0h1m3 0h1M8 17h1m3 0h1',
 year:'M4 3h16a1 1 0 011 1v16a1 1 0 01-1 1H4a1 1 0 01-1-1V4a1 1 0 011-1ZM3 9h18M9 9v12m6-12v12M3 15h18',
 person:'M16 8a4 4 0 11-8 0 4 4 0 018 0ZM4 21a8 7 0 0116 0',
 moon:'M20.7 14A9 9 0 0110 3.3 9 9 0 1020.7 14Z',
 up:'m6 15 6-6 6 6',down:'m6 9 6 6 6-6',left:'m15 6-6 6 6 6',right:'m9 6 6 6-6 6',
 link:'m10 13 4-4M9 7l2-2a5 5 0 117 7l-2 2m-1 3-2 2a5 5 0 11-7-7l2-2',
 plus:'M5 12h14M12 5v14',x:'M6 6l12 12M6 18 18 6',tick:'m5 12 4 4L19 6',
 check:'M21 12a9 9 0 11-6-8.5M8 11l4 4L21 5',
 eye:'M2 12q10-15 20 0-10 15-20 0ZM15 12a3 3 0 11-6 0 3 3 0 016 0',
 hide:'M2 2l20 20M9 5q7-2 13 7l-3 4M5 7l-3 5q6 9 14 6m-6-8q-2 5 4 4',
 pen:'M14 6l4 4M4 16 17 3a1.5 1.5 0 012 0l2 2q1 1 0 2L8 20l-5 1Z',
 edit:'M13 5H5Q3 5 3 7v12q0 2 2 2h12q2 0 2-2v-7M9 15l1-4 9-9 3 3-9 9Z',
 target:'M20.8 10a9 9 0 11-7-7M17 12a5 5 0 11-5-5m0 5 5-5v-3l3-2v3h3l-3 3h-3',
 box:'M2 7l10-5 10 5v10l-10 5-10-5ZM2 7l10 5 10-5m-10 5v10M7 4.5l10 5v4',
 bulb:'M9 18q0-2-2-4a7 7 0 1110 0q-2 2-2 4ZM10 21h4m-2-4v-5l2-2m-2 2-2-2',
 type:'M4 6V4h16v2m-8-2v16m-4 0h8',
 sun:'M17 12a5 5 0 11-10 0 5 5 0 0110 0M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5m11 11L19 19M5 19l1.5-1.5m11-11L19 5',
 math:'M4 7h6M7 4v6m7-3h6M4 15l5 5m0-5-5 5m10-4h6m-6 3h6',
 talk:'M21 11a9 8 0 01-12 7.6L3 21l1.5-5A9 8 0 1121 11ZM8 11h.2m3.8 0h.2m3.8 0h.2',
 undo:'M3 10a9 9 0 119 11 9 9 0 01-7-3M3 4v6h6',
 home:'M3 10l9-8 9 8v11h-6v-7H9v7H3Z',
 list:'M3 6l2 2 3-4m3 2h10M3 12l2 2 3-4m3 2h10M3 18l2 2 3-4m3 2h10',
 star:'m12 2 3 7 7 1-5 5 1 7-6-4-6 4 1-7-5-5 7-1Z',
 note:'M4 3h16v13l-5 5H4ZM15 21v-6h5M8 8h8m-8 4h5',
 tune:'M3 6h5m4 0h9M8 4h4v4H8ZM3 17h10m4 0h4m-8-2h4v4h-4Z',
 trash:'M3 6h18m-12 0V3h6v3M5 6l1 15h12l1-15m-9 4v7m4-7v7',
 search:'M17 10a7 7 0 11-14 0 7 7 0 0114 0Zm-1 6 5 5',
 clock:'M21 12a9 9 0 11-18 0 9 9 0 0118 0Zm-9-5v5l3 2',
 print:'M6 9V3h12v6M6 17H3V9h18v8h-3M6 14h12v7H6Zm10-3h1',
 warn:'M12 3 1.5 21h21ZM12 9v5m0 3v.1',
 cap:'M2 9l10-5 10 5-10 5ZM6 12v5q6 5 12 0v-5m4-2v7',
 pin:'M20 10q0 5-8 12-8-7-8-12a8 8 0 0116 0ZM15 10a3 3 0 11-6 0 3 3 0 016 0',
 more:'M5 12h.1m6.9 0h.1m6.9 0h.1',
 arrow:'M21 12H3m7-7-7 7 7 7',
};
const ic=(n,size=20)=>`<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="${n==='more'?4:1.85}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${paths[n]}"/></svg>`;
const esc=s=>String(s??'').replace(/[&<>"']/g,x=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[x]));
const btn=(act,icon,label='',cls='',title='',extra='')=>`<button type="button" class="${cls}" data-a="${esc(act)}" ${title?`title="${esc(title)}" aria-label="${esc(title)}"`:''} ${extra}>${icon?ic(icon):''}${label}</button>`;
const ib=(act,icon,title,extra='',cls='')=>btn(act,icon,'','ib '+cls,title,extra);
const badge=(icon,tone='green')=>`<span class="badge ${tone}">${ic(icon,21)}</span>`;
const pick=(values,current)=>Object.entries(values).map(([v,t])=>`<option value="${esc(v)}" ${String(current)===v?'selected':''}>${esc(t)}</option>`).join('');
const options=(items,current)=>pick(Object.fromEntries(items.map(v=>[v,v])),current);
const hint=(s,icon='warn')=>`<div class="hint">${ic(icon,18)}<span>${s}</span></div>`;
const stitle=(title,icon,extra='')=>`<div class="between"><h2>${ic(icon,22)}${title}</h2>${extra}</div>`;
const gradeTitle=g=>'الصف '+grades[g]+' الابتدائي';
const refTitle=l=>(l.kind==='درس'?'الدرس '+ar(l.lesson):l.kind)+(l.book?' · ص '+ar(l.book)+(lastPage(l)!==l.book?' – '+ar(lastPage(l)):''):'');
const storeKey='khattati.linked.v2';
let topicIndex,bookmarksOnly=false;
let catalog,content,figures,host,art,db,plan,lessons,lesson,table,rows,first,second;
let page='day',tab=1,manage=false,month,selected,filter='all',search='',chapter='',calendarFilter='month',pending=null,dialogAction=null,canSave=true,toastId;
const modal=$('#sheet');
const preview=()=>!host;
const currentDay=()=>db.ref||nowIQ();
const grade=()=>db.grade;
const config=()=>plan.config;
const isLate=r=>!r.taught&&r.day&&r.day<currentDay();
const statusText=r=>plan.demoKeys?.includes(r.key)?'إنجاز تجريبي':r.taught?'تمّ التدريس':!r.day?'غير مجدولة':isLate(r)?'متأخرة':r.day===currentDay()?'اليوم':'مجدولة';
const stateChip=r=>`<span class="chip ${r.taught?'green':!r.day||isLate(r)?'orange':r.day===currentDay()?'blue':'gray'}">${statusText(r)}</span>`;
const countDone=l=>[1,2].filter(i=>plan.done[l.id+'-'+i]).length;
const rowFor=(l,i)=>table.byKey[l.id+'-'+i];
const showToast=s=>{const t=$('#toast');t.textContent=s;t.className='show';clearTimeout(toastId);toastId=setTimeout(()=>t.className='',3200)};
function save(s=''){
  plan.session=tab;
  try{
    const state=JSON.stringify(db);
    if(host){
      if(!window.Khattati.save(state))throw new Error('SQLite write failed');
    }else localStorage.setItem(storeKey,state);
    canSave=true;
  }
  catch{canSave=false;s='التخزين المحلي غير متاح. التعديلات باقية حتى إغلاق الملف.'}
  if(s)showToast(s);
}
function initPlan(g) {
  const c=basePlan(preview(),g);
  const start=catalog.find(l=>l.grade===g).id;
  const p={config:c,lesson:start,done:{},edits:{},last:null};
  if(preview()&&g===6){
    const sample=schedule(catalog.filter(l=>l.grade===6),c,{});
    p.demoKeys=sample.rows.slice(0,6).map(r=>r.key);
    for(const key of p.demoKeys)p.done[key]=sample.byKey[key].day;
  }
  return p;
}
function refresh(reset=false){
  if(lessons?.[0]?.grade!==grade()){
    lessons=catalog.filter(l=>l.grade===grade());
    topicIndex=indexTopics(lessons);
  }
  plan=db.plans[grade()]??=initPlan(grade());
  plan.bookmarks??=[];
  lesson=lessons.find(l=>l.id===plan.lesson)||lessons[0];
  table=schedule(lessons,config(),plan.done);
  first=rowFor(lesson,1);second=rowFor(lesson,2);
  rows=lessonParts(lesson);
  if(reset||!month){
    selected=(tab===2?second.day:first.day)||config().start;
    month=selected.slice(0,7);
  }
}
function incoming(){
  const a=host?.annual;
  if(!a||a.grade!==grade()||!a.start||!a.end||!a.days.length||a.end<a.start||+date(a.end)-date(a.start)>370*86400000)return;
  return {...config(),start:a.start,end:a.end,days:[...a.days],sample:false,limits:{},events:a.breaks.filter(e=>e.start&&e.end&&e.start<=e.end).map((e,i)=>({...e,name:e.name||'استثناء من الخطة',id:'import'+i,type:e.type||'other'}))};
}
async function boot(){
  if(window.BUNDLE)({catalog,content,figures,art,papers}=window.BUNDLE);
  else {
    const read=path=>fetch(path).then(r=>r.json());
    [catalog,content,host,papers]=await Promise.all(['../catalog.json',"lessons.json",'/context.json','papers.json'].map(read));
    art='../planner.webp';figures={};
  }
  let old='';
  try{old=localStorage.getItem(storeKey)||''}catch{}
  if(host){
    const stored=window.Khattati.restore(old);
    if(stored==='error'||stored==null)throw new Error('Could not load plans');
    if(stored)db=JSON.parse(stored);
  }else if(old){try{db=JSON.parse(old)}catch{}}

  if(!db)db={grade:6,teacher:'',group:'',school:'',dark:false,plans:{},ref:preview()?'2026-10-05':''};
  if(host){
    page=host.page;
    db.grade=host.grade;
    db.dark=host.dark;
    if(host.teacher)db.teacher=host.teacher;
    if(host.group)db.group=host.group;
  }
  db.dailyPaper??=host?.dailyPaper||'jade';
  db.annualPaper??=host?.annual?.paperStyle||'river';
  const firstOpen=!db.plans[grade()];
  tab=db.plans[grade()]?.session??1;
  refresh(true);
  if(host){
    if(host.lesson&&lessons.some(l=>l.id===host.lesson)){
      if(firstOpen||plan.hostLesson!==host.lesson){plan.lesson=host.lesson;tab=1}
      plan.hostLesson=host.lesson;
    }
    if(firstOpen&&incoming())plan.config=incoming();
    refresh(true);
  }
  save();render();
  if(host&&firstOpen&&table.missing)settings();
}
function popup(title,body,footer='',action=null,wide=false){
  dialogAction=action;
  modal.className=wide?'wide':'';
  modal.innerHTML=`<form id="form"><div class="between bar"><h2 id="dialog-title">${title}</h2>${ib('close','x','إغلاق')}</div><div class="inside">${body}</div>${footer?`<div class="bar feet">${footer}</div>`:''}</form>`;
  if(!modal.open)modal.showModal();
  $('.inside').scrollTop=0;
  $('#form').onsubmit=e=>{e.preventDefault();if(dialogAction)dialogAction(new FormData(e.target))};
}
const submit=(s='حفظ',other='',cls='primary')=>`<button class="${cls}" type="submit">${ic('tick')}${s}</button>${other||btn('close','','إلغاء','outline')}`;
function close(){modal.close();dialogAction=null;pending=null}
function error(s){const el=$('.inside');el.querySelector('.err')?.remove();el.insertAdjacentHTML('afterbegin',`<div class="err">${hint(esc(s))}</div>`);el.scrollTop=0}
function confirmed(title,explain,yes,call){
  popup(title,`<p>${explain}</p>`,submit(yes,'','danger'),()=>{close();call()});
}
const logo=`<svg viewBox="0 0 44 44" class="logo" aria-hidden="true"><rect width="44" height="44" rx="13" fill="#fff"/><path fill="#08786c" d="M10 13a5 5 0 015-5h16q3 0 3 3v21q0 3-3 3H15q-5 0-5-5Z"/><path d="M16 15h12m-12 5h7m-7 9h13" stroke="#fff" stroke-width="3" stroke-linecap="round"/><path d="M23 27h6v11l-3-2-3 2Z" fill="#ffb743"/></svg>`;
const planTabs=[
  ['day','الخطة اليومية',
    'M12 6C9.5 4.5 6 4 2 5v14c4-1 7.5-.5 10 1 2.5-1.5 6-2 10-1V5c-4-1-7.5-.5-10 1Zm0 0v14M5.5 9l3 .4m-3 3 3 .4',
    'M15.5 4.9v8l2-1.6 2 1.6V4.6Z'],
  ['annual','الخطة السنوية',
    'M6 3h13a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2ZM2 7h4m-4 5h4m-4 5h4m7-9h4m-4 4h4m-4 4h4',
    'M9 7h2v2H9Zm0 4h2v2H9Zm0 4h2v2H9Z'],
  ['calendar','التقويم العراقي',
    'M5 5h14a2.5 2.5 0 0 1 2.5 2.5v11A2.5 2.5 0 0 1 19 21H5a2.5 2.5 0 0 1-2.5-2.5v-11A2.5 2.5 0 0 1 5 5ZM7 2v5m10-5v5M3 10h18',
    'm8 15 1.5-1.5 2 2 3.5-3.5 1.5 1.5-5 5Z']
];
function planNavigation(){
  const tabs=planTabs.map(([id,label,shape,detail])=>{
    const icon=`<svg class="tabIcon" viewBox="0 0 24 24" aria-hidden="true">
      <path d="${shape}" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round" fill="none"/>
      <path d="${detail}" fill="var(--detail)"/>
    </svg>`;
    return btn('nav:'+id,'',icon+'<span>'+label+'</span>','','',page===id?'aria-current="page"':'');
  });
  return `<nav aria-label="الخطط والتقويم">${tabs.join('')}</nav>`;
}
function pdfControls(){
  const verb=host?'حفظ':'تحميل';
  return `<div class="pdfControls">
    ${btn('pdf:day','download',verb+' اليومية <bdi>PDF</bdi>','pdfDay','', 'aria-label="'+verb+' الخطة اليومية PDF"')}
    ${btn('pdf:annual','download',verb+' السنوية <bdi>PDF</bdi>','pdfAnnual','', 'aria-label="'+verb+' الخطة السنوية PDF"')}
  </div>`;
}
function render(top=false){
  const focused=$('#head button:focus-visible')?.dataset.a;
  document.body.classList.toggle('dark',db.dark);
  $('#head').innerHTML=`<div class="frame navbar">
    <div class="brand">${host?ib('exit','right','العودة إلى خطتي'):''}${logo}خطتي</div>
    ${planNavigation()}
    <div class="actions">${ib('theme',db.dark?'sun':'moon',db.dark?'الوضع الفاتح':'الوضع الداكن')}${btn('profile','person',`<span>${esc(db.teacher||'بيانات المعلّم')}</span>${ic('down',15)}`,'outline')}</div>
  </div>`;
  $('#view').innerHTML=`<div class="frame">${pdfControls()}${!canSave?hint('التخزين معطّل في هذا المتصفح. ستبقى التعديلات حتى إغلاق المعاينة فقط.') :''}${page==='day'?daily():page==='annual'?annual():calendarPage()}</div>`;
  if(focused)$(`#head [data-a="${focused}"]`)?.focus({preventScroll:true});
  placeTimes();
  if(top)window.scrollTo(0,0);
}
function placeTimes(){
  const times=$('.daily .times'),slot=$('.daily .slot'),aside=$('.daily aside');
  if(!times)return;
  if(matchMedia('(max-width:860px)').matches)slot.append(times);
  else if(times.parentElement!==aside)aside.prepend(times);
}
window.addEventListener('resize',placeTimes);
function go(p){
  close();page=p;manage=false;
  if(p==='calendar'){selected=(tab===2?second:first).day||config().start;month=selected.slice(0,7);calendarFilter='month'}
  render(true);
}
function openLesson(id,s=1){
  plan.lesson=id;tab=+s;refresh(true);save();go('day');
}
const progress=()=>{
  const done=table.rows.filter(r=>r.taught).length;
  const pct=Math.round(done*100/table.rows.length);
  return `<div class="progress"><div class="between"><strong>إنجاز المنهج</strong><b>${ar(pct)}٪</b></div><div class="track"><i style="width:${pct}%"></i></div>
  <div class="between"><small>${ar(done)} من ${ar(table.rows.length)} حصة</small>${btn('nav:annual','','الخطة السنوية '+ic('left',15),'link')}</div></div>`;
};
const bookmarkTitle=l=>(plan.bookmarks.includes(l.id)?'إزالة من المحفوظات':'حفظ الدرس')+' · '+l.title;
function bookmarkButton(l,hero=false){
  const marked=plan.bookmarks.includes(l.id);
  const title=bookmarkTitle(l);
  return ib('bookmark:'+l.id,'bookmark',title,`aria-pressed="${marked}"`,'bookmark'+(hero?' glass':''));
}
function hero(){
  const idx=lessons.indexOf(lesson);
  return `<div class="lessonCover"><section class="hero">
    <img src="${art}" alt=""><div class="heroText">
    ${btn('pick','cap',`الرياضيات <i>•</i> الصف ${grades[grade()]}<span class="primarySchool">الابتدائي</span> ${ic('down',15)}`,'grade')}
    <h1>${esc(lesson.title)}</h1>
    <div class="details">${esc(lesson.chapterName)} <i>•</i> <span>${refTitle(lesson)}</span></div>
    <div class="actions">${btn('pick','search','تغيير الدرس','findLesson')}${bookmarkButton(lesson,true)}
    ${ib('step:-1','right','الموضوع السابق',idx===0?'disabled':'','glass')}${ib('step:1','left','الموضوع التالي',idx===lessons.length-1?'disabled':'','glass')}</div>
    </div></section>${focusBar()}</div>`;
}
function focusBar(){
  const ref=currentDay(),r=focusSession(table,ref);
  const label=r?.day===ref?(db.ref?'حصة المتابعة':'حصة اليوم'):r?.day>ref?'الحصة القادمة':'حصة متأخرة';
  const info=r
    ? btn('lesson:'+r.l.id+':'+r.i,'',`<span class="dateLeaf"><b>${ar(+r.day.slice(-2))}</b>${months[+r.day.slice(5,7)-1]}</span>
      <span><small>${label} · ${sessionTitle(r.i)}</small><strong>${esc(r.l.title)}</strong></span>`,'jumpLesson')
    : btn('nav:annual',table.missing?'warn':'check',table.missing?'راجع الحصص غير المجدولة':'اكتمل تدريس المنهج','jumpLesson');
  return `<div class="focusBar">${info}${btn('week:'+(r?.day||ref),'cal','أسبوعي','weekOpen')}</div>`;
}
function showWeek(anchor){
  const w=teachingWeek(table,config(),anchor),ref=currentDay();
  const start=w.days[0].day,end=w.days.at(-1).day;
  const chosen=(tab===2?second:first).day;
  const total=w.days.filter(d=>d.row).length;
  const complete=w.days.filter(d=>d.row?.taught).length;
  const entries=w.days.map(({day,row,events,spare})=>{
    const label=row?row.l.title:events.map(e=>e.name).join('، ')||
      (spare?'يوم احتياط':config().days.includes(wd(day))?'لا توجد حصة':'خارج أيام التدريس');
    const hint=row?sessionTitle(row.i):'عرض في التقويم';
    const tag=day===ref?(db.ref?'المتابعة':'اليوم'):day===chosen?'المحددة':'';
    const stamp=row?.taught?ic('check',20):events.length?ic('cal',18):ic('left',18);
    return btn(row?'lesson:'+row.l.id+':'+row.i:'date:'+day,'',
      `<span class="weekDay">${weekdays[wd(day)]}<b>${ar(+day.slice(-2))}</b></span>
      <span class="weekText"><strong>${esc(label)}</strong><small>${hint}${row?.taught?' · '+statusText(row):row&&isLate(row)?' · متأخرة':''}</small></span>
      ${tag?`<span class="chip green">${tag}</span>`:''}${stamp}`,
      'weekRow'+(tag?' inFocus':'')+(row?.taught?' taught':'')+(!row?' noClass':''));
  }).join('');
  popup('أسبوعي',`<div class="weekNav">
    ${ib('week:'+w.previous,'right','الأسبوع السابق',w.previous?'':'disabled','outline')}
    <strong aria-live="polite">${fmt(start)} – ${fmt(end,true)}</strong>
    ${ib('week:'+w.next,'left','الأسبوع التالي',w.next?'':'disabled','outline')}</div>
    <div class="weekSummary"><span>الحصص المنجزة</span><b>${ar(complete)} من ${ar(total)}</b>
    <div class="track"><i style="width:${total?100*complete/total:0}%"></i></div></div>
    <div class="weekRows">${entries}</div>`,
    btn('week:'+ref,'clock',db.ref?'أسبوع المتابعة':'هذا الأسبوع','outline')+
    (chosen?btn('week:'+chosen,'book','أسبوع الدرس','outline'):''));
}
function timetable(){
  return `<section class="card times">${stitle('مواعيد الدرس','cal',btn('nav:annual','link','مرتبط بالسنوية','chip green'))}
  ${btn('settings','clock','بداية الدوام <b>'+full(config().start)+'</b>'+ic('pen',16),'startDate')}
  <div class="sessionList">${[first,second].map(r=>`<div class="session ${tab===r.i?'on':''}">
    <button class="time" aria-pressed="${tab===r.i}" data-a="session:${r.i}"><span class="num ${r.taught?'completed':''}">${r.taught?ic('tick',18):ar(r.i)}</span><span><b>${sessionTitle(r.i)}</b><small>${r.day?weekdays[wd(r.day)]+'، '+fmt(r.day):'غير مجدولة'}</small></span></button>
    ${ib('when:'+r.key,'more','خيارات '+sessionTitle(r.i))}
  </div>`).join('')}</div>
  ${progress()}</section>`;
}
const figure=r=>r.figure?`<img class="figure" src="${figures[r.figure]||'../talk/'+r.figure+'.webp'}" alt="رسم سؤال أتحدّث">`:'';
function entry(r){
  const idx=rows.filter(x=>x.s===r.s).indexOf(r);
  return `<div class="entry ${r.hidden?'muted':''}" id="p-${r.id}">
  ${badge(r.icon,r.tone)}
  <div class="text"><h3>${esc(r.title)}${r.hidden?'<small>مخفية</small>':''}</h3>
  ${manage?'':`<p>${esc(r.text||'…')}</p>${figure(r)}`}</div>
  <div class="actions">${manage?`${ib('up:'+r.id,'up','رفع الفقرة',idx===0?'disabled':'')}${ib('down:'+r.id,'down','خفض الفقرة',idx===rows.filter(x=>x.s===r.s).length-1?'disabled':'')}${ib('hide:'+r.id,r.hidden?'hide':'eye',r.hidden?'إظهار الفقرة':'إخفاء الفقرة')}`:''}
  ${ib('edit:'+r.id,'pen','تعديل '+r.title)}</div></div>`;
}
function paragraphs(i,printing=false){
  const items=rows.filter(r=>r.s===i&&(!r.hidden||(!printing&&manage)));
  const heading=i===1?'التدريس (الشرح والتفسير)':'التدريب';
  const phase=items.find(r=>i===2||['learn','example','check','talk','reteach','home'].includes(r.id));
  const session=items.find(r=>i===2||!['goal','idea','materials','words'].includes(r.id))||items[0];
  return items.map(r=>{
    const dateLabel=sessionTitle(i)+' · '+full(rowFor(lesson,i).day);
    const header=r===session?(printing?'<h2>'+dateLabel+'</h2>':!tab?'<div class="sectionHead">'+dateLabel+'</div>':''):'';
    const title=r===phase?'<h3 class="phase">'+heading+'</h3>':'';
    return header+title+(printing?`<div class="paragraph"><b>${esc(r.title)}</b><p>${esc(r.text||'…………………………………')}</p>${figure(r)}</div>`:entry(r));
  }).join('');
}
function daily(){
  const r=tab===2?second:first;
  const hidden=rows.filter(x=>x.hidden&&(!tab||x.s===tab)).length;
  return `<div class="columns daily"><div class="mainCol">${hero()}<div class="slot"></div>
    <section class="card editor">
    <div class="editorHead"><h2>${ic('edit',22)}محرّر الخطة اليومية</h2>
      <div class="paperActions">${btn('preview','eye','معاينة الدرس','outline')}${btn('course','print','طباعة الصف كاملًا','primary')}</div>
    </div>
    <div class="tabs between"><div>${[1,2,0].map(t=>btn('session:'+t,'',t?sessionTitle(t):'الكل',tab===t?'selected':'','',`aria-pressed="${tab===t}"`)).join('')}</div>
    ${btn('manage',manage?'tick':'tune',manage?'تمّ':'ترتيب الفقرات',manage?'link':'subtle')}</div>
    ${manage?`<div class="guide">استخدم السهمين لتغيير ترتيب الفقرات، والعين لإظهارها أو إخفائها. يمكنك نقل الفقرة إلى الحصة الأخرى عند تعديلها.</div>`:''}
    ${!tab?'':`<div class="lessonStatus">${btn('when:'+r.key,'clock',r.day?full(r.day):'غير مجدولة','link')} ${isLate(r)||plan.demoKeys?.includes(r.key)?stateChip(r):''} ${btn('done:'+r.key,r.taught?'check':'tick',r.taught?'تمّ التدريس':'تسجيل الإنجاز',r.taught?'link':'smallBtn','',''+(!r.day?'disabled':''))}</div>`}
    ${[1,2].filter(i=>!tab||tab===i).map(i=>paragraphs(i)||'<p class="empty">لا توجد فقرات ظاهرة هنا.</p>').join('')}
    ${hidden&&!manage?btn('manage','hide','فقرات مخفية · '+ar(hidden),'link'):''}
    <div class="tools">${btn('addPara','plus','إضافة فقرة','outline')}${btn('reset','undo','استعادة الأصل','subtle','',''+(plan.edits[lesson.id]?'':'disabled'))}<small>${canSave?'تُحفظ التعديلات على هذا الجهاز':''}</small></div>
    </section>
    </div><aside>${timetable()}${miniCalendar()}${table.rows.some(isLate)?lateBox():''}</aside>
  </div>`;
}


const gradeButton=()=>btn('grade','cap',gradeTitle(grade())+ic('down',16),'outline');
const toolbar=(t,side)=>`<div class="toolbar"><div><h1>${t}</h1><small>الرياضيات · ${ar(config().start.slice(0,4))} – ${ar(config().end.slice(0,4))} ${config().sample?' · مواعيد تجريبية':''}</small></div><div class="actions">${gradeButton()}${ib('settings','tune','إعدادات الدوام','','outline')}${side}</div></div>`;
const calendarHeader=()=>`<div class="between month"><div class="actions">${ib('month:-1','right','الشهر السابق',month<=config().start.slice(0,7)?'disabled':'')}<b>${monthTitle(month)}</b>${ib('month:1','left','الشهر التالي',month>=config().end.slice(0,7)?'disabled':'')}</div>${page==='day'?btn('nav:calendar','','فتح التقويم '+ic('left',16),'link'):btn('today','clock','اليوم','smallBtn')}</div>`;
function grid(small=false){
  const start=month+'-01',end=shift(shiftMonth(month,1)+'-01',-1);
  return `<div class="grid ${small?'mini':''}">${(small?['ح','ن','ث','ر','خ','ج','س']:weekdays).map(t=>`<span>${t}</span>`).join('')}${'<i></i>'.repeat(wd(start))}
  ${listDays(start,end).map(d=>{
    const r=table.byDay[d],e=table.blocked[d]?.[0];
    const disabled=!inRange(d,config().start,config().end);
    const cls=[d>table.end||!config().days.includes(wd(d))?'off':'',d===currentDay()?'today':'',r?.l.id===lesson.id&&small?'mine':'',!small&&d===selected?'chosen':'',e?'blocked '+(examKind(e)?'exam':e.type):'',r?.taught?'taught':''].join(' ');
    const text=e?.name||r?.l.title||(d>table.end?'انتهى التدريس':!config().days.includes(wd(d))?'لا توجد حصة':'متاح');
    return btn('date:'+d,'',`<b>${ar(+d.slice(-2))}</b>${small?'':`<small>${esc(text)}</small>`}`,cls,full(d)+' · '+text,disabled?'disabled':'');
  }).join('')}</div>`;
}
const legend=(sm=false)=>`<div class="legend">${(sm?[['mine','حصتا الدرس'],['official','عطلة'],['exam','امتحان'],['review','مراجعة']]:[['mine','اليوم المحدد'],['taught','منجزة'],['official','عطلة'],['exam','امتحان'],['review','مراجعة']]).map(([k,v])=>`<small><i class="${k}"></i>${v}</small>`).join('')}</div>`;
function miniCalendar(){
  return `<section class="card miniCard">${stitle('التقويم العراقي','cal',ib('event','plus','إضافة عطلة أو امتحان','','outline'))}${calendarHeader()}${grid(true)}${legend(true)}</section>`;
}
function lateBox(){
  const late=table.rows.filter(isLate);
  if(!late.length)return '';
  return `<section class="card warnCard">${stitle('حصص متأخرة','clock',`<b>${ar(late.length)}</b>`)}<p>تجاوزت هذه الحصص تاريخ المتابعة دون تسجيل تدريسها.</p>${btn('catchup','cal','اقتراح تعويض المتأخر','outline')}</section>`;
}
function lessonItem({l,number},simple){
  const n=countDone(l);
  return `<div class="lessonItem ${l.id===lesson.id?'current':''}"><div class="resultHead"><button type="button" data-a="lesson:${l.id}" class="rowTitle">
  <span class="num ${n===2?'completed':''}">${n===2?ic('tick',18):ar(number)}</span>
  <span><b>${esc(l.title)}</b><small>${esc(l.chapterName)} · ${refTitle(l)}</small></span></button>${bookmarkButton(l)}</div>
  ${simple?'':`<div class="dates">${[1,2].map(i=>rowFor(l,i)).map(r=>`<button data-a="when:${r.key}">${ic('cal',16)}<b>${ar(r.i)}</b> ${fmt(r.day)} ${stateChip(r)}</button>`).join('')}</div>`}</div>`;
}
function matches(){
  return findTopics(topicIndex,search).filter(({l})=>{
    if(chapter&&l.chapter!==+chapter||bookmarksOnly&&!plan.bookmarks.includes(l.id))return false;
    if(filter==='done')return countDone(l)===2;
    if(filter==='pending')return countDone(l)<2;
    if(filter==='late')return [1,2].some(i=>isLate(rowFor(l,i)));
    if(filter==='edited')return !!plan.edits[l.id];
    return true;
  });
}
function clearSearch(){
  chapter='';filter='all';search='';bookmarksOnly=false;
}
function results(simple){
  const list=matches(),emptySaved=bookmarksOnly&&!plan.bookmarks.length;
  const empty=emptySaved?'اضغط علامة الحفظ بجانب أي درس ليظهر هنا.':'جرّب كلمة من العنوان أو رقم صفحة الكتاب المسجّل.';
  const reset=search||chapter||filter!=='all'||bookmarksOnly;
  return `<div class="searchSummary"><small role="status" aria-atomic="true">النتائج · ${ar(list.length)} من ${ar(lessons.length)}</small>
    ${reset?btn('clearSearch','x','مسح التصفية','link'):''}</div>`+
    (list.map(t=>lessonItem(t,simple)).join('')||`<div class="noTopics">${ic(emptySaved?'bookmark':'search',30)}
    <strong>${emptySaved?'لا توجد دروس محفوظة لهذا الصف':'لا توجد موضوعات مطابقة'}</strong><small>${empty}</small></div>`);
}
function savedText(){
  return ic('bookmark',17)+'المحفوظة ('+ar(plan.bookmarks.length)+')';
}
function lookup(simple=false){
  const chapters=Object.fromEntries(lessons.map(l=>[l.chapter,l.chapterName]));
  return `<div class="fields search"><label>${ic('search',18)}<input aria-label="البحث في الموضوعات" type="search" id="query" placeholder="اسم الدرس أو رقم الصفحة…" value="${esc(search)}"></label>
    <select id="chapter" aria-label="الفصل"><option value="">جميع الفصول</option>${pick(chapters,chapter)}</select>
    ${simple?'':`<select id="filter" aria-label="حالة الدرس">${pick({all:'كل الحالات',pending:'غير مكتملة',done:'مكتملة',late:'متأخرة',edited:'معدّلة'},filter)}</select>`}
    ${btn('onlySaved','',savedText(),'outline onlySaved','',`aria-pressed="${bookmarksOnly}"`)}
  </div><div id="results" data-simple="${simple}">${results(simple)}</div>`;
}
const searchRoot=()=>modal.open?modal:$('#view');
function updateResults(){
  const root=searchRoot(),out=root.querySelector('#results');
  const saved=root.querySelector('.onlySaved');
  saved.innerHTML=savedText();
  saved.setAttribute('aria-pressed',String(bookmarksOnly));
  out.innerHTML=results(out.dataset.simple==='true');
}
function toggleBookmark(id){
  const marked=plan.bookmarks.includes(id);
  if(marked)plan.bookmarks=plan.bookmarks.filter(key=>key!==id);
  else plan.bookmarks.push(id);
  save();
  const title=bookmarkTitle(lessons.find(l=>l.id===id));
  document.querySelectorAll(`[data-a="bookmark:${id}"]`).forEach(el=>{
    el.setAttribute('aria-pressed',String(!marked));
    el.title=title;
    el.setAttribute('aria-label',title);
  });
  const saved=searchRoot().querySelector('.onlySaved');
  if(!saved)return;
  if(bookmarksOnly){updateResults();saved.focus({preventScroll:true})}
  else saved.innerHTML=savedText();
}
function info(){
  return `<section class="card info">${stitle('إعدادات الدوام','tune',ib('settings','pen','تعديل أيام الدوام'))}
    <p>${ic('pin',18)}${esc(config().province)} <span>·</span> ${ar(config().days.length)} أيام في الأسبوع</p>
    <p>${ic('cal',18)}${fmt(config().start)} – ${fmt(config().end,true)}</p>
    <p>${ic('clock',18)}تاريخ المتابعة ${fmt(currentDay(),true)}</p>
    ${config().sample?`<small>هذه مواعيد للتجربة. عدّلها حسب تقويم مدرستك.</small>`:''}
    ${btn('settings','','ضبط الجدول '+ic('left',15),'link')}</section>`;
}
function reviewRange(w){
  if(!w.days.length)return 'لا توجد أيام تدريس متاحة';
  const start=w.days[0],end=w.days.at(-1);
  if(start===end)return fmt(start);
  return (start.slice(0,7)===end.slice(0,7)?ar(+start.slice(-2)):fmt(start))+' – '+fmt(end);
}
function reviewCard(){
  return `<section class="card reviews">${stitle('أسبوع المراجعة قبل الامتحانات','cal')}
    <div>${Object.keys(examNames).map(kind=>{
      const w=table.reviews.find(r=>r.kind===kind);
      const title=reviewNames[kind];
      return `<div class="reviewItem">
        ${w?btn('date:'+(w.days[0]||[config().start,w.start].sort().at(-1)),'',`<span><b>${title}</b><small>${reviewRange(w)}</small></span>`,'reviewDate'):
          btn('addExam:'+kind,'',`<span><b>${title}</b><small>تحديد موعد الامتحان</small></span>`,'reviewDate')}
        ${ib(w?'event:'+w.id:'addExam:'+kind,w?'pen':'plus',(w?'تعديل موعد ':'تحديد موعد ')+examNames[kind])}
      </div>`;
    }).join('')}</div></section>`;
}
function annual(){
  const n=lessons.filter(l=>countDone(l)===2).length;
  const partial=lessons.filter(l=>countDone(l)===1).length;
  return `${toolbar('الخطة السنوية',ib('printYear','print','طباعة الخطة السنوية','','primary'))}
    <div class="columns"><div class="stack">
      <section class="stats">${[[lessons.length,'موضوعًا'],[n,'مكتملة'],[partial,'قيد التدريس'],[table.free,'أيام احتياط']].map(([v,t])=>`<div><strong>${ar(v)}</strong><small>${t}</small></div>`).join('')}</section>
      ${reviewCard()}
      ${table.missing?hint('حصص غير مجدولة · '+ar(table.missing)+'، راجع مواعيد الدوام والامتحانات أو أضف أيامًا.'):''}
      <section class="card">${stitle('توزيع الدروس','list',btn('nav:calendar','cal','التقويم','link'))}
      ${lookup()}</section></div>
      <div class="stack"><section class="card">${stitle('متابعة التدريس','target')}${progress()}
      ${btn('next','book','فتح أول حصة غير منجزة','outline full','',table.rows.every(r=>r.taught)?'disabled':'')}</section>
      ${lateBox()}${info()}${undoCard()}</div></div>`;
}
function undoCard(){
  return plan.last?`<section class="card">${stitle('آخر تعديل للجدول','undo')}<p>${esc(plan.last.label)}</p>${btn('revert','undo','مراجعة التراجع','link')}</section>`:'';
}
function eventsList(){
  const c=config();
  const ev=activeEvents(c).filter(e=>calendarFilter==='all'||e.start.slice(0,7)<=month&&e.end.slice(0,7)>=month).sort((a,b)=>a.start.localeCompare(b.start));
  return `<section class="card events">${stitle('العطل والامتحانات','cal',btn('event','plus','إضافة','link'))}
    <div class="seg">${btn('monthEvents','','هذا الشهر',calendarFilter==='month'?'selected':'')}${btn('allEvents','','العام الدراسي',calendarFilter==='all'?'selected':'')}</div>
    ${ev.map(e=>`<button class="event" data-a="event:${esc(e.id)}"><span class="eventDay ${examKind(e)?'exam':e.type}">${ar(+e.start.slice(-2))}<small>${months[+e.start.slice(5,7)-1]}</small></span>
    <span><b>${esc(e.name)}</b><small>${eventNames[examKind(e)||e.type]} ${e.province?'· '+esc(e.province):''}${e.demo?' · مثال':''}${e.estimated?' · تقديرية':''}</small>${e.start!==e.end?`<small>حتى ${fmt(e.end,true)}</small>`:''}</span>${ic('pen',16)}</button>`).join('')||'<p class="empty">لا توجد فترات مسجّلة.</p>'}
    ${btn('holidays','plus','اختيار العطل العراقية','outline full')}
    <small class="note">راجع مواعيد العطل والامتحانات مع مدرستك. تُحدّد العطل المحلية حسب المحافظة المختارة.</small></section>`;
}
function selectedDetails(){
  const r=table.byDay[selected],events=table.blocked[selected]||[];
  return `<section class="card dayInfo">${stitle(full(selected),'cal')}
    ${events.length?events.map(e=>e.type==='review'?`<h3>${esc(e.name)}</h3>${btn('event:'+e.id,'pen','تعديل موعد الامتحان','link')}`:btn('event:'+e.id,'pen',esc(e.name),'outline')).join(''):r?
    `<div class="between"><h3>${esc(r.l.title)} · ${sessionTitle(r.i)}</h3>${stateChip(r)}</div>
    <div class="actions">${btn('lesson:'+r.l.id+':'+r.i,'book','فتح الدرس','primary')}${btn('when:'+r.key,'clock','خيارات الحصة','outline')}</div>`:
    `<p>${selected>table.end?'انتهت فترة التدريس.':config().days.includes(wd(selected))?'يوم احتياط للتعويض.':'لا توجد حصة في هذا اليوم من الأسبوع.'}</p>`}
    ${btn('event','plus','إضافة عطلة أو امتحان','link')}</section>`;
}
function calendarPage(){
  return `${toolbar('التقويم العراقي',btn('event','plus','إضافة فترة','primary'))}
  <div class="columns"><div class="stack">
  <section class="card calendar">${calendarHeader()}${grid()}${legend()}</section>
  ${selectedDetails()}${undoCard()}</div>
  <div class="stack">${eventsList()}${info()}</div></div>`;
}
function dialogPick(){
  clearSearch();
  popup('اختر موضوع الدرس',`<label>الصف الدراسي<select id="pickGrade">${pick(Object.fromEntries(grades.slice(1).map((v,i)=>[i+1,gradeTitle(i+1)])),grade())}</select></label>${lookup(true)}`);
  modal.classList.add('topicPicker');
}
const inp=(n,v,t='text',max=80,extra='')=>`<input type="${t}" name="${n}" value="${esc(v)}" maxlength="${max}" ${extra}>`;
const field=(label,name,value,extra='')=>`<label>${label}${inp(name,value,'text',80,extra)}</label>`;
const dateField=(label,name,value,extra='required')=>`<label>${label}${inp(name,value,'date',10,'min="1900-01-01" max="2200-12-31" '+extra)}</label>`;
function profile(){
  popup('بيانات المعلّم',`<div class="stack">${field('اسم المعلّم','teacher',db.teacher)}${field('المدرسة','school',db.school)}${field('الشعبة','group',db.group)}<small>تظهر هذه البيانات في معاينة الورقة والطباعة.</small></div>`,submit(),f=>{
    for(const key of ['teacher','school','group'])db[key]=f.get(key).trim();
    close();save('حُفظت بيانات المعلّم');render();
  });
}
function saveRows(msg){
  const style=plan.edits[lesson.id]?.style||host?.model||content.lessons[lesson.id].default;
  const src=original(lesson,style);
  const items=rows.map(r=>{
    if(r.custom)return {...r};
    const item={id:r.id,s:r.s,hidden:r.hidden};
    if(r.text!==src.find(x=>x.id===r.id).text)item.text=r.text;
    return item;
  });
  plan.edits[lesson.id]={style,items};
  save(msg);render();
}
function editPara(id,reset=false){
  const item=rows.find(x=>x.id===id);
  const originalItem=original(lesson,plan.edits[lesson.id]?.style||host?.model).find(x=>x.id===id);
  const r=reset?{...originalItem,s:item.s,hidden:item.hidden}:item||{title:'',s:tab||1,icon:'note',tone:'violet',text:'',id:newKey(),hidden:false,custom:true};
  popup(id?'تعديل الفقرة':'إضافة فقرة',`<div class="stack">${item?`<h3 class="fixedTitle">${esc(r.title)}</h3>`:field('عنوان الفقرة الجديدة','title','','required')}
    <label>نصّ الفقرة<textarea name="text" rows="6" maxlength="6000" placeholder="اكتب محتوى الفقرة…">${esc(r.text)}</textarea></label>
    ${figure(r)}
    <div class="fields"><label>الحصة<select name="session">${pick({1:sessionTitle(1),2:sessionTitle(2)},r.s)}</select></label>
    <label>الظهور<select name="hidden">${pick({0:'ظاهرة في الورقة',1:'مخفية'},+r.hidden)}</select></label></div>
    <small>تُطبّق التعديلات على «${esc(lesson.title)}» فقط.</small>
    ${originalItem?btn('original:'+id,'undo','استرجاع النص الأصلي','link'):item?btn('delPara:'+id,'trash','حذف الفقرة','red'):''}</div>`,submit('حفظ الفقرة'),f=>{
    const title=item?item.title:f.get('title').trim();
    if(!title)return error('أدخل عنوانًا للفقرة.');
    const next={...r,title,text:f.get('text').trim(),s:+f.get('session'),hidden:f.get('hidden')==='1'};
    if(originalItem)next.figure=next.text===originalItem.text?originalItem.figure:undefined;
    if(item&&item.s===next.s)rows[rows.indexOf(item)]=next;
    else {rows=rows.filter(x=>x.id!==id);rows.push(next)}
    if(tab)tab=next.s;
    close();saveRows('حُفظت الفقرة في هذا الدرس');
    $('#p-'+next.id)?.scrollIntoView({block:'center'});
  });
}
function sheetsMarkup(images){
  return images.map((url,i)=>'<img class="pageImage" alt="الصفحة '+ar(i+1)+'" src="'+url+'">').join('');
}
let printUrls=[];
function releasePrint(){
  $('#printing').replaceChildren();
  printUrls.forEach(url=>URL.revokeObjectURL(url));
  printUrls=[];
}
window.addEventListener('afterprint',releasePrint);
async function preparePrint(images,active=()=>true){
  releasePrint();
  const urls=images.map(image=>typeof image==='string'?image:URL.createObjectURL(image));
  printUrls=urls.filter(url=>url.startsWith('blob:'));
  const root=$('#printing');
  root.innerHTML=sheetsMarkup(urls);
  // Wait for image loads without forcing every A4 bitmap into the decode cache.
  await Promise.all([...root.querySelectorAll('img')].map(img=>new Promise((resolve,reject)=>{
    if(img.complete){if(img.naturalWidth)resolve();else reject(new Error('Unreadable page'));return}
    img.onload=resolve;
    img.onerror=reject;
  })));
  if(!active()){releasePrint();return}
  close();
  window.print();
}
let courseIndex=0,manualDates=false;
function courseOptions(){
  return `<div class="courseOptions">
    <div class="courseSummary">${badge('cap')}<div><strong>${gradeTitle(grade())}</strong>
    <small>${ar(lessons.length)} موضوعًا · ${ar(lessons.length*2)} حصة بالترتيب</small></div></div>
    <label class="checkline"><input id="manualDates" type="checkbox" ${manualDates?'checked':''}>إظهار خانتَي اليوم والتاريخ فارغتين للكتابة باليد</label>
    <small id="dateMode">${manualDates?'لن تُطبع مواعيد الحصص.':'تُطبع الحصتان بدون يوم وتاريخ.'} تبقى مواعيدك محفوظة.</small>
    <label class="courseTopic">معاينة موضوع من الملف
    <select id="courseTopic">${lessons.map((l,i)=>`<option value="${i}" ${i===courseIndex?'selected':''}>${ar(i+1)} · ${esc(l.title)} — ${esc(l.chapterName)}</option>`).join('')}</select></label>
  </div>`;
}
async function previewPage(scope){
  const year=scope==='annual',course=scope==='course';
  const data=course?courseData(lessons[courseIndex],manualDates):paperData(year);
  const title=course?'الخطة اليومية للصف كاملًا':year?'معاينة الخطة السنوية':'معاينة الخطة اليومية';
  const actions=course
    ? (host?'':btn('courseOutput:save','download','حفظ PDF','outline'))+btn('courseOutput:print','print',host?'طباعة الصف أو حفظ PDF':'طباعة الصف كاملًا','primary')
    : btn('pdf:'+scope,'download','حفظ PDF','primary')+btn('print:'+scope,'print','طباعة','outline')+btn('close','','رجوع','outline');
  popup(title,`${course?courseOptions():''}
    <div class="between paperOptions">${btn('designs:'+scope,'year','تصميم الورقة · '+esc(data.p.name)+' '+ic('down',14),'outline')}${btn('zoom','search','تكبير','link')}</div>
    <div id="proofPages" aria-live="polite">جارٍ إعداد المعاينة…</div>`,actions,null,true);
  const target=$('#proofPages');
  try{
    const images=await paperPages(data,2);
    target.innerHTML=sheetsMarkup(images);
  }catch(e){target.textContent='تعذّر فتح هذه الورقة.';console.error(e)}
}
function downloadPdf(file,name){
  const link=document.createElement('a'),url=URL.createObjectURL(file);
  link.download=name+'.pdf';link.href=url;
  (modal.open?modal:document.body).append(link);
  link.click();link.remove();
  setTimeout(()=>URL.revokeObjectURL(url),120000);
}
// Only the Android bridge receives sheets. Standalone HTML stays offline.
function nativePrint(images,scale){
  const engine=window.Khattati;
  if(!engine.begin(Math.round(paperWidth*scale),Math.round(paperHeight*scale)))throw new Error('Print cache');
  try{
    for(const jpeg of images){
      if(!engine.append(jpeg.slice(jpeg.indexOf(',')+1)))throw new Error('Print page');
    }
    if(!engine.finish())throw new Error('Print document');
  }finally{engine.cancel()}
}
async function outputCourse(print){
  const topics=lessons,scale=2.25,images=[];
  const name='Khattati-Daily-Grade-'+grade()+'-Undated';
  popup('تجهيز خطة الصف',`<div class="courseProgress">
    <b>${gradeTitle(grade())}</b>
    <progress id="courseProgress" aria-label="تجهيز الموضوعات" max="${topics.length}" value="0"></progress>
    <div role="status" id="courseCount">جارٍ إعداد الأوراق…</div><small id="courseTitle"></small>
    </div>`,btn('close','x','إلغاء','outline'));
  const progress=$('#courseProgress'),count=$('#courseCount'),title=$('#courseTitle');
  const active=()=>modal.open&&progress.isConnected;
  try{
    const artwork=await paperArtwork({p:selectedPaper(false),year:false});
    let pageCount=0;
    if(!active())return;
    if(host&&!window.Khattati.begin(Math.round(paperWidth*scale),Math.round(paperHeight*scale)))throw new Error('Print cache');
    for(const [i,topic] of topics.entries()){
      if(!active())return;
      title.textContent=topic.title;
      count.textContent='الموضوع '+ar(i+1)+' من '+ar(topics.length);
      const data=courseData(topic,manualDates);
      const sheets=await paperPages(data,scale,false,{artwork,offset:pageCount,quality:host?undefined:.90});
      if(!active())return;
      if(host){
        for(const jpeg of sheets)if(!window.Khattati.append(jpeg.slice(jpeg.indexOf(',')+1)))throw new Error('Print page');
        await new Promise(resolve=>setTimeout(resolve,0));
      }else images.push(...sheets);
      pageCount+=sheets.length;
      progress.value=i+1;
    }
    if(!active())return;
    title.textContent='';
    count.textContent='جارٍ تجهيز '+ar(pageCount)+' صفحة…';
    if(host){
      if(!window.Khattati.finish())throw new Error('Print document');
      close();return;
    }
    if(print){await preparePrint(images,active);return}
    downloadPdf(createPlanPdf(images,scale),name);
    close();showToast('تم تجهيز خطة الصف · '+ar(images.length)+' صفحة');
  }catch(e){
    if(!active())return;
    console.error(e);
    popup('تعذّر تجهيز خطة الصف',hint('لم يكتمل الملف. لم تتغيّر الدروس أو المواعيد. أعد المحاولة من المعاينة.'),
      btn('proof:course','undo','رجوع إلى المعاينة','primary'));
  }finally{if(host&&progress.isConnected)window.Khattati.cancel()}
}
let savingPdf=false;
async function exportPlan(year,print=false){
  if(savingPdf)return;
  if(year&&table.missing){showToast('أكمل جدولة جميع الحصص أولًا');return}
  const data=paperData(year);
  const name=year?'Khattati-Annual-Grade-'+grade():'Khattati-Daily-'+lesson.id;
  const buttons=[...document.querySelectorAll('[data-a^="pdf:"],[data-a^="print:"]')];
  const texts=buttons.map(b=>b.innerHTML);
  buttons.forEach(b=>{
    b.disabled=true;
    if(b.dataset.a===(year?'pdf:annual':'pdf:day'))b.textContent='جارٍ تجهيز الملف…';
  });
  savingPdf=true;
  try{
    if(host){nativePrint(await paperPages(data),3);close();return}
    if(print){await preparePrint(await paperPages(data));return}
    downloadPdf(createPlanPdf(await paperPages(data,3,false,{quality:.945})),name);
  }catch(e){
    console.error(e);
    previewPage(year?'annual':'day');
    error('تعذّر تجهيز الملف. أعد المحاولة من المعاينة.');
  }finally{
    buttons.forEach((b,i)=>{b.disabled=false;b.innerHTML=texts[i]});
    savingPdf=false;
  }
}
function settings(c=config(),ref=db.ref,reset=false){
  const old=config();
  popup('إعدادات الدوام',`<div class="stack">
    <div class="fields">${dateField('بداية الدوام','start',c.start)}${dateField('نهاية الدوام','end',c.end)}</div>
    <small id="startNote" aria-live="polite"></small>
    <div><b>أيام تدريس الرياضيات</b><div class="week">${weekdays.map((d,i)=>`<label><input type="checkbox" name="days" value="${i}" ${c.days.includes(i)?'checked':''}><span>${d}</span></label>`).join('')}</div></div>
    <label>المحافظة<select name="province">${options(provinces,c.province)}</select></label>
    ${dateField('تاريخ متابعة الإنجاز','ref',ref,'')}<small>اترك التاريخ فارغًا لمتابعة التأخير تلقائيًا بتوقيت العراق. لكل صف جدول مستقل.</small>
    <label class="checkline"><input type="checkbox" name="resetLimits" ${reset?'checked':''}> إلغاء قيود التأجيل اليدوي عند التوزيع</label>
    <p>تُوزّع حصتان لكل موضوع، حصة واحدة في كل يوم تدريس. تُحفظ تواريخ الحصص المنجزة ويُستبعد كل يوم توقف مرة واحدة.</p>
    ${incoming()?btn('import','link','استيراد مواعيد الخطة السنوية الحالية','outline'):''}
    ${preview()&&plan.demoKeys?.length?btn('clean','undo','إزالة الإنجازات التجريبية فقط','link'):''}
  </div>`,submit('مراجعة التوزيع'),f=>{
    const next={...copy(old),days:f.getAll('days').map(Number),province:f.get('province'),start:f.get('start'),end:f.get('end'),sample:false};
    if(f.has('resetLimits'))next.limits={};
    if(!next.days.length)return error('اختر يوم تدريس واحدًا على الأقل.');
    if(next.end<next.start)return error('نهاية الدوام تسبق البداية. حدّد تاريخ النهاية للسنة الجديدة.');
    if(+date(next.end)-date(next.start)>370*86400000)return error('حدّد بداية الدوام ونهايته ضمن سنة دراسية واحدة.');
    const newlyCovered=suggestions(next).filter(e=>!inTerm(e,old)&&!next.events.some(a=>a.id===e.id));
    next.events.push(...newlyCovered);
    const extra={ref:f.get('ref'),settings:true,openFirst:next.start!==old.start||page==='day',reset:f.has('resetLimits')};
    if(next.start!==old.start&&plan.demoKeys?.length)extra.done=withoutDemo();
    propose(next,'تعديل إعدادات الدوام',()=>settings(next,extra.ref,f.has('resetLimits')),extra);
  });
  const start=modal.querySelector('[name=start]');
  const update=()=>{
    $('#startNote').textContent=start.value?'بداية الدوام · '+full(start.value)+' — يبدأ المنهج في أول يوم تدريس متاح.':'اختر تاريخ بداية الدوام.';
  };
  start.oninput=update;
  update();
}
function withoutDemo(){
  return Object.fromEntries(Object.entries(plan.done).filter(([key])=>!plan.demoKeys?.includes(key)));
}
function eventDialog(id,template){
  const old=config().events.find(e=>e.id===id);
  const e=template||old||{name:'',id:newKey(),type:'local',start:selected,end:selected};
  popup(old?'تعديل الفترة':'إضافة عطلة أو امتحان',`<div class="stack">
    <label>النوع<select name="type" id="eventType">${pick(eventNames,examKind(e)||e.type)}</select></label>
    ${field('اسم الفترة','name',e.name,'required placeholder="مثلاً تعطيل الدوام بسبب الأمطار"')}
    <label id="province" ${e.type!=='local'?'hidden':''}>المحافظة<select name="province">${options(provinces,e.province||config().province)}</select></label>
    <div class="fields">${dateField('من','start',e.start)}${dateField('إلى','end',e.end)}</div>
    ${e.estimated?hint('هذا تاريخ هجري تقديري. تحقّق من التاريخ والمدة حسب الإعلان الرسمي قبل الإضافة.'):''}
    <small>لعطلة يوم واحد اختر التاريخ نفسه في الحقلين. تُحجز للمراجعة أيام التدريس خلال الأسبوع السابق لامتحانات نصف السنة ونهاية السنة فقط.</small>
    ${old?btn('delEvent:'+id,'trash','حذف الفترة','red'):''}
    </div>`,submit('معاينة الأثر'),f=>{
    const next=copy(config());
    const item={id:e.id,name:f.get('name').trim(),start:f.get('start'),end:f.get('end'),type:f.get('type')};
    if(!item.name||item.end<item.start||!inTerm(item,next))return error('أدخل اسمًا وتاريخين مرتّبين يتقاطعان مع فترة الدوام.');
    if(item.type==='local')item.province=f.get('province');
    next.events=next.events.filter(a=>a.id!==item.id);next.events.push(item);
    const focus=item.start<next.start?next.start:item.start>next.end?next.end:item.start;
    propose(next,(old?'تعديل ':'إضافة ')+item.name,()=>eventDialog(id,item),{focus,item});
  });
  const start=modal.querySelector('[name="start"]'),end=modal.querySelector('[name="end"]');
  let was=start.value;
  start.onchange=()=>{if(was===end.value||end.value<start.value)end.value=start.value;was=start.value};
}
function holidays(){
  const c=config(),h=[...suggestions(c),...suggestions(c,true)].sort((a,b)=>a.start.localeCompare(b.start));
  const outside=c.events.filter(e=>inTerm(e,c)&&e.province&&e.province!==c.province);
  popup('العطل العراقية',`<p>اختر مناسبة لمراجعة تاريخها ومدّتها. التواريخ الهجرية تقديرية وفق تقويم أم القرى، ويُعتمد إعلان الجهات العراقية.</p>
    ${h.map(e=>{
      const old=c.events.find(a=>a.id===e.id||a.name===e.name&&a.start===e.start);
      return `<button type="button" class="event" data-a="${old?'event:'+old.id:'holiday:'+h.indexOf(e)}"><span>${badge(old?'check':'cal',old?'green':'blue')}</span>
      <span><b>${esc(e.name)}</b><small>${fmt(old?.start||e.start,true)} ${e.estimated&&!old?' · تقديري':''}</small></span>${old?'مضافة':ic('plus')}</button>`;
    }).join('')}
    ${outside.length?'<h3>عطل في محافظات أخرى</h3>'+outside.map(e=>btn('event:'+e.id,'pen',esc(e.name)+' · '+esc(e.province),'outline')).join(''):''}
    `,btn('event','plus','إضافة موعد يدويًا','primary')+btn('close','','رجوع','outline'));
  modal.holidays=h;
}
function when(key){
  const r=table.byKey[key],c=config();
  popup(sessionTitle(r.i),`<div class="stack"><h3>${esc(r.l.title)}</h3><div class="between">${full(r.day)}${stateChip(r)}</div>
    <div class="fields">${btn('lesson:'+r.l.id+':'+r.i,'book','فتح الدرس','outline')}
    ${btn('done:'+key,'check',r.taught?'إلغاء الإنجاز':'تمّ التدريس','primary','',r.day?'':'disabled')}</div>
    ${r.taught?'<p>تاريخ هذه الحصة محفوظ. ألغِ تسجيل الإنجاز لتعديل الموعد.</p>':!r.day?btn('settings','tune','ضبط أيام الدوام','outline'):
    `<hr>${dateField('أقرب موعد مناسب لهذه الحصة','limit',shift(r.day,1))}
    <small>يبدأ البحث من التاريخ المختار مع مراعاة ترتيب الدروس وأيام الدوام والعطل والحصص المنجزة.</small>
    ${r.limit?btn('clearLimit:'+key,'undo','إلغاء قيد التأجيل · '+fmt(r.limit),'link'):''}
    ${btn('block:'+r.day,'plus','إضافة عطلة في يوم الحصة','link')}`}</div>`,r.taught||!r.day?'':submit('اقتراح الترحيل'),f=>{
    const limit=f.get('limit');
    if(!inRange(limit,c.start,c.end))return error('اختر موعدًا يقع ضمن السنة الدراسية.');
    const next=copy(c);next.limits[key]=limit;
    propose(next,'تغيير موعد '+sessionTitle(r.i)+' من «'+r.l.title+'»',()=>when(key),{key});
  });
}
function propose(next,label,back,extra={}){
  const done=extra.done||plan.done;
  const after=schedule(lessons,next,done);
  const moved=movesBetween(table,after);
  const e=extra.item;
  const excluded=new Set(after.days);
  const removed=table.days.filter(s=>!excluded.has(s));
  const direct=removed.filter(s=>table.byDay[s]).length;
  const previousDays=new Set(table.days);
  const restored=after.days.filter(s=>!previousDays.has(s)).length;
  const reasons=after.errors;
  const overlap=e&&activeEvents(config()).some(x=>x.id!==e.id&&x.end>=e.start&&x.start<=e.end);
  const note=e?.province&&e.province!==next.province?'هذه العطلة تخصّ '+esc(e.province)+' وتبقى غير نشطة حتى اختيار المحافظة.':overlap?'تتداخل الفترة مع استثناء سابق. لن يتكرر خصم اليوم نفسه.':'';
  const changedFocus=extra.key&&after.byKey[extra.key];
  const opening=after.rows[0],closing=after.rows.at(-1);
  const mismatch=extra.openFirst&&opening.day&&next.start!==opening.day;
  const cause=after.blocked[next.start]?.map(e=>e.name).join('، ')||
    (!next.days.includes(wd(next.start))?'يوم '+weekdays[wd(next.start)]+' خارج أيام التدريس المختارة':
      opening.taught?'تاريخ أول حصة منجزة محفوظ':'أول حصة مؤجّلة يدويًا');
  pending={next,label,back,extra};
  popup('مراجعة إعادة التوزيع',`<div class="stack"><h3>${esc(label)}</h3>
    ${e?`<small>${fmt(e.start,true)} – ${fmt(e.end,true)}</small>`:''}
    ${extra.settings?`<small>بداية الدوام · ${full(next.start)}</small>`:''}
    <div class="termOverview">
      <div>${ic('book')}<span>أول حصة<b>${full(opening.day)}</b></span></div>
      <div>${ic('check')}<span>آخر حصة<b>${full(closing.day)}</b></span></div>
    </div>
    ${extra.openFirst&&!mismatch&&!reasons.length?`<small>ستفتح الخطة اليومية على أول حصة من «${esc(opening.l.title)}» بعد الاعتماد.</small>`:''}
    ${mismatch?hint(esc(cause)+'. عدّل البداية أو اختر أول موعد متاح.')+
      btn('useFirst','cal','اختيار '+full(opening.day)+' كبداية','outline'):''}
    ${extra.done?hint('ستُزال علامات الإنجاز التجريبية فقط. تبقى إنجازاتك وتعديلاتك محفوظة.'):''}
    ${after.reviews.map(w=>`<small>${w.name} · ${reviewRange(w)}</small>`).join('')}
    ${note?hint(note):''}
    ${reasons.length?hint(esc(reasons[0])+(after.missing&&reasons.length>1?'<br>'+esc(reasons.at(-1)):'')):''}
    <div class="stats light"><div><strong>${ar(removed.length)}</strong><small>أيام مستبعدة</small></div><div><strong>${ar(direct)}</strong><small>حصص متعارضة</small></div><div><strong>${ar(moved.length)}</strong><small>تغيّر موعدها</small></div></div>
    <small>أيام مستعادة ${ar(restored)} · أيام متاحة ${ar(after.days.length)} · احتياط ${ar(after.free)}</small>
    ${changedFocus?`<b>الموعد المقترح · ${full(changedFocus.day)}</b>`:''}
    ${moved.length?`<table><thead><tr><th>الدرس والحصة</th><th>قبل</th><th>بعد</th></tr></thead><tbody>
    ${moved.map(r=>`<tr><td>${esc(r.l.title)}<small>${sessionTitle(r.i)}</small></td><td>${fmt(r.old)}</td><td>${fmt(r.day)}</td></tr>`).join('')}</tbody></table>`:'<p>لن تتغير مواعيد الحصص الحالية.</p>'}
    </div>`,(reasons.length||mismatch?'':btn('apply','tick','اعتماد التوزيع','primary'))+(back?btn('back','pen','تعديل','outline'):'')+btn('close','','إلغاء','outline'));
}
function commit(){
  if(!pending)return;
  const {next,label,extra}=pending;
  const after=schedule(lessons,next,extra.done||plan.done);
  if(after.errors.length||extra.openFirst&&next.start!==after.rows[0].day)return;
  plan.last=extra.revert||extra.clean?null:{label,config:config(),ref:db.ref};
  plan.config=next;
  if(extra.done){plan.done=extra.done;plan.demoKeys=[]}
  if('ref'in extra)db.ref=extra.ref;
  if(extra.openFirst){
    plan.lesson=lessons[0].id;tab=1;manage=false;clearSearch();
  }
  const focus=extra.openFirst?next.start:extra.focus;
  close();refresh(page!=='calendar');
  if(focus||!inRange(selected,next.start,next.end)){selected=focus||next.start;month=selected.slice(0,7)}
  save('اعتُمدت المواعيد في الخطّتين والتقويم');render(extra.openFirst&&page==='day');
}
function setGrade(g){
  db.grade=+g;tab=db.plans[grade()]?.session??1;manage=false;clearSearch();
  refresh(true);save();render(true);
}
function toggleDone(key){
  const r=table.byKey[key];
  if(!r.day)return;
  if(plan.demoKeys)plan.demoKeys=plan.demoKeys.filter(id=>id!==key);
  if(r.taught)delete plan.done[key];else plan.done[key]=r.day;
  close();refresh();save(r.taught?'أُلغي تسجيل الإنجاز':'سُجّل تدريس الحصة');render();
}
function mainAction(a,v,z){
  const c=config(),row=rows.find(x=>x.id===v);
  switch(a){
    case 'close':close();break;
    case 'exit':location.href='/exit';break;
    case 'theme':db.dark=!db.dark;save();render();break;
    case 'profile':profile();break;
    case 'nav':clearSearch();go(v);break;
    case 'grade':popup('اختر الصف الدراسي',grades.slice(1).map((_,i)=>btn('choose:'+(i+1),grade()===i+1?'check':'cap',gradeTitle(i+1),'event')).join(''));break;
    case 'choose':close();setGrade(v);break;
    case 'lesson':openLesson(v,z||1);break;
    case 'step':openLesson(lessons[lessons.indexOf(lesson)+Number(v)].id);break;
    case 'next':{const r=table.rows.find(r=>!r.taught);if(r)openLesson(r.l.id,r.i);break}
    case 'pick':dialogPick();break;
    case 'week':showWeek(v);break;
    case 'bookmark':toggleBookmark(v);break;
    case 'onlySaved':bookmarksOnly=!bookmarksOnly;updateResults();break;
    case 'clearSearch':{
      clearSearch();
      const root=searchRoot(),q=root.querySelector('#query');
      q.value='';root.querySelector('#chapter').value='';
      if(root.querySelector('#filter'))root.querySelector('#filter').value='all';
      updateResults();q.focus();break
    }
    case 'session':tab=+v;refresh(true);save();render();break;
    case 'preview':previewPage('day');break;
    case 'course':courseIndex=0;manualDates=false;previewPage('course');break;
    case 'courseOutput':outputCourse(v==='print');break;
    case 'proof':previewPage(v);break;
    case 'printYear':if(table.missing){showToast('أكمل جدولة جميع الحصص أولًا');break}previewPage('annual');break;
    case 'pdf':exportPlan(v==='annual');break;
    case 'print':exportPlan(v==='annual',true);break;
    case 'zoom':{
      const el=$('#proofPages');
      el.classList.toggle('zoomed');
      modal.querySelector('[data-a="zoom"]').innerHTML=ic('search',17)+(el.classList.contains('zoomed')?'تصغير':'تكبير');break
    }
    case 'designs':gallery(v);break;
    case 'style':{
      const annual=z==='annual';
      if(!papers.some(p=>p.id===v))break;
      db[annual?'annualPaper':'dailyPaper']=v;
      save();previewPage(z);break
    }
    case 'manage':manage=!manage;render();break;
    case 'edit':editPara(v);break;
    case 'original':editPara(v,true);break;
    case 'addPara':editPara();break;
    case 'delPara':confirmed('حذف الفقرة','سيُحذف النص المضاف من هذا الدرس.','حذف',()=>{rows=rows.filter(r=>r.id!==v);saveRows('حُذفت الفقرة')});break;
    case 'reset':confirmed('استعادة الأصل','تُستعاد فقرات الحصتين في هذا الدرس فقط. ستُزال الفقرات المضافة والتعديلات عليه.','استعادة',()=>{delete plan.edits[lesson.id];refresh();save('استُعيد النص الأصلي');render()});break;
    case 'up':case 'down':{
      const group=rows.filter(x=>x.s===row.s),other=group[group.indexOf(row)+(a==='up'?-1:1)];
      if(!other)break;
      const i=rows.indexOf(row),j=rows.indexOf(other);
      [rows[i],rows[j]]=[rows[j],rows[i]];saveRows();
      $('#p-'+row.id)?.scrollIntoView({block:'nearest'});break
    }
    case 'hide':row.hidden=!row.hidden;saveRows(row.hidden?'أُخفيت الفقرة من الورقة':'أُظهرت الفقرة');break;
    case 'month':month=shiftMonth(month,+v);
      if(page==='calendar'){selected=month+'-01'<c.start?c.start:month+'-01'}render();break;
    case 'date':if(modal.open)close();selected=v;month=v.slice(0,7);if(page!=='calendar'){page='calendar';calendarFilter='month';render(true)}else render();break;
    case 'today':if(!inRange(currentDay(),c.start,c.end)){showToast('تاريخ المتابعة خارج السنة الدراسية');break}
      selected=currentDay();month=selected.slice(0,7);render();break;
    case 'monthEvents':case 'allEvents':calendarFilter=a==='monthEvents'?'month':'all';render();break;
    case 'settings':settings();break;
    case 'event':eventDialog(v);break;
    case 'addExam':eventDialog(null,{name:examNames[v],type:v,id:newKey(),start:'',end:''});break;
    case 'block':eventDialog(null,{name:'',id:newKey(),type:'local',start:v,end:v});break;
    case 'holidays':holidays();break;
    case 'holiday':eventDialog(null,modal.holidays[+v]);break;
    case 'delEvent':{const next=copy(c),e=next.events.find(x=>x.id===v);next.events=next.events.filter(x=>x.id!==v);propose(next,'حذف '+e.name,()=>eventDialog(v));break}
    case 'when':when(v);break;
    case 'done':toggleDone(v);break;
    case 'clearLimit':{const next=copy(c);delete next.limits[v];propose(next,'إلغاء التأجيل',()=>when(v));break}
    case 'catchup':{
      const next=copy(c);for(const r of table.rows.filter(isLate))next.limits[r.key]=currentDay();
      propose(next,'تعويض الحصص المتأخرة بدءًا من '+fmt(currentDay(),true));break
    }
    case 'clean':propose(copy(c),'إزالة الإنجازات التجريبية',settings,{done:withoutDemo(),clean:true});break;
    case 'import':propose(incoming(),'استبدال مواعيد الدوام والعطل بمواعيد التطبيق وإلغاء التأجيلات',settings);break;
    case 'revert':propose(plan.last.config,'التراجع عن '+plan.last.label,null,{revert:true,ref:plan.last.ref});break;
    case 'useFirst':{
      const {next,extra}=pending;
      const day=schedule(lessons,next,extra.done||plan.done).rows[0].day;
      settings({...next,start:day},extra.ref,extra.reset);break
    }
    case 'apply':commit();break;
    case 'back':pending?.back?.();break;
  }
}
document.addEventListener('click',e=>{
  const b=e.target.closest('[data-a]');
  if(b&&!b.disabled)mainAction(...b.dataset.a.split(':'));
});
document.addEventListener('input',e=>{
  const t=e.target;
  if(t.id==='query')search=t.value;
  else if(t.id==='chapter')chapter=t.value;
  else if(t.id==='filter')filter=t.value;
  else return;
  updateResults();
});
document.addEventListener('change',e=>{
  if(e.target.id==='manualDates'||e.target.id==='courseTopic'){
    courseIndex=+$('#courseTopic').value;
    manualDates=$('#manualDates').checked;
    previewPage('course');
    $('#'+e.target.id).focus({preventScroll:true});
    return;
  }
  if(e.target.id==='eventType'){
    $('#province').hidden=e.target.value!=='local';
    const name=modal.querySelector('[name=name]');
    if(!name.value||Object.values(examNames).includes(name.value))name.value=examNames[e.target.value]||'';
  }
  if(e.target.id==='pickGrade'){setGrade(e.target.value);dialogPick()}
});
modal.addEventListener('cancel',()=>{pending=null;dialogAction=null});
window.plannerBack=()=>{if(modal.open){close();return true}return false};
boot().catch(e=>{$('#view').textContent='تعذّر فتح بيانات الخطة. أعد فتح الملف في متصفّح حديث.';console.error(e)});
