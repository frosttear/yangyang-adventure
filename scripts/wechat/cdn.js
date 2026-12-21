// Same synchronous handles as the subpackage adapter. The manifest ships with
// the game, so a hot cache works without any network or manifest request.
function installWindmill(sdk, api, manifest) {
  installCommon(sdk, api);
  const traffic = {hits:0, attempts:0, failures:0};
  sdk.artReport = () => [traffic.hits, traffic.attempts, traffic.failures].join(",");
  const fs = api.getFileSystemManager();
  const root = api.env.USER_DATA_PATH + "/";
  const prefix = "yy-art-";
  const files = new Map();
  const keep = new Set();
  // Only managed art is disposable. Never enumerate or remove save keys.
  const recent = new Map();
  const sizes = new Map();
  const budget = 32 * 1024 * 1024;
  let cachedBytes = 0;
  const jobs = new Map();
  const queue = [];
  let active = 0;
  let generation = 0;
  let batchError;
  function failure(code, detail) {
    const err = new Error(detail);
    err.artCode = code;
    return err;
  }
  function classify(error) {
    if (error && error.artCode) return error;
    const text = String(error && (error.errMsg || error.message) || error);
    const code = /domain|域名/i.test(text) ? "DOMAIN" :
      /timeout|超时/i.test(text) ? "TIME" :
      /ssl|certificate|tls/i.test(text) ? "TLS" : "NET";
    return failure(code, text);
  }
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
      sizes.set(root+file, entry.size);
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
  function forget(path) {
    if (recent.delete(path)) cachedBytes -= sizes.get(path);
  }
  function touch(path) {
    forget(path);
    recent.set(path, true);
    cachedBytes += sizes.get(path);
  }
  async function trim(needed, force = false) {
    for (const path of recent.keys()) {
      if (!force && cachedBytes + needed <= budget) break;
      if (jobs.has(path)) continue;
      forget(path);
      await remove(path);
      if (force) return true;
    }
    return false;
  }
  async function persist(entry, data) {
    const path = entry.local;
    await trim(entry.size);
    if (cachedBytes + entry.size > budget) return;
    for (let n=0; n<2; n++) {
      try {
        await call(fs, "writeFile", {filePath:path, data}, 2500);
        touch(path);
        return;
      } catch (e) {
        if (n || !/quota|space|storage limit|空间|配额/i.test(String(e && e.errMsg))) return;
        if (!await trim(0,true)) return;
      }
    }
  }
  call(fs, "readdir", {dirPath: api.env.USER_DATA_PATH}).then(({files}) => {
    for (const file of files) {
      if (keep.has(file) && !recent.has(root+file)) touch(root+file);
      if (/^yy-art-[a-f0-9]{64}\.webp$/.test(file) && !keep.has(file)) remove(root + file);
    }
    return trim(0);
  }).catch(() => {});

  function checked(raw, entry) {
    // Some hosts return a typed view rather than its underlying ArrayBuffer.
    const data = raw && raw.buffer ? new Uint8Array(raw.buffer, raw.byteOffset, raw.byteLength).slice().buffer : raw;
    if (!valid(data, entry)) throw failure("CRC", "expected " + entry.size + " bytes, got " + (data && data.byteLength));
    return data;
  }
  async function read(path, entry) {
    let raw;
    try {
      raw = (await call(fs, "readFile", {filePath:path}, 2500)).data;
    } catch (err) {
      try { raw = fs.readFileSync(path); }
      catch (_) { throw failure("READ", err && err.errMsg || "cannot read downloaded file"); }
    }
    return checked(raw, entry);
  }
  async function download(entry, attempt) {
    const url = manifest.base + "/" + entry.path;
    // First use the normal temporary file. Retry directly into user storage
    // for devices that cannot read the temporary URL. Finally try raw bytes.
    const binary = attempt === 2 && typeof api.request === "function";
    const params = {url, timeout: 9000};
    if (binary) params.responseType = "arraybuffer";
    else if (attempt === 1) params.filePath = entry.local;
    let path;
    try {
      const r = await call(api, binary ? "request" : "downloadFile", params, 10000);
      if (!binary) path = r.filePath || r.tempFilePath || params.filePath;
      if (Number(r.statusCode) !== 200) throw failure("HTTP" + r.statusCode, "HTTP " + r.statusCode);
      if (!binary && !path) throw failure("PATH", "no download path");
      const data = binary ? checked(r.data,entry) : await read(path,entry);
      if (path !== entry.local) {
        // The decoded data remains usable if the device has no cache space.
        await persist(entry, data);
      } else {
        touch(path);
      }
      return data;
    } finally {
      if (path && path !== entry.local) remove(path);
    }
  }
  async function fetchImage(job) {
    const entry = job.entry;
    try {
      const cached = await call(fs, "readFile", {filePath:entry.local}, 2000);
      const data = checked(cached.data,entry);
      traffic.hits++;
      touch(entry.local);
      return data;
    } catch (err) {
      forget(entry.local);
      if (err && err.artCode === "CRC") await remove(entry.local);
    }
    if (job.generation !== generation) throw batchError;
    let primary;
    for (let attempt = 0; attempt < 3; attempt++) {
      try {
        traffic.attempts++;
        return await download(entry,attempt);
      } catch (error) {
        traffic.failures++;
        const reason = classify(error);
        if (!attempt) primary = reason;
        console.warn("[Windmill] CDN", entry.path, attempt+1, reason.artCode, reason.message);
        if (attempt === 2 || reason.artCode === "DOMAIN" || reason.artCode === "HTTP404") {
          // Keep the original download error if the optional request domain is absent.
          const final = attempt === 2 && reason.artCode === "DOMAIN" ? primary : reason;
          if (["NET","TLS","TIME","DOMAIN"].includes(final.artCode) && job.generation === generation) {
            generation++;
            batchError = final;
          }
          throw final;
        }
        await new Promise(resolve => setTimeout(resolve,250*(attempt+1)));
      }
    }
  }
  function pump() {
    while (active < 3 && queue.length) {
      const job = queue.shift();
      job.active = true;
      active++;
      fetchImage(job).then(data => {
        job.data = data;
        job.state = "ready";
      }, error => {
        job.error = classify(error).artCode;
        job.state = "failed";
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
      job = {state: "loading", active: false, entry, generation, background};
      jobs.set(entry.local, job);
      queue.push(job);
    }
    if (!background) {
      job.background = false;
      const i = queue.indexOf(job);
      if (i > 0) queue.unshift(queue.splice(i, 1)[0]);
    }
    pump();
    return job;
  }
  if (typeof api.onMemoryWarning === "function") api.onMemoryWarning(() => {
    for (let i=queue.length-1; i>=0; i--) {
      if (queue[i].background) jobs.delete(queue.splice(i,1)[0].entry.local);
    }
  });
  sdk.loadWindmill = function (prefetch = false, name = "windmill") {
    if (!Object.prototype.hasOwnProperty.call(manifest.books, name)) return {state: "failed"};
    if (prefetch) {
      for (const path of Object.keys(manifest.books[name])) enqueue(files.get(path), true);
    }
    return {state: "ready", remote: true};
  };
  sdk.readWindmill = path => files.has(path) ? enqueue(files.get(path), false) : {state: "failed",error:"INDEX"};
  // Integrity is checked on every read. Failed jobs are never cached.
  sdk.invalidateWindmill = () => {};
}
