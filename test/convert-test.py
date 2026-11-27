import difflib
import gzip
import os
import tempfile

RED = '\033[0;31m'
GREEN = '\033[0;32m'
BLUE = '\033[0;34m'
RESET = '\033[0m'

# Test data and expected outputs sit beside this file, wherever the module is
# installed.
_HERE = os.path.dirname(os.path.abspath(__file__))


def dataPath(name):
    return os.path.join(_HERE, "data", name)


def expectedPath(name):
    return os.path.join(_HERE, "expected", name)


# A fresh directory for one run's outputs.
def makeOutDir():
    return tempfile.mkdtemp(prefix="bio-test-")


def joinPath(d, name):
    return os.path.join(d, name)


def dataText(name):
    with open(dataPath(name)) as f:
        return f.read().strip()


# File text, decompressed if gzipped.
def _read(path):
    with open(path, "rb") as f:
        raw = f.read()
    if raw[:2] == b"\x1f\x8b":
        raw = gzip.decompress(raw)
    return raw.decode()


def _pass(msg, results):
    (nfails, ntests) = results
    print(f"  {msg} ... {GREEN}PASS{RESET}")
    return (nfails, ntests + 1)


def _fail(msg, results, detail=""):
    (nfails, ntests) = results
    print(f"  {msg} ... {RED}FAIL{RESET}")
    if detail:
        print(detail)
    return (nfails + 1, ntests + 1)


def _diff(got, want):
    lines = difflib.unified_diff(want.splitlines(), got.splitlines(), "expected", "got", lineterm="")
    return "\n".join("    " + x for x in lines)


# `got` is a file path; `expected` names a file in expected/.
def testFile(msg, got, expected, results):
    try:
        g = _read(got)
    except OSError as e:
        return _fail(msg, results, f"    cannot read output: {e}")
    w = _read(expectedPath(expected))
    return _pass(msg, results) if g == w else _fail(msg, results, _diff(g, w))


# `got` is text; `expected` names a file in expected/, compared stripped.
def testText(msg, got, expected, results):
    w = _read(expectedPath(expected)).strip()
    return _pass(msg, results) if got.strip() == w else _fail(msg, results, _diff(got.strip(), w))


def testTrue(msg, is_true, results):
    return _pass(msg, results) if is_true else _fail(msg, results)


# Neither `path` nor its in-progress "<path>.part" exists.
def testMissing(msg, path, results):
    left = [p for p in (path, path + ".part") if os.path.exists(p)]
    return _pass(msg, results) if not left else _fail(msg, results, f"    left behind: {left}")


def printMsg(msg):
    print(f"{BLUE}{msg}{RESET}")
    return None


def printResult(results):
    (nfails, ntests) = results
    if nfails == 0:
        print(f"{GREEN}All {ntests} tests pass{RESET}")
    else:
        print(f"{RED}{nfails}/{ntests} tests failed{RESET}")
    return nfails == 0


def readOut(path):
    with open(path) as f:
        return f.read()


def present(xs):
    return [x for x in xs if x is not None]
