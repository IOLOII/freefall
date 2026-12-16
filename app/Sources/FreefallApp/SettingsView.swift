import FreefallClient
import FreefallCore
import SwiftUI

/// Settings: 700 x 520, sidebar + grouped forms.
struct SettingsView: View {
    enum Pane: String, CaseIterable, Identifiable {
        case general = "General", voice = "Voice", models = "Models", safety = "Safety", shortcuts = "Shortcuts", privacy = "Privacy", about = "About"
        var id: String { rawValue }
        var title: String { L(rawValue) }
        var icon: (String, Color) {
            switch self {
            case .general: return ("gearshape.fill", .gray)
            case .voice: return ("mic.fill", P.canopy)
            case .models: return ("cpu", P.sky)
            case .safety: return ("shield.fill", P.hold)
            case .shortcuts: return ("command", .gray)
            case .privacy: return ("lock.fill", P.landed)
            case .about: return ("info", .gray)
            }
        }
    }

    @ObservedObject var state: AppState
    @StateObject var perms = PermissionsModel()
    @State var pane: Pane? = .general
    @State var magpieModels: [String] = []

    var body: some View {
        NavigationSplitView {
            List(Pane.allCases, selection: $pane) { p in
                Label {
                    Text(p.title).font(T.body)
                } icon: {
                    Image(systemName: p.icon.0).font(.system(size: 10, weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                        .background(RoundedRectangle(cornerRadius: 5).fill(p.icon.1.opacity(0.85)))
                }
                .tag(p)
            }
            .navigationSplitViewColumnWidth(170)
        } detail: {
            Group {
                switch pane ?? .general {
                case .general: general
                case .models: models
                case .safety: safety
                case .privacy: privacy
                case .shortcuts: shortcuts
                case .voice: voice
                case .about: about
                }
            }
            .formStyle(.grouped)
            .toggleStyle(CanopySwitch())
            .safeAreaInset(edge: .top, spacing: 0) {
                Text((pane ?? .general).title).font(T.title).foregroundStyle(P.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20).padding(.top, 14)
            }
        }
        .tint(P.canopy)
        .frame(width: 700, height: 520)
        .onAppear { perms.poll() }
    }

    var general: some View {
        Form {
            Section(header: FormHeader(L("Language"))) {
                Picker(L("Interface language"), selection: $state.language) {
                    ForEach(AppLanguage.allCases, id: \.rawValue) { lang in
                        Text(lang.displayName).tag(lang.rawValue)
                    }
                }
            }
            Section(header: FormHeader(L("Behaviour"))) {
                LabeledContent(L("Input mode")) {
                    ModeSegments(mode: $state.mode, driveAllowed: state.driveConsent).frame(width: 250)
                }
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(L("Speed"))
                        Spacer()
                        Text(L("Careful")).font(T.caption).foregroundStyle(P.ink3)
                        Slider(value: $state.speed, in: 0...1, step: 0.5).frame(width: 150)
                        Text(L("Fast")).font(T.caption).foregroundStyle(P.ink3)
                    }
                    Text(L("Careful waits for the screen to settle after every step.")).font(T.callout).foregroundStyle(P.ink2)
                }
                Toggle(L("Show the buddy"), isOn: $state.showBuddy)
                Toggle(L("Follow my cursor when idle"), isOn: $state.followCursor)
            }
            safetySection
            brainSection
        }
    }

