// Run from flutter_app using node tool/test_linked.cjs.
const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const path = require('node:path');
const assets = path.resolve(__dirname, '../assets');
const data = file => JSON.parse(fs.readFileSync(path.join(assets, file), 'utf8'));
const catalog = data('catalog.json');
const content = data('linked/lessons.json');
const planner = vm.createContext({content, host:null});
vm.runInContext(fs.readFileSync(path.join(assets,'linked/model.js'), 'utf8'),planner);

for(const lesson of catalog){
  for(const style of Object.keys(content.models)){
    const items=planner.original(lesson,style);
    const expected=content.lessons[lesson.id][style];
    assert.equal(items.length,19);
    for(const [idx,row] of items.entries()){
      assert.equal(row.title,content.strings[expected[idx][0]]);
      assert.equal(row.text,content.strings[expected[idx][1]]);
      if(row.figure)assert.ok(fs.existsSync(path.join(assets,'talk',row.figure+'.webp')));
    }
  }
}
for(let g=1;g<=6;g++){
  const c=planner.basePlan(true,g);
  const lessons=catalog.filter(l=>l.grade===g);
  const before=planner.schedule(lessons,c,{});
  assert.equal(before.missing,0);
  assert.equal(before.errors.length,0);
  assert.equal(before.reviews.length,2);
  assert.equal(before.reviews[0].days.join(','),'2027-01-17,2027-01-18,2027-01-19,2027-01-20,2027-01-21');
  assert.equal(before.reviews[1].days.join(','),'2027-06-20,2027-06-21,2027-06-22,2027-06-23,2027-06-24');
  assert.ok(before.byDay['2027-01-14']);
  assert.equal(before.rows.at(-1).day,'2027-06-17');
  for(const day of before.reviews.flatMap(w=>w.days)){
    assert.equal(before.byDay[day],undefined);
    assert.ok(!before.days.includes(day));
  }
  assert.equal(before.rows.length,2*lessons.length);
  before.rows.forEach((r,i)=>{
    assert.equal(r.l.id,lessons[Math.floor(i/2)].id);
    assert.equal(r.i,1+i%2);
    assert.ok(!before.blocked[r.day]);
    assert.ok(!i||before.rows[i-1].day<r.day);
  });
  const a=before.rows[0],b=before.rows[1];
  const holiday={type:'local',name:'test',province:c.province,start:b.day,end:b.day};
  const change={...c,events:[...c.events,holiday,holiday]};
  const after=planner.schedule(lessons,change,{[a.key]:a.day});
  assert.equal(after.days.length,before.days.length-1);
  assert.equal(after.byKey[b.key].day,before.rows[2].day);
  assert.equal(after.byKey[a.key].day,a.day);
  const moves=planner.movesBetween(before,after);
  assert.ok(moves.length && moves.every(r=>r.key!==a.key));
  assert.equal(after.rows.at(-1).day,before.rows.at(-1).day);
  assert.equal(after.errors.length,0);
  assert.ok(planner.schedule(lessons,change,{[b.key]:b.day}).errors.length);
  assert.equal(planner.schedule(lessons,{...change,province:'نينوى'},{}).byKey[b.key].day,b.day);
  assert.ok(planner.schedule(lessons,{...c,end:b.day},{}).missing>0);
  assert.equal(planner.schedule(lessons,{...c,limits:{[b.key]:before.rows[2].day}},{}).byKey[b.key].day,before.rows[2].day);
}
const c=planner.basePlan(true,6);
const lessons=catalog.filter(l=>l.grade===6);
const changed=planner.schedule(lessons,{...c,events:[
  {type:'exam',name:'امتحانات نصف السنة',start:'2027-02-02',end:'2027-02-05'},
  {type:'exam',name:'امتحان شهري',start:'2027-02-15',end:'2027-02-15'},
  {type:'official',name:'عطلة',start:'2027-01-27',end:'2027-01-27'},
  {type:'final',name:'اختبارات',start:'2027-06-21',end:'2027-06-22'},
  {type:'final',name:'اختبارات',start:'2027-06-24',end:'2027-06-27'}
]},{});
assert.equal(changed.errors.length,0);
assert.equal(changed.reviews.length,2);
assert.equal(changed.reviews[0].days.join(','),'2027-01-26,2027-01-28,2027-01-31,2027-02-01');
assert.equal(changed.blocked['2027-01-27'][0].type,'official');
assert.ok(changed.days.includes('2027-01-25')&&changed.days.includes('2027-02-14'));
assert.equal(changed.reviews[1].start,'2027-06-14');
assert.equal(changed.rows.at(-1).day,'2027-06-13');
assert.equal(changed.end,'2027-06-27');
const startLater=planner.schedule(lessons,{...c,start:'2026-10-02'},{});
assert.equal(startLater.rows[0].day,'2026-10-04');
const lock=startLater.rows[22];
const movedStart=planner.schedule(lessons,c,{[lock.key]:lock.day});
assert.equal(movedStart.byKey[lock.key].day,lock.day);
assert.equal(movedStart.errors.length,0);
assert.equal(planner.schedule(lessons,{...c,events:[]},{}).reviews.length,0);
console.log('Verified lesson titles, content, figures and linked sessions for all six grades.');
