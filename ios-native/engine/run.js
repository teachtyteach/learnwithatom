const vm=require('vm'),fs=require('fs');const c=vm.createContext({console});c.__store={};
const R=(f)=>vm.runInContext(fs.readFileSync(f,'utf8'),c,{filename:f});
R('shim.js');const t=Date.now();try{R('site.js')}catch(e){console.log('SITE ERR',e.stack.split('\n').slice(0,6).join('\n').slice(0,900))}console.log('load',Date.now()-t);
module.exports={c,R,ev:s=>vm.runInContext(s,c)};
if(require.main===module){console.log(vm.runInContext(`JSON.stringify([typeof UNITS,typeof goTab,UNITS.length,Object.keys(LOCKER).map(k=>k+':'+LOCKER[k].items.length),gen('sysGraph').ask])`,c))}
