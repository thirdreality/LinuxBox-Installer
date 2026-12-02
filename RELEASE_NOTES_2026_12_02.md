# LinuxBox Release Notes — 2026-12-02

ThirdReality LinuxBox (hubv3) 智能家居网关发布说明。

> 本次 2 个 deb 包有变更：`thirdreality-hacore`（含 matter-server）与
> `thirdreality-zigbee-mqtt`。其余包沿用原 release，未变更。
> 历史变更请参见 `RELEASE_NOTES_2026_11_03.md` 及更早文档。

---

## ⚠️ 重要提示

- **Home Assistant Core 2026.10.4 → 2026.11.3**，frontend 随之升级到
  **20261028.8**。HA 2026.11.3 要求 **Python >= 3.14.2**，`thirdreality-python3`
  3.14.6 满足。
- **matter-server（matter.js）1.5.5 → 1.6.1**，底层 matter.js 升到 **0.18.1**。
  与 HA 官方 app `app-matter-server` 当前使用的版本一致。
- **zigbee2mqtt 2.11.0 → 2.14.3**，zigbee-herdsman 10.0.8 → 11.2.1。
- **修复 zigbee2mqtt 在 hacore 共存模式下不生成配置文件的问题**，详见第三节。
- **修复 zigbee2mqtt 的 pnpm 软链导致全系统 `pnpm` 不可用的问题**，详见第三节。
- **修复 `sync_all_versions.py` 会破坏 build.sh 中版本宏的问题**，详见第四节。
- hacore 的 matter 版本宏从 `MATTER_*` 重命名为 `MATTERJS_*`，详见第四节。

---

## 一、本次发布的包版本

本次 release tag：**`2026.11.3`**

