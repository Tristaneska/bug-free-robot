'use strict';
// Exercise the same functions that ship in the ZIP, without a DOM or a network.
const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const text = fs.readFileSync('dist/Luma-PC-Doctor.cmd','utf8');
const code = text.split('<script>')[1].split('function render(')[0];
const {analyse,summary} = vm.runInNewContext(code+'\n({analyse,summary})');
const G = 2**30;
const mock = {time:'12.01.2026 10:11',cpu:[15,30,45,20,15],available:8*G,total:16*G,
  size:250*G,free:150*G,drive:'C:',disks:[0,0],startup:['PRIVATE APP'],
  temp:{bytes:234,files:1},ramApps:[{ProcessName:'PRIVATE PROCESS',WorkingSet64:500*G}]};
const run = changes=>analyse({...mock,...changes});
const level = (i,changes)=>run(changes).metrics[i].level;
assert(run({}).metrics.every(m=>m.level==='good'));
assert.equal(run({}).metrics[0].value,'25');
assert.equal(level(0,{cpu:[0,0,0,0,0]}),'good');
assert.equal(level(0,{cpu:[85,90,90,100,100]}),'warn');
assert.equal(level(0,{cpu:[101,null,-1]}),'na');
assert.equal(level(1,{available:0}),'bad');
assert.equal(level(1,{total:0}),'na');
assert.equal(level(1,{available:20*G}),'na');
assert.equal(level(1,{total:10*G,available:2*G}),'warn');
assert.equal(level(2,{free:0}),'bad');
assert.equal(level(2,{free:9*G}),'warn');
assert.equal(level(2,{size:1000*G,free:99*G}),'warn');
assert.equal(level(2,{free:500*G}),'na');
assert.equal(level(3,{disks:[]}), 'na');
assert.equal(level(3,{disks:[0,5]}),'na');
assert.equal(level(3,{disks:[0,1]}),'warn');
assert.equal(level(3,{disks:[1,2,null]}),'bad');
assert.match(run({free:G,disks:[2]}).steps[0].title,/Sichere/);
assert.match(run({startup:Array(8).fill('X')}).steps[0].title,/Autostart/);
assert.match(run({temp:{bytes:2*G,files:3,partial:true}}).steps[0].body,/mindestens/);
assert(analyse({}).metrics.every(m=>m.level==='na'));
assert.doesNotMatch(summary(mock,run({})),/PRIVATE/);
assert.match(summary(mock,run({})),/25 %/);
console.log('Report and privacy checks passed.');
