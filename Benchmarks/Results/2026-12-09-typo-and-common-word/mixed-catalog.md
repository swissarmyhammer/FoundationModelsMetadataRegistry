
### one half of the items has a long text: BM25 and trigram, no embedder

Each cell is: mean reciprocal rank / part of the targets in the first 5.

| rule | lexical, short | lexical, long | paraphrase, short | paraphrase, long | multiStep, short | multiStep, long | name, short | name, long | misspelled name, short | misspelled name, long | one word of the text, long | two words of the text, long | typo, short | typo, long | common word, short | common word, long | all other queries | all words of the text | typo | common word | wrong orders |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| sum of the lists | 0.46 / 0.70 | 1.00 / 1.00 | 0.05 / 0.00 | 0.17 / 0.20 | 0.10 / 0.10 | 0.78 / 0.95 | 0.80 / 1.00 | 1.00 / 1.00 | 0.86 / 1.00 | 0.97 / 1.00 | 0.94 / 1.00 | 0.97 / 1.00 | 0.19 / 0.28 | 0.67 / 0.78 | 0.10 / 0.10 | 0.68 / 0.78 | 0.79 / 0.88 | 0.96 / 1.00 | 0.43 / 0.53 | 0.39 / 0.44 | 31 |
| mean of the possible lists | 1.00 / 1.00 | 1.00 / 1.00 | 0.19 / 0.30 | 0.14 / 0.10 | 0.70 / 0.95 | 0.66 / 0.90 | 1.00 / 1.00 | 0.95 / 0.95 | 0.99 / 1.00 | 0.75 / 0.81 | 0.90 / 0.98 | 0.88 / 0.95 | 0.66 / 0.80 | 0.61 / 0.70 | 0.65 / 0.80 | 0.62 / 0.72 | 0.85 / 0.90 | 0.89 / 0.97 | 0.63 / 0.75 | 0.63 / 0.76 | 28 |
| sum of the kinds | 0.46 / 0.70 | 1.00 / 1.00 | 0.05 / 0.00 | 0.17 / 0.20 | 0.10 / 0.10 | 0.78 / 0.95 | 0.80 / 1.00 | 1.00 / 1.00 | 0.86 / 1.00 | 0.97 / 1.00 | 0.94 / 1.00 | 0.97 / 1.00 | 0.19 / 0.28 | 0.67 / 0.78 | 0.10 / 0.10 | 0.68 / 0.78 | 0.79 / 0.88 | 0.96 / 1.00 | 0.43 / 0.53 | 0.39 / 0.44 | 31 |
| mean of the possible kinds | 1.00 / 1.00 | 1.00 / 1.00 | 0.19 / 0.30 | 0.14 / 0.10 | 0.70 / 0.95 | 0.66 / 0.90 | 1.00 / 1.00 | 0.95 / 0.95 | 0.99 / 1.00 | 0.75 / 0.81 | 0.90 / 0.98 | 0.88 / 0.95 | 0.66 / 0.80 | 0.61 / 0.70 | 0.65 / 0.80 | 0.62 / 0.72 | 0.85 / 0.90 | 0.89 / 0.97 | 0.63 / 0.75 | 0.63 / 0.76 | 28 |
| best kind | 0.80 / 1.00 | 1.00 / 1.00 | 0.11 / 0.20 | 0.16 / 0.20 | 0.55 / 0.95 | 0.75 / 0.95 | 0.90 / 1.00 | 0.99 / 1.00 | 0.93 / 1.00 | 0.94 / 1.00 | 0.94 / 1.00 | 0.95 / 1.00 | 0.51 / 0.80 | 0.65 / 0.78 | 0.46 / 0.76 | 0.67 / 0.76 | 0.85 / 0.95 | 0.95 / 1.00 | 0.58 / 0.79 | 0.56 / 0.76 | 28 |
| best kind, more words at a tie | 0.80 / 1.00 | 1.00 / 1.00 | 0.10 / 0.10 | 0.16 / 0.10 | 0.43 / 0.95 | 0.81 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.97 / 1.00 | 0.97 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.45 / 0.75 | 0.65 / 0.75 | 0.40 / 0.72 | 0.70 / 0.75 | 0.88 / 0.94 | 1.00 / 1.00 | 0.55 / 0.75 | 0.55 / 0.74 | 2 |
| each word first, then best kind | 0.80 / 1.00 | 1.00 / 1.00 | 0.11 / 0.20 | 0.16 / 0.20 | 0.55 / 0.95 | 0.75 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.93 / 1.00 | 0.94 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.51 / 0.80 | 0.65 / 0.78 | 0.46 / 0.76 | 0.67 / 0.76 | 0.87 / 0.95 | 1.00 / 1.00 | 0.58 / 0.79 | 0.56 / 0.76 | 0 |
| each word first, then best kind, more words at a tie | 0.80 / 1.00 | 1.00 / 1.00 | 0.10 / 0.10 | 0.16 / 0.10 | 0.43 / 0.95 | 0.81 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.97 / 1.00 | 0.97 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.45 / 0.75 | 0.65 / 0.75 | 0.40 / 0.72 | 0.70 / 0.75 | 0.88 / 0.94 | 1.00 / 1.00 | 0.55 / 0.75 | 0.55 / 0.74 | 0 |
| each word first, then best kind, the other kind at a tie | 0.70 / 1.00 | 1.00 / 1.00 | 0.10 / 0.10 | 0.16 / 0.10 | 0.41 / 0.95 | 0.81 / 0.95 | 0.98 / 1.00 | 1.00 / 1.00 | 0.88 / 1.00 | 0.97 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.43 / 0.75 | 0.66 / 0.75 | 0.36 / 0.72 | 0.70 / 0.75 | 0.86 / 0.94 | 1.00 / 1.00 | 0.54 / 0.75 | 0.53 / 0.74 | 0 |
| more words first, then best kind | 0.75 / 1.00 | 1.00 / 1.00 | 0.04 / 0.00 | 0.15 / 0.10 | 0.31 / 0.55 | 0.82 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.97 / 1.00 | 0.97 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.34 / 0.42 | 0.65 / 0.72 | 0.28 / 0.46 | 0.69 / 0.75 | 0.87 / 0.91 | 1.00 / 1.00 | 0.50 / 0.57 | 0.48 / 0.61 | 0 |
| best kind, short value by Dice | 0.41 / 0.50 | 1.00 / 1.00 | 0.03 / 0.00 | 0.15 / 0.10 | 0.04 / 0.00 | 0.76 / 0.85 | 0.90 / 1.00 | 0.99 / 1.00 | 0.84 / 0.97 | 0.89 / 0.98 | 1.00 / 1.00 | 1.00 / 1.00 | 0.15 / 0.12 | 0.65 / 0.70 | 0.04 / 0.00 | 0.67 / 0.70 | 0.78 / 0.85 | 1.00 / 1.00 | 0.40 / 0.41 | 0.35 / 0.35 | 14 |

