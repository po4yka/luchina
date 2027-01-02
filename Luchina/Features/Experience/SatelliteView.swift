import SwiftUI

extension SatelliteService {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .sos: app.text("Emergency SOS", table: "Satellite")
        case .messages: app.text("Messages to family and friends", table: "Satellite")
        case .roadside: app.text("Roadside assistance", table: "Satellite")
        }
    }

    var symbol: String {
        switch self {
        case .sos: "sos"
        case .messages: "message.fill"
        case .roadside: "car.fill"
        }
    }
}

extension SatelliteStep {
    func title(_ app: AppLocale) -> String {
        switch self {
        case .update: app.text("Install the latest iOS", table: "Satellite")
        case .contacts: app.text("In the Health app, fill in Medical ID and add emergency contacts", table: "Satellite")
        case .iMessage: app.text("Turn on iMessage while you have a connection", table: "Satellite")
        case .sim: app.text("Check that your SIM is active", table: "Satellite")
        case .carrier: app.text("Ask your carrier about SMS by satellite", table: "Satellite")
        case .demo: app.text("Try the demo outside. In Control Center, tap the cellular button, then Satellite. The demo does not call emergency services.", table: "Satellite")
        }
    }
}

extension ReadinessFacts {
    /// Only information: many countries do not have these functions, and the app cannot check the preparation.
    static func satellite(_ app: AppLocale, catalog: SatelliteCatalog?, isSupported: Bool?) -> (String, ReadinessLine.State) {
        guard let catalog else { return (app.text("Unknown"), .unknown) }
        if isSupported == false { return (app.text("This iPhone has no satellite functions of Apple.", table: "Satellite"), .info) }
        let countries = app.satelliteCountries
        guard !countries.isEmpty else { return (app.text("Select a country in Settings to see its satellite functions.", table: "Satellite"), .info) }
        let detail = countries.map { code in
            let services = catalog.services(in: code).map { $0.title(app) }
            return app.regionName(code) + " — " + (services.isEmpty ? app.text("not in the lists of Apple", table: "Satellite") : services.joined(separator: ", "))
        }.joined(separator: "\n")
        return (detail, .info)
    }
}

/// Shows before a trip what Apple offers without mobile coverage. It reads only the lists in the app and sends nothing.
struct SatelliteView: View {
    @Environment(\.appLocale) private var app
    @State private var failed = false
    private var store: ChecklistStore { .shared }
    private let isSupported = SatelliteDevice.isSupported()

