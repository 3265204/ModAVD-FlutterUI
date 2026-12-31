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
  String get displayWidth => '宽度';

  @override
  String get displayHeight => '高度';

  @override
  String get displaySizeHint => '宽高须为 160 到 4096 的偶数，宽度不能小于高度。竖屏请修改方向。';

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
  String get liveLogcatHint => '实例运行时读取最近 2000 行 logcat，关机后查看已有存档。';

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
    return '请选择可信的 ModAVD 工作区，目录中应包含 sdk。点击「启动并连接」会启动该工作区的 $executable 管理服务。';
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
  String get localSessionHint =>
      '仅连接本机 ModAVDManager 标准化 HTTP API v1 服务。断开后不保存会话凭据。';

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
  String get refreshTarget => '目标刷新率';

  @override
  String get layerTitle => '前台图层帧率';

  @override
  String get layerHint => '保持游戏全屏，采样约 3 秒。';

  @override
  String get layerMeasure => '测量帧率';

  @override
  String get layerSampling => '正在测量…';

  @override
  String get layerReadFailed => '无法读取图层帧率数据。请确认实例正在运行并重试。';

  @override
  String get layerUnavailable => '未取得连续的图层时间戳。请保持同一游戏全屏后重试。';

  @override
  String layerRate(String fps) {
    return '本次呈现 $fps FPS';
  }

  @override
  String layerTiming(String count, String seconds, String gap) {
    return '$count 帧 · $seconds 秒 · 帧间隔 P95 $gap ms';
  }

  @override
  String layerDisplay(String display, String render) {
    return '虚拟屏幕 $display Hz · 系统渲染 $render Hz';
  }

  @override
  String get layerCaveat => '仅统计前台图层的呈现时间戳，无法判断游戏逻辑更新频率。';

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
  String get aboutTitle => '关于';

  @override
  String get aboutDescription =>
      '本软件为 ModAVD 的社区 UI 版本，用于管理 Android 模拟器、配置实例、安装应用和设置按键映射。';

  @override
  String get aboutSummary => '版本信息、商标声明和开放源代码许可';

  @override
  String get aboutFlutterNotice =>
      '本应用使用 Flutter™ SDK 构建。Flutter 及相关徽标是 Google LLC 的商标；本软件未经 Google LLC 认可或与之有关联。';

  @override
  String get aboutLicenses => '开放源代码许可';

  @override
  String get aboutProjectLicense => '项目许可';

  @override
  String get aboutNotices => '版权与第三方声明';

  @override
  String get aboutDependencies => '依赖库与字体';

  @override
  String get aboutSearch => '搜索软件包或字体';

  @override
  String get aboutNoResults => '没有匹配的软件包或字体。';

  @override
  String get aboutTrademarks => '商标声明';

  @override
  String get aboutClient => 'PrismUI 客户端';

  @override
  String get aboutManager => '本机管理器';

  @override
  String get aboutPackage => 'ModAVD 整包';

  @override
  String get aboutApi => '本机 API';

  @override
  String get aboutCopyVersions => '复制版本信息';

  @override
  String get aboutCopied => '已复制';

  @override
  String get aboutCopyFailed => '复制失败';

  @override
  String get managerUpdate => 'ModAVD 整包更新';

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
  String get acceptAndDownload => '同意并下载';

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
    return '$root    ·    API v$protocol';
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
  String get themeStyle => '界面风格';

  @override
  String get themeStyleHint => '在默认 Fluent 风格与 ModAVDManager 原版暖色主题之间切换。';

  @override
  String get themeStyleFluent => 'Fluent（默认）';

  @override
  String get themeStyleClassic => 'ModAVDManager 原版';

  @override
  String get classicInstances => '实例';

  @override
  String get classicNewInstance => '新建实例';

  @override
  String get classicNewFirstInstance => '新建第一台实例';

  @override
  String get classicEmptyTitle => '还没有实例';

  @override
  String get classicEmptyDesc => '实例是一台独立的安卓模拟器，每台可以登录一个游戏账号挂机。';

  @override
  String get classicEmptyHint => '新建时会在后台开机做完初始化再关机，一般要几分钟。';

  @override
  String get classicFeedback => '问题反馈';

  @override
  String get classicSettings => '设置';

  @override
  String get classicShow => '显示';

  @override
  String get classicCardView => '卡片';

  @override
  String get classicListView => '列表';

  @override
  String get classicCopyAdb => '复制 ADB 地址';

  @override
  String get classicNotBooted => '未开机';

  @override
  String get classicBoot => '开机';

  @override
  String get classicShutDown => '关机';

  @override
  String get classicBooting => '开机中';

  @override
  String get classicCreating => '新建中';

  @override
  String get classicCreateFailed => '新建失败';

  @override
  String get classicBootFailed => '开机失败';

  @override
  String classicCores(int count) {
    return '$count 核';
  }

  @override
  String classicDiskShort(String gb) {
    return '盘 $gb GB';
  }

  @override
  String classicDiskFull(String gb) {
    return '数据盘 $gb GB';
  }

  @override
  String classicUsedShort(String size) {
    return '占 $size';
  }

  @override
  String classicUsedFull(String size) {
    return '占用磁盘 $size';
  }

  @override
  String classicCfgFull(String cpu, String mem, String fps) {
    return '$cpu 核 CPU · 内存 $mem · 帧率 $fps Hz';
  }

  @override
  String get classicViewLogs => '查看日志';

  @override
  String get classicSettingsEllipsis => '设置…';

  @override
  String get classicProxyEllipsis => '按应用走代理…';

  @override
  String get classicKeymapEllipsis => '按键映射…';

  @override
  String get classicHeadlessTip => '无头：命令行开的，没有窗口，可以在这里关机';

  @override
  String get classicKernelSUTip => '已配置 KernelSU';

  @override
  String classicAndroidNewEngine(int version) {
    return 'Android $version · 新引擎（预览）';
  }

  @override
  String get classicEngineUnknown => '引擎不明';

  @override
  String get classicOpenViewerTip => '实时画面，可以点按';

  @override
  String get classicStartToViewTip => '开机后才能看画面';

  @override
  String get classicFetchingFrame => '正在取画面…';

  @override
  String get classicSoftwareRenderer => '软件渲染：显卡驱动不可用，游戏会卡';

  @override
  String get classicSoftwareRendererSetting => '软件渲染：游戏会卡';

  @override
  String get classicDiagnosticsMode => '诊断模式';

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
  String get linuxPackage => 'Linux x64 整包';

  @override
  String get linuxPackageHint =>
      '从 GitHub 下载 ModAVD 整包。安装后管理器会自动重启，保留 SDK、实例和设置。';

  @override
  String get linuxPreviewHint => '首次请从 ModAVD 发布页下载 Linux x64 整包。';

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
  String get ccdAffinity => '单 CCD 绑核';

  @override
  String get ccdOffHint => '交给 Windows 调度。恢复仍由管理器控制的虚拟核线程范围。';

  @override
  String get ccdOff => '关闭 · 系统调度';

  @override
  String get ccdAuto => '自动均衡 · 按负载选择';

  @override
  String ccdChoice(int id, int cores) {
    return 'CCD $id · $cores 个物理核';
  }

  @override
  String get ccdHint => '手动或自动均衡只调整虚拟核线程。切换默认策略需要冷启动。';

  @override
  String get ccdAutoHint => '按共享三级缓存分组。负载持续不均时切换，至少间隔 30 秒。';

  @override
  String ccdCpus(String cpus) {
    return '逻辑处理器 $cpus。';
  }

  @override
  String get ccdUnavailable => '此主机无法使用已保存的组。选择默认可清除旧设置。';

  @override
  String get ccdUnconfirmed => '尚未确认绑定。保存后稍等片刻再刷新。';

  @override
  String ccdActive(int id, int count) {
    return '已绑定 CCD $id · $count 个虚拟核线程';
  }

  @override
  String get ccdDefault => '默认 · 沿用开机调度';

  @override
  String get ccdDefaultHint => '沿用管理器的进程调度策略。切换到默认或离开默认后，请关机再启动。';

  @override
  String ccdCacheChoice(int id, int cores, int cache) {
    return 'CCD $id · $cores 核 · $cache MiB L3';
  }

  @override
  String get graphicsBackend => '图形后端';

  @override
  String get graphicsBackendHint =>
      '默认用 Vulkan。OpenGL 会在下次冷启动时加载 KernelSU，允许安卓 ADB shell 获取 root 权限。已填的 GPU 名称仅在 Vulkan 档生效。';

  @override
  String get openGLUnavailable =>
      'OpenGL 需要通过校验的 KernelSU 组件。请检查组件和实例是否禁用了 KernelSU。';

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

  @override
  String get flutterUiClient => 'PrismUI';

  @override
  String flutterUiVersion(String version) {
    return 'PrismUI 客户端 v$version';
  }

  @override
  String get flutterUiUpdateHint =>
      '独立桌面前端。可从 GitHub Releases 检查 PrismUI 自身更新。';

  @override
  String flutterUiUpdateAvailable(String tag) {
    return '发现新版 PrismUI：$tag';
  }

  @override
  String get flutterUiUpToDate => 'PrismUI 已是最新版本。';

  @override
  String get openDownloadPage => '打开下载页';

  @override
  String get updateReleaseChannel => '更新通道';

  @override
  String get updateReleaseChannelHint => '选择正式版，或提前接收预览版更新。';

  @override
  String get releaseChannelStable => '正式版';

  @override
  String get releaseChannelBeta => '预览版';

  @override
  String get updateProxy => '更新代理';

  @override
  String get updateProxyHint => '仅用于 ModAVD 更新下载的代理地址，留空则恢复自动模式。';

  @override
  String get githubMirror => 'GitHub 镜像';

  @override
  String get githubMirrorHint => '自定义 GitHub 下载镜像地址，留空则恢复自动选择。';

  @override
  String get restoreAutomatic => '恢复自动';

  @override
  String get usageStatistics => '使用统计';

  @override
  String get usageStatisticsHint => '开机后上报匿名使用统计，帮助改进 ModAVD 兼容性。';

  @override
  String get hostGpu => '宿主机显卡';

  @override
  String get nextTranslator => 'ARM 转译层';

  @override
  String get frameGeneration => '补帧（实验）';

  @override
  String get frameMultiplier => '补帧倍率';

  @override
  String get superResolution => '超分辨率（实验）';

  @override
  String get frameGenerationComponents => '补帧组件（实验）';

  @override
  String get uninstall => '卸载';

  @override
  String get removed => '已卸载';

  @override
  String frameGenLicenseTitle(String name) {
    return '$name 许可协议';
  }

  @override
  String removeFrameGenTitle(String name) {
    return '卸载 $name';
  }

  @override
  String removeFrameGenWarning(String name) {
    return '确认删除已下载的 $name 运行库？如有模拟器窗口正在使用，请先关闭窗口。';
  }

  @override
  String get nextMacWelcomeAppearance => '这里的设置只用于欢迎页。连接后使用工作区的外观与语言。';

  @override
  String get nextMacChooseWorkspace => '选择工作区';

  @override
  String get nextMacUnavailable => '未找到可用的工作区。请重新选择包含 mas-avd.json 的可信目录。';

  @override
  String get nextMacPorts => '实例端口不可用，请检查工作区的端口配置。';

  @override
  String get nextMacTimeout => '等待超时。操作可能仍在进行，请刷新后再试。';

  @override
  String get nextMacSettingsError => '未能打开 Android 设置，请检查实例状态。';

  @override
  String get nextMacGameError => '游戏未启动。请检查 Android 包名、启动页和安装状态。';

  @override
  String get nextMacWrongPackage => '所选 APK 与游戏包名不符，未安装。';

  @override
  String get nextMacExistsPackage => '游戏已安装，未覆盖。请重新打开游戏。';

  @override
  String get nextMacApkError => '请选择不超过 4 GiB 的本地单个 APK 文件，不支持符号链接。';

  @override
  String get nextMacQuery => '无法确认游戏安装状态，已停止安装。请检查实例后重试。';

  @override
  String get nextMacNeedsInstall => '未找到游戏。请重新添加并选择官方 Android APK。';

  @override
  String get nextMacUnsupported => '当前实例或管理器不支持这项操作。';

  @override
  String get nextMacExportError => '导出失败。请确认实例已开机，选择可写且不含空格或特殊符号的目录。';

  @override
  String get nextMacExists => '同名连接已存在，请选择其他目录。';

  @override
  String get nextMacPreferences => '未能读写本机偏好或快捷方式，请检查应用支持目录的权限。';

  @override
  String get nextMacFailed => '操作未完成，请刷新后检查实例状态。';

  @override
  String get nextMacHeadless => '无头启动';

  @override
  String get nextMacOpenWindow => '打开窗口';

  @override
  String get nextMacShow => '显示窗口';

  @override
  String get nextMacHide => '隐藏窗口';

  @override
  String get nextMacDetach => '分离窗口';

  @override
  String get nextMacAndroid => 'Android 设置';

  @override
  String get nextMacNewWindow => '启动并打开窗口';

  @override
  String get nextMacInstallWarning =>
      '普通安装可能覆盖同名应用。请确认文件来源和目标实例。添加 PlayCover 游戏时请使用“添加游戏”。';

  @override
  String get nextMacGames => '游戏';

  @override
  String get nextMacAddGame => '添加游戏';

  @override
  String get nextMacStartingGame => '正在检查并启动游戏…';

  @override
  String get nextMacLegacy => '原实例已移除或重建。快捷方式不会转交给复用该编号的新实例。';

  @override
  String get nextMacRemoveGame => '移除快捷方式';

  @override
  String get nextMacInstalled => '已安装的安卓游戏';

  @override
  String get nextMacPackage => '包名或包名/启动页';

  @override
  String get nextMacGameName => '游戏名称';

  @override
  String get nextMacNoPlayCover => '未发现可识别的 PlayCover 游戏。仍可添加已安装的安卓游戏。';

  @override
  String get nextMacArknights => '明日方舟';

  @override
  String get nextMacEndfield => '明日方舟：终末地';

  @override
  String get nextMacReverse => '重返未来：1999';

  @override
  String get nextMacKeepSession => '保留 PlayCover 当前会话';

  @override
  String get nextMacSessionHint =>
      '暂未确认有官方免登录迁移方式。当前会话和本地存档将保留在 PlayCover，ModAVD 不会读取或复制它们。';

  @override
  String get nextMacConsent => '我选择使用独立的安卓客户端，接受重新登录';

  @override
  String get nextMacCheckGame =>
      '已安装则直接打开。缺少游戏时，只会按包名首次安装你选择的 APK。请从游戏官网获取文件，包名不能证明发布者身份。';

  @override
  String get nextMacOfficial => '游戏官网';

  @override
  String get nextMacApk => '选择本地 APK';

  @override
  String get nextMacClearApk => '取消选择';

  @override
  String get nextMacPlay => '添加并启动';

  @override
  String get nextMacMaa => 'Maa 连接';

  @override
  String get nextMacExport => '导出连接';

  @override
  String get nextMacMaaTip =>
      '为 maa-cli、MaaEnd 和 M9A 生成仅供本机使用的连接。只把 ADB 交给可信工具。';

  @override
  String get nextMacCopyAdb => '复制 ADB 路径';

  @override
  String get nextMacCopySerial => '复制序列号';

  @override
  String get nextMacMaaHelp =>
      '将同名 JSON 放入 maa-cli 的 profiles 目录。MaaEnd 和 M9A 可新建 ADB 控制器并填写下方两项。MaaFramework.json 仅供对照。';

  @override
  String nextMacInstance(String name) {
    return '目标实例为 $name';
  }

  @override
  String clUnitSets(int n) {
    return '$n 台';
  }

  @override
  String clUnitSetsCount(int n) {
    return '$n 台';
  }

  @override
  String clUnitApps(int n) {
    return '$n 个应用';
  }

  @override
  String clUnitCore(int n) {
    return '$n 核';
  }

  @override
  String clUnitFps(int n) {
    return '$n 帧';
  }

  @override
  String get clUnitDef => '默认';

  @override
  String get clUnitMemLow => '4 GB 以下，可能影响游戏运行';

  @override
  String get clUnitMemStd => '4 GB 及以上';

  @override
  String get clUnitStd => '标准';

  @override
  String get clUnitHigh => '高帧率';

  @override
  String clTimeSec(int n) {
    return '剩余约 $n 秒';
  }

  @override
  String clTimeMin(int n) {
    return '剩余约 $n 分钟';
  }

  @override
  String clTimeNeedSec(int n) {
    return '约需 $n 秒';
  }

  @override
  String clTimeNeedMin(int n) {
    return '约需 $n 分钟';
  }

  @override
  String clDurSec(int sec) {
    return '$sec 秒';
  }

  @override
  String clDurMinSec(int m, int s) {
    return '$m 分 $s 秒';
  }

  @override
  String clDurMin(int m) {
    return '$m 分钟';
  }

  @override
  String clDurHourMin(int h, int m) {
    return '$h 小时 $m 分';
  }

  @override
  String get clActBoot => '开机';

  @override
  String get clActStop => '关机';

  @override
  String get clActReboot => '重新开机';

  @override
  String get clActBare => '后台开机';

  @override
  String get clActCancel => '取消';

  @override
  String get clActCancelBoot => '取消开机';

  @override
  String get clActCancelNew => '取消新建';

  @override
  String get clActView => '查看画面';

  @override
  String get clActResume => '继续新建';

  @override
  String get clActMend => '恢复并开机';

  @override
  String get clActUnbridge => '停用并开机';

  @override
  String get clActDel => '删除';

  @override
  String get clActFolder => '打开文件夹';

  @override
  String get clActLog => '导出日志';

  @override
  String get clActGetComp => '下载组件';

  @override
  String get clActHow => '查看帮助';

  @override
  String get clActWhy => '查看原因';

  @override
  String get clActRetry => '重试';

  @override
  String get clActRelink => '重新连接';

  @override
  String get clActMore => '更多';

  @override
  String get clActForce => '强制关机';

  @override
  String get clActDetail => '查看详情';

  @override
  String get clActGot => '知道了';

  @override
  String get clActUndo => '撤销';

  @override
  String get clActDone => '完成';

  @override
  String get clActSave => '保存';

  @override
  String get clActDiscard => '不保存';

  @override
  String get clActBack => '返回';

  @override
  String get clActFold => '收起';

  @override
  String get clActWin => '打开窗口';

  @override
  String get clActWinOff => '后台运行';

  @override
  String get clActAdd => '添加';

  @override
  String get clActOpen => '打开';

  @override
  String get clActRename => '重命名';

  @override
  String get clActClear => '清除';

  @override
  String get clActCopy => '复制';

  @override
  String get clActStopBoot => '停止开机';

  @override
  String get clValOn => '已开启';

  @override
  String get clValOff => '已关闭';

  @override
  String get clValEnabled => '已启用';

  @override
  String get clValDisabled => '未启用';

  @override
  String get clValYes => '已安装';

  @override
  String get clValPart => '安装不完整';

  @override
  String get clValNo => '未安装';

  @override
  String get clValBroken => '无法连接';

  @override
  String get clValFailed => '更新失败';

  @override
  String get clValUnused => '已停用';

  @override
  String get clValNoKey => '未设置';

  @override
  String get clStOn => '运行中';

  @override
  String get clStOff => '已关机';

  @override
  String get clStBoot => '正在开机';

  @override
  String get clStStop => '正在关机';

  @override
  String get clStGrace => '3 秒后关机';

  @override
  String get clStCreate => '正在新建';

  @override
  String get clStCreateN => '新建未完成';

  @override
  String get clStFail => '开机失败';

  @override
  String get clStBootPart => '开机未完成';

  @override
  String get clStOld => '版本过旧';

  @override
  String get clStBridge => '执行桥更新失败';

  @override
  String get clStBusy => '正在处理';

  @override
  String get clStLoading => '正在加载画面';

  @override
  String get clStLoadBad => '画面加载失败';

  @override
  String get clPageComp => '组件';

  @override
  String get clPageLic => '许可协议';

  @override
  String get clPageFeed => '问题反馈';

  @override
  String get clPageSet => '设置';

  @override
  String get clPageCreate => '新建实例';

  @override
  String get clPageBatch => '批量设置';

  @override
  String get clPageApps => '应用';

  @override
  String get clPageImport => '导入游戏';

  @override
  String get clPageKeymap => '按键映射';

  @override
  String get clPageProxy => '应用代理';

  @override
  String get clPageDisk => '存储空间';

  @override
  String get clPageBoss => '老板键';

  @override
  String get clPageModel => '机型';

  @override
  String get clPageClone => '复制实例';

  @override
  String get clPageRoot => '应用 root 权限';

  @override
  String get clPageKsu => 'KernelSU';

  @override
  String get clPagePlay => 'Play 商店';

  @override
  String get clPageGles => 'OpenGL ES 版本';

  @override
  String get clPageBridge => '执行桥⁠';

  @override
  String get clPageTranslator => 'ARM64 转译层';

  @override
  String get clPageInstaller => '应用安装器';

  @override
  String get clPageInfo => '实例信息';

  @override
  String get clPageVendor => '从其他模拟器导入';

  @override
  String get componentManager => '组件管理';

  @override
  String get moreManagerSettings => '更多设置';

  @override
  String get recordingsDescription => '查看、编辑和导出录制的操作。';

  @override
  String get profileFiles => '方案文件与支持的操作';

  @override
  String get keymapAutomation => '自动化操作';

  @override
  String get keymapProfiles => '按键方案';

  @override
  String get profileConversion => '预览和转换方案';

  @override
  String get keymapManageProfiles => '方案管理';

  @override
  String get clPageMacro => '宏⁠';

  @override
  String get clTopUpdate => '可更新';

  @override
  String clTopNewer(String version) {
    return '有新版本 ModAVD $version';
  }

  @override
  String get clTopLook => '外观';

  @override
  String get clTopSys => '跟随系统';

  @override
  String get clTopLight => '浅色';

  @override
  String get clTopDark => '深色';

  @override
  String get clTopWindow => '窗口控制';

  @override
  String get clTopMin => '最小化';

  @override
  String get clTopMax => '最大化';

  @override
  String get clTopRestore => '还原';

  @override
  String get clTopClose => '关闭';

  @override
  String get clTopHome => '在浏览器中打开项目主页';

  @override
  String get clTopInst => '实例';

  @override
  String get clTopLayout => '布局';

  @override
  String get clTopArrange => '排列窗口';

  @override
  String get clTopPick => '多选';

  @override
  String get clTopFull => '实例已达上限（9 台）';

  @override
  String get clTopFullWhy => '实例已达上限（9 台），删除不需要的实例后才能新建';

  @override
  String get clLayoutAuto => '自动排列';

  @override
  String get clLayoutAutoNote => '自动调整卡片大小';

  @override
  String get clLayoutFree => '自定义排列';

  @override
  String get clLayoutFreeNote => '拖动卡片调整位置和大小';

  @override
  String get clLayoutList => '列表';

  @override
  String get clLayoutListNote => '每行显示一台';

  @override
  String get clLayoutAll => '统一卡片大小';

  @override
  String get clLayoutGrip => '拖动调整大小';

  @override
  String clLayoutSized(String name, String size) {
    return '「$name」的卡片大小已改为「$size」';
  }

  @override
  String clLayoutMoved(String name, int n) {
    return '「$name」已移到第 $n 位';
  }

  @override
  String clLayoutAllSized(String size) {
    return '所有卡片的大小已改为「$size」';
  }

  @override
  String clLayoutWindows(int n) {
    return '已排列 $n 个窗口';
  }

  @override
  String get clLayoutWindows2 => '同一显示器上至少打开 2 个窗口后才能排列';

  @override
  String get clSizeTitle => '卡片大小';

  @override
  String get clSizeS => '小';

  @override
  String get clSizeM => '中';

  @override
  String get clSizeL => '大';

  @override
  String get clSizeX => '特大';

  @override
  String clMultiPicked(int n) {
    return '已选择 $n 台';
  }

  @override
  String get clMultiAll => '全选';

  @override
  String get clMultiNone => '取消全选';

  @override
  String get clMultiDelOn => '关机后才能删除';

  @override
  String get clMultiDelBusy => '当前操作完成后才能删除';

  @override
  String get clMultiUnsaved => '修改未保存';

  @override
  String clMultiAskOne(String name) {
    return '删除「$name」？';
  }

  @override
  String clMultiAskTwo(String a, String b) {
    return '删除「$a」「$b」？';
  }

  @override
  String clMultiAskMany(String name, int n) {
    return '删除「$name」等 $n 台？';
  }

  @override
  String get clMultiAsk => '实例中的全部数据将一并删除，且无法恢复';

  @override
  String clMultiAskLive(int n) {
    return '实例中的全部数据将一并删除，且无法恢复。$n 台尚未关机，将跳过。';
  }

  @override
  String clMultiAskBusy(int n) {
    return '实例中的全部数据将一并删除，且无法恢复。$n 台正在执行其他操作，将跳过。';
  }

  @override
  String clMultiAskBoth(int n) {
    return '实例中的全部数据将一并删除，且无法恢复。$n 台当前无法删除，将跳过。';
  }

  @override
  String get clMultiDeleting => '正在删除';

  @override
  String clMultiDeleted(int n) {
    return '已删除 $n 台';
  }

  @override
  String clMultiFailedOne(String name) {
    return '无法删除「$name」';
  }

  @override
  String clMultiFailedMany(int n) {
    return '$n 台无法删除';
  }

  @override
  String get clMultiAllOn => '所选实例均已开机';

  @override
  String get clMultiAllOff => '所选实例均已关机';

  @override
  String get clMultiCantOn => '所选实例当前无法开机，请查看各实例的状态';

  @override
  String get clMultiCantOff => '所选实例当前无法关机，请查看各实例的状态';

  @override
  String clMultiOnSame(int n, int rest) {
    return '$n 台正在开机，另外 $rest 台已在运行';
  }

  @override
  String clMultiOnSkip(int n, int rest) {
    return '$n 台正在开机，已跳过 $rest 台';
  }

  @override
  String clMultiOffSame(int n, int rest) {
    return '$n 台正在关机，另外 $rest 台已关机';
  }

  @override
  String clMultiOffSkip(int n, int rest) {
    return '$n 台正在关机，已跳过 $rest 台';
  }

  @override
  String get clGateAny => '暂时无法开机，请在「组件」中查看原因';

  @override
  String get clGateGet => '缺少必需组件，请先下载';

  @override
  String get clGateImage => '缺少安卓 14 系统镜像，此镜像已不再提供下载';

  @override
  String get clGateEngine => '模拟器文件不完整，请重新安装或更新 ModAVD';

  @override
  String get clGateEngineT => '模拟器文件不完整';

  @override
  String get clGateEngineX => '请重新安装或更新 ModAVD，仅下载组件无法解决此问题';

  @override
  String get clSetName => '名称';

  @override
  String get clSetPerf => '性能';

  @override
  String get clSetMem => '内存';

  @override
  String get clSetCpu => '处理器';

  @override
  String get clSetFps => '帧率';

  @override
  String get clSetFpsBad => '已保存的帧率无效，请重新选择';

  @override
  String get clSetGpu => '显卡';

  @override
  String get clSetGpuLoading => '正在读取显卡列表';

  @override
  String get clSetGpuLoadingItem => '已保存的显卡（正在检测）';

  @override
  String get clSetGpuMissingItem => '已保存的显卡（当前不可用）';

  @override
  String get clSetGpuMissing => '已保存的显卡当前不可用，本次启动将使用「自动」选择；可切回「自动」或重新选择';

  @override
  String get clSetGpuNone => '未找到可用的物理显卡，本次启动将使用「自动」选择';

  @override
  String get clSetGpuReadFailed => '未能读取显卡列表，本次启动将使用「自动」选择';

  @override
  String clSetGpuReadFailedDetail(String error) {
    return '$error。本次启动将使用「自动」选择。';
  }

  @override
  String get clSetDisp => '显示';

  @override
  String get clSetRes => '分辨率';

  @override
  String get clSetCustom => '自定义';

  @override
  String get clSetWidth => '宽度';

  @override
  String get clSetHeight => '高度';

  @override
  String get clSetDimensions => '宽 × 高';

  @override
  String get clSetBadDimensions => '宽高须为 160 到 4096 的偶数，宽度不能小于高度';

  @override
  String get clSetResTip => '如果使用自动化工具，请将工具中的分辨率改为相同的值';

  @override
  String get clSetDpi => '显示大小（DPI）';

  @override
  String get clSetDir => '方向';

  @override
  String get clSetLand => '横屏';

  @override
  String get clSetPort => '竖屏';

  @override
  String get clSetSnd => '声音';

  @override
  String get clSetSndOn => '始终开启';

  @override
  String get clSetSndWin => '窗口打开时';

  @override
  String get clSetSndOff => '关闭⁠';

  @override
  String get clSetSndTip => '后台运行时不播放声音';

  @override
  String get clSetRun => '运行';

  @override
  String get clSetKeep => '保持应用运行';

  @override
  String get clSetKeepNote => '开启后，切换到其他应用时，原来的应用会继续运行，不会在 1 分钟后自动关闭';

  @override
  String get clSetSmart => '智能优化内存';

  @override
  String get clSetSmartNote => '减少内存占用，但游戏可能出现卡顿';

  @override
  String get clSetShowFps => '显示帧率';

  @override
  String get clSetPicture => '窗口画面';

  @override
  String get clSetFrames => '补帧（测试）';

  @override
  String get clSetFramesNote =>
      '补帧使画面更流畅，超分辨率将画面放大。两者仅改变窗口中看到的画面，不提高安卓中的帧率，截图不变，对自动化脚本无作用。';

  @override
  String get clSetFramesDlss => 'DLSS 约多占用 1.4 GB 内存，且仅在窗口位于前台时补帧';

  @override
  String clSetFramesMiss(String name) {
    return '需要先下载 $name 组件';
  }

  @override
  String clSetFramesCant(String name) {
    return '此电脑的显卡不支持 $name';
  }

  @override
  String get clSetTimes => '补帧倍率';

  @override
  String clSetTimesOf(int n) {
    return '$n 倍';
  }

  @override
  String get clSetLarger => '超分辨率（测试）';

  @override
  String get clSetDiag => '诊断模式';

  @override
  String get clSetDiagNote => '记录更详细的日志，其中可能包含账号信息';

  @override
  String clSetDiagAsk(int n, String size) {
    return '关闭后将清理 $n 个日志文件（$size），且无法恢复';
  }

  @override
  String get clSetDiagYes => '关闭并清理';

  @override
  String clSetDiagDone(String size) {
    return '已关闭诊断模式，并清理 $size 日志';
  }

  @override
  String get clSetDiagOff => '已关闭诊断模式';

  @override
  String get clSetDiagBad => '无法读取要清理的日志，请稍后重试';

  @override
  String get clSetSys => '系统';

  @override
  String get clSetGfx => '图形后端';

  @override
  String get clSetGfxNote =>
      '选择 OpenGL 后会加载 KernelSU，安卓的 adb shell 将获得 root 权限';

  @override
  String get clSetAuto => '自动';

  @override
  String get clSetForceOff => '开机后才能使用';

  @override
  String get clSetForceAsk => '强制关机会立即结束实例，可能丢失最近几秒的数据。请仅在实例无响应时使用。';

  @override
  String clSetDelAsk(String name) {
    return '将删除「$name」及其中的游戏、登录状态等全部数据，且无法恢复';
  }

  @override
  String get clSetDelBoot => '此实例正在开机，停止开机后才能删除';

  @override
  String clSaveChanged(int n) {
    return '$n 项修改尚未保存';
  }

  @override
  String get clSaveOk => '已保存';

  @override
  String get clSaveNext => '已保存，下次开机后生效';

  @override
  String get clSaveTagNext => '下次开机后生效';

  @override
  String get clSaveTagWin => '重新打开窗口后生效';

  @override
  String get clInstallerOwn => '安卓自带';

  @override
  String get clInstallerOn => '将在下次开机时安装，首次需要多重启 1 次';

  @override
  String get clInstallerOff => '将在下次开机时卸载 InstallerX，并删除它的设置。已安装的应用不受影响。';

  @override
  String get clInstallerLater => '将在下次开机时安装';

  @override
  String get clInstallerBack => '将在下次开机时卸载 InstallerX';

  @override
  String get clInstallerBoot =>
      '上次使用 InstallerX 时无法开机，已恢复安卓自带的安装器。可以重新选择 InstallerX 重试。';

  @override
  String get clInstallerBad =>
      'InstallerX 安装失败，已使用安卓自带的安装器。可以重新选择 InstallerX 重试。';

  @override
  String get clInstallerWhyKsuOff => '需要启用 KernelSU，当前使用安卓自带的安装器';

  @override
  String get clInstallerWhyMissing => '缺少 InstallerX 组件，当前使用安卓自带的安装器';

  @override
  String get clInstallerWhyInvalid => 'InstallerX 组件未通过校验，当前使用安卓自带的安装器';

  @override
  String get clInstallerWhyDisabled =>
      'InstallerX 模块已在 KernelSU 中停用，当前使用安卓自带的安装器。可以重新选择 InstallerX 启用。';

  @override
  String get clInstallerWhyBootUnfinished =>
      '连续几次未完成开机，本次使用安卓自带的安装器，下次开机恢复使用 InstallerX';

  @override
  String get clInstallerWhyConflict =>
      'InstallerX 与其他 KernelSU 模块冲突，当前使用安卓自带的安装器';

  @override
  String get clMenuApk => '安装 APK…';

  @override
  String get clMenuWait => '开机或关机完成后可用';

  @override
  String get clMenuTaken => '当前操作完成后可用';

  @override
  String get clMenuMended => '恢复执行桥后可用';

  @override
  String get clMenuKsu => '需要启用 KernelSU';

  @override
  String get clMenuImportOff => '开机后才能导入';

  @override
  String get clPartWait => '正在开机，完成后即可使用';

  @override
  String get clPartSaving => '保存数据并关机';

  @override
  String get clPartCancel => '取消';

  @override
  String get clPartClose => '关闭';

  @override
  String get clPartRoom => '磁盘空间不足';

  @override
  String clPartRoomOn(String need, String left, String drive) {
    return '需要 $need，$drive 盘仅剩 $left。请清理 $drive 盘后重试。';
  }

  @override
  String clPartRoomAny(String need, String left) {
    return '需要 $need，磁盘仅剩 $left。请清理磁盘后重试。';
  }

  @override
  String get clDraftTitle => '新实例';

  @override
  String get clDraftAll => '全部选项';

  @override
  String get clDraftName => '输入名称';

  @override
  String get clDraftMake => '新建';

  @override
  String clDraftMakeN(int n) {
    return '新建 $n 台';
  }

  @override
  String clDraftAuto(String name) {
    return '默认名称：$name';
  }

  @override
  String clDraftLimit(int n) {
    return '上限 $n GB';
  }

  @override
  String get clDraftEnc => '加密';

  @override
  String get clStorageName => '实例存放位置';

  @override
  String get clStoragePlaceholder => '留空使用默认位置';

  @override
  String get clStorageTip =>
      '填写此电脑上已有文件夹的完整路径。文件夹需位于本机 NTFS 或 ReFS 磁盘上且在 ModAVD 安装位置之外，每台实例会使用单独的子文件夹。';

  @override
  String get clStorageKeys => '在 Windows 上，存放在安装位置以外的实例暂时无法使用或编辑按键映射';

  @override
  String get clStorageMoved => '安装位置已更改';

  @override
  String get clStorageOriginal => '请从原安装位置打开 ModAVD';

  @override
  String get clStorageUnfinished => '删除未完成';

  @override
  String get clStorageResume => '继续删除';

  @override
  String get clStorageRetry => '请关闭占用实例文件夹的程序后重试';

  @override
  String clStorageResumeAsk(String name) {
    return '将删除「$name」的实例文件夹并释放编号，且无法恢复';
  }

  @override
  String get clStorageForget => '移除登记';

  @override
  String clStorageAsk(String name) {
    return '只移除「$name」在本机的登记并释放编号，不会改动外部文件夹中的任何数据。移除后无法自动恢复登记。';
  }

  @override
  String get clStorageForgetting => '正在移除登记';

  @override
  String clStorageForgotten(String name) {
    return '已移除「$name」的登记';
  }

  @override
  String get clStorageOff => '无法访问实例文件夹';

  @override
  String get clStorageCheck => '请检查磁盘并将实例文件夹恢复到原位置';

  @override
  String get clStorageTotal => '已占用的空间包含安装位置以外的实例，剩余空间仅指安装位置所在的磁盘';

  @override
  String get clCreateCant => '暂时无法新建';

  @override
  String get clCreateImage => '下载系统镜像（2.2 GB）后才能新建';

  @override
  String get clCreateVirt => '开启后才能新建';

  @override
  String get clCreateFull => '删除不需要的实例后才能新建';

  @override
  String get clCreateCount => '数量';

  @override
  String get clCreateLess => '减少 1 台';

  @override
  String get clCreatePlus => '增加 1 台';

  @override
  String get clCreateSeveral => '将依次新建，名称后自动添加序号';

  @override
  String get clCreateMax => '上限';

  @override
  String get clCreateGrow => '新建后只能增大';

  @override
  String get clCreateFixed => '新建后无法更改';

  @override
  String get clCreateEnc => '数据加密';

  @override
  String get clCreateEncNote => '加密保存此实例的数据，新建后无法更改';

  @override
  String get clCreateTip => '性能和显示选项在新建后可以修改。关闭管理器窗口不影响新建。';

  @override
  String get clBatchEmpty => '请先在左侧选择实例';

  @override
  String get clBatchCant => '所选实例当前无法更改设置，请查看各实例的状态';

  @override
  String get clBatchMixed => '多个值';

  @override
  String get clBatchLost => '请重新选择';

  @override
  String clBatchLostWhy(String names) {
    return '部分所选实例不支持已选择的值，请重新选择$names';
  }

  @override
  String clBatchUndo(String name) {
    return '撤销对「$name」的修改';
  }

  @override
  String get clBatchNotOld => '不适用于安卓 14 实例';

  @override
  String clBatchSum(int n, String said) {
    return '$n 台：$said';
  }

  @override
  String clBatchMem(String n) {
    return '内存 $n GB';
  }

  @override
  String clBatchCpu(int n) {
    return '处理器 $n 核';
  }

  @override
  String clBatchFps(int n) {
    return '帧率 $n 帧';
  }

  @override
  String clBatchRes(int n) {
    return '分辨率 ${n}p';
  }

  @override
  String clBatchDpi(int n) {
    return '显示大小 $n';
  }

  @override
  String clBatchLater(int n) {
    return '$n 台正在运行，下次开机后生效';
  }

  @override
  String clBatchDone(int n) {
    return '已修改 $n 台';
  }

  @override
  String clBatchDoneOn(int n, int on) {
    return '已修改 $n 台，其中 $on 台重启后生效';
  }

  @override
  String clBatchFailedOne(String name) {
    return '无法保存「$name」的设置';
  }

  @override
  String clBatchFailedMany(int n) {
    return '$n 台的设置无法保存';
  }

  @override
  String clBatchSized(int n, String size) {
    return '$n 张卡片的大小已改为「$size」';
  }

  @override
  String get clBatchAgain => '立即重启';

  @override
  String clBatchAsk(int n) {
    return '将重启 $n 台实例';
  }

  @override
  String get clBatchAskSave => '请先保存游戏进度';

  @override
  String get clBatchAskTime => '约需几分钟';

  @override
  String get clBatchYes => '重启';

  @override
  String clBatchRestartUnknown(String name) {
    return '无法确认「$name」的关机结果';
  }

  @override
  String get clBatchRestartByHand => '未自动开机。请查看实例状态，已关机时手动开机。';

  @override
  String get clRootOn => '应用可以申请 root 权限';

  @override
  String get clRootOnNote => '请在实例的 KernelSU 应用中选择要授权的应用';

  @override
  String get clRootOff => '应用无法获取 root 权限';

  @override
  String get clRootSw => '允许应用申请 root 权限';

  @override
  String get clRootWarn => '获得 root 权限的应用可以读取和修改此实例中的全部数据';

  @override
  String get clRootAskOn => '将收回已授予的全部 root 权限，并重启此实例，约需几分钟。请先保存游戏进度。';

  @override
  String get clRootAskOff => '将收回已授予的全部 root 权限';

  @override
  String get clRootYesOn => '收回并重启';

  @override
  String get clRootYesOff => '收回';

  @override
  String get clRootApp => 'KernelSU 应用';

  @override
  String get clRootAppNote => '用于在实例中管理 root 权限';

  @override
  String get clRootAppBad => '无法确认';

  @override
  String get clRootUnread => '无法读取配置文件，当前授权保持不变';

  @override
  String get clRootWrong => '配置无效，当前授权保持不变';

  @override
  String get clRootWrongLeft => '配置无效，无法自动收回授权';

  @override
  String get clRootFix => '请检查 modavd.toml 中 [guest] 下的 next_app_root';

  @override
  String get clRootLeft => 'root 权限尚未收回';

  @override
  String get clRootLeftNote => '将在下次开机时收回';

  @override
  String get clRootAgain => '收回 root 权限';

  @override
  String get clRootBlocked =>
      '需要启用 KernelSU。请将 modavd.toml 中的 next_kernelsu 改为 on 或 auto，然后重新开机。';

  @override
  String get clKsuWarn => '部分游戏检测到 root 后可能无法运行，或封禁账号。启用后，此实例的性能会略有下降。';

  @override
  String get clKsuYes => '启用';

  @override
  String get clKsuNote => '需要重启 2 次，约需几分钟';

  @override
  String get clKsuAsk => '需要先关机，再重启 2 次，约需几分钟。请先保存游戏进度。';

  @override
  String get clKsuAskYes => '关机并启用';

  @override
  String get clKsuAfter => '完成后，此实例会恢复到之前的运行状态';

  @override
  String get clKsuFail => '启用失败';

  @override
  String get clKsuFailNote => '已恢复到启用前的状态，数据不受影响';

  @override
  String get clKsuNeed => '未下载 KernelSU 组件';

  @override
  String get clKsuLeft => '此实例中仍保留 KernelSU 应用和授权记录';

  @override
  String get clKsuMods => '模块';

  @override
  String get clKsuModNone => '暂无模块';

  @override
  String get clKsuModLater => '开机后才能查看已安装的模块';

  @override
  String get clKsuModRead => '正在读取模块';

  @override
  String get clKsuModBad => '无法读取已安装的模块';

  @override
  String get clKsuModAdd => '安装模块…';

  @override
  String get clKsuModTip =>
      '支持 .zip 文件，可以同时选择多个，安装后需要重启 1 次。模块拥有 root 权限，请仅安装来源可信的模块。';

  @override
  String clKsuModAddOn(int n) {
    return '将安装 $n 个模块，需要重启 1 次，约需几分钟。请先保存游戏进度。';
  }

  @override
  String clKsuModAddOff(int n) {
    return '将安装 $n 个模块。将在后台开机完成操作，然后自动关机，约需几分钟。';
  }

  @override
  String get clKsuModAddYes => '安装并重启';

  @override
  String clKsuModDel(String name) {
    return '卸载 $name';
  }

  @override
  String get clKsuModAsk => '卸载后需要重启 1 次，约需几分钟。请先保存游戏进度。';

  @override
  String get clKsuModYes => '卸载并重启';

  @override
  String get clKsuStop => '停用 KernelSU';

  @override
  String get clKsuOffOn => '停用后需要重启 1 次，约需几分钟，应用和数据会保留。请先保存游戏进度。';

  @override
  String get clKsuOffOff => '停用后，应用和数据会保留';

  @override
  String get clKsuOffClean => '将在后台开机完成操作，然后自动关机，约需几分钟。应用和数据会保留。';

  @override
  String get clKsuOffYes => '停用';

  @override
  String get clKsuClean => '同时删除 KernelSU 应用和授权记录（无法恢复），已安装的模块会保留';

  @override
  String get clKsuWipe => '删除保留的数据';

  @override
  String get clKsuWipeOn =>
      '将删除 KernelSU 应用和授权记录，且无法恢复。需要重启 1 次，约需几分钟，请先保存游戏进度。';

  @override
  String get clKsuWipeOff =>
      '将删除 KernelSU 应用和授权记录，且无法恢复。将在后台开机完成操作，然后自动关机，约需几分钟。';

  @override
  String get clPlayNeed => '未下载 Play 商店组件';

  @override
  String get clPlayGet => '前往「组件」下载';

  @override
  String get clPlayNeedOwn => '未导入 Play 商店组件';

  @override
  String get clPlayOwn => '前往「组件」导入';

  @override
  String get clPlayInstall => '安装';

  @override
  String get clPlayAgain => '重新安装';

  @override
  String get clPlayRemove => '卸载';

  @override
  String get clPlayPartNote => '请重新安装或卸载';

  @override
  String get clPlayAskOn => '需要重启 1 次，约需几分钟，期间无法使用此实例。请先保存游戏进度。';

  @override
  String get clPlayAskOff => '将在后台开机完成操作，然后自动关机，约需几分钟';

  @override
  String get clPlayGoneOn =>
      '将卸载 Play 商店、Google Play 服务及其更新，依赖它们的应用可能无法使用。需要重启 1 次，约需几分钟，期间无法使用此实例。请先保存游戏进度。';

  @override
  String get clPlayGoneOff =>
      '将卸载 Play 商店、Google Play 服务及其更新，依赖它们的应用可能无法使用。将在后台开机完成操作，然后自动关机，约需几分钟。';

  @override
  String get clGsfTitle => '登录时提示「设备未经认证」';

  @override
  String get clGsfNeed => '开机后才能获取设备编号';

  @override
  String get clGsfWay1 => '复制此实例的设备编号（GSF ID）';

  @override
  String get clGsfWay2 => '打开 Google 登记页面，使用要登录的账号提交此编号';

  @override
  String get clGsfWay3 => '等待几分钟，重启此实例后再登录';

  @override
  String get clGsfTip => '每台实例的编号不同，需要分别登记';

  @override
  String get clGsfCopied => '已复制';

  @override
  String get clGsfDec => '十进制';

  @override
  String get clGsfHex => '十六进制';

  @override
  String get clGsfHexCopy => '复制十六进制编号';

  @override
  String get clGsfNone => '此实例尚未获得设备编号。请保持联网，等待 1 至 2 分钟后重试。';

  @override
  String get clGsfByHand => '无法写入剪贴板，请手动复制下方的编号';

  @override
  String get clGsfOpened => '已在浏览器中打开登记页面';

  @override
  String clGlesNow(String v) {
    return '当前版本 $v';
  }

  @override
  String get clGlesTip31 =>
      '仅当 Play 商店提示游戏与设备不兼容时，才需要更改为 3.2。更改后实际仍使用 3.1 渲染：使用 Vulkan 的游戏可以运行，必须使用 3.2 的游戏可能无法打开。';

  @override
  String get clGlesTip32 =>
      '如果 Play 商店仍提示不兼容，请在实例的「设置 > 应用 > Google Play 商店 > 存储和缓存」中点击「清空存储空间」。此操作不会退出账号。';

  @override
  String get clGlesAskOn => '需要重启 1 次，约需几分钟。请先保存游戏进度。';

  @override
  String get clGlesAskOff => '将在后台开机完成更改，然后自动关机，约需几分钟';

  @override
  String get clGlesTo32 => '更改为 3.2';

  @override
  String get clGlesTo31 => '恢复为 3.1';

  @override
  String get clBridgeOffNote => '正在使用系统自带的版本';

  @override
  String get clBridgeOffTip => '要重新安装，请在命令行运行 modavd bridge';

  @override
  String get clBridgeFirst => '需要先安装执行桥，请在命令行运行 modavd bridge';

  @override
  String get clBridgeBad => '更新失败，此实例无法开机';

  @override
  String get clBridgeBadNote => '恢复到更新前的版本后即可开机，应用和数据不受影响';

  @override
  String get clBridgeBadNext => '停用并改用系统自带的版本后即可开机，应用和数据不受影响';

  @override
  String get clBridgeBadRetry => '可以重新开机以再次更新，或恢复到更新前的版本。应用和数据不受影响。';

  @override
  String get clBridgeTip =>
      '执行桥用于让手机应用在电脑上运行。如果游戏无法打开或频繁意外退出，可以停用并改用系统自带的版本，应用和数据不受影响。';

  @override
  String get clBridgeNeed => '关机后才能停用';

  @override
  String get clBridgeNeedMend => '关机后才能恢复';

  @override
  String get clBridgeAsk => '停用后，需要通过命令行才能重新安装';

  @override
  String get clKeymapNone => '不启用';

  @override
  String get clKeymapOff => '未启用';

  @override
  String clKeymapUsing(String name) {
    return '正在使用「$name」';
  }

  @override
  String clKeymapKeys(int n) {
    return '$n 个按键';
  }

  @override
  String get clKeymapBoot => '开机后生效';

  @override
  String get clKeymapWinLater => '打开窗口后生效';

  @override
  String get clKeymapNeed => '开机后才能在模拟器窗口中设置按键';

  @override
  String get clKeymapBareOld => '正在后台运行。要显示窗口，请关机后点击「开机」。';

  @override
  String get clKeymapEdit => '在窗口中设置按键';

  @override
  String get clKeymapEditing => '已切换到模拟器窗口，可以在画面上拖动按键';

  @override
  String clKeymapMapOf(int n) {
    return '$n 个按键在画面上的位置';
  }

  @override
  String clKeymapStill(String name) {
    return '窗口仍在使用「$name」，重新打开窗口后更换';
  }

  @override
  String get clKeymapLater => '窗口仍在使用更改前的方案，重新打开窗口后更换';

  @override
  String get clKeymapUnsure => '可以在模拟器窗口的「按键映射」中查看是否已生效';

  @override
  String get clKeymapOldWin => '当前窗口不支持此方案。请更新 ModAVD，然后重新打开窗口。';

  @override
  String get clKeymapRunLoading => '窗口正在读取方案';

  @override
  String get clKeymapRunDisabled => '窗口尚未启用此方案';

  @override
  String get clKeymapRunPaused => '映射已暂停，可以在模拟器窗口的「按键映射」中恢复';

  @override
  String get clKeymapRunGuestStopped => '模拟器已暂停或断开连接';

  @override
  String get clKeymapRunEditing => '正在模拟器窗口中设置按键';

  @override
  String get clKeymapRunText => '正在输入文字，输入完成后恢复映射';

  @override
  String get clKeymapRunIncompatible => '方案的画面与此实例不一致，请在窗口中设置按键时点击「适配当前画面」';

  @override
  String get clKeymapRunUnavailable => '窗口无法读取此方案，请重新打开窗口';

  @override
  String get clKeymapWhich => '使用的方案';

  @override
  String get clKeymapName => '方案名称';

  @override
  String get clKeymapReplace => '从文件替换…';

  @override
  String get clKeymapUnreplace => '撤销替换';

  @override
  String get clKeymapPoints => '查看点位';

  @override
  String get clKeymapFrame => '参考画面';

  @override
  String get clKeymapWidth => '参考宽度';

  @override
  String get clKeymapHeight => '参考高度';

  @override
  String get clKeymapTurn => '参考旋转角度';

  @override
  String get clKeymapFrameBad => '宽度和高度需要是 1 至 16384 的整数';

  @override
  String get clKeymapExp => '导出';

  @override
  String get clKeymapAdd => '新建方案';

  @override
  String get clKeymapBlank => '空白方案';

  @override
  String get clKeymapFile => '从文件导入…';

  @override
  String get clKeymapCopyFrom => '从其他实例复制';

  @override
  String get clKeymapSource => '来源实例';

  @override
  String get clKeymapScheme => '方案';

  @override
  String get clKeymapNoScheme => '来源实例暂无按键方案';

  @override
  String get clKeymapDup => '已有同名方案';

  @override
  String get clKeymapEmpty => '名称不能为空';

  @override
  String get clKeymapFull => '方案已达上限（128 个）';

  @override
  String get clKeymapOff1 => '已停用按键映射';

  @override
  String clKeymapSwitched(String name) {
    return '已切换到方案「$name」';
  }

  @override
  String clKeymapAdded(String name) {
    return '已新建方案「$name」';
  }

  @override
  String get clKeymapHas => '此方案已存在';

  @override
  String clKeymapReplaced(String name) {
    return '已用文件内容替换「$name」';
  }

  @override
  String clKeymapReplacedUse(String name) {
    return '已用文件内容替换「$name」，并停用按键映射';
  }

  @override
  String clKeymapReplaceBack(String name) {
    return '已恢复替换前的「$name」';
  }

  @override
  String clKeymapDeletedUse(String name) {
    return '已删除「$name」，并停用按键映射';
  }

  @override
  String clKeymapExported(String name) {
    return '已导出「$name」';
  }

  @override
  String get clKeymapNewName => '新方案';

  @override
  String get clKeymapBack => '此方案中的 Esc 操作在安卓 17 实例中会执行返回';

  @override
  String get clKeymapCursorSwipe => '滑动到鼠标位置';

  @override
  String get clKeymapCursorHint => '此方案会从指定的起点滑动到按键按下时的鼠标位置';

  @override
  String get clKeymapFit => '方案的参考画面与此实例的分辨率或方向不同，请在窗口中检查按键位置';

  @override
  String clKeymapOmitted(int n) {
    return '从其他模拟器导入时跳过了 $n 个按键';
  }

  @override
  String get clKeymapLocked => '打开模拟器窗口后才能启用和更改';

  @override
  String get clKeymapLockedOld => '当前模拟器版本不支持此方案';

  @override
  String get clKeymapClearWhy => '旧版窗口可能无法读取上次使用的方案。清除选择后请重新打开窗口，方案会保留。';

  @override
  String get clKeymapClear => '清除选择';

  @override
  String clKeymapDelAsk(String name) {
    return '将删除「$name」，且无法恢复';
  }

  @override
  String clKeymapDelAskUse(String name) {
    return '将删除「$name」并停用按键映射，且无法恢复';
  }

  @override
  String get clKeymapCheckNew => '文件中的内容';

  @override
  String clKeymapCheckOver(String name) {
    return '用于替换「$name」的方案';
  }

  @override
  String get clKeymapCheckUse => '替换后将停用按键映射，可以重新选择此方案启用';

  @override
  String clKeymapSize(int n, int w, int h) {
    return '$n 个按键，$w × $h';
  }

  @override
  String get clKeymapUpgrade => '首次使用宏需要升级方案文件，原有方案会先备份。旧版 ModAVD 无法读取升级后的方案。';

  @override
  String get clKeymapUpgradeYes => '备份并升级';

  @override
  String get clKeymapOpenMacro => '其中包含宏，打开模拟器窗口后才能导入';

  @override
  String get clKeymapOpenBack => '其中包含返回操作，打开模拟器窗口后才能导入';

  @override
  String get clKeymapOpenCursor => '其中包含「滑动到鼠标位置」，打开模拟器窗口后才能导入';

  @override
  String get clKeymapNoMacro => '安卓 14 实例不支持宏，无法导入此文件';

  @override
  String get clKeymapTake => '导入';

  @override
  String get clKeymapOver => '替换';

  @override
  String get clKeymapBig => '方案文件不能超过 8 MB';

  @override
  String get clKeymapOneOnly => '用于替换的文件只能包含 1 个方案';

  @override
  String clKeymapImported(int n) {
    return '已导入 $n 个方案';
  }

  @override
  String clKeymapMacrosCount(int n) {
    return '$n 个';
  }

  @override
  String get clKeymapV1 => '恢复升级前的方案';

  @override
  String get clKeymapV1Ask => '将恢复到首次使用宏之前的方案。当前的方案和宏会先备份。';

  @override
  String get clKeymapV1Yes => '备份并恢复';

  @override
  String get clKeymapV1Off => '无法确认当前窗口是否支持此方案。可以停用按键映射并恢复方案，或打开模拟器窗口后重试。';

  @override
  String get clKeymapV1OffYes => '停用并恢复';

  @override
  String get clKeymapV1Done => '已恢复升级前的方案';

  @override
  String get clKeymapV1DoneOff => '已恢复升级前的方案，按键映射已停用';

  @override
  String get clKeymapMoved => '方案已在其他位置更改，已重新读取。请重试。';

  @override
  String get clKeymapUnmoved => '方案已在其他位置更改，无法撤销';

  @override
  String get clKeymapBad => '无法读取按键方案';

  @override
  String get clVendorLd => '雷电';

  @override
  String clVendorSource(String brand, String name) {
    return '$brand · $name';
  }

  @override
  String clVendorNr(int n) {
    return '实例 $n';
  }

  @override
  String get clVendorFrom => '导入来源';

  @override
  String get clVendorAgain => '刷新';

  @override
  String get clVendorReading => '正在读取导入来源';

  @override
  String get clVendorFile => '选择方案文件…';

  @override
  String get clVendorFileTip => '选择文件后，将在下方显示预览';

  @override
  String get clVendorNoSrc => '未检测到 MuMu 或雷电模拟器，可以直接选择方案文件';

  @override
  String get clVendorWhich => '要导入的方案';

  @override
  String get clVendorDef => '默认';

  @override
  String get clVendorNoScheme => '此来源中暂无按键方案';

  @override
  String get clVendorLooking => '正在读取方案';

  @override
  String get clVendorMumu => '暂不支持导入 MuMu 的方案，仅可查看';

  @override
  String clVendorOk(int n) {
    return '可以导入 $n 个按键';
  }

  @override
  String get clVendorNone => '此方案中暂无可导入的按键';

  @override
  String clVendorSkip(int n) {
    return '$n 个按键不支持，将跳过';
  }

  @override
  String get clVendorQwerty => '使用美式键盘布局';

  @override
  String get clVendorQwertyNote =>
      '来源模拟器和此电脑都使用美式键盘布局（QWERTY）时开启，开启后可以导入字母键和数字键';

  @override
  String clVendorBadT(int n) {
    return '不支持的按键（$n 个）';
  }

  @override
  String get clVendorWhyNone => '暂不支持';

  @override
  String get clVendorDetail => '转换详情';

  @override
  String get clVendorDetailNote => '逐项查看和改写，或检查雷电宏文本';

  @override
  String get clVendorDetailOnly => '逐项查看转换结果';

  @override
  String get clVendorFoot => '将添加为新方案，不影响当前方案';

  @override
  String clVendorYes(int n) {
    return '导入 $n 个按键';
  }

  @override
  String clVendorDone(String name) {
    return '已导入为方案「$name」';
  }

  @override
  String get clVendorChanged => '方案文件或模拟器窗口已变化，已重新读取。请确认后再次导入。';

  @override
  String get clMacroNone => '暂无宏';

  @override
  String clMacroInfo(int n, String s) {
    return '$n 个步骤，$s 秒';
  }

  @override
  String clMacroMs(int n) {
    return '$n 毫秒';
  }

  @override
  String get clMacroBind => '设置按键';

  @override
  String get clMacroRec => '请按下按键';

  @override
  String clMacroKeyOf(String name, String key) {
    return '「$name」的按键：$key';
  }

  @override
  String get clMacroTap => '点按';

  @override
  String get clMacroWait => '等待';

  @override
  String get clMacroHold => '按住';

  @override
  String get clMacroSwipe => '滑动';

  @override
  String get clMacroTouchDown => '按下';

  @override
  String get clMacroTouchMove => '移动';

  @override
  String get clMacroTouchUp => '抬起';

  @override
  String get clMacroReleaseAll => '全部抬起';

  @override
  String clMacroFinger(int n) {
    return '指位 $n';
  }

  @override
  String get clMacroOnPress => '按下按键时';

  @override
  String get clMacroOnRelease => '松开按键时';

  @override
  String get clMacroDrop => '移除此步骤';

  @override
  String clMacroDropped(int n) {
    return '已移除第 $n 步';
  }

  @override
  String get clMacroAddStep => '添加步骤';

  @override
  String get clMacroEditor => '宏编辑器';

  @override
  String get clMacroEditorNote => '设置步骤位置、预演、使用时间轴，或从备份取回宏';

  @override
  String get clMacroEditIn => '编辑步骤';

  @override
  String get clMacroUnbind => '清除按键';

  @override
  String clMacroUnbound(String name) {
    return '已清除「$name」的按键';
  }

  @override
  String clMacroBound(String name, String key) {
    return '「$name」的按键已设置为 $key';
  }

  @override
  String get clMacroAdd => '新建宏';

  @override
  String get clMacroBlank => '空白宏';

  @override
  String clMacroNewName(int n) {
    return '宏 $n';
  }

  @override
  String clMacroMade(String name) {
    return '已新建宏「$name」';
  }

  @override
  String get clMacroAdded => '已导入宏，请设置触发按键';

  @override
  String get clMacroFull => '宏已达上限（128 个）';

  @override
  String clMacroUsed(String key) {
    return '按键 $key 已用于其他宏，请使用其他按键';
  }

  @override
  String clMacroUsedKey(String key) {
    return '按键 $key 已用于此方案中的其他操作，请使用其他按键';
  }

  @override
  String get clMacroReserved => '此组合键由 Windows 使用，请使用其他按键';

  @override
  String get clMacroBadKey => '此按键无法使用，请使用字母、数字、方向键或空格等按键';

  @override
  String get clMacroNoScheme => '在「按键映射」中选择使用的方案后，才能设置按键';

  @override
  String clMacroOtherView(String name) {
    return '宏的参考画面与方案「$name」不同，无法设置按键';
  }

  @override
  String get clMacroFullKeys => '此方案已有 256 个按键，无法继续添加';

  @override
  String clMacroAlso(String names) {
    return '更改会同时影响其他使用此宏的方案：$names';
  }

  @override
  String get clMacroNeedWin => '打开模拟器窗口后才能更改宏';

  @override
  String get clMacroOldWin => '当前窗口不支持更改宏。请更新 ModAVD，然后重新打开窗口。';

  @override
  String get clMacroTip => '按一个键即可自动完成一组连续操作';

  @override
  String clMacroTipOf(String name) {
    return '按一个键即可自动完成一组连续操作。触发按键保存在方案「$name」中，切换方案后需要重新设置。';
  }

  @override
  String clAppIng(String name) {
    return '正在安装「$name」';
  }

  @override
  String get clAppOwn => '已安装的应用';

  @override
  String clAppCount(int n) {
    return '$n 个';
  }

  @override
  String get clAppPin => '在卡片上显示';

  @override
  String get clAppUnpin => '从卡片上移除';

  @override
  String get clAppNone => '暂无已安装的应用。可以安装 APK 文件，也可以从 MuMu 或雷电模拟器导入游戏。';

  @override
  String get clAppNoneHere => '暂无已安装的应用';

  @override
  String get clAppLater => '开机后显示已安装的应用';

  @override
  String get clAppReading => '正在读取应用列表';

  @override
  String get clAppBad => '无法读取应用列表';

  @override
  String get clAppSys => '系统应用';

  @override
  String get clAppByPkg => '按包名打开';

  @override
  String get clAppPkg => '包名';

  @override
  String get clAppPkgBad => '包名格式不正确，应类似 com.example.game';

  @override
  String get clAppBootTip => '实例已关机时，点击「打开」会先开机';

  @override
  String get clImpChooseFolder => '选择文件夹';

  @override
  String get clImpManual => '手动查找模拟器';

  @override
  String get clImpFolderNote =>
      '仅支持 MuMu 和雷电。请选择可信的安装文件夹，管理器将运行其中的控制程序。无法直接导入游戏文件夹或备份。';

  @override
  String get clImpAdb => '通过 ADB 连接';

  @override
  String get clImpPort => '设备调试端口';

  @override
  String get clImpConnect => '连接设备';

  @override
  String get clImpConnecting => '正在连接';

  @override
  String get clImpPortHelp => '先启动源设备并开启 ADB 调试，再输入本机调试端口。仅支持安卓主用户的应用。';

  @override
  String get clImpAdbData => '游戏数据按原样复制。格式不兼容时，游戏可能无法读取存档或需要重新下载资源。覆盖前请先备份存档。';

  @override
  String get clImpPortRange => '请输入 1 到 65535 之间的设备端口，不能使用 5037';

  @override
  String get clImpConnectFailed => '无法连接源设备';

  @override
  String get clImpCheckFailed => '无法读取游戏数据，请检查源设备的读取权限';

  @override
  String get clImpFrom => '导入来源';

  @override
  String get clImpRefresh => '刷新';

  @override
  String get clImpOn => '运行中';

  @override
  String get clImpOff => '已关机，选择后将自动开机';

  @override
  String get clImpNo => '无法读取，请在该模拟器的设置中开启「ADB 调试」，然后点击「刷新」';

  @override
  String get clImpOwn => 'ModAVD 实例';

  @override
  String get clImpLd => '雷电模拟器';

  @override
  String get clImpReading => '正在读取导入来源';

  @override
  String get clImpNoFrom => '未自动找到导入来源。可以通过 ADB 连接已开机的源设备。';

  @override
  String get clImpBadFrom => '无法读取导入来源';

  @override
  String get clImpGames => '游戏';

  @override
  String get clImpNoGame => '此来源中暂无可导入的游戏';

  @override
  String clImpSizeOf(String size) {
    return '安装包和数据 $size';
  }

  @override
  String get clImpDirs => '要导入的数据';

  @override
  String get clImpFiles => '游戏资源（files）';

  @override
  String get clImpCache => '缓存（cache）';

  @override
  String get clImpNoDir => '不导入';

  @override
  String get clImpReadingDir => '正在读取文件夹';

  @override
  String get clImpBadDir => '无法读取文件夹';

  @override
  String get clImpEmptyDir => '暂无文件';

  @override
  String clImpUnfold(String name) {
    return '展开「$name」';
  }

  @override
  String get clImpOver => '覆盖已安装的游戏';

  @override
  String get clImpOverNote => '此实例中该游戏的同名文件将被替换，且无法恢复';

  @override
  String get clImpTip => '导入前，请先在来源和此实例中退出游戏。登录状态无法导入，导入后需要重新登录。';

  @override
  String get clImpCounting => '正在计算大小';

  @override
  String clImpFootSec(String size, int n) {
    return '$size，约需 $n 秒';
  }

  @override
  String clImpFootMin(String size, int n) {
    return '$size，约需 $n 分钟';
  }

  @override
  String get clImpGo => '导入';

  @override
  String clImpIng(String name) {
    return '正在从「$name」导入';
  }

  @override
  String get clImpBg => '导入期间可以使用其他功能，进度显示在窗口顶部';

  @override
  String get clImpOk => '游戏已导入';

  @override
  String get clImpOkNote => '登录状态未导入，打开游戏后需要重新登录';

  @override
  String get clImpSkipped => '部分文件无法读取，未导入';

  @override
  String get clImpBad => '导入失败';

  @override
  String get clImpDiffers => '此实例中已有不同版本的游戏或文件。要继续导入，请开启「覆盖已安装的游戏」，然后重试。';

  @override
  String get clImpOpen => '打开游戏';

  @override
  String get clImpAgain => '导入其他游戏';

  @override
  String get clImpFull => '磁盘空间不足';

  @override
  String clProxyOn(int n) {
    return '$n 个应用正在使用代理';
  }

  @override
  String clProxyLater(int n) {
    return '已选择 $n 个应用，开机后使用代理';
  }

  @override
  String clProxyPicked(int n) {
    return '已选择 $n 个应用';
  }

  @override
  String get clProxyOff => '未开启，所有应用直接联网';

  @override
  String get clProxyNoApp => '未选择应用';

  @override
  String get clProxyNoAppNote => '请在下方选择需要使用代理的应用';

  @override
  String get clProxyBad => '无法连接代理';

  @override
  String clProxyBadNote(int n) {
    return '$n 个应用当前无法联网，请检查代理是否正在运行';
  }

  @override
  String get clProxyOdd => '应用代理未正常工作';

  @override
  String get clProxySw => '使用代理';

  @override
  String get clProxyAddr => '代理地址';

  @override
  String get clProxySys => '使用系统代理';

  @override
  String get clProxyNoSys => '无法使用系统代理，请手动输入代理地址';

  @override
  String get clProxyTest => '测试连接';

  @override
  String get clProxyTesting => '正在测试';

  @override
  String get clProxyAddrTip => '建议使用 SOCKS5 或混合端口。127.0.0.1 表示此电脑。';

  @override
  String get clProxyGood => '代理可用，支持 UDP';

  @override
  String get clProxyNoUdp => '代理可用，但不支持 UDP，部分游戏可能无法联网';

  @override
  String get clProxyAddrBad => '代理地址格式不正确，应类似 socks5://127.0.0.1:7890';

  @override
  String get clProxyTestBad => '无法连接代理，请检查代理地址，并确认代理程序正在运行';

  @override
  String get clProxyAuth => '不支持需要账号密码的代理';

  @override
  String clProxyWhich(int n) {
    return '使用代理的应用，已选择 $n 个';
  }

  @override
  String get clProxyNotIn => '未安装，安装后使用代理';

  @override
  String get clProxyGms => '使用 Google 账号登录的游戏，需要同时选择「Google Play 服务」';

  @override
  String get clProxyGmsYes => '选择';

  @override
  String get clProxyPkg => '输入包名';

  @override
  String get clProxyMax => '最多可以添加 64 个应用';

  @override
  String get clProxyNoList => '无法读取应用列表，可以手动输入包名';

  @override
  String get clProxyTip => '代理断开时，这些应用将无法联网，不会改为直接连接';

  @override
  String get clProxyReading => '正在读取代理设置';

  @override
  String clProxyChangedNext(int n) {
    return '$n 项修改尚未保存，保存后下次开机生效';
  }

  @override
  String clProxyChangedNow(int n) {
    return '$n 项修改尚未保存，保存后立即生效';
  }

  @override
  String get clProxyOkNow => '已保存并生效';

  @override
  String get clProxyOkBoot => '已保存，开机后生效';

  @override
  String get clProxyOkBad => '已保存，但未生效';

  @override
  String clProxySummary(int apps, String server) {
    return '$apps 个应用 → $server，下次开机生效';
  }

  @override
  String get clProxyBusy => '实例正在开机或关机';

  @override
  String get clProxyReadingState => '正在读取状态';

  @override
  String get clBossPress => '点击此处，然后按下快捷键';

  @override
  String get clBossNow => '请按下快捷键';

  @override
  String get clBossNote => '按一次隐藏此实例的窗口，再按一次恢复显示。多台实例可以使用同一个快捷键。';

  @override
  String get clBossBad => '快捷键需要包含 Ctrl、Alt 或 Shift';

  @override
  String get clBossWin => 'Win 键由系统使用，请使用其他按键';

  @override
  String get clBossKey => '此按键无法使用，请使用数字、字母、F1 至 F24 或小键盘数字';

  @override
  String get clBossUsed => '此快捷键已被其他程序占用，请使用其他快捷键';

  @override
  String clBossSameOne(String name) {
    return '与「$name」使用相同的快捷键，窗口会同时隐藏或显示';
  }

  @override
  String clBossSameMany(String name, int n) {
    return '与「$name」等 $n 台实例使用相同的快捷键，窗口会同时隐藏或显示';
  }

  @override
  String get clBossBare => '此实例正在后台运行，未显示窗口，老板键暂不生效';

  @override
  String get clBossCleared => '已清除老板键';

  @override
  String get clModelSocMfg => 'SoC 厂商';

  @override
  String get clModelSocModel => 'CPU 型号（SoC）';

  @override
  String get clModelGlVendor => 'GPU 厂商';

  @override
  String get clModelGlRenderer => 'GPU 名称（OpenGL ES）';

  @override
  String get clModelOriginal => '沿用镜像值';

  @override
  String get clModelFill => '填入所选机型的名称';

  @override
  String get clModelClear => '清空名称';

  @override
  String get clModelNamesNote =>
      '只更改应用读取的名称。留空恢复镜像值，冷启动后生效。不会改变频率、温控或 Vulkan 设备。';

  @override
  String get clModelSys => '系统默认';

  @override
  String get clModelFind => '搜索机型';

  @override
  String get clModelMiss => '未找到匹配的机型';

  @override
  String get clModelNote => '应用和游戏识别到的手机型号。更换后，部分游戏可能将此实例视为新设备。';

  @override
  String get clModelBad => '无法读取机型列表，请稍后重试';

  @override
  String get clModelNone => '当前系统镜像不支持更换机型';

  @override
  String clDiskLeft(String drive, String size) {
    return '$drive 盘剩余 $size';
  }

  @override
  String clDiskLeftAny(String size) {
    return '磁盘剩余 $size';
  }

  @override
  String get clDiskSize => '存储容量';

  @override
  String get clDiskMax => '上限';

  @override
  String get clDiskEnc => '数据加密';

  @override
  String get clDiskEncNote => '新建时设置，无法更改';

  @override
  String get clDiskAuto => '自动扩展';

  @override
  String get clDiskAutoTip => '按实际使用量占用电脑磁盘，最多 256 GB';

  @override
  String get clDiskFix => '设置上限';

  @override
  String get clDiskMaxAria => '存储容量上限，单位 GB';

  @override
  String clDiskBad(int min) {
    return '请输入 $min–512';
  }

  @override
  String get clDiskGrowOnly => '只能增大';

  @override
  String get clDiskOff => '关机后才能修改';

  @override
  String get clDiskTidy => '释放空间';

  @override
  String get clDiskTidyNote => '回收实例中已删除文件占用的空间';

  @override
  String get clDiskTidyAsk => '需要先关机，约需几分钟，完成后会自动重新开机。请先保存游戏进度。';

  @override
  String get clDiskTidyYes => '关机并释放空间';

  @override
  String clDiskFreed(String size) {
    return '已释放 $size';
  }

  @override
  String get clDiskFreedNone => '暂无可释放的空间';

  @override
  String get clInfoRun => '运行状态';

  @override
  String get clInfoState => '状态';

  @override
  String clInfoUp(String time) {
    return '运行中，已运行 $time';
  }

  @override
  String clInfoUpBare(String time) {
    return '后台运行中，已运行 $time';
  }

  @override
  String get clInfoNow => '不到 1 分钟';

  @override
  String clInfoMin(int n) {
    return '$n 分钟';
  }

  @override
  String clInfoHour(int h, int m) {
    return '$h 小时 $m 分钟';
  }

  @override
  String get clInfoPid => '进程';

  @override
  String get clInfoNo => '编号';

  @override
  String get clInfoLink => '连接';

  @override
  String get clInfoAdb => 'ADB 地址';

  @override
  String get clInfoSerial => '序列号';

  @override
  String get clInfoPort => '端口';

  @override
  String clInfoPorts(String console, String grpc) {
    return '控制台 $console，gRPC $grpc';
  }

  @override
  String get clInfoServer => 'ADB 服务端口';

  @override
  String get clInfoOs => '安卓版本';

  @override
  String clInfoScreen(int w, int h, int dpi) {
    return '$w × $h，DPI $dpi';
  }

  @override
  String get clInfoGpu => '图形渲染';

  @override
  String get clInfoLater => '开机后才能查看';

  @override
  String get clInfoUnknown => '未知';

  @override
  String get clInfoStale => '下次开机时重新检测';

  @override
  String get clInfoSoft => '此实例设置为不使用显卡加速';

  @override
  String get clInfoShm => '共享内存截图';

  @override
  String get clInfoYes => '可用';

  @override
  String get clInfoLaterHas => '开机后才能使用';

  @override
  String get clInfoWhere => '存储位置';

  @override
  String get clInfoUsed => '占用空间';

  @override
  String get clInfoSize => '逻辑大小';

  @override
  String get clInfoReal => '实际占用';

  @override
  String get clInfoSparse => '稀疏文件';

  @override
  String get clInfoBacking => '后备文件';

  @override
  String get clInfoIsYes => '是';

  @override
  String get clInfoIsNo => '否';

  @override
  String get clInfoPath => '文件路径';

  @override
  String get clInfoCopyAdb => '复制 ADB 地址';

  @override
  String get clInfoCopySerial => '复制序列号';

  @override
  String get clInfoCopyPath => '复制文件路径';

  @override
  String get clInfoFilesBad => '无法读取存储文件的信息，请稍后重试';

  @override
  String get clInfoRegional => '语言和时区配置无效';

  @override
  String get clInfoRegionalDo => '请修正 mas-avd.json 中的 regional 配置，然后重新开机';

  @override
  String get clCloneOff => '关机后才能复制';

  @override
  String get clCloneName => '新实例的名称';

  @override
  String clCloneIng(String name) {
    return '正在复制为「$name」';
  }

  @override
  String get clCloneFull => '删除不需要的实例后才能复制';

  @override
  String clCloneNote(String size) {
    return '将复制游戏、登录状态和设置，需要占用 $size。新实例与原实例会被识别为同一台设备，请勿同时登录同一账号。';
  }

  @override
  String clCardCfg(String cpu, String mem, String fps) {
    return '$cpu 核 · $mem GB · $fps 帧';
  }

  @override
  String clCardLine(String state, String cpu, String mem) {
    return '$state · $cpu 核 $mem GB';
  }

  @override
  String clCardDisk(String size) {
    return '已占用 $size';
  }

  @override
  String clCardLimit(String gb) {
    return '存储容量上限 $gb GB';
  }

  @override
  String get clCardProxy => '正在使用应用代理';

  @override
  String clCardProxyOf(String state) {
    return '应用代理：$state';
  }

  @override
  String get clCardA14 => '安卓 14';

  @override
  String get clCardEngine => '无法识别此实例的系统版本';

  @override
  String get clCardKsu => 'KernelSU 已启用';

  @override
  String get clCardBare => '正在后台运行，未打开窗口';

  @override
  String get clCardBareBoot => '正在后台开机';

  @override
  String get clCardBareWhy => '开机，但不显示模拟器窗口';

  @override
  String clCardAdb(String address) {
    return '复制 ADB 地址 $address，供脚本和工具连接';
  }

  @override
  String clCardBootOf(String name) {
    return '将「$name」开机';
  }

  @override
  String clCardViewOf(String name) {
    return '查看「$name」的画面';
  }

  @override
  String clCardSwap(String name, String state) {
    return '切换到「$name」，$state';
  }

  @override
  String clCardMoreOf(String name) {
    return '「$name」的设置';
  }

  @override
  String get clCardMoreOff => '新建完成后才能更改设置';

  @override
  String get clCardViewOff => '开机后即可查看画面';

  @override
  String get clCardFirst => '首次开机需要初始化，约需 1 至 2 分钟';

  @override
  String get clCardOld =>
      '此实例来自早期预览版，当前版本已不支持，数据也无法迁移。请新建实例继续使用；删除前可以打开文件夹备份原文件。';

  @override
  String get clCardCant => '当前版本不支持此操作';

  @override
  String get clCardHalf => '新建在首次开机时中断。可以继续新建，或删除此实例。';

  @override
  String clCardLog(String path) {
    return '日志：$path';
  }

  @override
  String get clCardUnknown => '原因未知';

  @override
  String get clCardDiag => '诊断模式';

  @override
  String get clCardSoft => '无法使用显卡加速，游戏可能卡顿。请更新显卡驱动，然后重启此实例。';

  @override
  String get clCardSoftSet => '此实例设置为不使用显卡加速，游戏可能卡顿';

  @override
  String get clCardApps => '在卡片上显示';

  @override
  String clCardAppMax(int n) {
    return '最多 $n 个';
  }

  @override
  String get clCardAppOut => '未显示';

  @override
  String get clCardAppFull => '位置已满。取消勾选其他应用，或将卡片调大后即可显示。';

  @override
  String clCardAppOpen(String name, String app) {
    return '已在「$name」中打开「$app」';
  }

  @override
  String clCardAppBoot(String app) {
    return '正在开机，完成后将打开「$app」';
  }

  @override
  String get clCardApkOff => '开机后才能安装应用';

  @override
  String get clStagePreviewFps => '预览帧率上限';

  @override
  String get clStagePreviewFpsNote => '预览帧率上限，实际帧率受分辨率、画面和电脑性能限制，后台仍为 5 帧';

  @override
  String clStageFpsCap(int n) {
    return '上限 $n 帧';
  }

  @override
  String get clStageHome => '主页';

  @override
  String get clStageWaitingRotation => '正在确认屏幕方向，请稍后再试';

  @override
  String get clStageRecents => '最近任务';

  @override
  String get clStageShot => '截图';

  @override
  String get clStageKeyboard => '屏幕键盘';

  @override
  String get clStageTyping => '向安卓输入文字';

  @override
  String get clStageNoField => '请先在画面中点击要输入文字的位置';

  @override
  String get clStageUnsent => '刚输入的内容可能未发送，请查看画面后再继续';

  @override
  String clStagePicture(String name) {
    return '「$name」的画面';
  }

  @override
  String clStageWinTo(String name) {
    return '已切换到「$name」的窗口';
  }

  @override
  String clStageWinOpen(String name) {
    return '已打开「$name」的窗口';
  }

  @override
  String clStageWinOff(String name) {
    return '「$name」已转为后台运行';
  }

  @override
  String get clStageWinOffWhy => '关闭模拟器窗口，实例继续运行';

  @override
  String get clStageWinOnWhy => '显示模拟器窗口，无需重新开机';

  @override
  String get clStageShotOk => '截图已保存到「图片」文件夹';

  @override
  String get clEmptyNone => '新建第一台实例';

  @override
  String get clEmptyWhat => '每台实例相当于一部独立的安卓手机，可以分别安装应用和游戏';

  @override
  String get clEmptyBad => '无法读取实例';

  @override
  String get clEmptyBadNote => 'ModAVD 后台程序未响应，请重试';

  @override
  String get clStepBoot1 => '启动模拟器';

  @override
  String get clStepBoot2 => '启动安卓系统';

  @override
  String get clStepBoot3 => '完成系统设置';

  @override
  String get clStepWait => '等待新建';

  @override
  String get clStepNew1 => '准备存储空间';

  @override
  String get clStepNew2 => '首次开机';

  @override
  String get clStepNew3 => '初始化系统';

  @override
  String get clStepNew4 => '完成并关机';

  @override
  String get clStepSend => '传输文件';

  @override
  String get clStepSetup => '安装';

  @override
  String get clStepPrep => '准备导入';

  @override
  String get clStepCopy => '复制游戏数据';

  @override
  String get clStepInstall => '安装应用';

  @override
  String get clStepData => '复制数据';

  @override
  String get clStepRebuild => '重建磁盘';

  @override
  String get clStepTrim => '回收空间';

  @override
  String get clStepPack => '压缩存储文件';

  @override
  String get clStepLast => '最后处理';

  @override
  String get clStepGet => '下载';

  @override
  String get clStepVerify => '校验文件';

  @override
  String get clStepUnzip => '解压';

  @override
  String get clStepReplace => '更新程序';

  @override
  String get clArchiveOff => '关机后可用';

  @override
  String get clArchiveCancel => '取消导入';

  @override
  String clArchiveExported(String who) {
    return '$who已导出';
  }

  @override
  String clArchivePath(String path) {
    return '备份文件：$path';
  }

  @override
  String clArchiveImported(String name) {
    return '已导入为「$name」';
  }

  @override
  String get clArchiveNote => '新实例保持关机，启动后可检查游戏和登录状态';

  @override
  String clArchiveTitleExport(String who) {
    return '导出$who';
  }

  @override
  String get clArchiveWarnShare => '备份含游戏和客体数据，可能包含登录状态，请勿公开分享。';

  @override
  String get clArchiveWarnTrusted => '只导入可信的备份。会用空闲编号新建实例，不覆盖已有实例。';

  @override
  String get clArchiveImageNote => '需要相同的原版系统镜像；导入完成后，新实例保持关机。';

  @override
  String get clArchiveNewName => '新实例名称（选填）';

  @override
  String get clArchivePathLabel => '本机 .modavd 路径';

  @override
  String get clArchiveSaveAs => '另存为…';

  @override
  String get clArchiveChooseFile => '选择备份文件…';

  @override
  String clJobOf(String name, String job) {
    return '$name：$job';
  }

  @override
  String get clJobExportInstance => '导出实例';

  @override
  String get clJobImportInstance => '导入实例';

  @override
  String get clJobImportGame => '导入游戏';

  @override
  String get clJobInstall => '安装 APK';

  @override
  String get clJobClone => '复制实例';

  @override
  String get clJobStart => '开机';

  @override
  String get clJobStop => '关机';

  @override
  String get clJobCreate => '新建';

  @override
  String get clJobDiskCompact => '释放空间';

  @override
  String get clJobDiskReclaim => '释放空间';

  @override
  String get clJobAppRoot => '更改应用 root 权限';

  @override
  String get clJobPlayInstall => '安装 Play 商店';

  @override
  String get clJobPlayUninstall => '卸载 Play 商店';

  @override
  String get clJobPlayImport => '导入 Play 商店组件';

  @override
  String get clJobKsuInstall => '启用 KernelSU';

  @override
  String get clJobKsuUninstall => '停用 KernelSU';

  @override
  String get clJobKsuImport => '导入 KernelSU 组件';

  @override
  String get clJobFramegenFetch => '下载补帧组件';

  @override
  String get clJobKsuModInstall => '安装模块';

  @override
  String get clJobKsuModRemove => '卸载模块';

  @override
  String get clJobBridgeRestore => '恢复执行桥';

  @override
  String get clJobBridgeOff => '停用执行桥';

  @override
  String get clJobGles32 => '更改 OpenGL ES 版本';

  @override
  String get clJobComponents => '下载组件';

  @override
  String get clJobCollectInfo => '导出日志';

  @override
  String get clJobUpdate => '更新 ModAVD';

  @override
  String get clDoingExportInstance => '正在导出实例';

  @override
  String get clDoingImportInstance => '正在导入实例';

  @override
  String get clDoingImportGame => '正在导入游戏';

  @override
  String get clDoingInstall => '正在安装 APK';

  @override
  String get clDoingClone => '正在复制实例';

  @override
  String get clDoingDisk => '正在释放空间';

  @override
  String get clDoingAppRoot => '正在更改应用 root 权限';

  @override
  String get clDoingPlayInstall => '正在安装 Play 商店';

  @override
  String get clDoingPlayUninstall => '正在卸载 Play 商店';

  @override
  String get clDoingKsuInstall => '正在启用 KernelSU';

  @override
  String get clDoingKsuUninstall => '正在停用 KernelSU';

  @override
  String get clDoingKsuModInstall => '正在安装模块';

  @override
  String get clDoingKsuModRemove => '正在卸载模块';

  @override
  String get clDoingBridgeRestore => '正在恢复执行桥';

  @override
  String get clDoingBridgeOff => '正在停用执行桥';

  @override
  String get clDoingLog => '正在导出日志';

  @override
  String get clDoingLogOther => '正在导出其他日志，请完成后重试';

  @override
  String get clDoingGles32 => '正在更改 OpenGL ES 版本';

  @override
  String get clPalTitle => '颜色';

  @override
  String get clPalMore => '更多颜色';

  @override
  String get clPalCoral => '珊瑚';

  @override
  String get clPalAmber => '琥珀';

  @override
  String get clPalPine => '松绿';

  @override
  String get clPalLake => '湖水';

  @override
  String get clPalSea => '海蓝';

  @override
  String get clPalWist => '紫藤';

  @override
  String get clPalSakura => '樱粉';

  @override
  String get clPalGraphite => '石墨';

  @override
  String get clPalOwn => '自定义';

  @override
  String clPalVivid(int n) {
    return '鲜艳，第 $n 种';
  }

  @override
  String clPalSoft(int n) {
    return '柔和，第 $n 种';
  }

  @override
  String clPalPlain(int n) {
    return '素雅，第 $n 种';
  }

  @override
  String get clPalCode => '颜色代码';

  @override
  String get clStripLinking => '正在重新连接';

  @override
  String get clStripDead => 'ModAVD 后台程序未响应';

  @override
  String get clStripLost => '连接已断开';

  @override
  String get clStripLostDo => '请关闭窗口并重新打开 ModAVD';

  @override
  String get clStripStale => '当前显示的是断开前的画面和状态';

  @override
  String get clStripStaleOff => '与 ModAVD 后台程序的连接已断开，当前显示的是断开前的画面和状态';

  @override
  String get clStripComp => '缺少组件';

  @override
  String get clStripCompCant => '无法新建和开机';

  @override
  String get clStripCompWhy => '下载完成后即可新建和开机';

  @override
  String get clStripCompImage => '需要下载系统镜像（2.2 GB），完成后即可新建和开机';

  @override
  String get clStripCompVirt => '电脑的虚拟化功能也未开启，需要一并开启，步骤见「组件」';

  @override
  String get clStripNoVirt => '电脑的虚拟化功能未开启';

  @override
  String get clStripVirtWhy => '开启后才能新建和开机，步骤见「组件」';

  @override
  String get clStripNotReady => '暂时无法开机';

  @override
  String get clStripCant => '无法开机';

  @override
  String get clStripCantTail => '，无法开机';

  @override
  String get clStripBridge =>
      '执行桥（用于让手机应用在电脑上运行）更新失败。恢复到更新前的版本后即可开机，应用和数据不受影响。';

  @override
  String get clStripBridgeNext =>
      '执行桥（用于让手机应用在电脑上运行）更新失败。停用后即可开机，将改用系统自带的版本，应用和数据不受影响。停用后，需要通过命令行才能重新安装。';

  @override
  String get clStripMemTail => '，内存不足';

  @override
  String get clStripMemWhy => '电脑可用内存不足。请关闭其他程序后重新开机，或在此实例的设置中减少内存。';

  @override
  String get clStripSlowUp => '安卓系统未能在规定时间内启动，模拟器仍在运行。可以重试，或先关机再开机。';

  @override
  String clStripDriverWithHave(String gpu, String have, String need) {
    return '显卡驱动过旧（当前 $have），需要更新到 $need 或以上。请前往显卡厂商官网下载 $gpu 的最新驱动，安装后重启电脑。';
  }

  @override
  String clStripDriverNoHave(String gpu, String need) {
    return '显卡驱动过旧，需要更新到 $need 或以上。请前往显卡厂商官网下载 $gpu 的最新驱动，安装后重启电脑。';
  }

  @override
  String clStripCard(String gpu) {
    return '显卡 $gpu 过旧，更新驱动也达不到要求。请换用较新的显卡，或改用软件渲染（游戏会很卡），做法见官网的「常见问题」。';
  }

  @override
  String get clStripDenied =>
      'Windows 拒绝启动虚拟机，通常是因为正在运行带反作弊的游戏。请退出该游戏，然后重试。如果未运行此类游戏，请检查安全软件是否阻止了虚拟化。';

  @override
  String get clStripLogTip => '请确认磁盘有剩余空间，然后重试；如果仍然失败，请反馈问题';

  @override
  String get clStripHalfMem => '电脑可用内存不足，新建在首次开机时中断。请关闭其他程序，然后继续新建。';

  @override
  String get clStripGetBad => '下载未完成';

  @override
  String get clStripGetOn => '继续下载';

  @override
  String get clStripApkBad => '安装失败';

  @override
  String get clStripBad => '操作失败';

  @override
  String get clStripNoInst => '新建失败';

  @override
  String get clStripStuck => '可能无响应';

  @override
  String get clStripStuckWhy => '安卓系统已停止响应。可以继续等待；强制关机可能丢失最近几秒的数据。';

  @override
  String get clStripStuckWait => '安卓系统已停止响应，可以继续等待';

  @override
  String get clStripWait => '继续等待';

  @override
  String get clStripSoft => '未使用显卡加速';

  @override
  String get clStripSoftTail => '，游戏可能卡顿';

  @override
  String get clStripSoftWhy => '无法使用显卡加速。请更新显卡驱动，然后重启此实例。';

  @override
  String get clStripUsage => '查看占用';

  @override
  String clStripDriveUp(String drive) {
    return '$drive 盘空间已用尽，操作已停止。请清理 $drive 盘后重试。';
  }

  @override
  String get clStripDiskUp => '磁盘空间已用尽，操作已停止。请清理磁盘后重试。';

  @override
  String clStripGroupStarting(int n) {
    return '$n 台正在开机';
  }

  @override
  String clStripGroupCreating(int n) {
    return '$n 台正在新建';
  }

  @override
  String clStripGroupStopping(int n) {
    return '$n 台正在关机';
  }

  @override
  String clStripSoon(int n) {
    return '$n 台即将关机';
  }

  @override
  String get clStripVerbStarting => '正在开机';

  @override
  String get clStripVerbCreating => '正在新建';

  @override
  String get clStripVerbStopping => '正在关机';

  @override
  String clStripRunning(int n) {
    return '$n 台正在运行';
  }

  @override
  String get clStripAllOff => '全部已关机';

  @override
  String clStripRam(String used, String total) {
    return '内存已占用 $used / $total GB';
  }

  @override
  String clStripRest(int n) {
    return '另有 $n 项';
  }

  @override
  String clStripRestBad(int n) {
    return '另有 $n 项待处理';
  }

  @override
  String get clAdviceLogsSlow => '安卓系统未能在规定时间内启动。请重新开机；如果仍然失败，可以导出日志并反馈问题。';

  @override
  String get clAdviceLogsQuit => '模拟器启动后意外退出。请重新开机；如果仍然失败，可以导出日志并反馈问题。';

  @override
  String get clAdviceLogsHalfSlow => '安卓系统未能在规定时间内启动。请继续新建；如果仍然失败，可以导出日志并反馈问题。';

  @override
  String get clAdviceLogsHalfQuit => '模拟器启动后意外退出。请继续新建；如果仍然失败，可以导出日志并反馈问题。';

  @override
  String get clAdviceLogsUnknown => '请重试；如果仍然失败，可以导出日志并反馈问题';

  @override
  String get clAdviceNoneSlow => '安卓系统未能在规定时间内启动。请重新开机；如果仍然失败，可以反馈问题。';

  @override
  String get clAdviceNoneQuit => '模拟器启动后意外退出。请重新开机；如果仍然失败，可以反馈问题。';

  @override
  String get clAdviceNoneHalfSlow => '安卓系统未能在规定时间内启动。请继续新建；如果仍然失败，可以反馈问题。';

  @override
  String get clAdviceNoneHalfQuit => '模拟器启动后意外退出。请继续新建；如果仍然失败，可以反馈问题。';

  @override
  String get clAdviceNoneUnknown => '请重试；如果仍然失败，可以反馈问题';

  @override
  String get clBatchCreateKeeps => '已完成的实例会保留，排队的实例不会开建';

  @override
  String get clBatchCreateStopping => '正在取消';

  @override
  String get clBatchCreateReading => '正在读取批次详情';

  @override
  String get clBatchCreateUnread => '无法读取批次详情';

  @override
  String get clBatchCreateOver => '本批新建已结束';

  @override
  String clBatchCreateDone(int n) {
    return '已完成 $n 台';
  }

  @override
  String clBatchCreateCanceled(int n) {
    return '已取消 $n 台';
  }

  @override
  String clBatchCreateSkipped(int n) {
    return '未开始 $n 台';
  }

  @override
  String clBatchCreateFailed(int n) {
    return '失败 $n 台';
  }

  @override
  String get clApkSigned =>
      '安装包与已安装的版本来源不同，无法直接更新。请先在实例中卸载已安装的版本（该应用的数据将一并删除），再重新安装。';

  @override
  String get clApkOlder =>
      '已安装更高的版本，无法安装此版本。请先在实例中卸载已安装的版本（该应用的数据将一并删除），再重新安装。';

  @override
  String get clApkBroken => '安装包不完整或已损坏。请重新下载，然后再次安装。';

  @override
  String clApkAndroid(int v) {
    return '此应用不支持安卓 $v，无法安装。请下载其他版本的安装包。';
  }

  @override
  String get clApkRoom => '此实例的存储容量不足。请在实例中卸载不需要的应用，然后重试。';

  @override
  String get clRefusedUnknownFile =>
      '请选择 Google 官方的镜像压缩包 x86_64-34_r14.zip，或从中取出的 5 个文件';

  @override
  String get clRefusedMismatch =>
      '文件与 Google 发布的版本不一致，可能下载不完整或已被修改。请重新下载，然后再次导入。';

  @override
  String get clRefusedIncomplete => '请同时选择 5 个文件，或只选择镜像压缩包';

  @override
  String clLowOwn(String n) {
    return '存储容量仅剩 $n GB';
  }

  @override
  String get clLowSoon => '下次开机时会自动扩大存储容量';

  @override
  String get clLowMore => '存储容量用尽后，应用将无法保存数据。请在此实例的设置中提高容量上限，或删除不用的应用和游戏。';

  @override
  String get clLowFull => '存储容量用尽后，应用将无法保存数据。请删除不用的应用和游戏。';

  @override
  String clLowDrive(String drive, String n) {
    return '$drive 盘仅剩 $n GB';
  }

  @override
  String clLowDriveWhy(String drive) {
    return '$drive 盘空间用尽后，实例将无法保存数据。请及时清理 $drive 盘。';
  }

  @override
  String clLowDisk(String n) {
    return '磁盘仅剩 $n GB';
  }

  @override
  String get clLowDiskWhy => '磁盘空间用尽后，实例将无法保存数据。请及时清理磁盘。';

  @override
  String get clCompChecking => '正在检查';

  @override
  String get clCompOk => '组件已就绪，可以开机';

  @override
  String get clCompCant => '暂时无法开机';

  @override
  String get clCompBad => '无法完成检查';

  @override
  String clCompMissing(String names) {
    return '缺少$names';
  }

  @override
  String clCompFailed(String name) {
    return '「$name」检查未通过';
  }

  @override
  String get clCompHow => '解决方法';

  @override
  String get clCompWay1 =>
      '在「启用或关闭 Windows 功能」中，勾选「Windows 虚拟机监控程序平台」，然后点击「确定」';

  @override
  String get clCompWay2 => '重启电脑，然后点击「重新检查」';

  @override
  String get clCompBios =>
      '如果仍未通过，请在电脑的 BIOS 或 UEFI 设置中开启虚拟化（Intel VT-x 或 AMD SVM）。进入方法请参阅电脑或主板的说明书。';

  @override
  String get clCompOpened => '已打开「启用或关闭 Windows 功能」';

  @override
  String clCompGet(String size) {
    return '共 $size，下载前需要阅读并同意许可协议';
  }

  @override
  String get clCompMirror => '更换下载源';

  @override
  String clCompPass(int n) {
    return '$n 项检查全部通过';
  }

  @override
  String clCompRest(int n) {
    return '其余 $n 项检查已通过';
  }

  @override
  String get clCompItemPath => '安装位置';

  @override
  String get clCompItemComponents => '组件';

  @override
  String get clCompItemEmulator => '模拟器';

  @override
  String get clCompItemAcceleration => '硬件虚拟化';

  @override
  String get clCompItemVulkan => '显卡';

  @override
  String get clCompItemDisk => '磁盘';

  @override
  String get clCompItemClock => '系统时钟';

  @override
  String get clCompCan => '可用';

  @override
  String get clCompFull => '完整';

  @override
  String clCompLeft(String drive, String n) {
    return '$drive 盘剩余 $n GB';
  }

  @override
  String get clCompNeed => '必需组件';

  @override
  String get clCompPartTools => 'ADB 工具';

  @override
  String get clCompPartEmulator => '模拟器';

  @override
  String get clCompPartImage => '系统镜像';

  @override
  String get clCompPartClassicImage => '安卓 14 系统镜像';

  @override
  String get clCompGetting => '正在下载';

  @override
  String get clCompNo => '未下载';

  @override
  String get clCompLater => '新建时需要';

  @override
  String get clCompOpt => '可选组件';

  @override
  String get clCompOptBad => '无法读取可选组件';

  @override
  String get clCompOwnLauncherName => '轻量桌面';

  @override
  String get clCompOwnLauncherDesc => '占用资源更少的主屏幕';

  @override
  String get clCompOwnImeName => '电脑输入法';

  @override
  String get clCompOwnImeDesc => '使用电脑的输入法在实例中输入文字';

  @override
  String get clCompOwnInstallerName => '应用安装器';

  @override
  String get clCompOwnInstallerDesc => '在实例中使用 InstallerX 安装和卸载应用';

  @override
  String clCompUsed(int n) {
    return '$n 台实例使用中';
  }

  @override
  String get clCompUnused => '暂无实例使用';

  @override
  String get clCompA14 => '仅用于安卓 14 实例';

  @override
  String get clCompFramesFsr => '用于补帧（测试）';

  @override
  String get clCompFramesXess => '用于补帧（测试）';

  @override
  String get clCompFramesDlss => '用于补帧（测试），需要 NVIDIA RTX 40 系列或更新的显卡';

  @override
  String clCompFramesFrom(String size) {
    return '共 $size，从厂商的官方发布下载';
  }

  @override
  String clCompFramesDrop(String name) {
    return '卸载后，已选择 $name 的实例不再补帧。需要时可以重新下载。';
  }

  @override
  String clCompFramesGone(String name) {
    return '已卸载 $name';
  }

  @override
  String get clCompFile => '选择文件…';

  @override
  String get clCompDown => '下载⁠';

  @override
  String get clCompFiles => '所需文件';

  @override
  String clCompPack(String file) {
    return '可以选择镜像压缩包 $file，或从中取出的以下文件';
  }

  @override
  String clCompKernel(String version) {
    return 'KernelSU 模块需要与内核 $version 一致';
  }

  @override
  String get clCompOfficial => '内核模块与正式发布的版本一致';

  @override
  String get clCompTrusted => '内核模块仅与本地记录核对，未与正式发布的版本核对';

  @override
  String get clCompUnreleased => 'KernelSU 组件尚未发布';

  @override
  String clCompSending(int n, String size) {
    return '正在传输 $n 个文件（$size）';
  }

  @override
  String get clCompWait => '正在下载或导入组件，请完成后重试';

  @override
  String clCompTooMany(int n) {
    return '一次最多选择 $n 个文件';
  }

  @override
  String clCompEmpty(String name) {
    return '「$name」是空文件，请重新选择';
  }

  @override
  String get clCompAgain => '重新检查';

  @override
  String get clLicSrc => '下载源';

  @override
  String get clLicAuto => '自动';

  @override
  String get clLicCn => 'Google 中国';

  @override
  String get clLicTx => '腾讯';

  @override
  String get clLicOwn => '自定义';

  @override
  String get clLicUrl => '下载地址';

  @override
  String get clLicMany => '可以填写多个地址，用逗号分隔';

  @override
  String get clLicWait => '输入下载地址后，此处将显示许可协议';

  @override
  String clLicIng(String name) {
    return '正在从「$name」获取许可协议';
  }

  @override
  String get clLicIngAuto => '正在获取许可协议';

  @override
  String get clLicBad => '无法获取许可协议';

  @override
  String get clLicBadNote => '请更换下载源，或稍后重试';

  @override
  String clLicFrom(String source) {
    return '来自「$source」';
  }

  @override
  String get clLicText => '许可协议全文';

  @override
  String get clLicShop => '同时下载 Play 商店文件';

  @override
  String get clLicNo => '不同意';

  @override
  String get clLicYes => '同意并下载';

  @override
  String get clLicRefused => '无法开始下载';

  @override
  String get clLicVendor => '请检查网络，或稍后重试';

  @override
  String get clFeedCollect => '收集日志';

  @override
  String get clFeedBefore => '日志仅保存在此电脑，不会自动上传';

  @override
  String get clFeedLocal => '已保存到桌面，不会自动上传。反馈问题时请附上此文件，并在公开发布前检查其中的个人信息。';

  @override
  String clFeedLocalAt(String folder) {
    return '已保存到「$folder」，不会自动上传。反馈问题时请附上此文件，并在公开发布前检查其中的个人信息。';
  }

  @override
  String get clFeedBig => '超过 GitHub 附件 25 MB 的上限。请在「包含的实例」中减少实例，然后重新导出。';

  @override
  String get clFeedBad => '导出失败';

  @override
  String get clFeedAgain => '重新导出';

  @override
  String get clFeedInside => '文件内容和隐私说明';

  @override
  String clFeedLeft(int n) {
    return '有 $n 项未能收集，原因见文件中的 summary.txt';
  }

  @override
  String get clFeedNoMas => '未找到 AUTO-MAS。如果使用 AUTO-MAS，反馈时请另附其 debug 文件夹中的日志。';

  @override
  String get clFeedWhich => '包含的实例';

  @override
  String get clFeedAll => '全部';

  @override
  String get clFeedNone => '不包含实例';

  @override
  String get clFeedNoList => '无法读取实例列表，日志中将不包含实例';

  @override
  String get clFeedFull => '完整系统报告';

  @override
  String get clFeedFullNote => '文件更大，并包含更多隐私信息';

  @override
  String get clFeedFullNeed => '至少 1 台实例运行中时才能开启';

  @override
  String get clFeedFullPick => '包含至少 1 台运行中的实例后才能开启';

  @override
  String get clFeedCfg => '复制配置信息';

  @override
  String get clFeedDir => '打开日志文件夹';

  @override
  String get clFeedCopied => '已复制';

  @override
  String get clFeedUncopied => '无法自动复制，请手动选择下方文字复制';

  @override
  String get clFeedHow => '查看反馈方法';

  @override
  String get clFeedHis => '操作记录';

  @override
  String get clFeedEmpty => '暂无记录';

  @override
  String get clFeedMore => '详细信息';

  @override
  String get clFeedNow => '刚刚';

  @override
  String get clFeedYesterday => '昨天';

  @override
  String clFeedSec(int sec) {
    return '$sec 秒';
  }

  @override
  String get clFeedNoMem => '电脑可用内存不足，此实例无法开机';

  @override
  String get clFeedMemTip => '请关闭其他程序后重新开机，或在此实例的设置中减少内存';

  @override
  String get clFeedLessMem => '减少内存';

  @override
  String get clFeedHalf => '首次开机时中断';

  @override
  String get clFeedHalfMem => '电脑可用内存不足，首次开机时中断';

  @override
  String get clFeedHalfMemTip => '请关闭其他程序，然后继续新建';

  @override
  String get clFeedUndone => '已取消新建';

  @override
  String get clFeedBadWhy => '操作失败，请导出日志并反馈问题';

  @override
  String clFeedFreed(String size) {
    return '已释放 $size';
  }

  @override
  String get clFeedCanceled => '已取消';

  @override
  String get clFeedTotal => '总耗时';

  @override
  String get clFeedWasOn => '实例此前已在运行，仅重新应用了系统设置';

  @override
  String get clFeedUnwait => '停止等待';

  @override
  String get clFeedUnwaitNote => '不再等待开机完成，实例将继续开机';

  @override
  String clFeedGameOk(String size) {
    return '已导入 $size';
  }

  @override
  String get clFeedGameBad => '导入失败';

  @override
  String get clFeedGamePart => '导入未完成';

  @override
  String get clFeedGameOther => '安装包与来源不一致';

  @override
  String clFeedGameFiles(int n) {
    return '已跳过 $n 个无法读取的文件';
  }

  @override
  String clFeedGameDirs(String list) {
    return '已跳过无法读取的文件夹：$list';
  }

  @override
  String clFeedGameGot(String list) {
    return '已导入的数据：$list';
  }

  @override
  String clFeedGameLeft(String list) {
    return '未导入的数据：$list';
  }

  @override
  String get clFeedGameAgain => '可以直接重试，已导入的安装包会保留';

  @override
  String get clFeedGameOver => '重试前请开启「覆盖已安装的游戏」，实例中已有不同的安装包';

  @override
  String get clFeedMsg => '消息';

  @override
  String get clFeedNoMsg => '暂无消息';

  @override
  String get clUpdTitle => '更新';

  @override
  String get clUpdChecking => '正在检查更新';

  @override
  String clUpdCur(String version) {
    return '当前版本 $version';
  }

  @override
  String clUpdAhead(String version) {
    return 'GitHub 已发布 $version，Mirror 酱尚未同步';
  }

  @override
  String clUpdCurSize(String version, String size) {
    return '当前版本 $version，更新包大小 $size';
  }

  @override
  String clUpdSize(String size) {
    return '更新包大小 $size';
  }

  @override
  String clUpdHas(String version) {
    return '可更新到 $version';
  }

  @override
  String clUpdTo(String version) {
    return '更新到 $version';
  }

  @override
  String get clUpdLatest => '已是最新版本';

  @override
  String clUpdDone(String version) {
    return '已更新到 $version';
  }

  @override
  String get clUpdCheck => '检查更新';

  @override
  String clUpdMin(String version) {
    return '需要先更新到 $version';
  }

  @override
  String clUpdMinNote(String version) {
    return '完成后可以继续更新到 $version';
  }

  @override
  String get clUpdPage => '打开下载页面';

  @override
  String get clUpdCannot => '此管理器不支持自动更新，请通过命令行更新';

  @override
  String get clUpdManual => '此平台需要手动更新';

  @override
  String get clUpdManualRoot => '此安装需要手动更新';

  @override
  String get clUpdUnchecked => '无法检查更新';

  @override
  String get clUpdBad => '无法连接更新源';

  @override
  String get clUpdBadGh => '请检查网络连接，或在设置中指定更新代理。公开下载无需 GitHub token。';

  @override
  String get clUpdBadMir => '请检查网络连接和 CDK，或将更新源改为 GitHub';

  @override
  String clUpdAsk(int n) {
    return '更新前需要将 $n 台正在运行的实例关机，请先保存游戏进度。更新约需几分钟，完成后管理器会自动重新打开，实例需要重新开机。';
  }

  @override
  String get clUpdYes => '关机并更新';

  @override
  String get clUpdLeave => '正在重新打开管理器';

  @override
  String get clUpdFail => '更新失败';

  @override
  String clUpdFailNote(String version) {
    return '当前仍为版本 $version，实例数据不受影响';
  }

  @override
  String get clUpdSrc => '更新源';

  @override
  String get clUpdChannel => '更新通道';

  @override
  String get clUpdChannelStable => '正式版';

  @override
  String get clUpdChannelBeta => '预览版';

  @override
  String get clUpdChannelBetaNote =>
      '预览版会早于正式版发布，可能尚未完成全部测试，请先备份重要数据。换回正式版不会降级，会在更新的正式版发布后再更新。';

  @override
  String clUpdChannelBack(String version) {
    return '当前仍为预览版 $version，会在更新的正式版发布后再更新';
  }

  @override
  String get clUpdProxy => '更新代理';

  @override
  String get clUpdAddressAuto => '自动';

  @override
  String get clUpdProxySet => '已指定';

  @override
  String get clUpdProxySave => '保存代理';

  @override
  String get clUpdAddressReset => '恢复自动';

  @override
  String get clUpdProxyNote =>
      '仅用于检查更新和下载更新包，不影响实例中的应用。请填写地址和端口，支持 HTTP（默认）、HTTPS 和 SOCKS5，不支持账号密码。';

  @override
  String get clUpdAddressWait => '本次更新检查结束后才能保存';

  @override
  String get clUpdProxyCheck => '请检查指定的代理地址，或恢复自动选择代理';

  @override
  String get clUpdGithubMirror => 'GitHub 下载镜像';

  @override
  String get clUpdMirrorOff => '仅用官方';

  @override
  String get clUpdMirrorCustom => '自定义优先';

  @override
  String get clUpdMirrorSave => '保存前缀';

  @override
  String get clUpdMirrorNotice =>
      '从 GitHub 下载完整更新包（含回退到 GitHub 时）默认先用官方，失败后自动依次尝试内置镜像。第三方镜像可看到下载链接和出口 IP 地址，不会收到凭据，检查更新也不使用镜像。';

  @override
  String get clUpdMirrorNote =>
      '保存 HTTPS 前缀（可含子路径）后，会先尝试自定义镜像，再尝试官方和内置镜像。管理器会补齐末尾的斜杠并拼接完整的官方下载链接。';

  @override
  String get clUpdMirror => 'Mirror 酱';

  @override
  String get clUpdCdk => 'Mirror 酱 CDK';

  @override
  String get clUpdToken => 'GitHub token（公开下载可留空）';

  @override
  String get clUpdCleared => '已清除';

  @override
  String get clGenTitle => '通用';

  @override
  String get clGenLang => '语言';

  @override
  String clGenAuto(String name) {
    return '跟随系统（$name）';
  }

  @override
  String get clGenRoot => '安装位置';

  @override
  String get clGenOpenRoot => '打开安装位置';

  @override
  String get clGenStat => '发送使用统计';

  @override
  String get clGenStatNote => '统计包含运行环境和固定的随机 ID。关闭后会清除本机的统计 ID。';

  @override
  String get clGenPrivacy => '隐私说明';

  @override
  String clGenAbout(String version) {
    return 'ModAVD 管理器 $version';
  }

  @override
  String get clGenHome => 'GitHub 主页';

  @override
  String get clUsageIng => '正在统计';

  @override
  String get clUsageAgain => '重新统计';

  @override
  String get clUsageUsed => '已占用';

  @override
  String clUsageLeft(String n) {
    return '剩余 $n GB';
  }

  @override
  String get clUsageInst => '实例';

  @override
  String get clUsageProg => '程序和组件';

  @override
  String get clUsageCache => '下载和缓存';

  @override
  String get clUsageLog => '日志';

  @override
  String get clUsageOther => '其他';

  @override
  String clUsageParts(String data, String system, String other) {
    return '数据 $data，系统 $system，其他 $other';
  }

  @override
  String clUsageUnread(int n) {
    return '有 $n 项无法读取，未计入';
  }

  @override
  String clUsageLinks(int n) {
    return '已跳过 $n 个链接';
  }

  @override
  String get clUsageTip => '要增加可用空间，可以删除不需要的实例，或在实例的「存储空间」中点击「释放空间」';

  @override
  String clDoneStartOne(String name) {
    return '「$name」已开机';
  }

  @override
  String clDoneStartMany(int n) {
    return '$n 台均已开机';
  }

  @override
  String clDoneCreateOne(String name) {
    return '「$name」已新建';
  }

  @override
  String clDoneCreateMany(int n) {
    return '$n 台均已新建';
  }

  @override
  String clDoneForced(String name) {
    return '「$name」已强制关机';
  }

  @override
  String get clDoneForcedSaved => '安卓系统未能正常关机，数据已保存';

  @override
  String get clDoneForcedLost => '安卓系统未能正常关机，最近几秒的数据可能丢失';

  @override
  String clDoneStopped(String name) {
    return '「$name」已关机';
  }

  @override
  String get clDoneStoppedCrashed => '安卓系统在关机途中崩溃，最后的更改可能未保存';

  @override
  String clDoneSetupLeft(int n) {
    return '有 $n 项系统设置未完成';
  }

  @override
  String clDoneNotes(int n) {
    return '有 $n 条提示';
  }

  @override
  String clDoneStartApp(String name, String app) {
    return '「$name」已开机，正在打开「$app」';
  }

  @override
  String clDoneAppBad(String name) {
    return '「$name」已开机，应用未能打开';
  }

  @override
  String clDoneAppNotInstalled(String app) {
    return '此实例未安装「$app」。请安装后重试。';
  }

  @override
  String clDoneAppLaunchFailed(String app) {
    return '「$app」启动失败。请查看画面中的提示，或重新安装此应用。';
  }

  @override
  String clDoneAppTimeout(String app) {
    return '「$app」可能仍在启动，或正在等待授权、更新。请查看画面。';
  }

  @override
  String clDoneGame(String name) {
    return '「$name」已打开游戏';
  }

  @override
  String clDoneGameEnd(String name) {
    return '「$name」的游戏已中断';
  }

  @override
  String get clDoneGameWhyRebooted => '安卓系统已重启';

  @override
  String get clDoneGameWhyStopped => '模拟器已退出';

  @override
  String get clDoneGameWhyDisconnected => '与实例的连接已断开';

  @override
  String get clDoneGameWhyCanceled => '已取消';

  @override
  String clDoneGameWait(String name) {
    return '「$name」已打开应用，画面尚未显示';
  }

  @override
  String get clDoneGameLook => '请在模拟器窗口中查看';

  @override
  String clDoneGoesOn(String name) {
    return '已停止等待，「$name」将继续开机';
  }

  @override
  String clDoneBridge(String name) {
    return '「$name」已恢复执行桥并开机';
  }

  @override
  String get clDoneBridgeNote => '已跳过此次更新，有新版本时会再次自动更新';

  @override
  String clDoneBridgeOff(String name) {
    return '「$name」已停用执行桥并开机';
  }

  @override
  String get clDoneComp => '组件已下载';

  @override
  String clDoneLog(String size) {
    return '日志已导出（$size）';
  }

  @override
  String clDoneDeleted(String name) {
    return '已删除「$name」';
  }

  @override
  String clDoneImported(String name) {
    return '游戏已导入到「$name」，打开后需要重新登录';
  }

  @override
  String clDoneImportPart(int ok, int failed) {
    return '已导入 $ok 个，$failed 个失败';
  }

  @override
  String clDoneImportSkip(String name) {
    return '游戏已导入到「$name」，部分文件无法读取';
  }

  @override
  String clDoneApp(String app, String name) {
    return '已将「$app」安装到「$name」';
  }

  @override
  String clDoneFreed(String name, String size) {
    return '「$name」已释放 $size';
  }

  @override
  String clDoneFreedNone(String name) {
    return '「$name」暂无可释放的空间';
  }

  @override
  String clDoneFreedNot(String name) {
    return '「$name」未能回收已删除文件占用的空间';
  }

  @override
  String get clDoneFreedRoot =>
      '此实例未获得 root 权限，仅整理了存储文件。启用 KernelSU 并重新开机后，可以再次释放空间。';

  @override
  String get clDoneFreedLater => '回收尚未完成，稍后可以再次释放空间';

  @override
  String clDoneClone(String name) {
    return '已复制为「$name」';
  }

  @override
  String get clDoneCloneNote => '新实例与原实例会被识别为同一台设备，请勿同时登录同一账号';

  @override
  String clDoneRoot(String name) {
    return '「$name」已允许应用申请 root 权限';
  }

  @override
  String get clDoneRootNote => '请在实例的 KernelSU 应用中选择要授权的应用';

  @override
  String clDoneRootOff(String name) {
    return '「$name」已收回 root 权限';
  }

  @override
  String clDoneRootLater(String name) {
    return '「$name」将在下次开机时收回 root 权限';
  }

  @override
  String clDoneRootLeft(String name) {
    return '「$name」的 root 权限尚未收回';
  }

  @override
  String clDoneShop(String name) {
    return '「$name」已安装 Play 商店';
  }

  @override
  String get clDoneShopNote =>
      '如果登录时提示「设备未经认证」，请在此实例的设置中打开「Play 商店」，复制设备编号（GSF ID）';

  @override
  String clDoneShopPart(String name) {
    return '「$name」的 Play 商店安装不完整';
  }

  @override
  String get clDoneShopPartNote => '请重新安装或卸载';

  @override
  String clDoneShopGone(String name) {
    return '「$name」已卸载 Play 商店';
  }

  @override
  String clDoneShopLeft(String name) {
    return '「$name」的 Play 商店未完全卸载';
  }

  @override
  String get clDoneFiles => '组件文件已导入';

  @override
  String get clDoneFilesSame => '组件文件已齐全，未作更改';

  @override
  String clDoneKsu(String name) {
    return '「$name」已启用 KernelSU';
  }

  @override
  String clDoneKsuPart(String name) {
    return '「$name」的 KernelSU 未完全启用';
  }

  @override
  String clDoneKsuOff(String name) {
    return '「$name」已停用 KernelSU';
  }

  @override
  String clDoneMods(String name, int n) {
    return '「$name」已安装 $n 个模块';
  }

  @override
  String clDoneModGone(String name) {
    return '「$name」已卸载模块';
  }

  @override
  String clDoneGles(String name, String v) {
    return '「$name」的 OpenGL ES 版本已更改为 $v';
  }

  @override
  String clDoneGlesNot(String name) {
    return '「$name」的 OpenGL ES 版本未能更改';
  }

  @override
  String get clDoneAgain => '请重试';

  @override
  String get clDoneLinked => '已重新连接';

  @override
  String get clUiDismiss => '关闭提示';

  @override
  String get clUiTimeout => 'ModAVD 后台程序响应超时';

  @override
  String get clUiRetryLater => '请稍后重试';

  @override
  String get clUiCopied => '已复制';

  @override
  String get clUiCopyFailed => '没能复制';

  @override
  String get clUiFrameIncomplete => '画面的像素数据不完整';

  @override
  String get clUiStep => '步骤';

  @override
  String get clUiAction => '动作';

  @override
  String get clUiSlot => '指位';

  @override
  String get clUiPositionPct => '位置（%）';

  @override
  String get clUiMillis => '毫秒';

  @override
  String get clUiAdjust => '调整';

  @override
  String get clUiPreview => '预演';

  @override
  String get clUiPausePreview => '暂停预演';

  @override
  String get clUiRedo => '重做';

  @override
  String get clUiEditCommands => '编辑指令…';

  @override
  String get clUiSaveToInstance => '保存到实例';

  @override
  String get clUiExportSelectedMacro => '导出所选宏';

  @override
  String get clUiExportAllDraft => '导出全部草稿';

  @override
  String get clUiImportMacro => '导入宏…';

  @override
  String get clUiRecoverBackup => '从备份取回…';

  @override
  String get clUiExtractSeq => '提取连续点按…';

  @override
  String get clUiCopyMacro => '复制宏';

  @override
  String get clUiDeleteMacro => '删除宏…';

  @override
  String get clUiBind => '绑定';

  @override
  String get clUiUnbind => '解绑';

  @override
  String get clUiAddReleasePhase => '添加松开阶段';

  @override
  String get clUiRemoveReleasePhase => '移除松开阶段…';

  @override
  String get clUiPreviewConversion => '预览转换';

  @override
  String get clUiCheckMacro => '检查宏';

  @override
  String get clUiImportProfile => '导入方案';

  @override
  String get clUiSaveRewrittenProfile => '另存改写方案';

  @override
  String get clUiSaveRewrittenMacros => '另存改写宏';

  @override
  String get clUiExportReport => '导出报告';

  @override
  String get clUiInspectPositions => '查看可转换点位…';

  @override
  String get clUiSpace => '空格';

  @override
  String get clUiMouseLeft => '鼠标左键';

  @override
  String get clUiMouseRight => '鼠标右键';

  @override
  String get clUiMouseMiddle => '鼠标中键';

  @override
  String get clUiMouseBack => '鼠标后退键';

  @override
  String get clUiMouseForward => '鼠标前进键';

  @override
  String get clRecTitle => '操作录制';

  @override
  String get clRecEmpty => '暂无录制，可从文件导入或在模拟器窗口录制';

  @override
  String get clRecUndo => '撤销';

  @override
  String get clRecRedo => '重做';

  @override
  String get clRecTarget => '目标实例';

  @override
  String get clRecCopyTo => '复制到实例';

  @override
  String get clRecDone => '已复制到目标实例';

  @override
  String get clRecMerge => '追加录制';

  @override
  String get clRecSource => '选择要追加的录制';

  @override
  String get clRecName => '录制名称';

  @override
  String get clRecDelay => '间隔（毫秒）';

  @override
  String get clRecAt => '时间（毫秒）';

  @override
  String get clRecOp => '事件';

  @override
  String get clRecFinger => '指位';

  @override
  String get clRecCutBefore => '裁掉之前';

  @override
  String get clRecCutAfter => '裁掉之后';

  @override
  String get clRecRemove => '删除事件';

  @override
  String get clRecConfirmDiscard => '放弃未保存的录制修改？';

  @override
  String get clRecGesture => '删除手势';

  @override
  String get clRecCut => '请保留完整的按下和抬起动作';

  @override
  String get clRecLast => '至少保留一个事件';

  @override
  String get clRecConvert => '导出为单次宏';

  @override
  String get clRecNormal => '按原始时间导出，不含倍速和循环';

  @override
  String get clRecFull => '每个实例最多保存 128 条录制';

  @override
  String get clRecPrev => '上一页';

  @override
  String get clRecNext => '下一页';

  @override
  String get clRecTouchDown => '按下';

  @override
  String get clRecTouchMove => '移动';

  @override
  String get clRecTouchUp => '抬起';

  @override
  String get clRecChanged => '尚未保存';

  @override
  String get clRecSaved => '已保存';

  @override
  String get clRecSave => '保存录制库';

  @override
  String get clRecAll => '导出全部';

  @override
  String get clRecReload => '重新加载';

  @override
  String get clRecLarge => '每条录制最多 60000 个事件，最长 1 小时';

  @override
  String get clRecBlank => '请选择包含录制的文件';

  @override
  String get clRecDelete => '删除这条录制？';

  @override
  String get clRecSpeed => '倍速';

  @override
  String get clRecLimit => '循环次数';

  @override
  String get clRecGap => '循环间隔（毫秒）';

  @override
  String get clRecDuration => '循环时长（毫秒）';

  @override
  String get clRecManual => '手动停止';

  @override
  String get clRecCount => '按次数';

  @override
  String get clRecDurationMode => '按时长';

  @override
  String get clRecMode => '循环方式';

  @override
  String get workspaceLayout => '工作区布局';

  @override
  String get navigationLayout => '侧栏导航';

  @override
  String get cardPanelLayout => '卡片与面板';

  @override
  String get workspaceLayoutHint => '侧栏导航提供客户端工具，卡片与面板支持拖动布局和原位操作实例。';

  @override
  String get clMacroRunMode => '运行方式';

  @override
  String get clMacroOnce => '单次';

  @override
  String get clMacroHoldLoop => '按住循环';

  @override
  String get clMacroToggleLoop => '切换循环';

  @override
  String get clMacroReentry => '运行中重按';

  @override
  String get clMacroIgnore => '忽略';

  @override
  String get clMacroRestart => '重新开始';

  @override
  String get clMacroUnlimited => '不限制';

  @override
  String get clMacroNeedControls => '可离线预演和导出。保存需要打开支持循环宏的新引擎窗口。';

  @override
  String get clMacroWheelUp => '滚轮向上';

  @override
  String get clMacroWheelDown => '滚轮向下';

  @override
  String get clMacroHoldKey => '按住循环和两段宏需要能按住的按键，请更换绑定。';

  @override
  String get clMacroUsedTrigger => '此按键已被占用，请更换按键或先解绑。';

  @override
  String get clMacroReservedF11 => '单按 F11 切换全屏。请搭配 Ctrl、Shift 或 Alt 录入。';
}
