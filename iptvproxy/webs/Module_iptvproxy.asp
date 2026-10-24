<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">
<html xmlns="http://www.w3.org/1999/xhtml">
<head>
<meta http-equiv="X-UA-Compatible" content="IE=Edge" />
<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />
<meta http-equiv="Pragma" content="no-cache" />
<meta http-equiv="Expires" content="-1" />
<link rel="shortcut icon" href="/res/icon-iptvproxy.png" />
<link rel="icon" href="/res/icon-iptvproxy.png" />
<title>软件中心 - IPTV Proxy</title>
<link rel="stylesheet" type="text/css" href="index_style.css">
<link rel="stylesheet" type="text/css" href="form_style.css">
<link rel="stylesheet" type="text/css" href="usp_style.css">
<link rel="stylesheet" type="text/css" href="css/element.css">
<link rel="stylesheet" type="text/css" href="/res/softcenter.css">
<script language="JavaScript" type="text/javascript" src="/js/jquery.js"></script>
<script language="JavaScript" type="text/javascript" src="/state.js"></script>
<script language="JavaScript" type="text/javascript" src="/general.js"></script>
<script language="JavaScript" type="text/javascript" src="/res/softcenter.js"></script>
<script language="JavaScript" type="text/javascript" src="/help.js"></script>
<style>
a:focus {
	outline: none;
}
.SimpleNote {
	padding:5px 5px;
}
i {
	color: #FC0;
	font-style: normal;
}
.loadingBarBlock{
	width:740px;
}
.popup_bar_bg_ks{
	position:fixed;
	margin: auto;
	top: 0;
	left: 0;
	width:100%;
	height:100%;
	z-index:99;
	filter:alpha(opacity=90);
	background-repeat: repeat;
	visibility:hidden;
	overflow:hidden;
	background:rgba(68, 79, 83, 0.85) none repeat scroll 0 0 !important;
	background-position: 0 0;
	background-size: cover;
	opacity: .94;
}
.FormTitle em {
	color: #00ffe4;
	font-style: normal;
}
.FormTable th {
	width: 30%;
}
.formfonttitle {
	font-family: Roboto-Light, "Microsoft JhengHei";
	font-size: 18px;
	margin-left: 5px;
}
.FormTitle, .FormTable, .FormTable th, .FormTable td, .FormTable thead td, .FormTable_table, .FormTable_table th, .FormTable_table td, .FormTable_table thead td {
	font-size: 14px;
	font-family: Roboto-Light, "Microsoft JhengHei";
}
</style>
<script type="text/javascript">
var dbus = {};
var count_down;
var refresh_flag = 0;
var params_check = ['iptvproxy_quickleave', 'iptvproxy_firewall', 'iptvproxy_rpfilter', 'iptvproxy_watchdog', 'iptvproxy_force'];
var params_input = ['iptvproxy_mode', 'iptvproxy_upstream', 'iptvproxy_downstream', 'iptvproxy_altnet', 'iptvproxy_udpxy_port', 'iptvproxy_udpxy_clients'];
// 首次安装时 dbus 里可能还没有这些键，用与后端一致的默认值渲染（只用于显示，不回写 dbus）
var params_default = {'iptvproxy_quickleave':'1', 'iptvproxy_firewall':'1', 'iptvproxy_rpfilter':'1', 'iptvproxy_watchdog':'1', 'iptvproxy_force':'0'};

