// Usage: parser_test.cjs <parser.js> <parser.wasm>
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');

const [js, wasm] = process.argv.slice(2).map((file) => path.resolve(file));

(async () => {
  assert.deepStrictEqual([...fs.readFileSync(wasm).subarray(0, 4)], [0x00, 0x61, 0x73, 0x6d]);
  assert.ok(fs.readFileSync(js, 'utf8').includes('parser.wasm'), 'the .js file loads the .wasm file');

  const errors = [];
  const parser = await require(js)({ onParseError: (message) => errors.push(message) });
  const parseOr = (text, fallback) => parser.ccall('parse_or', 'number', ['string', 'number'], [text, fallback]);
  assert.strictEqual(parseOr('42', -1), 42);
  assert.deepStrictEqual(errors, []);
  assert.strictEqual(parseOr('x', -1), -1);
  assert.deepStrictEqual(errors, ['not a number: x']);
  console.log('ok');
})().catch((error) => {
  console.error(error);
  process.exit(1);
});
