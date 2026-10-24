#!/bin/sh
#===============================================================================
# IPTV Proxy 卸载脚本
#===============================================================================

source /koolshare/scripts/base.sh

MODULE=iptvproxy
PLUVER=$(dbus get softcenter_module_${MODULE}_version)

echo_date "========================================================================"
echo_date "                        IPTV Proxy 插件卸载"
echo_date "========================================================================"

echo_date "🛑 停止 IPTV Proxy 服务..."
if [ -f /koolshare/scripts/${MODULE}_config.sh ]; then
sh /koolshare/scripts/${MODULE}_config.sh stop >/dev/null 2>&1
fi
perpctl -b /koolshare/perp d ${MODULE} >/dev/null 2>&1
perpctl -b /koolshare/perp d ${MODULE}_udpxy >/dev/null 2>&1
rm -rf /koolshare/perp/${MODULE} /koolshare/perp/${MODULE}_udpxy

if [ -f /koolshare/scripts/${MODULE}-base.sh ]; then
sh /koolshare/scripts/${MODULE}-base.sh down --workdir /koolshare/configs/${MODULE} \
--conf /koolshare/configs/${MODULE}/${MODULE}.conf --state-dir /tmp/${MODULE}-run >/dev/null 2>&1
fi

echo_date "🗑  删除插件文件..."
rm -f /koolshare/init.d/S99${MODULE}.sh
rm -f /koolshare/init.d/N99${MODULE}.sh
rm -f /koolshare/scripts/${MODULE}_config.sh
rm -f /koolshare/scripts/${MODULE}-base.sh
rm -f /koolshare/scripts/uninstall_${MODULE}.sh
rm -f /koolshare/webs/Module_${MODULE}.asp
rm -f /koolshare/res/icon-${MODULE}.png
rm -f /koolshare/res/icon-igmpproxy.png
rm -rf /koolshare/configs/${MODULE}
rm -rf /tmp/${MODULE} /tmp/${MODULE}-run
rm -f /tmp/upload/${MODULE}_log.txt
rm -f /var/lock/${MODULE}.lock

echo_date "🧹 清理配置记录..."
for K in ${MODULE}_enable ${MODULE}_mode ${MODULE}_watchdog ${MODULE}_quickleave \
         ${MODULE}_firewall ${MODULE}_rpfilter ${MODULE}_force ${MODULE}_interval \
         ${MODULE}_upstream ${MODULE}_downstream ${MODULE}_altnet \
         ${MODULE}_udpxy_port ${MODULE}_udpxy_clients ${MODULE}_version; do
dbus remove ${K} >/dev/null 2>&1
done
for K in install version name title description; do
dbus remove softcenter_module_${MODULE}_${K} >/dev/null 2>&1
done

sync
echo_date "✅ IPTV Proxy（v${PLUVER:-?}）已完全卸载！"
echo_date "========================================================================"
exit 0
