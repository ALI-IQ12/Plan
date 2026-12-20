'use strict';
const grades = ['','الأول','الثاني','الثالث','الرابع','الخامس','السادس'];
const weekdays = ['الأحد','الاثنين','الثلاثاء','الأربعاء','الخميس','الجمعة','السبت'];
const months = ['كانون الثاني','شباط','آذار','نيسان','أيار','حزيران','تموز','آب','أيلول','تشرين الأول','تشرين الثاني','كانون الأول'];
const provinces = ['بغداد','الأنبار','البصرة','النجف','المثنى','القادسية','بابل','ذي قار','ديالى','صلاح الدين','كربلاء','كركوك','ميسان','نينوى','واسط','أربيل','السليمانية','دهوك','حلبجة'];
const examNames={midterm:'امتحانات نصف السنة',final:'امتحانات نهاية السنة'};
const reviewNames={midterm:'مراجعة نصف السنة',final:'مراجعة نهاية السنة'};
const eventNames = {official:'عطلة رسمية',local:'عطلة محلية',...examNames,exam:'امتحانات أخرى',recess:'إجازة مدرسية',other:'توقف الدوام'};
const fixed = [
  ['01-01','رأس السنة الميلادية'], ['01-06','عيد الجيش العراقي'], ['03-21','عيد نوروز'],
  ['05-01','عيد العمال'], ['07-14','ذكرى ثورة ١٤ تموز'], ['10-03','اليوم الوطني العراقي'],
  ['12-10','يوم النصر'], ['12-25','عيد الميلاد المجيد']
];
const religious = [
  ['10-01','عيد الفطر',3],['12-10','عيد الأضحى',4],['12-18','عيد الغدير',1],
  ['01-01','رأس السنة الهجرية',1],['01-10','عاشوراء',1],['03-12','المولد النبوي الشريف',1]
];
const ar = n => String(n).replace(/[0-9]/g, x => '٠١٢٣٤٥٦٧٨٩'[x]);
const iso = d => d.toISOString().slice(0,10);
const date = s => new Date(s+'T00:00:00Z');
const shift = (s,n) => iso(new Date(+date(s)+86400000*n));
const shiftMonth = (s,n) => {let d=date(s.slice(0,7)+'-01');d.setUTCMonth(d.getUTCMonth()+n);return iso(d).slice(0,7)};
const monthTitle = s => months[+s.slice(5,7)-1]+' '+ar(s.slice(0,4));
const wd = s => date(s).getUTCDay();
const fmt = (s,year=false) => !s ? 'غير مجدولة' : ar(+s.slice(-2))+' '+months[+s.slice(5,7)-1]+(year?' '+ar(s.slice(0,4)):'');
const full = s => s ? weekdays[wd(s)]+'، '+fmt(s,true) : 'غير مجدولة';
const nowIQ = () => iso(new Date(Date.now()+3*3600000));
const sessionTitle = i => i===1?'الحصة الأولى':'الحصة الثانية';
const copy = x => JSON.parse(JSON.stringify(x));
const inRange = (s,a,b) => a<=s && s<=b;

// Only the printed references are reliable. Some topics have no page at all.
const lastPage = l => l.id==='6.1.3' ? 16 : l.book;
function searchText(value){
  return String(value).replace(/[٠-٩۰-۹]/g,d=>d.charCodeAt(0)&15)
    .replace(/[\u064B-\u065F\u0670ـ]/g,'').replace(/[أإآٱ]/g,'ا')
    .replace(/ى/g,'ي').replace(/ة/g,'ه').trim().replace(/\s+/g,' ');
}
function indexTopics(lessons){
  return lessons.map((l,index)=>({
    l,number:index+1,text:searchText(l.title+' '+l.chapterName)
  }));
}
function findTopics(index,query){
  const q=searchText(query);
  if(!q)return index;
  const page=q.match(/^(?:ص(?:فحه)?\s*\.?\s*)?(\d+)$/);
  if(page)return index.filter(({l})=>l.book!=null && l.book<=+page[1] && +page[1]<=lastPage(l));
  const words=q.split(' ');
  return index.filter(({text})=>words.every(w=>text.includes(w)));
}

