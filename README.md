# TR069-ZTEG7615AV5

> **⚠ 这不是固件构建仓库，也不是可刷写固件仓库。**
>
> 本仓库只包含 ZTE G7615AV5 的 **TR-069 / CWMP（RMS）客户端包和文档**，不能单独编译或刷入设备。
> 完整固件（内核、PON、Wi-Fi、sysupgrade 镜像）的构建仓库是 **[xiealon/ZTE-G7615AV5](https://github.com/xiealon/ZTE-G7615AV5)**。
> 如需编译固件，请使用主仓库，并把本仓库 `package/zte/` 下的四个包复制到主仓库对应目录（或执行 `./install-into-openwrt.sh`）。

ZTE G7615AV5（ZX279133 / ImmortalWrt 25.12）的 **TR-069 / CWMP（RMS）客户端** 与专用管理通道 LuCI 配置包。

本仓库从主固件仓库 [xiealon/ZTE-G7615AV5](https://github.com/xiealon/ZTE-G7615AV5) 的 `package/zte/` 拆出，快照对应主仓库提交 [`ca294d0dfc`](https://github.com/xiealon/ZTE-G7615AV5/commit/ca294d0dfc)。只包含与 TR-069/RMS 相关的 4 个包和文档；固件、内核、PON 驱动等仍在主仓库。

> 本仓库**不包含**任何真实 ACS 地址、ACS/Connection Request 密码、宽带账号密码、设备 SN 或 MAC；这些值请按自己的省份/运营商在设备 LuCI 中填写。

## 包含的包

| 路径 | 作用 |
| :--- | :--- |
| `package/zte/easycwmp` | EasyCWMP 1.8.6（PIVA Software）及补丁：init 脚本、`easycwmp-wrapper`、`zte-vendor`、`zte-vendor-get`、setuid helper `zte-tr069-apply` |
| `package/zte/libmicroxml` | microxml 依赖库及 OpenWrt 打包修复 |
| `package/zte/luci-app-easycwmp` | LuCI「服务 → EasyCwmp (TR-069)」：ACS、周期性上报、设备信息、Connection Request 凭据、CWMP 协议版本 |
| `package/zte/luci-app-zte-tr069` | LuCI「网络 → TR069 管理通道」：VLAN/独立路由表/UID 隔离、udhcpc hook、vendor 参数、探测与状态页 |

## 主要特性

- **CWMP 版本可选**：`easycwmp.@local[0].cwmp_version` = `1.0` / `1.1` / `1.2`，默认 `1.0`；可在 LuCI「服务 → EasyCwmp」下拉切换。湖南移动 RMS 实测只接受 `1.0`，`1.1/1.2` 会返回 HTTP 200 空响应。
- **专用 TR-069 网络通道**：VLAN 子接口 → `pon.38`，独立路由表 109，`ip rule uidrange 3000` 把 easycwmpd 流量锁进该表，独立防火墙区域。
- **受限写入白名单**：`WANDevice.1.*`、`WANCommonInterfaceConfig.*`、`Services.VoiceService.*`、路径含 IPTV/IGMP/VoIP 的参数，以及 `tr069.*` 中 `recv=1` 的 vendor 参数；其它 Set 返回 Fault 9008。
- **拒绝危险 RPC**：Download、Upload、Reboot、FactoryReset 返回 Fault 9001。
- **WAN PPPoE 下发**：ACS 可 Set `...WANPPPConnection.1.Username/Password`，经 `/usr/sbin/zte-tr069-apply --wan ...` 写入 `network.wan` 对应字段并触发重拨；helper 是 setuid root，但只接受 `username` / `password` 字段。
- **厂商私有参数**：`tr069.cmcc_adminpass` 可接收/上报 `DeviceInfo.X_CMCC_TeleComAccount.Password`；默认关闭，需要时在「TR069 管理通道 → 厂商私有参数」启用接收/发送。
- **安全默认**：`tr069.main.auto_apply='0'`——ACS 下发的 ManagementServer 标准参数不会自动生效；如要自动应用需显式开启。

## 安装到 ImmortalWrt 源码

```sh
# 在固件源码根目录执行（假设本仓库也已克隆）
cp -a package/zte/{easycwmp,libmicroxml,luci-app-easycwmp,luci-app-zte-tr069} /path/to/immortalwrt/package/zte/

# 在 .config 中启用
# CONFIG_PACKAGE_libmicroxml=y
# CONFIG_PACKAGE_easycwmp=y
# CONFIG_PACKAGE_luci-app-easycwmp=y
# CONFIG_PACKAGE_luci-app-zte-tr069=y

make defconfig
make -j$(nproc)
```

也可以从本仓库根目录执行 `./install-into-openwrt.sh /path/to/immortalwrt`（只复制目录，不修改 `.config`）。

## 配置（LuCI）

1. 进入「服务 → EasyCwmp (TR-069) → 基本设置」
   - 启用服务、接口 `pon.38`（应用通道后自动设置）、本地监听端口 `58000`
   - **连接请求用户名/密码**：ACS 反向连设备时 HTTP Digest 用的凭据，不是 ACS 认证账号
   - 认证方式选 `Digest`
   - **CWMP 协议版本**：湖南移动选 `1.0`
2. 在「ACS 服务器」填 ACS 地址、用户名、密码、周期上报；`禁用 HTTP Expect: 100-continue` 建议开启
3. 进入「网络 → TR069 管理通道」填写 VLAN、独立路由表、operating code、MAC 覆盖（如需）和 ACS 域名
   - 湖南移动实测：VLAN `38`、`wan_dev=auto`、`ip4table=109`、`cwmp_uid=3000`、`metric=109`、`auto_apply=0`
4. 点击「保存并应用」/「应用通道配置」，或执行 `/usr/sbin/zte-tr069-ctl apply`
5. 验证：
   - `ubus call network.interface status '{"interface":"tr069_wan"}'` → `up:true`
   - `ubus call service list '{"name":"easycwmpd"}'` → `running:true`
   - `logread | grep easycwmpd | tail` → `end session success`

更详细的 UCI 字段和实测记录见 [`docs/UCI.md`](docs/UCI.md) 与 [`docs/VERIFICATION.md`](docs/VERIFICATION.md)。

## 说明

- `luci-app-zte-tr069` 当前菜单指向视图 `zte-tr069/main2.js`（`main.js` 是旧名保留副本；`main2` 用于绕过 LuCI 浏览器缓存）。
- ACS 域名由 udhcpc hook 解析后写回 IP 是设计行为；当 PPPoE 主默认路由存在时，浏览器/root 下的 DNS 查询可能不走 TR069 通道，此时把 `easycwmp.@acs[0].url` 直接设为 ACS 的固定 IP 更稳。
- 本仓库是移植/魔改版，不是 easycwmp 官方发行版。上游问题请参考 [pivasoftware/easycwmp](https://github.com/pivasoftware/easycwmp)。

## 来源与许可

- `easycwmp`、`libmicroxml`：PIVA Software 上游 + OpenWrt 打包；部分 LuCI/通道文件取自 [sy1989/zte-packages](https://github.com/sy1989/zte-packages) 后在 G7615AV5 上修改。
- 各包许可证不同，见 [`LICENSES.md`](LICENSES.md) 和 `licenses/`。