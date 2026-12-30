// Test harness only. Allow exactly the local modules and fs. Block global fetch.
import {registerHooks} from 'node:module';
globalThis.fetch = () => { throw new Error('network disabled in tests'); };
const allowed = new Set(['node:fs',new URL('tracefold.mjs', import.meta.url).href,
  new URL('dist/tracefold.mjs',import.meta.url).href]);
registerHooks({resolve(spec, ctx, next) {
  const result = next(spec,ctx);
  if (!allowed.has(result.url)) throw Error('Unexpected dependency '+result.url);
  return result;
}});