// 设置项说明：用固件原生的 helpcontent + openHint 弹窗（呈现方式同 Advanced_LAN_Content.asp）。
// helpcontent 由 /help.js 声明、/help_content.js 异步填充（只占 0~35），这里取没人用的 99。
helpcontent[99] = new Array("",
	"IPTV 信号从哪个口进来。不会选就留空，插件会自动挑一个能用的；拿不准先保持自动，机顶盒开机后可以点「诊断日志」看实际用的是哪个口。",
	"电视信号从哪个口转给家里的设备，一般就是局域网（br0），保持「自动探测」即可。",
	"只转发放行这些地址来的节目流。留空 = 不限制，一般不用填。",
	"换台更快：换台时立刻停掉上一路节目。个别老机顶盒如果出现闪断，就把它关掉。",
	"自动放行 IPTV 需要的流量，防火墙重启后也会自己补回来。建议保持勾选，否则内网设备可能收不到电视信号。",
	"有些节目流会被防火墙当成异常流量丢掉，勾上可以少丢包。电视能正常看就不用管；万一「有信号但黑屏」可以试着勾上。",
	"让程序一直运行：意外退出（比如宽带重拨）后会自动重新启动。建议保持开启。",
	"如果本机已经有一个同样的代理程序在跑，默认不去抢；勾上会先结束旧的，由本插件接管。",
	"状态栏「进程守护」的意思：正常 = 程序在运行，挂了会自动重启；未启用 = 没开「实时进程守护」；待启动 = 已开启但程序还没跑起来；异常 = 守护没生效，可以点「诊断日志」看原因。",
	"二选一运行：IGMP Proxy 把组播转发到内网，适合电视盒子直接播放组播；UDP Proxy 使用固件自带的 udpxy，把组播转成 HTTP 单播，适合手机/电脑等播放器。两种模式不会同时启动。",
	"udpxy 的 HTTP 监听端口，范围 1024-65535，默认 4022。",
	"同时通过 UDP Proxy 观看的最大客户端数，范围 1-5000，默认 10。家里设备多或多人同时看时再调大。");

String.prototype.myReplace = function(f, e){
	var reg = new RegExp(f, "g");
	return this.replace(reg, e);
}

function init() {
	show_menu(menu_hook);
	build_hint_links();
	register_event();
	get_dbus_data();
	check_status();
}

function menu_hook(title, tab) {
	tabtitle[tabtitle.length - 1] = new Array("", "IPTV Proxy");
	tablink[tablink.length - 1] = new Array("", "Module_iptvproxy.asp");
}

// 给“设置”面板每个配置项的标签加上可点击的问号说明，
// 弹窗机制与 Advanced_LAN_Content.asp 相同（openHint + helpcontent），说明文本见页面顶部 helpcontent[99]
function build_hint_links(){
	// [控件 id, helpcontent[99] 里的说明序号]；th_daemon 直接就是标签本身（状态栏「进程守护」）
	var hint_map = [
		["iptvproxy_upstream", 1],
		["iptvproxy_downstream", 2],
		["iptvproxy_altnet", 3],
		["iptvproxy_quickleave", 4],
		["iptvproxy_firewall", 5],
		["iptvproxy_rpfilter", 6],
		["iptvproxy_watchdog", 7],
		["iptvproxy_force", 8],
		["th_daemon", 9],
		["iptvproxy_mode", 10],
		["iptvproxy_udpxy_port", 11],
		["iptvproxy_udpxy_clients", 12]
	];
	for (var i = 0; i < hint_map.length; i++) {
		var el = E(hint_map[i][0]);
		if (!el) { continue; }
		var th = null;
		if (el.tagName == "TH") {
			th = el;
		} else {
			var node = el.parentNode;
			while (node && !th) {
				if (node.tagName == "TR" && node.getElementsByTagName) {
					var ths = node.getElementsByTagName("th");
					if (ths.length > 0) { th = ths[0]; }
				}
				node = node.parentNode;
			}
		}
		if (!th) { continue; }
		// 与 Advanced_LAN_Content.asp 完全相同的写法：把标签文字本身变成可点击的说明链接
		th.innerHTML = '<a class="hintstyle" href="javascript:void(0);" onClick="openHint(99,' + hint_map[i][1] + ');">' + th.innerHTML + '</a>';
	}
}

function get_dbus_data(){
	$.ajax({
		type: "GET",
		url: "/_api/iptvproxy_",
		dataType: "json",
		async: false,
		success: function(data) {
			dbus = data.result[0];
			conf2obj();
			show_hide_element();
			show_router_state();
			fill_iface_selects();
		}
	});
}

