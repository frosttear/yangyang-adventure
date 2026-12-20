// Same synchronous handles as the subpackage adapter. The manifest ships with
// the game, so a hot cache works without any network or manifest request.
function installWindmill(sdk, api, manifest) {
  installCommon(sdk, api);
  const fs = api.getFileSystemManager();
  const root = api.env.USER_DATA_PATH + "/";
  const prefix = "yy-art-";
  const files = new Map();
  const keep = new Set();
  const jobs = new Map();
  const queue = [];
  let active = 0;
  let generation = 0;
  const crcTable = new Uint32Array(256);
  for (let i = 0; i < 256; i++) {
    let n = i;
    for (let j = 0; j < 8; j++) n = (n >>> 1) ^ ((n & 1) ? 0xedb88320 : 0);
    crcTable[i] = n;
  }
  function valid(data, entry) {
    if (!data || data.byteLength !== entry.size) return false;
    const bytes = new Uint8Array(data);
    let crc = -1;
    for (let i = 0; i < bytes.length; i++) crc = (crc >>> 8) ^ crcTable[(crc ^ bytes[i]) & 255];
    return ((crc ^ -1) >>> 0) === entry.crc;
  }
  for (const book of Object.values(manifest.books)) {
    for (const [path, entry] of Object.entries(book)) {
      const file = prefix + entry.path.split(".").slice(-2).join(".");
      keep.add(file);
      files.set(path, { ...entry, local: root + file });
    }
  }
  function call(target, method, params, timeout = 5000) {
    return new Promise((resolve, reject) => {
      let task;
      const timer = setTimeout(() => {
        reject(new Error(method + " timeout"));
        if (task && task.abort) task.abort();
      }, timeout);
      try {
        task = target[method]({ ...params,
          success(r) { clearTimeout(timer); resolve(r); },
          fail(e) { clearTimeout(timer); reject(e); }
        });
      } catch (e) { clearTimeout(timer); reject(e); }
    });
  }
  const remove = filePath => call(fs, "unlink", {filePath}).catch(() => {});
  call(fs, "readdir", {dirPath: api.env.USER_DATA_PATH}).then(({files}) => {
    for (const file of files) {
      if (/^yy-art-[a-f0-9]{64}\.webp$/.test(file) && !keep.has(file)) remove(root + file);
    }
  }).catch(() => {});

  async function fetchImage(job) {
    const entry = job.entry;
    try {
      const cached = await call(fs, "readFile", {filePath: entry.local});
      if (valid(cached.data, entry)) return cached.data;
      await remove(entry.local);
    } catch (_) { /* first visit or a cache eviction */ }
    // Skip pending network work after a connection failure. Cached files still
    // work and a new player request starts in the new generation immediately.
    if (job.generation !== generation) throw new Error("offline batch");
    for (let attempt = 0; attempt < 3; attempt++) {
      let temp;
      try {
        const response = await call(api, "downloadFile", {
          url: manifest.base + "/" + entry.path, timeout: 15000
        }, 16000);
        temp = response.tempFilePath;
        if (response.statusCode !== 200 || !temp) throw new Error("HTTP " + response.statusCode);
        const {data} = await call(fs, "readFile", {filePath: temp});
        if (!valid(data, entry)) throw new Error("unexpected WebP content");
        // A full disk must not prevent viewing a successfully downloaded image.
        await call(fs, "writeFile", {filePath: entry.local, data}).catch(() => {});
        return data;
      } catch (err) {
        if (attempt === 2) {
          if (!temp && job.generation === generation) generation++;
          throw err;
        }
        await new Promise(resolve => setTimeout(resolve, 350 * (attempt + 1)));
      } finally { if (temp) remove(temp); }
    }
  }
  function pump() {
    while (active < 3 && queue.length) {
      const job = queue.shift();
      active++;
      fetchImage(job).then(data => {
        job.data = data;
        job.state = "ready";
      }, error => {
        job.state = "failed";
        console.warn("[Windmill] CDN", job.entry.path, error);
      }).then(() => {
        jobs.delete(job.entry.local);
        active--;
        pump();
      });
    }
  }
  function enqueue(entry, background) {
    let job = jobs.get(entry.local);
    if (!job) {
      job = {state: "loading", entry, generation};
      jobs.set(entry.local, job);
      queue.push(job);
    }
    if (!background) {
      const i = queue.indexOf(job);
      if (i > 0) queue.unshift(queue.splice(i, 1)[0]);
    }
    pump();
    return job;
  }
  sdk.loadWindmill = function (prefetch = false, name = "windmill") {
    if (!Object.prototype.hasOwnProperty.call(manifest.books, name)) return {state: "failed"};
    if (prefetch) {
      for (const path of Object.keys(manifest.books[name])) enqueue(files.get(path), true);
    }
    return {state: "ready", remote: true};
  };
  sdk.readWindmill = path => files.has(path) ? enqueue(files.get(path), false) : {state: "failed"};
  // Integrity is checked on every read. Failed jobs are never cached.
  sdk.invalidateWindmill = () => {};
}
