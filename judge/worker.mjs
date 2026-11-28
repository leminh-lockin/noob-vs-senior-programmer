import { readFile } from "node:fs/promises";
import { parentPort } from "node:worker_threads";
import { loadPyodide } from "pyodide";

const python = await loadPyodide();
python.runPython(await readFile(new URL("./sandbox.py", import.meta.url), "utf8"));
const evaluate = python.globals.get("evaluate");
parentPort.on("message", ({code, cases, samples}) => {
    try {
        parentPort.postMessage(JSON.parse(evaluate(code, JSON.stringify(cases), samples)));
    } catch {
        parentPort.postMessage({verdict: "Runtime error"});
    }
});
parentPort.postMessage("ready");
