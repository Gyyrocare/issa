// Local JavaScriptCore module. No network, eval or external dependencies.
"use strict";
const int = (a,b) => a+Math.floor(Math.random()*(b-a+1));
const pick = xs => xs[int(0,xs.length-1)];
function shuffled(xs) {
    const a=xs.slice();
    for(let i=a.length-1;i>0;i--) {
        const j=int(0,i);
        [a[i],a[j]]=[a[j],a[i]];
    }
    return a;
}
const range = n => Array.from({length:n},(_,i)=>i);
const months="januari februari maart april mei juni juli augustus september oktober november december".split(" ");
const days=[31,28,31,30,31,30,31,31,30,31,30,31];
const pad=n=>String(n).padStart(2,"0");
const norm=s=>String(s).trim().toLowerCase().replace(/\s+/g," ").replace(/[.!?]$/,"");
function exercise(g,l,db,theme=-1,year=2) {
    const {words,sentences,course}=db;
    const q={game:g,level:l,kind:"number",prompt:"",face:"",answer:"",hint:"",
        choices:[],items:[],audio:"",source:course.games[g][3]};
    function make(prompt,face,result,hint,options,kind) {
        Object.assign(q,{prompt,face:String(face),answer:String(result),hint});
        if(options) {
            q.choices=shuffled([...new Set([q.answer,...options.map(String)])]);
            q.kind="choice";
        }
        if(kind) q.kind=kind;
        return q;
    }
    const max=[0,20,60,99][l], n=int(1,max);
    const t=Math.floor(n/10),u=n%10;
    switch(g) {
    case 0:
        if(int(0,1)) return make("Bouw dit getal.",n,n,"Een groene staaf is tien. Een stip is één.",null,"blocks");
        q.items=[String(t),String(u)];
        return make("Welk getal zie je?","",n,"Tel eerst de staven per tien. Tel dan de stippen erbij.",null,"count");
    case 1: {
        const b=int(0,max), step=pick(l===1?[1,2]:[1,2,10,20]);
        const start=int(0,100-4*step), place=int(1,3);
        switch(int(0,3)) {
        case 0:return make("Kies het juiste teken.",n+"  □  "+b,n===b?"=":n>b?">":"<","De open kant wijst naar het grootste getal.",["<","=",">"]);
        case 1:return make("Even of oneven?",n,n%2?"oneven":"even","Maak groepjes van twee. Blijft er eentje over?",["even","oneven"]);
        case 2:{
            q.items=shuffled(range(max+1)).slice(0,4).map(String);
            const up=int(0,1);
            return make(up?"Van klein naar groot.":"Van groot naar klein.","",q.items.slice().sort((x,y)=>up?x-y:y-x).join(" "),"Kijk eerst naar de tientallen.",null,"order");
        }
        default:
            q.items=range(5).map(i=>i===place?"?":String(start+i*step));
            return make("Welk getal ontbreekt?",q.items.join(" · "),start+place*step,"Spring telkens "+step+" verder.",null,"axis");
        }
    }
    case 2: {
        let a,b,sub=int(0,1);
        if(l===1) { a=int(1,9); b=int(1,10-a); if(sub) a+=b; }
        if(l===2) { b=int(2,9); a=sub?int(11,9+b):int(11-b,9); }
        if(l===3) {
            a=int(11,89); b=int(1,sub?a:100-a);
            if(int(0,3)===0) {a=10*int(1,8); b=10*int(1,sub?a/10:10-a/10);}
            if(a%10||b%10) q.source="extra";
        }
        const sign=sub?" − ":" + ",answer=sub?a-b:a+b;
        const jump=sub?a%10:10-a%10;
        const hint=jump>0&&jump<b?a+sign+jump+" = "+(sub?a-jump:a+jump)+". Nog "+(b-jump)+(sub?" eraf.":" erbij."):"Tel in stapjes. Gebruik je vingers of teken stippen.";
        if(l===3 && int(0,3)===0) return make("Vul het getal in.",a+sign+"□ = "+answer,b,"Reken terug vanaf "+answer+".");
        return make("Reken uit.",a+sign+b,answer,hint);
    }
    case 3: {
        const k=pick(l===1?[1,2]:[1,2,5,10]),f=int(0,10),p=k*f;
        q.items=[String(f),String(k)];
        if(l>1&&int(0,1)) return make("Hoeveel groepjes?",p+" : "+k,f,"Tel per "+k+" tot "+p+".",null,"groups");
        if(l===3&&int(0,1)) return make("Wat ontbreekt?","□ × "+k+" = "+p,f,"Deel "+p+" door "+k+".");
        return make("Hoeveel samen?",f+" × "+k,p,"Tel "+f+" keer "+k+".",null,"groups");
    }
    case 4: {
        const a=int(2,l===1?10:20),b=int(1,a),k=pick([2,5,10]),f=int(1,9);
        let stories=[
            ["Ina heeft "+a+" knikkers. Ze krijgt er "+b+" bij.",a+b,"Je krijgt er iets bij. Tel op."],
            ["Er zijn "+a+" vogels. Er vliegen er "+b+" weg.",a-b,"Er gaan vogels weg. Trek af."]];
        if(l>1) stories.push(["Er staan "+f+" manden met elk "+k+" appels.",f*k,"Tel per "+k+"."],
            ["Verdeel "+f*k+" koekjes eerlijk over "+k+" kinderen.",f,"Deel door "+k+"."]);
        if(l===3) stories.push(["Bo heeft "+2*f+" sokken. Hoeveel paren zijn dat?",f,"Een paar is twee."],
            ["Verdubbel "+a+". Doe er dan "+b+" bij.",2*a+b,"Tel eerst "+a+" en "+a+" samen."]);
        const i=int(0,stories.length-1),[story,result,hint]=stories[i];
        return make(i===3?"Hoeveel krijgt elk kind?":i===1?"Hoeveel blijven er over?":i>=4?"Los op.":"Hoeveel in totaal?",story,result,hint);
    }
    case 5: {
        const rules={"aai|ooi|oei":["aai","ooi","oei"],"eeuw|ieuw":["eeuw","ieuw"],"g/ch":["ch","g"],"gt/cht":["cht","gt"],
            "ng/nk":["ng","nk"],"ij/ei":["ij","ei"],"ou/au":["ou","au"],"ui|eu|oe":["ui","eu","oe"],
            "kort|lang":["aa","ee","oo","uu","a","e","i","o","u"]};
        const family=pick(Object.keys(rules)),choices=rules[family];
        const allowed=words.filter(o=>family.split("|").includes(o.rule)&&choices.some(c=>o.w.includes(c)));
        const pool=allowed.filter(o=>o.level<=l);
        const {w,source}=pick(pool.length?pool:allowed);
        const part=choices.find(c=>w.includes(c));
        q.audio=w; q.source=source;
        const opts=choices.length>3?shuffled(choices.filter(x=>x!==part)).slice(0,3):choices;
        return make("Luister. Welke letters ontbreken?",w.replace(part,"___"),part,"Zeg het woord traag. Het is "+w+".",opts);
    }
    case 6: {
        if(l>1&&int(0,3)===0) {
            const w=pick(["straat","stroom","klas","krant","stoel","kast","melk","worst","haas","fiets","boom","lamp","vis","plant","strook"]);
            const pattern=w.replace(/aa|oo|oe|ie|[aeiou]/g,"K").replace(/[a-z]/g,"M");
            q.source="G7";
            return make("Kies het schema. K is een klinker. M is een medeklinker.",w,pattern,"Een klank zoals aa of oe telt als één K.",["MMKM","MMKMM","MMMKM","MKMM"]);
        }
        if(int(0,1)) {
            const parts=pick(course.compounds).split("+");
            return make("Maak één woord.",parts.join(" + "),parts.join(""),"Schrijf beide woorden aan elkaar.",null,"text");
        }
        let {w}=pick(words.filter(o=>o.rule==="groep"&&o.level<=l+1));
        q.audio=w;
        const group=w.match(/^(schr|sch|str|spr|[^aeiou]{2})/);
        if(group) return make("Hoe begint het woord?", "___"+w.slice(group[0].length),group[0],"Het woord is "+w+".",["str","sch","spr"]);
        return make("Schrijf het woord.","🎧",w,"Kijk goed. Het woord is "+w+".",null,"text");
    }
    case 7: {
        const phrase=l===3&&int(0,2)===0;
        const token=pick((phrase?sentences:words).filter(o=>o.level<=l));
        q.audio=token.w||token.text;
        return make(phrase?"Schrijf de zin.":"Schrijf het woord.","🎧",q.audio,"Het begint met "+q.audio.slice(0,2)+"…",null,"text");
    }
    case 8: {
        if(int(0,2)===0) {
            const phrase=pick(sentences.filter(s=>s.level<=l)).text;
            q.items=shuffled(phrase.split(" "));
            q.source="extra";
            return make("Zet de zin in de juiste volgorde.","",phrase,"Begin met de hoofdletter. Eindig met een punt.",null,"order");
        }
        const [story,question,answer,...others]=pick(course.stories.slice(0,3*l));
        return make(question,story,answer,"Lees de tekst nog eens rustig.",others,"read");
    }
    case 9: {
        const set=theme<0?pick(course.themes):course.themes[theme];
        const [icon,prompt,answer,b,c,hint]=pick(set.cards);
        q.source=set.source;
        return make(prompt,icon,answer,hint,[b,c]);
    }
    case 10: {
        const i=int(0,11),y=int(2026,2032),d=int(1,days[i]);
        if(l===3&&int(0,1)) {
            const date=m=>pad(d)+"/"+pad(m+1)+"/"+y;
            return make("Kies de juiste datum.",d+" "+months[i]+" "+y,date(i),"Januari is maand 1.",shuffled(range(12).filter(j=>j!==i&&days[j]>=d)).slice(0,2).map(date));
        }
        if(l>=2&&int(0,1)) return make("Hoeveel dagen telt deze maand?",months[i],i===1?"28 of 29":days[i],"Februari is de kortste maand.",["28 of 29","30","31"]);
        if(int(0,3)===0) return make("Vul aan.",...pick([["1 week = □ dagen",7,"Tel van maandag tot zondag."],["1 jaar = □ maanden",12,"Tel van januari tot december."],["4 weken = □ dagen",28,"Tel vier keer zeven."]]));
        const j=(i+1)%12;
        return make("Welke maand ontbreekt?",months[i]+" · ? · "+months[(i+2)%12],months[j],"Tel verder vanaf januari.",shuffled(months.filter(m=>m!==months[j])).slice(0,2));
    }
    case 11: {
        if(l>1&&int(0,2)===0) {
            const weight=int(1,5), more=int(1,5);
            return make("Hoe zwaar is de mand?","⚖️  De mand weegt evenveel als "+weight+" kg en "+more+" kg samen.",weight+more,"Tel de twee gewichten op. Geef je antwoord in kg.");
        }
        if(int(0,3)===0) {
            const [item,unit,answer]=pick([["een bad","liter","meer"],["een theelepel","liter","minder"],["een fiets voor volwassenen","meter","meer"],["een potlood","meter","minder"]]);
            return make("Meer of minder dan één "+unit+"?",item,answer,"Denk aan een volle fles of een lange meetlat.",["meer","minder"]);
        }
        if(l>1&&int(0,1)) {
            q.source="extra";
            const meters=int(1,5);
            return make("Hoeveel centimeter?",meters+" m",100*meters,"Eén meter is honderd centimeter.");
        }
        const [face,result,hint]=pick([["Een fles water van 1 …","l","Je meet de inhoud."],["Een zak aardappelen van 5 …","kg","Je weegt de zak."],["Een deur van 2 … hoog","m","Meet de hoogte."],["Een potlood van 15 …","cm","Gebruik een korte meetlat."]]);
        if(result==="cm") q.source="extra";
        return make("Kies de juiste maat.",face,result,hint,["m","l","kg","cm"]);
    }
    case 12: {
        const h=int(1,12),m=pick(l===1?[0]:l===2?[0,30]:[0,15,30,45]),next=h%12+1;
        const label=m===0?h+" uur":m===15?"kwart over "+h:m===30?"half "+next:"kwart voor "+next;
        return make("Zet de klok juist.",label,h+":"+pad(m),"De grote wijzer toont de minuten.",null,"clock");
    }
    case 14: {
        const clip=pick(course.listening.filter(o=>o.level===l&&(o.year||2)===year));
        q.clip=clip.id;
        q.audio=clip.story+" "+clip.question;
        return make("Luister en kies.",clip.icon,clip.choices[0],clip.question,clip.choices.slice(1),"listen");
    }
    case 15: case 16: case 17: case 18: {
        const c=pick(course.little.filter(x=>x.game===g));
        q.clip=c.id;
        q.audio=c.audio;
        const opts=shuffled(c.choices.slice(1)).slice(0,l===1?1:2);
        return make(course.games[g][0],c.face,c.choices[0],c.word,opts,"little");
    }
    case 19: {
        const limit=year===4?10000:1000;
        const a=int(100,limit/2), b=int(10,a-1), x=int(2,9), y=int(2,year===4?25:10);
        switch(int(0,l+2)){
        case 0: return make("Tel op.",a+" + "+b,a+b,"Tel eerst de honderdtallen op.");
        case 1: return make("Trek af.",a+" − "+b,a-b,"Splits het tweede getal.");
        case 2: return make("Reken uit.",x+" × "+y,x*y,"Tel gelijke groepjes op.");
        case 3: return make("Verdeel eerlijk.",x*y+" : "+x,y,"Welke tafel past hierbij?");
        case 4: {
            const left=int(1,x);
            return make("Hoeveel blijven er over?",x+" dozen met elk "+y+" peren. Je eet "+left+" peren op.",x*y-left,"Vermenigvuldig eerst. Trek dan af.");
        }
        default:
            if(year===4) {
                const den=pick([3,4,5,8]), num=int(1,den-1);
                return make("Bereken het deel.",num+"/"+den+" van "+den*y,num*y,"Deel door de noemer en vermenigvuldig met de teller.");
            }
            return make("Hoeveel centimeter?",x+" m en "+y+" cm",100*x+y,"Een meter is honderd centimeter.");
        }
    }
    case 13:
        return make("Betaal gepast.",n+" euro",n,"Gebruik eerst de grootste biljetten die passen.",null,"cash");
    }
}