// Slice the existing timetable, including partial weeks at both term boundaries.
function teachingWeek(table,c,anchor){
  const focus=anchor<c.start?c.start:anchor>c.end?c.end:anchor;
  const sunday=shift(focus,-wd(focus));
  const saturday=shift(sunday,6);
  const days=listDays(sunday<c.start?c.start:sunday,saturday>c.end?c.end:saturday)
    .map(day=>({day,row:table.byDay[day],events:table.blocked[day]||[],
      spare:table.days.includes(day)}));
  return {days,previous:sunday>c.start?shift(sunday,-1):'',
    next:saturday<c.end?shift(sunday,7):''};
}
function focusSession(table,ref){
  return table.byDay[ref] || table.rows.find(r=>r.day>ref&&!r.taught)
    || table.rows.find(r=>r.day&&!r.taught);
}
// Also recognise exam periods saved before explicit exam types were available.
function examKind(e){
  if(e.type==='midterm'||e.type==='final')return e.type;
  if(e.type!=='exam'&&e.type!=='other')return '';
  const name=(e.name||'').replace(/[\u064B-\u065F\u0640]/g,'');
  if(!/امتحان|اختبار/.test(name))return '';
  if(/(?:نصف|منتصف)\s*(?:ال)?(?:سن[هة]|عام)/.test(name))return 'midterm';
  if(/نهاي[هة]\s*(?:ال)?(?:سن[هة]|عام)|نهائي/.test(name))return 'final';
  return '';
}
const inTerm = (e,c) => e.end>=c.start && (e.start<=c.end || !!examKind(e)&&shift(e.start,-7)<=c.end);
const newKey = () => Date.now().toString(36)+Math.random().toString(36).slice(2,7);
const listDays = (a,b) => {
  const result=[];
  if(a && b) for(let s=a; s<=b && result.length<372; s=shift(s,1)) result.push(s);
  return result;
};
function suggestions(c,lunar=false) {
  const out=[];
  let hijri;
  if(lunar) {
    try { hijri = new Intl.DateTimeFormat('en-US-u-ca-islamic-umalqura',{timeZone:'UTC',month:'2-digit',day:'2-digit'}); }
    catch { return []; }
    if(hijri.resolvedOptions().calendar!=='islamic-umalqura') return [];
  }
  for(const s of listDays(c.start,c.end)) {
    const k=lunar?hijri.format(s?date(s):new Date()).replace('/','-'):s.slice(5);
    const entry=(lunar?religious:fixed).find(x=>x[0]===k);
    if(entry) out.push({id:'h'+s+entry[1],start:s,end:shift(s,(entry[2]||1)-1),name:entry[1],type:'official',estimated:lunar});
  }
  return out;
}
function basePlan(preview,grade=6){
  const year=preview?2026:+nowIQ().slice(0,4)-(+nowIQ().slice(5,7)<8?1:0);
  const p={start:year+'-09-27',end:(year+1)+'-06-30',days:[0,1,2,3,4],events:[],limits:{},province:'بغداد',sample:true};
  // The two longest sample curricula need extra teaching days for two sessions per topic.
  if(preview&&grade<=2)p.start=grade===1?'2026-09-06':'2026-09-20';
  p.events=suggestions(p);
  if(preview) p.events.push(
    {name:examNames.midterm,id:'e1',start:'2027-01-24',end:'2027-01-28',type:'midterm',demo:true},
    {name:'عطلة نصف السنة',id:'e2',start:'2027-01-31',end:'2027-02-04',type:'recess',demo:true},
    {name:examNames.final,id:'e3',start:'2027-06-27',end:'2027-06-30',type:'final',demo:true}
  );
  return p;
}
function activeEvents(c){
  return c.events.filter(e=>inTerm(e,c)&&(!e.province||e.province===c.province));
}
function reviewWeeks(events){
  const weeks=[];
  for(const kind of Object.keys(examNames)){
    const exam=events.filter(e=>examKind(e)===kind).sort((a,b)=>a.start.localeCompare(b.start))[0];
    if(exam)weeks.push({id:exam.id,kind,type:'review',name:reviewNames[kind],
      start:shift(exam.start,-7),end:shift(exam.start,-1),days:[]});
  }
  return weeks;
}
// The standalone browser preview has no Android engine. Keep this portable
// allocation algorithm in sync with rust/src/lib.rs using the parity test.
function offlineSlots({days,count,locked,limits}){
  const latest=[],slots=[];
  let bound=days.length;
  for(let n=count-1;n>=0;n--){
    const pos=locked[n]?days.indexOf(locked[n]):-1;
    bound=pos<0?bound-1:Math.min(bound-1,pos);
    latest[n]=bound;
  }
  let cursor=0;
  for(let i=0;i<count;i++){
    const target=Math.floor(i*(days.length-1)/Math.max(1,count-1));
    cursor=Math.max(cursor,Math.min(target,latest[i]));
    while(cursor<days.length && days[cursor]<(locked[i]||limits[i]))cursor++;
    slots.push(cursor<days.length?cursor:-1);
    cursor++;
  }
  return slots;
}
// Sessions have permanent keys. Changes are proposed on copies and taught dates are locked.
function schedule(lessons,c,done) {
  const out={rows:[],byKey:{},byDay:{},blocked:{},days:[],errors:[],late:[],missing:0,reviews:[],end:c.end};
  if(!c.start||!c.end||c.end<c.start||+date(c.end)-date(c.start)>370*86400000||!c.days.length){
    out.errors.push('راجع بداية الدوام ونهايته واختر يوم تدريس واحدًا على الأقل ضمن عام واحد.');
    return out;
  }
  const events=activeEvents(c);
  out.reviews=reviewWeeks(events);
  const finals=events.filter(e=>examKind(e)==='final');
  if(finals.length){
    const last=finals.map(e=>e.end).sort().at(-1);
    if(last<c.end)out.end=last;
  }
  const finalStart=out.reviews.find(w=>w.kind==='final')?.start;
  for (const d of listDays(c.start,c.end)) {
    const periods=events.filter(e=>inRange(d,e.start,e.end));
    if(periods.length) out.blocked[d]=periods;
    else if(c.days.includes(wd(d))){
      const review=out.reviews.find(w=>inRange(d,w.start,w.end));
      if(review){
        review.days.push(d);
        out.blocked[d]=[review];
      }else if(!finalStart||d<finalStart)out.days.push(d);
    }
  }
  const keys=lessons.flatMap(l=>[l.id+'-1',l.id+'-2']);
  const request={days:out.days,count:keys.length,locked:keys.map(k=>done[k]||''),limits:keys.map(k=>c.limits[k]||'')};
  const bridge=globalThis.Khattati;
  const slots=bridge?JSON.parse(bridge.allocate(JSON.stringify(request))):offlineSlots(request);
  if(slots?.length!==keys.length)throw new Error('Invalid plan allocation');
  for (const l of lessons) for (let i=1;i<=2;i++){
    const key=l.id+'-'+i;
    const taught=done[key],limit=c.limits[key]||'';
    const day=out.days[slots[out.rows.length]]||'';
    if(taught && day!==taught) out.errors.push('يتعارض التغيير مع '+sessionTitle(i)+' من «'+l.title+'» التي دُرّست في '+fmt(taught)+'.');
    if(!day)out.missing++;
    const row={l,key,i,day,taught:!!taught,limit};
    out.rows.push(row);
    out.byKey[key]=row;
    if(day) out.byDay[day]=row;
  }
  out.free=out.days.length-Object.keys(out.byDay).length;
  if(out.missing)out.errors.push('لا تتّسع المدة لجميع الحصص. تحتاج إلى '+ar(out.missing)+' حصة إضافية. راجع مواعيد الدوام والامتحانات أو أضف يوم تدريس.');
  return out;
}
function movesBetween(before,after){
  return after.rows.filter(r=>r.day!==before.byKey[r.key].day).map(r=>({...r,old:before.byKey[r.key].day}));
}

