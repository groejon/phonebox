import ActivityKit
import SwiftUI
import WidgetKit

@main
struct PanelWidgets: WidgetBundle {
    var body: some Widget {
        Launcher()
        LivePanel()
    }
}

struct PanelEntry: TimelineEntry { let date: Date }
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> PanelEntry { PanelEntry(date: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (PanelEntry) -> Void) {
        completion(placeholder(in: context))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PanelEntry>) -> Void) {
        completion(Timeline(entries: [placeholder(in: context)], policy: .never))
    }
}

struct Launcher: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PhoneBoxLauncher", provider: Provider()) { _ in
            let label = Label("PhoneBox", systemImage: "desktopcomputer")
                .font(.headline).foregroundStyle(.orange)
                .widgetURL(URL(string: "phonebox://panel"))
            if #available(iOS 17, *) { label.containerBackground(.black, for: .widget) }
            else { label }
        }
        .configurationDisplayName("PhoneBox")
        .description("Open your desk panel.")
        .supportedFamilies([.systemSmall, .accessoryRectangular])
    }
}

struct LivePanel: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PanelStatus.self) { context in
            HStack {
                Image(systemName: "desktopcomputer").foregroundStyle(.orange)
                Text("CPU \(context.state.cpu)%   RAM \(context.state.ram)%")
                Spacer()
                Text(context.state.sampled, style: .relative).font(.caption)
            }.padding().opacity(context.isStale ? 0.5 : 1)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Text("CPU \(context.state.cpu)%") }
                DynamicIslandExpandedRegion(.trailing) { Text("RAM \(context.state.ram)%") }
                DynamicIslandExpandedRegion(.bottom) { Text(context.state.sampled, style: .relative) }
            } compactLeading: {
                Image(systemName: "cpu")
            } compactTrailing: {
                Text(context.isStale ? "–" : "\(context.state.cpu)%")
            } minimal: {
                Image(systemName: "desktopcomputer")
            }
        }
    }
}
