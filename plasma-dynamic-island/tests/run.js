const fs = require('node:fs');
const { spawnSync } = require('node:child_process');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
const python = process.env.DI_PYTHON || path.join(root, '.venv', 'bin', 'python');
if (!fs.existsSync(python)) {
    console.error('Set up the test environment with: uv venv --python python3 && uv pip install -r requirements.txt');
    process.exit(1);
}
const runner = process.env.QML_TEST_RUNNER || [
    '/usr/lib64/qt6/bin/qmltestrunner', '/usr/lib/qt6/bin/qmltestrunner',
].find(file => fs.existsSync(file)) || 'qmltestrunner';
for (const [command, args] of [
    [python, ['-m', 'unittest', 'discover', '-s', 'tests', '-p', 'test_system_metrics.py']],
    [process.execPath, ['tests/test-shelf.js']],
    [runner, ['-input', 'tests/qml']],
]) {
    const result = spawnSync(command, args, {
        cwd: root, stdio: 'inherit', timeout: 60000,
        env: { ...process.env, QT_QPA_PLATFORM: 'offscreen', QT_QUICK_BACKEND: 'software', QT_QUICK_CONTROLS_STYLE: 'Basic' },
    });
    if (result.error) console.error(result.error.message);
    if (result.status !== 0) process.exit(result.status || 1);
}
