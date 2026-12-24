const fs=require("node:fs");
const read=p=>fs.readFileSync(p,"utf8");
const sounds=Object.fromEntries(fs.readdirSync("App/Luisteren").filter(f=>f.endsWith(".m4a")).map(f=>[f.slice(0,-4),fs.readFileSync("App/Luisteren/"+f).toString("base64")]));
const course=JSON.parse(read("App/course.json"));
const html=read("Tests/demo.html").replace("__DATA__",()=>JSON.stringify({course})).replace("__SOUNDS__",()=>JSON.stringify(sounds)).replace("__ENGINE__",()=>read("App/Engine.js"));
fs.writeFileSync(process.argv[2],html);
