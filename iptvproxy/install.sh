#!/bin/sh
#===============================================================================
# IPTV Proxy —— koolcenter 软件中心插件安装脚本
#
# 插件统一管理 IGMP Proxy 与 UDP Proxy（udpxy），二选一运行。
# 从旧的「IGMP Proxy / igmpproxy」插件升级时会保留原设置并迁移到新 dbus 键。
#===============================================================================

source /koolshare/scripts/base.sh

MODULE=iptvproxy
OLD_MODULE=igmpproxy
DIR=$(cd "$(dirname "$0")" && pwd)
# 版本号只认打包进插件的 version 文件（由 build.py 从 config.json.js 生成），
# 缺失说明安装包不完整，直接终止，避免软件中心记录一个错误的版本号。
PLUVER=$(cat "${DIR}/version" 2>/dev/null)
if [ -z "${PLUVER}" ]; then
echo_date "❌ 安装包缺少 version 文件，安装终止！"
exit 1
fi

echo_date "========================================================================"
echo_date "                        IPTV Proxy 插件安装"
echo_date "========================================================================"

#-------------------------- 1. 固件能力检查 -----------------------------------
_HAS_IGMP=0
_HAS_UDP=0
[ -x /usr/sbin/igmpproxy ] && _HAS_IGMP=1
[ -x /usr/sbin/udpxy ] && _HAS_UDP=1
if [ "${_HAS_IGMP}" = "0" ] && [ "${_HAS_UDP}" = "0" ]; then
echo_date "❌ 本机固件里既没有 /usr/sbin/igmpproxy 也没有 /usr/sbin/udpxy，无法安装！"
exit 1
fi
[ "${_HAS_IGMP}" = "1" ] && echo_date "✅ 固件自带 /usr/sbin/igmpproxy，可用 IGMP 模式"
[ "${_HAS_UDP}" = "1" ] && echo_date "✅ 固件自带 /usr/sbin/udpxy，可用 UDP 模式"
if [ ! -x /usr/sbin/iptables ] && [ ! -x /usr/sbin/iptables-multi ] && [ ! -x /usr/sbin/iptables-legacy ]; then
echo_date "❌ 找不到 iptables，无法安装！"
exit 1
fi

#-------------------------- 2. 复制文件 ---------------------------------------
echo_date "📦 复制插件文件到 /koolshare ..."
mkdir -p /koolshare/scripts /koolshare/webs /koolshare/res /koolshare/init.d /koolshare/perp || exit 1
mkdir -p /koolshare/configs/${MODULE} || exit 1

cp -f ${DIR}/scripts/iptvproxy-base.sh   /koolshare/scripts/iptvproxy-base.sh || exit 1
cp -f ${DIR}/scripts/iptvproxy_config.sh /koolshare/scripts/iptvproxy_config.sh || exit 1
cp -f ${DIR}/webs/Module_iptvproxy.asp   /koolshare/webs/Module_iptvproxy.asp || exit 1
if [ -f ${DIR}/res/icon-iptvproxy.png ]; then cp -f ${DIR}/res/icon-iptvproxy.png /koolshare/res/icon-iptvproxy.png || exit 1; fi
if [ -f ${DIR}/uninstall.sh ]; then cp -f ${DIR}/uninstall.sh /koolshare/scripts/uninstall_iptvproxy.sh || exit 1; fi

chmod +x /koolshare/scripts/iptvproxy-base.sh || exit 1
chmod +x /koolshare/scripts/iptvproxy_config.sh || exit 1
if [ -f /koolshare/scripts/uninstall_iptvproxy.sh ]; then chmod +x /koolshare/scripts/uninstall_iptvproxy.sh || exit 1; fi