function conf2obj(){
	for (var i = 0; i < params_check.length; i++) {
		var k = params_check[i];
		if (E(k)) {
			var v = dbus[k];
			if (typeof v == "undefined" || v == null || v == "") {
				v = params_default[k];
			}
			E(k).checked = (v != "0");
		}
	}
	for (var i = 0; i < params_input.length; i++) {
		var k = params_input[i];
		if (E(k) && dbus[k]) {
			$("#" + k).val(dbus[k]);
		}
	}
	// 插件版本号显示在标题后面（取自安装时写入的 dbus）
	if (dbus["iptvproxy_version"] && E("iptvproxy_version")) {
		E("iptvproxy_version").innerHTML = " - " + dbus["iptvproxy_version"];
	}
}

function show_hide_element(){
	if(dbus["iptvproxy_enable"] == "1"){
		E("iptvproxy_apply_1").style.display = "none";
		E("iptvproxy_apply_2").style.display = "";
		E("iptvproxy_apply_0").style.display = "";
	}else{
		E("iptvproxy_apply_1").style.display = "";
		E("iptvproxy_apply_2").style.display = "none";
		E("iptvproxy_apply_0").style.display = "none";
	}
	if (E("iptvproxy_enable")) {
		E("iptvproxy_enable").value = dbus["iptvproxy_enable"] || "0";
	}
	toggle_mode_fields();
}

// IGMP / UDP 二选一：只显示当前模式真正会用到的设置项。
function toggle_mode_fields(){
	var mode = E("iptvproxy_mode") ? E("iptvproxy_mode").value : "igmp";
	var isUdp = (mode == "udp");
	var udpIds = ["ig_udpxy_port_row", "ig_udpxy_clients_row", "ig_udpxy_playback_row"];
	var igmpIds = ["ig_altnet_row", "ig_quickleave_row", "ig_force_row"];
	for (var i = 0; i < udpIds.length; i++) {
		if (E(udpIds[i])) { E(udpIds[i]).style.display = isUdp ? "" : "none"; }
	}
	for (var i = 0; i < igmpIds.length; i++) {
		if (E(igmpIds[i])) { E(igmpIds[i]).style.display = isUdp ? "none" : ""; }
	}
	show_router_state();
}

// 上游 / 下游接口下拉框：候选由后端 ifaces 命令给出（只列当前真有 IPv4 地址的口，
// 没地址的口做不了上下游、后端就不会返回），另有「其它接口」供手动填写
function fill_iface_selects(){
	var id = parseInt(Math.random() * 100000000);
	var postData = {"id": id, "method": "iptvproxy_config.sh", "params": ["ifaces"], "fields": ""};
	$.ajax({
		type: "POST",
		url: "/_api/",
		async: true,
		data: JSON.stringify(postData),
		dataType: "json",
		success: function(response) {
			// 后端返回 "上游候选|下游候选|自动上游"：主段空格分隔，
			// 第 3 段是留空时实际会用的上游口，用它给「自动探测」加个短注解
			// （文案要短：下拉框会按最长选项撑宽，太长会把下拉框拉得很长）
			var g = String(response.result).split("|");
			var autoUp = "自动探测";
			var pu = (g[2] == null) ? "" : String(g[2]).replace(/^\s+|\s+$/g, "");
			if (pu != "") {
				autoUp = "自动探测（优先 " + pu + "）";
			}
			build_iface_select("iptvproxy_upstream", g[0], autoUp);
			build_iface_select("iptvproxy_downstream", g[1], "自动探测（LAN 接口）");
		},
		error: function(){
			build_iface_select("iptvproxy_upstream", "", "自动探测");
			build_iface_select("iptvproxy_downstream", "", "自动探测（LAN 接口）");
		}
	});
}

var IFACE_CUSTOM = "__custom__";

function build_iface_select(sid, list, autoText){
	var sel = E(sid);
	if (!sel) { return; }
	var saved = (dbus && dbus[sid]) ? dbus[sid] : "";
	var opts = ['<option value="">' + autoText + '</option>'];
	var seen = {};
	var arr = String(list || "").replace(/^\s+|\s+$/g, "").split(/\s+/);
	for (var i = 0; i < arr.length; i++) {
		var v = arr[i];
		if (v == "" || seen[v]) { continue; }
		seen[v] = 1;
		opts.push('<option value="' + v + '">' + v + '</option>');
	}
	opts.push('<option value="' + IFACE_CUSTOM + '">其它接口（手动填写）</option>');
	sel.innerHTML = opts.join("");
	var inp = E(sid + "_custom");
	if (inp) { inp.value = ""; }
	if (saved == "") {
		sel.value = "";
	} else if (seen[saved]) {
		sel.value = saved;
	} else {
		// dbus 里存的接口名不在候选里（换了接线、拨号没起来、或本来就是特殊口）：
		// 落到「其它接口」并把手动输入框填上，避免配置被悄悄改掉
		sel.value = IFACE_CUSTOM;
		if (inp) { inp.value = saved; }
	}
	toggle_iface_custom(sid);
}

