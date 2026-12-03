# iptvproxy 开发文档

IPTV Proxy：统一管理固件自带的 `/usr/sbin/igmpproxy` 与 `/usr/sbin/udpxy`，
在 **IGMP Proxy** 与 **UDP Proxy** 两种模式中二选一运行。插件不内置任何二进制，
只负责配置生成、启停、防火墙放行、rp_filter、进程守护和网页界面。

- 模块名：`iptvproxy`（2.0.0 起由旧模块 `igmpproxy` 更名）
- 当前版本：`2.0.2`
- 适用平台：`.valid` 声明 `hnd` / `mtk` / `qca`
- 规范条文见 [SPEC.md](SPEC.md)

## 1. 两种模式

| 模式 | 使用的二进制 | 适用场景 |
| --- | --- | --- |
| `igmp` | `/usr/sbin/igmpproxy` | 电视盒子直接播放组播源 |
| `udp` | `/usr/sbin/udpxy` | 手机 / 电脑 / 播放器播放 HTTP 单播 |

两种模式**不会同时启动**：`start_service` 与 `stop_service` 都会先清理另一种模式的
残留进程与 perp 服务。

## 2. 文件与职责

| 文件 | 职责 |
| --- | --- |
| `iptvproxy/install.sh` | 迁移旧 `igmpproxy` 插件、落文件、写 dbus、装 S99+N99 |
| `iptvproxy/uninstall.sh` | 停服务、回收旧模块残留、删文件、清 dbus |
| `iptvproxy/scripts/iptvproxy_config.sh` | 主控：模式选择、启停、perp 生成、网页后端、诊断日志 |
| `iptvproxy/scripts/iptvproxy-base.sh` | 引擎：接口解析、生成 igmpproxy 配置、防火墙、rp_filter |
| `iptvproxy/webs/Module_iptvproxy.asp` | 页面 |
| `iptvproxy/version` `.` `iptvproxy/.valid` | 版本号 / 平台白名单 |

> 包内**不再**包含 `init.d/` 目录：钩子由 `install.sh` 用软链直接建到
> `/koolshare/init.d/`，与上游 koolcenter 插件的做法一致。

## 3. 调用约定

### 3.1 init.d 钩子

```sh
/koolshare/init.d/S99iptvproxy.sh -> /koolshare/scripts/iptvproxy_config.sh   # start / stop / restart / kill
/koolshare/init.d/N99iptvproxy.sh -> /koolshare/scripts/iptvproxy_config.sh   # start_nat
```

| 参数 | 触发 | 行为 |
| --- | --- | --- |
| `start` | wan-start（开机 / 重拨） | `enable=1` 时 `start_service` |
| `boot_up` | 手动 / 兼容 | 同上 |
| `start_nat` | nat-start（防火墙重启） | 只补防火墙规则（`base rules`），不动配置与进程 |
| `stop` | wan-start stop / 关闭 | `stop_service` |
| `restart` / `kill` | wan-start | 停止后按当前配置重建 |

### 3.2 网页后端

```text
POST /_api/  {"id":<n>, "method":"iptvproxy_config.sh", "params":[<cmd>], "fields":{...}}
GET  /_api/iptvproxy_          → 读全部 iptvproxy_* dbus 键
GET  /_temp/iptvproxy_log.txt  → 诊断日志（以 IG01P05X 结束）
```

| 命令 | 说明 |
| --- | --- |
| `web_submit` | 保存设置并启停（`enable` 1=开启 / 2=重启 / 其它=关闭） |
| `status` | `运行状态|上下游流向|进程守护|当前模式|UDP播放地址` |
| `ifaces` | `上游候选|下游候选|自动探测结果` |
| `log` | 生成三段式诊断报告 |
| `mr_off` | 一键关闭固件自带组播路由（写 `nvram mr_enable_x=0`） |
| `version` | 返回 `v<版本>`（版本号取自 dbus `iptvproxy_version`） |

## 4. dbus 键

| 键 | 默认 | 说明 |
| --- | --- | --- |
| `iptvproxy_enable` | `0` | 0 关闭 / 1 开启 / 2 重启 |
| `iptvproxy_mode` | `igmp` | `igmp` 或 `udp` |
| `iptvproxy_upstream` | 空 | 留空 = 自动探测（优先可用的 PPPoE 口） |
| `iptvproxy_downstream` | 空 | 留空 = `nvram lan_ifname` / `br0` |
| `iptvproxy_altnet` | `0.0.0.0/0` | 仅 IGMP 模式 |
| `iptvproxy_quickleave` | `1` | 仅 IGMP 模式 |
| `iptvproxy_force` | `0` | 仅 IGMP 模式；强制接管已有 igmpproxy |
| `iptvproxy_firewall` | `1` | 两种模式共用 |
| `iptvproxy_rpfilter` | `1` | 仅对上游接口关闭 rp_filter |
| `iptvproxy_watchdog` | `1` | perp 守护 |
| `iptvproxy_udpxy_port` | `4022` | 仅 UDP 模式，1024–65535 |
| `iptvproxy_udpxy_clients` | `10` | 仅 UDP 模式，1–5000 |
| `iptvproxy_version` | 版本 | 由 install.sh 写入 |

「用户留空」与「默认值」必须区分：`sanitize_web_fields` 在写入前先保留原始值，
空值用 `dbus remove` 删除键，而不是写入默认值，否则页面会显示成「已配置」。

## 5. 运行态文件

