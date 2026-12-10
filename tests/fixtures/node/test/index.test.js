import test from 'node:test';
import assert from 'node:assert/strict';
import { greeting } from '../src/index.js';

test('greeting returns the expected value', () => {
  assert.equal(greeting(), 'hello from Node.js');
});
