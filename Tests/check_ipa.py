"""Run in the checkout used to build the universal IPA."""
import pathlib, plistlib, subprocess, sys, zipfile, io

with zipfile.ZipFile(sys.argv[1]) as ipa:
    assert ipa.testzip() is None
    base = "Payload/Leerpret.app/"
    info = plistlib.loads(ipa.read(base+"Info.plist"))
    for key in ["CFBundleShortVersionString", "CFBundleVersion", "UIDeviceFamily",
                "MinimumOSVersion", "UISupportedInterfaceOrientations~ipad"]:
        print(key, info.get(key))
    assert info["CFBundleShortVersionString"] == "1.2"
    assert set(info["UIDeviceFamily"]) == {1,2}
    assert len(info["UISupportedInterfaceOrientations~ipad"]) == 4
    assert ipa.read(base+"Leerpret")[:8] == bytes.fromhex("cffaedfe0c000001")
    src = subprocess.check_output(["git","-c","core.autocrlf=false","archive","--format=zip","HEAD","App"])
    with zipfile.ZipFile(io.BytesIO(src)) as git:
        files = [f for f in git.namelist() if f.endswith((".m4a",".js",".html",".json")) and ".xcassets/" not in f]
        assert sum(f.endswith(".m4a") for f in files) == 229
        for f in files:
            assert ipa.read(base+f[4:]) == git.read(f), f
    print(len(files), "resources verified. Profile:",base+"embedded.mobileprovision" in ipa.namelist())
