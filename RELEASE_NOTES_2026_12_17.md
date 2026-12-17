# LinuxBox Release Notes — 2026-12-17

ThirdReality LinuxBox (hubv3) 智能家居网关发布说明。

> 本次 1 个 deb 包有变更：`thirdreality-hacore`（含 matter-server）。
> 其余包沿用原 release，未变更。历史变更请参见 `RELEASE_NOTES_2026_12_02.md`
> 及更早文档。

---

## ⚠️ 重要提示

- **Home Assistant Core 2026.11.3 → 2026.12.2**（安全 hotfix），frontend 随之升级到
  **20261125.5**。HA 2026.12.2 要求 **Python >= 3.14.2**，`thirdreality-python3`
  3.14.6 满足。
- **2026-12-10 Trail of Bits 披露 orjson 严重漏洞**：2026.12.2 用 Trail of Bits 的修复
  fork **`meteorjson`** 替换 orjson（依赖 `meteorjson==3.13.0` +
  `meteorjson-orjson==0.1.0`，通过 `.pth` import shim 让 `import orjson` 透明解析到
  `meteorjson`）。Nabu Casa 对 ≤2026.12.1 关闭的 Link 远程访问在 2026.12.2 恢复。
- **matter-python-client 1.5.5 → 1.6.1**；`matter-ble-proxy` 保持 **0.7.1**；
  npm `matter-server` 保持 **1.6.1**（`@matter/main` 0.18.1），`matter-server.service`
  不变并保留 `--ble-proxy`。
- **zha 2.4.3 → 2.5.2**（zigpy 2.4.1 → 2.5.2），需保证 `zha.patch` 的 `blz` 电台补丁
  仍在（本次已校验）。

---

## 一、本次发布的包版本

本次 release tag：**`2026.12.2`**

| 包 | 版本 | 状态 | 下载 |
|---|---|---|---|
| **thirdreality-hacore** | **2026.12.2** | 升级（← 2026.11.3） | [hacore_2026.12.2.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.12.2/hacore_2026.12.2.deb) |
| thirdreality-zigbee-mqtt | 2.14.3-rc | 未变更 | [zigbee-mqtt_2.14.3-rc.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.11.3/zigbee-mqtt_2.14.3-rc.deb) |
| thirdreality-otbr-agent | 2026.11.0 | 未变更 | [otbr-agent_2026.11.0.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.10.4/otbr-agent_2026.11.0.deb) |
| thirdreality-matter2mqtt | 1.5.5-tr.3 | 未变更 | [matter2mqtt_1.5.5-tr.3.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.10.4/matter2mqtt_1.5.5-tr.3.deb) |
| thirdreality-hacore-config | 2025.10.0 | 未变更 | [hacore-config_2025.10.0.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2025.12.0/hacore-config_2025.10.0.deb) |
| thirdreality-python3 | 3.14.6 | 未变更 | [python3_3.14.6.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.7.4/python3_3.14.6.deb) |
| thirdreality-music-assistant | 2.9.9 | 未变更 | [music-assistant_2.9.9.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.7.4/music-assistant_2.9.9.deb) |
| thirdreality-flash-firmware | 1.14.01 | 未变更 | [board_firmware_1.14.01.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2025.11.0/board_firmware_1.14.01.deb) |

### 备注

1. **按需获取**：只有 `hacore` 是本次更新的内容，其余包沿用其发布时的 release tag，
   已装过的无需重新下载。
2. **`hacore` 需要 `hacore-config` 配合**，且 `hacore-config` 必须先装、
   仅支持全新安装（与上一版相同）。`hacore` 依赖 `thirdreality-python3` 3.14。
3. **Python 3.13 系列已停止更新**，最后一版见 `RELEASE_NOTES_2026_07_20.md`
   （tag `2026.2.3`）。两个系列的 deb 清单见仓库根目录 `README.md`。

### 一键下载

```bash
TAG=2026.12.2
BASE=https://github.com/thirdreality/LinuxBox-Installer/releases/download

# 本次更新的包
wget $BASE/$TAG/hacore_2026.12.2.deb

# 未变更的包（沿用旧 tag，按需获取）
wget $BASE/2025.12.0/hacore-config_2025.10.0.deb    # hacore 的配套配置，需与 hacore 成对
wget $BASE/2026.7.4/python3_3.14.6.deb              # hacore 的运行时依赖
wget $BASE/2026.10.4/otbr-agent_2026.11.0.deb       # Thread 边界路由器
wget $BASE/2026.7.4/music-assistant_2.9.9.deb       # 音乐播放（可选）
wget $BASE/2026.10.4/matter2mqtt_1.5.5-tr.3.deb     # 可选：与 hacore 自带 matter-server 运行期互斥
wget $BASE/2025.11.0/board_firmware_1.14.01.deb     # Zigbee/Thread 协处理器固件
wget $BASE/2026.11.3/zigbee-mqtt_2.14.3-rc.deb      # zigbee2mqtt（可选，与 ZHA 二选一）
```

> U 盘安装时把 deb 放到 `/mnt/R3Install`（U 盘根目录的 `R3Install/`），
> `hubv3-usb-sync` 按文件名模式 `<短名>_*.deb` 自动识别并按版本比较决定是否安装。

---

## 二、thirdreality-hacore → 2026.12.2

### 依赖版本

全部取自 HA 2026.12.2 的 `package_constraints.txt`、`requirements_all.txt`
与各集成的 `manifest.json`，非估计值。

