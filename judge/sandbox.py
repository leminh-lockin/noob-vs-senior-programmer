import ast
import json

NODES = set("""
Module Expr Assign AugAssign AnnAssign If For While Break Continue Pass FunctionDef
arguments arg Return Name Load Store Constant List Tuple Set Dict Subscript Slice
ListComp SetComp DictComp GeneratorExp comprehension BinOp UnaryOp BoolOp Compare
IfExp Call keyword Attribute Add Sub Mult Div FloorDiv Mod Pow BitXor BitAnd BitOr
LShift RShift UAdd USub Not Invert And Or Eq NotEq Lt LtE Gt GtE In NotIn Is IsNot
""".split())
METHODS = set("split strip join count index append extend pop sort reverse add discard remove get items keys values setdefault update".split())
BUILTINS = {fn.__name__: fn for fn in (
    int, str, bool, float, list, tuple, set, dict, range, len, sum, min,
    max, abs, sorted, reversed, enumerate, zip, map, filter, all, any, round
)}

def evaluate(source, tests_json, samples):
    try:
        tree = ast.parse(source)
        for node in ast.walk(tree):
            if type(node).__name__ not in NODES:
                return json.dumps({"verdict": "Restricted syntax"})
            if isinstance(node, (ast.Name, ast.arg, ast.FunctionDef)):
                name = getattr(node, "id", getattr(node, "arg", getattr(node, "name", "")))
                if name.startswith("_"):
                    return json.dumps({"verdict": "Restricted syntax"})
            if isinstance(node, ast.Attribute) and node.attr not in METHODS:
                return json.dumps({"verdict": "Restricted syntax"})
            if isinstance(node, ast.FunctionDef) and node.decorator_list:
                return json.dumps({"verdict": "Restricted syntax"})
        code = compile(tree, "<submission>", "exec")
    except (SyntaxError, ValueError):
        return json.dumps({"verdict": "Syntax error"})

    for case in json.loads(tests_json):
        output = []
        size = 0
        lines = iter(case[0].splitlines())
        def write(*values, sep=" ", end="\n"):
            nonlocal size
            line = sep.join(map(str, values)) + end
            size += len(line)
            if size > 4096:
                raise ValueError("Output limit")
            output.append(line)
        try:
            env = {"__builtins__": dict(BUILTINS, input=lambda: next(lines), print=write)}
            exec(code, env)
        except Exception as err:
            return json.dumps({"verdict": "Output limit" if str(err) == "Output limit" else "Runtime error"})
        actual = "".join(output).strip()
        if actual.split() != case[1].split():
            reply = {"verdict": "Wrong answer"}
            if samples:
                reply["detail"] = "Expected: " + case[1] + "\nReceived: " + actual[:180]
            return json.dumps(reply)
    return json.dumps({"verdict": "Samples passed" if samples else "Accepted"})
