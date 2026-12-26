// aidlc-sensor-scalafmt.ts — per-sensor script for the project-local `scalafmt` sensor.
//
// Runs the repository's own sbt-scalafmt (`sbt --batch scalafmtCheckRepo`) in the
// sbt build that holds the written Scala / sbt file, and prints the sensor JSON:
//
//   {"pass": <bool>, "violations": [{file, line, rule, message}, ...]}
//
// The check covers the whole repository (sbt-scalafmt has no check-only task for
// one file), but the verdict is about the written file only: it fails when the
// output names that file, and passes when only other files are reported.
//
// Exit codes (dispatcher contract, see aidlc-sensor.ts decideOutcome):
//   0   verdict in the JSON pass field
//   127 sbt not found (dispatcher records PASSED with Note=tool-unavailable)
//   1   bad arguments, or sbt failed without naming any file (could-not-run)

import { spawnSync } from "node:child_process";
import { existsSync } from "node:fs";
import { dirname, extname, isAbsolute, join, resolve } from "node:path";

interface Violation {
	file: string;
	line: number;
	rule: string;
	message: string;
}

const RULE = "sbt scalafmtCheckRepo";
const MAX_MESSAGE_LINES = 80;
const SBT_TIMEOUT_MS = 170_000;

function parseArgs(argv: string[]): { filePath: string } {
	let filePath = "";
	for (let i = 0; i < argv.length; i++) {
		if (argv[i] === "--file-path") filePath = argv[++i] ?? "";
		else if (argv[i] === "--stage") i++;
	}
	if (!filePath) {
		process.stderr.write("missing required flag: --file-path\n");
		process.exit(1);
	}
	return { filePath: isAbsolute(filePath) ? filePath : resolve(filePath) };
}

// The nearest directory above the file that is an sbt build root: it has
// build.sbt and project/build.properties (subproject directories have neither
// the latter nor their own sbt launcher settings).
function findBuildRoot(start: string): string | null {
	let dir = dirname(start);
	while (true) {
		if (existsSync(join(dir, "build.sbt")) && existsSync(join(dir, "project", "build.properties"))) {
			return dir;
		}
		const parent = dirname(dir);
		if (parent === dir) return null;
		dir = parent;
	}
}

function truncate(lines: string[]): string {
	const head = lines.slice(0, MAX_MESSAGE_LINES).join("\n");
	return lines.length > MAX_MESSAGE_LINES ? `${head}\n... (${lines.length - MAX_MESSAGE_LINES} more lines)` : head;
}

function emit(pass: boolean, violations: Violation[]): void {
	process.stdout.write(`${JSON.stringify({ pass, violations })}\n`, () => process.exit(0));
}

function main(argv: string[]): void {
	const { filePath } = parseArgs(argv);
	const ext = extname(filePath);
	if ((ext !== ".scala" && ext !== ".sbt") || !existsSync(filePath)) {
		emit(true, []);
		return;
	}
	const root = findBuildRoot(filePath);
	if (root === null || !existsSync(join(root, ".scalafmt.conf"))) {
		emit(true, []);
		return;
	}

	const bin = process.env.AIDLC_SBT_BIN || "sbt";
	const result = spawnSync(bin, ["--batch", "--no-colors", "scalafmtCheckRepo"], {
		cwd: root,
		encoding: "utf-8",
		timeout: SBT_TIMEOUT_MS,
		env: { ...process.env, CI: "true" },
	});
	if (result.error && (result.error as NodeJS.ErrnoException).code === "ENOENT") {
		process.stderr.write(`sbt unavailable: ${bin}\n`);
		process.exit(127);
	}
	if (result.status === 0) {
		emit(true, []);
		return;
	}

	// sbt-scalafmt names each file it reports by absolute path on a "scalafmt:" line,
	// e.g. "[warn] scalafmt: /abs/Foo.scala isn't formatted properly!".
	const output = `${result.stdout ?? ""}${result.stderr ?? ""}`.split("\n");
	const aboutFile = output.filter((line) => line.includes("scalafmt:") && line.includes(filePath));
	if (aboutFile.length > 0) {
		emit(false, [{ file: filePath, line: 0, rule: RULE, message: truncate(aboutFile) }]);
		return;
	}
	const namesOtherFiles = output.some((line) => /isn't formatted properly|badly formatted/i.test(line));
	if (namesOtherFiles) {
		emit(true, []);
		return;
	}
	process.stderr.write(`${truncate(output.slice(-MAX_MESSAGE_LINES))}\n`);
	process.exit(1);
}

main(process.argv.slice(2));
