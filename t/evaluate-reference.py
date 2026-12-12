import os
import pathlib
import re
import subprocess
import sys

base = pathlib.Path(sys.argv[1])
rows = [line.rstrip('\n').split('\t', 1) for line in (base / 'units.tsv').open()]
indices = {tuple(row): i for i, row in enumerate(rows)}
labels = {}
for name in ('labels.txt', 'labels2.txt', 'consensus.txt', 'labels3.txt', 'consensus3.txt'):
    for line in (base / name).read_text().splitlines():
        match = re.match(r'([PQR]\d+)\s+([DRU])', line)
        if match:
            labels[match[1]] = match[2]
judged = {}
for name in ('blind.txt', 'blind2.txt', 'blind3.txt'):
    lines = (base / name).read_text().splitlines()
    for i, line in enumerate(lines):
        if re.fullmatch(r'[PQR]\d+', line):
            a = indices[tuple(lines[i + 1].strip().split(': ', 1))]
            b = indices[tuple(lines[i + 2].strip().split(': ', 1))]
            judged[tuple(sorted((a, b)))] = labels[line]
run = subprocess.run(['nix', 'run', 'nixpkgs#sbcl', '--', '--script', 't/rank-units.lisp', str(base / 'units.tsv')],
                     check=True, text=True, capture_output=True)
ranking = [tuple(map(int, line.split()[:2])) for line in run.stdout.splitlines()]
ranked = [judged.get(pair) for pair in ranking]
total = sum(label == 'D' for label in judged.values())
form_labels = ' '.join(':' + (label or 'u') for label in ranked)
form = f"(let ((labels '({form_labels}))) (multiple-value-bind (lo hi) (cl-text-similarity-kit:wilson-interval (count :d labels) (length labels)) (format t \"P=~,2F AP=~,2F CI=[~,2F,~,2F] D=~D total=~D~%\" (float (cl-text-similarity-kit:precision-at-k labels 40) 1d0) (float (cl-text-similarity-kit:average-precision labels {total})) lo hi (count :d labels) {total})))"
result = subprocess.run(['nix', 'run', 'nixpkgs#sbcl', '--', '--noinform', '--non-interactive', '--load', 'src/package.lisp', '--load', 'src/statistics.lisp', '--eval', form], check=True, text=True, capture_output=True)
print(result.stdout, end='')
measure = os.environ.get('SIMILARITY_MEASURE', 'content')
expected = {'content': 19, 'trigram': 11, 'char5': 14, 'bm25': 13}
assert len(ranked) == 40 and ranked.count('D') == expected[measure] and total == 24
