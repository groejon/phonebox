import SwiftUI
import PhoneBoxKit
import Network

struct DeskSettings: View {
    let computer: PairedComputer
    @AppStorage("muteFeedback") private var mute = false
    @AppStorage("disableDictation") private var disableSpeech = false
    @AppStorage("keepAwake") private var keepAwake = false
    @AppStorage("shiftPanel") private var shift = false
    #if PHONEBOX_WIDGETS
    @AppStorage("liveStats") private var liveStats = false
    #endif
    @State private var mac = ""
    @State private var sent = false

    var body: some View {
        Section("Desk panel") {
            #if PHONEBOX_WIDGETS
            if #available(iOS 16.2, *) {
                Toggle("Show CPU and RAM on Lock Screen", isOn: $liveStats)
                    .onChange(of: liveStats) { if !$0 { PanelActivity.end() } }
            }
            #endif
            Toggle("Keep screen awake", isOn: $keepAwake)
            Toggle("OLED pixel shift", isOn: $shift)
            Toggle("Mute haptics", isOn: $mute)
            Toggle("Disable dictation", isOn: $disableSpeech)
            if let url = URL(string: "phonebox://show/" + computer.id) {
                Button("Copy Shortcuts link") { UIPasteboard.general.url = url }
            }
        }
        Section {
            TextField("02:AA:BB:CC:DD:EE", text: $mac)
                .autocapitalization(.allCharacters).disableAutocorrection(true)
                .onAppear { mac = UserDefaults.standard.string(forKey: "wake." + computer.id) ?? "" }
                .onChange(of: mac) { value in
                    sent = false
                    if value.isEmpty || WakePacket.make(value) != nil {
                        UserDefaults.standard.set(value, forKey: "wake." + computer.id)
                    }
                }
            Button(sent ? "Wake requested" : "Wake computer") {
                guard let packet = WakePacket.make(mac) else { return }
                sent = true
                for address in computer.hosts where PairLink.isLocalAddress(address) && !address.hasPrefix("100.") {
                    let params = NWParameters.udp
                    params.requiredInterfaceType = .wifi
                    let connection = NWConnection(host: NWEndpoint.Host(address), port: 9, using: params)
                    connection.start(queue: .main)
                    connection.send(content: packet, completion: .contentProcessed { _ in connection.cancel() })
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { connection.cancel() }
                }
            }
            .disabled(WakePacket.make(mac) == nil || !computer.hosts.contains { !$0.hasPrefix("100.") })
        } header: {
            Text("Wake-on-LAN")
        } footer: {
            Text("Enter the computer’s Ethernet MAC. Wi-Fi unicast only. Requires a reachable local IP and a network that still knows the sleeping device.")
        }
    }
}
