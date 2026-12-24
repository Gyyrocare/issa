"""Exercise the bundled studio locally with Playwright and Edge."""
from pathlib import Path
import time
from playwright.sync_api import sync_playwright

with sync_playwright() as pw:
    browser = pw.chromium.launch(channel="msedge", headless=True)
    p = browser.new_page(viewport={"width":1024,"height":700},has_touch=True)
    p.set_default_timeout(4000)
    errors = []
    p.on("pageerror", lambda e: errors.append(str(e)))
    p.on("console", lambda m: print(m.text[:160]) if m.type=="error" else None)
    p.goto(Path("App/Atelier/index.html").resolve().as_uri())
    ev=p.evaluate
    def wait(expr):
        for _ in range(80):
            if ev(expr): return
            time.sleep(.05)
        raise AssertionError(expr)
    def tap(x,y):
        rect=p.locator('#board').bounding_box()
        p.touchscreen.tap(rect["x"]+x*rect["width"],rect["y"]+y*rect["height"])
    p.locator('#gallery button').first.tap()
    tap(.5,.55)
    assert ev('Object.keys(paper.fill).length')==1
    wait('sound.currentTime>0')
    p.locator('[title=Potlood]').tap()
    tap(.54,.56)
    assert ev('paper.lines.length')==1
    ev('back(false)')
    assert ev('paper.lines.length')==0
    ev('back(true)')
    ev("selectTool('stamp')")
    tap(.8,.3)
    ev("selectTool('erase')")
    tap(.78,.32)
    p.reload()
    p.locator('#gallery button').first.tap()
    assert ev('paper.lines.length')==3
    ev("chooser('draw');openPage(6)")
    rect=p.locator('#board').bounding_box()
    p.mouse.move(rect['x']+20,rect['y']+40)
    p.mouse.down()
    p.mouse.move(rect['x']+200,rect['y']+150,steps=12)
    p.mouse.up()
    assert ev('paper.lines[0].points.length')>5
    ev("clearPage(); setupPaper()")

    assert ev('state.pages[6].lines.length')==1
    ev("chooser('puzzle');pickSize(100);openPage(2)")
    wait('picture!==null')
    assert ev('pieces.length')==100
    a=ev('pieces.slice()')
    tap(.05,.05)
    tap((a[0]%10+.5)/10,(a[0]//10+.5)/10)
    assert ev("count(pieces)")>0
    saved=ev('pieces.slice()')
    p.reload()
    ev("chooser('puzzle');openPage(2)")
    wait('picture!==null')
    assert ev('pieces')==saved
    p.locator('[title=Tip]').tap()
    assert ev('tip.length')==2
    p.locator('[title=Zoom]').tap()
    assert ev("$('board').offsetWidth>$('view').clientWidth")
    p.locator('[title=Zoom]').tap()
    for w,h in [(1024,700),(768,950),(375,690),(320,530),(1180,754)]:
        p.set_viewport_size({"width":w,"height":h})
        assert ev("document.body.scrollWidth <= innerWidth"), w
        assert ev("$('view').offsetWidth") > 265
    for i,n in enumerate([4,6,9,12,25,49,100]):
        ev(f"page={i%6};pickSize({n})")
        wait("picture!==null")
        assert ev("new Set(pieces).size")==n
        ev("for(let i=0;i<pieces.length;i++) if(pieces[i]!==i) swap(i,pieces.indexOf(i))")
        assert ev('count(pieces)')==n
    assert ev('state.solved===7 && state.largest===100')
    p.reload()
    assert ev('state.solved===7 && state.largest===100')
    assert ev('new Set(catalog.map(i=>art(i))).size')==100
    assert ev('catalog.every(i=>art(i,{}).split("data-zone=").length>6)')
    ev("for(let i=0;i<10;i++){group=i;chooser('paint');if(document.querySelectorAll('#gallery button').length!==10)throw Error('gallery')}")
    ev("chooser('puzzle');pickSize(225);openPage(102)")
    wait('picture!==null')
    assert ev("pieces.length===225")
    ev("toggleTurn()")
    wait('picture!==null')
    assert ev('state.turn && count(pieces)===0')
    tap(.03,.03)
    assert ev('pieces[0]<675')
    ev("for(let i=0;i<pieces.length;i++){pieces[i]=i;finishMove()}")
    assert ev('state.largest===225 && state.solved===8')
    ev("toggleTurn()")
    assert ev('count(pieces)===0')
    assert not errors,errors
    print("Drawing, audio, touch, persistence, 5 sizes, 100 images, rotation and 225 pieces OK")
    browser.close()
