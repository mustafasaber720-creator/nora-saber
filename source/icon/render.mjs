// Renders the two icon layers at 1024px with headless Chrome.
// Needs `npm i puppeteer` next to this file, or NODE_PATH pointing at one.
import puppeteer from 'puppeteer';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const out = path.join(here, '..', 'build');
const browser = await puppeteer.launch({ args: ['--no-sandbox'] });
const page = await browser.newPage();
await page.setViewport({ width: 1024, height: 1024, deviceScaleFactor: 1 });
for (const [file, name, clear] of [
  ['icon-square.html', 'icon-1024.png', false],
  ['icon-fg.html', 'fg-1024.png', true],
]) {
  await page.goto('file://' + path.join(here, file), { waitUntil: 'networkidle2' });
  await page.screenshot({ path: path.join(out, name), omitBackground: clear });
  console.log('rendered', name);
}
await browser.close();
