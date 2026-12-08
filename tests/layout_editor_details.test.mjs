import assert from 'node:assert/strict';
import { test } from 'node:test';
import { descriptionExcerpt } from '../tools/layout_editor/page/details.js';

test('description excerpt uses one line and leaves short descriptions intact', () => {
  assert.equal(descriptionExcerpt(''), '');
  assert.equal(descriptionExcerpt('  A narrow path.\n\nTall trees.  '), 'A narrow path. Tall trees.');
  assert.equal(descriptionExcerpt('a'.repeat(160)), 'a'.repeat(160));
});

test('description excerpt truncates after 160 characters without splitting a Unicode code point', () => {
  const first = `${'a'.repeat(159)}🌿`;
  assert.equal(descriptionExcerpt(`${first} more`), `${first}…`);
  assert.equal(descriptionExcerpt('one two three', 8), 'one two…');
});
