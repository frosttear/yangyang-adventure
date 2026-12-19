// Appended to the pinned loader module. Retain its WebGL setup and teardown.
class StoryLoader extends Loader {
  constructor() {
    super();
    this.deck = [];
    this.phase = 1;
    this.download = 0;
    this.prepared = new Set();
    this.last = -1;
    this.walk = _api.createImage();
    this.walk.src = "images/loading-walk.png";
    this._advance();
    this.animation = setInterval(() => this._drawLoading(), 80);
  }

  _advance() {
    if (this._loadingSurfaceCleaned) return;
    if (!this.deck.length) {
      this.deck = [0, 1, 2, 3, 4, 5, 6, 7];
      for (let i = this.deck.length - 1; i > 0; i--) {
        const j = Math.floor(Math.random() * (i + 1));
        [this.deck[i], this.deck[j]] = [this.deck[j], this.deck[i]];
      }
      if (this.deck[7] === this.last) this.deck.unshift(this.deck.pop());
    }
    const image = _api.createImage();
    const index = this.deck.pop();
    image.onload = () => {
      if (this._loadingSurfaceCleaned) return;
      this.previous = this.scene;
      this.scene = image;
      this.last = index;
      this.arrival = Date.now();
      this._drawLoading();
      this.slide = setTimeout(() => this._advance(), 3400);
    };
    image.onerror = () => {
      if (!this._loadingSurfaceCleaned) this.slide = setTimeout(() => this._advance(), 500);
    };
    image.src = "images/scene-" + index + ".jpg";
  }

  async loadSubpackages() {
    await new Promise((resolve, reject) => {
      const task = _api.loadSubpackage({name: "engine", success: resolve, fail: reject});
      if (task && typeof task.onProgressUpdate === "function") {
        task.onProgressUpdate(({progress}) => {
          if (this.phase === 1 && Number.isFinite(progress)) this.download = Math.max(this.download, Math.min(100, progress));
        });
      }
    });
    this.phase = 2;
    this._drawLoading();
  }

  _prepared(part) {
    this.prepared.add(part);
    if (this.prepared.size === 2) this.phase = 3;
    this._drawLoading();
  }

  async _presentHandoff() {
    // Present the final message before synchronous callMain takes the GL context.
    this.phase = 4;
    this._drawLoading();
    await new Promise(resolve => setTimeout(resolve, 32));
  }

  _status() {
    if (this.phase === 1) return ["准备进入羊羊的童话世界", this.download / 200];
    if (this.phase === 2) {
      if (this.prepared.has("engine")) return ["正在读取游戏资源", .65];
      if (this.prepared.has("pack")) return ["正在启动游戏引擎", .65];
      return ["正在准备游戏资源", .5];
    }
    if (this.phase === 3) return ["正在恢复本地数据", .8];
    return ["正在打开主菜单", .9];
  }

  // The base loader calls this before download and before engine initialization.
  _step() { this._drawLoading(); }

  _drawLoading() {
    if (this._loadingSurfaceCleaned || !this.walk) return;
    const {width: w, height: h} = this._syncLoadingSurfaceSize();
    const ctx = this.loadingCtx;
    const now = Date.now();
    const cover = image => {
      const scale = Math.max(w / image.width, h / image.height);
      const width = image.width * scale, height = image.height * scale;
      ctx.drawImage(image, (w - width) / 2, (h - height) * .54, width, height);
    };
    ctx.fillStyle = "#38291f";
    ctx.fillRect(0, 0, w, h);
    if (this.previous && now - this.arrival < 800) {
      cover(this.previous);
      ctx.globalAlpha = Math.max(0, (now - this.arrival) / 800);
    } else this.previous = null;
    if (this.scene) cover(this.scene);
    ctx.globalAlpha = 1;

    const scale = Math.min(1, (w - 24) / 320, h / 230);
    if (scale <= 0) return;
    const width = Math.min(440, (w - 24) / scale);
    const x = (w - width * scale) / 2;
    const y = h - Math.max(24, h * .06) - 104 * scale;
    ctx.save();
    ctx.translate(x, y);
    ctx.scale(scale, scale);
    ctx.beginPath();
    ctx.moveTo(10, 0);
    ctx.arcTo(width, 0, width, 104, 10);
    ctx.arcTo(width, 104, 0, 104, 10);
    ctx.arcTo(0, 104, 0, 0, 10);
    ctx.arcTo(0, 0, width, 0, 10);
    ctx.closePath();
    ctx.fillStyle = "rgba(255,243,220,0.95)";
    ctx.fill();
    ctx.strokeStyle = "#ab8662";
    ctx.stroke();
    const [message, fraction] = this._status();
    const distance = (width - 48) * fraction;
    ctx.fillStyle = "#e0c49a";
    ctx.fillRect(24, 49, width - 48, 8);
    ctx.fillStyle = "#24665e";
    ctx.fillRect(24, 49, distance, 8);
    if (this.walk.complete && this.walk.width) {
      const frame = Math.floor(now / 110) % 5;
      ctx.drawImage(this.walk, frame * 100, 0, 100, 84, 2 + distance, 13, 44, 37);
    }
    ctx.fillStyle = "#3f2b20";
    ctx.font = "16px sans-serif";
    ctx.textAlign = "left";
    ctx.fillText(message, 18, 85);
    ctx.textAlign = "right";
    ctx.fillText(this.phase + " / 4", width - 18, 85);
    ctx.restore();
    this._blit();
  }

  _cleanupLoadingSurface() {
    clearInterval(this.animation);
    clearTimeout(this.slide);
    this.scene = this.previous = this.walk = null;
    super._cleanupLoadingSurface();
  }
}

export default StoryLoader;
