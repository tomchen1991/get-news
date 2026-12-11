import { URL } from 'node:url';
import { DatabaseSync } from 'node:sqlite';
import { readFileSync, readdirSync } from 'node:fs';
/** Exercises production SQL against SQLite, no Cloudflare account needed. */
export function createDatabase(beforeMigration?:string):{db:D1Database; close:()=>void; migrate:()=>void} {
 const sqlite=new DatabaseSync(':memory:');
 const directory=new URL('../migrations/',import.meta.url);
 const migrations=readdirSync(directory).filter(f=>f.endsWith('.sql')).sort();
 const apply=(stop?:string)=>{while(migrations.length&&migrations[0]!==stop) sqlite.exec(readFileSync(new URL(migrations.shift()!,directory),'utf8'));};
 apply(beforeMigration);
 class Statement {
  constructor(readonly sql:string,readonly params:unknown[]=[]){}
  bind(...params:unknown[]){return new Statement(this.sql,params);}
  async first(column?:string) {const row=sqlite.prepare(this.sql).get(...this.params as never[])??null;return column&&row?row[column]:row;}
  async all() {return {results:sqlite.prepare(this.sql).all(...this.params as never[]),success:true,meta:{}};}
  async run() {
   // D1 reports the total change delta, including writes by triggers.
   const totalChanges=()=>Number(sqlite.prepare('SELECT total_changes() AS n').get()!.n);
   const before=totalChanges(), r=sqlite.prepare(this.sql).run(...this.params as never[]);
   return {results:[],success:true,meta:{changes:totalChanges()-before,last_row_id:Number(r.lastInsertRowid)}};
  }
 }
 const db={prepare:(sql:string)=>new Statement(sql),batch:async(stmts:Statement[])=>{sqlite.exec('BEGIN');try {const results=[];for(const s of stmts)results.push(await s.run());sqlite.exec('COMMIT');return results;}catch(e){sqlite.exec('ROLLBACK');throw e;}},exec:async(sql:string)=>{sqlite.exec(sql);return {count:1,duration:0};}} as unknown as D1Database;
 return {db,close:()=>sqlite.close(),migrate:()=>apply()};
}
