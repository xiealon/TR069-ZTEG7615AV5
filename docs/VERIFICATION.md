# 实测记录（2026-12-27）

测试设备：ZTE G7615AV5（ZX279133），ImmortalWrt 25.12-SNAPSHOT，内核 7.3.10。
测试环境：湖南移动 GPON 光线路（PON O5），真实中国移动 RMS；另外用路由器本机的 mock ACS（`127.0.0.1:18080`，uhttpd+CGI）做过端到端 SetParameterValues 测试。

## 1. 真实 RMS（CWMP 1.0）

`easycwmp.@local[0].cwmp_version='1.0'` 时：

```
send Inform
receive InformResponse from the ACS
send RPC ACS GetRPCMethods
receive GetRPCMethodsResponse from the ACS
send empty message to the ACS
receive empty message from the ACS
end session success
```

- ACS 侧 HTTP 认证：`Digest`。
- ACS 反向 Connection Request：TCP `58000`，Digest 认证成功；触发后新会话也成功。
- ACS 的 `SetParameterValues` 下发 `DeviceInfo.X_CMCC_TeleComAccount.Password` 时正确返回 `SetParameterValuesResponse`。
- 观测到的 ACS 操作：只有这个超管密码 vendor 参数，没有下发 WAN/IPTV/语音业务配置。

## 2. CWMP 命名空间切换

在 LuCI 把 `CWMP 协议版本` 切换后重启 easycwmpd：

| cwmp_version | 实际发送的 `xmlns:cwmp` | 湖南移动 RMS 响应 |
| :--- | :--- | :--- |
| `1.0` | `urn:dslforum-org:cwmp-1-0` | 正常 InformResponse，会话成功 |
| `1.2` | `urn:dslforum-org:cwmp-1-2` | HTTP 200 空响应，`sending Inform failed` |
| `1.1` | `urn:dslforum-org:cwmp-1-1` | 未在真实 ACS 上单独测（走同一替换逻辑） |

`1.2` 的日志中实际 XML 为 `urn:dslforum-org:cwmp-1-2`，随后收到空响应；切回 `1.0` 恢复成功，证明切换代码生效。

## 3. mock ACS 下发 WAN PPPoE

用 mock ACS 在标准 CWMP 会话中下发：

```
InternetGatewayDevice.WANDevice.1.WANConnectionDevice.2.WANPPPConnection.1.Username = <测试用户名>
InternetGatewayDevice.WANDevice.1.WANConnectionDevice.2.WANPPPConnection.1.Password = <测试密码>
```

设备日志：`received SetParameterValues method from the ACS` → `external: execute set value ...` → `send SetParameterValuesResponse to the ACS` → `end session success`。

随后读取设备 UCI：

```
network.wan.username = <测试用户名>
network.wan.password = <测试密码>
```

并触发 pppd 重拨（新密码错误时 `CHAP authentication failed: RD103`）。

另外做了一次分阶段的观察测试：先下发错误密码 → 约 2 分钟后下发回正确密码 → `CHAP authentication succeeded` 并重新取得 PPPoE IPv4。测试后均恢复真实 ACS URL 和真实宽带凭据。

## 4. 状态页面 / ubus

修复了 LuCI 页面 ACL 与 `serviceRunning()` 的解包问题。页面正确显示：

- 接口：已连接
- TR069 IP：`pon.38` 的 DHCP 地址
- easycwmpd：运行中（UID3000）

`TR069 DNS: -` 属正常现象：`peerdns=0` 时 netifd 把 DNS 放在 `inactive.dns-server`，实际解析值在 `/var/run/zte-tr069/lease.env`。

## 未验证 / 注意

- 只在湖南移动的 ZTE G7615AV5 环境验证过，不保证其他省份/运营商的 ACS 参数可直接套用。
- 未在真实运营商 ACS 上验证 IPTV/Voice/WAN 业务下发；mock ACS 已验证 WAN PPPoE username/password 可写入 `network.wan` 并重拨。
- `auto_apply=1` 的自动应用路径未在真实 ACS 上验证；默认保持 `0`。
- 其他运营商可能要求不同的 `cwmp_version`、VLAN、ACS 凭据/域名、PON 认证/设备身份等。