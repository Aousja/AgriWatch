// Keep only application-used constants from the existing pinned icon dependency.
// Retains its font and glyphs, and avoids scanning unused invalid codepoint 0.
const fs=require('node:fs'),path=require('node:path'),{fileURLToPath}=require('node:url');
const config=JSON.parse(fs.readFileSync('.dart_tool/package_config.json','utf8'));
const root=fileURLToPath(config.packages.find(p=>p.name==='iconsax').rootUri);
const source=fs.readFileSync(path.join(root,'lib/iconsax.dart'),'utf8');
function files(dir){return fs.readdirSync(dir,{withFileTypes:true}).flatMap(e=>e.isDirectory()?files(path.join(dir,e.name)):[path.join(dir,e.name)]);}
const dart=files('lib').filter(p=>p.endsWith('.dart')&&!p.endsWith('app_icons.dart'));
const names=[...new Set(dart.flatMap(p=>[...fs.readFileSync(p,'utf8').matchAll(/Iconsax\.(\w+)/g)].map(m=>m[1])))].sort();
const declarations=names.map(name=>{
 const m=source.match(new RegExp('static const IconData '+name+'\\s*=\\s*IconData\\((0x[0-9a-f]+),'));
 if(!m||Number(m[1])===0)throw Error('Invalid glyph '+name);
 return `  static const IconData ${name} = IconData(${m[1]}, fontFamily: 'iconsax', fontPackage: 'iconsax');`;
});
fs.writeFileSync('lib/core/design/app_icons.dart',`// Application-used glyph mapping from iconsax 0.0.8; modified catalog, 2026-12-03.\n// Original package license retained in docs/licenses/iconsax-LICENSE.\n// ignore_for_file: constant_identifier_names\nimport 'package:flutter/widgets.dart';\n\n@staticIconProvider\nabstract final class Iconsax {\n${declarations.join('\n')}\n}\n`);
fs.mkdirSync('docs/licenses',{recursive:true});fs.copyFileSync(path.join(root,'LICENSE'),'docs/licenses/iconsax-LICENSE');
for(const p of dart){const s=fs.readFileSync(p,'utf8');if(s.includes("import 'package:iconsax/iconsax.dart';"))fs.writeFileSync(p,s.replace("import 'package:iconsax/iconsax.dart';","import 'package:agriwatch/core/design/app_icons.dart';"));}
console.log(`Generated ${names.length} used glyph constants; original font and dependency retained.`);
