# UCI 字段速查

以下只列 TR-069/RMS 相关字段。值仅为占位或通用默认值，不含真实凭据。

## `/etc/config/easycwmp`

```uci
config local
    option enable '1'
    option interface 'pon.38'       # 由 zte-tr069-ctl apply 写入
    option port '58000'
    option username '<ConnectionRequestUsername>'  # ACS→CPE 反向连接 Digest 用户
    option password '<ConnectionRequestPassword>'  # 不是 ACS 密码
    option authentication 'Digest'
    option logging_level '4'
    option cwmp_version '1.0'        # 1.0 / 1.1 / 1.2

config acs
    option url 'http://<acs-ip-or-domain>:<port>/<path>'
    option username '<acs-username>'
    option password '<acs-password>'
    option periodic_enable '1'
    option periodic_interval '43200'
    option http100continue_disable '1'

config device
    option manufacturer 'ZTE'
    option oui '<oui>'
    option product_class '<product-class>'
    option serial_number '<serial>'
    option hardware_version '<hw-version>'
    option software_version '<sw-version>'

config ctl 'ctl'
```

`cwmp_version` 由补丁 `900-cwmp-version-option.patch` 读取，在 `http_send_message()` 发送前原地替换 SOAP 命名空间末位数字。

## `/etc/config/tr069`

```uci
config tr069 'main'
    option enabled '1'
    option wan_dev 'auto'
    option vlan_id '38'
    option ip4table '109'
    option cwmp_uid '3000'
    option metric '109'
    option firewall '1'
    option auto_apply '0'
    option acs_domain '<acs-domain>'
    option isp_code 'mobile'
    option macaddr '<optional-mac-override>'

config vendor_param 'cmcc_adminpass'
    option path 'InternetGatewayDevice.DeviceInfo.X_CMCC_TeleComAccount.Password'
    option type 'xsd:string'
    option value ''
    option send '1'
    option recv '1'
    option mode 'manual'
    option isp 'mobile'
```

## 常用命令

```sh
/usr/sbin/zte-tr069-ctl apply        # 应用通道配置（创建 VLAN 子接口/路由表/防火墙等）
/usr/sbin/zte-tr069-ctl status       # 查看通道状态
/usr/sbin/zte-tr069-ctl probe        # 探测 OLT VLAN / DHCP 租约等

uci show easycwmp
uci show tr069
uci show network | grep tr069
ip rule | grep 3000
ip route show table 109

logread | grep easycwmpd | tail -40
```

## API 权限注意

- LuCI 的 `luci-app-zte-tr069` 菜单必须绑定 `depends.acl=["luci-app-zte-tr069"]`，否则 rpcd 拒绝状态/服务 RPC。
- LuCI 状态接口用基础对象 `network.interface` + `{"interface":"tr069_wan"}`，而不是动态对象 `network.interface.tr069_wan`。
- `service.list` 返回 `{ "easycwmpd": { "instances": ... } }`，`serviceRunning()` 要先取 `map.easycwmpd` 再查 `instances`。

这些坑已经在当前代码中修好（提交见主仓库）。