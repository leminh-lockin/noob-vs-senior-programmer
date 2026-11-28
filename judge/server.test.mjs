import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { fileURLToPath } from "node:url";
import { setTimeout as delay } from "node:timers/promises";
import { after, before, test } from "node:test";

const port = 13782;
const endpoint = "http://127.0.0.1:" + port;
let server;

before(async () => {
    server = spawn(process.execPath, [fileURLToPath(new URL("./server.mjs", import.meta.url))], {
        env: {...process.env, JUDGE_PORT: String(port)},
        stdio: "ignore",
    });
    for (let attempt = 0; attempt < 25; attempt++) {
        if (server.exitCode !== null) break;
        const response = await fetch(endpoint + "/health").catch(() => null);
        if (response?.ok) return;
        await delay(100);
    }
    assert.fail("Judge did not start");
});

after(async () => {
    if (server?.exitCode === null) {
        const done = once(server, "exit");
        server.kill();
        await done;
    }
});

async function submit(code, samples = false, problem = "checksum") {
    const response = await fetch(endpoint + "/judge", {
        method: "POST",
        headers: {"content-type": "application/json"},
        body: JSON.stringify({problem, code, samples}),
    });
    assert.equal(response.status, 200);
    return response.json();
}

const solution = "n=int(input())\na=list(map(int,input().split()))\nprint(sum(x for x in a if x%2==0))";

test("a valid solution passes the sample and hidden runs", async () => {
    assert.equal((await submit(solution, true)).verdict, "Samples passed");
    assert.equal((await submit(solution)).verdict, "Accepted");
});

test("only sample failures expose the expected output", async () => {
    assert.match((await submit("print(0)", true)).detail, /Expected: 18/);
    assert.deepEqual(await submit("print(0)"), {verdict: "Wrong answer"});
});

test("imports, runtime faults and endless loops get bounded verdicts", async () => {
    assert.equal((await submit("import os")).verdict, "Restricted syntax");
    assert.equal((await submit("print(1/0)")).verdict, "Runtime error");
    assert.equal((await submit("while True:\n    pass")).verdict, "Time limit exceeded");
    assert.equal((await submit(solution)).verdict, "Accepted");
});