    var safetySection: some View {
        Section(header: FormHeader(L("Safety"))) {
            Toggle(L("Confirm before sending, deleting or paying"), isOn: $state.confirmRisky)
            Stepper(value: $state.countdown, in: 1...10) {
                HStack { Text(L("Countdown")); Spacer(); Text(String(format: L("%d s"), state.countdown)).font(T.mono.monospacedDigit()).foregroundStyle(P.ink2) }
            }
            Toggle(isOn: $state.driveConsent) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Allow Drive mode"))
                    Text(L("Drive uses your real mouse and keyboard. Press Esc twice to stop.")).font(T.callout).foregroundStyle(P.ink2)
                }
            }
            LabeledContent(L("Stop")) { Text(L("Esc twice, always on")).foregroundStyle(P.ink2) }
        }
    }

    var brainSection: some View {
        Section(header: FormHeader(L("Brain"))) {
            LabeledContent(L("Brain")) {
                HStack(spacing: 8) {
                    statusDot
                    TextField("", text: $state.brainURL).font(T.mono).textFieldStyle(.roundedBorder).frame(width: 230)
                    if case .unreachable = state.status { Button(L("Retry")) { state.connect() } }
                }
            }
            if let note = state.brainNote {
                Text(note).font(T.callout).foregroundStyle(P.ink2).textSelection(.enabled)
            }
            Toggle(isOn: $state.autoStartBrain) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Start the brain automatically"))
                    Text(L("When nothing answers at a local brain URL, Freefall starts one with your model and keys."))
                        .font(T.callout).foregroundStyle(P.ink2)
                }
            }
            LabeledContent(L("Provider and model")) {
                HStack {
                    Picker("", selection: Binding(get: { state.provider }, set: { name in
                        state.provider = name
                        state.model = BrainLaunch.provider(named: name).defaultModel
                        state.brainSettingsChanged()
                    })) {
                        ForEach(BrainLaunch.providers, id: \.name) { Text(L($0.name)).tag($0.name) }
                    }.labelsHidden().frame(width: 110)
                    if state.provider == "Magpie" && !magpieModels.isEmpty {
                        Picker("", selection: Binding(get: { state.model }, set: { value in
                            state.model = value
                            state.brainSettingsChanged()
                        })) {
                            ForEach(magpieModels, id: \.self) { m in Text(m).font(T.mono).tag(m) }
                        }
                        .labelsHidden().frame(width: 250)
                    } else {
                        TextField("", text: $state.model).font(T.mono).textFieldStyle(.roundedBorder).frame(width: 130)
                            .onSubmit { state.brainSettingsChanged() }
                    }
                }
            }
            Section(header: FormHeader(L("Live mode"))) {
                LabeledContent(L("Live model")) {
                    TextField("qwen:qwen3.8-omni-flash-realtime", text: $state.liveProvider)
                        .font(T.mono).textFieldStyle(.roundedBorder).frame(width: 250)
                        .onSubmit { state.brainSettingsChanged() }
                }
                Text(L("Live needs a realtime model and its API key. Qwen Omni realtime uses DASHSCOPE_API_KEY; Gemini Live uses GEMINI_API_KEY; OpenAI Realtime uses OPENAI_API_KEY."))
                    .font(T.callout).foregroundStyle(P.ink2)
            }
        }
    }

    var statusDot: some View {
        let (text, color): (String, Color) = {
            switch state.status {
            case .connected: return (L("Connected"), P.landed)
            case .connecting: return (L("Connecting"), P.hold)
            case .unreachable: return (L("Not reachable"), P.cutaway)
            case .off: return (L("Not connected"), P.ink3)
            }
        }()
        return HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text).font(T.caption).foregroundStyle(P.ink2)
        }
    }

    @State var keyDraft = ""
    @State var keyAccount = "OPENAI_API_KEY"
    @State var keySaved = false
    @State var replacing = false
    @State var saveFailed = false

    var models: some View {
        Form {
            brainSection
            Section(header: FormHeader(L("API keys"))) {
                Picker(L("Key"), selection: $keyAccount) {
                    ForEach(BrainLaunch.keyAccounts, id: \.self) { Text($0).font(T.mono) }
                }
                .onChange(of: keyAccount) { _, _ in
                    replacing = false
                    saveFailed = false
                    keyDraft = ""
                }
                if KeychainStore.has(account: keyAccount) && !replacing {
                    LabeledContent(L("Saved in Keychain")) {
                        Button(L("Replace")) { replacing = true }
                    }
                } else {
                    HStack {
                        SecureField(L("Paste the key"), text: $keyDraft)
                        Button(L("Save")) {
                            saveFailed = !KeychainStore.save(keyDraft.trimmingCharacters(in: .whitespacesAndNewlines), account: keyAccount)
                            guard !saveFailed else { return }
                            replacing = false
                            keyDraft = ""
                            keySaved.toggle()
                            state.brainSettingsChanged()
                        }.disabled(keyDraft.isEmpty)
                    }
                }
                if saveFailed { Text(L("Could not save to Keychain. Try again.")).foregroundStyle(.red) }
                Text(L("Keys stay in your login Keychain. Freefall hands the selected model's key (and the OpenAI key, for voice) only to the brain it starts on this Mac, as that process's environment: never over the network, never to files or logs. Saving a key or changing the model restarts that brain. A brain you start yourself, or a remote one, uses its own environment."))
                    .font(T.callout).foregroundStyle(P.ink2)
            }
            .id(keySaved)
        }
        .onAppear { loadMagpieModels() }
    }

    func loadMagpieModels() {
        guard let url = URL(string: "http://127.0.0.1:3425/v1/models") else { return }
        var req = URLRequest(url: url)
        req.timeoutInterval = 3
        req.setValue("Bearer magpie-local", forHTTPHeaderField: "Authorization")
        URLSession.shared.dataTask(with: req) { data, _, _ in
            guard let data,
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = obj["data"] as? [[String: Any]] else { return }
            var ids = list.compactMap { $0["id"] as? String }
            ids = ids.filter { !$0.contains("qwen-audio") && !$0.hasSuffix("-tts") && !$0.contains("tts-") }
            ids.sort()
            DispatchQueue.main.async {
                if !state.model.isEmpty && !ids.contains(state.model) { ids.insert(state.model, at: 0) }
                magpieModels = ids
            }
        }.resume()
    }

    var safety: some View { Form { safetySection } }

    var privacy: some View {
        Form {
            Section(header: FormHeader(L("What the model sees"))) {
                Toggle(L("Let the model see Freefall"), isOn: $state.letModelSeeFreefall)
                Text(L("Off: the buddy, pills and popover are hidden from screen capture.")).font(T.callout).foregroundStyle(P.ink2)
            }
            Section(header: FormHeader(L("Permissions"))) {
                Text(L("Freefall needs three permissions, in this order: Microphone, Screen Recording and Accessibility. Turn each on below; after Screen Recording, quit and reopen Freefall."))
                    .font(T.callout).foregroundStyle(P.ink2)
                permissionRow(L("Screen Recording"), perms.screen) {
                    _ = ScreenPermission.request()
                    PermissionsModel.open("Privacy_ScreenCapture")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { perms.refresh() }
                }
                permissionRow(L("Accessibility"), perms.accessibility) {
                    _ = AXPermission.check(prompt: true)
                    PermissionsModel.open("Privacy_Accessibility")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { perms.refresh() }
                }
                permissionRow(L("Microphone"), perms.microphone) {
                    PermissionsModel.requestMicrophone { _ in perms.refresh() }
                }
                HStack {
                    Button(L("Run the permission guide again")) { state.openOnboarding?() }.buttonStyle(LinkButton())
                    Spacer()
                    if perms.screen && perms.accessibility && perms.microphone {
                        Text(L("All three are on.")).font(T.callout).foregroundStyle(P.landed)
                    }
                }
            }
        }
    }

    func permissionRow(_ name: String, _ ok: Bool, _ action: @escaping () -> Void) -> some View {
        LabeledContent(name) {
            HStack {
                Image(systemName: ok ? "checkmark.circle.fill" : "circle").foregroundStyle(ok ? P.landed : P.ink3)
                Button(L(ok ? "Open" : "Grant")) { action() }
            }
        }
    }

    var shortcuts: some View {
        Form {
            Section(header: FormHeader(L("Keys"))) {
                LabeledContent(L("Push to talk")) {
                    ShortcutRecorder(combo: $state.talkCombo)
                }
                Toggle(L("Tap once to start, tap again to stop"), isOn: $state.talkToggle)
                Text(L("Click the recorder, then press a new shortcut with Control, Option, Shift or Command. With tap-to-toggle on, press once to start talking and again to send; turn it off to hold-to-talk."))
                    .font(T.callout).foregroundStyle(P.ink2)
                if !state.hotkeyRegistered {
                    Text(L("This shortcut could not be registered. It may be used by the system; try another combination."))
                        .font(T.callout).foregroundStyle(P.cutaway)
                }
                LabeledContent(L("Stop everything")) { Keycap(text: "Esc Esc") }
                LabeledContent(L("Confirm / cancel")) { HStack { Keycap(text: "Return"); Keycap(text: "Esc") } }
            }
        }
    }

    var voice: some View {
        Form {
            Section(header: FormHeader(L("Voice"))) {
                LabeledContent(L("Microphone")) { Text(L("System default")).foregroundStyle(P.ink2) }
                LabeledContent(L("Format")) { Text(L("24 kHz mono, 40 ms chunks")).font(T.mono).foregroundStyle(P.ink2) }
                Text(L("The microphone opens only while you hold the talk keys.")).font(T.callout).foregroundStyle(P.ink2)
                Text(L("Live mode keeps the microphone open and watches the screen continuously. Turn Live on in the popover, then just speak normally; turn it off to stop.")).font(T.callout).foregroundStyle(P.ink2)
                Text(String(format: L(state.talkToggle ? "Current voice shortcut: %@. Tap once to start, tap again to finish. You can also click the microphone button once to start and again to finish." : "Current push-to-talk shortcut: %@. Hold it to talk, release to send. You can also click the microphone button once to start and again to finish."), comboDisplay(state.talkCombo)))
                    .font(T.callout).foregroundStyle(P.ink2)
            }
        }
    }

    var about: some View {
        Form {
            Section {
                HStack(spacing: 12) {
                    DropMark(size: 36)
                    VStack(alignment: .leading) {
                        Text("Freefall").font(T.title)
                        Text(String(format: L("Version %@. Open source, model-agnostic."), Freefall.version)).font(T.callout).foregroundStyle(P.ink2)
                    }
                }
            }
        }
    }
}
