"""Compare the preview's actual Android bridge requests with libkhattati."""
import ctypes
import json
import pathlib
import subprocess

root = pathlib.Path(__file__).resolve().parents[1]
requests = subprocess.check_output(['node', '-e', """
const vm = require('node:vm'), fs = require('node:fs');
const model = vm.createContext({});
vm.runInContext(fs.readFileSync('assets/linked/model.js','utf8'),model);
const catalog = require('./assets/catalog.json');
model.Khattati = {allocate(json) {
  const actual = model.offlineSlots(JSON.parse(json));
  console.log(JSON.stringify([json, actual]));
  return JSON.stringify(actual);
}};
for (let g=1;g<=6;g++) {
  const lessons = catalog.filter(l=>l.grade===g);
  const c = model.basePlan(true,g);
  const {rows} = model.schedule(lessons,c,{});
  const taught = {[rows[2].key]:rows[2].day,[rows[8].key]:rows[8].day};
  model.schedule(lessons,c,taught);
  model.schedule(lessons,{...c,end:rows[10].day},taught);
  model.schedule(lessons,{...c,limits:{[rows[4].key]:rows[5].day}},taught);
  model.schedule(lessons,{...c,start:rows[3].day},taught);
}
"""], cwd=root)
engine = ctypes.CDLL(str(root/'rust/target/debug/libkhattati.so'))
engine.kh_schedule.argtypes = [ctypes.c_char_p]
engine.kh_schedule.restype = ctypes.c_void_p
engine.kh_free.argtypes = [ctypes.c_void_p]
engine.kh_free.restype = None
assert len(requests.splitlines()) == 30
for case, line in enumerate(requests.splitlines()):
    payload, expected = json.loads(line)
    result = engine.kh_schedule(payload.encode())
    assert result, case
    try:
        assert json.loads(ctypes.string_at(result)) == expected, case
    finally:
        engine.kh_free(result)
print('All 30 preview and native schedules match')
