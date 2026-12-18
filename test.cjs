const fs = require('node:fs');
const assert = require('node:assert/strict');
const vm = require('node:vm');
const moduleBox = {exports:{}};
const page = fs.readFileSync('index.html','utf8');
vm.runInNewContext(page.match(/<script>([\s\S]*?)<\/script>/)[1], {module:moduleBox});
const {rewrite,buildBrief}=moduleBox.exports;
for(const [req,insult,swear] of [
  ['Fix jump.\nKeep height and controller.', /dumbass|toaster/i,/damn|fuck|shit/i],
  ['修跳跃。不要改跳跃高度。', /笨蛋|蠢货|废物/, /他妈|狗屁/]
]){
  const details={expected:'same height'};
  const clean=buildBrief(req,details);
  assert.ok(clean.includes(req));
  assert.doesNotMatch(clean,swear);
  assert.match(clean,/Expected: same height/);
  const rage=[1,2,3].map(level=>rewrite(req,level,details));
  for(const out of rage){assert.match(out,insult);assert.match(out,swear);assert.ok(out.endsWith(clean));}
  assert.equal(new Set(rage).size,3);
}
assert.equal(rewrite('  ',2),'');
assert.doesNotMatch(page,/Allow profanity|id="swear"/);
assert.match(rewrite('Fix jump',1.5),/dumbass/i);
console.log('English/Chinese × 3 heat levels: uncensored insults, exact brief and clean separation passed.');
