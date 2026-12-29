process.chdir('/home/claude/nat/eng');const {ev,R}=require('/home/claude/nat/eng/run.js');R('api.js');
require('fs').writeFileSync('/tmp/ms.json',ev(`JSON.stringify(Object.keys(S8.MS).map(function(k){var o=[];for(var i=0;i<1500;i++){var p=S8.MS[k]();if(p)o.push({ask:p.ask,choices:p.choices,right:p.right,whys:p.whys,hint:p.hint})}return [k,o]}))`));