### one half of the items has a long text: BM25, embedding and trigram

Each cell is: mean reciprocal rank / part of the targets in the first 5.

| rule | lexical, short | lexical, long | paraphrase, short | paraphrase, long | multiStep, short | multiStep, long | name, short | name, long | misspelled name, short | misspelled name, long | one word of the text, long | two words of the text, long | typo, short | typo, long | common word, short | common word, long | all other queries | all words of the text | typo | common word | wrong orders |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| sum of the lists | 0.12 / 0.20 | 1.00 / 1.00 | 0.02 / 0.00 | 0.27 / 0.40 | 0.04 / 0.00 | 0.82 / 0.95 | 0.12 / 0.05 | 1.00 / 1.00 | 0.12 / 0.11 | 0.94 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.06 / 0.10 | 0.71 / 0.82 | 0.03 / 0.00 | 0.73 / 0.81 | 0.51 / 0.52 | 1.00 / 1.00 | 0.38 / 0.46 | 0.38 / 0.41 | 64 |
| mean of the possible lists | 1.00 / 1.00 | 1.00 / 1.00 | 0.20 / 0.30 | 0.17 / 0.20 | 0.70 / 0.95 | 0.70 / 0.90 | 1.00 / 1.00 | 0.96 / 0.95 | 0.99 / 1.00 | 0.77 / 0.81 | 0.92 / 0.98 | 0.89 / 0.95 | 0.65 / 0.80 | 0.64 / 0.75 | 0.65 / 0.80 | 0.65 / 0.76 | 0.86 / 0.90 | 0.90 / 0.97 | 0.65 / 0.78 | 0.65 / 0.78 | 23 |
| sum of the kinds | 0.16 / 0.40 | 1.00 / 1.00 | 0.04 / 0.00 | 0.23 / 0.40 | 0.07 / 0.00 | 0.83 / 0.95 | 0.12 / 0.05 | 1.00 / 1.00 | 0.13 / 0.13 | 0.97 / 1.00 | 0.89 / 0.98 | 0.88 / 0.95 | 0.09 / 0.12 | 0.71 / 0.80 | 0.07 / 0.06 | 0.72 / 0.80 | 0.52 / 0.52 | 0.88 / 0.97 | 0.40 / 0.46 | 0.40 / 0.43 | 87 |
| mean of the possible kinds | 1.00 / 1.00 | 1.00 / 1.00 | 0.19 / 0.30 | 0.16 / 0.10 | 0.71 / 0.95 | 0.70 / 0.95 | 1.00 / 1.00 | 0.96 / 0.95 | 0.99 / 1.00 | 0.77 / 0.81 | 0.87 / 0.97 | 0.84 / 0.92 | 0.66 / 0.80 | 0.64 / 0.75 | 0.65 / 0.80 | 0.65 / 0.75 | 0.86 / 0.90 | 0.86 / 0.94 | 0.65 / 0.78 | 0.65 / 0.78 | 32 |
| best kind | 1.00 / 1.00 | 1.00 / 1.00 | 0.16 / 0.30 | 0.22 / 0.40 | 0.63 / 0.95 | 0.76 / 0.95 | 0.97 / 1.00 | 0.99 / 1.00 | 0.97 / 1.00 | 0.99 / 1.00 | 0.94 / 1.00 | 0.95 / 1.00 | 0.58 / 0.80 | 0.69 / 0.82 | 0.60 / 0.80 | 0.68 / 0.81 | 0.90 / 0.95 | 0.94 / 1.00 | 0.63 / 0.81 | 0.64 / 0.81 | 20 |
| best kind, more words at a tie | 0.95 / 1.00 | 1.00 / 1.00 | 0.16 / 0.30 | 0.22 / 0.40 | 0.58 / 0.95 | 0.82 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.97 / 1.00 | 0.99 / 1.00 | 0.99 / 1.00 | 1.00 / 1.00 | 0.57 / 0.80 | 0.69 / 0.82 | 0.57 / 0.80 | 0.71 / 0.81 | 0.90 / 0.95 | 1.00 / 1.00 | 0.63 / 0.81 | 0.64 / 0.81 | 2 |
| each word first, then best kind | 1.00 / 1.00 | 1.00 / 1.00 | 0.16 / 0.30 | 0.22 / 0.40 | 0.63 / 0.95 | 0.76 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.97 / 1.00 | 0.99 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.58 / 0.80 | 0.69 / 0.82 | 0.60 / 0.80 | 0.68 / 0.81 | 0.91 / 0.95 | 1.00 / 1.00 | 0.63 / 0.81 | 0.64 / 0.81 | 0 |
| each word first, then best kind, more words at a tie | 0.95 / 1.00 | 1.00 / 1.00 | 0.16 / 0.30 | 0.22 / 0.40 | 0.58 / 0.95 | 0.82 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.97 / 1.00 | 0.99 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.57 / 0.80 | 0.69 / 0.82 | 0.57 / 0.80 | 0.71 / 0.81 | 0.90 / 0.95 | 1.00 / 1.00 | 0.63 / 0.81 | 0.64 / 0.81 | 0 |
| each word first, then best kind, the other kind at a tie | 0.95 / 1.00 | 1.00 / 1.00 | 0.16 / 0.30 | 0.22 / 0.40 | 0.55 / 0.95 | 0.82 / 0.95 | 0.99 / 1.00 | 1.00 / 1.00 | 0.95 / 1.00 | 0.99 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.55 / 0.80 | 0.70 / 0.82 | 0.55 / 0.80 | 0.71 / 0.81 | 0.90 / 0.95 | 1.00 / 1.00 | 0.62 / 0.81 | 0.63 / 0.81 | 0 |
| more words first, then best kind | 0.90 / 1.00 | 1.00 / 1.00 | 0.04 / 0.00 | 0.18 / 0.20 | 0.32 / 0.55 | 0.83 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.97 / 1.00 | 0.99 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.36 / 0.42 | 0.68 / 0.75 | 0.33 / 0.46 | 0.70 / 0.76 | 0.88 / 0.91 | 1.00 / 1.00 | 0.52 / 0.59 | 0.52 / 0.61 | 0 |
| best kind, short value by Dice | 0.37 / 0.40 | 1.00 / 1.00 | 0.02 / 0.00 | 0.32 / 0.50 | 0.03 / 0.00 | 0.79 / 0.90 | 0.97 / 1.00 | 0.99 / 1.00 | 0.83 / 0.97 | 0.93 / 0.98 | 1.00 / 1.00 | 1.00 / 1.00 | 0.04 / 0.05 | 0.70 / 0.80 | 0.03 / 0.00 | 0.72 / 0.82 | 0.81 / 0.86 | 1.00 / 1.00 | 0.37 / 0.42 | 0.38 / 0.41 | 5 |