// 只有选到「其它接口」时才显示手动输入框
function toggle_iface_custom(sid){
	var sel = E(sid);
	var inp = E(sid + "_custom");
	if (!sel || !inp) { return; }
	inp.style.display = (sel.value == IFACE_CUSTOM) ? "" : "none";
}

// 用户最终想用的接口名：下拉选了「其它接口」就用手动输入的值
function iface_value(sid){
	var sel = E(sid);
	if (!sel) { return ""; }
	if (sel.value == IFACE_CUSTOM) {
		var inp = E(sid + "_custom");
		return inp ? String(inp.value).replace(/^\s+|\s+$/g, "") : "";
	}
	return sel.value;
}

// 固件环境：IGMP 模式要求固件自身的「启动组播路由」关着；
// UDP 模式不占用 IGMP raw socket，因此不受该开关影响。
function show_router_state(){
	var mr = "<% nvram_get("mr_enable_x"); %>";
	var mode = E("iptvproxy_mode") ? E("iptvproxy_mode").value : "igmp";
	if (mode == "udp") {
		E("iptvproxy_router_state").innerHTML = "就绪（UDP 模式不占用 IGMP）";
		E("ig_mr_warn").style.display = "none";
	} else if (mr == "" || mr == "0") {
		E("iptvproxy_router_state").innerHTML = "就绪";
		E("ig_mr_warn").style.display = "none";
	} else {
		E("iptvproxy_router_state").innerHTML = "<span style=\"color:#FC0\">未就绪：固件自身的「启动组播路由」已开启</span>";
		E("ig_mr_warn").style.display = "";
	}
}

function register_event(){
	// 上下游选到「其它接口」时显示手动输入框
	$("#iptvproxy_upstream").change(function(){ toggle_iface_custom("iptvproxy_upstream"); });
	$("#iptvproxy_downstream").change(function(){ toggle_iface_custom("iptvproxy_downstream"); });
	$("#iptvproxy_mode").change(function(){ toggle_mode_fields(); });
	// 弹窗只按倒计时自动关闭：不再有“手动关闭”状态，保证任何情况下都能关掉
	$(window).resize(function(){
		var page_h = window.innerHeight || document.documentElement.clientHeight || document.body.clientHeight;
		var page_w = window.innerWidth || document.documentElement.clientWidth || document.body.clientWidth;
		if($('.popup_bar_bg_ks').css("visibility") == "visible"){
			document.scrollingElement.scrollTop = 0;
			var log_h = E("loadingBarBlock").clientHeight;
			var log_w = E("loadingBarBlock").clientWidth;
			var log_h_offset = (page_h - log_h) / 2;
			var log_w_offset = (page_w - log_w) / 2 + 90;
			$('#loadingBarBlock').offset({top: log_h_offset, left: log_w_offset});
		}
	});
}

