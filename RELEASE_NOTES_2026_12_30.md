# LinuxBox Release Notes — 2026-12-30

ThirdReality LinuxBox (hubv3) 智能家居网关发布说明。

> 本次 3 个 deb 包有变更：`thirdreality-hacore`（含内置 npm matter-server）、
> `thirdreality-otbr-agent`、`thirdreality-matter2mqtt`。其余包沿用原 release，未变更。
> 上一版仓库存档为 `2026.12.2`（见 `RELEASE_NOTES_2026_12_17.md`），未单独发布；
> 本次以 `2026.12.4` 一并发布。

---

## ⚠️ 重要提示

- **Home Assistant Core 2026.11.3 → 2026.12.4**：包含 2026.12.2 的安全 hotfix
  （orjson → `meteorjson`）。frontend 升到 **20261125.7**，`aioshelly` 升到
  **14.8.1**。HA 要求 **Python >= 3.14.2**，`thirdreality-python3` 3.14.6 满足。
- **npm `matter-server` 1.6.1 → 1.6.2**（`matter-python-client` 1.6.1、
  `matter-ble-proxy` 0.7.1 不变）。hacore 的 `matter-server.service` 新增
  **`--certificates-dir .../paa-import`** 与 **`--enable-test-net-dcl`**。
- **OTBR 升到 ot-br-posix v2026.12.0**，修复 NAT64 / TREL / 上游 DNS 在
  feature-flags 构建下不生效的问题；新增 `libcjson1` 运行时依赖。
  ⚠️ 该包当前**尚未在带 Thread 电台的真机上验证**，发布前请在 hub 上确认
  service 启动、Thread 入网与 NAT64/TREL 配置。
- **`thirdreality-matter2mqtt` 升到 1.6.2-tr.3**：基于 matter.js 0.18.2，新增 MQTT
  摄像头命令、OTBR Thread dataset 自动获取、摄像头测试服务，以及 PAA 证书目录。
- **zha 保持 2.5.2**；`zigpy-blz` 跟随上游 main 更新到 `5f950ea`（dev44），新增
  `zigpy.radio` entry point 与 `DISPLAY_NAME/DESCRIPTION`，`zha.patch` 的 `blz`
  电台补丁仍在。

---

## 一、本次发布的包版本

本次 release tag：**`2026.12.4`**

| 包 | 版本 | 状态 | 下载 |
|---|---|---|---|
| **thirdreality-hacore** | **2026.12.4** | 升级（← 2026.11.3） | [hacore_2026.12.4.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.12.4/hacore_2026.12.4.deb) |
| **thirdreality-otbr-agent** | **2026.12.0** | 升级（← 2026.11.0） | [otbr-agent_2026.12.0.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.12.4/otbr-agent_2026.12.0.deb) |
| **thirdreality-matter2mqtt** | **1.6.2-tr.3** | 升级（← 1.5.5-tr.3） | [matter2mqtt_1.6.2-tr.3.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.12.4/matter2mqtt_1.6.2-tr.3.deb) |
| thirdreality-zigbee-mqtt | 2.14.3-rc | 未变更 | [zigbee-mqtt_2.14.3-rc.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.11.3/zigbee-mqtt_2.14.3-rc.deb) |
| thirdreality-hacore-config | 2025.10.0 | 未变更 | [hacore-config_2025.10.0.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2025.12.0/hacore-config_2025.10.0.deb) |
| thirdreality-python3 | 3.14.6 | 未变更 | [python3_3.14.6.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.7.4/python3_3.14.6.deb) |
| thirdreality-music-assistant | 2.9.9 | 未变更 | [music-assistant_2.9.9.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.7.4/music-assistant_2.9.9.deb) |
| thirdreality-flash-firmware | 1.14.01 | 未变更 | [board_firmware_1.14.01.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2025.11.0/board_firmware_1.14.01.deb) |

### 备注

1. **按需获取**：本次更新 `hacore` / `otbr-agent` / `matter2mqtt` 三个包，
   其余沿用其发布时的 release tag，已装过的无需重新下载。
2. **`hacore` 需要 `hacore-config` 配合**，且 `hacore-config` 必须先装、
   仅支持全新安装（与上一版相同）。`hacore` 依赖 `thirdreality-python3` 3.14。
3. **Python 3.13 系列已停止更新**，最后一版见 `RELEASE_NOTES_2026_07_20.md`
   （tag `2026.2.3`）。两个系列的 deb 清单见仓库根目录 `README.md`。

### 一键下载