### each item has a long text: BM25 and trigram, no embedder

Each cell is: mean reciprocal rank / part of the targets in the first 5.

| rule | lexical, long | paraphrase, long | multiStep, long | name, long | misspelled name, long | one word of the text, long | two words of the text, long | typo, long | common word, long | all other queries | all words of the text | typo | common word | wrong orders |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| sum of the lists | 1.00 / 1.00 | 0.14 / 0.10 | 0.68 / 0.90 | 0.99 / 1.00 | 0.93 / 1.00 | 0.94 / 1.00 | 0.97 / 1.00 | 0.61 / 0.70 | 0.63 / 0.72 | 0.88 / 0.93 | 0.96 / 1.00 | 0.61 / 0.70 | 0.63 / 0.72 | 14 |
| mean of the possible lists | 1.00 / 1.00 | 0.14 / 0.10 | 0.68 / 0.90 | 0.99 / 1.00 | 0.93 / 1.00 | 0.94 / 1.00 | 0.97 / 1.00 | 0.61 / 0.70 | 0.63 / 0.72 | 0.88 / 0.93 | 0.96 / 1.00 | 0.61 / 0.70 | 0.63 / 0.72 | 14 |
| sum of the kinds | 1.00 / 1.00 | 0.14 / 0.10 | 0.68 / 0.90 | 0.99 / 1.00 | 0.93 / 1.00 | 0.94 / 1.00 | 0.97 / 1.00 | 0.61 / 0.70 | 0.63 / 0.72 | 0.88 / 0.93 | 0.96 / 1.00 | 0.61 / 0.70 | 0.63 / 0.72 | 14 |
| mean of the possible kinds | 1.00 / 1.00 | 0.14 / 0.10 | 0.68 / 0.90 | 0.99 / 1.00 | 0.93 / 1.00 | 0.94 / 1.00 | 0.97 / 1.00 | 0.61 / 0.70 | 0.63 / 0.72 | 0.88 / 0.93 | 0.96 / 1.00 | 0.61 / 0.70 | 0.63 / 0.72 | 14 |
| best kind | 1.00 / 1.00 | 0.10 / 0.20 | 0.71 / 0.95 | 0.98 / 1.00 | 0.93 / 1.00 | 0.94 / 1.00 | 0.95 / 1.00 | 0.61 / 0.80 | 0.63 / 0.76 | 0.87 / 0.95 | 0.95 / 1.00 | 0.61 / 0.80 | 0.63 / 0.76 | 18 |
| best kind, more words at a tie | 1.00 / 1.00 | 0.15 / 0.10 | 0.72 / 0.95 | 1.00 / 1.00 | 0.95 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.62 / 0.75 | 0.64 / 0.74 | 0.90 / 0.94 | 1.00 / 1.00 | 0.62 / 0.75 | 0.64 / 0.74 | 2 |
| each word first, then best kind | 1.00 / 1.00 | 0.10 / 0.20 | 0.71 / 0.95 | 1.00 / 1.00 | 0.93 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.61 / 0.80 | 0.63 / 0.76 | 0.88 / 0.95 | 1.00 / 1.00 | 0.61 / 0.80 | 0.63 / 0.76 | 0 |
| each word first, then best kind, more words at a tie | 1.00 / 1.00 | 0.15 / 0.10 | 0.72 / 0.95 | 1.00 / 1.00 | 0.95 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.62 / 0.75 | 0.64 / 0.74 | 0.90 / 0.94 | 1.00 / 1.00 | 0.62 / 0.75 | 0.64 / 0.74 | 0 |
| each word first, then best kind, the other kind at a tie | 1.00 / 1.00 | 0.15 / 0.10 | 0.70 / 0.95 | 1.00 / 1.00 | 0.94 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.62 / 0.78 | 0.64 / 0.76 | 0.89 / 0.94 | 1.00 / 1.00 | 0.62 / 0.78 | 0.64 / 0.76 | 0 |
| more words first, then best kind | 1.00 / 1.00 | 0.13 / 0.10 | 0.70 / 0.95 | 1.00 / 1.00 | 0.95 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.60 / 0.72 | 0.63 / 0.74 | 0.89 / 0.94 | 1.00 / 1.00 | 0.60 / 0.72 | 0.63 / 0.74 | 0 |
| best kind, short value by Dice | 1.00 / 1.00 | 0.06 / 0.10 | 0.66 / 0.80 | 0.98 / 1.00 | 0.88 / 0.97 | 1.00 / 1.00 | 1.00 / 1.00 | 0.58 / 0.68 | 0.60 / 0.68 | 0.85 / 0.91 | 1.00 / 1.00 | 0.58 / 0.68 | 0.60 / 0.68 | 4 |