function check_status(){
	var id = parseInt(Math.random() * 100000000);
	var postData = {"id": id, "method": "iptvproxy_config.sh", "params": ['status'], "fields": ""};
	$.ajax({
		type: "POST",
		url: "/_api/",
		data: JSON.stringify(postData),
		dataType: "json",
		success: function(response) {
			// 后端用 | 分成五段：状态 / 流向 / 守护 / 模式 / UDP 播放地址
			var parts = String(response.result).split("|");
			E("iptvproxy_status").innerHTML = parts[0];
			if (E("iptvproxy_ifaces")) {
				E("iptvproxy_ifaces").innerHTML = (parts.length > 1 && parts[1] != "") ? parts[1] : "未生成配置";
			}
			if (E("iptvproxy_daemon")) {
				E("iptvproxy_daemon").innerHTML = (parts.length > 2 && parts[2] != "") ? parts[2] : "未知";
			}
			if (E("iptvproxy_mode_status")) {
				E("iptvproxy_mode_status").innerHTML = (parts.length > 3 && parts[3] != "") ? parts[3] : "未知";
			}
			if (E("iptvproxy_play_url")) {
				var _play = (parts.length > 4) ? parts[4] : "";
				E("iptvproxy_play_url").innerHTML = _play != "" ? _play : "仅 UDP Proxy 模式使用";
				if (E("ig_play_row")) { E("ig_play_row").style.display = _play != "" ? "" : "none"; }
			}
		},
		error: function(){
			E("iptvproxy_status").innerHTML = "查询失败";
			if (E("iptvproxy_ifaces")) { E("iptvproxy_ifaces").innerHTML = "查询失败"; }
			if (E("iptvproxy_daemon")) { E("iptvproxy_daemon").innerHTML = "查询失败"; }
			if (E("iptvproxy_mode_status")) { E("iptvproxy_mode_status").innerHTML = "查询失败"; }
			if (E("iptvproxy_play_url")) { E("iptvproxy_play_url").innerHTML = "查询失败"; }
		}
	});
	setTimeout("check_status();", 10000);
}

function save(flag){
	var db_iptvproxy = {};
	if(flag){
		db_iptvproxy["iptvproxy_enable"] = String(flag);
	}else{
		db_iptvproxy["iptvproxy_enable"] = "0";
	}
	for (var i = 0; i < params_check.length; i++) {
		db_iptvproxy[params_check[i]] = E(params_check[i]).checked ? '1' : '0';
	}
	for (var i = 0; i < params_input.length; i++) {
		if (E(params_input[i])) {
			db_iptvproxy[params_input[i]] = E(params_input[i]).value;
		}
	}
	// 接口项是「下拉框 + 可选的手动输入」，最终值交给 iface_value 决定
	db_iptvproxy["iptvproxy_upstream"] = iface_value("iptvproxy_upstream");
	db_iptvproxy["iptvproxy_downstream"] = iface_value("iptvproxy_downstream");
	// UDP 模式参数在前端先做一次范围校验
	if (E("iptvproxy_mode") && E("iptvproxy_mode").value == "udp") {
		var _p = parseInt(String(E("iptvproxy_udpxy_port").value || "4022"), 10);
		var _c = parseInt(String(E("iptvproxy_udpxy_clients").value || "10"), 10);
		if (isNaN(_p) || _p < 1024 || _p > 65535) {
			alert("UDP Proxy 端口必须是 1024-65535 之间的数字");
			return;
		}
		if (isNaN(_c) || _c < 1 || _c > 5000) {
			alert("UDP Proxy 最大客户端数必须是 1-5000 之间的数字");
			return;
		}
	}
	var id = parseInt(Math.random() * 100000000);
	var postData = {"id": id, "method": "iptvproxy_config.sh", "params": ["web_submit"], "fields": db_iptvproxy};
	$.ajax({
		type: "POST",
		url: "/_api/",
		data: JSON.stringify(postData),
		dataType: "json",
		success: function(response) {
			if(response.result == id){
				get_log(2);
			}
		}
	});
}

function do_cmd(cmd){
	var id = parseInt(Math.random() * 100000000);
	var postData = {"id": id, "method": "iptvproxy_config.sh", "params": [cmd], "fields": ""};
	$.ajax({
		type: "POST",
		url: "/_api/",
		data: JSON.stringify(postData),
		dataType: "json",
		success: function(response) {
			get_log(0);
		},
		error: function(){
			get_log(0);
		}
	});
}

// 诊断日志：先让后端把当前现场收集进日志文件，再打开弹窗读取
function do_log(){
var id = parseInt(Math.random() * 100000000);
var postData = {"id": id, "method": "iptvproxy_config.sh", "params": ["log"], "fields": ""};
$.ajax({
type: "POST",
url: "/_api/",
data: JSON.stringify(postData),
dataType: "json",
success: function(response) { get_log(1); },
error: function() { get_log(1); }
});
}

