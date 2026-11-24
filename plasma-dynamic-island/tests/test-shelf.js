const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const shelf = vm.createContext({});
vm.runInContext(fs.readFileSync('dynamic-island/contents/code/shelf.js', 'utf8'), shelf);
const values = value => Array.from(value);
assert.equal(shelf.normalize('file://localhost/home/a%20b.txt'), 'file:///home/a%20b.txt');
assert.equal(shelf.normalize('FILE:///tmp/./a/../c'), 'file:///tmp/c');
assert.equal(shelf.name('file:///tmp/t%E1%BB%87p%20%23%3F.txt'), 'tệp #?.txt');
assert.equal(shelf.normalize('file:///tmp/tệp.txt'), 'file:///tmp/t%E1%BB%87p.txt');
for (const invalid of ['https://example.com/a', 'javascript:alert(1)', 'file://server/a', 'file:/tmp/a', 'file:///tmp/%', 'file:///tmp/%0Aevil', 'file:///tmp/%00', 'file:///tmp/%2Fother', 'file:///tmp/%5Cother', 'file:///tmp/a?x', 'file:///tmp/a#x', 'file:///tmp/a\nfile:///tmp/b', null, {}]) {
    assert.equal(shelf.normalize(invalid), '', String(invalid));
}
assert.deepEqual(values(shelf.add(['file:///tmp/a'], ['file://localhost/tmp/a', 'file:///tmp/%61', 'file:///tmp/b', 'https://a'])), ['file:///tmp/a', 'file:///tmp/b']);
assert.equal(shelf.add([], Array.from({length: 25}, (_, i) => 'file:///tmp/' + i)).length, 20);
assert.deepEqual(values(shelf.remove(['file:///tmp/a', 'file:///tmp/b'], 'file://localhost/tmp/a')), ['file:///tmp/b']);
assert.deepEqual(values(shelf.add([], 'file:///tmp/a')), []);
console.log('Shelf URL validation: passed');
