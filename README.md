# hhkbs-deb

Unofficial Debian packages of [07LEE/hhkbs](https://github.com/07LEE/hhkbs),
a graphical keymap editor for the HHKB Studio on Linux.

## Install

From the APT repository:

```shell
sudo curl -fsSLo /usr/share/keyrings/hhkbs.gpg https://www.dericbourg.net/hhkbs-deb/hhkbs.gpg
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/hhkbs.gpg] https://www.dericbourg.net/hhkbs-deb ./" | sudo tee /etc/apt/sources.list.d/hhkbs.list
sudo apt update && sudo apt install hhkbs
```

Two packages are available. Installing one replaces the other:

- `hhkbs`: the latest upstream release.
- `hhkbs-nightly`: the latest upstream commit, checked every day.

Or download a `.deb` from [Releases](../../releases), then `sudo apt install ./<file>.deb`.

They need an amd64 system with Debian 13, Ubuntu 24.04 or newer.
Start the editor from the application menu (HHKBS) or with `hhkbs`; see the [upstream readme](https://github.com/07LEE/hhkbs#usage) for usage.

## Keyboard access

The packages install upstream's udev rule, so no permission setup is needed. The rule gives the user
logged in at the computer access to every interface of the HHKB Studio, including the one that carries
what is typed on it: a program running as that user could read it. Do not install the packages on a
computer where that is not acceptable.

## How it works

- A daily workflow looks up the latest upstream release and commit. It builds a package only when
  the APT repo does not serve that version yet, so a run that fails at any step is retried the next day.
- Built packages are published as GitHub releases (`v<version>`, and a rolling `nightly`), then served
  from a signed APT repo on GitHub Pages.
- Versions: `<upstream version>-<revision>` for `hhkbs`, and
  `<upstream version>+git<upstream commit count>.<short sha>-<revision>` for `hhkbs-nightly`.
- After a packaging change, bump `REVISION` to rebuild both packages.
- Running the workflow by hand also redeploys the APT repo, even when there is nothing to build.

## Build locally

On Ubuntu 24.04 or Debian 13:

```shell
sudo apt install cmake dpkg-dev g++ git xvfb xauth libgl1-mesa-dev libgl1-mesa-dri \
  libx11-dev libxrandr-dev libxinerama-dev libxcursor-dev libxi-dev
./build.sh hhkbs v0.4.1               # .deb lands in dist/
./build.sh hhkbs-nightly origin/HEAD
```