// 日志弹窗：只在日志加载完成（看到结束标记）后显示自动关闭按钮，逻辑与 DDNS-Go 插件对齐
function get_log(flag){
E("ok_button").style.visibility = "hidden";
showALLoadingBar();
$.ajax({
url: '/_temp/iptvproxy_log.txt',
type: 'GET',
cache:false,
dataType: 'text',
success: function(response) {
var retArea = E("log_content");
var text = "" + response;
if (text.search("IG01P05X") != -1) {
retArea.value = text.myReplace("IG01P05X", " ");
E("ok_button").style.visibility = "visible";
retArea.scrollTop = retArea.scrollHeight;
if (flag == 1) {
count_down = -1;
refresh_flag = 0;
} else {
count_down = 6;
refresh_flag = 1;
}
count_down_close();
return false;
}
retArea.value = text.myReplace("IG01P05X", " ");
retArea.scrollTop = retArea.scrollHeight;
setTimeout(function(){ get_log(flag); }, 500);
},
error: function(xhr) {
E("loading_block_title").innerHTML = "暂无日志信息 ...";
E("log_content").value = "日志文件为空，请关闭本窗口！";
E("ok_button").style.visibility = "visible";
refresh_flag = 0;
count_down = -1;
count_down_close();
return false;
}
});
}

function showALLoadingBar(){
document.scrollingElement.scrollTop = 0;
E("loading_block_title").innerHTML = "IPTV Proxy 日志信息";
E("LoadingBar").style.visibility = "visible";
var page_h = window.innerHeight || document.documentElement.clientHeight || document.body.clientHeight;
var page_w = window.innerWidth || document.documentElement.clientWidth || document.body.clientWidth;
var log_h = E("loadingBarBlock").clientHeight;
var log_w = E("loadingBarBlock").clientWidth;
var log_h_offset = (page_h - log_h) / 2;
var log_w_offset = (page_w - log_w) / 2 + 90;
$('#loadingBarBlock').offset({top: log_h_offset, left: log_w_offset});
}

function hideALLoadingBar(){
E("LoadingBar").style.visibility = "hidden";
E("ok_button").style.visibility = "hidden";
if (refresh_flag == "1"){
if (typeof refreshpage == "function") {
refreshpage();
} else {
location.reload();
}
}
}

