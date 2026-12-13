# cl-text-similarity-kit

The library compares tokenized text without reading files or parsing Markdown.

A `unit` has a group key, location, normalized text, and a list of lowercase word strings. Insert `:break` where a shared run must stop. Group keys are compared with `equal`; locations are returned unchanged.

`search-pairs` accepts units and the keyword arguments `:measure`, `:scope`, `:threshold`, `:limit`, and `:candidate-cap`. Measures are `:content`, `:trigram`, `:char5`, and `:bm25`. Scopes are `:all`, `:within`, and `:across`. Results are `pair` structures ordered by descending score, then ascending unit indices. If the candidate cap is exceeded, the first value is `nil` and the second is the cap.

`measure` returns score, shared count, and union count. For `:bm25`, provide the unit list as its fourth argument; the two counts are `nil`. `shared-runs` accepts a unit list and minimum length, returning runs with both locations and their tokens. The cost of `shared-runs` is dominated by the number of runs it returns: a minimum of 1 on a few hundred real units yields about 1.7 million runs and takes several seconds, several times longer than the earlier pairwise implementation did.

`normalized`, `sentences`, `word-char-p`, `words`, and `content-words` provide the text rules. `sentences-with-positions` returns `(sentence . start)` pairs in the same order as `sentences`; each zero-based character index points into the original block, past leading quotes, parentheses, asterisks, and spaces. `precision-at-k`, `wilson-interval`, `average-precision`, `mcnemar-p-value`, `holm-correction`, and `cohen-kappa` compute evaluation statistics. Labels use keywords such as `:d` and `:r`.
