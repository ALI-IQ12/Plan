// Run with node flutter_app/tool/test_week_search.cjs from the repository root.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assets = path.resolve(__dirname, '../assets');
const catalog = JSON.parse(fs.readFileSync(path.join(assets,'catalog.json'),'utf8'));
const model = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(assets,'linked/model.js'),'utf8'),model);
const asArabic = value => String(value).replace(/[0-9]/g, n=>'٠١٢٣٤٥٦٧٨٩'[n]);
const delta = (a,b) => (Date.parse(b)-Date.parse(a))/86400000;

for(let grade=1;grade<=6;grade++){
  const lessons=catalog.filter(l=>l.grade===grade);
  const index=model.indexTopics(lessons);
  assert.equal(index.length,lessons.length);
  assert.equal(model.findTopics(index,'   '),index);
  assert.equal(model.findTopics(index,'صفر غير موجود في العناوين').length,0);
  for(const [i,l] of lessons.entries()){
    assert.equal(index[i].l,l);
    assert.equal(index[i].number,i+1);
    assert.ok(model.findTopics(index,l.title).some(item=>item.l===l),l.id);
  }
  // Only explicit printed references can match. Never interpolate across gaps.
  for(let page=0;page<=Math.max(...lessons.map(l=>l.book))+2;page++){
    const expected=lessons.filter(l=>l.book===page || l.id==='6.1.3'&&[15,16].includes(page)).map(l=>l.id);
    for(const term of [String(page),asArabic(page),'صفحة '+asArabic(page)]){
      assert.deepEqual(Array.from(model.findTopics(index,term),item=>item.l.id),expected,term);
    }
  }
  if(grade===6){
    for(const q of ['١٤','ص. ١٥',' صفحة  16 ','ص۱۶','جَمْع'+'    الـصحيحه','الصحيحة جمع الاعداد']){
      assert.ok(model.findTopics(index,q).some(item=>item.l.id==='6.1.3'),q);
    }
  }
  const c=model.basePlan(true,grade);
  const initial=model.schedule(lessons,c,{});
  const one=initial.rows[0];
  const table=model.schedule(lessons,c,{[one.key]:one.day});
  const original=JSON.stringify(table);
  let anchor=c.start,last='',weeks=0;
  const visited=[];
  do{
    const week=model.teachingWeek(table,c,anchor);
    assert.ok(++weeks<=54,'finite school year');
    assert.equal(week.previous,last);
    assert.ok(week.days.length>=1&&week.days.length<=7);
    if(last)assert.equal(delta(last,week.days[0].day),1);
    for(const d of week.days){
      assert.ok(c.start<=d.day&&d.day<=c.end);
      assert.equal(d.row,table.byDay[d.day]);
      assert.equal(d.spare,table.days.includes(d.day));
      assert.equal(JSON.stringify(d.events),JSON.stringify(table.blocked[d.day]||[]));
      if(d.row)visited.push(d.row.key);
    }
    last=week.days.at(-1).day;
    if(week.next){
      assert.equal(delta(week.days[0].day,week.next),7);
      const next=model.teachingWeek(table,c,week.next);
      const back=model.teachingWeek(table,c,next.previous);
      assert.equal(back.days[0].day,week.days[0].day);
    }
    anchor=week.next;
  }while(anchor);
  assert.equal(last,c.end);
  assert.deepEqual(visited,Array.from(table.rows,r=>r.key));
  assert.equal(model.teachingWeek(table,c,'1900-01-01').days[0].day,c.start);
  assert.equal(model.teachingWeek(table,c,'2100-01-01').days.at(-1).day,c.end);
  assert.equal(model.focusSession(table,one.day),table.rows[0]);
  assert.equal(model.focusSession(table,'1900-01-01'),table.rows[1]);
  assert.equal(model.focusSession(table,'2100-01-01'),table.rows[1]);
  assert.equal(model.focusSession({rows:[],byDay:{}},c.start),undefined);
  assert.equal(JSON.stringify(table),original);
}
const partial=model.teachingWeek({days:[],byDay:{},blocked:{}},
  {start:'2026-09-30',end:'2026-10-05'},'2026-10-01');
assert.equal(partial.days.length,4);
assert.equal(partial.next,'2026-10-04');
assert.equal(partial.previous,'');
const lastSaturday=model.teachingWeek({days:[],byDay:{},blocked:{}},
  {start:'2026-09-27',end:'2026-10-03'},'2026-10-03');
assert.equal(lastSaturday.next,'');
assert.equal(lastSaturday.days.length,7);
console.log('Checked page references, titles, week transitions and session identity in all six grades.');