### each item has a long text: BM25, embedding and trigram

Each cell is: mean reciprocal rank / part of the targets in the first 5.

| rule | lexical, long | paraphrase, long | multiStep, long | name, long | misspelled name, long | one word of the text, long | two words of the text, long | typo, long | common word, long | all other queries | all words of the text | typo | common word | wrong orders |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| sum of the lists | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 0.99 / 1.00 | 0.91 / 0.98 | 1.00 / 1.00 | 1.00 / 1.00 | 0.64 / 0.78 | 0.66 / 0.78 | 0.88 / 0.95 | 1.00 / 1.00 | 0.64 / 0.78 | 0.66 / 0.78 | 2 |
| mean of the possible lists | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 0.99 / 1.00 | 0.91 / 0.98 | 1.00 / 1.00 | 1.00 / 1.00 | 0.64 / 0.78 | 0.66 / 0.78 | 0.88 / 0.95 | 1.00 / 1.00 | 0.64 / 0.78 | 0.66 / 0.78 | 2 |
| sum of the kinds | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 0.99 / 1.00 | 0.93 / 1.00 | 0.87 / 0.97 | 0.86 / 0.92 | 0.65 / 0.78 | 0.66 / 0.79 | 0.89 / 0.95 | 0.87 / 0.94 | 0.65 / 0.78 | 0.66 / 0.79 | 26 |
| mean of the possible kinds | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 0.99 / 1.00 | 0.93 / 1.00 | 0.87 / 0.97 | 0.86 / 0.92 | 0.65 / 0.78 | 0.66 / 0.79 | 0.89 / 0.95 | 0.87 / 0.94 | 0.65 / 0.78 | 0.66 / 0.79 | 26 |
| best kind | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 0.99 / 1.00 | 0.98 / 1.00 | 0.92 / 1.00 | 0.95 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0.91 / 0.95 | 0.93 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 18 |
| best kind, more words at a tie | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 1.00 / 1.00 | 0.98 / 1.00 | 0.97 / 1.00 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0.91 / 0.95 | 0.99 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 4 |
| each word first, then best kind | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 1.00 / 1.00 | 0.98 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0.91 / 0.95 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0 |
| each word first, then best kind, more words at a tie | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 1.00 / 1.00 | 0.98 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0.91 / 0.95 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0 |
| each word first, then best kind, the other kind at a tie | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 1.00 / 1.00 | 0.98 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0.91 / 0.95 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0 |
| more words first, then best kind | 1.00 / 1.00 | 0.15 / 0.10 | 0.70 / 0.95 | 1.00 / 1.00 | 0.98 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.62 / 0.72 | 0.63 / 0.75 | 0.91 / 0.94 | 1.00 / 1.00 | 0.62 / 0.72 | 0.63 / 0.75 | 0 |
| best kind, short value by Dice | 1.00 / 1.00 | 0.20 / 0.20 | 0.69 / 0.90 | 0.99 / 1.00 | 0.92 / 0.98 | 1.00 / 1.00 | 1.00 / 1.00 | 0.62 / 0.72 | 0.65 / 0.76 | 0.88 / 0.93 | 1.00 / 1.00 | 0.62 / 0.72 | 0.65 / 0.76 | 1 |

### When a short field is found: trigram alone, over the short fields

Each cell is: mean reciprocal rank / part of the targets that are found / items found.

