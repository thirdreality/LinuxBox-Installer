# thirdreality-otbr-agent

An **OpenThread Border Router (OTBR)** `.deb` package (arm64 / Debian 12 bookworm)
built for the ThirdReality LinuxBox Dev Edition. It provides `otbr-agent` (the Thread
border router agent), `otbr-web` (the Web GUI) and `ot-ctl`, together with the
matching systemd services, firewall/NAT64 rules and boot-time configuration.

> The build is **modelled on** the Home Assistant app
> [`openthread_border_router`](https://github.com/home-assistant/app-openthread-border-router),
> but what we produce is a `.deb` running under the host's systemd, **not a docker
> image** -- so the add-on's s6 `run`/`finish` and `enable-check.sh` logic has been
> rewritten into systemd `ExecStartPre`/`ExecStopPost` drop-ins and maintainer scripts.

---

## 1. Version and upstream correspondence (important)

- Source: `github.com/openthread/ot-br-posix`, checked out at
  commit `5b0d73192274a325a311e2569c5324d244beabaf` (tag **v2026.12.0**).
- **We follow the app's beta channel, and this release matches it**: as of
  2026-12-16 the app's `OTBR_BETA_VERSION` is v2026.12.0 (`5b0d7319`) and its
  stable is v2026.11.0 (`76fb21d6`).
- Thread version 1.4; `OTBR_MDNS=openthread` (built-in mDNS, no longer dependent on
  the old mDNSResponder).
- When upgrading the OTBR version, change `COMMIT=` at the top of `build.sh` and
  `Version:` in `DEBIAN/control` together.

### What changed in v2026.11.0 -> v2026.12.0

- **Upstream removed the `pf-backend` marker install** (`src/agent/CMakeLists.txt`).
  The pf backend is macOS-only and we never built it, but the marker was listed in
  `STAGED_FILES` and the forward manifest check would abort the build. Removed;
  `nftables-backend` is still installed and stays in the manifest.
- **No CMake option, bootstrap or systemd unit changes.** The unit templates and
  `/etc/default` templates are unchanged apart from the `OTBR_THREAD_IF_NAME` /
  `OTBR_SERVICE_TREL_URL` substitution; we ship our own defaults file so that has no
  effect on us. New defaults templates `otbr-web.default.in` and an updated
  `otbr-agent.default.in` are installed by upstream but overwritten by our
  `prebuild/otbr-agent`, as before.
- **Linux prefix route metric now defaults to 1** (was the kernel default 256), via
  `OPENTHREAD_POSIX_CONFIG_NETIF_PREFIX_ROUTE_METRIC` in the generated posix config
  header. Our HA header still sets 64 and wins (it is included as
  `OT_PROJECT_CONFIG`). Intentional: 64 keeps the Thread route below
  NetworkManager's learned RA routes, which is what the HA header was written for.
- The openthread submodule moves from `ecd308b` to `d1f8c0a`; none of the macros in
  our config header changed.
- **Runtime feature switches were silently off in 2026.11.0 -- fixed in this
  release.** See section 3a; this was the reason to add `otbr-agent-configure.sh`.

### What changed in v2026.10.0 -> v2026.11.0

- **No build changes**: no CMake option, `script/bootstrap` or service template
  changed upstream, so `build.sh` only moves `COMMIT=`.
- `--rest-listen-address` also accepts a unix socket path (one starting with `/`).
  Our `0.0.0.0` in `/etc/default/otbr-agent` keeps working.
- Notable runtime fixes: mDNS keeps the resolved service when retrying its address
  lookup, DNS-SD subscribes on the interface of the request, and the REST network
  diagnostics gain the Enhanced Route TLV (37). The openthread submodule moves from
  `cb18e0f` to `ecd308b`; none of the macros in our config header changed.
- **`openthread-core-ha-config-posix.h` deliberately does not follow the app.** The
  app's header now sets `OPENTHREAD_CONFIG_MULTICAST_DNS_AUTO_ENABLE_ON_INFRA_IF 0`
  because its startup script sets the mDNS hostname and then enables mDNS by hand.
  We have no such step, so taking that header would leave mDNS off. For the same
  reason `build.sh` no longer downloads the header when it is missing; it fails
  instead (the old add-on URL returns 404 anyway).

### What changed in v2026.07.0 -> v2026.10.0

- Upstream added an **opt-in in-process nftables firewall backend**
  (`-DOTBR_NFTABLES`, Linux only) and a pf backend (`-DOTBR_PF`, macOS only). We keep
  **both OFF** and stay on our own `otbr-firewall.sh` (ipset/ip6tables), so firewall
  behaviour is unchanged. `build.sh` passes both flags explicitly rather than relying
  on the upstream defaults.
- Even with both backends off, the build now **always installs two marker files**,
  `/usr/share/otbr/{nftables-backend,pf-backend}`, which the legacy firewall scripts
  read to decide who owns the rules. They contain `0` for us. Both are listed in
  `STAGED_FILES` so the manifest check stays honest.
- The frontend gained an npm dependency (`qrcode-generator`) and now also copies
  `package-lock.json`. Nothing to do here -- `npm install` covers it.
- `script/bootstrap` now also apt-installs `libnftnl-dev` and `libmnl-dev`
  unconditionally. Both exist on bookworm (1.2.4-2 / 1.0.4-3); they are only needed
  when `OTBR_NFTABLES=ON`, so for us they are redundant but harmless.
- Note: the two stable-only patches an earlier version of this document mentioned
  (`0001-rest-SO_REUSEADDR`, `0002-nat64-handle-ipv4-options`) **no longer exist
  upstream** -- the add-on dropped its `patches/` directory entirely and applies no
  patches to either stage. There is nothing to skip any more.

---

## 2. Building

```bash
./build.sh            # build the deb
./build.sh --rebuild  # delete the cloned source/output, then rebuild
./build.sh --clean    # uninstall services, delete source/output/staging/deb, clean up rules
```

> `--clean` uninstalls **package manager first**: when `thirdreality-otbr-agent` is
> dpkg-managed it uses `apt-get purge`, and only hand-deletes those few paths when
> there is no dpkg record (i.e. the legacy case where the old `build.sh` had
> `ninja install` write straight into `/usr`). It also **only removes this package's
> own five scripts** (`hubv3-otbr-agent.sh` / `otbr-agent-init.sh` /
> `otbr_database` / `otbr-firewall.sh` / `otbr-agent-configure.sh`) and no longer does `rm -rf /usr/lib/thirdreality` -- that
> directory also holds `hubv3-usb-sync.sh`, `post-fix-zigbee2mqtt.sh`,
> `resetupwifi.sh`, `hubv3-generate-ota-indexes.sh`, `conf/` and more, most of which
> belong to no deb (they ship in the image), so deleting them cannot even be undone by
> reinstalling the package. The directory itself is **never removed** (not even an
> `rmdir`): it is a shared landing spot for several packages and the image, and
> leaving an empty directory costs far less than deleting it by mistake.

- Required system packages (see `Depends` in `DEBIAN/control`):
  `iptables, ipset, iputils-ping, libprotobuf-lite32, libjsoncpp25, libcjson1, iproute2, python3`.
  `libcjson1`: upstream's `third_party/CMakeLists.txt` prefers a system `libcjson`
  (pkg-config) and only falls back to the bundled cJSON submodule when it is absent.
  The build host has `libcjson-dev`, so our binary links `libcjson.so.1` dynamically;
  the package therefore has to declare it. (The 2026.11.0 build happened before
  `libcjson-dev` was installed here and used the static bundled copy.)
  `python3` is the interpreter for `otbr_database`; it only uses the standard library,
  so the system python3 is enough and hacore's `/srv/homeassistant` is not required.
- **Memory/OOM**: this device has little RAM (~2GiB) and compiling OpenThread's C++
  peaks high. `build.sh` reuses the shared OOM guard via
  `source ../build_common.sh`: it provisions temporary swap as needed before
  compiling and temporarily stops unrelated memory-heavy services (HA / matter / z2m /
  mosquitto / music-assistant / **otbr-agent / otbr-web**), then automatically
  swapoffs and restores the services on exit (including on failure or interrupt).
  Toggles: `TR_SKIP_SWAP=1` / `TR_KEEP_SERVICES=1` / `TR_SWAP_TARGET_MIB=N`.
- **Packaged content is collected from `staging/`, never from the build host's
  `/usr`**: `ninja install` lands via `DESTDIR=staging/`
  (`CMAKE_INSTALL_PREFIX=/usr`, so the paths are `staging/usr/...`), and Step 6 copies
  from `staging/` into `output/` against an explicit manifest. It used to install into
  the build host's real `/usr` and copy back out of the root filesystem (that `cp`
  list was originally observed from the openthread project's install), which caused
  three problems, now eliminated: the build swapped binaries under a running gateway
  and those files bypassed dpkg; once the deb had been installed, a copied unit could
  be a leftover from the previous deb rather than this build's output; and when
  upstream changed the install layout the hardcoded list did not follow, silently
  dropping files. There is now a two-way check as well: a manifest file missing from
  `staging/` **aborts the build**, and an executable or unit in `staging/` that is not
  in the manifest **prints a warning** that the manifest needs updating.
- Key cmake arguments (`build.sh` Step 5): `CMAKE_INSTALL_PREFIX=/usr`,
  `OTBR_DBUS=OFF`, `OTBR_MDNS=openthread`, `OTBR_WEB=ON`, `OTBR_NAT64=ON`
  (CIDR `192.168.255.0/24`), `OT_THREAD_VERSION=1.4`,
  `OT_RCP_RESTORATION_MAX_COUNT=2` (matching the add-on beta, more robust against
  dropped links), `OTBR_NFTABLES=OFF`, `OTBR_PF=OFF`.
- `script/bootstrap` only apt-installs build/runtime dependencies and **makes no
  system configuration changes**; it incidentally installs `dbus`, `rsyslog` and
  gmock/gtest -- we use `DBUS=OFF` so dbus is unused, redundant but harmless.

### libjsoncpp on bookworm vs trixie

The add-on is based on Debian 13 trixie (`libjsoncpp26`/`libncurses6`), but **we
target Debian 12 bookworm and use `libjsoncpp25`** (1.9.5-4 on this system). So
`Depends` naming `libjsoncpp25` is correct -- do not copy the add-on and change it
to 26.

### Dependencies when installing with dpkg

`dpkg -i otbr-agent_*.deb` **does not resolve Depends automatically** (the package
name is still `thirdreality-otbr-agent`; only the output file name uses the short
form `otbr-agent_<version>.deb`). If it reports `libjsoncpp25` or similar missing,
follow up with `apt-get -f install`.

---

## 3. Service topology: hubv3-otbr-agent is the master switch

Only **`hubv3-otbr-agent.service`** is `enable`d (`WantedBy=multi-user.target`). The
other two services are not enabled on their own and are pulled in by the master:

```
hubv3-otbr-agent.service (oneshot, master switch, the only enabled unit)
        │ Wants + After
        ▼
otbr-agent.service  ──ExecStartPre→ otbr-agent-init.sh (RCP GPIO reset)
        │                     ExecStartPre→ otbr-firewall.sh setup
        │                     ExecStartPost→ otbr-agent-configure.sh (TREL/NAT64/DNS)
        │ Wants               ExecStopPost→ otbr-firewall.sh teardown
        ▼                     PartOf = hubv3-otbr-agent.service
otbr-web.service     After + BindsTo = otbr-agent.service
```

- `systemctl enable --now hubv3-otbr-agent` -> starts the agent (building the
  firewall) -> brings up web.
- **`systemctl disable --now hubv3-otbr-agent` -> turns the whole Thread stack off**
  (`PartOf` stops the agent, triggering the firewall teardown; `BindsTo` stops web;
  and it no longer starts at boot). This is the "one-switch off" for devices with
  **no Thread chip / that do not want Thread**.
- `otbr-agent-init.sh` (otbr-agent's first `ExecStartPre`): resets the RCP over
  GPIO 0/29 and 0/27 before the agent opens `/dev/ttyAML6`, on every start and
  restart. It must not run after the agent is up: an unexpected RCP reset makes the
  agent abort.
- `otbr-agent-configure.sh` (`ExecStartPost`): enables TREL, NAT64 and upstream DNS
  over `ot-ctl` after the agent is up. See section 3a for why this is required.
- `hubv3-otbr-agent.sh` (the oneshot body): runs `supervisor thread enabled`; it is
  ordered `After=otbr-agent`, so it does no GPIO work, and the agent has already
  been pulled in by the systemd dependency, so the `systemctl start otbr-agent` in
  the script is just a fallback no-op.

---

## 3a. Runtime feature switches: NAT64 / TREL / upstream DNS

We build with **`-DOTBR_FEATURE_FLAGS=ON`** (copied from the HA app's build flags)
and **`-DOTBR_DBUS=OFF`**. That combination has a consequence the flags alone do
not make obvious:

- With feature flags on, `RcpHost::Init()` no longer turns NAT64 and upstream DNS on
  by itself -- that code sits behind `#if !OTBR_ENABLE_FEATURE_FLAGS` -- and instead
  expects a `FeatureFlagList` to be applied through `ApplyFeatureFlagList()`.
  Upstream's only caller is the D-Bus server (`dbus_thread_object_rcp.cpp`), which
  we do not build.
- The same `Init()` also **explicitly disables TREL**: a default-constructed
  `FeatureFlagList` has `enable_trel=false`, and `otTrelSetEnabled(instance, false)`
  is fed from it.

So in the 2026.11.0 package, NAT64 and TREL were compiled in, `otbr-firewall.sh`
installed the NAT64 masquerade rules, and **the translator behind them was never
enabled**. TREL was off as well, and upstream DNS with it.

The HA app has exactly the same build flags and covers this with its s6 script
`otbr-agent-configure.sh`, which runs these `ot-ctl` commands after the agent is up.
Our `prebuild/otbr-agent-configure.sh` is that step, hooked as `ExecStartPost` so it
also runs after a `Restart=on-failure` (a one-shot boot script would not).

- Commands issued: `ot-ctl trel enable` (`OTBR_TREL=1`),
  `ot-ctl nat64 enable` + `ot-ctl dns server upstream enable` (`OTBR_NAT64=1`).
- Toggles: `OTBR_TREL`, `OTBR_NAT64` in `/etc/default/otbr-agent`, both default to
  `1`. `OTBR_NAT64` already gated the firewall's masquerade rules; now it gates the
  translator too, so the two stay consistent.
- The script waits up to 20 s for the agent's daemon socket
  (`/run/openthread-<thread if>.sock`, named from `-I` in `OTBR_AGENT_OPTS`), logs any
  `ot-ctl` failure, and **always exits 0** -- a feature-switch failure must not mark
  the unit failed and take the agent down with it.
- Keep it in sync with the app's
  `rootfs/etc/s6-overlay/scripts/otbr-agent-configure.sh`.
- We deliberately do **not** copy the app's `ot-ctl txpower 6` (radio-specific
  tuning) or its `ot-ctl mdns enable` (we leave
  `OPENTHREAD_CONFIG_MULTICAST_DNS_AUTO_ENABLE_ON_INFRA_IF` at its default so mDNS
  follows the infrastructure interface by itself; see the config header notes).

---

## 4. Firewall / NAT64

The upstream `otbr-agent.service` is "bare" (only `ExecStart`) and **ships no
firewall handling at all**. Building and tearing down the rules is entirely our
script's job, and it happens **in pairs** so that rules cannot accumulate across
restarts/upgrades the way the old "build but never tear down" version did:

- Script: `/usr/lib/thirdreality/otbr-firewall.sh {setup|teardown}`
  (logic mirroring the add-on's s6 `run`/`finish`).
- Hook points: the `otbr-agent.service` drop-in,
  `ExecStartPre=…setup` / `ExecStopPost=…teardown`.
- `setup` is idempotent: it tears down first, then rebuilds, to prevent stacking.
- Contents: ipsets `otbr-ingress-{deny-src,allow-dst}(-swap)` (inet6), ip6tables
  chains `OTBR_FORWARD_INGRESS/EGRESS`, and for NAT64 the mangle mark (`0x1001`) plus
  nat MASQUERADE plus the `OTBR_FORWARD_NAT64` chain.
- Toggles live in `/etc/default/otbr-agent`: `OTBR_FIREWALL`, `OTBR_NAT64`,
  `OTBR_TREL` (**all default to 1**). `OTBR_NAT64` reaches both the firewall rules
  and `otbr-agent-configure.sh`; `OTBR_FIREWALL` only gates the firewall rules.
- Since v2026.10.0 upstream can own these rules in-process instead
  (`-DOTBR_NFTABLES=ON`) and writes `/usr/share/otbr/nftables-backend` to say so.
  We build with it **OFF** (the marker contains `0`), so our script remains the
  owner. If that flag is ever turned on, the script's rules must be revisited so the
  two do not both install a filter.

---

## 5. Config files and network interfaces

- `/etc/default/otbr-agent`
  - `OTBR_AGENT_OPTS`: `-I wpan0 -B wlan0 -d 5 --rest-listen-address 0.0.0.0
    --rest-listen-port 8081 spinel+hdlc+uart:///dev/ttyAML6?uart-baudrate=115200 trel://wlan0`
  - `OTBR_THREAD_IF=wpan0`, `OTBR_BACKBONE_IF=wlan0`, `OTBR_FIREWALL=1`, `OTBR_NAT64=1`,
    `OTBR_TREL=1`
  - **About the interfaces**: `-I wpan0` is the Thread-side virtual interface;
    `-B <backbone>` is the **uplink/LAN interface** (the Backbone Router uses it to
    join Thread to the existing IPv6 LAN, for multicast forwarding and TREL). This
    device only has wifi, so backbone = **wlan0**. When changing interfaces, keep
    `-I`/`-B`/`trel://` in `OTBR_AGENT_OPTS` consistent with
    `OTBR_THREAD_IF`/`OTBR_BACKBONE_IF`.
- `/etc/default/otbr-web`: `OTBR_WEB_OPTS="-I wpan0 -p 8080 -a 0.0.0.0"` -- the Web
  GUI is on port **8080** (avoiding 80); the REST API is on **8081** (served by
  otbr-agent).
- Boot-time system configuration is written by `DEBIAN/postinst`: `sysctl` (IPv6
  forwarding, `wlan0` accept_ra, `optmem_max`), appending `88 openthread` to
  `/etc/iproute2/rt_tables`, and `modprobe` of
  `ip6table_filter`/`ip6_tables`/`xt_set`.

---

## 6. Install / upgrade / uninstall behaviour

- **preinst**: stop the hubv3 master switch first (which stops the agent -> teardown,
  and web), then stop web/agent individually as a fallback; clean up leftovers from
  the old mDNSResponder setup (`mdnsd`, `libdns_sd`, `libnss_mdns`, old init.d, ...).
- **postinst (configure)**: write sysctl/rt_tables/modprobe -> `disable` any
  standalone autostart of `otbr-agent`/`otbr-web` left over from older versions ->
  `enable` only the hubv3 master -> start hubv3; then poll
  `http://localhost:8081/node` and, once ready, call `otbr_database` to write the
  Thread information into the HA config (stopping HA first and restarting it
  afterwards if HA is running).
  - `otbr_database` creates the active dataset when there is none
    (`dataset init new` -> `dataset commit active` -> `ifconfig up` ->
    `thread start`). If it fails, postinst prints a `[WARN]` instead of swallowing
    the error: without it Thread stays `disabled` with no dataset.
  - **Backup/restore flow**: if `/mnt/R3Backup` is found to have `.enable-restore`
    and `setting_*.tar.gz` exists, auto-configuration is skipped
    (`SKIP_AUTO_CONFIG=true`) and left to the restore flow.
- **prerm (remove/purge)**: stop the master and services, fall back to
  `otbr-firewall.sh teardown`, remove the drop-ins, remove the `rt_tables`/`sysctl`
  entries, and delete `/var/lib/thread`.
- **Upgrade path**: on a dpkg upgrade, `prerm upgrade` does not match remove/purge, so
  **`/var/lib/thread` (the Thread network credentials) is preserved across
  upgrades**; firewall cleanup happens because preinst stops the services, which
  triggers `ExecStopPost`, so it is naturally clean and needs no separate upgrade
  handling in prerm.

---

## 7. Notes and known pitfalls (please read)

1. **`Requires=dbus.socket` is cleared by a drop-in**: the unit template generated
   upstream hardcodes a hard dependency on dbus, but we build with `-DOTBR_DBUS=OFF`.
   `otbr-agent.service.d/firewall.conf` resets it with an empty `Requires=` so that
   devices without dbus can still start. (bootstrap does install dbus, but that is
   build-host behaviour only.)
2. **Upgrade leftovers**: the old postinst used to `enable otbr-agent/otbr-web`. The
   new model enables only the master, so postinst `disable`s those two first to clear
   the stale `WantedBy` symlinks; otherwise they would start at boot bypassing the
   master switch.
3. **`otbr_database` must not hardcode HA's interpreter**: its shebang is
   `#!/usr/bin/env python3`. It used to be `#!/srv/homeassistant/bin/python3`, which
   meant that on a machine where hacore was not installed the interpreter did not
   exist, the script failed with "cannot execute: required file not found", the
   dataset was never created, and Thread came up `disabled` on first boot. The script
   uses the standard library only and runs under both the system python3 (3.11) and
   HA's (3.14).
3a. **`otbr_database` creates HA's `.storage` directory if it is missing**: both
   writers target `/var/lib/homeassistant/homeassistant/.storage/`, and that
   directory belongs to Home Assistant — it only exists once HA has actually run.
   `thread.datasets` is ours to create, so `update_thread_database()` now does
   `os.makedirs(HA_STORAGE_DIR, exist_ok=True)` before writing. Before this,
   installing otbr-agent without hacore (or before HA's first start) failed with
   `FileNotFoundError`, Thread stayed disabled, and nothing was reported. The failure
   was invisible because `main()` swallowed every exception and the script always
   exited 0, so postinst's `if ! /usr/lib/thirdreality/otbr_database` warning could
   never fire. `main()` now returns an exit code and the script ends with
   `sys.exit(asyncio.run(main()))`, so that warning is real.
   `core.config_entries` is still only patched when it already exists — creating it
   would fabricate an empty HA config store and hide the fact that HA never ran.
4. **The firewall can only really be verified on hardware**:
   `otbr-firewall.sh setup` genuinely writes ip6tables/ipset/NAT64 and needs `wpan0`
   to exist. On a machine with no Thread chip only `teardown` can be verified (a safe
   no-op). Once on the device, the suggested checks are:
   - `systemctl enable --now hubv3-otbr-agent` -> `ip6tables -L OTBR_FORWARD_INGRESS`
     has rules and `ipset list -n` shows `otbr-ingress-*`;
   - `restart otbr-agent` repeatedly and confirm the rules **do not accumulate**;
   - `systemctl disable --now hubv3-otbr-agent` -> the chains and ipsets are cleared
     and both agent and web stop.
5. **Submodules**: `build.sh` uses `git submodule update --init` (not `--recursive`),
   which compiles fine for the current version; if upstream later splits out a
   submodule that needs recursion, switch to `--recursive` when the build reports
   missing files.
6. **Serial port**: `spinel+hdlc+uart:///dev/ttyAML6@115200` is this hardware's RCP
   serial port and must change with the hardware.
7. **Latent issue (known, not addressed yet)**: `build.sh` takes its working
   directory from `current_dir=$(pwd)`, so `output/`, `staging/` and `ot-br-posix/`
   all follow **the caller's current directory** rather than the script's location.
   You must therefore `cd` into this package's directory before running
   `./build.sh`; running `bash /path/to/build.sh` from elsewhere clones the source
   into whatever the working directory was and creates staging there too. The
   `thirdreality-matter2mqtt/build.sh` in the same repo already avoids this with
   `$(cd "$(dirname "$(readlink -f "$0")")" && pwd)`; this package should be brought
   in line.

---

## 8. File list

| Path | Description |
|------|-------------|
| `build.sh` | Build/packaging script (clone -> bootstrap -> cmake -> `DESTDIR=staging/ ninja install` -> collect -> dpkg-deb) |
| `staging/` | Landing directory for `ninja install` (gitignored). Packaged content is collected only from here |
| `openthread-core-ha-config-posix.h` | OpenThread compile-time config header (downloaded automatically on first build) |
| `DEBIAN/{preinst,postinst,prerm,control}` | Maintainer scripts and package metadata |
| `prebuild/otbr-firewall.sh` | Firewall/NAT64 build and teardown script (setup/teardown) |
| `prebuild/otbr-agent` | `/etc/default/otbr-agent`: agent options + firewall toggles + interfaces |
| `prebuild/otbr-web` | `/etc/default/otbr-web`: web GUI options |
| `prebuild/hubv3-otbr-agent.{service,sh}` | The master-switch oneshot (`supervisor thread enabled` + starting the agent) |
| `prebuild/otbr-agent-init.sh` | RCP GPIO reset, otbr-agent's first `ExecStartPre` |
| `prebuild/otbr-agent-configure.sh` | Enables TREL/NAT64/upstream DNS after agent start (`ExecStartPost`); see section 3a |
| `prebuild/otbr_database` | Tool that writes the Thread information into the HA config |
