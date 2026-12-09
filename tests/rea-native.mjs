// Synthetic static provider regression. Never executes the generated ELF.
// Run only in the Nix sandbox or private filesystem/network namespaces.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { readFileSync, writeFileSync } from "node:fs";
import { createHash } from "node:crypto";
const [pkg, binutils] = process.argv.slice(2);
const run = (...args) => JSON.parse(execFileSync(`${pkg}/bin/rea`, [...args, "--json"], { encoding: "utf8", timeout: 120_000 }));
writeFileSync("synthetic.s", ".global _start\n_start:\n mov $60, %rax\n xor %rdi, %rdi\n syscall\n");
execFileSync(`${binutils}/bin/as`, ["synthetic.s", "-o", "synthetic.o"]);
execFileSync(`${binutils}/bin/ld`, ["synthetic.o", "-o", "synthetic-elf"]);
const target = `${process.cwd()}/synthetic-elf`;
const digest = () => createHash("sha256").update(readFileSync(target)).digest("hex");
const before = digest();
for (const [name, args, pattern] of [
  ["objdump", ["inspect-with-objdump", target, "file_headers", "--detail", "complete"], /elf64-x86-64/],
  ["rizin", ["execute-rizin-command", target, "iI"], /ELF64/],
]) {
  const result = run(...args);
  writeFileSync(`rea-${name}.json`, JSON.stringify(result, null, 2));
  const observed = result.normalized_result;
  assert.equal(observed.completion_status, "complete");
  assert.equal(observed.exit_code, 0);
  assert.equal(observed.stderr, "");
  assert.equal(observed.artifact_changed, false);
  assert.equal(observed.artifact_sha256_after, before);
  assert.equal(result.subject.identity.sha256, before, `${name}: ${JSON.stringify(result.subject)}`);
  assert.match(observed.stdout, pattern);
}
const ghidra = run("analyze", target, "--provider", "ghidra");
assert.equal(ghidra.subject.identity.format, "elf");
assert.equal(ghidra.subject.identity.sha256, before, `ghidra: ${JSON.stringify(ghidra.subject)}`);
const provider = ghidra.analysis_profile.parameters.upstream_analysis_profile.provider;
assert.equal(provider.id, "ghidra");
assert.equal(provider.version, "12.2");
assert.equal(ghidra.normalized_result.procedure_count, 1);
assert.ok(ghidra.normalized_result.segments.some(segment => segment.name === ".text"));
assert.equal(digest(), before, "static providers changed the synthetic artifact");
writeFileSync("rea-ghidra.json", JSON.stringify(ghidra, null, 2));
console.log(`PASS: synthetic ELF ${before}; Ghidra ${provider.version}, Rizin, objdump static inspection; target never executed`);