function count_down_close() {
if (count_down == "0") {
hideALLoadingBar();
}
if (count_down < 0) {
E("ok_button1").value = "手动关闭";
return false;
}
E("ok_button1").value = "自动关闭（" + count_down + "）";
--count_down;
setTimeout(function(){ count_down_close(); }, 1000);
}
</script>
</head>
<body id="app" skin='<% nvram_get("sc_skin"); %>' onload="init();">
	<div id="TopBanner"></div>
	<div id="Loading" class="popup_bg"></div>
	<div id="LoadingBar" class="popup_bar_bg_ks" style="z-index: 201;" >
		<table cellpadding="5" cellspacing="0" id="loadingBarBlock" class="loadingBarBlock" align="center">
			<tr>
				<td height="100">
					<div id="loading_block_title" style="margin:10px auto;margin-left:10px;width:85%; font-size:12pt;"></div>
					<div id="loading_block_spilt" style="margin:10px 0 10px 5px;" class="loading_block_spilt">
						<li><font color="#ffcc00">请等待日志显示完毕，并出现自动关闭按钮！</font></li>
						<li><font color="#ffcc00">在此期间请不要刷新本页面，不然可能导致问题！</font></li>
					</div>
					<div style="margin-left:15px;margin-right:15px;margin-top:10px;outline: 1px solid #3c3c3c;overflow:hidden">
						<textarea cols="50" rows="25" wrap="off" readonly="readonly" id="log_content" autocomplete="off" autocorrect="off" autocapitalize="off" spellcheck="false" style="border:1px solid #000;width:99%; font-family:'Lucida Console'; font-size:11px;background:transparent;color:#FFFFFF;outline: none;padding-left:5px;padding-right:22px;overflow-x:hidden"></textarea>
					</div>
					<div id="ok_button" class="apply_gen" style="background:#000;visibility:hidden;">
						<input id="ok_button1" class="button_gen" type="button" onclick="hideALLoadingBar()" value="确定">
					</div>
				</td>
			</tr>
		</table>
	</div>
	<!--=============================================================================================================-->
	<table class="content" align="center" cellpadding="0" cellspacing="0">
		<tr>
			<td width="17">&nbsp;</td>
			<td valign="top" width="202">
				<div id="mainMenu"></div>
				<div id="subMenu"></div>
			</td>
			<td valign="top">
				<div id="tabMenu" class="submenuBlock"></div>
				<table width="98%" border="0" align="left" cellpadding="0" cellspacing="0">
					<tr>
						<td align="left" valign="top">
							<table width="760px" border="0" cellpadding="5" cellspacing="0" bordercolor="#6b8fa3" class="FormTitle" id="FormTitle">
								<tr>
									<td bgcolor="#4D595D" colspan="3" valign="top">
										<div>&nbsp;</div>
										<div class="formfonttitle">IPTV Proxy<lable id="iptvproxy_version"></lable></div>
										<div style="float: right; width: 15px; height: 25px; margin-top: -20px">
											<img id="return_btn" alt="" onclick="reload_Soft_Center();" align="right" style="cursor: pointer; position: absolute; margin-left: -30px; margin-top: -25px;" title="返回软件中心" src="/images/backprev.png" onmouseover="this.src='/images/backprevclick.png'" onmouseout="this.src='/images/backprev.png'" />
										</div>
										<div style="margin: 10px 0 10px 5px;" class="splitLine"></div>
										<div class="SimpleNote">
											IPTV Proxy：在 IGMP Proxy 与 UDP Proxy（udpxy）之间二选一，把运营商 IPTV 组播转发进内网，或转成 HTTP 单播直接播放
											<span><a type="button" class="ks_btn" href="javascript:void(0);" onclick="do_log()" style="margin-left:5px;">诊断日志</a></span>
										</div>
										<div id="iptvproxy_status_pannel">
											<table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" bordercolor="#6b8fa3" class="FormTable">
												<thead>
													<tr>
														<td colspan="2">IPTV Proxy - 状态</td>
													</tr>
												</thead>
												<tr id="ig_status">
													<th>运行状态</th>
													<td>
														<span style="margin-left:4px" id="iptvproxy_status">查询中...</span>
													</td>
												</tr>
												<tr id="ig_ifaces">
													<th>组播流向</th>
													<td>
														<span style="margin-left:4px" id="iptvproxy_ifaces">查询中...</span>
													</td>
												</tr>
												<tr id="ig_daemon">
													<th id="th_daemon">进程守护</th>
													<td>
														<span style="margin-left:4px" id="iptvproxy_daemon">查询中...</span>
													</td>
												</tr>
												<tr id="ig_mode">
													<th>代理模式</th>
													<td>
														<span style="margin-left:4px" id="iptvproxy_mode_status">查询中...</span>
													</td>
												</tr>
												<tr id="ig_play_row" style="display:none;">
													<th>UDP 播放地址</th>
													<td>
														<span style="margin-left:4px;word-break:break-all" id="iptvproxy_play_url"></span>
													</td>
												</tr>
												<tr id="ig_router">
													<th>固件环境</th>
													<td>
														<span style="margin-left:4px" id="iptvproxy_router_state"></span>
													</td>
												</tr>
												<tr id="ig_mr_warn" style="display: none;">
													<th></th>
													<td>
														<span style="margin-left:4px;color:#FC0">路由器自身的「启动组播路由」开着，会和本插件抢 IGMP，必须先关掉它。</span>
														<div style="margin-top:8px">
															<!-- 内联样式锁死尺寸：button_gen 固定 width:122px + white-space:normal，长文案会被挤成多行，
														     鼠标悬停换背景色时看起来像“变形” -->
														<input type="button" class="button_gen" style="width:auto;height:33px;padding:0 12px;white-space:nowrap" value="一键关闭路由器自身组播路由" onClick="do_cmd('mr_off')">
														</div>
													</td>
												</tr>
											</table>
										</div>
										<div id="iptvproxy_settings" style="margin-top:10px">
											<table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" bordercolor="#6b8fa3" class="FormTable">
												<thead>
													<tr>
														<td colspan="2">IPTV Proxy - 设置（点击标签文字查看该项说明）</td>
													</tr>
												</thead>
												<tr>
													<th>代理模式</th>
													<td>
														<select id="iptvproxy_mode" class="input_option" style="margin-left:4px">
															<option value="igmp" selected>IGMP Proxy（把组播转发到内网）</option>
															<option value="udp">UDP Proxy（udpxy，HTTP 单播）</option>
														</select>
													</td>
												</tr>
												<tr>
													<th>上游接口</th>
													<td>
														<select id="iptvproxy_upstream" class="input_option" style="margin-left:4px"></select>
														<input type="text" id="iptvproxy_upstream_custom" class="input_3_table" style="margin-left:4px;display:none;width:80px" placeholder="例：vlan3">
													</td>
												</tr>
												<tr>
													<th>下游接口</th>
													<td>
														<select id="iptvproxy_downstream" class="input_option" style="margin-left:4px"></select>
														<input type="text" id="iptvproxy_downstream_custom" class="input_3_table" style="margin-left:4px;display:none;width:80px" placeholder="例：br1">
													</td>
												</tr>
												<tr id="ig_altnet_row">
													<th>组播源网段</th>
													<td>
														<input type="text" id="iptvproxy_altnet" class="input_32_table" style="margin-left:4px" placeholder="例：10.0.0.0/8 192.168.0.0/16">
													</td>
												</tr>
												<tr id="ig_quickleave_row">
													<th>快速换台</th>
													<td>
														<input type="checkbox" id="iptvproxy_quickleave" style="vertical-align:middle;">
													</td>
												</tr>
												<tr>
													<th>添加防火墙组播规则</th>
													<td>
														<input type="checkbox" id="iptvproxy_firewall" style="vertical-align:middle;">
													</td>
												</tr>
												<tr>
													<th>关闭反向路径过滤</th>
													<td>
														<input type="checkbox" id="iptvproxy_rpfilter" style="vertical-align:middle;">
													</td>
												</tr>
												<tr>
													<th>实时进程守护</th>
													<td>
														<input type="checkbox" id="iptvproxy_watchdog" style="vertical-align:middle;">
													</td>
												</tr>
												<tr id="ig_force_row">
													<th>强制接管</th>
													<td>
														<input type="checkbox" id="iptvproxy_force" style="vertical-align:middle;">
													</td>
												</tr>
												<tr id="ig_udpxy_port_row">
													<th>UDP Proxy 端口</th>
													<td>
														<input type="number" id="iptvproxy_udpxy_port" class="input_6_table" min="1024" max="65535" placeholder="默认 4022" style="margin-left:4px;width:90px">
														<span style="margin-left:8px;color:#bbb">范围 1024-65535</span>
													</td>
												</tr>
												<tr id="ig_udpxy_clients_row">
													<th>UDP Proxy 最大客户端数</th>
													<td>
														<input type="number" id="iptvproxy_udpxy_clients" class="input_6_table" min="1" max="5000" placeholder="默认 10" style="margin-left:4px;width:90px">
														<span style="margin-left:8px;color:#bbb">范围 1-5000</span>
													</td>
												</tr>
												<tr id="ig_udpxy_playback_row">
													<th>UDP 播放地址格式</th>
													<td>
														<div style="margin-left:4px;color:#bbb;line-height:1.7;word-break:break-all">http://路由器IP:端口/udp/组播地址:端口/</div>
													</td>
												</tr>
											</table>
										</div>
										<div style="margin:10px 0 10px 0; text-align:center;">
											<input type="hidden" id="iptvproxy_enable" value="">
											<input class="button_gen" id="iptvproxy_apply_1" type="button" style="display:none;margin-left:5px;" onClick="save(1)" value="开启">
											<input class="button_gen" id="iptvproxy_apply_2" type="button" style="display:none;margin-left:5px;" onClick="save(2)" value="重启">
											<input class="button_gen" id="iptvproxy_apply_0" type="button" style="display:none;margin-left:5px;" onClick="save(0)" value="关闭">
										</div>
									</td>
								</tr>
							</table>
						</td>
					</tr>
				</table>
			</td>
		</tr>
	</table>
	<div id="footer"></div>
</body>
</html>
