const vm=require('vm'),fs=require('fs');const c=vm.createContext({console,Intl});c.__store=global.STORE||{};
const R=f=>vm.runInContext(fs.readFileSync(f,'utf8'),c,{filename:f});
c.__app='read';R(__dirname+'/shim.js');const t=Date.now();try{R(__dirname+'/read.js')}catch(e){console.log('READ ERR',e.stack.split('\n').slice(0,6).join('\n').slice(0,900))}if(!global.QUIET)console.log('load',Date.now()-t);
module.exports={c,ev:s=>vm.runInContext(s,c)};
if(require.main===module)console.log(module.exports.ev('NATR.ping()'));
