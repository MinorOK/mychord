import { spawnSync } from 'node:child_process';
import { createReadStream, existsSync, readFileSync, readdirSync, realpathSync, statSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { homedir } from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const releases = path.join(root, 'build', 'releases');
const configFile = path.join(root, 'config.local.json');
const windows = process.platform === 'win32';
const port = 7357;
const help = [
  'mychord dev          Run in Chrome with demo songs and hot reload',
  'mychord dev-live     Run in Chrome using your configured Supabase database',
  'mychord build-local  Build a local release with demo songs',
  'mychord preview      Serve the newest successful local release on localhost:7357',
  'mychord build        Build production and create a ZIP for Cloudflare Pages',
  'mychord test         Run Flutter tests',
  'mychord check        Run Flutter analyze',
].join('\n');

function run(command, args, extraEnv = {}) {
  const result = spawnSync(command, args, {
    cwd: root, stdio: 'inherit', env: { ...process.env, ...extraEnv },
  });
  if (result.error) throw result.error;
  if (result.status !== 0) {
    process.exitCode = result.status || 1;
    throw new Error('Command did not finish successfully.');
  }
}

function flutter(args) {
  const binary = windows ? 'flutter.bat' : 'flutter';
  const candidates = [
    process.env.FLUTTER_ROOT && path.join(process.env.FLUTTER_ROOT, 'bin', binary),
    ...(process.env.PATH || '').split(path.delimiter).filter(Boolean).map(dir => path.join(dir.replace(/^"|"$/g, ''), binary)),
    path.resolve(root, '../../development/flutter/bin', binary),
    path.join(homedir(), 'OneDrive', 'Documents', 'development', 'flutter', 'bin', binary),
  ];
  const executable = candidates.find(p => p && existsSync(p));
  if (!executable) throw new Error('Flutter SDK not found. Set FLUTTER_ROOT or add flutter/bin to PATH.');
  if (!windows) return run(executable, args);
  // PowerShell invokes the Windows batch launcher with an argument array, including paths with spaces.
  run('powershell.exe', ['-NoLogo', '-NoProfile', '-Command',
    '$flutterArgs = @(ConvertFrom-Json $env:MYCHORD_ARGS); & $env:MYCHORD_SDK @flutterArgs; exit $LASTEXITCODE'], {
    MYCHORD_SDK: executable, MYCHORD_ARGS: JSON.stringify(args),
  });
}

function liveConfig() {
  if (!existsSync(configFile)) throw new Error('Missing config.local.json. See config.example.json.');
  const c = JSON.parse(readFileSync(configFile, 'utf8').replace(/^\uFEFF/, ''));
  if (!c.SUPABASE_PUBLISHABLE_KEY?.startsWith('sb_publishable_') || !c.SUPABASE_URL?.startsWith('https://')) {
    throw new Error('Set the Supabase project URL and publishable key in config.local.json.');
  }
  return c;
}

function verifyRelease(dir) {
  for (const name of ['index.html', 'main.dart.js', 'flutter_bootstrap.js', 'assets/FontManifest.json', 'assets/AssetManifest.bin.json']) {
    if (!statSync(path.join(dir, name), { throwIfNoEntry: false })?.size) {
      throw new Error('Incomplete release, missing or empty: ' + name);
    }
  }
}

function build(live) {
  const config = live ? liveConfig() : null;
  const stamp = new Date().toISOString().replace(/[:.]/g, '-');
  const dir = path.join(releases, (live ? 'production-' : 'local-') + stamp);
  const args = ['build', 'web', '--release', '--output=' + dir];
  if (live) args.push('--dart-define-from-file=config.local.json');
  flutter(args);
  verifyRelease(dir);
  if (!live) {
    writeFileSync(dir + '.ready', '');
    console.log('Local release: ' + dir + '\nPreview with: mychord preview');
    return;
  }
  const js = readFileSync(path.join(dir, 'main.dart.js'), 'utf8');
  if (!js.includes(config.SUPABASE_URL) || !js.includes(config.SUPABASE_PUBLISHABLE_KEY)) {
    throw new Error('The compiled app is missing its production settings.');
  }
  const zip = dir + '.zip';
  if (windows) {
    run('powershell.exe', ['-NoLogo', '-NoProfile', '-Command',
      "$ErrorActionPreference='Stop'; Add-Type -AssemblyName System.IO.Compression.FileSystem; [IO.Compression.ZipFile]::CreateFromDirectory($env:MYCHORD_OUTPUT, $env:MYCHORD_ARCHIVE, [IO.Compression.CompressionLevel]::Optimal, $false)"],
      { MYCHORD_OUTPUT: dir, MYCHORD_ARCHIVE: zip });
  } else {
    const archived = spawnSync('zip', ['-qr', zip, '.'], { cwd: dir, stdio: 'inherit' });
    if (archived.status !== 0) throw new Error('Could not create release ZIP.');
  }
  console.log('Upload this ZIP to Cloudflare Pages:\n' + zip);
}

const mime = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json',
  '.wasm': 'application/wasm', '.css': 'text/css', '.otf': 'font/otf', '.png': 'image/png' };

function preview() {
  const folders = existsSync(releases) ? readdirSync(releases, { withFileTypes: true }) : [];
  const newest = folders.filter(f => f.isDirectory() && f.name.startsWith('local-'))
    .map(f => path.join(releases, f.name)).sort().reverse().find(dir => {
      if (!existsSync(dir + '.ready')) return false;
      try { verifyRelease(dir); return true; } catch { return false; }
    });
  if (!newest) throw new Error('No local release found. Run mychord build-local first.');
  const dir = realpathSync(newest);
  const server = createServer((req, res) => {
    try {
      const route = decodeURIComponent(new URL(req.url, 'http://localhost').pathname);
      const file = realpathSync(path.resolve(dir, '.' + (route === '/' ? '/index.html' : route)));
      if (!file.startsWith(dir + path.sep) || !statSync(file).isFile()) throw new Error('Not found');
      res.writeHead(200, { 'Content-Type': mime[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
      createReadStream(file).on('error', () => res.destroy()).pipe(res);
    } catch {
      res.writeHead(404); res.end();
    }
  });
  server.on('error', err => {
    console.error(err.code === 'EADDRINUSE' ? 'Port 7357 is in use. Stop the other mychord server first.' : err.message);
    process.exitCode = 1;
  });
  server.listen(port, '127.0.0.1', () => console.log('http://127.0.0.1:' + port + '/  (Ctrl+C to stop)'));
}

try {
  switch (process.argv[2] || 'help') {
    case 'dev': case 'dev-live': {
      const args = ['run', '-d', 'chrome', '--web-port', String(port)];
      if (process.argv[2] === 'dev-live') { liveConfig(); args.push('--dart-define-from-file=config.local.json'); }
      flutter(args);
      break;
    }
    case 'build': build(true); break;
    case 'build-local': build(false); break;
    case 'preview': preview(); break;
    case 'test': flutter(['test', '--file-reporter=expanded:build/test-results.log']); break;
    case 'check': flutter(['analyze']); break;
    case 'help': case '--help': console.log(help); break;
    default: throw new Error('Unknown command.\n' + help);
  }
} catch (error) {
  console.error(error.message);
  process.exitCode ||= 1;
}
