"""Build the eight-level WeChat edition without changing the Web preset."""
import hashlib, json, os, pathlib, shutil, subprocess, tempfile, urllib.request, zipfile

Path = pathlib.Path
ROOT = Path(__file__).resolve().parents[2]
CACHE = Path(os.environ.get("YY_WX_CACHE", ROOT / "build/wechat-tools")).resolve()
BOOKS = ("windmill", "snow", "workshop", "tide", "garden", "rain", "first_snow")
GODOT = os.environ.get("GODOT", "godot")


def resolve_appid(config):
    override = os.environ.get("WX_APPID", "").strip()
    if override:
        return override
    if config.is_file():
        for line in config.read_text(encoding="utf-8").splitlines():
            key, _, value = line.partition("=")
            if key.strip() == "WX_APPID" and value.strip():
                return value.strip()
    return "touristappid"


APPID = resolve_appid(ROOT / ".local")
PLUGIN = ("v0.3.4", "godot_mini_game_v0.3.4.zip",
          "66e8a1e2bd0992e96da2fa81b3d335c1be92243cbd14dae65182634355573e9b")
ENGINE = ("template-4.7.2-stable-emsdk-4.0.3-2d-full-release-abi-1-r2",
          "godot_minigame_template_4.7.2-stable_emsdk-4.0.3_2d-full_release_abi-1_r2.zip",
          "19e4c1471f2b6001699b91194e1f4ed97a01fc1f74908250e9648bbaffcdf0d4")


def extract(release, dest):
    tag, name, digest = release
    path = CACHE / name
    if not path.exists():
        url = f"https://github.com/AnranS/godot_for_minigame/releases/download/{tag}/{name}"
        urllib.request.urlretrieve(url, path)
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise ValueError(f"Checksum mismatch: {path}")
    with zipfile.ZipFile(path) as archive:
        archive.extractall(dest)


# Long-edge bounds for small props only. Never rescale character sheets,
# scenery or puzzle artwork with image-space coordinates.
MARKET_LIMITS = {
    "crate": 320, "awning": 512, "sill": 384, "pull": 384,
    "rope_tight": 503, "rope_loose": 512,
    "scarf_hung": 376, "scarf_falling": 432, "scarf_ground": 431,
}


def configure_imports(project):
    market = project / "assets/market"
    for imp in (project / "assets").rglob("*.import"):
        if not imp.name.endswith((".png.import", ".webp.import", ".jpg.import")):
            continue
        settings = imp.read_text().replace("compress/mode=0", "compress/mode=1")
        key = imp.name.removesuffix(".png.import")
        if imp.parent == market and key in MARKET_LIMITS:
            settings = settings.replace("process/size_limit=0", f"process/size_limit={MARKET_LIMITS[key]}")
        imp.write_text(settings)