// Only visual attributes and stable keys live here. All original labels,
// page numbers, figures and content are indexed directly from DailySheet.
const decorations=[
  ['goal','target','blue'],['idea','bulb','amber'],['materials','box','violet'],['words','type','green'],
  ['warm','sun','amber'],['ex1','math','blue'],['ex2','math','blue'],
  ['learn','book','green'],['example','math','blue'],['check','check','green'],['talk','talk','violet'],
  ['reteach','undo','blue'],['home','home','amber'],['review','check','green'],['recover','undo','blue'],
  ['solve','math','violet'],['think','bulb','amber'],['assess','list','green'],['extend','star','violet']
];
function original(l,style=host?.model){
  const source=content.lessons[l.id], pool=content.strings;
  return source[style||source.default].map(([label,body,img],index)=>{
    const [id,icon,tone]=decorations[index];
    return {id,title:pool[label],text:pool[body],figure:pool[img],icon,tone,s:index<13?1:2,hidden:false};
  });
}
function lessonParts(l){
  const saved=plan.edits[l.id];
  const parts=original(l,saved?.style || host?.model);
  if(!saved)return parts;
  const edited=[];
  for(const state of saved.items) {
    const src=parts.find(r=>r.id===state.id);
    if(!src&&!state.custom)continue;
    const item=src?{...src}:{...state,icon:'note',tone:'violet'};
    item.hidden=!!state.hidden;
    item.s=state.s;
    if(state.text!==undefined){item.text=state.text;delete item.figure}
    edited.push(item);
  }
  return edited;
}
