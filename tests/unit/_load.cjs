'use strict';

// Loads a QML ".pragma library" JavaScript file into an isolated vm context
// so it can be unit-tested with plain Node.
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

// A ".import "x.js" as Alias" line is followed like QML does, relative to the
// module's own folder. `imports` can map an alias to another project path.
module.exports = function loadQmlJs(relativePath, imports) {
    const sourcePath = path.join(__dirname, '../..', relativePath);
    const text = fs.readFileSync(sourcePath, 'utf8');
    const source = text.replace(/^\s*\.(?:pragma|import)\b.*$/gm, '');

    const wanted = {};
    for (const line of text.matchAll(/^\s*\.import\s+"([^"]+\.js)"\s+as\s+(\w+)\s*$/gm))
        wanted[line[2]] = path.join(path.dirname(relativePath), line[1]);
    Object.assign(wanted, imports || {});

    const context = {};
    for (const [alias, file] of Object.entries(wanted))
        context[alias] = loadQmlJs(file);
    vm.createContext(context);
    vm.runInContext(source, context, { filename: sourcePath });
    return context;
};
