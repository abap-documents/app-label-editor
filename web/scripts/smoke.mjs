import {chromium} from "playwright";
import {serve} from "@abap-documents/tools/tools/app/serve.mjs";
import assert from "node:assert/strict";
import fs from "node:fs/promises";

const server = process.env.DEMO_URL ? null : await serve(0);
const url = process.env.DEMO_URL || "http://127.0.0.1:" + server.address().port + "/app-label-editor/";
let browser, page;
try {
  browser = await chromium.launch();
  page = await browser.newPage({viewport: {width: 1600, height: 1000}});
  const failures = [];
  page.on("pageerror", error => failures.push(error.message));
  page.on("console", msg => {
    if (msg.type() === "error") console.error(msg.text().slice(0, 400));
  });
  page.on("request", req => {
    if (req.method() === "POST") failures.push("Unexpected network POST " + req.url());
  });
  const click = name => page.getByRole("button", {name, exact: true}).first().click();
  const visible = text => page.getByText(text, {exact: false}).first().waitFor({timeout: 90000});
  await page.goto(url, {waitUntil: "domcontentloaded"});
  await visible("4 elements");
  // Every field has the name its label shows.
  for (const [role, name] of [["textbox", "Width (mm)"], ["textbox", "Height (mm)"], ["combobox", "Print resolution"], ["textbox", "ZPL output"]])
    assert.equal(await page.getByRole(role, {name, exact: true}).count(), 1, name);
  // Replace from grid with nothing pasted says so and keeps the label.
  await click("Replace from grid");
  await page.getByText("Paste grid rows first", {exact: false}).first().waitFor({timeout: 15000});
  await click("Preview");
  await visible("4 elements");
  // Rows the label cannot be made of are refused; the label and its picture stay.
  await page.getByPlaceholder("Paste grid rows", {exact: false}).fill("TEXT;4;4;5;Good\nDear customer");
  await click("Replace from grid");
  await visible("The label is unchanged. ");
  await click("Preview");
  await visible("4 elements");
  // A size that is no number says which row it is, and how a number is written.
  const width = page.getByRole("textbox", {name: "Width (mm)", exact: true});
  await width.fill("62,5");
  await click("Preview");
  await visible("like 62.5.");
  await width.fill("100");
  await click("EAN-13");
  await visible("5 elements");
  await page.locator('.sapMLIB input[value="400638133393"]').fill("no digits");
  await click("Preview");
  await visible("Row 5 is refused.");
  await click("Example");
  await visible("4 elements");
  await click("Text");
  await visible("5 elements");
  async function checkExport(button, filename, signature) {
    const [file] = await Promise.all([page.waitForEvent("download"), click(button)]);
    assert.equal(file.suggestedFilename(), filename);
    const content = await fs.readFile(await file.path());
    assert.ok(content.includes(signature), "Unexpected export content");
    console.log(url, filename, content.length, "bytes");
  }
  await checkExport("ZPL", "label.zpl", "^XA");
  await checkExport("SVG source", "label.svg.txt", "<svg");
  await page.goto(url+"tools.html");
  await click("Add element");
  assert.match(await page.inputValue("#rows"),/Delivery/);
  // The keyboard alone selects an element and moves it.
  await page.locator("#board button").nth(1).focus();
  await page.keyboard.press("Enter");
  assert.deepEqual(await page.locator("#board button").evaluateAll(all => all.map(b => b.getAttribute("aria-pressed"))), ["false", "true", "false"]);
  await page.keyboard.press("ArrowRight");await page.keyboard.press("ArrowDown");
  assert.equal((await page.inputValue("#rows")).split("\n")[1], "QR;5;17;0.5;4711");
  assert.equal(await page.evaluate(() => document.activeElement.textContent), "QR 4711");
  // A message ends with the next element that is added.
  await page.fill("#value", "");await click("Add element");
  assert.match(await page.innerText("#status"), /Check content/);
  await page.fill("#value", "Extra");await click("Add element");
  assert.equal(await page.innerText("#status"), "");
  await click("Delete selected");
  // A file dialog closed without a file says nothing.
  await page.locator("#file").evaluate(input => {input.value = ""; input.dispatchEvent(new Event("change"))});
  await page.waitForTimeout(200);
  assert.doesNotMatch(await page.innerText("#status"), /Invalid/);
  await page.selectOption("#profile","100,150,12");
  assert.equal(await page.inputValue("#dpi"),"12");
  await page.fill("#value","{SKU}");
  await click("Add element");
  await page.locator("summary").click();
  const [batch]=await Promise.all([page.waitForEvent("download"),click("Export bound labels")]);
  assert.equal(JSON.parse(await fs.readFile(await batch.path()))[1].items.at(-1)[4],"P200");
  await page.evaluate(app => sessionStorage.setItem("adoc.transfer." + app, JSON.stringify({
    project: {name: "Smoke"}, title: "Smoke", buyer: "Example", number: "42", rows: "Pump;2;", source: "Hello", until: Date.now()+60000
  })), "z2ui5_cl_label_editor");
  // Delete selected removes every highlighted element; a size set by hand leaves the stock.
  await page.locator("#board button").nth(0).click();
  await page.locator("#board button").nth(1).click({modifiers: ["Shift"]});
  assert.equal(await page.locator("#board .active").count(), 2);
  await click("Delete selected");
  assert.equal(await page.locator("#board button").count(), 2);
  await page.fill("#w", "90");
  await page.locator("#w").blur();
  assert.equal(await page.inputValue("#profile"), "");
  await page.goto(url, {waitUntil: "domcontentloaded"});
  await page.getByText("Return snapshot to Studio", {exact:true}).waitFor({timeout:90000});
  await page.getByText('Tools · Alt+M',{exact:true}).waitFor();
  await page.keyboard.press('Alt+m');
  await page.locator('details[open] nav a[href="/app-branding-editor/"]').waitFor();
  await page.keyboard.press('Alt+m');
  assert.deepEqual(failures, []);
} catch (error) {
  console.error(await page?.locator("body").innerText({timeout: 3000}).catch(() => ""));
  throw error;
} finally {
  await browser?.close();
  server?.close();
}
