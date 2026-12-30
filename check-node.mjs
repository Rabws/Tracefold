import {spawnSync} from 'node:child_process';
import {readFileSync as read} from 'node:fs';
import assert from 'node:assert/strict';
const native = process.argv.includes('--native');
const isolated = process.argv.includes('--offline');
const exe = '_build/native/release/build/cmd/cmd.exe';
let runs=0, comparisons=0;
function run(input, args, expected, file=false) {
  const nodeArgs=isolated ? ['--permission','--allow-fs-read=.','--import','./offline-check.mjs'] : [];
  const options={input:file ? undefined : input, maxBuffer: 32*1024*1024,timeout:15000};
  const res=spawnSync(process.execPath,[...nodeArgs,'tracefold.mjs',...args,...(file?[file]:[])],options);
  assert.equal(res.status,expected,JSON.stringify(args)+' '+res.stderr+' '+res.stdout?.subarray(0,150));
  runs++;
  if (native && !file && expected!==74) {
    const ref=spawnSync(exe,args,options);
    assert.equal(ref.status,expected);
    assert.ok(ref.stdout.equals(res.stdout),'native differs '+args+' case '+runs);
    comparisons++;
  }
  return res.stdout;
}
for (const [name,status] of Object.entries({go:0,sample:0,broken:1,fail:1,errors:1})) {
  const path='fixtures/'+name+'.jsonl', input=read(path), expected=read('fixtures/'+name+'.expected.json');
  assert.ok(run(input,['--gate'],status).equals(expected));
  assert.ok(run(input,[],0).equals(expected));
  assert.ok(run(input,['--gate'],status,path).equals(expected));
  const short=JSON.parse(run(input,['--gate','--summary'],status));
  assert.ok(!('timeline' in short || 'unfinished' in short));
  const cut=input.toString().trimEnd().split('\n').slice(0,-1).join('\n');
  assert.equal(JSON.parse(run(cut,['--gate'],2)).status,'INCOMPLETE');
  if (['errors','broken'].includes(name)) assert.ok(run(input,['--html'],0).equals(read('reports/'+name+'.html')));
}
const go=read('fixtures/go.jsonl','utf8');
for (const input of ['', '{',go+'{}',go+'{"Action":"pass","Action":"start","Package":"x"}',
  go.replace('"Elapsed":0','"Elapsed":null'),go.replace('"Action":"pass"','"Action":"pass","FailedBuild":"x"'),
  Buffer.from([255]),Buffer.alloc(1048577),Buffer.alloc(1048576),'\n'.repeat(20001)]) {
  assert.equal(JSON.parse(run(input,['--gate'],2)).status,'INCOMPLETE');
}
const skip='{"Action":"start","Package":"x"}\n{"Action":"skip","Package":"x"}';
assert.equal(JSON.parse(run(skip,['--gate'],3)).status,'NO_PASS');
run(skip,[],0);
run(go.replaceAll('\n','\r\n'),['--gate'],0);
run(go,['--gate','--html'],64);
run(go,['--gat'],64);
run('', ['--gate'],74,'fixtures/missing-file.jsonl');
const privateLog='{"Package":"PRIVATE","Action":"start"}';
assert.ok(!run(privateLog,['--summary'],0).toString().includes('PRIVATE'));
for (const [name,status] of [['go',0],['errors',1],['cut',2]]) {
 const path=name==='cut'?'demos/cut.jsonl':'fixtures/'+name+'.jsonl';
 assert.ok(run(read(path),['--summary','--gate'],status).equals(read('demos/'+name+'.json')));
}
console.log({runs,comparisons,isolated});
