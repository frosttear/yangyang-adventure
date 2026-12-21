function installCommon(sdk, api) {
  sdk.artReport = () => "";
  // The WeChat chooser owns delivery. Never infer a successful share or grant rewards.
  sdk.canShare = () => typeof api.shareAppMessage === "function";
  sdk.shareCard = (title, jpeg) => {
    if (!sdk.canShare()) return false;
    try {
      const card = {title};
      if (jpeg) {
        if (!api.env || !api.getFileSystemManager) return false;
        const fs = api.getFileSystemManager();
        const file = api.env.USER_DATA_PATH + "/yy-share.jpg";
        fs.writeFileSync(file, jpeg, "base64");
        card.imageUrl = file;
      }
      api.shareAppMessage(card);
      return true;
    } catch (_) { return false; }
  };
  // Opt in at build time. Loading the menu never starts an ad request.
  let pendingBonus = false;
  sdk.hasBonus = () => !!sdk.bonusUnit && typeof api.createRewardedVideoAd === "function";
  sdk.watchBonus = () => {
    const result = {state:"pending"};
    if (!sdk.hasBonus() || pendingBonus) return {state:"failed"};
    pendingBonus = true;
    const finish = state => {
      if (result.state !== "pending") return;
      clearTimeout(timer);
      result.state = state;
      pendingBonus = false;
    };
    const timer = setTimeout(() => finish("failed"), 120000);
    try {
      sdk.createRewardedAd(sdk.bonusUnit, ok => {
        if (!ok) return finish("failed");
        if (result.state !== "pending") return;
        try {
          sdk.showRewardedAd((watched,error) => finish(watched === true && !error ? "complete" : error ? "failed" : "cancel"));
        } catch (_) { finish("failed"); }
      });
    } catch (_) { finish("failed"); }
    return result;
  };
  sdk.watchGame = callback => {
    for (const [method, event] of [["onHide","hide"],["onShow","show"],["onMemoryWarning","memory"],["onError","script_error"],["onUnhandledRejection","script_error"]]) {
      if (typeof api[method] === "function") api[method](() => callback(event));
    }
  };
  sdk.feedback = () => { try { if (api.vibrateShort) api.vibrateShort({type:"light", fail() {}}); } catch (_) {} };
  // Both APIs use logical screen pixels. Godot may use a higher pixel ratio.
  sdk.menuBounds = function () {
    try {
      const info = api.getWindowInfo ? api.getWindowInfo() : api.getSystemInfoSync();
      const {windowWidth: w, windowHeight: h} = info;
      if (!(w > 0 && h > 0)) return "";
      const r = api.getMenuButtonBoundingClientRect();
      if (!(r.left > 0 && r.left < r.right && r.right <= w &&
            r.top >= 0 && r.bottom > r.top && r.bottom <= h)) return "";
      return JSON.stringify([(r.left - 6) / w, (r.bottom + 6) / h]);
    } catch (_) { return ""; }
  };
  sdk.savePhoto = function (base64) {
    const result = { done: false, ok: false };
    try {
      const fs = api.getFileSystemManager();
      const filePath = api.env.USER_DATA_PATH + "/yangyang-" + Date.now() + ".jpg";
      const finish = ok => {
        result.ok = ok;
        result.done = true;
        try { fs.unlink({ filePath, fail() {} }); } catch (_) {}
      };
      fs.writeFile({
        filePath, data: base64, encoding: "base64",
        success() {
          try {
            api.saveImageToPhotosAlbum({ filePath, success: () => finish(true), fail: () => finish(false) });
          } catch (_) { finish(false); }
        },
        fail: () => finish(false)
      });
    } catch (_) { result.done = true; }
    return result;
  };

  // Invoked only after the player explicitly chooses Paste.
  sdk.readSaveCode = function () {
    const request = { done: false, value: "" };
    try {
      api.getClipboardData({
        success: result => { request.value = result.data || ""; request.done = true; },
        fail: () => { request.done = true; }
      });
    } catch (_) { request.done = true; }
    return request;
  };
}