| rule | lexical | paraphrase | multiStep | name | misspelled name | one word of the text | two words of the text | typo | common word |
|---|---|---|---|---|---|---|---|---|---|
| one shared trigram | 1.00 / 1.00 / 18.9 | 0.19 / 0.70 / 28.1 | 0.70 / 0.95 / 30.0 | 1.00 / 1.00 / 17.3 | 0.99 / 1.00 / 16.4 | 0.69 / 0.69 / 2.6 | 0.78 / 0.82 / 8.2 | 0.65 / 0.88 / 25.1 | 0.65 / 0.90 / 28.2 |
| half of the trigrams of a query word | 1.00 / 1.00 / 3.9 | 0.10 / 0.10 / 5.3 | 0.70 / 0.95 / 6.4 | 1.00 / 1.00 / 8.5 | 0.99 / 1.00 / 8.0 | 0.68 / 0.68 / 1.1 | 0.79 / 0.81 / 1.7 | 0.62 / 0.72 / 5.1 | 0.62 / 0.75 / 5.5 |
| each trigram of a query word | 1.00 / 1.00 / 2.6 | 0.10 / 0.10 / 1.2 | 0.70 / 0.95 / 2.6 | 1.00 / 1.00 / 7.6 | 0.98 / 0.98 / 7.5 | 0.68 / 0.68 / 0.7 | 0.79 / 0.79 / 0.9 | 0.62 / 0.72 / 2.1 | 0.62 / 0.75 / 2.2 |
| the query word, or one edit | 1.00 / 1.00 / 6.6 | 0.11 / 0.20 / 12.4 | 0.70 / 0.95 / 19.4 | 1.00 / 1.00 / 9.6 | 0.99 / 1.00 / 9.6 | 0.68 / 0.68 / 0.9 | 0.78 / 0.79 / 1.4 | 0.63 / 0.78 / 13.7 | 0.64 / 0.84 / 21.1 |
| the query word, or one edit, with a shared trigram | 1.00 / 1.00 / 2.9 | 0.10 / 0.10 / 2.0 | 0.70 / 0.95 / 3.7 | 1.00 / 1.00 / 8.6 | 0.99 / 1.00 / 8.4 | 0.68 / 0.68 / 0.9 | 0.78 / 0.79 / 1.3 | 0.63 / 0.75 / 3.0 | 0.63 / 0.75 / 4.0 |
| as before, and not a field inside the query word | 1.00 / 1.00 / 2.8 | 0.10 / 0.10 / 2.0 | 0.70 / 0.95 / 3.6 | 1.00 / 1.00 / 8.6 | 0.99 / 1.00 / 8.4 | 0.68 / 0.68 / 0.9 | 0.79 / 0.79 / 1.2 | 0.63 / 0.75 / 3.0 | 0.63 / 0.75 / 3.9 |
| as before, but the query word with no last letter is found | 1.00 / 1.00 / 2.9 | 0.10 / 0.10 / 2.0 | 0.70 / 0.95 / 3.6 | 1.00 / 1.00 / 8.6 | 0.99 / 1.00 / 8.4 | 0.68 / 0.68 / 0.9 | 0.78 / 0.79 / 1.3 | 0.63 / 0.75 / 3.0 | 0.63 / 0.75 / 3.9 |

### Single cases: whether the field is found

| query | field | one shared trigram | half of the trigrams of a query word | each trigram of a query word | the query word, or one edit | the query word, or one edit, with a shared trigram | as before, and not a field inside the query word | as before, but the query word with no last letter is found |
|---|---|---|---|---|---|---|---|---|
| `commit` | `MIT` | yes | no | no | no | no | no | no |
| `emit` | `MIT` | yes | yes | no | yes | yes | no | no |
| `commits` | `commit` | yes | yes | no | yes | yes | no | yes |
| `comm` | `commit` | yes | yes | yes | yes | yes | yes | yes |
| `comit` | `commit` | yes | yes | no | yes | yes | yes | yes |
| `comimt` | `commit` | yes | no | no | yes | yes | yes | yes |
| `chain` | `keychain` | yes | yes | yes | yes | yes | yes | yes |
| `main` | `keychain` | yes | yes | no | no | no | no | no |
| `deploying` | `deploy` | yes | yes | no | no | no | no | no |
| `getuser` | `get_user` | yes | yes | no | yes | yes | yes | yes |
| `gitHub` | `git` | yes | yes | yes | yes | yes | yes | yes |
| `go` | `go` | no | no | no | yes | yes | yes | yes |
| `golang` | `go` | no | no | no | no | no | no | no |
| `usr` | `user` | no | no | no | no | no | no | no |

### The order key, with the trigram rule: the labeled catalog

Each cell is: mean reciprocal rank / part of the targets in the first 5; then the wrong orders.

