### When a short field is found: trigram alone, over the short fields

Each cell is: mean reciprocal rank / part of the targets that are found / items found.

| rule | lexical | paraphrase | multiStep | name | misspelled name | one word of the text | two words of the text |
|---|---|---|---|---|---|---|---|
| one shared trigram | 1.00 / 1.00 / 18.9 | 0.19 / 0.70 / 28.1 | 0.70 / 0.95 / 30.0 | 1.00 / 1.00 / 17.3 | 0.99 / 1.00 / 16.4 | 0.69 / 0.69 / 2.6 | 0.78 / 0.82 / 8.2 |
| half of the trigrams of a query word | 1.00 / 1.00 / 3.9 | 0.10 / 0.10 / 5.3 | 0.70 / 0.95 / 6.4 | 1.00 / 1.00 / 8.5 | 0.99 / 1.00 / 8.0 | 0.68 / 0.68 / 1.1 | 0.79 / 0.81 / 1.7 |
| each trigram of a query word | 1.00 / 1.00 / 2.6 | 0.10 / 0.10 / 1.2 | 0.70 / 0.95 / 2.6 | 1.00 / 1.00 / 7.6 | 0.98 / 0.98 / 7.5 | 0.68 / 0.68 / 0.7 | 0.79 / 0.79 / 0.9 |
| the query word, or one edit | 1.00 / 1.00 / 6.6 | 0.11 / 0.20 / 12.4 | 0.70 / 0.95 / 19.4 | 1.00 / 1.00 / 9.6 | 0.99 / 1.00 / 9.6 | 0.68 / 0.68 / 0.9 | 0.78 / 0.79 / 1.4 |
| the query word, or one edit, with a shared trigram | 1.00 / 1.00 / 2.9 | 0.10 / 0.10 / 2.0 | 0.70 / 0.95 / 3.7 | 1.00 / 1.00 / 8.6 | 0.99 / 1.00 / 8.4 | 0.68 / 0.68 / 0.9 | 0.78 / 0.79 / 1.3 |
| as before, and not a field inside the query word | 1.00 / 1.00 / 2.8 | 0.10 / 0.10 / 2.0 | 0.70 / 0.95 / 3.6 | 1.00 / 1.00 / 8.6 | 0.99 / 1.00 / 8.4 | 0.68 / 0.68 / 0.9 | 0.79 / 0.79 / 1.2 |
| as before, but the query word with no last letter is found | 1.00 / 1.00 / 2.9 | 0.10 / 0.10 / 2.0 | 0.70 / 0.95 / 3.6 | 1.00 / 1.00 / 8.6 | 0.99 / 1.00 / 8.4 | 0.68 / 0.68 / 0.9 | 0.78 / 0.79 / 1.3 |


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

| catalog | embedder | form | all other queries | all words of the text | wrong orders |
|---|---|---|---|---|---:|
| one half of the items has a long text | no | main now: one trigram, A | 0.87 / 0.95 | 1.00 / 1.00 | 0 |
| one half of the items has a long text | no | S2, N | 0.85 / 0.94 | 0.99 / 1.00 | 17 |
| one half of the items has a long text | no | S2, A | 0.87 / 0.94 | 1.00 / 1.00 | 0 |
| one half of the items has a long text | no | S2, I | 0.87 / 0.94 | 1.00 / 1.00 | 0 |
| one half of the items has a long text | yes | main now: one trigram, A | 0.91 / 0.95 | 1.00 / 1.00 | 0 |
| one half of the items has a long text | yes | S2, N | 0.90 / 0.95 | 0.99 / 1.00 | 7 |
| one half of the items has a long text | yes | S2, A | 0.91 / 0.95 | 1.00 / 1.00 | 0 |
| one half of the items has a long text | yes | S2, I | 0.91 / 0.95 | 1.00 / 1.00 | 0 |
| each item has a long text | no | main now: one trigram, A | 0.88 / 0.95 | 1.00 / 1.00 | 0 |
| each item has a long text | no | S2, N | 0.87 / 0.94 | 0.99 / 1.00 | 6 |
| each item has a long text | no | S2, A | 0.88 / 0.94 | 1.00 / 1.00 | 0 |
| each item has a long text | no | S2, I | 0.88 / 0.94 | 1.00 / 1.00 | 0 |
| each item has a long text | yes | main now: one trigram, A | 0.91 / 0.95 | 1.00 / 1.00 | 0 |
| each item has a long text | yes | S2, N | 0.91 / 0.95 | 0.99 / 1.00 | 4 |
| each item has a long text | yes | S2, A | 0.91 / 0.95 | 1.00 / 1.00 | 0 |
| each item has a long text | yes | S2, I | 0.91 / 0.95 | 1.00 / 1.00 | 0 |

### The order key, with the trigram rule: the cases

Each cell is: the place of the right item (1 is first, - is not found); the first item when it is not first; the count of items found.

| case | query | right item | main now: one trigram, A | S2, N | S2, A | S2, I | main now: one trigram, A, embedder | S2, N, embedder | S2, A, embedder | S2, I, embedder |
|---|---|---|---|---|---|---|---|---|---|---|
| Rules | `main branch` | user:no-push | 1 / 2 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 |
| Rules | `main` | user:no-push | 1 / 2 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 |
| Skills | `commit` | commit | 1 / 2 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 2 | 1 / 2 | 1 / 2 | 1 / 2 |
| Multitool | `environment variable` | environment.variables | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 3 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `operating system` | environment.os | 1 / 3 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `current date` | environment.now | 3 (git.branches) / 11 | 3 (git.branches) / 8 | 3 (git.branches) / 8 | 3 (git.branches) / 8 | 2 (files.edit) / 21 | 2 (files.edit) / 21 | 2 (files.edit) / 21 | 2 (files.edit) / 21 |
| Multitool | `what time is it` | environment.now | 2 (files.read) / 21 | 1 / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 | 1 / 21 | 2 (files.read) / 21 | 2 (files.read) / 21 |
| Multitool | `diff` | git.diff | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `blame` | git.blame | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `branch` | git.branches | 1 / 7 | 1 / 7 | 1 / 7 | 1 / 7 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `what is the date today` | environment.now | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `which operating system is this` | environment.os | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 19 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `show the current branch` | git.branches | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `who changed this line` | git.blame | 1 / 13 | 1 / 13 | 1 / 13 | 1 / 13 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `list the files in a folder` | files.list | 2 (git.status) / 21 | 1 / 21 | 2 (git.status) / 21 | 1 / 21 | 2 (git.status) / 21 | 1 / 21 | 2 (git.status) / 21 | 1 / 21 |
| Multitool | `delete a file` | files.delete | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 20 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `search for text in files` | files.grep | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| Multitool | `write text to a file` | files.write | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 | 1 / 21 |
| all | mean reciprocal rank | | 0.91 | 0.96 | 0.91 | 0.94 | 0.92 | 0.97 | 0.92 | 0.94 |
| all | wrong orders | | 0 | 3 | 0 | 1 | 0 | 3 | 0 | 1 |