```bash
TAG=2026.12.4
BASE=https://github.com/thirdreality/LinuxBox-Installer/releases/download

# 本次更新的包
wget $BASE/$TAG/hacore_2026.12.4.deb
wget $BASE/$TAG/otbr-agent_2026.12.0.deb
wget $BASE/$TAG/matter2mqtt_1.6.2-tr.3.deb

# 未变更的包（沿用旧 tag，按需获取）
wget $BASE/2025.12.0/hacore-config_2025.10.0.deb    # hacore 的配套配置，需与 hacore 成对
wget $BASE/2026.7.4/python3_3.14.6.deb              # hacore 的运行时依赖
wget $BASE/2026.7.4/music-assistant_2.9.9.deb       # 音乐播放（可选）
wget $BASE/2025.11.0/board_firmware_1.14.01.deb     # Zigbee/Thread 协处理器固件
wget $BASE/2026.11.3/zigbee-mqtt_2.14.3-rc.deb      # zigbee2mqtt（可选，与 ZHA 二选一）
```

> U 盘安装时把 deb 放到 `/mnt/R3Install`（U 盘根目录的 `R3Install/`），
> `hubv3-usb-sync` 按文件名模式 `<短名>_*.deb` 自动识别并按版本比较决定是否安装。

---

## 二、thirdreality-hacore → 2026.12.4

2026.12.2 的安全 hotfix 内容（orjson → `meteorjson`）见
`RELEASE_NOTES_2026_12_17.md`；以下为相对 2026.12.2 的增量。

### 依赖版本

全部取自 HA 2026.12.4 的 `package_constraints.txt`、`requirements_all.txt`
与各集成的 `manifest.json`，非估计值。

| 依赖 | 旧（2026.12.2） | 新（2026.12.4） |
|---|---|---|
| homeassistant | 2026.12.2 | **2026.12.4** |
| home-assistant-frontend | 20261125.5 | **20261125.7** |
| npm matter-server | 1.6.1 | **1.6.2** |
| matter-python-client | 1.6.1 | 1.6.1（未变更） |
| matter-ble-proxy | 0.7.1 | 0.7.1（未变更） |
| zha / zha-quirks | 2.5.2 / 2.5.1 | 2.5.2 / 2.5.1（未变更） |
| serialx | 1.15.1 | 1.15.1（未变更） |
| aioshelly | 14.8.0 | **14.8.1** |
| meteorjson / meteorjson-orjson | 3.13.0 / 0.1.0 | 3.13.0 / 0.1.0（未变更） |

HA 2026.12.4 的 `requirements.txt` 与 2026.12.2 完全一致；
`package_constraints.txt` 仅 `home-assistant-frontend` 一项变化。

### zigpy-blz → 5f950ea（dev44）

`thirdreality/zigpy-blz` 跟随 main 更新，新增 radio metadata：
`DISPLAY_NAME="BLZ"`、`DESCRIPTION="Bouffalo Lab Zigbee: BL702/BL704/BL706 NCP"`，
并注册 `zigpy.radio` entry point。venv 中实际安装版本
`1.dev44+unknown.g5f950eaed`。

### matter-server 1.6.2 与 PAA 证书

hacore 内置的 npm `matter-server` 从 1.6.1 升到 **1.6.2**，
`matter-server.service` 的 ExecStart 新增：

```
--certificates-dir /var/lib/homeassistant/matter_server/paa-import
--enable-test-net-dcl
```

`build.sh` 与 `postinst` 会创建 `paa-import` 目录。把厂商 PAA 证书
（`*.paa.der` / `*.paa.pem`）放到该目录后，matter-server 启动时会导入
trust store；`--enable-test-net-dcl` 同时信任 test-net DCL，便于非 DCL
内置厂商的设备通过 attestation。

### 补丁与首启预热验证

- `zha.patch`、`zigpy_cli.patch`、`zigpy_cli_asyncio.patch` 均已幂等校验在位，
  deb 内 `zha/application/const.py` 含 `zigpy_blz`。
- venv 248 个包；启动 HA 预热后 `pip list --format=freeze` 无变化，
  与 `package_constraints.txt` 零漂移；`pip check` 无冲突。
- 首启实测 zha / matter / thread / bluetooth 均正常加载；构建机仅出现已知环境
  告警（缺 `ffmpeg` / `libpcap`）。

---

## 三、thirdreality-otbr-agent → 2026.12.0

源码从 ot-br-posix **v2026.11.0**（76fb21d6）升到 **v2026.12.0**（5b0d7319，
当前 HA app beta；app stable 仍为 v2026.11.0）。