| catalog | embedder | form | all other queries | all words of the text | typo | common word | wrong orders |
|---|---|---|---|---|---|---|---:|
| one half of the items has a long text | no | main now: one trigram, A | 0.87 / 0.95 | 1.00 / 1.00 | 0.58 / 0.79 | 0.56 / 0.76 | 0 |
| one half of the items has a long text | no | S2, N | 0.85 / 0.94 | 0.99 / 1.00 | 0.57 / 0.75 | 0.55 / 0.75 | 17 |
| one half of the items has a long text | no | S2, A | 0.87 / 0.94 | 1.00 / 1.00 | 0.57 / 0.75 | 0.55 / 0.75 | 0 |
| one half of the items has a long text | no | S2, I | 0.87 / 0.94 | 1.00 / 1.00 | 0.57 / 0.75 | 0.56 / 0.75 | 0 |
| one half of the items has a long text | no | S2, I, long: the better value | 0.87 / 0.94 | 1.00 / 1.00 | 0.57 / 0.75 | 0.56 / 0.75 | 0 |
| one half of the items has a long text | no | S2, I, long: the mean of the lists that rank it | 0.87 / 0.94 | 1.00 / 1.00 | 0.57 / 0.75 | 0.56 / 0.75 | 0 |
| one half of the items has a long text | no | S2, I, long: the mean of the lists that rank it, or cosine | 0.87 / 0.94 | 1.00 / 1.00 | 0.57 / 0.75 | 0.56 / 0.75 | 0 |
| one half of the items has a long text | no | main: as before, and the evidence at a tie | 0.86 / 0.94 | 1.00 / 1.00 | 0.56 / 0.75 | 0.55 / 0.75 | 0 |
| one half of the items has a long text | no | 1a: main, short value: place times Dice | 0.80 / 0.85 | 1.00 / 1.00 | 0.39 / 0.41 | 0.36 / 0.36 | 0 |
| one half of the items has a long text | no | 1a-dice: main, short value: Dice | 0.80 / 0.85 | 1.00 / 1.00 | 0.39 / 0.41 | 0.36 / 0.36 | 0 |
| one half of the items has a long text | no | 1b: main, short value: mean of trigram and cosine | 0.86 / 0.94 | 1.00 / 1.00 | 0.56 / 0.75 | 0.55 / 0.75 | 0 |
| one half of the items has a long text | no | 2a: main, each list one time in the evidence | 0.86 / 0.94 | 1.00 / 1.00 | 0.56 / 0.75 | 0.55 / 0.75 | 0 |
| one half of the items has a long text | no | 2b: main, the cosine value at a tie | 0.87 / 0.94 | 1.00 / 1.00 | 0.57 / 0.75 | 0.56 / 0.75 | 0 |
| one half of the items has a long text | no | 1b+2a: 1b, and each list one time in the evidence | 0.86 / 0.94 | 1.00 / 1.00 | 0.56 / 0.75 | 0.55 / 0.75 | 0 |
| one half of the items has a long text | no | 1c: main, short value: place for a whole word, else 1b | 0.86 / 0.94 | 1.00 / 1.00 | 0.56 / 0.75 | 0.55 / 0.75 | 0 |
| one half of the items has a long text | no | 1c+2a: 1c, and each list one time in the evidence | 0.86 / 0.94 | 1.00 / 1.00 | 0.56 / 0.75 | 0.55 / 0.75 | 0 |
| one half of the items has a long text | no | 1c-dice: main, short value: place for a whole word, else Dice | 0.86 / 0.94 | 1.00 / 1.00 | 0.55 / 0.72 | 0.55 / 0.75 | 0 |
| one half of the items has a long text | no | 1d: main, short value: place for a rare whole word or a typo, else Dice | 0.86 / 0.94 | 1.00 / 1.00 | 0.56 / 0.75 | 0.55 / 0.75 | 0 |
| one half of the items has a long text | yes | main now: one trigram, A | 0.91 / 0.95 | 1.00 / 1.00 | 0.63 / 0.81 | 0.64 / 0.81 | 0 |
| one half of the items has a long text | yes | S2, N | 0.90 / 0.95 | 0.99 / 1.00 | 0.63 / 0.79 | 0.64 / 0.78 | 8 |
| one half of the items has a long text | yes | S2, A | 0.91 / 0.95 | 1.00 / 1.00 | 0.63 / 0.79 | 0.64 / 0.78 | 0 |
| one half of the items has a long text | yes | S2, I | 0.91 / 0.95 | 1.00 / 1.00 | 0.63 / 0.79 | 0.64 / 0.78 | 0 |
| one half of the items has a long text | yes | S2, I, long: the better value | 0.85 / 0.96 | 1.00 / 1.00 | 0.65 / 0.82 | 0.62 / 0.85 | 0 |
| one half of the items has a long text | yes | S2, I, long: the mean of the lists that rank it | 0.89 / 0.97 | 1.00 / 1.00 | 0.70 / 0.86 | 0.68 / 0.84 | 0 |
| one half of the items has a long text | yes | S2, I, long: the mean of the lists that rank it, or cosine | 0.88 / 0.97 | 1.00 / 1.00 | 0.70 / 0.86 | 0.69 / 0.88 | 0 |
| one half of the items has a long text | yes | main: as before, and the evidence at a tie | 0.80 / 0.97 | 1.00 / 1.00 | 0.61 / 0.86 | 0.60 / 0.87 | 0 |
| one half of the items has a long text | yes | 1a: main, short value: place times Dice | 0.68 / 0.68 | 1.00 / 1.00 | 0.46 / 0.50 | 0.47 / 0.51 | 0 |
| one half of the items has a long text | yes | 1a-dice: main, short value: Dice | 0.68 / 0.68 | 1.00 / 1.00 | 0.46 / 0.50 | 0.47 / 0.51 | 0 |
| one half of the items has a long text | yes | 1b: main, short value: mean of trigram and cosine | 0.79 / 0.97 | 1.00 / 1.00 | 0.61 / 0.88 | 0.62 / 0.87 | 0 |
| one half of the items has a long text | yes | 2a: main, each list one time in the evidence | 0.81 / 0.97 | 1.00 / 1.00 | 0.63 / 0.86 | 0.61 / 0.87 | 0 |
| one half of the items has a long text | yes | 2b: main, the cosine value at a tie | 0.80 / 0.97 | 1.00 / 1.00 | 0.61 / 0.86 | 0.62 / 0.87 | 0 |
| one half of the items has a long text | yes | 1b+2a: 1b, and each list one time in the evidence | 0.80 / 0.97 | 1.00 / 1.00 | 0.64 / 0.88 | 0.63 / 0.87 | 0 |
| one half of the items has a long text | yes | 1c: main, short value: place for a whole word, else 1b | 0.80 / 0.97 | 1.00 / 1.00 | 0.61 / 0.86 | 0.60 / 0.87 | 0 |
| one half of the items has a long text | yes | 1c+2a: 1c, and each list one time in the evidence | 0.81 / 0.97 | 1.00 / 1.00 | 0.64 / 0.86 | 0.61 / 0.87 | 0 |
| one half of the items has a long text | yes | 1c-dice: main, short value: place for a whole word, else Dice | 0.80 / 0.97 | 1.00 / 1.00 | 0.61 / 0.85 | 0.60 / 0.87 | 0 |
| one half of the items has a long text | yes | 1d: main, short value: place for a rare whole word or a typo, else Dice | 0.80 / 0.97 | 1.00 / 1.00 | 0.61 / 0.86 | 0.60 / 0.87 | 0 |
| each item has a long text | no | main now: one trigram, A | 0.88 / 0.95 | 1.00 / 1.00 | 0.61 / 0.80 | 0.63 / 0.76 | 0 |
| each item has a long text | no | S2, N | 0.87 / 0.94 | 0.99 / 1.00 | 0.60 / 0.75 | 0.62 / 0.75 | 6 |
| each item has a long text | no | S2, A | 0.88 / 0.94 | 1.00 / 1.00 | 0.60 / 0.75 | 0.62 / 0.75 | 0 |
| each item has a long text | no | S2, I | 0.88 / 0.94 | 1.00 / 1.00 | 0.60 / 0.75 | 0.62 / 0.75 | 0 |
| each item has a long text | no | S2, I, long: the better value | 0.88 / 0.94 | 1.00 / 1.00 | 0.60 / 0.75 | 0.62 / 0.75 | 0 |
| each item has a long text | no | S2, I, long: the mean of the lists that rank it | 0.88 / 0.94 | 1.00 / 1.00 | 0.60 / 0.75 | 0.62 / 0.75 | 0 |
| each item has a long text | no | S2, I, long: the mean of the lists that rank it, or cosine | 0.88 / 0.94 | 1.00 / 1.00 | 0.60 / 0.75 | 0.62 / 0.75 | 0 |
| each item has a long text | no | main: as before, and the evidence at a tie | 0.89 / 0.94 | 1.00 / 1.00 | 0.61 / 0.75 | 0.63 / 0.75 | 0 |
| each item has a long text | no | 1a: main, short value: place times Dice | 0.85 / 0.91 | 1.00 / 1.00 | 0.57 / 0.68 | 0.59 / 0.68 | 0 |
| each item has a long text | no | 1a-dice: main, short value: Dice | 0.85 / 0.91 | 1.00 / 1.00 | 0.57 / 0.68 | 0.59 / 0.68 | 0 |
| each item has a long text | no | 1b: main, short value: mean of trigram and cosine | 0.89 / 0.94 | 1.00 / 1.00 | 0.61 / 0.75 | 0.63 / 0.75 | 0 |
| each item has a long text | no | 2a: main, each list one time in the evidence | 0.89 / 0.94 | 1.00 / 1.00 | 0.61 / 0.75 | 0.63 / 0.75 | 0 |
| each item has a long text | no | 2b: main, the cosine value at a tie | 0.88 / 0.94 | 1.00 / 1.00 | 0.60 / 0.75 | 0.62 / 0.75 | 0 |
| each item has a long text | no | 1b+2a: 1b, and each list one time in the evidence | 0.89 / 0.94 | 1.00 / 1.00 | 0.61 / 0.75 | 0.63 / 0.75 | 0 |
| each item has a long text | no | 1c: main, short value: place for a whole word, else 1b | 0.89 / 0.94 | 1.00 / 1.00 | 0.61 / 0.75 | 0.63 / 0.75 | 0 |
| each item has a long text | no | 1c+2a: 1c, and each list one time in the evidence | 0.89 / 0.94 | 1.00 / 1.00 | 0.61 / 0.75 | 0.63 / 0.75 | 0 |
| each item has a long text | no | 1c-dice: main, short value: place for a whole word, else Dice | 0.89 / 0.94 | 1.00 / 1.00 | 0.61 / 0.72 | 0.63 / 0.75 | 0 |
| each item has a long text | no | 1d: main, short value: place for a rare whole word or a typo, else Dice | 0.89 / 0.94 | 1.00 / 1.00 | 0.61 / 0.75 | 0.63 / 0.75 | 0 |
| each item has a long text | yes | main now: one trigram, A | 0.91 / 0.95 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0 |
| each item has a long text | yes | S2, N | 0.91 / 0.95 | 0.99 / 1.00 | 0.65 / 0.78 | 0.65 / 0.78 | 4 |
| each item has a long text | yes | S2, A | 0.91 / 0.95 | 1.00 / 1.00 | 0.65 / 0.78 | 0.65 / 0.78 | 0 |
| each item has a long text | yes | S2, I | 0.91 / 0.95 | 1.00 / 1.00 | 0.65 / 0.78 | 0.65 / 0.78 | 0 |
| each item has a long text | yes | S2, I, long: the better value | 0.91 / 1.00 | 1.00 / 1.00 | 0.75 / 0.97 | 0.76 / 0.99 | 0 |
| each item has a long text | yes | S2, I, long: the mean of the lists that rank it | 0.93 / 0.99 | 1.00 / 1.00 | 0.78 / 0.95 | 0.74 / 0.90 | 0 |
| each item has a long text | yes | S2, I, long: the mean of the lists that rank it, or cosine | 0.94 / 1.00 | 1.00 / 1.00 | 0.80 / 0.97 | 0.80 / 1.00 | 0 |
| each item has a long text | yes | main: as before, and the evidence at a tie | 0.92 / 1.00 | 1.00 / 1.00 | 0.77 / 0.97 | 0.77 / 1.00 | 0 |
| each item has a long text | yes | 1a: main, short value: place times Dice | 0.91 / 0.96 | 1.00 / 1.00 | 0.81 / 0.97 | 0.83 / 0.99 | 0 |
| each item has a long text | yes | 1a-dice: main, short value: Dice | 0.91 / 0.96 | 1.00 / 1.00 | 0.81 / 0.97 | 0.83 / 0.99 | 0 |
| each item has a long text | yes | 1b: main, short value: mean of trigram and cosine | 0.91 / 0.98 | 1.00 / 1.00 | 0.81 / 0.97 | 0.83 / 1.00 | 0 |
| each item has a long text | yes | 2a: main, each list one time in the evidence | 0.93 / 1.00 | 1.00 / 1.00 | 0.77 / 0.97 | 0.77 / 1.00 | 0 |
| each item has a long text | yes | 2b: main, the cosine value at a tie | 0.92 / 1.00 | 1.00 / 1.00 | 0.81 / 0.97 | 0.83 / 1.00 | 0 |
| each item has a long text | yes | 1b+2a: 1b, and each list one time in the evidence | 0.91 / 0.98 | 1.00 / 1.00 | 0.81 / 0.97 | 0.83 / 1.00 | 0 |
| each item has a long text | yes | 1c: main, short value: place for a whole word, else 1b | 0.93 / 1.00 | 1.00 / 1.00 | 0.81 / 0.97 | 0.79 / 1.00 | 0 |
| each item has a long text | yes | 1c+2a: 1c, and each list one time in the evidence | 0.94 / 1.00 | 1.00 / 1.00 | 0.81 / 0.97 | 0.79 / 1.00 | 0 |
| each item has a long text | yes | 1c-dice: main, short value: place for a whole word, else Dice | 0.93 / 1.00 | 1.00 / 1.00 | 0.81 / 0.97 | 0.79 / 1.00 | 0 |
| each item has a long text | yes | 1d: main, short value: place for a rare whole word or a typo, else Dice | 0.92 / 1.00 | 1.00 / 1.00 | 0.77 / 0.97 | 0.77 / 1.00 | 0 |

