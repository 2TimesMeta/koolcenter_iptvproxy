#!/bin/sh
#===============================================================================
# IPTV Proxy 卸载脚本
#
# 软件中心卸载约定：
#   * 先停服务、撤掉 perp 服务与 init.d 钩子，再删文件；
#   * 必须清理 softcenter_module_<module>_* 与 <module>_* 全部 dbus 键；
#   * 2.0.0 起模块由 igmpproxy 更名为 iptvproxy，卸载时一并回收旧模块残留，
#     否则旧 init.d 钩子会在开机时又把固件 igmpproxy 拉起来；
#   * 退出码 0 表示卸载成功。
#===============================================================================

source /koolshare/scripts/base.sh

MODULE=iptvproxy
OLD_MODULE=igmpproxy
PLUVER=$(dbus get softcenter_module_${MODULE}_version)

echo_date "========================================================================"
echo_date "                        IPTV Proxy 插件卸载"
echo_date "========================================================================"

#-------------------------- 1. 停止服务 ----------------------------------------
echo_date "🛑 停止 IPTV Proxy 服务..."
if [ -f /koolshare/scripts/${MODULE}_config.sh ]; then
sh /koolshare/scripts/${MODULE}_config.sh stop >/dev/null 2>&1
fi
perpctl -b /koolshare/perp d ${MODULE} >/dev/null 2>&1
perpctl -b /koolshare/perp d ${MODULE}_udpxy >/dev/null 2>&1
rm -rf /koolshare/perp/${MODULE} /koolshare/perp/${MODULE}_udpxy

# 兜底：直接调用引擎撤掉防火墙规则与 rp_filter（config 脚本已被别的操作删掉时）
if [ -f /koolshare/scripts/${MODULE}-base.sh ]; then
sh /koolshare/scripts/${MODULE}-base.sh down --workdir /koolshare/configs/${MODULE} \
--conf /koolshare/configs/${MODULE}/${MODULE}.conf --state-dir /tmp/${MODULE}-run >/dev/null 2>&1
fi

#-------------------------- 2. 回收旧模块 igmpproxy 残留 ------------------------
if [ -f /koolshare/scripts/${OLD_MODULE}_config.sh ]; then
sh /koolshare/scripts/${OLD_MODULE}_config.sh stop >/dev/null 2>&1
fi
perpctl -b /koolshare/perp d ${OLD_MODULE} >/dev/null 2>&1
perpctl -b /koolshare/perp d ${OLD_MODULE}_udpxy >/dev/null 2>&1
rm -rf /koolshare/perp/${OLD_MODULE} /koolshare/perp/${OLD_MODULE}_udpxy
rm -f /koolshare/init.d/S99${OLD_MODULE}.sh /koolshare/init.d/N99${OLD_MODULE}.sh
rm -f /koolshare/scripts/${OLD_MODULE}_config.sh /koolshare/scripts/${OLD_MODULE}-base.sh
rm -f /koolshare/scripts/uninstall_${OLD_MODULE}.sh
rm -f /koolshare/webs/Module_${OLD_MODULE}.asp
rm -f /koolshare/res/icon-${OLD_MODULE}.png
rm -rf /koolshare/configs/${OLD_MODULE} /tmp/${OLD_MODULE} /tmp/${OLD_MODULE}-run
rm -f /tmp/upload/${OLD_MODULE}_log.txt

#-------------------------- 3. 删除插件文件 ------------------------------------
echo_date "🗑  删除插件文件..."
rm -f /koolshare/init.d/S99${MODULE}.sh
rm -f /koolshare/init.d/N99${MODULE}.sh
rm -f /koolshare/scripts/${MODULE}_config.sh
rm -f /koolshare/scripts/${MODULE}-base.sh
rm -f /koolshare/scripts/uninstall_${MODULE}.sh
rm -f /koolshare/webs/Module_${MODULE}.asp
rm -f /koolshare/res/icon-${MODULE}.png
rm -rf /koolshare/configs/${MODULE}
rm -rf /tmp/${MODULE} /tmp/${MODULE}-run
rm -f /tmp/upload/${MODULE}_log.txt
rm -f /var/lock/${MODULE}.lock

#-------------------------- 4. 清理配置记录 ------------------------------------
echo_date "🧹 清理配置记录..."
for K in enable mode watchdog quickleave firewall rpfilter force interval \
         upstream downstream altnet udpxy_port udpxy_clients version; do
dbus remove ${MODULE}_${K} >/dev/null 2>&1
done
for K in install version name title description md5; do
dbus remove softcenter_module_${MODULE}_${K} >/dev/null 2>&1
done
# 旧模块 igmpproxy 的 dbus 键（迁移后可能仍有残留）
for K in enable watchdog quickleave firewall rpfilter force interval \
         upstream downstream altnet udpxy_enable udpxy_port udpxy_clients version; do
dbus remove ${OLD_MODULE}_${K} >/dev/null 2>&1
done
for K in install version name title description md5; do
dbus remove softcenter_module_${OLD_MODULE}_${K} >/dev/null 2>&1
done

sync
echo_date "✅ IPTV Proxy（v${PLUVER:-?}）已完全卸载！"
echo_date "========================================================================"
exit 0