    var body: some View {
        List {
            if let catalog = SatelliteCatalog.bundled {
                device
                countries(catalog)
                if isSupported != false { steps(catalog) }
                use(catalog)
                sources(catalog)
            } else {
                ContentUnavailableView(app.text("Unknown"), systemImage: "questionmark.circle")
            }
        }
        .publicMarksAlert($failed)
        .navigationTitle(app.text("Satellite connection", table: "Satellite"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { UrgentButton() } }
    }

    private var device: some View {
        Section {
            switch isSupported {
            case true?: DetailLabel(title: app.text("This model has satellite functions", table: "Satellite"),
                                    detail: app.text("The country of purchase also matters.", table: "Satellite"), symbol: "checkmark.circle.fill", color: .green)
            case false?: DetailLabel(title: app.text("This iPhone has no satellite functions of Apple.", table: "Satellite"),
                                     detail: app.text("They need iPhone 14 or later.", table: "Satellite"), symbol: "xmark.circle.fill", color: .secondary)
            case nil: DetailLabel(title: app.text("The model is unknown", table: "Satellite"),
                                  detail: app.text("They need iPhone 14 or later.", table: "Satellite"), symbol: "questionmark.circle", color: .secondary)
            }
        } header: {
            Text(app.text("This iPhone", table: "Satellite"))
        } footer: {
            Text(app.text("An iPhone bought in Armenia, Belarus, mainland China, Kazakhstan, Kyrgyzstan or Russia has no satellite functions in any country. An iPhone bought in Hong Kong or Macao needs to be iPhone 16e or later. The app cannot see where you bought this iPhone.", table: "Satellite")
                + "\n\n" + app.text("The functions are free for two years after the activation of the iPhone.", table: "Satellite")
                + " " + app.text("Your carrier can charge for SMS. The roadside provider sets its own price.", table: "Satellite"))
        }
    }

    @ViewBuilder private func countries(_ catalog: SatelliteCatalog) -> some View {
        let codes = app.satelliteCountries
        ForEach(codes, id: \.self) { code in
            let available = catalog.services(in: code)
            Section {
                ForEach(SatelliteService.allCases, id: \.self) { service in
                    let has = available.contains(service)
                    DetailLabel(title: service.title(app), detail: has ? app.text("In the list of Apple", table: "Satellite") : app.text("Not in the list of Apple", table: "Satellite"),
                                symbol: has ? service.symbol : "minus.circle", color: has && isSupported != false ? .green : .secondary)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("satellite.\(code).\(service.rawValue)")
                }
            } header: {
                Text(app.regionName(code))
            } footer: {
                if isSupported == false || !available.contains(.sos) {
                    Text(app.text("Do not rely on satellite SOS of the iPhone here. Plan another way to call for help.", table: "Satellite"))
                }
            }
        }
        Section {
            if codes.isEmpty { Text(app.text("Select a country in Settings to see its satellite functions.", table: "Satellite")) }
        } footer: {
            Text(app.text("To see other countries, add travel destinations in Now → Settings. Your carrier can have its own satellite service. Ask it before the trip.", table: "Satellite"))
        }
    }

    @ViewBuilder private func steps(_ catalog: SatelliteCatalog) -> some View {
        let steps = SatelliteStep.steps(for: Set(app.satelliteCountries.flatMap(catalog.services(in:))))
        if !steps.isEmpty {
            Section {
                ForEach(steps, id: \.self) { step in
                    ChecklistRow(id: "satellite.\(step.rawValue)", text: step.title(app), detail: nil,
                                 mark: store.marks[ChecklistStore.satellite]?[step.rawValue], enabled: true) { mark in
                        do { try store.set(mark, item: step.rawValue, in: ChecklistStore.satellite) } catch { failed = true }
                    }
                }
                ClearPublicMarks(list: ChecklistStore.satellite)
            } header: {
                Text(app.text("Before you lose coverage", table: "Satellite"))
            } footer: {
                Text(app.text("The demo works only in a country that has the function. If your country does not have it, try the demo after you arrive, before you leave mobile coverage.", table: "Satellite"))
            }
        }
    }

    private func use(_ catalog: SatelliteCatalog) -> some View {
        let hasMessages = app.satelliteCountries.contains { catalog.services(in: $0).contains(.messages) }
        return Section {
            Text(app.text("First call the local emergency number. The call can go through the network of another carrier.", table: "Satellite"))
            if isSupported != false {
                Text(app.text("If the call does not connect, there is no mobile network or Wi-Fi, and the function is available here, the iPhone offers to text emergency services by satellite.", table: "Satellite"))
                if hasMessages {
                    Text(app.text("Do not use ordinary satellite messages in an emergency. Use Emergency SOS.", table: "Satellite"))
                }
                Text(app.text("The relay center accepts texts in English, French, German, Spanish, Italian, Portuguese, Dutch and Japanese.", table: "Satellite"))
                Text(app.text("The connection works only outside with a clear view of the sky and the horizon. Go outside only if it is safe.", table: "Satellite"))
                Text(app.text("A message can take 30 seconds or more, and several minutes under trees. Dense trees, hills and tall buildings can block it.", table: "Satellite"))
                Text(app.text("Above 62° latitude, for example in the north of Norway and Alaska, the connection can fail.", table: "Satellite"))
            }
        } header: {
            Text(app.text("If you have no signal", table: "Satellite"))
        }
    }

    private func sources(_ catalog: SatelliteCatalog) -> some View {
        Section {
            ForEach(catalog.services, id: \.id) { entry in
                Link(entry.id.title(app) + " · " + app.text("Source · \(SatelliteCatalog.host) (online)"), destination: entry.source).frame(minHeight: 44)
            }
            Link(app.text("Connection and demo", table: "Satellite") + " · " + app.text("Source · \(SatelliteCatalog.host) (online)"), destination: catalog.source).frame(minHeight: 44).accessibilityIdentifier("satellite.source")
        } footer: {
            Text(app.text("Date of the check: \(app.day(catalog.checked))", table: "Satellite")
                + "\n" + app.text("Apple can change the lists. Open the sources before a trip.", table: "Satellite"))
        }
    }
}