| 包 | 版本 | 状态 | 下载 |
|---|---|---|---|
| **thirdreality-hacore** | **2026.11.3** | 升级（← 2026.10.4） | [hacore_2026.11.3.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.11.3/hacore_2026.11.3.deb) |
| **thirdreality-zigbee-mqtt** | **2.14.3-rc** | 升级（← 2.11.0-rc） | [zigbee-mqtt_2.14.3-rc.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.11.3/zigbee-mqtt_2.14.3-rc.deb) |
| thirdreality-otbr-agent | 2026.11.0 | 未变更 | [otbr-agent_2026.11.0.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.10.4/otbr-agent_2026.11.0.deb) |
| thirdreality-matter2mqtt | 1.5.5-tr.3 | 未变更 | [matter2mqtt_1.5.5-tr.3.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.10.4/matter2mqtt_1.5.5-tr.3.deb) |
| thirdreality-hacore-config | 2025.10.0 | 未变更 | [hacore-config_2025.10.0.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2025.12.0/hacore-config_2025.10.0.deb) |
| thirdreality-python3 | 3.14.6 | 未变更 | [python3_3.14.6.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.7.4/python3_3.14.6.deb) |
| thirdreality-music-assistant | 2.9.9 | 未变更 | [music-assistant_2.9.9.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2026.7.4/music-assistant_2.9.9.deb) |
| thirdreality-flash-firmware | 1.14.01 | 未变更 | [board_firmware_1.14.01.deb](https://github.com/thirdreality/LinuxBox-Installer/releases/download/2025.11.0/board_firmware_1.14.01.deb) |

### 备注

1. **按需获取**：只有 `hacore` 与 `zigbee-mqtt` 是本次更新的内容，其余包沿用其
   发布时的 release tag，已装过的无需重新下载。
2. **`hacore` 需要 `hacore-config` 配合**，且 `hacore-config` 必须先装、
   仅支持全新安装（与上一版相同）。`hacore` 依赖 `thirdreality-python3` 3.14。
3. **Python 3.13 系列已停止更新**，最后一版见 `RELEASE_NOTES_2026_07_20.md`
   （tag `2026.2.3`）。两个系列的 deb 清单见仓库根目录 `README.md`。

### 一键下载

```bash
TAG=2026.11.3
BASE=https://github.com/thirdreality/LinuxBox-Installer/releases/download

# 本次更新的包
wget $BASE/$TAG/hacore_2026.11.3.deb
wget $BASE/$TAG/zigbee-mqtt_2.14.3-rc.deb

# 未变更的包（沿用旧 tag，按需获取）
wget $BASE/2025.12.0/hacore-config_2025.10.0.deb    # hacore 的配套配置，需与 hacore 成对
wget $BASE/2026.7.4/python3_3.14.6.deb              # hacore 的运行时依赖
wget $BASE/2026.10.4/otbr-agent_2026.11.0.deb       # Thread 边界路由器
wget $BASE/2026.7.4/music-assistant_2.9.9.deb       # 音乐播放（可选）
wget $BASE/2026.10.4/matter2mqtt_1.5.5-tr.3.deb     # 可选：与 hacore 自带 matter-server 运行期互斥
wget $BASE/2025.11.0/board_firmware_1.14.01.deb     # Zigbee/Thread 协处理器固件
```

> U 盘安装时把 deb 放到 `/mnt/R3Install`（U 盘根目录的 `R3Install/`），
> `hubv3-usb-sync` 按文件名模式 `<短名>_*.deb` 自动识别并按版本比较决定是否安装。

---

## 二、thirdreality-hacore → 2026.11.3

### 依赖版本

全部取自 HA 2026.11.3 的 `package_constraints.txt`、`requirements_all.txt`
与各集成的 `manifest.json`，非估计值。

| 依赖 | 旧 | 新 |
|---|---|---|
| homeassistant | 2026.10.4 | **2026.11.3** |
| home-assistant-frontend | 20260930.5 | **20261028.8** |
| matter-server（npm） | 1.5.5 | **1.6.1** |
| matter-python-client | 1.4.0 | **1.5.5** |
| zha | 2.3.1 | **2.4.3** |
| zha-quirks | 2.3.0 | **2.4.1** |
| serialx | 1.11.0 | **1.15.1** |
| python-otbr-api | 3.0.0 | **3.1.0** |
| music-assistant-client | 1.5.1 | **1.6.0** |
| universal-silabs-flasher | 1.1.0 | **1.3.0** |
| ha-silabs-firmware-client | 0.3.0 | **0.4.0** |
| radios | 1.0.0 | **2.0.1** |
| aioesphomeapi | 46.6.0 | **46.25.0** |
| aioshelly | 13.34.1 | **14.0.1** |
| xiaomi-ble | 1.16.1 | **1.21.2** |
| PySwitchbot | 2.9.0 | **3.1.0** |
| async-upnp-client | 0.48.2 | **0.49.0** |
| aiohasupervisor | 0.6.0 | **0.8.1** |
| openai | 3.10.0 | **3.26.0** |
| infrared-protocols | 10.1.0 | **10.5.0** |
| getmac | 0.9.5 | **0.9.6** |
| home-assistant-intents | 2026.10.6 | **2026.10.27** |

新增预装：

| 依赖 | 需要它的集成 |
|---|---|
| `pygbl==1.2.0` | homeassistant_hardware（HA 2026.11.3 新增要求） |

`matter-ble-proxy` 保持 **0.7.1**：HA 2026.11.3 的 `matter/manifest.json` 明确
固定该版本，虽然 PyPI 上已有 1.6.1。客户端库跟随 HA 的 manifest，不跟随
matter.js 服务端版本。

### matter-server 1.5.5 → 1.6.1

对齐 HA 官方 app `app-matter-server`。

- 底层 matter.js 升到 **0.18.1**。Node.js 要求仍为 `>= 22.13`，系统自带的
  24.x 满足。
- 我们 `matter-server.service` 用到的命令行参数（`--storage-path`、`--port`、
  `--vendorid`、`--fabricid`、`--ble-proxy`、`--log-level`、`--log-file`）
  在 1.6.1 中均存在，**service 文件无需修改**。
- `--ble-proxy` 与 `--bluetooth-adapter` 在 1.6.1 中互斥，同时给出时以
  `--ble-proxy` 为准并打印警告。我们的 service 只用了 `--ble-proxy`，不受影响。

### 构建期工具链

`pipdeptree`、`tqdm`、`ruff` 只用于构建，不影响运行时，本次一并对齐 HA：

| 工具 | 旧 | 新 | 来源 |
|---|---|---|---|
| pipdeptree | 2.26.1 | **4.2.9** | `requirements_test.txt` |
| tqdm | 4.67.1 | **4.70.1** | `requirements_test.txt` |
| ruff | 0.12.1 | **0.17.3** | `requirements_test_pre_commit.txt` |

`stdlib-list` 已从 HA 2026.11.3 移除，本次一并删除；运行时若仍有集成需要，
HA 会自行安装。

### 首启预热验证

按两阶段流程（先构建、再手工启动 HA、然后重新打包）实测：

| 指标 | 首次构建 | 启动 HA 后重新打包 |
|---|---|---|
| venv 包数 | 221 | 224 |
| 与 `package_constraints.txt` 漂移 | 0 | **0** |

HA 启动时按需补装了 3 个包，已包含进最终 deb。零漂移说明预装列表完整覆盖了
HA 的需求，**离线设备首次启动不需要联网下载任何依赖**。

---

## 三、thirdreality-zigbee-mqtt → 2.14.3-rc

### 版本

| 组件 | 旧 | 新 |
|---|---|---|
| zigbee2mqtt | 3r_blz_2.11.0（2.11.0） | **3r_blz_2.14.3（2.14.3-blz）** |
| zigbee-herdsman | 3r_blz_10.0.8 | **3r_blz_11.2.1** |
| zigbee-herdsman-converters | 26.61.1 | **26.125.0** |
| 包版本 | 2.11.0-rc | **2.14.3-rc** |

### pnpm 要求提升到 11+

两个 fork 的 `pnpm-workspace.yaml` 都使用了 `allowBuilds` 键，pnpm 10 不认识会
直接报错。构建脚本改为安装 **pnpm 11.26.0**；pnpm 11+ 会按各仓库
`packageManager` 字段自动切换版本（herdsman 用 12.3.4，z2m 用 11.26.0）。

### 修复：pnpm 软链导致全系统 `pnpm` 不可用

`post-fix-zigbee2mqtt.sh` 此前把 `/usr/bin/pnpm` 软链到
`/usr/lib/node_modules/pnpm/bin/pnpm.cjs`。该文件权限是 `-rw-r--r--`（**没有
执行权限**），软链后所有 `pnpm` 调用都报 `Permission denied`。

修复：

- 优先软链到 `bin/pnpm.mjs`（可执行），仅在 `.cjs` 确实可执行时才回退。
- `build.sh` 的检查从 `command -v pnpm` 改为 `pnpm --version`：前者只验证文件
  存在，软链坏了也会通过。

### 修复：hacore 共存模式下不生成配置文件

`configure_zigbee2mqtt()` 此前查找 `configuration.yaml.default`，但构建脚本
只产出 `configuration_blz.yaml.default` 和 `configuration_zigate.yaml.default`，
所以该函数**从 2025-05-31 起就是死代码**，永远提前返回。

后果：hacore 共存时（主打场景）配置文件从不生成，z2m 无法启动。

修复：

- 模板改为 `configuration_blz.yaml.default`（BLZ 是默认电台），
  `configuration_zigate.yaml.default` 作为回退。
- 配置文件在**两种模式下都生成**。z2m 保持禁用时它无害，而后续切换工作模式
  （由 supervisor 完成，同时创建 HA 的 MQTT 配置条目）时能直接拿到可用配置。

### 修复：按钮设备 converter 失效

`zigbee-herdsman-converters` 26.125.0 把 `itcmdr_clicks` 从
`converters/fromZigbee` 移到了 `devices/third_reality.js` 的 `fzLocal`，
不再对外暴露。原 `button.js` 里的 `fz.itcmdr_clicks` 得到 `undefined`，导致
整个 converter 加载失败被改名 `.invalid`，**3RSB22BZ 按钮设备失效**。

修复：按上游实现内联一份 `fzLocal.itcmdr_clicks`。

### 服务启停策略（未变更，供参考）

| 场景 | 生成配置 | z2m 服务 |
|---|---|---|
| 独立安装（无 hacore） | 是 | 启用并启动 |
| hacore + 已有 MQTT 条目 | 是 | 启用并启动 |
| hacore + ZHA 或无集成 | 是 | **禁用**（Zigbee 由 ZHA 接管） |
| restore 场景 | 跳过 | 由 restore 恢复 |

MQTT 配置条目由 supervisor 在切换工作模式时创建，`post-fix` 只做检测。

### 移除 `*-dirty-id` 字段

`git describe` 只认 annotated tag。z2m 的 fork 分支没有打过 tag，只能退回到
上游的 `v1.0.0`，于是输出 `v1.0.0-710-ge02be506-dirty`；herdsman 的 tag 是
lightweight，`git describe` 看不见，输出纯哈希 `d0eecc2d`。两者含义不一致且
可读性差，本次移除。`*-commit` 字段保留，能精确定位代码版本。

---

## 四、构建工具修复

### `sync_all_versions.py` 全量解析依赖

脚本此前维护一份 49 项的手工白名单，只从 `requirements_all.txt` 提取白名单里
的包。该列表已经漂移：build.sh 安装的 15 个包不在其中，版本静默停止跟随 HA
（`aiohasupervisor`、`gazetteer-matcher`、`openai`、`infrared-protocols`、
`rf-protocols`、`getmac`、`pysmlight`、`bleak-smlight`、`pygbl`、`serialx` 等）。

`requirements_all.txt` 本身就是权威来源：build.sh 安装的 59 个依赖包全部能在
其中找到，只有主包 `homeassistant` 和 hassfest 工具例外。改为全量解析，删除
白名单。

### `sync_all_versions.py` 不再破坏版本宏

旧的正则 `pkg==([^\s]+)` 会匹配到
`matter-python-client=="$MATTERJS_PYTHON_CLIENT_VERSION"` 并把整个宏引用替换成
硬编码版本号，使宏定义变成死代码。改为只匹配以数字开头的版本号。

### `sync_all_versions.py` 其他修复

- 补上 hassfest 工具链来源（`requirements_test.txt`、`requirements_test_pre_commit.txt`）。
- 删除失效的 Dockerfile 段替换逻辑：其 pattern 查找
  `python3 -m pip install \`，而 build.sh 早已改用 `${UV_INSTALLED_COMMAND} \`，
  从未匹配成功，只会打印误导性的"已更新"。
- 解析时处理 extras（`adb-shell[async]==0.4.4`）和环境标记
  （`pkg==1.0; python_version<"3.14"`）。
- 版本已是最新时不再误报"同步失败"。
- `.gitignore` 忽略脚本写出的 `*.backup.*` 文件。

### matter 版本宏重命名

宏名仍带着 `python-matter-server` 时代的痕迹，但服务端早已迁移到 Node.js 的
matter.js。三个包（`matter-server`、`matter-python-client`、`matter-ble-proxy`）
都出自 `matter-js/matterjs-server` 仓库，因此统一改为 `MATTERJS_` 前缀：

| 旧 | 新 |
|---|---|
| `MATTER_SERVER_NPM_VERSION` | `MATTERJS_SERVER_VERSION` |
| `MATTER_PYTHON_CLIENT_VERSION` | `MATTERJS_PYTHON_CLIENT_VERSION` |
| `MATTER_BLE_PROXY_VERSION` | `MATTERJS_BLE_PROXY_VERSION` |

`sync_all_versions.py`、`README.md` 与升级流程文档同步更新。
`thirdreality-matter2mqtt` 是独立包，保留自己的宏。

同时把 `matter-python-client` / `matter-ble-proxy` 的安装改为引用宏，此前是
硬编码，改宏不生效。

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
5. **`matter2mqtt` 与 `hacore` 自带的 matter-server 运行期互斥**（同抢 5580
   端口与 BLE），二者只能启用一个。

---

## 六、已知问题

- 构建机若缺少 `ffmpeg` 二进制和 `libpcap`，HA 启动日志会出现
  `haffmpeg.core` 与 `aiodhcpwatcher` 的 ERROR。这是构建机环境问题，不影响
  包内容；真机镜像包含这两个依赖。
