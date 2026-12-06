# The fusion rules over a mixed catalog

### one half of the items has a long text: BM25 and trigram, no embedder

Each cell is: mean reciprocal rank / part of the targets in the first 5.

| rule | lexical, short | lexical, long | paraphrase, short | paraphrase, long | multiStep, short | multiStep, long | name, short | name, long | misspelled name, short | misspelled name, long | all |
|---|---|---|---|---|---|---|---|---|---|---|---|
| sum of the lists | 0.46 / 0.70 | 1.00 / 1.00 | 0.05 / 0.00 | 0.17 / 0.20 | 0.10 / 0.10 | 0.78 / 0.95 | 0.80 / 1.00 | 1.00 / 1.00 | 0.86 / 1.00 | 0.97 / 1.00 | 0.79 / 0.88 |
| mean of the possible lists | 1.00 / 1.00 | 1.00 / 1.00 | 0.19 / 0.30 | 0.14 / 0.10 | 0.70 / 0.95 | 0.66 / 0.90 | 1.00 / 1.00 | 0.95 / 0.95 | 0.99 / 1.00 | 0.75 / 0.81 | 0.85 / 0.90 |
| sum of the kinds | 0.46 / 0.70 | 1.00 / 1.00 | 0.05 / 0.00 | 0.17 / 0.20 | 0.10 / 0.10 | 0.78 / 0.95 | 0.80 / 1.00 | 1.00 / 1.00 | 0.86 / 1.00 | 0.97 / 1.00 | 0.79 / 0.88 |
| mean of the possible kinds | 1.00 / 1.00 | 1.00 / 1.00 | 0.19 / 0.30 | 0.14 / 0.10 | 0.70 / 0.95 | 0.66 / 0.90 | 1.00 / 1.00 | 0.95 / 0.95 | 0.99 / 1.00 | 0.75 / 0.81 | 0.85 / 0.90 |
| best kind | 0.80 / 1.00 | 1.00 / 1.00 | 0.11 / 0.20 | 0.16 / 0.20 | 0.55 / 0.95 | 0.75 / 0.95 | 0.90 / 1.00 | 0.99 / 1.00 | 0.93 / 1.00 | 0.94 / 1.00 | 0.85 / 0.95 |

### one half of the items has a long text: BM25, embedding and trigram

Each cell is: mean reciprocal rank / part of the targets in the first 5.

| rule | lexical, short | lexical, long | paraphrase, short | paraphrase, long | multiStep, short | multiStep, long | name, short | name, long | misspelled name, short | misspelled name, long | all |
|---|---|---|---|---|---|---|---|---|---|---|---|
| sum of the lists | 0.12 / 0.20 | 1.00 / 1.00 | 0.02 / 0.00 | 0.28 / 0.50 | 0.04 / 0.00 | 0.81 / 0.90 | 0.12 / 0.05 | 1.00 / 1.00 | 0.12 / 0.11 | 0.98 / 1.00 | 0.52 / 0.52 |
| mean of the possible lists | 1.00 / 1.00 | 1.00 / 1.00 | 0.20 / 0.30 | 0.17 / 0.20 | 0.70 / 0.95 | 0.70 / 0.90 | 1.00 / 1.00 | 0.96 / 0.95 | 0.99 / 1.00 | 0.78 / 0.81 | 0.86 / 0.90 |
| sum of the kinds | 0.16 / 0.40 | 1.00 / 1.00 | 0.04 / 0.00 | 0.26 / 0.40 | 0.07 / 0.00 | 0.81 / 0.95 | 0.12 / 0.05 | 1.00 / 1.00 | 0.13 / 0.13 | 0.99 / 1.00 | 0.52 / 0.52 |
| mean of the possible kinds | 1.00 / 1.00 | 1.00 / 1.00 | 0.20 / 0.30 | 0.17 / 0.20 | 0.71 / 0.95 | 0.70 / 0.90 | 1.00 / 1.00 | 0.96 / 0.95 | 0.99 / 1.00 | 0.78 / 0.81 | 0.86 / 0.90 |
| best kind | 1.00 / 1.00 | 1.00 / 1.00 | 0.18 / 0.30 | 0.21 / 0.30 | 0.63 / 0.95 | 0.76 / 0.95 | 0.98 / 1.00 | 1.00 / 1.00 | 0.98 / 1.00 | 0.99 / 1.00 | 0.90 / 0.95 |

### each item has a long text: BM25 and trigram, no embedder

Each cell is: mean reciprocal rank / part of the targets in the first 5.

| rule | lexical, long | paraphrase, long | multiStep, long | name, long | misspelled name, long | all |
|---|---|---|---|---|---|---|
| sum of the lists | 1.00 / 1.00 | 0.14 / 0.10 | 0.68 / 0.90 | 0.99 / 1.00 | 0.93 / 1.00 | 0.88 / 0.93 |
| mean of the possible lists | 1.00 / 1.00 | 0.14 / 0.10 | 0.68 / 0.90 | 0.99 / 1.00 | 0.93 / 1.00 | 0.88 / 0.93 |
| sum of the kinds | 1.00 / 1.00 | 0.14 / 0.10 | 0.68 / 0.90 | 0.99 / 1.00 | 0.93 / 1.00 | 0.88 / 0.93 |
| mean of the possible kinds | 1.00 / 1.00 | 0.14 / 0.10 | 0.68 / 0.90 | 0.99 / 1.00 | 0.93 / 1.00 | 0.88 / 0.93 |
| best kind | 1.00 / 1.00 | 0.10 / 0.20 | 0.71 / 0.95 | 0.98 / 1.00 | 0.93 / 1.00 | 0.87 / 0.95 |

### each item has a long text: BM25, embedding and trigram

Each cell is: mean reciprocal rank / part of the targets in the first 5.

| rule | lexical, long | paraphrase, long | multiStep, long | name, long | misspelled name, long | all |
|---|---|---|---|---|---|---|
| sum of the lists | 1.00 / 1.00 | 0.20 / 0.30 | 0.70 / 0.90 | 1.00 / 1.00 | 0.94 / 0.98 | 0.89 / 0.94 |
| mean of the possible lists | 1.00 / 1.00 | 0.20 / 0.30 | 0.70 / 0.90 | 1.00 / 1.00 | 0.94 / 0.98 | 0.89 / 0.94 |
| sum of the kinds | 1.00 / 1.00 | 0.20 / 0.30 | 0.71 / 0.90 | 1.00 / 1.00 | 0.98 / 0.98 | 0.91 / 0.94 |
| mean of the possible kinds | 1.00 / 1.00 | 0.20 / 0.30 | 0.71 / 0.90 | 1.00 / 1.00 | 0.98 / 0.98 | 0.91 / 0.94 |
| best kind | 1.00 / 1.00 | 0.20 / 0.30 | 0.71 / 0.95 | 1.00 / 1.00 | 0.99 / 1.00 | 0.91 / 0.95 |
