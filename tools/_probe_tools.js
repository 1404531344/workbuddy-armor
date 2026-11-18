'use strict';
// 一次性探针：拉起 armor_mcp_server.js，走标准 stdio，打印 tools/list 与 status 结果。
const { spawn } = require('child_process');

const child = spawn('C:\\Program Files\\nodejs\\node.exe',
  ['D:\\App\\WorkBuddy\\_armor_tools\\armor_mcp_server.js'],
  { stdio: ['pipe', 'pipe', 'pipe'] });

let out = '';
let err = '';
child.stdout.setEncoding('utf8');
child.stderr.setEncoding('utf8');
child.stdout.on('data', (d) => { out += d; });
child.stderr.on('data', (d) => { err += d; });

const msgs = [
  { jsonrpc: '2.0', id: 1, method: 'initialize', params: { protocolVersion: '2025-06-18', clientInfo: { name: 'probe', version: '0' } } },
  { jsonrpc: '2.0', method: 'notifications/initialized' },
  { jsonrpc: '2.0', id: 2, method: 'tools/list' },
  { jsonrpc: '2.0', id: 3, method: 'tools/call', params: { name: 'armor_status', arguments: {} } },
];

let i = 0;
function send() {
  if (i >= msgs.length) {
    setTimeout(() => {
      child.kill();
      const lines = out.split('\n').filter(Boolean);
      const parsed = lines.map((l) => { try { return JSON.parse(l); } catch (_) { return null; } }).filter(Boolean);
      const init = parsed.find((p) => p.id === 1);
      const list = parsed.find((p) => p.id === 2);
      const st = parsed.find((p) => p.id === 3);
      const report = {
        serverInfo: init && init.result && init.result.serverInfo,
        instructions_len: init && init.result && init.result.instructions ? init.result.instructions.length : 0,
        tool_count: list && list.result && list.result.tools ? list.result.tools.length : 0,
        tool_names: list && list.result && list.result.tools ? list.result.tools.map((t) => t.name) : [],
        status_text_head: st && st.result && st.result.content ? String(st.result.content[0].text).slice(0, 220) : null,
        stderr: err,
      };
      console.log(JSON.stringify(report, null, 2));
      process.exit(0);
    }, 1200);
    return;
  }
  child.stdin.write(JSON.stringify(msgs[i]) + '\n');
  i++;
  setTimeout(send, 250);
}
send();