| 依赖 | 旧 | 新 |
|---|---|---|
| homeassistant | 2026.11.3 | **2026.12.2** |
| home-assistant-frontend | 20261028.8 | **20261125.5** |
| matter-server（npm） | 1.6.1 | 1.6.1（未变更） |
| matter-python-client | 1.5.5 | **1.6.1** |
| matter-ble-proxy | 0.7.1 | 0.7.1（未变更） |
| zha | 2.4.3 | **2.5.2** |
| zha-quirks | 2.4.1 | **2.5.1** |
| zigpy | 2.4.1 | **2.5.2** |
| zigpy-znp | 1.1.1 | **1.1.2** |
| zigpy-deconz | 1.1.1 | **1.1.2** |
| zigpy-ziggurat | 1.2.1 | **1.3.0** |
| bellows | 1.2.1 | **1.3.0** |
| serialx | 1.15.1 | 1.15.1（未变更） |
| python-otbr-api | 3.1.0 | 3.1.0（未变更） |
| music-assistant-client | 1.6.0 | **1.8.1** |
| universal-silabs-flasher | 1.3.0 | 1.3.0（未变更） |
| ha-silabs-firmware-client | 0.4.0 | 0.4.0（未变更） |
| radios | 2.0.1 | 2.0.1（未变更） |
| aioesphomeapi | 46.25.0 | **46.30.0** |
| aioshelly | 14.0.1 | **14.8.0** |
| xiaomi-ble | 1.21.2 | 1.21.2（未变更） |
| PySwitchbot | 3.1.0 | **3.8.4** |
| async-upnp-client | 0.49.0 | 0.49.0（未变更） |
| aiohasupervisor | 0.8.1 | **0.11.0** |
| openai | 3.26.0 | 3.26.0（未变更） |
| infrared-protocols | 10.5.0 | **10.9.0** |
| pysmlight | 0.5.3 | **0.6.3** |
| hassil | 3.12.1 | **3.13.1** |
| home-assistant-intents | 2026.10.27 | **2026.12.1** |
| av | 19.0.0 | **19.0.2** |
| dbus-fast | 5.0.22 | **5.2.0** |
| habluetooth | 7.1.2 | **7.2.1** |

新增预装（随 HA 2026.12.2 核心依赖带入）：

| 依赖 | 说明 |
|---|---|
| `meteorjson==3.13.0` | orjson 的安全修复 fork |
| `meteorjson-orjson==0.1.0` | `import orjson` → `meteorjson` 的兼容 shim |
| `uv==0.13.8` | HA 核心依赖 |
| `SQLAlchemy==2.1.9`、`hass-nabucasa==2.9.1` 等 | HA 核心依赖升级 |

### security：orjson → meteorjson

HA 2026.12.2 的安全 hotfix。`requirements.txt` 同时固定 `meteorjson==3.13.0`、
`meteorjson-orjson==0.1.0` 与 `orjson==3.13.0`；`meteorjson-orjson` 通过
`meteorjson_orjson_startup.pth` 注入 import finder，使所有 `import orjson`
透明解析到 `meteorjson`。已实测：

```text
$ /srv/homeassistant/bin/python3 -c "import orjson; print(orjson.__file__)"
/srv/homeassistant/lib/python3.14/site-packages/meteorjson/__init__.py
```

`orjson.loads()` 工作正常。预装列表与 `package_constraints.txt` 均包含这两个包，
离线设备首次启动无需联网补装。

### matter-server 保持 1.6.1

npm `matter-server` 最新版仍为 **1.6.1**（`@matter/main` 0.18.1），与
`MATTERJS_SERVER_VERSION` 一致，本次无需重装。客户端库
`matter-python-client` 跟随 HA 2026.12.2 的 matter manifest 升到 **1.6.1**，
`matter-ble-proxy` 保持 **0.7.1**。

### 构建期工具链

`pipdeptree`、`tqdm`、`ruff` 只用于构建，不影响运行时，本次一并对齐 HA：

| 工具 | 旧 | 新 | 来源 |
|---|---|---|---|
| pipdeptree | 4.2.9 | **4.2.15** | `requirements_test.txt` |
| tqdm | 4.70.1 | 4.70.1（未变更） | `requirements_test.txt` |
| ruff | 0.17.3 | **0.17.5** | `requirements_test_pre_commit.txt` |

### sync_all_versions.py 后的手动复核

`sync_all_versions.py --version 2026.12.2` 更新了 62 处版本 pin 和
`prebuild/DEBIAN/control` 的 Version。脚本不替换
`matter-python-client=="$MATTERJS_PYTHON_CLIENT_VERSION"` 这类宏引用，已手动将
`MATTERJS_PYTHON_CLIENT_VERSION` 从 `1.5.5` 更新为 `1.6.1`（`matter-ble-proxy` 宏
仍为 `0.7.1`，未变）。

### 补丁与首启预热验证

- `zha.patch` 在 zha 2.5.2 上重新幂等应用成功，deb 内 `zha/application/const.py`
  含 `zigpy_blz`；`zigpy_cli.patch`、`zigpy_cli_asyncio.patch` 仍已应用。
- 两阶段流程实测：venv 236 个包；启动 HA 预热后 `pip list --format=freeze`
  无变化（236 → 236），与 `package_constraints.txt` 零漂移；`pip check`
  `No broken requirements found`。
- 构建机仅出现已知环境告警（缺 `ffmpeg` / `libpcap`），不影响 deb 内容。

---

## 三、升级注意事项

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
5. **`matter2mqtt` 与 `hacore` 自带的 matter-server 运行期互斥**（同抢 5580
   端口与 BLE），二者只能启用一个。

---

## 四、已知问题

- 构建机若缺少 `ffmpeg` 二进制和 `libpcap`，HA 启动日志会出现
  `haffmpeg.core` 与 `aiodhcpwatcher` 的 ERROR。这是构建机环境问题，不影响
  包内容；真机镜像包含这两个依赖。
