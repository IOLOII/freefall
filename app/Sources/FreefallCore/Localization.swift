import Foundation

/// The interface language the user picked. `system` follows the Mac's preferred
/// language. The choice is kept in UserDefaults under "language"; views call
/// `L("English text")` so switching it redraws every window.
public enum AppLanguage: String, CaseIterable, Sendable {
    case system = "system"
    case english = "en"
    case chinese = "zh-Hans"

    public var displayName: String {
        switch self {
        case .system: return L("System")
        case .english: return "English"
        case .chinese: return "简体中文"
        }
    }

    public static var stored: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: "language") ?? "") ?? .system
    }

    public static var isChinese: Bool {
        switch stored {
        case .chinese: return true
        case .english: return false
        case .system: return Locale.preferredLanguages.first?.hasPrefix("zh") ?? false
        }
    }
}

/// Translate an interface string. The English text is the key; a missing entry
/// falls back to English so a new label never breaks the UI.
public func L(_ text: String) -> String {
    AppLanguage.isChinese ? (zhHans[text] ?? text) : text
}

private let zhHans: [String: String] = [
    // Language picker
    "System": "跟随系统",
    "Language": "语言",
    "Interface language": "界面语言",

    // Common
    "Settings": "设置",
    "History": "历史",
    "Quit": "退出",
    "Retry": "重试",
    "Open": "打开",
    "Save": "保存",
    "Replace": "替换",
    "Cancel": "取消",
    "Now": "立即",
    "Current task": "当前任务",
    "Stop": "停止",
    "Continue": "继续",
    "Done": "完成",
    "Skip": "跳过",
    "on": "开",
    "off": "关",

    // Buddy states
    "Ready": "就绪",
    "You": "你",
    "Listening": "等待指令",
    "Listening now": "正在听",
    "Thinking": "思考中",
    "Working": "执行中",
    "Waiting for you": "等待你的确认",
    "Paused": "已暂停",
    "Error": "出错",

    // Modes
    "Dry-run": "试运行",
    "Background": "后台执行",
    "Drive": "驾驶模式",
    "Shows what it would do. Nothing is clicked.": "只显示它准备怎么做，不会点击任何内容。",
    "Works inside the target app. Your pointer stays put.": "只在目标应用中操作，不会移动你的鼠标指针。",
    "Uses your real mouse and keyboard. Move to take over.": "使用真实的鼠标和键盘操作。移动鼠标即可接管。",
    "Turn on Allow Drive mode in Settings first": "请先在设置中开启“允许驾驶模式”",
    "Guide": "讲解",
    "Explains and highlights. It never clicks.": "只讲解并高亮，永不点击。",

    // Settings panes
    "General": "通用",
    "Voice": "语音",
    "Models": "模型",
    "Safety": "安全",
    "Shortcuts": "快捷键",
    "Privacy": "隐私",
    "About": "关于",

    // Settings — General
    "Behaviour": "行为",
    "Input mode": "输入模式",
    "Speed": "速度",
    "Careful": "谨慎",
    "Fast": "快速",
    "Careful waits for the screen to settle after every step.": "谨慎模式会在每一步后等待屏幕稳定。",
    "Show the buddy": "显示桌面伙伴",
    "Follow my cursor when idle": "空闲时跟随鼠标",
    "Confirm before sending, deleting or paying": "发送、删除或付款前先确认",
    "Countdown": "倒计时",
    "Allow Drive mode": "允许驾驶模式",
    "Drive uses your real mouse and keyboard. Press Esc twice to stop.": "驾驶模式会使用真实的鼠标和键盘。连按两次 Esc 可停止。",
    "Esc twice, always on": "双击 Esc（始终启用）",

    // Settings — Brain / Models
    "Brain": "本地大脑",
    "Connected": "已连接",
    "Connecting": "连接中",
    "Not reachable": "无法连接",
    "Not connected": "未连接",
    "Start the brain automatically": "自动启动大脑",
    "When nothing answers at a local brain URL, Freefall starts one with your model and keys.": "当本地大脑地址没有响应时，Freefall 会用你选择的模型和密钥自动启动一个。",
    "Provider and model": "服务商与模型",
    "API keys": "API 密钥",
    "Key": "密钥",
    "Saved in Keychain": "已保存到钥匙串",
    "Paste the key": "粘贴密钥",
    "Could not save to Keychain. Try again.": "无法保存到钥匙串，请重试。",
    "Keys stay in your login Keychain. Freefall hands the selected model's key (and the OpenAI key, for voice) only to the brain it starts on this Mac, as that process's environment: never over the network, never to files or logs. Saving a key or changing the model restarts that brain. A brain you start yourself, or a remote one, uses its own environment.": "密钥只保存在你的登录钥匙串中。Freefall 只会把所选模型的密钥（以及用于语音的 OpenAI 密钥）通过进程环境变量交给它在本机启动的大脑：不会通过网络发送，也不会写入文件或日志。保存密钥或更改模型会重启该大脑。你自己启动的大脑或远程大脑则使用它自己的环境变量。",

    // Settings — Privacy
    "What the model sees": "模型能看到什么",
    "Let the model see Freefall": "允许模型看到 Freefall",
    "Off: the buddy, pills and popover are hidden from screen capture.": "关闭后，桌面伙伴、状态条和弹出面板不会出现在屏幕截图中。",
    "Permissions": "权限",
    "Freefall needs three permissions, in this order: Microphone, Screen Recording and Accessibility. Turn each on below; after Screen Recording, quit and reopen Freefall.": "Freefall 需要三个权限，按顺序依次是：麦克风、屏幕录制、辅助功能。请在下方逐个开启；屏幕录制开启后需要退出并重新打开 Freefall。",
    "Grant": "去授权",
    "Run the permission guide again": "重新运行权限引导",
    "All three are on.": "三个权限都已开启。",
    "After you turn it on, quit and reopen Freefall for it to take effect.": "打开开关后，请退出并重新打开 Freefall 才能生效。",
    "No dialog? Reset and ask again": "没有弹出授权框？重置后重新请求",
    "Screen Recording": "屏幕录制",
    "Accessibility": "辅助功能",
    "Microphone": "麦克风",

    // Settings — Shortcuts / Voice / About
    "Keys": "按键",
    "Push to talk": "按住说话",
    "Press keys… (Esc cancels)": "请按下快捷键…（Esc 取消）",
    "Click the recorder, then press a new shortcut with Control, Option, Shift or Command. Hold it to talk; release to send.": "点击录制按钮，然后按下包含 Control、Option、Shift 或 Command 的新快捷键。按住说话，松开提交。",
    "Current push-to-talk shortcut: %@. Hold it to talk, release to send. You can also click the microphone button once to start and again to finish.": "当前按住说话快捷键：%@。按住开始说话，松开提交；也可以点击面板里的麦克风按钮，点一下开始，再点一下结束。",
    "Stop everything": "全部停止",
    "Confirm / cancel": "确认 / 取消",
    "System default": "系统默认",
    "Format": "格式",
    "24 kHz mono, 40 ms chunks": "24 kHz 单声道，40 ms 分片",
    "The microphone opens only while you hold the talk keys.": "只有按住说话快捷键时才会打开麦克风。",
    "Version %@. Open source, model-agnostic.": "版本 %@。开源，支持多种模型。",

    // Popover
    "Starting the brain": "正在启动大脑",
    "Stop listening": "停止收音",
    "Talk": "说话",
    "Ask Freefall to do something": "让 Freefall 做点什么",
    "Ask Freefall to do something, or hold the talk key": "输入任务，或按住说话快捷键",
    "Ask Freefall to do something, or press the talk key": "输入任务，或按一下说话快捷键",
    "Tap once to start, tap again to stop": "按一下开始，再按一下结束",
    "This shortcut could not be registered. It may be used by the system; try another combination.": "这个快捷键注册失败，可能已被系统占用，请换一个组合键。",
    "Click the recorder, then press a new shortcut with Control, Option, Shift or Command. With tap-to-toggle on, press once to start talking and again to send; turn it off to hold-to-talk.": "点击录制按钮，然后按下包含 Control、Option、Shift 或 Command 的新快捷键。开启“按一下开始，再按一下结束”时按一下开始说话、再按一下提交；关闭时按住说话、松开提交。",
    "Current voice shortcut: %@. Tap once to start, tap again to finish. You can also click the microphone button once to start and again to finish.": "当前语音快捷键：%@。按一下开始说话，再按一下结束提交；也可以点击面板里的麦克风按钮，点一下开始，再点一下结束。",
    "Live": "实时模式",
    "Live mode": "实时模式",
    "Live listening": "实时模式 · 正在听",
    "Live active": "实时中",
    "Turn Live on, then just speak normally. It hears you and watches the screen; turn it off to stop.": "打开后直接说话即可，无需按快捷键；它会持续收听并观察屏幕，关闭开关结束。",
    "Live is on: just speak normally. It keeps hearing you and watching the screen; turn it off to stop.": "开启后直接说话即可，无需按快捷键；它会持续收听并观察屏幕，关闭开关即结束。",
    "Live mode keeps the microphone open and watches the screen continuously. Turn Live on in the popover, then just speak normally; turn it off to stop.": "实时模式会保持麦克风持续收音并连续观察屏幕。在面板中打开“实时模式”后直接说话即可，关闭开关结束。",
    "Live model": "实时模型",
    "Live needs a realtime model and its API key. Qwen Omni realtime uses DASHSCOPE_API_KEY; Gemini Live uses GEMINI_API_KEY; OpenAI Realtime uses OPENAI_API_KEY.": "实时模式需要一个实时多模态模型及对应的 API 密钥。Qwen Omni 实时模型使用 DASHSCOPE_API_KEY；Gemini Live 使用 GEMINI_API_KEY；OpenAI Realtime 使用 OPENAI_API_KEY。",
    "cannot start the live session": "无法启动实时模式，请检查实时模型和密钥配置",
    "Listening and watching": "正在听并观察屏幕",
    "Talk while it watches and acts": "边说边让它观察并执行",
    "The Demo model always runs as a dry run: it plans and clicks nothing.": "演示模型始终以试运行方式运行：只做规划，不会点击任何东西。",
    "Stop task": "停止任务",
    "in %d s": "%d 秒后",
    "Recent": "最近",
    "See all": "查看全部",
    "Nothing yet. Ask for something above.": "还没有记录。可以在上方输入任务。",
    "%d m": "%d 分钟",
    "%d h": "%d 小时",

    // History
    "Today": "今天",
    "Yesterday": "昨天",
    "Earlier": "更早",
    "Search tasks": "搜索任务",
    "No tasks yet": "还没有任务",
    "Replay in Dry-run": "以试运行重放",
    "Replay in Background": "以后台执行重放",
    "Replay in Drive": "以驾驶模式重放",
    "Replaying in %@…": "正在%@重放…",
    "Copy log": "复制日志",
    "See": "观察",
    "Send": "发送",
    "Think": "思考",
    "Act": "执行",
    "App": "应用",
    "Check": "校验",
    "Waited for you": "等待你确认",
    "waited %.1f s for you": "等待你 %.1f 秒",
    "%d actions": "%d 个动作",
    ", %.1f s of it waiting for you": "，其中等待你 %.1f 秒",
    "Action %d, %@, %.1f seconds: think %d milliseconds, act %d": "动作 %d，%@，共 %.1f 秒：思考 %d 毫秒，执行 %d",
    "%.1f s": "%.1f 秒",
    "%.2f s": "%.2f 秒",
    "%d s": "%d 秒",
    "%.0f s": "%.0f 秒",
    "%.0f min": "%.0f 分钟",
    "%.0f h": "%.0f 小时",

    // Onboarding
    "Step %d of %d": "第 %d / %d 步",
    "Let Freefall hear you": "让 Freefall 听见你",
    "Freefall listens only while you hold the talk keys. Audio goes to the model you pick and nowhere else.": "只有按住说话快捷键时，Freefall 才会收音。音频只会发送给你选择的模型，不会发往其他地方。",
    "Waiting for Microphone": "等待麦克风授权",
    "Let Freefall see your screen": "让 Freefall 看到你的屏幕",
    "Freefall looks at your screen only while a task runs, so it knows where to click. Frames go to the model you pick and nowhere else.": "只有任务运行时，Freefall 才会查看你的屏幕，以便知道该点击哪里。屏幕画面只会发送给你选择的模型。",
    "Waiting for Screen Recording": "等待屏幕录制授权",
    "Let Freefall use your apps": "让 Freefall 操作你的应用",
    "Accessibility lets Freefall press buttons and type for you, and stop the moment you touch the mouse or keyboard.": "辅助功能权限让 Freefall 能替你按按钮和输入文字；一旦你触碰鼠标或键盘，它会立刻停止。",
    "Waiting for Accessibility": "等待辅助功能授权",
    "Pick a model": "选择模型",
    "Any provider works. Your key goes to the login Keychain and is handed only to the brain Freefall starts on this Mac.": "任何服务商都可以。密钥会存入登录钥匙串，只会交给 Freefall 在本机启动的大脑。",
    "Try a dry run": "试运行一次",
    "Freefall looks at your screen and plans its steps. Dry run: it draws where it would act and clicks nothing.": "Freefall 会查看你的屏幕并规划步骤。试运行只画出它准备操作的位置，不会点击任何东西。",
    "Say hi": "打个招呼",
    "Hold the two keys and say hello. Let go when you are done.": "按住这两个键，说声你好，说完后松开。",
    "Open System Settings": "打开系统设置",
    "Not now": "以后再说",
    "Start using Freefall": "开始使用 Freefall",
    "Skip for now": "暂时跳过",
    "Provider": "服务商",
    "Model": "模型",
    "Paste your %@ key": "粘贴你的 %@ 密钥",
    "%@ saved in Keychain": "%@ 已保存到钥匙串",
    "Use the Demo model": "使用演示模型",
    "Model: %@": "模型：%@",
    "Planning on your screen": "正在分析你的屏幕",
    "Planned %d step(s). Nothing was clicked or typed.": "已规划 %d 步，没有点击或输入任何内容。",
    "Run again": "再次运行",
    "Run a dry run": "运行一次试运行",
    "DRY RUN": "试运行",
    "Hi. I'm here when you need me.": "嗨，需要我的时候我就在。",
    "Search": "搜索",

    // Providers and brain notes
    "Local": "本地模型",
    "Demo": "演示模型",
    "Magpie": "Magpie 网关",
    "Local Magpie gateway: 127.0.0.1:3425": "本机 Magpie 网关（127.0.0.1:3425）里已配置的模型",
    "One key for many models: openrouter.ai/keys": "一个密钥即可使用多种模型：openrouter.ai/keys",
    "Runs on this Mac with Ollama, no key needed": "用 Ollama 在本机运行，无需密钥",
    "A scripted model for a first look: no key, no network": "脚本演示模型，无需密钥和网络",
    "Using the brain already running at %@.": "已连接到正在运行的本地大脑 %@。",
    " Your %@ key is saved in Freefall, but this brain was started outside the app and uses its own environment (%@).": " Freefall 中保存了你的 %@ 密钥，但这个大脑是在应用外启动的，使用的是它自己的环境变量（%@）。",
    "%@ needs a key. Paste it in Settings > Models.": "%@ 需要密钥，请在“设置 > 模型”中粘贴。",
    " Or go back and pick the Demo model.": " 或者返回并选择演示模型。",
    "The dry run stopped before it finished.": "试运行在完成前被停止。",
    "Find the most obvious button on screen and say what it does. Dry run: do not change anything.": "找出屏幕上最明显的按钮，并说明它的作用。试运行：不要做任何更改。",
    "dry run finished, nothing was sent to your apps": "试运行完成，没有向你的应用发送任何内容",
    "Freefall could not find its brain. In the Freefall folder, run: make app": "Freefall 找不到它的大脑。请在 Freefall 目录中运行：make app",
    "The brain's Python setup is incomplete. In the Freefall folder, run: make app": "大脑的 Python 环境不完整。请在 Freefall 目录中运行：make app",
    "Port %d is taken by another program. Quit it, or change the brain URL in Settings.": "端口 %d 已被其他程序占用。请退出该程序，或在设置中更改大脑地址。",
    "The folder ~/.freefall is shared with other users. Run: chmod 700 ~/.freefall": "~/.freefall 目录与其他用户共享。请运行：chmod 700 ~/.freefall",
    "The brain needs Python 3.11 or newer. Run: make app": "大脑需要 Python 3.11 或更高版本。请运行：make app",
    "The brain stopped: %@": "大脑已停止：%@",
    "The brain did not start. See ~/Library/Logs/Freefall/brain.log": "大脑未能启动。请查看 ~/Library/Logs/Freefall/brain.log",

    // Server / overlay messages
    "Invalid event or busy session": "事件无效或会话正忙",
    "Cannot transcribe or start task": "无法转写语音或启动任务",
    "Microphone unavailable": "麦克风不可用",
    "No audio was captured": "没有录到音频",
    "Blocked for safety": "因安全策略被阻止",
    "Blocked by another app": "被其他应用阻止",
    "Task failed": "任务失败",
    "Task ended without verification": "任务未经验证就结束了",
    "Freefall, %@": "Freefall，%@",
    "Freefall wants to %@ in %d seconds": "Freefall 想要%@（%d 秒后）",
    "Do it now": "立即执行",
]