#-------------------------- 3. 记录并迁移旧版设置 ------------------------------
_OLD_ENABLE=$(dbus get ${OLD_MODULE}_enable 2>/dev/null)
_OLD_WATCHDOG=$(dbus get ${OLD_MODULE}_watchdog 2>/dev/null)
_OLD_QUICKLEAVE=$(dbus get ${OLD_MODULE}_quickleave 2>/dev/null)
_OLD_FIREWALL=$(dbus get ${OLD_MODULE}_firewall 2>/dev/null)
_OLD_RPFILTER=$(dbus get ${OLD_MODULE}_rpfilter 2>/dev/null)
_OLD_FORCE=$(dbus get ${OLD_MODULE}_force 2>/dev/null)
_OLD_UPSTREAM=$(dbus get ${OLD_MODULE}_upstream 2>/dev/null)
_OLD_DOWNSTREAM=$(dbus get ${OLD_MODULE}_downstream 2>/dev/null)
_OLD_ALTNET=$(dbus get ${OLD_MODULE}_altnet 2>/dev/null)
_OLD_UDP_ENABLE=$(dbus get ${OLD_MODULE}_udpxy_enable 2>/dev/null)
_OLD_UDP_PORT=$(dbus get ${OLD_MODULE}_udpxy_port 2>/dev/null)
_OLD_UDP_CLIENTS=$(dbus get ${OLD_MODULE}_udpxy_clients 2>/dev/null)

# 旧插件如果正在运行，先让它自己按原配置停掉，才能移除旧防火墙规则与旧 perp 服务。
if [ -f /koolshare/scripts/${OLD_MODULE}_config.sh ]; then
echo_date "🔄 检测到旧版 IGMP Proxy，先停止旧服务 ..."
sh /koolshare/scripts/${OLD_MODULE}_config.sh stop >/dev/null 2>&1
fi
perpctl -b /koolshare/perp d ${OLD_MODULE} >/dev/null 2>&1
perpctl -b /koolshare/perp d ${OLD_MODULE}_udpxy >/dev/null 2>&1
rm -rf /koolshare/perp/${OLD_MODULE} /koolshare/perp/${OLD_MODULE}_udpxy

# 旧版文件清理（避免旧 init.d 在开机时又拉起 igmpproxy）
rm -f /koolshare/init.d/S99${OLD_MODULE}.sh /koolshare/init.d/N99${OLD_MODULE}.sh
rm -f /koolshare/scripts/${OLD_MODULE}_config.sh /koolshare/scripts/${OLD_MODULE}-base.sh
rm -f /koolshare/scripts/uninstall_${OLD_MODULE}.sh
rm -f /koolshare/webs/Module_${OLD_MODULE}.asp
rm -f /koolshare/res/icon-${OLD_MODULE}.png
if [ -f ${DIR}/res/icon-igmpproxy.png ]; then cp -f ${DIR}/res/icon-igmpproxy.png /koolshare/res/icon-igmpproxy.png || exit 1; fi
rm -rf /koolshare/configs/${OLD_MODULE}
rm -rf /tmp/${OLD_MODULE} /tmp/${OLD_MODULE}-run

# 把旧设置迁到新键；已有新键时不覆盖。
_set_new_once(){
_k="$1"; _v="$2"
[ -n "${_v}" ] || return 0
[ -z "$(dbus get iptvproxy_${_k} 2>/dev/null)" ] && dbus set iptvproxy_${_k}="${_v}"
return 0
}
if [ "${_OLD_UDP_ENABLE}" = "1" ]; then
_OLD_MODE="udp"
elif [ -n "${_OLD_ENABLE}" ] || [ -n "${_OLD_UDP_ENABLE}" ]; then
_OLD_MODE="igmp"
else
_OLD_MODE=""
fi
_set_new_once mode "${_OLD_MODE}"
_set_new_once enable "${_OLD_ENABLE}"
_set_new_once watchdog "${_OLD_WATCHDOG}"
_set_new_once quickleave "${_OLD_QUICKLEAVE}"
_set_new_once firewall "${_OLD_FIREWALL}"
_set_new_once rpfilter "${_OLD_RPFILTER}"
_set_new_once force "${_OLD_FORCE}"
_set_new_once upstream "${_OLD_UPSTREAM}"
_set_new_once downstream "${_OLD_DOWNSTREAM}"
_set_new_once altnet "${_OLD_ALTNET}"
_set_new_once udpxy_port "${_OLD_UDP_PORT}"
_set_new_once udpxy_clients "${_OLD_UDP_CLIENTS}"

# 清除旧 dbus 记录
for K in ${OLD_MODULE}_enable ${OLD_MODULE}_watchdog ${OLD_MODULE}_quickleave \
         ${OLD_MODULE}_firewall ${OLD_MODULE}_rpfilter ${OLD_MODULE}_force \
         ${OLD_MODULE}_interval ${OLD_MODULE}_upstream ${OLD_MODULE}_downstream \
         ${OLD_MODULE}_altnet ${OLD_MODULE}_udpxy_enable ${OLD_MODULE}_udpxy_port \
         ${OLD_MODULE}_udpxy_clients ${OLD_MODULE}_version; do
