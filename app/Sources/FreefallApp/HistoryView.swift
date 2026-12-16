import FreefallClient
import FreefallCore
import SwiftUI

/// History: tasks by day, each action with its six clocks
/// (See, Send, Think, Act, App, Check). 780 x 520.
struct HistoryView: View {
    @ObservedObject var state: AppState
    @State var selection: String?
    @State var query = ""

    var filtered: [TaskRecord] {
        query.isEmpty ? state.tasks : state.tasks.filter { L($0.title).localizedCaseInsensitiveContains(query) || $0.title.localizedCaseInsensitiveContains(query) }
    }

    var groups: [(String, [TaskRecord])] {
        let cal = Calendar.current
        var today: [TaskRecord] = [], yesterday: [TaskRecord] = [], earlier: [TaskRecord] = []
        for t in filtered {
            if cal.isDateInToday(t.started) { today.append(t) } else if cal.isDateInYesterday(t.started) { yesterday.append(t) } else { earlier.append(t) }
        }
        return [(L("Today"), today), (L("Yesterday"), yesterday), (L("Earlier"), earlier)].filter { !$0.1.isEmpty }
    }

    var body: some View {
        // A plain split keeps the sidebar at a fixed width. NavigationSplitView
        // with a hidden title bar could shift the whole window when the detail
        // changed from a short task to a long one.
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass").font(.system(size: 11, weight: .medium)).foregroundStyle(P.ink3)
                    TextField("", text: $query, prompt: Text(L("Search tasks")))
                        .textFieldStyle(.plain).font(T.body).foregroundStyle(P.ink)
                }
                .padding(.horizontal, 8)
                .frame(height: 26)
                .background(RoundedRectangle(cornerRadius: 6).fill(P.surface))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(P.hairline, lineWidth: 0.5))
                .padding(.horizontal, 8).padding(.vertical, 8)
                List(selection: $selection) {
                    ForEach(groups, id: \.0) { g in
                        Section(g.0) {
                            ForEach(g.1) { t in row(t).tag(t.id) }
                        }
                    }
                }
                .listStyle(.sidebar)
            }
            .frame(width: 230)
            .background(.regularMaterial)

            Divider().overlay(P.hairline)

            Group {
                if let t = state.tasks.first(where: { $0.id == selection }) ?? state.tasks.first(where: { $0.state != "active" }) ?? state.tasks.first {
                    detail(t)
                } else {
                    Text(L("No tasks yet")).font(T.body).foregroundStyle(P.ink2)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(P.surface)
        }
        .tint(P.canopy)
        .frame(width: 780, height: 520)
        .clipped()
        .onAppear {
            if selection == nil { selection = (state.tasks.first { $0.state != "active" } ?? state.tasks.first)?.id }
        }
    }

    func row(_ t: TaskRecord) -> some View {
        HStack(spacing: 8) {
            StepGlyph(status: t.state == "active" ? .active : t.landed ? .done : .failed)
            VStack(alignment: .leading, spacing: 1) {
                Text(L(t.title)).font(T.body).lineLimit(1)
                Text(t.started.formatted(date: .omitted, time: .shortened)).font(T.caption).foregroundStyle(P.ink3)
            }
            Spacer()
            Text(formatDuration(t.duration)).font(T.mono.monospacedDigit()).foregroundStyle(P.ink3)
        }
        .frame(height: 34)
        .accessibilityElement(children: .combine)
    }

    func detail(_ t: TaskRecord) -> some View {
        let scale = max(1, t.steps.map(\.totalMs).max() ?? 1)
        let waited = t.steps.compactMap(\.waitedMs).reduce(0, +)
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L(t.title)).font(T.title).foregroundStyle(P.ink)
                    Text(meta(t, waited: waited)).font(T.caption).foregroundStyle(P.ink2)
                }
                if !t.notes.isEmpty {
                    Text(t.notes.map { L($0) }.joined(separator: " ")).font(T.body).foregroundStyle(P.ink2)
                        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(P.surfaceSunken))
                }
                legend
                VStack(spacing: 0) {
                    ForEach(Array(t.steps.enumerated()), id: \.1.id) { i, s in
                        actionRow(i + 1, s, scale: scale)
                        if i < t.steps.count - 1 { Divider().overlay(P.hairline) }
                    }
                }
                HStack(spacing: 8) {
                    Button(L("Replay in Dry-run")) {
                        state.replay(t.title, mode: .dryRun)
                    }.buttonStyle(SecondaryButton())
                    Button(L("Replay in Background")) {
                        state.replay(t.title, mode: .background)
                    }.buttonStyle(SecondaryButton())
                    Button(L("Replay in Drive")) {
                        state.replay(t.title, mode: .drive)
                    }.buttonStyle(SecondaryButton())
                        .disabled(!state.driveConsent)
                        .help(state.driveConsent ? "" : L("Turn on Allow Drive mode in Settings first"))
                    Button(L("Copy log")) {
                        let log = t.steps.map { "\($0.line)\t\(String(format: L("%.2f s"), $0.totalMs / 1000))" }.joined(separator: "\n")
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(log, forType: .string)
                    }.buttonStyle(SecondaryButton())
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(P.surface)
    }

    func meta(_ t: TaskRecord, waited: Double) -> String {
        let cal = Calendar.current
        let day = cal.isDateInToday(t.started) ? L("Today") : cal.isDateInYesterday(t.started) ? L("Yesterday")
            : t.started.formatted(.dateTime.day().month(.abbreviated))
        let mode = InputMode(rawValue: t.mode)?.title ?? t.mode.capitalized
        var s = "\(day) \(t.started.formatted(date: .omitted, time: .shortened)) · \(mode) · \(String(format: L("%d actions"), t.steps.count)) · \(formatDuration(t.duration))"
        if waited > 0 { s += String(format: L(", %.1f s of it waiting for you"), waited / 1000) }
        return s
    }

    static var clockNames: [String] { [L("See"), L("Send"), L("Think"), L("Act"), L("App"), L("Check")] }
    static let clockColors: [Color] = [P.ink3, P.ink3.opacity(0.5), P.canopy, P.canopyHi.opacity(0.6), P.sky, P.sky.opacity(0.45)]

    var legend: some View {
        HStack(spacing: 12) {
            ForEach(0..<6) { i in
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 2).fill(Self.clockColors[i]).frame(width: 8, height: 8)
                    Text(Self.clockNames[i]).font(T.caption).foregroundStyle(P.ink2)
                }
            }
            HStack(spacing: 4) {
                Hatch().frame(width: 8, height: 8).clipShape(RoundedRectangle(cornerRadius: 2))
                Text(L("Waited for you")).font(T.caption).foregroundStyle(P.ink2)
            }
        }
        .accessibilityHidden(true)
    }

    func actionRow(_ n: Int, _ s: Step, scale: Double) -> some View {
        let values = [s.see, s.send, s.think, s.act, s.app, s.check].map { $0 ?? 0 }
        return HStack(spacing: 10) {
            Text("\(n)").font(T.mono).foregroundStyle(P.ink3).frame(width: 14, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(s.line).font(T.mono).foregroundStyle(P.ink).lineLimit(1).truncationMode(.tail)
                Text(s.text).font(T.caption).foregroundStyle(P.ink3).lineLimit(1).truncationMode(.tail)
            }
            .frame(width: 158, alignment: .leading)
            // Fixed width: a checkmark and an xmark are not the same width, and
            // without this the bars start at a different x on each row.
            Image(systemName: s.ok ? "checkmark" : "xmark")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(s.ok ? P.canopy : P.cutaway)
                .frame(width: 12)
            ClockBar(values: values, scale: scale, waited: s.waitedMs)
                .frame(maxWidth: .infinity, alignment: .leading)
                .help(zip(Self.clockNames, values).map { "\($0) \(Int($1)) ms" }.joined(separator: "  "))
            Text(String(format: "%.2f s", s.totalMs / 1000))
                .font(T.monoStrong.monospacedDigit()).foregroundStyle(P.ink)
                .fixedSize().frame(width: 54, alignment: .trailing)
        }
        .padding(.vertical, 9)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(format: L("Action %d, %@, %.1f seconds: think %d milliseconds, act %d"), n, s.text, s.totalMs / 1000, Int(s.think ?? 0), Int(s.act ?? 0)))
    }
}

