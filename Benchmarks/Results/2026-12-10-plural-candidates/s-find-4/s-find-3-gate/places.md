| catalog | round | embedder | query | target | the target has its long text | place (MetadataSearcher) |
|---|---:|---|---|---|---|---:|
| one half of the items has a long text | 1 | no embedder | `list files` | `fsListDirectory` | yes | 1 |
| one half of the items has a long text | 1 | no embedder | `files` | `fsCopyFile` | no | 2 |
| one half of the items has a long text | 1 | no embedder | `files` | `fsMoveFile` | yes | 3 |
| one half of the items has a long text | 1 | embedder | `list files` | `fsListDirectory` | yes | 1 |
| one half of the items has a long text | 1 | embedder | `files` | `fsCopyFile` | no | 5 |
| one half of the items has a long text | 1 | embedder | `files` | `fsMoveFile` | yes | 2 |
| one half of the items has a long text | 2 | no embedder | `list files` | `fsListDirectory` | no | 5 |
| one half of the items has a long text | 2 | no embedder | `files` | `fsCopyFile` | yes | 1 |
| one half of the items has a long text | 2 | no embedder | `files` | `fsMoveFile` | no | 2 |
| one half of the items has a long text | 2 | embedder | `list files` | `fsListDirectory` | no | 8 |
| one half of the items has a long text | 2 | embedder | `files` | `fsCopyFile` | yes | 1 |
| one half of the items has a long text | 2 | embedder | `files` | `fsMoveFile` | no | 6 |
| each item has a long text | 1 | no embedder | `list files` | `fsListDirectory` | yes | 1 |
| each item has a long text | 1 | no embedder | `files` | `fsCopyFile` | yes | 2 |
| each item has a long text | 1 | no embedder | `files` | `fsMoveFile` | yes | 3 |
| each item has a long text | 1 | embedder | `list files` | `fsListDirectory` | yes | 1 |
| each item has a long text | 1 | embedder | `files` | `fsCopyFile` | yes | 3 |
| each item has a long text | 1 | embedder | `files` | `fsMoveFile` | yes | 2 |
