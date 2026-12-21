"""Build the eight-level WeChat edition without changing the Web preset."""
import argparse, hashlib, json, os, pathlib, re, shutil, subprocess, tempfile, urllib.parse, urllib.request, zipfile, zlib

Path = pathlib.Path
ROOT = Path(__file__).resolve().parents[2]
CACHE = Path(os.environ.get("YY_WX_CACHE", ROOT / "build/wechat-tools")).resolve()
BOOKS = ("windmill", "snow", "workshop", "tide", "garden", "rain", "first_snow")
EDGEONE_BASE = "https://yangyang-adv.frosttear.fun/wx-assets"
GODOT = os.environ.get("GODOT", "godot")


def setting(key, fallback=""):
    if key in os.environ and (key == "WX_CDN_BASE" or os.environ[key].strip()):
        return os.environ[key].strip()
    config = ROOT / ".local"
    if config.is_file():
        for line in config.read_text(encoding="utf-8").splitlines():
            name, _, value = line.partition("=")
            if name.strip() == key and value.strip():
                return value.strip()
    return fallback


APPID = setting("WX_APPID", "touristappid")
CDN = setting("WX_CDN_BASE", EDGEONE_BASE).rstrip("/")
if CDN and (not re.fullmatch(r"https://[a-zA-Z0-9.-]+(?:/[a-zA-Z0-9._~-]+)*", CDN)
            or not urllib.parse.urlsplit(CDN).hostname or ".." in CDN):
    raise ValueError("WX_CDN_BASE must be an HTTPS origin with an optional path")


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


def pack_images(work, output, godot, base):
    """Build the exact same mobile images for EdgeOne and the WeChat loader."""
    pack_art = work / "pack_art.gd"
    shutil.copy(ROOT / "scripts/wechat/pack_art.gd.txt", pack_art)
    indexes = {}
    for name in (*BOOKS, "album"):
        folder = output / name
        folder.mkdir()
        if not base:
            (folder / "game.js").touch()
        source_art = ROOT / "references/photos/yangyang" if name == "album" else ROOT / "assets" / name
        scaled = work / name
        scaled.mkdir()
        if name == "windmill":
            godot("--script", str(pack_art), "--", str(source_art), str(scaled))
        images = [scaled / f.name if (scaled / f.name).exists() else f
                  for f in sorted(source_art.glob("*.webp"))]
        if not images or (name == "windmill" and len(images) != 12):
            raise ValueError(f"Incomplete art for {name}")
        if base:
            entries = {}
            for image in images:
                data = image.read_bytes()
                if data[:4] != b"RIFF" or data[8:12] != b"WEBP":
                    raise ValueError(f"Invalid WebP: {image}")
                digest = hashlib.sha256(data).hexdigest()
                path = f"{name}/{image.stem}.{digest}.webp"
                (output / path).write_bytes(data)
                entries[f"{name}/{image.name}"] = dict(path=path, size=len(data), crc=zlib.crc32(data))
            indexes[name] = entries
            continue
        archive = folder / "art.zip"
        index = {}
        with zipfile.ZipFile(archive, "w", zipfile.ZIP_STORED) as art:
            for image in images:
                data = image.read_bytes()
                art.writestr(image.name, data)
                # ZIP_STORED writes the payload immediately before the next entry.
                index[name + "/" + image.name] = [art.fp.tell() - len(data), len(data)]
        with zipfile.ZipFile(archive) as art, archive.open("rb") as raw:
            for path, (offset, size) in index.items():
                raw.seek(offset)
                if raw.read(size) != art.read(Path(path).name):
                    raise ValueError(f"Invalid image range: {path}")
        index["archiveSize"] = archive.stat().st_size
        indexes[name] = index
    if base:
        manifest = json.dumps({"base": base, "books": indexes}, separators=(",", ":"))
        (output / "manifest.json").write_text(manifest, encoding="utf-8")
    return indexes


