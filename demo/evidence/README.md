# One worker for a marked group

[Production check](https://github.com/commitkin/demo-pytest-xdist-nodeid/pull/1/checks?check_run_id=151350102913) from Commitkin App 2043789 on head 47eb5888f2bed0fe3c3d0820bf132110147fd2d0.
The [workflow](https://github.com/commitkin/demo-pytest-xdist-loadgroup/actions/runs/49198486257) ran on f7c43704d4f80817ae4fd471ede31efd322df3a0. The comparison used the following snapshots.

| Arm | Demo | Upstream pytest |
| --- | --- | --- |
| Base | a03be547fcc429d9b088333db2eae81dbecdd7ef | adc4c54cf3bd5c6c56293bd4e8a2729ce2a5d8d9 |
| Proposed merge | 0db6113497c1caff2a0522f8b07145507c09d467 (tree identical to head) | 431f3e1f5fd70b9b0f8afa2d20a10421542e5c6a |

[commitkin.log](commitkin.log) contains the contiguous build and test output, with the Actions prefix, timestamps and trailing spaces removed. All three attempts have the same installed dependency fingerprint. The `REPLAY_IMPORT` records check pytest and _pytest.nodes against the built wheel in the outer pytest, subprocess and both workers.

```
pytest -s --assert=plain --runpytest=subprocess testing/acceptance_test.py::TestGroupScope::test_by_module
```

The original [test and assertions](https://github.com/pytest-dev/pytest-xdist/blob/eba6a4475eb8697fc476357ff54d7b8b948781cf/testing/acceptance_test.py#L1449-L1478) run ten passing cases. On the base all ten ran on gw0. On each candidate the five cases from test_a.py split 2/3 between gw0 and gw1, so the enclosing test failed at line 1468. Without the group, the scheduler starts by assigning separate items to each worker. Exact counts can vary with timing.

[control.log](control.log) is a separate local Docker run using the same Linux amd64 image, command, locked wheels and byte-identical candidate pytest wheel. From a Commitkin checkout at fba707f4419d145959d625845594aa0940e7e6a2, run `bash /path/to/control.sh` with Git, Docker and shasum available. It rebuilds the candidate and checks its SHA-256 before testing. The [patch](../1388-src.patch) is only the src diff from [xdist #1388](https://github.com/pytest-dev/pytest-xdist/pull/1388), from 56725a19cc29e67e353000e99c37e7f305c55aa7 to 4616feb8dac8f7bc1df7567ed75010928a140a2f. This changes the installed xdist contents and therefore the sibling fingerprint. The xdist version label still identifies the original consumer snapshot. No test changes or intervening commits were applied.

The replay uses setuptools-scm 9.2.2 versions from clean Git checkouts as archive fallbacks. The original xdist test tree (9dbeb3795ab090c151845b0058b1358445c86c14) and src/xdist (415f299b31f2090dacc9cbbd9ea8ff290e44dc08) match upstream for the comparison. See the [demo PR](https://github.com/commitkin/demo-pytest-xdist-nodeid/pull/1) for packaging changes and reports.
