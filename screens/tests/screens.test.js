// Runs the real screens in a browser with a stand-in for the phone.
const assert = require("node:assert/strict");
const path = require("node:path");
const { test, before, after } = require("node:test");
const { chromium } = require("playwright");

let browser;
before(async () => { browser = await chromium.launch(); });
after(async () => { await browser.close(); });

async function open(data = null) {
  const page = await browser.newPage({ viewport: { width: 393, height: 852 }, deviceScaleFactor: 2 });
  page.errors = [];
  page.on("pageerror", (error) => page.errors.push(String(error)));
  await page.addInitScript((saved) => {
    window.phone = { data: saved, widget: undefined, ops: [], failSaves: false };
    window.webkit = { messageHandlers: { budget: { async postMessage(message) {
      phone.ops.push(message);
      if (message.op === "load") return { data: phone.data, version: 7, widgetWorks: true };
      if (message.op === "save") {
        if (phone.failSaves) throw new Error("disk full");
        phone.data = message.data; phone.widget = message.widget;
        return { widgetWorks: true };
      }
      if (message.op === "checkForUpdate") return { status: "current" };
      return {};
    } } } };
  }, data);
  await page.goto("file://" + path.resolve(__dirname, "../index.html"));
  await page.waitForFunction(() => phone.ops.some((message) => message.op === "ready"));
  return page;
}

const press = (page, name) => page.getByRole("button", { name }).click();
const left = (page) => page.locator("#left").innerText();
async function amount(page, value) {
  await page.getByLabel("Amount").fill(value);
  await press(page, "Save");
}
async function withLimit(value = "2000") {
  const page = await open();
  await press(page, "Set limit");
  await amount(page, value);
  await page.locator("#left").waitFor();
  return page;
}

test("spending comes off the limit and reaches the widget", async () => {
  const page = await withLimit();
  assert.equal(await left(page), "$2,000.00");
  await press(page, "Add purchase");
  await page.getByLabel("Note").fill("<b>Lunch</b>");
  await amount(page, "45.50");
  assert.equal(await left(page), "$1,954.50");
  await page.getByText("<b>Lunch</b>").waitFor();
  assert.deepEqual(await page.evaluate(() => phone.widget),
    { title: "Left to spend", amount: "$1,954.50", short: "$1,954", inline: "$1,954.50 left", fraction: 0.97725 });
  if (process.env.SHOTS) await page.screenshot({ path: `${process.env.SHOTS}/home.png` });

  await press(page, /Lunch/);
  await amount(page, "50");
  assert.equal(await left(page), "$1,950.00");
  await press(page, /Lunch/);
  await press(page, "Delete purchase");
  assert.equal(await left(page), "$2,000.00");
  assert.deepEqual(page.errors, []);
});

test("the month only resets when asked, and can be undone", async () => {
  const saved = { schema: 1, limit: 100000, start: "2020-01-15T12:00:00Z", past: [],
    purchases: [{ id: "a", cents: 2500, note: "Old", date: "2020-01-31" }] };
  const page = await open(JSON.stringify(saved));
  assert.equal(await left(page), "$975.00", "years later nothing has reset by itself");
  await press(page, "Options");
  if (process.env.SHOTS) await page.screenshot({ path: `${process.env.SHOTS}/options.png` });
  assert.doesNotMatch(await page.locator("#app").innerText(), /undefined|null/);
  await press(page, "Start a new month");
  await press(page, "Cancel");
  assert.equal(await left(page), "$975.00");
  await press(page, "Options");
  await press(page, "Start a new month");
  await press(page, "Start new month");
  assert.equal(await left(page), "$1,000.00");
  assert.equal((await page.evaluate(() => phone.widget)).amount, "$1,000.00");
  await press(page, "Add purchase");
  await amount(page, "10");
  await press(page, "Options");
  await press(page, "Undo last reset");
  assert.equal(await left(page), "$965.00");
});

test("going over budget is clear everywhere", async () => {
  const page = await withLimit("10");
  await press(page, "Add purchase");
  await amount(page, "10.50");
  await page.getByText("Over budget by").waitFor();
  assert.equal(await left(page), "$0.50");
  const widget = await page.evaluate(() => phone.widget);
  assert.deepEqual([widget.title, widget.short, widget.inline, widget.fraction], ["Over budget by", "-$1", "$0.50 over budget", 0]);
});

test("a failed save changes nothing and says so", async () => {
  const page = await withLimit();
  await page.evaluate(() => { phone.failSaves = true; });
  await press(page, "Add purchase");
  await amount(page, "5");
  await page.getByRole("alert").waitFor();
  await press(page, "Cancel");
  assert.equal(await left(page), "$2,000.00");
});

test("a budget that can't be read is never replaced", async () => {
  const page = await open("{damaged");
  await page.getByRole("alert").waitFor();
  assert.equal(await page.getByRole("button", { name: "Set limit" }).count(), 0);
  await page.evaluate(() => { phone.data = JSON.stringify({ schema: 1, limit: 500, start: "2027-01-01T12:00:00Z", purchases: [], past: [] }); });
  await press(page, "Try again");
  assert.equal(await left(page), "$5.00");
});

test("asking for a change hands the text to the phone", async () => {
  const page = await withLimit();
  await press(page, "Options");
  await press(page, "Check for updates");
  await page.getByText("You have the newest version.").waitFor();
  await press(page, "Ask Claude for a change");
  await page.getByLabel("Your request").fill("Make it blue");
  await press(page, "Copy and open Claude");
  assert.equal((await page.evaluate(() => phone.ops.at(-1))).text, "Make it blue");
});

test("a downloaded update is offered", async () => {
  const page = await withLimit();
  await page.evaluate(() => window.budgetUpdateReady());
  await press(page, /update is ready/);
  assert.equal(await page.evaluate(() => phone.ops.at(-1).op), "applyUpdate");
});

test("amounts are read exactly", async () => {
  const page = await open();
  const read = await page.evaluate(() => ["12", "12.5", "$1,204.99", ".5", "12,50", "0.29", "", ".", "abc", "1.2.3", "-4", "1.005", "0"].map(parseCents));
  assert.deepEqual(read, [1200, 1250, 120499, 50, 1250, 29, null, null, null, null, null, null, null]);
});
