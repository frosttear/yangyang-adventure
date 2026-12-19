// Installed on the exporter's existing bridge. Share one request across all textures.
function installWindmill(sdk, api) {
  let current;
  sdk.loadWindmill = function () {
    if (current && current.state !== "failed") return current;
    const request = current = { state: "loading" };
    const fail = error => {
      if (request.state !== "loading") return;
      console.warn("Windmill package", error);
      request.state = "failed";
    };
    const timer = setTimeout(() => fail("timeout"), 60000);
    try {
      api.loadSubpackage({
        name: "windmill",
        success() {
          clearTimeout(timer);
          if (request.state === "loading") request.state = "ready";
        },
        fail(error) { clearTimeout(timer); fail(error); }
      });
    } catch (error) {
      clearTimeout(timer);
      fail(error);
    }
    return request;
  };
  sdk.windmillBytes = function (path) {
    if (!/^windmill\/[a-z_]+\.webp$/.test(path)) return null;
    try {
      return new Uint8Array(api.getFileSystemManager().readFileSync(path));
    } catch (error) {
      console.warn(path, error);
      return null;
    }
  };
}
