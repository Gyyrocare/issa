const assert=require("node:assert/strict"),fs=require("fs"),vm=require("vm");
const json=name=>JSON.parse(fs.readFileSync("App/"+name+".json","utf8"));
const db={words:json("words"),sentences:json("sentences"),course:json("course")};
for(const [list,field,min] of [[db.words,"w",600],[db.sentences,"text",200]]) {
    assert(list.length>=min);
    assert.equal(new Set(list.map(o=>o[field].toLowerCase())).size,list.length);
    assert(list.every(o=>o.source&&o.rule&&[1,2,3].includes(o.level)));
    console.log(field,list.length);
}
const e={DATA:db}; vm.runInNewContext(fs.readFileSync("App/Engine.js","utf8"),e);
for(let s=0;s<200;s++) assert(e.plan(s).every(i=>i>=0&&i<15));
const clips=db.course.listening.filter(o=>!o.year);
assert.equal(new Set(clips.map(c=>c.id)).size,30);
for(const c of clips) {
    assert.equal(new Set(c.choices).size,3);
    assert(fs.statSync("App/Luisteren/"+c.id+".m4a").size>10000);
}
for(const level of [1,2,3]) assert.equal(clips.filter(c=>c.level===level).length,10);
const kinds=new Set();
for(let g=0;g<15;g++)for(let l=1;l<=3;l++)for(let i=0;i<250;i++) {
    const q=e.exercise(g,l,db);
    kinds.add(q.kind);
    if(g===14) {
        const c=db.course.listening.find(o=>o.id===q.clip);
        assert.equal(q.audio,c.story+" "+c.question);
        assert.equal(q.answer,c.choices[0]);
        assert.equal(q.kind,"listen");
        assert.equal(c.level,l);
    }
    assert(q.prompt&&q.answer&&q.hint&&q.source,JSON.stringify(q));
    if(q.choices.length) assert(q.choices.includes(q.answer)&&q.choices.length>=2);
    if(q.kind==="order") assert.equal(q.items.slice().sort().join(" "),q.answer.split(" ").sort().join(" "));
    if(g===5) assert.equal(q.face.replace("___",q.answer),q.audio);
    if(q.kind==="number") assert(/^\d+$/.test(q.answer));
    if(g===2||g===3) {
        const [a,op,b,,c]=q.face.replace("□",q.answer).split(" ");
        const calc={"+":+a + +b,"−":a-b,"×":a*b,":":a/b}[op];
        assert.equal(calc,Number(c||q.answer));
        assert(calc>=0&&calc<=100);
    }
    if(g===12) assert(/^(?:[1-9]|1[012]):(00|15|30|45)$/.test(q.answer));
}
console.log("11250 cards",...kinds);
let state=e.startState();
const q=e.exercise(0,1,db);
for(let i=0;i<3;i++) e.record(state,q,0,false,0);
assert.equal(state.stats[0].level,2);
e.record(state,q,2,false,0);
assert.equal(state.stats[0].level,1);
for(const day of [1,3,7,14]){
    assert.equal(state.queue[0].day,day);
    const card=e.nextCard(state,-2,0,day,db,-1);
    assert(card.review);
    const call=answer=>JSON.parse(e.respond(JSON.stringify({action:"check",state,card,answer,mistakes:0,help:false,today:day})));
    assert(!call("wrong").right);
    state=call(q.answer).state;
}
assert.equal(state.queue.length,0);
console.log("Scheduling and levels OK");
// Simulate the app boundary. Only JSON can survive between calls.
let current=e.startState();
const covered=new Set();
function send(action,fields){
    const r=JSON.parse(e.respond(JSON.stringify({state:current,action,mode:-1,theme:-1,...fields})));
    current=r.state;
    return r;
}
for(let today=0;today<200;today++) {
    for(let index=0;index<12;index++) {
        const {card}=send("next",{today,index});
        covered.add(card.game);
        const wrong=index===5&&today%4===0;
        if(wrong) {
            assert(!send("check",{today,card,answer:"!"}).right);
            assert(current.queue.some(r=>r.day===today+1&&JSON.stringify(r.card)===JSON.stringify(card)));
        }
        assert(send("check",{today,card,answer:card.answer,mistakes:wrong?2:0,help:wrong,seconds:34}).right);
    }
    send("finish",{today});
    assert.equal(current.sessions,today+1);
}
assert.equal(covered.size,15);
assert(current.readings.length);
assert.equal(Object.values(current.stats).reduce((a,b)=>a+b.total,0),2400);
assert.equal(send("finish",{today:201}).state.sessions,200);
db.course.themes.push({title:"Test",source:"extra",cards:[["A","B","C","D","E","F"]]});
assert.equal(send("next",{mode:9,theme:1,index:0,today:201}).card.answer,"C");
console.log("200 sessions / 2400 responses / 15 games / new JSON theme OK");

const {listening,little,voice}=db.course;
const names=[...little,...listening].map(o=>o.id).concat(Object.keys(voice));
assert.equal(names.length,207);
assert.equal(new Set(names).size,names.length);
for(const id of names) assert(fs.statSync("App/Luisteren/"+id+".m4a").size>4000);
for(const c of little.concat(listening)) assert.equal(new Set(c.choices).size,3);
for(const year of [0,2,3,4]){
    let state=e.startState();
    for(let i=0;i<480;i++){
        const card=e.nextCard(state,-1,i%12,1,db,-1,year);
        assert.equal(card.kind==="little",year===0);
        if(!year) assert(card.audio && card.clip && card.choices.includes(card.answer));
        if(card.game===14) assert.equal(listening.find(x=>x.id===card.clip).year||2,year);
        if(card.game===19) assert(year>=3 && Number(card.answer)<= (year===3?1000:10000));
        e.record(state,card,0,false,1);
    }
    assert(state.stats[year===0?18:14].total>=80);
    if(year>=3) assert(state.stats[19].total>=100);
}
console.log("4 tracks / 207 recordings / 1920 additional cards OK");
