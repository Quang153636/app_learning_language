const test = require('node:test');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
test('incorrect Terms words stop locally and distinguish the prompt from M07', () => {
  const result = spawnSync(
    process.execPath,
    [
      '-e',
      `
   const input=new (require('node:stream').PassThrough)();
   Object.defineProperty(process,'stdin',{value:input});
   input.isTTY=true;
   input.setRawMode=()=>{};
   const write=process.stdout.write.bind(process.stdout);
   let sent=false;
   process.stdout.write=(chunk,...rest)=>{
     if(!sent&&String(chunk).includes('ACCEPT')){sent=true;setImmediate(()=>input.write('ACCEPT TERMS\\r'));}
     return write(chunk,...rest);
   };
   Object.defineProperty(process.stdout,'isTTY',{value:true});
   const docs=require('./scripts/d11-sandbox.cjs').policies();
   globalThis.fetch=async url=>{
     if(!url.endsWith('/policies/current'))throw Error('unexpected call');
     return {ok:true,json:async()=>docs};
   };
   process.argv[2]='A';
   require('./scripts/d11-owner.cjs');
 `,
    ],
    {
      cwd: require('node:path').resolve(__dirname, '..'),
      input: 'ACCEPT TERMS\\n',
      encoding: 'utf8',
      timeout: 10000,
    },
  );
  assert.equal(result.status, 1);
  assert.match(result.stdout, /Nhập chính xác ACCEPT rồi nhấn Enter/);
  assert.match(result.stderr, /TERMS_CONFIRM/);
  assert.doesNotMatch(result.stderr, /M07/);
});
test('unavailable D11 server reports a connection error before any policy action', () => {
  const result = spawnSync(
    process.execPath,
    ['-e', `
      Object.defineProperty(process.stdin,'isTTY',{value:true});
      Object.defineProperty(process.stdout,'isTTY',{value:true});
      globalThis.fetch=async()=>{throw Object.assign(Error('connect failed'),{cause:{code:'ECONNREFUSED'}})};
      process.argv[2]='A';
      require('./scripts/d11-owner.cjs');
    `],
    { cwd: require('node:path').resolve(__dirname, '..'), encoding: 'utf8', timeout: 10000 },
  );
  assert.equal(result.status, 1);
  assert.match(result.stderr, /M07.*(HTTP_UNAVAILABLE|ECONNREFUSED)/);
  assert.doesNotMatch(result.stdout, /local-test-terms|ACCEPT/);
});
