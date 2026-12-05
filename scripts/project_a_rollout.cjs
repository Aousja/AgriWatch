'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { createHash } = require('node:crypto');

const deployment = [
  'supabase/rollout/project_a_preflight.sql',
  'supabase/rollout/project_a_pilot_registry.sql',
  'supabase/migrations/20261203_farmer_workspace.sql',
  'supabase/migrations/20261204_farmer_workspace_hardening.sql',
  'supabase/migrations/20261205_farmer_workspace_retry.sql',
  'supabase/rollout/project_a_farm_pilot.sql',
  'supabase/proposals/20261204_authority_workspace_v1.sql',
];
const rollback = [
  'supabase/rollout/project_a_pilot_disable.sql',
  'supabase/proposals/authority_disable_v1.sql',
];

function assemble(files) {
  const parts = files.map(file => {
    const source = fs.readFileSync(path.join(__dirname, '..', file), 'utf8').replace(/\r\n/g, '\n');
    const wrapped = /^begin;$/m.test(source);
    if (wrapped !== /(?:^|\n)commit;\s*$/.test(source)) throw new Error(`Unpaired transaction in ${file}`);
    const body = wrapped ? source.replace(/^begin;\n/m, '').replace(/^commit;\s*$/m, '') : source;
    if (file === deployment[0]) {
      return `-- ${file}\ndo $guard$\ndeclare problems text;\nbegin\n`
        + `select string_agg(failure, '; ') into problems from (\n${body.trim().replace(/;$/, '')}\n) failures;\n`
        + `if problems is not null then raise exception '%', problems; end if;\nend\n$guard$;\n`;
    }
    return `-- ${file}\n${body.trim()}\n`;
  });
  return `begin;\nset local lock_timeout = '5s';\nset local statement_timeout = '60s';\n\n${parts.join('\n')}\nnotify pgrst, 'reload schema';\ncommit;\n`;
}

if (require.main === module) {
  const [mode, output] = process.argv.slice(2);
  if (!['apply', 'rollback'].includes(mode) || !output) throw new Error('Usage: node scripts/project_a_rollout.cjs apply|rollback output.sql');
  const sql = assemble(mode === 'apply' ? deployment : rollback);
  fs.writeFileSync(output, sql, { flag: 'wx' });
  process.stdout.write(`${createHash('sha256').update(sql).digest('hex')}  ${output}\n`);
}
module.exports = { assemble, deployment, rollback };
