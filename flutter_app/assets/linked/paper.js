
'use strict';
// Shared A4 measurements from PaperLayout. The preview and download use the same pages.
let papers=[];
const paperId=annual=>annual?db.annualPaper:db.dailyPaper;
const selectedPaper=annual=>papers.find(p=>p.id===paperId(annual))||papers[annual?2:1];
function thumb(p,annual){
  const id=(annual?'year-':'day-')+p.id;
  return window.BUNDLE?.thumbs[id]||'../gallery/'+id+'.webp';
}
function gallery(scope){
  const annual=scope==='annual';
  const tiles=papers.map(p=>{
    const selected=p.id===paperId(annual);
    return `<button type="button" class="designTile ${selected?'picked':''}" data-a="style:${p.id}:${scope}" aria-pressed="${selected}"><img alt="" loading="lazy" src="${thumb(p,annual)}"><span>${esc(p.name)}</span>${selected?ic('check',19):''}</button>`;
  });
  popup('تصميم الورقة',`<p>${annual?'الخطة السنوية':'الخطة اليومية'} · ${ar(papers.length)} تصميمًا</p><div class="allDesigns">${tiles.join('')}</div>`,
    btn('proof:'+scope,'eye','العودة إلى المعاينة','outline'),null,true);
}
const loadPic=async src=>{const img=new Image();img.src=src;await img.decode();return img};
// null omits both date columns. Empty strings reserve room for handwritten dates.
function paperData(year,topic=lesson,days=[first.day,second.day]){
  const model=plan.edits[topic.id]?.style||host?.model||content.lessons[topic.id].default;
  return {year,p:selectedPaper(year),items:year?[]:lessonParts(topic),lesson:topic,days,teacher:db.teacher,group:db.group,school:db.school,model:content.models[model],
    grade:gradeTitle(grade()),start:config().start,end:table.end,sample:config().sample||activeEvents(config()).some(e=>e.demo),available:table.days.length,count:lessons.length,weeks:year?annualWeeks():[]};
}
function courseData(topic,manual){
  return paperData(false,topic,manual?['','']:null);
}
function annualWeeks(){
  const weeks=[];
  for(const d of listDays(config().start,table.end)){
    const m=d.slice(0,7),last=weeks.at(-1);
    if(!last||m!==last.month||wd(d)===0)weeks.push({month:m,index:last?.month===m?last.index+1:1,start:d,end:d,items:[],breaks:new Set(),days:0});
    const w=weeks.at(-1),r=table.byDay[d];w.end=d;
    if(!config().days.includes(wd(d)))continue;
    if(table.days.includes(d))w.days++;
    if(r)w.items.push(r.l.title+'  /  '+r.l.chapterName+'  /  '+sessionTitle(r.i)+'  /  '+fmt(d));
    for(const event of table.blocked[d]||[]){
      if(event.type==='review'){
        const dates=event.days.filter(s=>s.slice(0,7)===m&&shift(s,-wd(s))===shift(d,-wd(d)));
        w.breaks.add(event.name+'  /  '+reviewRange({days:dates}));
      }else w.breaks.add(event.name);
    }
  }
  return weeks;
}
const mathRuns=s=>s.replace(/\u2066([^\u2069]*)\u2069|\(?[+−]?[٠-٩0-9]+(?:[٫.][٠-٩0-9]+)?\)?(?: *[−+×÷=<>] *\(?[+−]?[٠-٩0-9]+(?:[٫.][٠-٩0-9]+)?\)?)+|[+−][٠-٩0-9]+/g,(m,v)=>'\u2066\u202d'+(v??m)+'\u202c\u2069');
const paperWidth=595.28,paperHeight=841.89;
async function paperArtwork({p,year}){
  const source=p.full?(window.BUNDLE?.folios[p.id]||'../folio/'+p.id+'.webp'):(year&&p.cover||p.top);
  return Promise.all([loadPic(source),p.bottom?loadPic(p.bottom):null,document.fonts.load('400 12px Alexandria'),document.fonts.load('700 12px Alexandria')]);
}
async function paperPages(data,scale=3,firstOnly=false,{artwork,offset=0,quality}={}){
  const {year,p,items,lesson:l,days,teacher,group,model,grade,school}=data;
  const [main,deep,accent,fill,light,line]=p.colors;
  const W=paperWidth,H=paperHeight,limit=H-(p.full?55.5:24),ink='#222321',white='#fff';
  const [art,footer]=artwork||await paperArtwork(data);
  const figs={};
  if(!year)for(const r of items)if(r.figure&&!r.hidden)figs[r.id]=await loadPic(figures[r.figure]||'../talk/'+r.figure+'.webp');
  const canvas=document.createElement('canvas');canvas.width=Math.round(W*scale);canvas.height=Math.round(H*scale);
  const g=canvas.getContext('2d',{alpha:false});
  g.scale(canvas.width/W,canvas.height/H);g.direction='rtl';g.textBaseline='middle';
  const pages=[];
  function font(s,bold){g.font=(bold?'700 ':'400 ')+s+'px Alexandria, Readex, sans-serif'}
  function wrap(txt,width,s,bold=false){
    font(s,bold);
    const a=[];
    for(const par of mathRuns(String(txt)).split('\n')){
      let row='';
      for(const token of par.match(/\u2066[^\u2069]*\u2069|[^\s\u2066]+| +/gu)||[]){
        if(row&&g.measureText(row+token).width>width){a.push(row.trim());row=''}
        if(!row&&!token.trim())continue;
        if(g.measureText(token).width>width){
          for(const ch of token){
            if(row&&g.measureText(row+ch).width>width){a.push(row);row=''}
            row+=ch;
          }
        }else row+=token;
      }
      a.push(row.trim());
    }
    return a;
  }
  const text=(lines,x,y,w,size,bold=false,color=ink,center=false)=>{
    font(size,bold);g.fillStyle=color;g.textAlign=center?'center':'right';
    if(!Array.isArray(lines))lines=[String(lines)];
    lines.forEach((t,i)=>{if(t)g.fillText(t,x+w*(center?.5:1),y+size*(.66+i*1.32),w)});
  };
  function box(x,y,w,h,c,stroke){
    g.fillStyle=c;g.fillRect(x,y,w,h);
    if(stroke){g.lineWidth=.5;g.strokeStyle=stroke;g.strokeRect(x,y,w,h)}
  }
  function grid(cells,color=ink,stroke=line,minimum=18){
    let h=minimum;
    const fields=cells.map(([v,w,bg,bold])=>{
      const a=wrap(v,w-12,9.7,bold);
      h=Math.max(h,a.length*9.7*1.32+7);
      return {a,w,bg,bold};
    });
    return {h,draw(y){
      let x=W;
      for(const f of fields){
        x-=f.w;box(x,y,f.w,h,f.bg,stroke);text(f.a,x+6,y+3,f.w-12,9.7,f.bold,color);
      }
    }};
  }
  function session(i){
    const widths=days?[144,167,W-501]:[232,210,W-442];
    const names=['الصف / الشعبة','الفصل / الدرس','الحصة'];
    const values=[grade+'  /  '+(group||'ــــ'),ar(l.chapter)+'  /  '+(l.lesson?ar(l.lesson):l.kind),sessionTitle(i)];
    if(days){
      const date=days[i-1];
      widths.unshift(82,108);
      names.unshift('اليوم','التاريخ');
      values.unshift(date?weekdays[wd(date)]:'',date?fmt(date,true):'');
    }
    return [grid(names.map((n,j)=>[n,widths[j],fill,true]),deep),grid(values.map((v,j)=>[v,widths[j],white,j===values.length-1]),main)];
  }
  function section(n,label,compact){
    return {h:compact?21:25,draw(y){
      const v=y+(compact?1:4);
      g.fillStyle=fill;g.beginPath();g.moveTo(0,v+18);g.quadraticCurveTo(90,v+22,170,v+7);
      g.bezierCurveTo(239,v-5,347,v+2,405,v+1);g.lineTo(W,v+1);g.lineTo(W,v+19);g.lineTo(0,v+19);g.fill();
      g.fillStyle=main;g.beginPath();g.arc(W-14,v+10,9,0,Math.PI*2);g.fill();
      text(ar(n),W-23,v+3.3,18,10,true,white,true);text(label,5,v+2,W-34,10.7,true,main);
    }};
  }
  function dayBlocks(compact){
    const out=[],sz=compact?9.8:11.5,pad=compact?2:4.6;
    for(const i of [1,2]){
      const list=items.filter(r=>!r.hidden&&r.s===i);
      let head=session(i);
      if(i===1&&list.slice(0,4).map(r=>r.id).join()==='goal,idea,materials,words'&&list.slice(0,4).every(r=>r.text.length<250)){
        const a=list.splice(0,4);
        for(const k of [0,1])head.push(grid([a[k],a[k+2]].map(r=>[r.title+'  /  '+r.text,W/2,light,false])));
      }
      out.push(head);
      let hasTeach=false,hasPractice=false;
      for(const r of list){
        const parts=[];
        const single=['warm','assess','extend'].includes(r.id);
        if(single)parts.push(section({warm:1,assess:4,extend:5}[r.id],r.title,compact));
        if(i===1&&!hasTeach&&['learn','example','check','talk','reteach','home'].includes(r.id)){
          parts.push(section(2,'التدريس (الشرح والتفسير)',compact));hasTeach=true;
        }
        if(i===2&&!hasPractice&&!single){parts.push(section(3,'التدريب',compact));hasPractice=true}
        const valueW=W-22-(single?0:108),a=single?[]:wrap(r.title,101,sz,true);
        const fig=figs[r.id];
        const lines=fig?[]:wrap(r.text||'……………………',valueW,sz);
        const figScale=fig?Math.min(valueW/fig.naturalWidth,sz/14,220/fig.naturalHeight):0;
        do {
          const slice=lines.splice(0,27);
          const h=Math.max(a.length*sz*1.32,fig?fig.naturalHeight*figScale:slice.length*sz*1.32)+2*pad;
          const step={h,draw(y){
            if(['ex1','ex2','example'].includes(r.id))box(0,y,W,h,main+'13');
            if(!single)text(a,W-117,y+pad,108,sz,true,main);
            if(fig)g.drawImage(fig,11+valueW-fig.naturalWidth*figScale,y+pad,fig.naturalWidth*figScale,fig.naturalHeight*figScale);
            else text(slice,11,y+pad,valueW,sz);
            box(0,y+h-.25,W,.5,'#d8d9d8');
          }};
          out.push([...parts.splice(0),step]);
        }while(lines.length);
      }
    }
    return out;
  }
  function start(n){
    box(0,0,W,H,white);
    const split=art.height*114/184;
    if(p.full){
      g.drawImage(art,0,0,art.width,split,0,0,W,86);
      g.drawImage(art,0,split,art.width,art.height-split,0,H-52.5,W,52.5);
    }else if(footer)g.drawImage(footer,0,H-21,W,21);
    else box(0,H-3,W,3,main);
    text(ar(n+offset),11,H-(p.full?25:15),W-22,9,p.full,p.full?white:main,true);
    if(!year){
      const base=p.full?86:p.illustrated?0:18;
      const width=p.illustrated?345:W-20,x=(W-width)/2;
      const subject=wrap('موضوع الدرس  /  '+l.title,width,14,true);
      const meta=[model,l.chapterName];
      if(n===1){
        meta.push('المعلم  '+(teacher||'ــــــــــ'));
        if(school)meta.push(school);
        if(l.book)meta.push('صفحات الكتاب  '+(l.id==='6.1.3'?'١٤ إلى ١٦':ar(l.book)));
        if(l.record)meta.push('صفحة السجل  '+ar(l.record));
      }
      const detail=wrap(meta.join('     '),W-24,8.8),y=base+39+subject.length*14*1.32;
      if(!p.full)g.drawImage(art,0,0,W,p.illustrated?y:base);
      text('الخطة اليومية لمادة الرياضيات'+(n>1?'  /  تابع':''),x,base+7,width,13,true,deep,true);
      text(subject,x,base+28,width,14,true,main,true);
      text(detail,12,y+1,W-24,8.8,false,main,true);
      return y+detail.length*8.8*1.32+7;
    }
    let y=0;
    const put=b=>{b.draw(y);y+=b.h};
    const title='الخطة السنوية لمادة الرياضيات';
    if(n===1||p.full||p.illustrated){
      if(!p.full)g.drawImage(art,0,0,W,p.illustrated?80:39);
      if(!p.full&&!p.illustrated){box(0,39,W,65,light);box(0,104,W,2,accent)}
      text(title,11,p.full?89:p.illustrated?14:46,W-22,16,true,deep,true);
      text(grade,11,p.full?112:p.illustrated?46:71,W-22,p.full?13:p.illustrated?12:11,true,main,true);
      y=p.full?138:p.illustrated?81:106;
    }else put(grid([[title+'  /  '+grade,W,light,true]]));
    if(teacher||school)put(grid([[[teacher?'المعلّم   /   '+teacher:'',school].filter(Boolean).join('     '),W,light,true]],main));
    if(n===1){
      put(grid([['بداية الدوام  /  '+fmt(data.start,true),W/2,white,true],['نهاية الدوام  /  '+fmt(data.end,true),W/2,white,true]]));
      put(grid([[ar(data.count)+' موضوعًا على '+ar(data.available)+' يومًا متاحًا'+(data.sample?'   /   مثال بتواريخ افتراضية':''),W,light]]));
    }
    put(grid([['الشهر',101,main,true],['الأسبوع',117,main,true],['فقرات الخطة',W-218,main,true]],white,main,25));
    return y;
  }
  // Bulk jobs keep compressed blobs only. A canvas is released before the next topic.
  async function finish(){
    if(!quality){pages.push(canvas.toDataURL('image/jpeg',.945));return}
    const image=await new Promise(resolve=>canvas.toBlob(resolve,'image/jpeg',quality));
    if(!image)throw new Error('JPEG encoding failed');
    pages.push(image);
  }
  let y=start(1);
  if(year){
    for(const w of data.weeks){
      const shade=w.index%2===0?light:white;
      const range=fmt(w.start)+(w.start===w.end?'':' – '+fmt(w.end));
      const detail=[...w.items,...w.breaks].join('\n')||(w.days?'أيام احتياط للتعويض':'لا توجد حصص في هذه الأيام');
      const week=label=>grid([[label?monthTitle(w.month):'',101,fill,true],['الأسبوع '+grades[w.index]+'\n'+range,117,shade,true],[detail,W-218,shade]],deep,label?accent:line,30);
      let row=week(w.index===1);
      if(y+row.h>limit){await finish();if(firstOnly){canvas.width=1;return pages;}y=start(pages.length+1);row=week(true)}
      row.draw(y);y+=row.h;
    }
  }else{
    const height=arr=>arr.reduce((h,b)=>h+b.h,0);
    let blocks=dayBlocks(false);
    if(y+height(blocks.flat())>limit)blocks=dayBlocks(true);
    for(const block of blocks){
      if(y+height(block)>limit){await finish();if(firstOnly){canvas.width=1;return pages;}y=start(pages.length+1)}
      for(const b of block){b.draw(y);y+=b.h}
    }
  }
  await finish();canvas.width=1;canvas.height=1;
  return pages;
}
// One JPEG image per A4 page, with explicit byte offsets for the PDF cross-reference table.
function createPlanPdf(images,scale=3){
  const width=Math.round(paperWidth*scale),height=Math.round(paperHeight*scale);
  const chunks=[],offsets=[0],encoder=new TextEncoder();
  let n=0;
  function write(s){const bytes=typeof s==='string'?encoder.encode(s):s;chunks.push(bytes);n+=bytes.size??bytes.length}
  function obj(id,s){offsets[id]=n;write(id+' 0 obj\n'+s+'\nendobj\n')}
  write('%PDF-1.4\n%âãÏÓ\n');
  obj(1,'<< /Type /Catalog /Pages 2 0 R >>');
  obj(2,`<< /Type /Pages /Count ${images.length} /Kids [${images.map((_,i)=>(3+i*3)+' 0 R').join(' ')}] >>`);
  images.forEach((jpeg,i)=>{
    const id=3+i*3;
    const cmd='q 595.28 0 0 841.89 0 0 cm /Sheet Do Q\n';
    obj(id,`<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595.28 841.89] /Resources << /XObject << /Sheet ${id+2} 0 R >> >> /Contents ${id+1} 0 R >>`);
    obj(id+1,`<< /Length ${cmd.length} >>\nstream\n${cmd}endstream`);
    offsets[id+2]=n;
    write(`${id+2} 0 obj\n<< /Type /XObject /Subtype /Image /Width ${width} /Height ${height} /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length ${jpeg.size} >>\nstream\n`);
    write(jpeg);write('\nendstream\nendobj\n');
  });
  const start=n;
  write(`xref\n0 ${offsets.length}\n0000000000 65535 f \n`);
  for(const pos of offsets.slice(1))write(String(pos).padStart(10,'0')+' 00000 n \n');
  write(`trailer\n<< /Size ${offsets.length} /Root 1 0 R >>\nstartxref\n${start}\n%%EOF\n`);
  return new Blob(chunks,{type:'application/pdf'});
}