### The order key, with the trigram rule: the cases

Each cell is: the place of the right item (1 is first, - is not found); the first item when it is not first; the count of items found.

| case | query | right item | main now: one trigram, A | S2, N | S2, A | S2, I | S2, I, long: the better value | S2, I, long: the mean of the lists that rank it | S2, I, long: the mean of the lists that rank it, or cosine | main: as before, and the evidence at a tie | 1a: main, short value: place times Dice | 1a-dice: main, short value: Dice | 1b: main, short value: mean of trigram and cosine | 2a: main, each list one time in the evidence | 2b: main, the cosine value at a tie | 1b+2a: 1b, and each list one time in the evidence | 1c: main, short value: place for a whole word, else 1b | 1c+2a: 1c, and each list one time in the evidence | 1c-dice: main, short value: place for a whole word, else Dice | 1d: main, short value: place for a rare whole word or a typo, else Dice | main now: one trigram, A, embedder | S2, N, embedder | S2, A, embedder | S2, I, embedder | S2, I, long: the better value, embedder | S2, I, long: the mean of the lists that rank it, embedder | S2, I, long: the mean of the lists that rank it, or cosine, embedder | main: as before, and the evidence at a tie, embedder | 1a: main, short value: place times Dice, embedder | 1a-dice: main, short value: Dice, embedder | 1b: main, short value: mean of trigram and cosine, embedder | 2a: main, each list one time in the evidence, embedder | 2b: main, the cosine value at a tie, embedder | 1b+2a: 1b, and each list one time in the evidence, embedder | 1c: main, short value: place for a whole word, else 1b, embedder | 1c+2a: 1c, and each list one time in the evidence, embedder | 1c-dice: main, short value: place for a whole word, else Dice, embedder | 1d: main, short value: place for a rare whole word or a typo, else Dice, embedder |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Rules | `main branch` | user:no-push | 1 / 2 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 |
| Rules | `main` | user:no-push | 1 / 2 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 |
| Skills | `commit` | commit | 1 / 2 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 |
| Multitool | `environment variable` | environment.variables | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `operating system` | environment.os | 1 / 3 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `current date` | environment.now | 3 (git.branches) / 11 | 3 (git.branches) / 8 | 3 (git.branches) / 8 | 3 (git.branches) / 8 | 3 (git.branches) / 8 | 3 (git.branches) / 8 | 3 (git.branches) / 8 | 3 (git.branches) / 8 | 2 (git.branches) / 8 | 2 (git.branches) / 8 | 3 (git.branches) / 8 | 3 (git.branches) / 8 | 3 (git.branches) / 8 | 3 (git.branches) / 8 | 3 (git.branches) / 8 | 3 (git.branches) / 8 | 2 (git.branches) / 8 | 2 (git.branches) / 8 | 2 (files.edit) / 21 | 2 (files.edit) / 21 | 2 (files.edit) / 21 | 2 (files.edit) / 21 | 1 / 21 | 2 (files.edit) / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `what time is it` | environment.now | 2 (files.read) / 21 | 1 / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 1 / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 |
| Multitool | `diff` | git.diff | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `blame` | git.blame | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `branch` | git.branches | 1 / 7 | 1 / 7 | 1 / 7 | 1 / 7 | 1 / 7 | 1 / 7 | 1 / 7 | 1 / 7 | 2 (git.changes) / 7 | 2 (git.changes) / 7 | 1 / 7 | 1 / 7 | 1 / 7 | 1 / 7 | 1 / 7 | 1 / 7 | 2 (git.changes) / 7 | 2 (git.changes) / 7 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `what is the date today` | environment.now | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 2 (files.edit) / 21 | 1 / 21 | 1 / 21 | 2 (files.edit) / 21 | 2 (files.edit) / 21 | 1 / 21 | 2 (files.edit) / 21 | 2 (files.edit) / 21 | 2 (files.edit) / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 2 (files.edit) / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 2 (files.edit) / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `which operating system is this` | environment.os | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `show the current branch` | git.branches | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `who changed this line` | git.blame | 1 / 13 | 1 / 13 | 1 / 13 | 1 / 13 | 1 / 13 | 1 / 13 | 1 / 13 | 2 (git.changes) / 13 | 1 / 13 | 1 / 13 | 2 (git.changes) / 13 | 2 (git.changes) / 13 | 1 / 13 | 2 (git.changes) / 13 | 2 (git.changes) / 13 | 2 (git.changes) / 13 | 1 / 13 | 1 / 13 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 2 (git.changes) / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 2 (git.changes) / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `list the files in a folder` | files.list | 2 (git.status) / 21 | 1 / 21 | 2 (git.status) / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 2 (git.status) / 21 | 1 / 21 | 2 (git.status) / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `delete a file` | files.delete | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `search for text in files` | files.grep | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `write text to a file` | files.write | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| all | mean reciprocal rank | | 0.91 | 0.96 | 0.91 | 0.94 | 0.94 | 0.94 | 0.94 | 0.88 | 0.92 | 0.92 | 0.88 | 0.88 | 0.94 | 0.88 | 0.88 | 0.88 | 0.92 | 0.92 | 0.92 | 0.97 | 0.92 | 0.94 | 0.97 | 0.94 | 0.97 | 0.92 | 0.97 | 0.97 | 0.97 | 0.92 | 0.97 | 0.97 | 0.97 | 0.97 | 0.97 | 0.97 |
| all | wrong orders | | 0 | 3 | 0 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 0 | 4 | 0 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