| 路径 | 说明 |
| --- | --- |
| `/koolshare/configs/iptvproxy/iptvproxy.conf` | 生成的 igmpproxy 配置 |
| `/tmp/iptvproxy-run/ifaces` | `上游|下游` 实际流向 |
| `/tmp/iptvproxy-run/udpxy.log` | 本插件拉起的 udpxy 日志（也是识别依据） |
| `/tmp/iptvproxy-run/rp_filter.saved` | rp_filter 原值备份 |
| `/tmp/iptvproxy-run/rules.added` | 已下发的防火墙规则备份 |
| `/tmp/upload/iptvproxy_log.txt` | 网页「诊断日志」内容 |
| `/koolshare/perp/iptvproxy/rc.main` | perp 入口，按模式 `exec` 对应进程 |

> 运行态目录刻意用 `/tmp/iptvproxy-run` 而不是 `/tmp/iptvproxy`：离线安装器会把
> 压缩包解到 `/tmp/<module>`，装完 `rm -rf`，同名目录会连正在运行的实例的日志和
> rp_filter 备份一起删掉。

## 6. 进程识别

不能用 `pidof`（本固件的 `pidof` 是 cmdline 子串匹配，会把脚本自身算进去）。
统一按 `/proc/<pid>/cmdline` 的 `argv[0]` 基名判断：

```sh
igmp_argv0(){ _c=$(cat "/proc/$1/cmdline" 2>/dev/null | tr '\0' ' '); _a0=${_c%% *}; echo "${_a0##*/}"; }
```

「本插件拉起的」再按命令行里是否带本插件的配置 / 状态目录（igmpproxy）或
`udpxy.log`（udpxy）二次过滤，绝不误杀固件自己或别的插件的进程。

## 7. perp 守护

`make_perp` 生成 `rc.main`，`start` 时先补规则再 `exec`：

```sh
if test "${1}" = 'start'; then
    mkdir -p /tmp/iptvproxy-run
    sh iptvproxy-base.sh rules ... >> /tmp/iptvproxy-run/iptvproxy.log 2>&1
    if [ "udp" = "$mode" ]; then
        exec /usr/sbin/udpxy -T -m <up> -p <port> -B 65536 -c <clients> -a <down> -l <log>
    else
        exec sh iptvproxy-base.sh run ...
    fi
fi
```

`udpxy -T` 是前台模式，perp 才能看住；`-l` 指向插件专属日志，用于实例识别。

## 8. 防火墙与 rp_filter

三条带 `iptvproxy` 注释的规则（`base rules` 下发，`base down` 逐条回收）：

```text
-A INPUT   -p 2   -d 224.0.0.0/4                          -j ACCEPT
-A INPUT   -p udp -d 224.0.0.0/4 ! --dport 1900           -j ACCEPT
-A FORWARD -p udp -d 224.0.0.0/4                          -j ACCEPT
```

依据固件源码 `rc/firewall.c`：只有 `mr_enable_x` 或 `udpxy_enable_x` 非 0 时固件才放行组播，
本插件自行接管后必须补上。rp_filter 只改上游接口，原值存 `rp_filter.saved`，停止时恢复。

## 9. 从旧插件 igmpproxy 迁移

`install.sh` 第 1 步完成：

1. 停旧服务、`perpctl d` 旧 perp 服务、删旧 `init.d` / `scripts` / `webs` / `res`；
2. 把旧 dbus 键（`igmpproxy_*`）搬到 `iptvproxy_*`，**已有新键不覆盖**；
3. 旧版开启过 UDP 代理 → `mode=udp`，否则 `mode=igmp`；
4. 删旧 dbus 键与 `softcenter_module_igmpproxy_*`。

`uninstall.sh` 也会再回收一遍旧模块残留（文件 / perp / dbus），避免旧 `S99igmpproxy.sh`
在开机时又把固件 igmpproxy 拉起来。

## 10. 真机验证要点

```sh
perpls | grep iptvproxy
ps | grep -E 'igmpproxy|udpxy' | grep -v grep
iptables -S | grep iptvproxy
netstat -ltnp | grep 4022
wget -qO- http://127.0.0.1:4022/status | head
cat /tmp/iptvproxy-run/ifaces
```

已验证（GT-AC5300 / hnd / 386_51529_koolcenter，aarch64）：

- 固件自带 `/usr/sbin/igmpproxy` 与 `/usr/sbin/udpxy` 均存在；
- `mr_enable_x` 与 `udpxy_enable_x` 默认 0，可直接接管；
- 离线安装、模式切换、perp 守护、NAT 重启补规则、卸载清理全流程。

## 11. 维护提示

- 新增设置项：`apply_defaults`、`sanitize_web_fields`、ASP `params_check/params_input`、
  `install.sh` 默认值、`uninstall.sh` 清理列表五处同步；
- 新增模式：只改 `mode_is_udp` / `make_perp` / `start_service` 与状态栏，不要散落到页面；
- 所有拼进 `rc.main` 的值都必须先经 `sanitize_web_fields` 清洗（白名单字符集）。

## 按钮语义（基准实现）

本插件的「开启 / 重启 / 关闭」是另外两个插件的参照实现（规范见 [SPEC.md](SPEC.md) 第 7 节）：

- 未开启只显示「开启」；已开启显示「重启」与「关闭」；
- `save(flag)`：`1` 开启、`2` 重启、`0` 关闭；
- 后端 `web_submit` 对 `enable` 的 `1|2` 都按「要运行」处理，`0` 走停止。
