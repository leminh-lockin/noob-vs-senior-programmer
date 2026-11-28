import { spawn } from "node:child_process";
import { readdir, stat } from "node:fs/promises";
import path from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { fileURLToPath } from "node:url";

const folder = path.dirname(fileURLToPath(import.meta.url));
const endpoint = "http://127.0.0.1:3782/health";
async function judgeReady() {
    try {
        const response = await fetch(endpoint, {signal: AbortSignal.timeout(1000)});
        return response.ok && (await response.json()).ok === true;
    } catch {
        return false;
    }
}

async function startJudge() {
    if (await judgeReady()) return true;
    const child = spawn(process.execPath, ["server.mjs"], {
        cwd: path.join(folder, "judge"), detached: true, windowsHide: true, stdio: "ignore",
    });
    child.on("error", console.error);
    child.unref();
    for (let attempt = 0; attempt < 16; attempt++) {
        if (await judgeReady()) return true;
        await delay(250);
    }
    return false;
}

try {
    const judgeAvailable = await startJudge();
    if (process.argv.includes("--judge-only")) {
        if (!judgeAvailable) process.exitCode = 1;
    } else {
        if (!judgeAvailable) console.warn("Judge startup failed. Quick Spar is still available.");
        const versions = path.join(process.env.LOCALAPPDATA, "Roblox", "Versions");
        const studios = [];
        for (const directory of await readdir(versions)) {
            const filename = path.join(versions, directory, "RobloxStudioBeta.exe");
            const info = await stat(filename).catch(() => null);
            if (info?.isFile()) studios.push({filename, modified: info.mtimeMs});
        }
        studios.sort((a, b) => b.modified - a.modified);
        if (!studios.length) throw new Error("Roblox Studio executable not found.");
        const studio = spawn(studios[0].filename, [path.join(folder, "code-duel.rbxl")], {
            detached: true, stdio: "ignore",
        });
        studio.on("error", (error) => { console.error(error.message); process.exitCode = 1; });
        studio.unref();
    }
} catch (error) {
    console.error(error.message);
    process.exitCode = 1;
}
