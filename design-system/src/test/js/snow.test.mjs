// Lightweight tests for the seasonal snow helpers. No dependencies:
// run with `node --test src/test/js/` from design-system/ (npm test).
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import test from "node:test";

const require = createRequire(import.meta.url);
const { isInSeason, isHidden, rememberHidden, HIDDEN_KEY } = require(
  "../../main/resources/js/snow.js"
);

test("season gate covers December through January 1 only", () => {
  assert.equal(isInSeason(new Date(2026, 11, 1)), true, "Dec 1");
  assert.equal(isInSeason(new Date(2026, 11, 31)), true, "Dec 31");
  assert.equal(isInSeason(new Date(2027, 0, 1)), true, "Jan 1");
  assert.equal(isInSeason(new Date(2027, 0, 2)), false, "Jan 2");
  assert.equal(isInSeason(new Date(2026, 10, 30)), false, "Nov 30");
  assert.equal(isInSeason(new Date(2026, 6, 15)), false, "Jul 15");
});

test("hide choice persists via storage", () => {
  const store = new Map();
  const storage = {
    getItem: (key) => (store.has(key) ? store.get(key) : null),
    setItem: (key, value) => store.set(key, value),
  };
  assert.equal(isHidden(storage), false);
  assert.equal(rememberHidden(storage), true);
  assert.equal(store.get(HIDDEN_KEY), "1");
  assert.equal(isHidden(storage), true);
});

test("unavailable storage is tolerated", () => {
  const broken = {
    getItem: () => {
      throw new Error("denied");
    },
    setItem: () => {
      throw new Error("denied");
    },
  };
  assert.equal(isHidden(broken), false);
  assert.equal(rememberHidden(broken), false);
});