def build(work):
    project = work / "source"
    output = work / "wechat"
    extract(PLUGIN, project)
    extract(ENGINE, project / "addons/godot_mini_game/engine")
    shutil.copy(ROOT / "web/icons/yangyang-192.png",
                project / "addons/godot_mini_game/templates/common/images/logo.png")
    loader = project / "addons/godot_mini_game/templates/common/js/loader.js"
    hook = "const godotSdk = new GodotSDK();"
    bridge = (ROOT / "scripts/wechat/windmill.js").read_text()
    bridge += "\n" + (ROOT / "scripts/wechat/rank_bridge.js").read_text() + "\ninstallRank(godotSdk, _api, () => _canvas);"
    story = (ROOT / "scripts/wechat/story_loader.js").read_text()
    source = loader.read_text()
    # Report real milestones. Only the download exposes byte progress.
    for before, after in [
        (hook, hook + "\n" + bridge + "\ninstallWindmill(godotSdk, _api, __WINDMILL_INDEX__);"),
        ("engine.init(executable),", "engine.init(executable).then(() => this._prepared('engine')),"),
        ("engine.preloadFile(mainPack, mainPack),",
         "engine.preloadFile(mainPack, mainPack).then(() => this._prepared('pack')),"),
        ("      this._cleanupLoadingSurface();\n      // Restoring",
         "      await this._presentHandoff();\n      this._assertNotDisposed();\n"
         "      this._cleanupLoadingSurface();\n      // Restoring"),
        ("export default Loader;", story),
    ]:
        if source.count(before) != 1:
            raise ValueError(f"Unexpected loader template: {before}")
        source = source.replace(before, after)
    loader.write_text(source)
    shutil.copytree(ROOT / "game", project / "game")
    for folder in ("shared", "market", "audio", "characters", "ui"):
        shutil.copytree(ROOT / "assets" / folder, project / "assets" / folder)
    configure_imports(project)
    shutil.copy(ROOT / "project.godot", project)
    preset = (ROOT / "export_presets.cfg").read_text()
    preset = preset.replace('custom_features=""', 'custom_features="wechat"')
    preset = preset.replace('exclude_filter="', 'exclude_filter="addons/*,')
    preset = preset.replace('html/custom_html_shell="res://web/loading_shell.html"', 'html/custom_html_shell=""')
    (project / "export_presets.cfg").write_text(preset)
    commit = subprocess.check_output(["git","rev-parse","--short=8","HEAD"],cwd=ROOT,text=True)
    (project / "build-commit.txt").write_text(commit)
    runner = work / "export.gd"
    shutil.copy(ROOT / "scripts/wechat/export.gd.txt", runner)
    def godot(*args):
        result = subprocess.run([GODOT, "--headless", "--path", str(project), *args],
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                text=True, timeout=240)
        print(result.stdout)
        result.check_returncode()
        if "ERROR:" in result.stdout:
            raise RuntimeError("Godot reported errors during export")
    godot("--editor","--import","--quit")
    godot("--script",str(runner),"--",APPID,str(output))
    if json.loads((output / "game.json").read_text())["deviceOrientation"] != "landscape":
        raise ValueError("Expected landscape orientation")
    if json.loads((output / "project.config.json").read_text())["appid"] != APPID:
        raise ValueError("Unexpected AppID")
    with zipfile.ZipFile(output / "engine/godot.zip") as package:
        settings = package.read("project.binary")
        if b"wechat" not in settings or b"windmill_demo" in settings or package.testzip():
            raise ValueError("Invalid WeChat market package")
        for name in (*BOOKS, "arcade"):
            directory = "game/arcade" if name == "arcade" else f"game/levels/{name}"
            if f"{directory}/{name}.gdc" not in package.namelist():
                raise ValueError(f"Missing script for {name}")
        prefixes = tuple(f"assets/{name}/" for name in BOOKS)
        if any(name.startswith(prefixes) for name in package.namelist()):
            raise ValueError("Book art duplicated in startup pack")
    for index in range(8):
        shutil.copy(ROOT / f"scripts/wechat/previews/{index}.jpg", output / f"images/scene-{index}.jpg")
    shutil.copy(ROOT / "web/icons/loading-walk.png", output / "images")
    pack_art = work / "pack_art.gd"
    shutil.copy(ROOT / "scripts/wechat/pack_art.gd.txt", pack_art)
    indexes = {}
    for name in (*BOOKS, "album"):
        folder = output / name
        folder.mkdir()
        (folder / "game.js").touch()
        source_art = ROOT / "references/photos/yangyang" if name == "album" else ROOT / "assets" / name
        scaled = work / name
        scaled.mkdir()
        if name == "windmill":
            godot("--script", str(pack_art), "--", str(source_art), str(scaled))
        archive = folder / "art.zip"
        index = {}
        with zipfile.ZipFile(archive, "w", zipfile.ZIP_STORED) as art:
            for image in sorted(source_art.glob("*.webp")):
                mobile = scaled / image.name
                data = (mobile if mobile.exists() else image).read_bytes()
                art.writestr(image.name, data)
                # ZIP_STORED writes the payload immediately before the next entry.
                index[name + "/" + image.name] = [art.fp.tell() - len(data), len(data)]
        with zipfile.ZipFile(archive) as art, archive.open("rb") as raw:
            if not index or (name == "windmill" and len(index) != 12):
                raise ValueError(f"Incomplete art for {name}")
            for path, (offset, size) in index.items():
                raw.seek(offset)
                if raw.read(size) != art.read(Path(path).name):
                    raise ValueError(f"Invalid image range: {path}")
        index["archiveSize"] = archive.stat().st_size
        indexes[name] = index
    loader = output / "js/loader.js"
    source = loader.read_text()
    if source.count("__WINDMILL_INDEX__") != 1:
        raise ValueError("Missing windmill archive index")
    loader.write_text(source.replace("__WINDMILL_INDEX__", json.dumps(indexes)))
    config = output / "game.json"
    game = json.loads(config.read_text())
    game["openDataContext"] = "friends"
    (output / "friends").mkdir()
    shutil.copy(ROOT / "scripts/wechat/friends.js", output / "friends/index.js")
    game["subpackages"].extend({"root": name + "/", "name": name} for name in indexes)
    config.write_text(json.dumps(game, indent=2) + "\n")
    if "installWindmill(godotSdk" not in (output / "js/loader.js").read_text():
        raise ValueError("Missing windmill loader")
    dest = ROOT / "build/wechat"
    if dest.exists():
        if dest.is_symlink() or not (dest / ".godot-mini-game-export.json").is_file():
            raise ValueError(f"Not a generated project: {dest}")
        shutil.rmtree(dest)
    shutil.copytree(output, dest)
    print(dest)


if __name__ == "__main__":
    CACHE.mkdir(parents=True,exist_ok=True)
    (ROOT / "build").mkdir(exist_ok=True)
    (ROOT / "build/.gdignore").touch()
    with tempfile.TemporaryDirectory() as directory:
        build(Path(directory))
