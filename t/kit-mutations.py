import subprocess
import sys
import tempfile
from pathlib import Path

root = Path(sys.argv[1]).resolve()
original = (root / "src/similarity.lisp").read_text(encoding="utf-8")
mutants = [
    ("non-string token", "(when (stringp token)", "(when t"),
    ("script boundary",
     "(not (eq (japanese-character-p (char token start))\n"
     "                                (japanese-character-p (char token end))))", "nil"),
    ("advance segment", "(setf start end)", "nil"),
    ("short segment", "(if (< (length part) width)", "(if nil"),
    ("Japanese segment", "(if japanese", "(if nil"),
    ("English normalization", "(content-words (list part))", "(list part)"),
    ("distinct features", "(feature-set result)", "result"),
    ("new measure dispatch", "(if (eq kind :bilingual)", "(if nil"),
    ("first Japanese input", "(or (assoc :japanese a) (assoc :japanese b))",
     "(assoc :japanese b)"),
    ("second Japanese input", "(or (assoc :japanese a) (assoc :japanese b))",
     "(assoc :japanese a)"),
    ("empty denominator", "(if (zerop denominator) 0", "(if (zerop denominator) 1"),
    ("Dice numerator", "(if dice-p (* 2 shared) shared)", "shared"),
    ("Dice denominator", "(if dice-p total (- total shared))", "(- total shared)"),
    ("inclusive threshold", "(when (>= score threshold)", "(when (> score threshold)"),
    ("duplicate text", "(not (equal (unit-text other) (unit-text unit)))", "t"),
    ("across scope", "(:across (not (equal (unit-group other) (unit-group unit))))",
     "(:across (equal (unit-group other) (unit-group unit)))"),
    ("candidate cap", "(> candidate-count candidate-cap)", "(>= candidate-count candidate-cap)"),
]
for name, low, high in [
    ("kana", "#x3040", "#x30ff"), ("katakana extension", "#x31f0", "#x31ff"),
    ("CJK extension A", "#x3400", "#x4dbf"), ("CJK", "#x4e00", "#x9fff"),
    ("halfwidth kana", "#xff66", "#xff9f"), ("kana extension B", "#x1aff0", "#x1afff"),
    ("supplementary kana", "#x1b000", "#x1b16f"), ("CJK extension B", "#x20000", "#x2a6df"),
    ("CJK extensions C to I", "#x2a700", "#x2ee5f"),
    ("CJK extensions G to J", "#x30000", "#x3347f"),
]:
    original_range = f"(<= {low} code {high})"
    mutants.append((name, original_range, "nil"))
    mutants.append((name + " lower endpoint", original_range,
                    f"(<= #x{int(low[2:], 16) + 1:x} code {high})"))
    mutants.append((name + " upper endpoint", original_range,
                    f"(<= {low} code #x{int(high[2:], 16) - 1:x})"))
mutants.append(("CJK reported upper bound", "(<= #x4e00 code #x9fff)",
                "(<= #x4e00 code #x9f00)"))


def lisp_string(value):
    return '"' + str(value).replace("\\", "\\\\").replace('"', '\\"') + '"'


def run(source):
    with tempfile.TemporaryDirectory(prefix="kit-mutation-") as directory:
        path = Path(directory) / "similarity.lisp"
        path.write_text(source, encoding="utf-8")
        program = """
(require :asdf)
(asdf:load-system "cl-weave")
(load PACKAGE)
(load TEXT)
(load SIMILARITY)
(load STATISTICS)
(load TESTS)
(if (cl-text-similarity-kit/test:run-tests) (uiop:quit 0) (uiop:quit 42))
"""
        for key, value in {
            "PACKAGE": root / "src/package.lisp",
            "TEXT": root / "src/text.lisp",
            "SIMILARITY": path,
            "STATISTICS": root / "src/statistics.lisp",
            "TESTS": root / "t/tests.lisp",
        }.items():
            program = program.replace(key, lisp_string(value))
        return subprocess.run(["sbcl", "--script", "/dev/stdin"], input=program,
                              text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)


baseline = run(original)
if baseline.returncode != 0:
    print(baseline.stdout)
    raise SystemExit("Baseline tests failed")
for name, old, new in mutants:
    if original.count(old) != 1:
        raise SystemExit(f"{name}: mutation target count is {original.count(old)}")
    result = run(original.replace(old, new, 1))
    if result.returncode != 42 or not any(tag in result.stdout for tag in ("[FAIL]", "[ERROR]")):
        print(result.stdout)
        raise SystemExit(f"{name}: mutant was not caught by a test")
    print(f"{name}: caught")
print(f"caught {len(mutants)}/{len(mutants)} mutants")
