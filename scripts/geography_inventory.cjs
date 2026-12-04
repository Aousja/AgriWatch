// Reproducible handoff of existing geometry identifiers; never invent model IDs.
const fs = require('node:fs');
const g = JSON.parse(fs.readFileSync('assets/data/pakistan-geography.json','utf8'));
const rows = g.districts.map(({id,name,province})=>({boundary_id:id,name_en:name,province,
 boundary_catalog:'geoboundaries-pak-2019-mobile-v1',pipeline_id:null,mapping_status:'unreviewed'}));
fs.mkdirSync('docs/geography',{recursive:true});
fs.writeFileSync('docs/geography/mobile_boundary_inventory.json',JSON.stringify({
 source:g.source,version:g.version,boundary_year:g.boundaryYear,
 district_count:rows.length,districts:rows},null,2)+'\n');
console.log(`Exported ${rows.length} existing district identifiers; no pipeline matches asserted.`);