def edgeone_assets(site):
    # Only create a fresh directory inside the staging site. No WeChat SDK needed.
    target = site / "wx-assets"
    target.mkdir()
    def godot(*args):
        subprocess.run([GODOT, "--headless", "--path", str(ROOT), *args], check=True, timeout=240)
    with tempfile.TemporaryDirectory() as directory:
        books = pack_images(Path(directory), target, godot, EDGEONE_BASE)
    print("EdgeOne wx-assets:", sum(map(len, books.values())), "images")


def build(work):
    project = work / "source"
    output = work / "wechat"
    extract(PLUGIN, project)
    extract(ENGINE, project / "addons/godot_mini_game/engine")
    shutil.copy(ROOT / "web/icons/yangyang-192.png",
                project / "addons/godot_mini_game/templates/common/images/logo.png")
    loader = project / "addons/godot_mini_game/templates/common/js/loader.js"
    hook = "const godotSdk = new GodotSDK();"
    adapter = "cdn.js" if CDN else "windmill.js"
    bridge = (ROOT / "scripts/wechat/common.js").read_text() + "\n" + (ROOT / "scripts/wechat" / adapter).read_text()
    bridge += "\ngodotSdk.bonusUnit = " + json.dumps(setting("WX_REWARD_AD_UNIT")) + ";"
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
    shutil.copy(project / "addons/godot_mini_game/LICENSE", project / "adapter-license.txt")
    preset = preset.replace('include_filter="', 'include_filter="adapter-license.txt,')
    features = "wechat,wechat_save_debug" if setting("WX_SAVE_DEBUG") == "1" else "wechat"
    preset = preset.replace('custom_features=""', f'custom_features="{features}"')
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
    remote = work / "cdn"
    remote.mkdir()
    indexes = pack_images(work, remote if CDN else output, godot, CDN)
    loader = output / "js/loader.js"
    source = loader.read_text()
    if source.count("__WINDMILL_INDEX__") != 1:
        raise ValueError("Missing windmill archive index")
    manifest = ((remote / "manifest.json").read_text(encoding="utf-8") if CDN
                else json.dumps(indexes, separators=(",", ":")))
    loader.write_text(source.replace("__WINDMILL_INDEX__", manifest))
    config = output / "game.json"
    game = json.loads(config.read_text())
    game["openDataContext"] = "friends"
    (output / "friends").mkdir()
    shutil.copy(ROOT / "scripts/wechat/friends.js", output / "friends/index.js")
    if not CDN:
        game["subpackages"].extend({"root": name + "/", "name": name} for name in indexes)
    config.write_text(json.dumps(game, indent=2) + "\n")
    if "installWindmill(godotSdk" not in (output / "js/loader.js").read_text():
        raise ValueError("Missing windmill loader")
    size = sum(f.stat().st_size for f in output.rglob("*") if f.is_file())
    print(f"WeChat project: {size / 1048576:.2f} MiB")
    if CDN:
        if size >= 20 * 1048576:
            raise ValueError("CDN build exceeds 20 MiB")
        target = ROOT / "build/wechat-cdn"
        if target.exists():
            if target.is_symlink() or not (target / "manifest.json").is_file():
                raise ValueError(f"Not a generated CDN directory: {target}")
            shutil.rmtree(target)
        shutil.copytree(remote, target)
        print("CDN assets:", target, "for", CDN)
    dest = ROOT / "build/wechat"
    if dest.exists():
        if dest.is_symlink() or not (dest / ".godot-mini-game-export.json").is_file():
            raise ValueError(f"Not a generated project: {dest}")
        shutil.rmtree(dest)
    shutil.copytree(output, dest)
    print(dest)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--edgeone-assets", type=Path, metavar="SITE")
    args = parser.parse_args()
    if args.edgeone_assets:
        edgeone_assets(args.edgeone_assets)
        raise SystemExit(0)
    CACHE.mkdir(parents=True,exist_ok=True)
    (ROOT / "build").mkdir(exist_ok=True)
    (ROOT / "build/.gdignore").touch()
    with tempfile.TemporaryDirectory() as directory:
        build(Path(directory))
