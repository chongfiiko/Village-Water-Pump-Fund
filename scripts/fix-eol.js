import { readFileSync, writeFileSync } from 'node:fs';

const path = 'contracts/Village-Registry.clar';
const source = readFileSync(path, 'utf8');
const normalized = source.replace(/\r\n/g, '\n');
writeFileSync(path, normalized, 'utf8');