- **修复 NAT64 / TREL / 上游 DNS 不生效**：本包以 `-DOTBR_FEATURE_FLAGS=ON`、
  `-DOTBR_DBUS=OFF` 构建，上游在该组合下跳过启用 NAT64/DNS 的代码，并默认关闭
  TREL。新增 `prebuild/otbr-agent-configure.sh` 作为 `otbr-agent.service` 的
  `ExecStartPost`，执行 `trel enable` / `nat64 enable` / `dns server upstream enable`；
  由 `/etc/default/otbr-agent` 的 `OTBR_TREL` / `OTBR_NAT64` 控制（默认均开启），
  脚本始终以 0 退出，不会让 unit 进入 failed。
- **`otbr_database` 修复**：写入 HA `.storage/thread.datasets` 前先创建
  `/var/lib/homeassistant/homeassistant/.storage`，避免单独安装或先于 hacore 安装时
  因目录不存在而失败；失败时现在会返回非 0，postinst 的告警能正常触发。
- **依赖变化**：新增 `libcjson1`（动态链接系统 libcjson；2026.11.0 使用内置静态副本）。
- **打包变化**：上游 v2026.12.0 移除了 macOS-only 的 `pf-backend` 安装，
  `STAGED_FILES` 同步删除该项。

> ⚠️ 该版本在提交时**尚未在带 Thread 电台的真机上验证**，只做了静态检查
> （包布局、ldd、Depends、用 fake `ot-ctl` 跑脚本逻辑）。发布前请务必在 hub 上
> 验证：service 启动、`otbr-agent-configure.sh` 配置生效、防火墙规则、Thread 入网。

---

## 四、thirdreality-matter2mqtt → 1.6.2-tr.3

独立运行的 Matter → MQTT 网关（不依赖 Home Assistant），基于 ThirdReality
matterjs-server 分叉（matter-server 1.6.2 / matter.js 0.18.2）。

- **1.6.2-tr.1**：合入上游 matter.js server 1.6.2（matter.js 0.18.2），
  含 BLE proxy 与摄像头相关更新。
- **1.6.2-tr.2**：mqtt-bridge 新增摄像头 MQTT 命令（实时预览 / 快照）；
  从 OTBR REST 引导 Thread dataset 并记录进度；修复摄像头命令正则空值崩溃。
- **1.6.2-tr.3**：
  - 新增按需启动的 **摄像头测试服务** `matter-camera-test`：`/opt/matter2mqtt/camera-test`、
    `/usr/bin/matter-camera-test`、`matter-camera-test.service`；访问码在首次启动时
    生成到 `/var/lib/matter-camera-test/access.env`，打包时不会内置访问码。
  - 升级时退休旧的原型 unit（仅哈希匹配时）。
- **本次新增**：网关 ExecStart 增加
  `--certificates-dir /var/lib/matter2mqtt/paa-import`（保留原有
  `--enable-test-net-dcl`），postinst 创建该目录。
- BLE 配网仍由 `matter-ble-proxy` 0.7.1 提供（fresh-advertisement / pause-scan
  补丁已校验，MTU 补丁保持不应用）。

> `matter2mqtt` 与 hacore 自带的 npm `matter-server` **运行期互斥**
> （同抢 5580 端口与 BLE），二者只能启用一个。

---

## 五、升级注意事项

1. **`hacore-config` 只支持全新安装**，不能升级。已有设备升级 `hacore` 时
   不要重装 `hacore-config`。
2. **`hacore` 升级会保留用户配置**：`preinst` 备份
   `configuration.yaml`、`zha.conf`、`.storage`、`chip.json` 到
   `/var/lib/homeassistant/hacore-backup-<时间戳>`，`postinst` 区分全新安装与
   升级，升级时不覆盖用户配置。
3. **`zigbee-mqtt` 升级不覆盖已有配置**：`post-fix` 只在
   `configuration.yaml` 不存在时才从模板生成。
4. **ZHA 与 zigbee2mqtt 只能启用一个**：两者都占用 Zigbee 电台。切换由
   supervisor 完成。
5. **`matter2mqtt` 与 `hacore` 自带的 matter-server 运行期互斥**（同抢
   5580 端口与 BLE），二者只能启用一个。
6. **PAA 证书**：需要导入厂商 PAA 证书时，把证书放到对应 `paa-import` 目录
   （hacore：`/var/lib/homeassistant/matter_server/paa-import`；
   `matter2mqtt`：`/var/lib/matter2mqtt/paa-import`）后重启服务。

---

## 六、已知问题

- 构建机若缺少 `ffmpeg` 二进制和 `libpcap`，HA 启动日志会出现
  `haffmpeg.core` 与 `aiodhcpwatcher` 的 ERROR。这是构建机环境问题，不影响
  包内容；真机镜像包含这两个依赖。
- **otbr-agent 2026.12.0 尚未真机验证**（见第三节），发布/量产前需补验证。
- 摄像头测试服务为按需诊断工具，默认不随开机启动；演示或测试完成后应手动停止
  `matter-camera-test.service`。
