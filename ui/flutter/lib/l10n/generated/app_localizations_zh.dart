// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get captureUnavailable => '没有可用于此实例的本机手动截图连接。';

  @override
  String get captureNotVerified => '无法确认此实例的专用 ADB 连接，未抓取画面。';

  @override
  String get adbOwnerMissing => '没有找到该安装目录自己的回环 ADB 服务。';

  @override
  String get captureOwnerChanged => '本机管理器或 ADB 进程已变更，已停止取图。';

  @override
  String get captureInstanceChanged => '实例状态或进程已变更，未显示这次截图。';

  @override
  String get captureTimeout => '本机抓图已超时。';

  @override
  String get adbStatusInvalid => 'ADB 设备状态响应异常。';

  @override
  String get adbInstanceAmbiguous => '该专用 ADB 服务未明确列出唯一在线实例。';

  @override
  String get adbTransportAmbiguous => '该 ADB 设备的传输标识不唯一。';

  @override
  String get adbImageInvalid => 'ADB 没有返回有效的 PNG 画面。';

  @override
  String get adbIncomplete => 'ADB 返回的数据不完整。';

  @override
  String get adbCaptureRejected => '专用 ADB 服务未接受这次只读截图。';

  @override
  String get adbImageTooLarge => 'ADB 截图超过读取限制。';

  @override
  String get sessionRootMismatch => '会话与所选安装目录不匹配。请从原管理器重新启动。';

  @override
  String packageEntryOnly(String executable) {
    return '请打开这个安装目录里的 $executable。它会直接启动管理器，无需手动连接。';
  }

  @override
  String sessionInvalid(String executable) {
    return '同包会话无效。请重新打开完整安装目录里的 $executable。';
  }

  @override
  String get windowsRequired => '当前平台不支持本地管理器连接。';

  @override
  String get selectLocalDrive => '请选择有效的 ModAVD 安装目录。';

  @override
  String incompleteInstall(String executable) {
    return '需要包含 $executable 和 sdk 的完整安装目录。';
  }

  @override
  String get appDataNotFound => '无法找到当前用户的应用配置目录。';

  @override
  String get sessionFileInvalid => '会话文件异常。';

  @override
  String serviceMissing(String executable) {
    return '未找到由该目录的 $executable 持有的本机服务。请先启动，或选择「启动并连接」。';
  }

  @override
  String get serviceStartTimeout => '等待服务超时，请检查所选目录的 ModAVD 管理器是否能独立启动。';

  @override
  String get routeUnsupported => '不支持的管理器路径。';

  @override
  String get responseTooLarge => '返回内容过大。可以从本机目录打开完整文件。';

  @override
  String get managerChanged => '管理器进程已退出或端口归属发生变化，请重新连接。';

  @override
  String get sessionExpired => '管理器会话已过期，请断开后重新连接。';

  @override
  String get targetUnavailable => '当前管理器不支持此操作，或目标已不存在。';

  @override
  String managerRequestFailed(int statusCode) {
    return '管理器请求失败（HTTP $statusCode）。';
  }

  @override
  String get invalidJsonResponse => '管理器响应不是有效的 JSON。';

  @override
  String get frameUnchanged => '没有可用的新画面。';

  @override
  String get invalidInstanceId => '实例编号无效。';

  @override
  String get invalidSnapshot => '未收到有效的模拟器快照。';

  @override
  String get oversizedSnapshot => '模拟器快照过大。';

  @override
  String get unsupportedSnapshot => '模拟器快照格式不受支持。';

  @override
  String get protocolMismatch =>
      'ModAVD 版本或安装目录不匹配。请从正确的安装目录启动；如仍有问题，请重新安装 ModAVD。';

  @override
  String get streamUnavailable => '暂时无法实时更新状态。';

  @override
  String get projectLogo => 'ModAVD 项目标志';

  @override
  String get close => '关闭';

  @override
  String get emulators => '模拟器';

  @override
  String get requestInProgress => '请等待上一个请求返回。';

  @override
  String get waitForConnection => '等待本机服务重新连接后再操作。';

  @override
  String get shortcutConflictSaved => '配置已保存，但老板键被占用，请重新设置。';

  @override
  String get backgroundTask => '后台任务';

  @override
  String taskQueued(String task) {
    return '$task已排队';
  }

  @override
  String tasksQueued(int count) {
    return '已排队 $count 项任务';
  }

  @override
  String get refreshIncomplete => '操作已提交，但状态刷新未完成。请勿重复提交。';

  @override
  String get confirm => '确认';

  @override
  String get cancel => '取消';

  @override
  String get unavailable => '暂时无法读取';

  @override
  String get retry => '重试';

  @override
  String get save => '保存';

  @override
  String fieldRequired(String fieldName) {
    return '请填写「$fieldName」。';
  }

  @override
  String fieldInteger(String fieldName) {
    return '「$fieldName」需要整数。';
  }

  @override
  String get advanced => '高级设置';

  @override
  String get requirementsUnavailable => '无法读取必需组件。';

  @override
  String get nextNotReady => 'Next 主程序未就绪';

  @override
  String get missingClassicProgram => '缺少经典模拟器主程序';

  @override
  String get nextPackageRequired => '请使用包含 Next 的完整安装包，或先用经典。';

  @override
  String get programNotDownloadable => '组件下载补不了主程序。';

  @override
  String get useClassic => '先用经典';

  @override
  String get getFullPackage => '获取完整安装包';

  @override
  String get createEmulator => '新建模拟器';

  @override
  String get name => '名称';

  @override
  String get automaticName => '自动命名';

  @override
  String get create => '创建';

  @override
  String get insufficientSlots => '没有足够的空闲实例编号。';

  @override
  String get createNotAcknowledged => '创建请求已提交，但没有收到任务。请先刷新，不要重复创建。';

  @override
  String partialCreate(int received, int expected) {
    return '只收到 $received / $expected 个创建任务。';
  }

  @override
  String get all => '全部';

  @override
  String downloadRequired(String components) {
    return '还需下载：$components';
  }

  @override
  String get pendingEmulator => '待创建模拟器';

  @override
  String pendingEmulators(int count) {
    return '待创建 $count 台模拟器';
  }

  @override
  String get createAfterDownload => '组件下载后可继续创建';

  @override
  String get createDraftRetained => '组件未下载完成，创建配置已保留。';

  @override
  String get discardCreation => '取消创建';

  @override
  String get waitingForDownload => '等待下载';

  @override
  String get continueCreation => '继续创建';

  @override
  String creatingEmulator(String index) {
    return '创建模拟器 #$index';
  }

  @override
  String get missingNextProgram => '缺少 Next 模拟器主程序';

  @override
  String get componentsMissing => '还缺少组件';

  @override
  String get downloadMissing => '下载缺失组件';

  @override
  String get noEngine => '没有可用的模拟器引擎。';

  @override
  String get bulkCreate => '批量新建';

  @override
  String get createCount => '创建数量';

  @override
  String get decreaseCreateCount => '减少创建数量';

  @override
  String get increaseCreateCount => '增加创建数量';

  @override
  String batchCapacity(int count, int available) {
    return '本批 $count 台 · 列表最多还能建 $available 台';
  }

  @override
  String get engine => '引擎';

  @override
  String get classicAndroid14 => '经典 · Android 14';

  @override
  String get displayAndStorage => '显示与数据盘';

  @override
  String get resolution => '分辨率';

  @override
  String get defaultOption => '默认';

  @override
  String get orientation => '方向';

  @override
  String get landscape => '横屏';

  @override
  String get portrait => '竖屏';

  @override
  String get density => '屏幕密度';

  @override
  String get dataDisk => '数据盘';

  @override
  String get useDefault => '用默认';

  @override
  String get nextDiskAtCreation => 'Next 的数据盘容量只在创建时设置。';

  @override
  String get reading => '读取中…';

  @override
  String createEmulators(int count) {
    return '创建 $count 台';
  }

  @override
  String get instanceNotFound => '实例不存在';

  @override
  String get instanceRemoved => '该实例已被移除，或刚刚切换了连接。';

  @override
  String get overview => '概览';

  @override
  String get configuration => '配置';

  @override
  String get apps => '应用';

  @override
  String get screen => '画面';

  @override
  String get system => '系统';

  @override
  String get keyMappings => '按键映射';

  @override
  String get logs => '日志';

  @override
  String instanceEngine(String index, String engineName) {
    return '#$index    ·    $engineName引擎';
  }

  @override
  String get shutDown => '关机';

  @override
  String get start => '启动';

  @override
  String get emulatorLog => '模拟器日志';

  @override
  String get lastLogLines => '显示最后 300 行。';

  @override
  String get view => '查看';

  @override
  String get androidLog => 'Android 日志';

  @override
  String get recentLogcat => '显示最近的 Logcat 输出。';

  @override
  String get liveLogcatHint => '点击查看时，从运行中的实例读取最近 2000 行 logcat。';

  @override
  String get androidCrashLog => 'Android 崩溃日志';

  @override
  String get androidCrashLogHint =>
      '点击查看时，从运行中的实例读取 crash 缓冲区和 Unity CRASH 日志。';

  @override
  String get crashLogIsEmpty => '未找到最近的崩溃记录。应用闪退后可再次查看。';

  @override
  String get logsDirectory => '日志目录';

  @override
  String get openInExplorer => '在资源管理器中打开。';

  @override
  String get open => '打开';

  @override
  String get instanceDiagnostics => '实例诊断';

  @override
  String get diagnosticsCleanupHint => '关闭诊断前会检查待清理文件。';

  @override
  String get disableDiagnostics => '关闭诊断';

  @override
  String get enableDiagnostics => '开启诊断';

  @override
  String get instanceActions => '实例操作';

  @override
  String get openInstanceFolder => '打开实例文件夹';

  @override
  String get launchAppMenu => '启动并打开应用…';

  @override
  String get cloneMenu => '克隆…';

  @override
  String get compactDisk => '压缩数据盘';

  @override
  String compactDiskTitle(String instanceName) {
    return '压缩「$instanceName」的数据盘？';
  }

  @override
  String get compactDiskWarning => '仅整理已关机的实例。压缩期间不要启动或断电，预计收益不足时后端会跳过。';

  @override
  String get restoreBridge => '还原执行桥';

  @override
  String get restoreBridgeTitle => '从备份恢复执行桥？';

  @override
  String get restoreBridgeWarning => '将覆盖本实例的执行桥，建议先备份。';

  @override
  String get forceShutdownMenu => '强制关机…';

  @override
  String get forceShutdownTitle => '强制关闭实例？';

  @override
  String get forceShutdownWarning => '这将跳过正常关机，可能导致数据损坏。';

  @override
  String get cancelCreationMenu => '取消创建…';

  @override
  String get cancelCreationTitle => '取消创建？';

  @override
  String get cancelCreationWarning => '初始化将中断。';

  @override
  String get removeInstance => '移除实例';

  @override
  String deleteInstanceMenu(String instanceName) {
    return '删除「$instanceName」';
  }

  @override
  String get backupBeforeDelete => '将永久删除应用、账号和本地数据。请先关机并自行备份。';

  @override
  String get deleteMenu => '删除…';

  @override
  String get loadConfiguration => '读取配置';

  @override
  String configuredCapacity(String capacity) {
    return '配置容量 $capacity GB';
  }

  @override
  String storageUsed(String size) {
    return '占用电脑存储 $size';
  }

  @override
  String androidFreeSpace(String size) {
    return 'Android 上次可用 $size';
  }

  @override
  String get processor => '处理器';

  @override
  String coreCount(int count) {
    return '$count 核';
  }

  @override
  String get memory => '内存';

  @override
  String get displaySettings => '显示配置';

  @override
  String get playStore => 'Google Play 商店';

  @override
  String get bridge => '执行桥';

  @override
  String get installedComponents => '已安装组件';

  @override
  String get adbConnection => 'ADB 连接';

  @override
  String get noConnectionAddress => '此实例未报告连接地址。';

  @override
  String get startToCopy => '启动模拟器后可复制连接地址。';

  @override
  String get copyAddress => '复制连接地址';

  @override
  String get addressCopied => '已复制连接地址';

  @override
  String permanentDeleteTitle(String id, String instanceName) {
    return '永久删除 $id  $instanceName？';
  }

  @override
  String get permanentDeleteWarning => '仅删除本实例。应用、游戏进度和存档无法恢复。';

  @override
  String get deletePermanently => '永久删除';

  @override
  String get instanceChanged => '实例状态已变化，操作已取消。请重新检查。';

  @override
  String instanceDeleted(String id) {
    return '已删除 $id。';
  }

  @override
  String cloneInstanceTitle(String instanceName) {
    return '克隆「$instanceName」';
  }

  @override
  String get newName => '新名称';

  @override
  String get autoNameHint => '留空自动命名';

  @override
  String get cloneWarning => '会复制原实例的应用、账号和数据，请确认磁盘空间充足。';

  @override
  String get clone => '克隆';

  @override
  String get launchApp => '启动并打开应用';

  @override
  String get packageActivity => '包名或包名/Activity';

  @override
  String get logLevel => '日志级别';

  @override
  String get logVerbose => '详细';

  @override
  String get logDebug => '调试';

  @override
  String get logInformation => '信息';

  @override
  String get logWarning => '警告';

  @override
  String get logError => '错误';

  @override
  String get logFatal => '致命';

  @override
  String get logIsEmpty => '日志为空。';

  @override
  String get logNoMatchingLines => '没有此级别的日志。';

  @override
  String get copyFullLog => '复制完整日志';

  @override
  String logTitle(String kind) {
    return '日志 · $kind';
  }

  @override
  String get diagnosticsPrivacy => '会收集调试信息，请留意日志可能包含的隐私。';

  @override
  String get diagnosticsPoolNotice => '为符合本目录共享的 1 GB 日志上限，也可能清理其他实例的旧日志。';

  @override
  String diagnosticsCleaned(int count, String size) {
    return '已关闭诊断，实际清理 $count 份文件，共 $size。';
  }

  @override
  String get diagnosticsEnabled => '已开启实例诊断。';

  @override
  String get diagnosticsOffUncounted => '已关闭诊断，服务未返回实际清理数量。';

  @override
  String diagnosticsCleanup(int count, String size) {
    return '预计清理 $count 份诊断文件，共 $size。确认关闭？';
  }

  @override
  String get disableDiagnosticsTitle => '关闭实例诊断？';

  @override
  String get enableDiagnosticsTitle => '开启实例诊断？';

  @override
  String get installApk => '安装 APK';

  @override
  String get chooseApkHint => '从本机选择一个 Android 安装包。';

  @override
  String get startToInstall => '模拟器启动后可安装 APK';

  @override
  String get chooseFile => '选择文件…';

  @override
  String get importGameFromEmulator => '从模拟器导入游戏';

  @override
  String get gameSourceHint => '浏览本机 MuMu、雷电或受支持的经典实例。';

  @override
  String get chooseSource => '选择来源…';

  @override
  String get appProxy => '应用代理';

  @override
  String get proxyEnabled => '代理已开启';

  @override
  String get proxyDisabled => '代理已关闭';

  @override
  String selectedApps(int count, String error) {
    return '已选 $count 个应用。$error';
  }

  @override
  String get configureMenu => '配置…';

  @override
  String get readSystemProxy => '读取系统代理';

  @override
  String get systemProxySuggestion => '系统代理建议';

  @override
  String get testAddress => '测试地址…';

  @override
  String get proxyDetails => '代理详情';

  @override
  String get installedApps => '已安装的应用';

  @override
  String get appList => '应用列表';

  @override
  String get readAppsHint => '仅在请求时读取包名、应用名称和 UID。';

  @override
  String get startAndroidFirst => '请先启动 Android。';

  @override
  String installedAppCount(int count) {
    return '已安装的应用（$count）';
  }

  @override
  String get unnamed => '未命名';

  @override
  String get enable => '启用';

  @override
  String get proxyServer => '代理服务器';

  @override
  String get proxyServerHint => 'auto 或主机:端口';

  @override
  String get packageList => '应用包名（每行一个）';

  @override
  String get proxyWarning => '运行中的实例会立即应用变更。只使用可信代理，不要填入用户名和口令。';

  @override
  String get noProxyCredentials => '请使用无凭据的服务器地址。';

  @override
  String get testProxy => '测试代理';

  @override
  String get managedProxyAddress => '你管理的代理地址';

  @override
  String get proxyTestHint => '管理器会向指定地址发起代理连通性和 DNS 检查。';

  @override
  String get testAction => '测试';

  @override
  String get proxyHostAddress => '本机地址';

  @override
  String get proxyProtocol => '检测到的协议';

  @override
  String get proxyProbeScope => '本次只测试这台电脑到代理的连接，不能据此判断 Android 应用是否已走代理。';

  @override
  String get proxyTest => '代理测试';

  @override
  String get viewScreen => '查看画面';

  @override
  String get screenControlHint => '点按画面会操作模拟器。';

  @override
  String get saveScreenshot => '保存截图…';

  @override
  String get screenshotSaved => '截图已保存。';

  @override
  String get applying => '正在应用…';

  @override
  String get bridgeRequired => '开启前需要安装执行桥';

  @override
  String get experimentalGles => '声明 GLES 3.2（实验）';

  @override
  String get changeUnconfirmed => '未能更改，设置未确认。';

  @override
  String get applyFailed => '未能应用';

  @override
  String get restartToApply => '重启模拟器以应用设置？';

  @override
  String get restartWarning => '模拟器会重启一次。请先保存游戏进度。';

  @override
  String get restartAndApply => '重启并应用';

  @override
  String get componentsWarning => '系统组件的变更可能触发重启或关机。请先保存数据。';

  @override
  String get incompleteInstallStatus => '安装不完整';

  @override
  String get installed => '已安装';

  @override
  String get notInstalled => '未安装';

  @override
  String get removeMenu => '移除…';

  @override
  String get installMenu => '安装…';

  @override
  String get remove => '移除';

  @override
  String get install => '安装';

  @override
  String get playRemovalWarning => '会移除商店及其更新。Next 还会移除覆盖层中的服务。';

  @override
  String get playInstallWarning => '使用根目录内的 Google 组件，实例可能重启。';

  @override
  String get viewGsfId => '查看本机 GSF ID';

  @override
  String get gsfPrivacy => 'GSF ID · 请勿公开传播';

  @override
  String get graphicsCompatibility => '图形兼容';

  @override
  String get graphicsHint => '仅修改报告版本，不会增加硬件能力。';

  @override
  String get rootWarning => '未安装。启用后可改变 Android 权限边界。';

  @override
  String get uninstallMenu => '卸载…';

  @override
  String get removeKernelSuTitle => '卸载 KernelSU？';

  @override
  String get installKernelSuTitle => '安装 KernelSU？';

  @override
  String get kernelSuRemovalHint => '将卸载 KernelSU，保留现有模块数据。';

  @override
  String get kernelSuInstallWarning => '仅对自己的测试实例使用可信组件。这会更改启动镜像，可能使应用不再兼容。';

  @override
  String get moduleList => '模块列表';

  @override
  String get installModuleMenu => '安装模块…';

  @override
  String get installTrustedModule => '安装可信模块（高权限）';

  @override
  String get removeModuleMenu => '移除模块…';

  @override
  String get noSystemComponents => '当前引擎未提供可操作的系统组件。';

  @override
  String get removeModule => '移除模块';

  @override
  String get moduleId => '模块 ID';

  @override
  String get continueAction => '继续';

  @override
  String get removeModuleTitle => '移除该模块？';

  @override
  String moduleIdValue(String id) {
    return '模块 ID：$id';
  }

  @override
  String get discardChangesTitle => '放弃更改？';

  @override
  String get discardChangesWarning => '尚未保存的更改会丢失。';

  @override
  String get discard => '放弃';

  @override
  String get onLabel => '开启';

  @override
  String get online => '运行中';

  @override
  String get offline => '已关机';

  @override
  String get newEmulator => '新建';

  @override
  String get manage => '管理';

  @override
  String get hideInspector => '隐藏详情侧栏';

  @override
  String get showInspector => '显示详情侧栏';

  @override
  String get arrangeWindows => '排列模拟器窗口';

  @override
  String get windowsArranged => '已排列可用的模拟器窗口';

  @override
  String get openInstallFolder => '打开安装目录';

  @override
  String get refresh => '刷新';

  @override
  String get selectEmulator => '请先选择模拟器';

  @override
  String installOn(String instanceName) {
    return '安装到「$instanceName」';
  }

  @override
  String get emptyInstances => '还没有模拟器';

  @override
  String get noMatches => '找不到匹配的实例';

  @override
  String get creating => '创建中';

  @override
  String get clearFilters => '清除筛选';

  @override
  String get instanceId => '编号';

  @override
  String get state => '状态';

  @override
  String get vCpu => 'vCPU';

  @override
  String get frameRate => '帧率';

  @override
  String instanceAccessibility(String id, String instanceName) {
    return '实例 $id $instanceName';
  }

  @override
  String get manageInstance => '管理实例';

  @override
  String emulatorNumber(String id) {
    return '模拟器  #$id';
  }

  @override
  String reinitializeTitle(String instanceName) {
    return '重新初始化「$instanceName」？';
  }

  @override
  String get reinitializeHint => '将继续处理创建失败的实例，完成后自动关机。';

  @override
  String shutdownTitle(String instanceName) {
    return '关闭「$instanceName」？';
  }

  @override
  String get unsavedAppData => '未保存的应用数据可能丢失。';

  @override
  String instanceSettingsTitle(String instanceName) {
    return '设置 · $instanceName';
  }

  @override
  String get instanceName => '实例名称';

  @override
  String get automatic => '自动';

  @override
  String get diskGb => '数据盘 (GB)';

  @override
  String get leaveUnchanged => '留空保持不变';

  @override
  String get autoGrow => '改为自动扩盘';

  @override
  String get audio => '音频';

  @override
  String get windowOnly => '仅窗口模式';

  @override
  String get alwaysOn => '始终开启';

  @override
  String get keepAlive => '后台应用保活';

  @override
  String get bossKey => '老板键';

  @override
  String get androidLanguage => 'Android 语言';

  @override
  String get androidLanguageHint => '默认，例如 zh-CN';

  @override
  String get androidTimezone => 'Android 时区';

  @override
  String get androidTimezoneHint => '默认，例如 Asia/Shanghai';

  @override
  String get reconnectToChange => '连接恢复后再修改设置。';

  @override
  String get instanceSaved => '实例设置已保存';

  @override
  String get incompatibleDiskOptions => '不能同时更改大小和自动扩盘。';

  @override
  String get initializingEmulator => '正在初始化模拟器';

  @override
  String get startingAndroid => '正在启动 Android';

  @override
  String get captureRetry => '暂时取不到画面，稍后会重试。';

  @override
  String get loadingScreen => '正在读取画面';

  @override
  String get screenAfterBoot => '开机后显示画面';

  @override
  String get back => '返回';

  @override
  String get home => '主页';

  @override
  String get recentApps => '最近任务';

  @override
  String targetFps(int fps) {
    return '目标 $fps 帧/秒';
  }

  @override
  String bootstrapMissing(String executable) {
    return '没有收到本机管理器会话。请关闭此窗口并打开同包的 $executable。';
  }

  @override
  String get engineComponents => '引擎组件';

  @override
  String get componentEmulator => '模拟器程序';

  @override
  String get componentNextEmulator => 'Next 模拟器程序';

  @override
  String get componentNextWindow => 'Next 实例窗口（Fishtank）';

  @override
  String get componentAndroidImage => 'Android 系统镜像';

  @override
  String get componentPlatformTools => '平台工具';

  @override
  String get storageSpace => '存储空间';

  @override
  String get taskCenter => '任务中心';

  @override
  String get diagnosticsAndLogs => '诊断与日志';

  @override
  String get appSettings => '应用设置';

  @override
  String get officialPackages => '官方安装包';

  @override
  String get launchServiceTitle => '启动本机管理器？';

  @override
  String launchServiceWarning(String executable, String directory) {
    return '将运行所选目录的 $executable（--no-window）。仅选择可信的安装，关闭本窗口不会结束原管理器或正在运行的实例。\n\n$directory';
  }

  @override
  String get launchAndConnect => '启动并连接';

  @override
  String get openingModAvd => '正在打开 ModAVD';

  @override
  String get launchModAvd => '启动 ModAVD';

  @override
  String get loadingInstances => '正在读取同包的模拟器实例…';

  @override
  String startupHint(String executable) {
    return '平时直接打开完整安装目录里的 $executable。这里的高级连接仅用于诊断独立运行的管理器。';
  }

  @override
  String get advancedConnection => '高级连接';

  @override
  String selectInstallHint(String executable) {
    return '仅用于诊断提供本机会话文件的旧版管理器。使用 Flutter 整包时，请直接打开安装目录里的 $executable。';
  }

  @override
  String get installDirectory => '安装目录';

  @override
  String installExample(String example) {
    return '例如 $example';
  }

  @override
  String get chooseInstallation => '选择安装目录';

  @override
  String get browse => '浏览…';

  @override
  String get connectExisting => '连接已运行的服务';

  @override
  String get localSessionHint => '仅连接本机协议 2 服务。断开后不保存会话凭据。';

  @override
  String get collapseSidebar => '收起侧边栏';

  @override
  String get expandSidebar => '展开侧边栏';

  @override
  String get searchEmulator => '搜索模拟器';

  @override
  String get minimize => '最小化';

  @override
  String get restore => '还原';

  @override
  String get maximize => '最大化';

  @override
  String get clearText => '清空';

  @override
  String get errorDetails => '查看错误详情';

  @override
  String get requestIncomplete => '请求未完成';

  @override
  String get dismissNotice => '关闭提示';

  @override
  String get disconnect => '断开';

  @override
  String get notRunning => '未运行';

  @override
  String get noGameSource => '未发现可用来源。';

  @override
  String get importFromEmulator => '从模拟器导入';

  @override
  String get source => '来源';

  @override
  String get browseSourceWarning => '下一步可能启动你选中的源实例并读取其中的应用列表。仅导入自己的应用和资源。';

  @override
  String get readApps => '读取应用';

  @override
  String get noImportableApps => '源实例没有可导入的第三方应用。';

  @override
  String get selectApps => '选择应用';

  @override
  String get importAction => '导入';

  @override
  String get skip => '跳过';

  @override
  String get overwriteApps => '覆盖同名应用和资源';

  @override
  String get allowReplace => '允许替换';

  @override
  String get keepExisting => '保留已有数据';

  @override
  String get localImportHint => '将迁移应用的 Android/data 与 OBB 资源。账号状态可能需要重新登录。';

  @override
  String get externalImportHint => '默认只导入安装包和 OBB。可在下一步选取其他公开资源。';

  @override
  String get estimateSize => '估算大小';

  @override
  String get selectAtLeastOne => '至少选择一个应用。';

  @override
  String publicData(String packageName) {
    return '$packageName · 公开数据';
  }

  @override
  String get include => '包含';

  @override
  String get wholeDirectoryHint => '勾选整个目录将包含下级资源。';

  @override
  String gameImportTitle(int index, String instanceName) {
    return '导入到 #$index  $instanceName？';
  }

  @override
  String gameImportEstimate(
    String size,
    String seconds,
    String overwrite,
    String packages,
  ) {
    return '预计 $size，约 $seconds 秒。$overwrite\n\n$packages';
  }

  @override
  String get importWillOverwrite => '将覆盖同名应用和资源。';

  @override
  String get importKeepExisting => '不覆盖已有应用。';

  @override
  String get startImport => '开始导入';

  @override
  String get connectionChanged => '连接已变化。';

  @override
  String get browseCloseFailed => '未确认结束浏览，请检查原模拟器运行状态。';

  @override
  String mappingRevision(int count, String revision) {
    return '$count 个方案    ·    修订 $revision';
  }

  @override
  String get mappingEnabled => '映射已开启。运行时状态以模拟器窗口为准。';

  @override
  String get mappingDisabled => '当前未启用映射。';

  @override
  String get exportMenu => '导出…';

  @override
  String get editDocument => '编辑文档…';

  @override
  String get importCopyMenu => '导入副本…';

  @override
  String get exportAll => '全部导出…';

  @override
  String get exportDraft => '草稿导出…';

  @override
  String get supportedActions => '能力清单';

  @override
  String get noReportedMappingActions => '未报告';

  @override
  String get mappingFromRunningEmulator => '由运行中的模拟器报告。';

  @override
  String get mappingFromSavedCapabilities => '来自已保存的兼容信息，实际支持情况以模拟器启动后为准。';

  @override
  String get mappingCapabilitiesUnsupportedProtocol =>
      '无法识别这些信息所用的协议，不能确认实时兼容情况。';

  @override
  String get mappingExecuteActions => '模拟器支持的动作';

  @override
  String get mappingEditActions => '编辑器可编辑的动作';

  @override
  String get mappingGuestKeys => 'Android 按键';

  @override
  String get mappingEscapeRequiresSupport => '导入 Escape 按键需要模拟器和编辑器均支持。';

  @override
  String get mappingReviewExpired => '键位方案已变化，请重新核对文件后再导入。';

  @override
  String get keySupport => '按键支持情况';

  @override
  String get otherEmulatorProfiles => '其他模拟器方案';

  @override
  String get keymapCompatibility => '导入前会对照当前实例验证每个动作。无法兼容的动作不会静默丢弃。';

  @override
  String get previewAndImport => '预览并导入…';

  @override
  String get genericPreviewMenu => '通用预览…';

  @override
  String get rewriteSaveAs => '改写并另存…';

  @override
  String get findLocalSources => '查找本机来源…';

  @override
  String get localProfileSources => '本机方案来源';

  @override
  String get ldPlayer => '雷电';

  @override
  String get installationId => '安装 ID';

  @override
  String get listInstallationsHint => '留空列出安装';

  @override
  String get sourceIndex => '源实例编号';

  @override
  String get listInstancesHint => '留空列出实例';

  @override
  String get listAction => '列出';

  @override
  String profileExported(String filename) {
    return '方案已导出到 $filename。';
  }

  @override
  String get saveDraft => '另存草稿';

  @override
  String get editMapping => '编辑按键文档';

  @override
  String get saveAs => '另存为…';

  @override
  String get exportDraftHint => '校验并导出为独立交换文件，不修改实例。';

  @override
  String get editMappingHint => '修改完整文档。保留 revision，版本冲突时请先另存草稿。';

  @override
  String get retainRevision => '请保留原文档版本号。';

  @override
  String get invalidJson => '不是有效的 JSON。';

  @override
  String get saveKeymapTitle => '保存按键映射？';

  @override
  String get saveKeymapWarning => '将替换本实例当前版本的整份映射，不会覆盖并行修改。';

  @override
  String get profileTooLarge => '方案文件过大。';

  @override
  String get nativeFormatRequired => '需要原生交换文件。';

  @override
  String get importProfileTitle => '导入方案副本？';

  @override
  String get vendorPreview => '预览厂商按键方案';

  @override
  String get fileFormat => '格式';

  @override
  String get sourceRotation => '来源旋转角度';

  @override
  String get sourceWidth => '来源宽度';

  @override
  String get sourceHeight => '来源高度';

  @override
  String get ldPlayerHint => '雷电可同时清空宽高以读取源文件尺寸；键盘使用 US QWERTY。';

  @override
  String get genericPreviewScope => '仅检查通用动作，不代表某台模拟器支持，也不会修改键位。';

  @override
  String get previewCompatible => '预览已识别';

  @override
  String previewActionCounts(int supported, int unsupported, int unchecked) {
    return '已识别：$supported · 不支持：$unsupported · 未检查：$unchecked';
  }

  @override
  String get previewCandidatePartial => '预览会跳过无法转换的动作。';

  @override
  String get previewNoActions => '没有返回可检查的键位动作。';

  @override
  String get previewNeedsRuntime => '此动作需要运行中的模拟器支持。';

  @override
  String get genericPreview => '通用预览';

  @override
  String get importable => '可导入';

  @override
  String get unsupported => '不支持';

  @override
  String get noRewrites => '当前预览没有可改写的操作。';

  @override
  String get chooseRewrites => '选择要改写的动作';

  @override
  String get rewrite => '改写';

  @override
  String get rewriteHint => '改写后的行为可能与原方案不同，结果只会另存为文件。';

  @override
  String get nextStep => '下一步';

  @override
  String get noRewriteSelected => '未选择任何改写动作。';

  @override
  String get omitRemainingTitle => '允许省略剩余动作？';

  @override
  String get noCandidate => '未生成可导入的候选方案';

  @override
  String skipActionsTitle(int count) {
    return '确认省略 $count 个动作？';
  }

  @override
  String get importMappingTitle => '导入此方案？';

  @override
  String get allowPartialImport => '同意部分导入';

  @override
  String get importCopy => '导入副本';

  @override
  String get operationTimeout => '操作超时。请先核对任务和实例，避免重复提交。';

  @override
  String fallbackInstanceName(String index) {
    return '实例 $index';
  }

  @override
  String get creatingStatus => '正在创建';

  @override
  String get initializationFailed => '初始化失败';

  @override
  String get startingStatus => '正在启动';

  @override
  String get stoppingStatus => '正在关闭';

  @override
  String get installingBridge => '安装执行桥';

  @override
  String get runningTask => '进行中';

  @override
  String get completed => '已完成';

  @override
  String get failed => '失败';

  @override
  String get canceled => '已取消';

  @override
  String get unknown => '未知';

  @override
  String get classic => '经典';

  @override
  String get notRead => '未读取';

  @override
  String get starting => '启动中';

  @override
  String get stopping => '关机中';

  @override
  String get startFailed => '启动失败';

  @override
  String get initializationCanceled => '初始化已取消';

  @override
  String get unknownState => '状态未知';

  @override
  String get connectFirst => '请先连接管理器。';

  @override
  String get initializationCanceledHint => '初始化已取消，可重新初始化。';

  @override
  String get tryAgain => '操作未完成，请重试。';

  @override
  String get waitingForAndroid => '等待 Android 启动';

  @override
  String get stoppingAndroid => '正在关闭 Android';

  @override
  String get preparingAndroid => '正在准备 Android';

  @override
  String get invalidInstanceList => '实例列表格式不兼容。';

  @override
  String reconnectAfter(int seconds) {
    return '连接中断，列表可能已过期。$seconds 秒后重连…';
  }

  @override
  String performanceSummary(int cores, String memory, int fps) {
    return '$cores 核   ·   $memory GB   ·   $fps FPS';
  }

  @override
  String get performance => '性能';

  @override
  String get customizeResources => '自定义配置';

  @override
  String allowExtendedCpu(int count) {
    return '允许超过 $count 核';
  }

  @override
  String cpuReturnToStandard(int count) {
    return '关闭后将选用 $count 核，保存并冷启动后生效。';
  }

  @override
  String get cpuColdBoot => '开启后可在自定义性能中拖动 CPU 滑杆选择更多核数。下次冷启动生效，核数越多，调度开销可能越大。';

  @override
  String ccdUsingSMT(int cores) {
    return '每组最多 $cores 个物理核，当前选择会用到同核的多个硬件线程。';
  }

  @override
  String ccdOverLimit(int count) {
    return '单组最多 $count 个逻辑处理器。按此核数启动时使用系统调度，保留单 CCD 选择。';
  }

  @override
  String get ccdNotEnough => '运行核数超过单组容量，当前由系统调度。';

  @override
  String guestCoresOnline(int count) {
    return 'Android 当前在线 $count 核';
  }

  @override
  String get ccdAffinity => '单 CCD 绑核';

  @override
  String get ccdOffHint => '恢复管理器直接绑定的虚拟核线程的原始范围。';

  @override
  String get ccdOff => '关闭 · 系统调度';

  @override
  String get ccdAuto => '自动 · 按负载选择';

  @override
  String ccdChoice(int id, int cores) {
    return 'CCD $id · $cores 个物理核';
  }

  @override
  String get ccdHint => '仅设置虚拟核线程，保存后可实时切换。';

  @override
  String get ccdAutoHint => '按共享三级缓存分组。负载持续不均才换组，至少间隔 30 秒。点「读取帧率」核验。';

  @override
  String ccdCpus(String cpus) {
    return '逻辑处理器 $cpus。';
  }

  @override
  String get ccdUnavailable => '此主机没有可用的多组三级缓存，选择关闭可移除旧设置。';

  @override
  String get ccdUnconfirmed => '单 CCD 绑定未确认。保存后稍等再读，或检查可用的逻辑处理器。';

  @override
  String ccdActive(int id, int count) {
    return '已绑定 CCD $id · $count 个虚拟核线程';
  }

  @override
  String get graphicsBackend => '图形后端';

  @override
  String get graphicsBackendHint =>
      '下次冷启动生效。Vulkan 使用 ANGLE 转译 OpenGL ES，有机型预设时同步匹配 SoC 和 GPU 名称。遇到花屏或闪退可切回 OpenGL。';

  @override
  String get runtimePerformance => 'CPU 与内存优化';

  @override
  String get runtimePerformanceHint =>
      '下次冷启动时，主机和 KVM 均支持才启用 FMA、AVX2、BMI1 和 BMI2。内存充足时为模拟器单独设置 1 GiB 交换上限，可能多用物理内存。点「读取帧率」查看实际状态。';

  @override
  String get runtimeConfirmed => '已确认';

  @override
  String get runtimeUnconfirmed => '未确认';

  @override
  String runtimeActive(String cpu, String swap) {
    return '本次运行 · CPU 扩展$cpu · 1 GiB 交换上限$swap';
  }

  @override
  String get fixedCpuPerformance => '固定 CPU 最高档';

  @override
  String get fixedCpuPerformanceHint => '下次冷启动生效。配套镜像会显示固定的虚拟标称频率，宿主机仍自动调频。';

  @override
  String get unityRefresh => 'Unity 高刷';

  @override
  String get unityOff => '关闭';

  @override
  String get unityFollow => '跟随目标刷新率';

  @override
  String get unityCompare => '自动比较';

  @override
  String get unityRefreshHint => '下次开机生效。仅调整 Unity IL2CPP 的显示调度，游戏仍可限帧。';

  @override
  String get unityCompareHint => '下次开机生效。进入前台时比较两种策略，提升不明显就恢复。';

  @override
  String get frameCauseWait => '虚拟核等待主机调度较久。先减少其他重负载任务，再测同一场景。';

  @override
  String get frameCauseConflict => '图层呈现与系统读数不一致。保持同一场景再测。';

  @override
  String get frameCauseAlreadyFollowing =>
      '已选跟随目标刷新率。确认本次开机是否已应用，再复测 Android 渲染率。';

  @override
  String frameHostSpeed(String low, String median, String count) {
    return '忙时主机频率 P10 / 中位数约 $low / $median GHz（$count 个样本）';
  }

  @override
  String frameVcpuWait(String percent) {
    return '虚拟核就绪等待占比 $percent%';
  }

  @override
  String frameFaults(String count) {
    return '实例进程重大缺页 $count 次';
  }

  @override
  String frameVirtual(String state) {
    return '虚拟 CPU $state';
  }

  @override
  String get framePolicyIncomplete => '部分系统策略不可读，暂不建议改动。';

  @override
  String get frameNoClock => '暂无足够的主机忙时频率样本';

  @override
  String get frameCauseNoDraft => 'Android 渲染率低于目标。请先核对温控和 CPU 读数。';

  @override
  String frameGapCounts(String p95, String short, String long) {
    return 'P95 $p95 ms · 25–100 ms $short 次 · 超过 100 ms $long 次';
  }

  @override
  String get frameDiagnose => '诊断掉帧 · 30 秒';

  @override
  String get frameWait => '请保持一个应用全屏，尽量停在同一场景。';

  @override
  String get frameFailed => '没有可用的连续记录。确认只有一个全屏游戏画面后再试。';

  @override
  String get frameTarget => '游戏目标（FPS，仅供估算）';

  @override
  String get frameTargetHint => '默认按屏幕刷新率估算。输入游戏目标后按回车重算，不改游戏。';

  @override
  String frameHeader(String panel, String render, String fps) {
    return '屏幕 $panel Hz · Android 渲染 $render Hz · 图层呈现 $fps FPS';
  }

  @override
  String frameGaps(String p95, String long) {
    return '帧间隔 P95 为 $p95 ms · 超过 100 ms 共 $long 次';
  }

  @override
  String frameEstimate(
    String count,
    String fps,
    String result,
    String boundary,
  ) {
    return '估算 $fps FPS，$result参考线 $boundary FPS。已排除 $count 次超过 50 ms 的间隔。';
  }

  @override
  String get frameBelow => '低于';

  @override
  String get frameAbove => '达到或高于';

  @override
  String get frameNoEstimate => '没有足够的有效间隔，无法估算。';

  @override
  String get frameReference => '参考《火影》的对局判断，无法读取游戏内实际判定。';

  @override
  String frameLimits(String host, String guest) {
    return 'CPU 上限 · 主机策略 $host · Android $guest';
  }

  @override
  String get framePolicyOpen => '未见下调';

  @override
  String framePolicyLimited(String percent) {
    return '各次采样都受限，最低 $percent%';
  }

  @override
  String framePolicyBrief(String percent) {
    return '部分采样受限，最低 $percent%';
  }

  @override
  String frameHeat(String status, String counter) {
    return 'Android 热状态 $status · 主机热降频计数$counter';
  }

  @override
  String get frameHeatCounted => '有增加';

  @override
  String get frameHeatQuiet => '无增加';

  @override
  String get frameHeatUnknown => '不可用';

  @override
  String get frameCauseHeat => '检测到热限制信号。先降低负载，保留温控保护。';

  @override
  String get frameCausePower => 'Android 正在省电。检查省电选项后再测。';

  @override
  String get frameCausePolicy => '检测到 CPU 策略上限下调。先核对受限一侧的电源策略。';

  @override
  String get frameCauseVarying => '部分采样发现 CPU 上限受限。请在相同场景复测，确认是否持续。';

  @override
  String get frameCausePreference => 'Android 的刷新上限低于屏幕档位。请检查手动刷新偏好。';

  @override
  String get frameCauseAndroid => 'Android 渲染率低于目标。可试用跟随刷新，再测实际呈现。';

  @override
  String get frameCauseChanging => 'Android 渲染率在变化。保持同一场景再测。';

  @override
  String get frameCauseUnknown => '证据不足，先保持现有设置。';

  @override
  String get frameCauseStalled => '主要差距集中在停顿。先比较首次加载和重复进入。';

  @override
  String frameCausePlateau(String fps) {
    return '图层稳定在约 $fps FPS。请核对当前场景的帧率档。';
  }

  @override
  String get frameCauseWorkload => '呈现不稳定。保持目标帧率，先降低特效或分辨率复测。';

  @override
  String get frameCauseNear => '图层呈现接近或超过目标。';

  @override
  String get frameStageFollow => '选用跟随目标刷新率';

  @override
  String frameStageHz(String hz) {
    return '试用 $hz Hz 整数倍刷新';
  }

  @override
  String get frameDivisorHint => '可试着让刷新率与帧率成整数倍。会降低屏幕上限，不增加游戏帧数。';

  @override
  String get frameDraft => '已填入本页。保存并冷启动后生效。';

  @override
  String get unityRead => '读取帧率';

  @override
  String unityMetrics(String hz, String fps) {
    return '上次读取 · 虚拟屏 $hz Hz · 任务呈现 $fps FPS';
  }

  @override
  String unityComparedKept(String before, String after) {
    return '已保留高刷 · 试开前后 $before → $after FPS';
  }

  @override
  String unityComparedBack(String before, String after) {
    return '已恢复原策略 · 试开前后 $before → $after FPS';
  }

  @override
  String get unityNearPanel => '当前帧率已接近刷新率，保留原策略。';

  @override
  String get unityBasePhase => '正在采集原策略下的帧率。';

  @override
  String get unityTrialPhase => '正在试开高刷，稍后再读可查看结果。';

  @override
  String get unityNoBaseline => '暂未得到稳定帧率，等待场景稳定。';

  @override
  String get unityNoTrial => '本次比较未取得有效结果。';

  @override
  String get unityInactive => '当前未启用 Unity 高刷';

  @override
  String get unityStandby => '当前没有符合条件的前台任务，或系统策略受限。';

  @override
  String get unityCollecting => '尚无有效数据，请稍后再读。';

  @override
  String get unityReadFailed => '读取失败，请确认实例已开机。';

  @override
  String get refreshTarget => '目标刷新率';

  @override
  String resourceRange(String label, int low, int high) {
    return '$label 请输入 $low 到 $high 之间的整数。';
  }

  @override
  String get saveResources => '省资源';

  @override
  String get custom => '自定义';

  @override
  String get coresUnit => '核';

  @override
  String get shortcutUnavailable => '这组键不可用，换一组试试。';

  @override
  String get shortcutModifierHint => '请按住 Ctrl、Alt 或 Shift 再按一个键。';

  @override
  String recordedShortcut(String keys) {
    return '已录制：$keys';
  }

  @override
  String get recording => '正在录制…';

  @override
  String get recordAgain => '重新录制';

  @override
  String get recordShortcut => '录制快捷键';

  @override
  String get clearShortcut => '清除';

  @override
  String get recordHint => '现在按组合键，Esc 取消。';

  @override
  String get shortcutTaken => '已被占用';

  @override
  String get shortcutAvailable => '未发现占用';

  @override
  String get checking => '正在检查…';

  @override
  String get missingSharedScreen => '缺少共享画面组件。';

  @override
  String get retryInitialization => '重试初始化';

  @override
  String get shutdownInstance => '关闭实例';

  @override
  String get startInstance => '启动实例';

  @override
  String get refreshScreen => '刷新画面';

  @override
  String get manualScreenshot => '手动截图';

  @override
  String get openInitializationLogs => '打开详情查看初始化日志';

  @override
  String get canReinitialize => '可以重新初始化';

  @override
  String get openStartupLogs => '打开详情查看启动日志';

  @override
  String get waitingForFirstFrame => '等待 Android 输出首帧';

  @override
  String get awaitingSharedFrame => '尚未收到共享画面';

  @override
  String get frameReadFailed => '读取画面失败';

  @override
  String get previewUnsupported => '当前实例不支持画面预览';

  @override
  String get awaitingScreen => '等待实例画面';

  @override
  String get viewEngineComponents => '查看引擎组件';

  @override
  String get retryCapture => '重试取图';

  @override
  String get capturing => '正在截图…';

  @override
  String tileAccessibility(int index, String instanceName, String status) {
    return '实例 #$index $instanceName，$status';
  }

  @override
  String get manualNotLive => '手动截图，非实时';

  @override
  String get emulatorSnapshot => '模拟器画面快照';

  @override
  String get frameDecodeFailed => '无法解码画面';

  @override
  String get lastFrameStale => '最近画面 · 更新失败';

  @override
  String manualSnapshotTime(String time) {
    return '手动截图 · $time · 非实时';
  }

  @override
  String get moreActions => '更多操作';

  @override
  String get tileView => '平铺视图';

  @override
  String get listView => '列表视图';

  @override
  String get listLabel => '列表';

  @override
  String get tileLabel => '平铺';

  @override
  String get sort => '排序';

  @override
  String get filter => '筛选';

  @override
  String get allInstances => '所有实例';

  @override
  String get errors => '异常';

  @override
  String get startupOrSetupFailed => '启动或初始化失败';

  @override
  String get autoSelect => '自动选择';

  @override
  String get googleChinaMirror => 'Google 国内镜像';

  @override
  String get tencentMirror => '腾讯云镜像';

  @override
  String get customMirror => '自定义镜像';

  @override
  String get createInstance => '创建实例';

  @override
  String get downloadComponents => '下载组件';

  @override
  String get prepareKernelSu => '准备 KernelSU';

  @override
  String get importPlay => '导入 Google Play';

  @override
  String get exportDiagnostics => '导出诊断包';

  @override
  String get compactStorage => '压缩磁盘';

  @override
  String get cloneInstance => '克隆实例';

  @override
  String get installPlay => '安装 Play 商店';

  @override
  String get removePlay => '移除 Play 商店';

  @override
  String get importGame => '导入游戏';

  @override
  String get managerUpdate => '管理器更新';

  @override
  String get android17Image => 'Android 17 系统镜像';

  @override
  String get chooseSingleApk => '请选择一个 APK 文件。';

  @override
  String get apkQueued => '安装 APK 已排队。';

  @override
  String get taskNotAcknowledged => '操作已提交，但没有收到任务。请先刷新，不要重复提交。';

  @override
  String trustedFilesWarning(String filenames) {
    return '仅导入可信的文件。安装会修改所选的实例或组件。\n\n$filenames';
  }

  @override
  String get downloadSource => '下载源';

  @override
  String get refreshComponents => '刷新组件';

  @override
  String get downloading => '下载中';

  @override
  String get retryDownload => '重试下载';

  @override
  String get downloadAndroid17 => '下载 Android 17 镜像';

  @override
  String get createNext => '新建 Next';

  @override
  String get requiredComponents => '必需组件';

  @override
  String get ready => '已就绪';

  @override
  String get missing => '缺少';

  @override
  String get bundledComponents => '随包组件';

  @override
  String get notBundled => '未随包提供';

  @override
  String get optionalComponents => '可选组件';

  @override
  String get installInInstance => '可在实例中安装。';

  @override
  String get installProgramFirst => '请先安装模拟器主程序。';

  @override
  String get downloadRequiredHint => '下载时会补齐缺少的必需组件。';

  @override
  String get optionalInstallHint => '下载后按需安装到实例。';

  @override
  String get importPlayFiles => '导入 Google Play 文件';

  @override
  String get availableOnSupported => '可在支持的实例中启用。';

  @override
  String get verifyOnlyHint => '下载并校验，不会自动安装到实例。';

  @override
  String get importKernelSuFiles => '导入 KernelSU 文件';

  @override
  String get downloadCanceled => '下载已取消。';

  @override
  String get downloadFailed => '未能完成，请重试。';

  @override
  String get preparingDownload => '正在准备下载…';

  @override
  String get download => '下载';

  @override
  String get moreOptions => '更多选项';

  @override
  String get viewFiles => '查看文件';

  @override
  String get importLocal => '本地导入…';

  @override
  String get componentSource => '组件下载源';

  @override
  String get mirror => '镜像';

  @override
  String get customUrls => '自定义地址（每行一个）';

  @override
  String get enterMirror => '请填写镜像地址。';

  @override
  String get licenseMissing => '未取得完整许可，已阻止下载。';

  @override
  String licenseTitle(String engineName, String suffix) {
    return '许可协议 · $engineName$suffix';
  }

  @override
  String licenseMessage(String source, String license) {
    return '镜像：$source。下载可能需要数 GB 空间。\n\n$license';
  }

  @override
  String get acceptAndDownload => '接受并下载';

  @override
  String get storage => '存储';

  @override
  String get storageUsageHint => '按实际占用统计，稀疏磁盘的容量不等于占用。';

  @override
  String get scanAgain => '重新扫描';

  @override
  String get instance => '实例';

  @override
  String get components => '组件';

  @override
  String get cache => '缓存';

  @override
  String get other => '其他';

  @override
  String usedSpace(String size) {
    return '已用 $size';
  }

  @override
  String availableSpace(String space) {
    return '所在磁盘可用 $space';
  }

  @override
  String get usageByInstance => '各实例占用';

  @override
  String diskUsage(String disk, String overlay) {
    return '数据盘 $disk    ·    覆盖层 $overlay';
  }

  @override
  String scanSkipped(int entries, int links) {
    return '未读取 $entries 项，跳过 $links 个链接。';
  }

  @override
  String get tasks => '任务';

  @override
  String runningTasks(int count) {
    return '$count 项正在运行    ·    最多保留最近 50 项，运行中的任务不会移除';
  }

  @override
  String get refreshTasks => '刷新任务';

  @override
  String get noTasks => '暂无任务';

  @override
  String get taskHint => '创建、启动和安装任务会在这里更新。';

  @override
  String get sessionMessages => '本次连接的消息';

  @override
  String get noMessages => '暂无消息。';

  @override
  String get waitingCanceled => '已取消等待，不会关闭模拟器。';

  @override
  String get appLaunchFailed => '模拟器已启动，但未能打开应用。';

  @override
  String cancelTaskTitle(String id) {
    return '取消任务 $id？';
  }

  @override
  String get cancelWaitHint => '只取消等待，不会关闭模拟器。';

  @override
  String get cancelTaskHint => '将尝试安全取消任务。已完成的步骤不会自动撤销。';

  @override
  String get openDirectory => '打开目录';

  @override
  String get details => '详情';

  @override
  String get taskCreatedAt => '创建时间';

  @override
  String get taskFinishedAt => '结束时间';

  @override
  String get taskTechnicalDetails => '技术详情';

  @override
  String get taskProgress => '进度';

  @override
  String taskTitle(String id) {
    return '任务 $id';
  }

  @override
  String get copyFeedback => '复制反馈信息';

  @override
  String get exportDiagnosticsMenu => '导出诊断包…';

  @override
  String get openLogs => '打开日志文件夹';

  @override
  String get more => '更多';

  @override
  String get checkAgain => '重新检查';

  @override
  String get noRecentDiagnostics => '最近七天没有开机日志或启动失败记录。';

  @override
  String get recentLogs => '近期实例日志';

  @override
  String get lastSevenDays => '最近七天';

  @override
  String get engineReady => '就绪';

  @override
  String get engineNotReady => '未就绪';

  @override
  String get classicEngine => '经典引擎';

  @override
  String engineStatus(String engineName, String status) {
    return '$engineName引擎  ·  $status';
  }

  @override
  String get viewComponents => '查看组件';

  @override
  String get environmentCheck => '环境检查';

  @override
  String get passed => '通过';

  @override
  String get notPassed => '不通过';

  @override
  String get notChecked => '未检测';

  @override
  String get feedbackFailed => '未能生成反馈信息。';

  @override
  String get feedbackCopied => '已复制反馈信息';

  @override
  String get diagnosticsPrivacyHint =>
      '未选择实例时只收集宿主信息。诊断包可能包含路径、应用名称和日志，仅保存到本机。';

  @override
  String get selectAllInstances => '选择全部实例';

  @override
  String get selectDirectory => '选择目录';

  @override
  String get exportHere => '导出到此目录';

  @override
  String get disconnectService => '断开连接';

  @override
  String managerVersion(String version) {
    return '本机管理器 $version';
  }

  @override
  String managerProtocol(String root, String protocol) {
    return '$root    ·    协议 $protocol';
  }

  @override
  String get appearanceLanguage => '外观与语言';

  @override
  String get followSystem => '跟随系统';

  @override
  String get light => '浅色';

  @override
  String get dark => '深色';

  @override
  String get simplifiedChinese => '简体中文';

  @override
  String get theme => '主题';

  @override
  String get themeHint => '管理器与模拟器共用。正在运行的模拟器下次启动生效。';

  @override
  String get language => '语言';

  @override
  String get activeLanguage => '正在使用：';

  @override
  String get languageFallback => '（当前上游语言在此界面回退到英文）';

  @override
  String get otherLanguage => '上游已选的其他语言';

  @override
  String get shortcuts => '快捷键';

  @override
  String get checkShortcut => '检查快捷键';

  @override
  String get shortcutSupport => '快捷键支持情况';

  @override
  String get showReservedKeys => '查看已占用的快捷键';

  @override
  String get updateReviewExpired => '更新状态或运行中的模拟器有变化，请核对当前列表后重试。';

  @override
  String get updateUnsupported => '当前构建不能安装更新。';

  @override
  String get shutdownUpdateTitle => '关机并更新？';

  @override
  String shutdownUpdateWarning(String instances) {
    return '新版会先下载并校验，再关闭这些模拟器：$instances。请先保存游戏进度。';
  }

  @override
  String get shutdownAndUpdate => '关机并更新';

  @override
  String get mirrorChyanCdk => 'Mirror酱 CDK';

  @override
  String get githubToken => 'GitHub 访问令牌';

  @override
  String get updating => '正在更新…';

  @override
  String get updateDownloaded => '已下载，等待安装';

  @override
  String get updateUnchecked => '尚未检查更新';

  @override
  String get checkComplete => '检查完成';

  @override
  String currentVersion(String version, String suffix) {
    return '当前版本 $version$suffix';
  }

  @override
  String latestVersion(String version) {
    return '    ·    最新 $version';
  }

  @override
  String get checkUpdates => '检查更新';

  @override
  String get updateSource => '更新来源';

  @override
  String get mirrorChyan => 'Mirror酱';

  @override
  String get downloadCredential => '下载凭据';

  @override
  String get saved => '已保存';

  @override
  String get notSet => '未设置';

  @override
  String get installDownloaded => '安装已下载的更新';

  @override
  String get downloadInstall => '下载并安装';

  @override
  String get checkOnlyBuild => '当前构建只检查更新，未启用整包安装。';

  @override
  String get projectHome => '项目主页';

  @override
  String get saveCredentialFailed => '未能保存更新凭据，请重试。';

  @override
  String get replaceCredentialHint => '输入新凭据以替换现有凭据。';

  @override
  String get enterCredentialHint => '输入凭据后即可保存。';

  @override
  String get clearCredential => '清除已保存凭据';

  @override
  String get jobCancelRequested => '已请求取消，正在等待任务结束。';

  @override
  String get jobStoppedDuringStart => '关机操作打断了启动，请查看模拟器状态。';

  @override
  String get jobQueued => '排队中';

  @override
  String get jobAccepted => '请求已受理，可在任务中心查看进度。';

  @override
  String get jobMixed => '部分任务未完成，请在任务中心查看详情。';

  @override
  String get proxyConfigured => '已配置代理，等待 Android 确认。';

  @override
  String get proxyApplied => '代理已生效';

  @override
  String get proxyFailure => '代理未能生效';

  @override
  String get proxyWarningStatus => '代理连接需要检查';

  @override
  String get proxyBooting => '启动完成后将应用代理';

  @override
  String get proxyNextBoot => '代理将在下次启动时生效';

  @override
  String get proxyNoApps => '尚未选择使用代理的应用';

  @override
  String get savedNextBoot => '设置已保存，下次启动时生效。';

  @override
  String get differentSession => '管理器连接已切换，请重新打开此页。';

  @override
  String get mappingConflict => '按键方案已在其他地方更新。草稿已保留，请先另存一份再重新加载。';

  @override
  String get smartMemoryOptimization => '智能优化内存';

  @override
  String get smartMemoryOptimizationHint => '运行时智能管理内存，减低内存使用率，可能对游戏流畅性造成影响';

  @override
  String get invalidSavedFps => '已保存的目标帧率无效。请选择一个有效帧率后保存。';

  @override
  String get targetFpsPresetRequired => '请选择一个目标帧率档位。';

  @override
  String get settingsConflict => '这些设置已在其他地方变更。你的编辑仍在，请先核对最新配置再保存。';

  @override
  String get hardwareNames => 'CPU 和 GPU 名称';

  @override
  String get fillModelNames => '填入机型预设';

  @override
  String get resetModelNames => '清空名称';

  @override
  String get hardwareNamesHint => '留空沿用镜像值。冷启动后生效，不改变频率、温控或 Vulkan 设备。';

  @override
  String get socMaker => 'SoC 厂商';

  @override
  String get cpuSocName => 'CPU 型号（SoC）';

  @override
  String get glMaker => 'GPU 厂商';

  @override
  String get glName => 'GPU 名称（OpenGL ES）';

  @override
  String get defaultHardwareName => '沿用镜像值';

  @override
  String get deviceModel => '机型';

  @override
  String get defaultDeviceModel => '系统默认机型';

  @override
  String unavailableSelection(String value) {
    return '$value（不可用）';
  }

  @override
  String get deviceOptionsReadError => '暂时无法读取机型列表，请重新打开配置再试。';

  @override
  String get stageLaunch => '正在启动模拟器';

  @override
  String get stageTune => '正在应用 Android 设置';

  @override
  String get stageIme => '正在配置输入法';

  @override
  String get stageGraphics => '正在调整图形兼容性';

  @override
  String get stageSetup => '正在完成 Android 初始化';

  @override
  String get stageShutdown => '初始化完成，正在关闭模拟器';

  @override
  String get showWindowFps => '显示 Android 帧率';

  @override
  String get showWindowFpsLinuxHint =>
      '在窗口左上角显示 Android 画面流的帧率。支持实时切换的 Linux 窗口会在保存后更新。';

  @override
  String get showWindowFpsHint => '在模拟器窗口左上角显示安卓画面的实际帧率，下次打开窗口时生效。';
}
