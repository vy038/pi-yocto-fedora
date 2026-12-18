#!/bin/bash
# Host-side launcher: runs build.sh in the crops container. SETUP_ONLY=1 ./run.sh to stop before bitbake.
exec podman run --rm --userns=keep-id --user 1000:1000 --entrypoint "" \
  -e HOME=/workdir/home -e LANG=en_US.UTF-8 -e SETUP_ONLY="${SETUP_ONLY:-}" \
  -v /mnt/yocto/work:/workdir:Z -w /workdir docker.io/crops/poky:ubuntu-22.04 \
  bash -c 'mkdir -p $HOME && git config --global user.name yocto && git config --global user.email y@localhost && /workdir/build.sh'
