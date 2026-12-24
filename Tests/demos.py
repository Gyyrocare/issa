"""Create two standalone demos from the offline resources."""
import json, base64, pathlib, sys, subprocess, tempfile
import imageio_ffmpeg
src=pathlib.Path("App/Atelier")
out=pathlib.Path(sys.argv[1])
clips={}
books={}
with tempfile.TemporaryDirectory() as folder:
    wav=pathlib.Path(folder)/'clip.wav'
    for f in src.glob('*.m4a'):
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-loglevel','error','-y','-i',str(f),'-ac','1','-ar','16000',str(wav)],check=True)
        target=books if f.stem.startswith("boek") else clips
        target[f.stem]='data:audio/wav;base64,'+base64.b64encode(wav.read_bytes()).decode()
player="""const offlinePlayer=typeof AudioContext==="undefined"?new Audio():{
    pause(){this.key=(this.key||0)+1;this.current?.stop();this.current=null},
    async play(){
        this.pause();const id=this.key;
        this.context ||= new AudioContext();
        await this.context.resume();
        const raw=Uint8Array.from(atob(this.src.split(',')[1]),x=>x.charCodeAt(0));
        const buffer=await this.context.decodeAudioData(raw.buffer);
        if(this.key!==id)return;
        this.current=this.context.createBufferSource();
        this.current.buffer=buffer;this.current.connect(this.context.destination);this.current.start()
    }
};"""
art=(src/'index.html').read_text(encoding="utf-8").replace('const sound=new Audio();',player+'window.clips='+json.dumps(clips)+';const sound=offlinePlayer;')
read=pathlib.Path("Tests/leesclub.html").read_text(encoding="utf-8").replace('const books=',player+'const books=').replace('voice=new Audio()','voice=offlinePlayer').replace('__BOOKS__',(src/'books.json').read_text(encoding='utf-8')).replace('__CLIPS__',json.dumps(books))
for name,html in [('Atelier-100.html',art),('Leesclub.html',read)]:
    (out/name).write_text(html,encoding="utf-8")
    print(name,len(html))
