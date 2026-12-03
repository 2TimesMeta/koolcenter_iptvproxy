{
    "author": "2TimesMeta",
    "build_date": "2026-11-03_19:17:35",
    "changelog": "- 规范：config.json.js 补齐 changelog / build_date 字段，tags 改为空格分隔 - 规范：新增仓库根 version 文件（第 1 行版本号、第 2 行 md5） - 规范：install.sh 不再硬编码版本兜底值，缺 version 文件直接失败 - 规范：版本号统一取自 dbus iptvproxy_version，移除脚本内硬编码 PLUGIN_VER - 规范：卸载脚本补齐旧模块 igmpproxy 的 dbus / 文件 / perp 残留清理 - 规范：删除从未被安装脚本使用的 iptvproxy/init.d/ 与废弃的 icon-igmpproxy.png - 规范：build.py 改为 Python 3，生成根 version 并回写 md5 / changelog / build_date - docs：新增 docs/ 开发文档",
    "description": "IPTV Proxy：IGMP Proxy / UDP Proxy 二选一，把运营商 IPTV 组播转发进内网，或通过 udpxy 转成 HTTP 单播播放。",
    "home_url": "Module_iptvproxy.asp",
    "link": "https://github.com/2TimesMeta/koolcenter_iptvproxy",
    "md5": "",
    "module": "iptvproxy",
    "tags": "IPTV 网络",
    "title": "IPTV Proxy",
    "version": "2.1.0",
    "changelog": "新增 IPQ32、IPQ64 支持，使用固件自带的 xt_comment 模块安装组播放行规则。"
}
