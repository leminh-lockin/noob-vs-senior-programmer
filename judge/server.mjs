import { createServer } from "node:http";
import { Worker } from "node:worker_threads";
import { cases } from "./problems.mjs";

const port = Number(process.env.JUDGE_PORT || 3782);
const maxWorkers = 2;
let pending = 0;

function run(job) {
    return new Promise((resolve) => {
        const worker = new Worker(new URL("./worker.mjs", import.meta.url));
        let deadline = setTimeout(() => finish({verdict: "Judge unavailable"}), 10000);
        let finished = false;
        function finish(result) {
            if (finished) return;
            finished = true;
            clearTimeout(deadline);
            void worker.terminate();
            resolve(result);
        }
        worker.on("message", (result) => {
            if (result === "ready") {
                clearTimeout(deadline);
                deadline = setTimeout(() => finish({verdict: "Time limit exceeded"}), 950);
                worker.postMessage(job);
            } else {
                finish(result);
            }
        });
        worker.on("error", () => finish({verdict: "Judge unavailable"}));
        worker.on("exit", () => finish({verdict: "Judge unavailable"}));
    });
}

createServer(async (request, response) => {
    function send(status, body) {
        response.writeHead(status, {"Content-Type": "application/json"});
        response.end(JSON.stringify(body));
    }
    if (request.method === "GET" && request.url === "/health") return send(200, {ok: true});
    if (request.method !== "POST" || request.url !== "/judge") return send(404, {});
    if (pending >= maxWorkers) return send(429, {verdict: "Judge busy"});
    pending++;
    try {
        let payload = "";
        for await (const chunk of request) {
            payload += chunk;
            if (payload.length > 16000) return send(413, {verdict: "Submission too large"});
        }
        const { problem, code, samples } = JSON.parse(payload);
        const problemCases = typeof problem === "string" && Object.hasOwn(cases, problem) && cases[problem];
        if (!problemCases || typeof code !== "string" || code.length > 6000 || typeof samples !== "boolean") {
            return send(400, {verdict: "Invalid submission"});
        }
        const tests = samples ? problemCases.samples : [...problemCases.samples, ...problemCases.hidden];
        send(200, await run({code, cases: tests, samples}));
    } catch {
        send(400, {verdict: "Invalid submission"});
    } finally {
        pending--;
    }
}).listen(port, "127.0.0.1", () => console.log("Python judge listening on 127.0.0.1:" + port));
