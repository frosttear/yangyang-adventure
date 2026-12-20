function installCommon(sdk, api) {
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
