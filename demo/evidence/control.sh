#!/usr/bin/env bash
# Run from the Commitkin source checkout at fba707f4419d145959d625845594aa0940e7e6a2.
set -euo pipefail
suite=$PWD/runner/assets/suite.py
work=$(mktemp -d)
cd "$work"
image=python:3.12.16-slim-bookworm@sha256:1475c4f5b6bcb7d35e57661d6f5d7429ec4041275633c15f2b49350ac898276d
producer=47eb5888f2bed0fe3c3d0820bf132110147fd2d0
consumer=f7c43704d4f80817ae4fd471ede31efd322df3a0
echo "Linux amd64 image $image"
echo "pytest $producer, pytest-xdist $consumer plus the source-only diff of #1388"
git clone -q https://github.com/commitkin/demo-pytest-xdist-nodeid.git producer
git clone -q https://github.com/commitkin/demo-pytest-xdist-loadgroup.git consumer
git -C consumer checkout -q "$consumer"
mkdir inputs output wheels
git -C producer archive --prefix=pytest/ "$producer" > inputs/source.tar
git -C consumer apply demo/1388-src.patch
git -C consumer diff --stat
git -C consumer diff --exit-code -- testing
git -C consumer diff --exit-code -- pyproject.toml requirements.txt
shasum -a 256 consumer/testing/acceptance_test.py consumer/demo/1388-src.patch
docker run --rm --platform linux/amd64 -v "$PWD/consumer:/source:ro" -v "$PWD/wheels:/wheels" "$image" \
  pip download --disable-pip-version-check --only-binary=:all: --require-hashes -r /source/requirements.txt -d /wheels
run_suite() {
  docker run --rm --network none --platform linux/amd64 -e CI=true \
    -e COMMITKIN_FRAMEWORK=pytest -e COMMITKIN_COMMAND='["pytest","-s","--assert=plain","--runpytest=subprocess","testing/acceptance_test.py::TestGroupScope::test_by_module"]' \
    -v "$PWD/wheels:/opt/commitkin/wheels:ro" -v "$suite:/suite.py:ro" \
    -v "$PWD/inputs:/inputs:ro" -v "$PWD/output:/output" "$image" python /suite.py "$@"
}
run_suite build pyproject.toml pytest
echo "37fa3c5df0c555fadad18d28291ade0283d12ae3643773b92e60ed67d79e2362  output/change.whl" | shasum -a 256 --check
cp output/change.whl inputs/
COPYFILE_DISABLE=1 tar -cf inputs/source.tar --exclude=.git consumer
echo 'pytest -s --assert=plain --runpytest=subprocess testing/acceptance_test.py::TestGroupScope::test_by_module'
run_suite test requirements.txt pytest
