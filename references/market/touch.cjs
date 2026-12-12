// Run after scripts/build-edgeone.sh with Playwright and Chromium installed.
const { chromium } = require('playwright');
const assert = require('node:assert/strict');
const { spawn } = require('node:child_process');
const { once } = require('node:events');

(async () => {
  const server = spawn('python3', ['-u', '-m', 'http.server', '0', '--bind', '127.0.0.1', '--directory', 'build/edgeone']);
  let browser;
  try {
    const [line] = await once(server.stdout, 'data');
    const port = line.toString().match(/port (\d+)/)[1];
    browser = await chromium.launch({ args: ['--enable-webgl', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
    const page = await browser.newPage({ hasTouch: true, isMobile: true, viewport: { width: 844, height: 390 } });
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', msg => { if (msg.type() === 'error') errors.push(msg.text()); });
    const cdp = await page.context().newCDPSession(page);
    const inset = insets => cdp.send('Emulation.setSafeAreaInsetsOverride', { insets });
    await inset({ left: 59, right: 59, bottom: 21 });
    await page.goto('http://127.0.0.1:' + port);
    await page.locator('#status').waitFor({ state: 'detached', timeout: 30000 });
    await page.waitForTimeout(1800);
    const shot = name => page.screenshot({ path: '/tmp/market-' + name + '.png' });
    const canvas = page.locator('#canvas');
    const check = async (x, y, width, height) => {
      await page.waitForTimeout(800);
      const box = await canvas.boundingBox();
      assert.deepEqual(await page.locator('#safe-frame').boundingBox(), { x, y, width, height });
      assert.ok(Math.abs(box.x * 2 + box.width - (x * 2 + width)) < 1);
      assert.ok(Math.abs(box.y * 2 + (width > height && box.height > height ? box.height * 652 / 710 : box.height) - (y * 2 + height)) < 1);
      assert.ok(box.width <= width && box.height <= height * 710 / 652 + 1);
      assert.deepEqual(await canvas.evaluate(c => [c.width, c.height]), [width, height]);
    };
    await check(59, 0, 726, 369);
    await shot('title');
    await page.touchscreen.tap(193, 186);
    await page.waitForTimeout(2500);
    await page.keyboard.press('Enter');
    await page.waitForTimeout(1500);
    const walking = await canvas.boundingBox();
    assert.ok(Math.abs(walking.width - 726) < 1);
    assert.ok(Math.abs(walking.height * 652 / 710 - 369) < 1);
    await shot('landscape');
    await page.touchscreen.tap(429, 336);
    await page.waitForTimeout(500);
    const journal = await shot('journal');
    await page.keyboard.press('Escape');
    await page.waitForTimeout(500);
    assert.ok(!(await shot('journal-closed')).equals(journal));
    const scale = 369 / 652;
    const point = (id, x, y) => ({ id, x: 59 + x * 726 / 1280, y: y * scale });
    const touch = (type, ...touchPoints) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints });
    const stick = point(1, 152, 594);
    await touch('touchStart', stick);
    await page.waitForTimeout(500);
    await touch('touchStart', stick, point(2, 1144, 594));
    await page.waitForTimeout(170);
    await shot('jump');
    await touch('touchEnd');
    await page.setViewportSize({ width: 390, height: 844 });
    await inset({ top: 59, bottom: 34 });
    await check(0, 59, 390, 751);
    await shot('portrait');
    await page.setViewportSize({ width: 896, height: 414 });
    await inset({});
    await check(0, 0, 896, 414);
    await shot('wide');
    assert.deepEqual(errors, []);
    console.log('TOUCH PASS');
  } finally {
    if (browser) await browser.close();
    server.kill();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
