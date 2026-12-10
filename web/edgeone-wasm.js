(() => {
  const originalFetch = window.fetch.bind(window);
  const wasmUrl = new URL("index.wasm", document.baseURI);
  const compressedUrl = new URL(document.currentScript.dataset.wasm, document.baseURI);

  // Godot still requests index.wasm. Return a decompressed WebAssembly stream
  // so the host only needs to serve an ordinary, compressed binary file.
  window.fetch = async (input, options) => {
    const url = new URL(input instanceof Request ? input.url : input, document.baseURI);
    if (url.origin !== wasmUrl.origin || url.pathname !== wasmUrl.pathname) {
      return originalFetch(input, options);
    }

    if (typeof DecompressionStream === "undefined") {
      throw new Error("当前浏览器不支持 gzip 解压，请使用新版浏览器。");
    }

    const compressed = await originalFetch(compressedUrl, options);
    if (!compressed.ok || !compressed.body) {
      throw new Error("游戏引擎下载失败（HTTP " + compressed.status + "）。");
    }

    return new Response(compressed.body.pipeThrough(new DecompressionStream("gzip")), {
      headers: { "Content-Type": "application/wasm" },
    });
  };
})();