// The day number is supplied by the device using local calendar dates.
function plan(session) {
    const phase=Math.min(3,Math.floor(session/50));
    const pool=[[0,1,2,3,4],[2,3,0,1,4],[3,10,11,2,4],[12,13,11,10,4]][phase];
    const discovery=[[0,1,5,8,9],[2,3,5,6,7],[3,6,10,11,7],[12,13,4,11,10]][phase];
    return [pool[session%5], [5,6,7,9,8][session%5], discovery[(session+Math.floor(session/5))%5],8];
}
function nextCard(state,mode,index,today,db,theme,year=2) {
    const due=state.queue.filter(r=>r.day<=today).sort((a,b)=>a.day-b.day);
    if((mode===-2||mode===-1&&index%3===0)&&due.length)
        return {...due[0].card,review:true};
    const cycle=year===0?[15,16,15,17,18,16]:year>2?[14,19,7,14,19,8,14,6,19,14,5,9]:null;
    const game=mode>=0?mode:cycle?cycle[index%cycle.length]:
        index%4===1?14:plan(state.sessions)[Math.floor(index/3)%4];
    const stat=state.stats[game];
    const level=stat?stat.level:1;
    if(game===14||game>=15&&game<=18) {
        const pool=game===14?db.course.listening.filter(o=>(o.year||2)===year):
            db.course.little.filter(o=>o.game===game);
        // Prefer unseen stories, then return to them with a different question.
        const recent=state.recent.slice(0,6).join("|");
        const fresh=pool.filter(o=>!recent.includes(o.story||o.word));
        const available=fresh.length?fresh:pool;
        // Keep earlier comprehension skills in rotation after a level increase.
        const target=game===14 && stat && stat.total%3===2 ? int(1,level) : level;
        const ranked=available.filter(o=>!o.level||o.level===target);
        const c=pick(ranked.length?ranked:available);
        const subset=game===14?{listening:[c]}:{little:[c]};
        return exercise(game,c.level||level,{...db,course:{...db.course,...subset}},theme,year);
    }
    let q;
    for(let i=0;i<12;i++){
        const cap=mode===-1&&state.sessions<50&&[0,1,2,3,4].includes(game)?1:3;
        q=exercise(game,Math.min(level,cap),db,theme,year);
        if(!state.recent.includes(key(q))) break;
    }
    return q;
}
const key=q=>[q.game,q.prompt,q.face,q.audio,q.answer].join("|");
function record(state,q,mistakes,help,today,seconds) {
    const s=state.stats[q.game]||(state.stats[q.game]={level:1,streak:0,total:0,correct:0});
    const clean=!mistakes&&!help;
    s.total++;
    s.correct+=Number(clean);
    s.streak=clean?s.streak+1:0;
    if(s.streak>=3) {s.level=Math.min(3,s.level+1);s.streak=0;}
    if(mistakes>=2) s.level=Math.max(1,s.level-1);
    state.recent=[key(q),...state.recent.slice(0,15)];
    const old=state.queue.find(x=>key(x.card)===key(q));
    if(!clean||q.review){
        state.queue=state.queue.filter(x=>key(x.card)!==key(q));
        const stage=clean&&old?old.stage+1:0;
        const origin=clean&&old?old.origin:today;
        if(stage<4) state.queue.push({card:q,stage,origin,day:Math.max(today+1,origin+[1,3,7,14][stage])});
    }
    if(q.kind==="read"&&seconds>0) {
        state.readings.unshift({text:q.face,day:today,seconds});
        state.readings=state.readings.slice(0,200);
    }
    return state;
}
function startState(){return {sessions:0,stats:{},queue:[],recent:[],readings:[]};}
function respond(input) {
    const {action,state,mode,index,today,card,answer,mistakes,help,seconds,theme,year}=JSON.parse(input);
    let s=state||startState(), result={};
    if(action==="next") result.card=nextCard(s,mode,index,today,DATA,theme,year);
    if(action==="check") {
        result.right=norm(answer)===norm(card.answer);
        if(result.right) record(s,card,mistakes,help,today,seconds);
        else {
            // Keep a reminder even when the child leaves before correcting.
            s.queue=s.queue.filter(r=>key(r.card)!==key(card));
            s.queue.push({card,stage:0,origin:today,day:today+1});
        }
    }
    if(action==="finish") s.sessions=Math.min(200,s.sessions+1);
    result.due=s.queue.filter(r=>r.day<=today).length;
    result.state=s;
    return JSON.stringify(result);
}