/// Amber diagonal stripes for time spent waiting on a confirmation.
struct Hatch: View {
    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(P.hold.opacity(0.25)))
            var x: CGFloat = -size.height
            while x < size.width {
                var p = Path()
                p.move(to: CGPoint(x: x, y: size.height))
                p.addLine(to: CGPoint(x: x + size.height, y: 0))
                ctx.stroke(p, with: .color(P.hold), lineWidth: 1.6)
                x += 4
            }
        }
    }
}


/// The six clocks of one action, drawn on the width the row actually has.
/// A fixed bar width used to overflow the detail pane on long tasks, which
/// pushed the seconds column around.
struct ClockBar: View {
    let values: [Double]
    let scale: Double
    let waited: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            GeometryReader { g in
                segments(width: max(1, g.size.width))
            }
            .frame(height: 10)
            if let w = waited, w > 0 {
                Text(String(format: L("waited %.1f s for you"), w / 1000))
                    .font(.system(size: 9.5)).foregroundStyle(P.hold)
            }
        }
    }

    private func segments(width: CGFloat) -> some View {
        let denom = max(1, scale)
        return HStack(spacing: 1) {
            ForEach(0..<6, id: \.self) { i in
                let w = CGFloat(max(0, values[i] / denom)) * width
                if w > 0 {
                    if i == 3, let waited, waited > 0 {
                        let ww = min(w, CGFloat(waited / denom) * width)
                        HStack(spacing: 0) {
                            RoundedRectangle(cornerRadius: 2).fill(HistoryView.clockColors[3])
                                .frame(width: max(1, w - ww))
                            Hatch().frame(width: ww).clipShape(RoundedRectangle(cornerRadius: 2))
                        }
                    } else {
                        RoundedRectangle(cornerRadius: 2).fill(HistoryView.clockColors[i])
                            .frame(width: max(1.5, w))
                    }
                }
            }
        }
        .frame(width: width, height: 10, alignment: .leading)
    }
}