dbus remove ${K} >/dev/null 2>&1
done
for K in install version name title description; do
dbus remove softcenter_module_${OLD_MODULE}_${K} >/dev/null 2>&1
done

#-------------------------- 4. 开机自启钩子 -----------------------------------
echo_date "🔗 安装开机自启钩子 S99 / N99 ..."
rm -f /koolshare/init.d/S99${MODULE}.sh /koolshare/init.d/N99${MODULE}.sh
ln -sf /koolshare/scripts/${MODULE}_config.sh /koolshare/init.d/S99${MODULE}.sh
ln -sf /koolshare/scripts/${MODULE}_config.sh /koolshare/init.d/N99${MODULE}.sh
chmod +x /koolshare/init.d/S99${MODULE}.sh /koolshare/init.d/N99${MODULE}.sh

#-------------------------- 5. 默认设置 ---------------------------------------
# 模式按迁移结果/固件能力给一个合理默认；端口与客户端数补默认值。
case "$(dbus get iptvproxy_mode 2>/dev/null):${_HAS_IGMP}:${_HAS_UDP}" in
    igmp:1:*|udp:*:1) ;;
    *:1:*) dbus set iptvproxy_mode=igmp ;;
    *) dbus set iptvproxy_mode=udp ;;
esac
[ -z "$(dbus get iptvproxy_udpxy_port 2>/dev/null)" ] && dbus set iptvproxy_udpxy_port="4022"
[ -z "$(dbus get iptvproxy_udpxy_clients 2>/dev/null)" ] && dbus set iptvproxy_udpxy_clients="10"
[ -z "$(dbus get iptvproxy_enable 2>/dev/null)" ] && dbus set iptvproxy_enable="0"
[ -z "$(dbus get iptvproxy_watchdog 2>/dev/null)" ] && dbus set iptvproxy_watchdog="1"
[ -z "$(dbus get iptvproxy_quickleave 2>/dev/null)" ] && dbus set iptvproxy_quickleave="1"
[ -z "$(dbus get iptvproxy_firewall 2>/dev/null)" ] && dbus set iptvproxy_firewall="1"
[ -z "$(dbus get iptvproxy_rpfilter 2>/dev/null)" ] && dbus set iptvproxy_rpfilter="1"
[ -z "$(dbus get iptvproxy_force 2>/dev/null)" ] && dbus set iptvproxy_force="0"
[ -z "$(dbus get iptvproxy_altnet 2>/dev/null)" ] && dbus set iptvproxy_altnet="0.0.0.0/0"

dbus set softcenter_module_${MODULE}_install="1"
dbus set softcenter_module_${MODULE}_name="${MODULE}"
dbus set softcenter_module_${MODULE}_title="IPTV Proxy"
dbus set softcenter_module_${MODULE}_version="${PLUVER}"
dbus set softcenter_module_${MODULE}_description="统一管理 IGMP Proxy 与 UDP Proxy（udpxy），把运营商 IPTV 组播转发进内网或转成 HTTP 单播播放"
dbus set ${MODULE}_version="${PLUVER}"

# perp 目录：IGMP/UDP 两种模式共用一个服务
perpctl -b /koolshare/perp d ${MODULE} >/dev/null 2>&1
rm -rf /koolshare/perp/${MODULE}
mkdir -p /koolshare/perp/${MODULE}
chmod +t /koolshare/perp/${MODULE}

mkdir -p /tmp/upload
: > /tmp/upload/${MODULE}_log.txt

# 升级安装时若插件处于开启状态，立刻按新配置恢复服务。
if [ "$(dbus get ${MODULE}_enable)" = "1" ]; then
echo_date "🔄 插件处于开启状态，重新装载进程守护并拉起当前代理模式 ..."
sh /koolshare/scripts/${MODULE}_config.sh start >/dev/null 2>&1
fi

sync
echo_date "✅ IPTV Proxy 插件安装完成！版本 v${PLUVER}"
echo_date "   打开 软件中心 → IPTV Proxy，选择 IGMP Proxy 或 UDP Proxy 模式。"
echo_date "========================================================================"
exit 0
