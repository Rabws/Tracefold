// Only built-in Node APIs and the bundled MoonBit module.
import {createReadStream} from 'node:fs';
import {render, gate} from './dist/tracefold.mjs';

async function run(args) {
  const opts = args.filter(x => x.startsWith('-'));
  const files = args.filter(x => !x.startsWith('-'));
  const html = opts.includes('--html'), strict = opts.includes('--gate');
  if (files.length > 1 || opts.some(x => !['--gate','--html','--summary'].includes(x))
      || (html && (strict || opts.includes('--summary')))) {
    console.error('node tracefold.mjs [--gate] [--summary] [FILE]  |  --html [FILE]');
    process.exitCode = 64;
    return;
  }
  function invalid(error) {
    process.exitCode = strict ? 2 : 0;
    console.log(JSON.stringify({status:'INCOMPLETE',error}));
  }
  let length = 0;
  const parts = [];
  try {
    for await (const buf of files.length ? createReadStream(files[0]) : process.stdin) {
      length += buf.length;
      if (length > 1048576) return invalid('size');
      parts.push(buf);
    }
  } catch {
    process.exitCode = 74;
    console.log('{"status":"INCOMPLETE","error":"read"}');
    return;
  }
  let input;
  try { input = new TextDecoder('utf-8',{fatal:true}).decode(Buffer.concat(parts)); }
  catch { return invalid('utf8'); }
  const output = render(input, html ? 'html' : opts.includes('--summary') ? 'summary' : 'json');
  if (strict) process.exitCode = gate(output);
  process.stdout.write(output + '\n');
}
await run(process.argv.slice(2));
