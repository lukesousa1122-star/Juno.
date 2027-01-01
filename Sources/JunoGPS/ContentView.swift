import SwiftUI
import MapKit
import CoreLocation

struct SavedPlace: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var latitude: Double
    var longitude: Double
}

@MainActor
final class JunoModel: ObservableObject {
    @Published var coordinate = CLLocationCoordinate2D(
        latitude: 52.5200,
        longitude: 13.4050
    )

    @Published var latitudeText = "52.5200"
    @Published var longitudeText = "13.4050"
    @Published var speed = 5.0
    @Published var isRouting = false
    @Published var routeProgress = 0.0

    @Published var places: [SavedPlace] = [
        SavedPlace(name: "Berlin", latitude: 52.5200, longitude: 13.4050),
        SavedPlace(name: "Paris", latitude: 48.8566, longitude: 2.3522),
        SavedPlace(name: "New York", latitude: 40.7128, longitude: -74.0060)
    ]

    private var routeStart = CLLocationCoordinate2D(
        latitude: 52.5200,
        longitude: 13.4050
    )

    private var routeEnd = CLLocationCoordinate2D(
        latitude: 48.8566,
        longitude: 2.3522
    )

    private var timer: Timer?

    func teleport() {
        guard
            let lat = Double(latitudeText),
            let lon = Double(longitudeText),
            (-90...90).contains(lat),
            (-180...180).contains(lon)
        else {
            return
        }

        stopRoute()
        coordinate = CLLocationCoordinate2D(
            latitude: lat,
            longitude: lon
        )
    }

    func move(north: Double, east: Double) {
        stopRoute()

        let lat = min(
            90,
            max(-90, coordinate.latitude + north * 0.0005 * speed)
        )

        let lon = min(
            180,
            max(-180, coordinate.longitude + east * 0.0005 * speed)
        )

        coordinate = CLLocationCoordinate2D(
            latitude: lat,
            longitude: lon
        )

        latitudeText = String(format: "%.6f", lat)
        longitudeText = String(format: "%.6f", lon)
    }

    func saveCurrent() {
        places.insert(
            SavedPlace(
                name: "Pin \(places.count + 1)",
                latitude: coordinate.latitude,
                longitude: coordinate.longitude
            ),
            at: 0
        )
    }

    func load(_ place: SavedPlace) {
        stopRoute()

        coordinate = CLLocationCoordinate2D(
            latitude: place.latitude,
            longitude: place.longitude
        )

        latitudeText = String(format: "%.6f", place.latitude)
        longitudeText = String(format: "%.6f", place.longitude)
    }

    func startRoute() {
        stopRoute()

        routeStart = coordinate
        routeProgress = 0
        isRouting = true

        timer = Timer.scheduledTimer(
            withTimeInterval: 0.1,
            repeats: true
        ) { [weak self] _ in

            Task { @MainActor in
                guard let self else { return }

                self.routeProgress = min(
                    1,
                    self.routeProgress + 0.002 * self.speed
                )

                let p = self.routeProgress

                let lat = self.routeStart.latitude +
                    (self.routeEnd.latitude - self.routeStart.latitude) * p

                let lon = self.routeStart.longitude +
                    (self.routeEnd.longitude - self.routeStart.longitude) * p

                self.coordinate = CLLocationCoordinate2D(
                    latitude: lat,
                    longitude: lon
                )

                self.latitudeText = String(format: "%.6f", lat)
                self.longitudeText = String(format: "%.6f", lon)

                if p >= 1 {
                    self.stopRoute()
                }
            }
        }
    }

    func stopRoute() {
        timer?.invalidate()
        timer = nil
        isRouting = false
    }
}

struct ContentView: View {
    @StateObject private var model = JunoModel()

    @State private var camera: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(
                latitude: 52.5200,
                longitude: 13.4050
            ),
            span: MKCoordinateSpan(
                latitudeDelta: 0.08,
                longitudeDelta: 0.08
            )
        )
    )

    private var pin: CLLocationCoordinate2D {
        model.coordinate
    }

    var body: some View {
        ZStack {
            Color(
                red: 0.035,
                green: 0.025,
                blue: 0.07
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                header

                Map(position: $camera) {
                    Annotation("JUNO", coordinate: pin) {
                        ZStack {
                            Circle()
                                .fill(Color.purple.opacity(0.25))
                                .frame(width: 46, height: 46)

                            Image(systemName: "location.fill")
                                .foregroundStyle(.white)
                                .padding(10)
                                .background(Color.purple, in: Circle())
                                .shadow(color: .purple, radius: 12)
                        }
                    }
                }
                .mapStyle(.standard(elevation: .realistic))
                .clipShape(RoundedRectangle(cornerRadius: 22))
                .overlay(alignment: .topTrailing) {
                    Button {
                        recenter()
                    } label: {
                        Image(systemName: "scope")
                            .font(.title3)
                            .foregroundStyle(.white)
                            .padding(12)
                            .background(
                                .black.opacity(0.7),
                                in: Circle()
                            )
                    }
                    .padding(12)
                }
                .padding(.horizontal, 14)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        coordinateCard
                        joystickCard
                        routeCard
                        savedCard

                        Text("JUNO GPS • IN-APP SIMULATION")
                            .font(
                                .system(
                                    size: 10,
                                    weight: .semibold,
                                    design: .rounded
                                )
                            )
                            .tracking(2)
                            .foregroundStyle(.white.opacity(0.35))
                            .padding(.top, 5)
                    }
                    .padding(14)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 11)
                    .fill(Color.purple.gradient)
                    .frame(width: 38, height: 38)

                Image(systemName: "location.north.fill")
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text("JUNO GPS")
                    .font(
                        .system(
                            size: 19,
                            weight: .black,
                            design: .rounded
                        )
                    )
                    .tracking(1.5)

                Text("LOCATION CONTROL CENTER")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(1.6)
                    .foregroundStyle(.purple.opacity(0.9))
            }

            Spacer()

            Text("ULTRA")
                .font(.system(size: 10, weight: .heavy))
                .tracking(1)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(
                    Color.purple.opacity(0.22),
                    in: Capsule()
                )
                .overlay(
                    Capsule()
                        .stroke(
                            Color.purple.opacity(0.6),
                            lineWidth: 1
                        )
                )
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 17)
        .padding(.vertical, 12)
    }

    private var coordinateCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            title("COORDINATES", icon: "globe")

            HStack(spacing: 8) {
                coordinateField(
                    "LATITUDE",
                    text: $model.latitudeText
                )

                coordinateField(
                    "LONGITUDE",
                    text: $model.longitudeText
                )
            }

            HStack(spacing: 9) {
                Button {
                    model.teleport()
                    recenter()
                } label: {
                    Label(
                        "TELEPORT",
                        systemImage: "bolt.fill"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(NeonButton())

                Button {
                    model.latitudeText = String(
                        format: "%.6f",
                        pin.latitude
                    )

                    model.longitudeText = String(
                        format: "%.6f",
                        pin.longitude
                    )

                    model.saveCurrent()
                } label: {
                    Image(systemName: "bookmark.fill")
                        .frame(width: 48, height: 42)
                }
                .buttonStyle(SoftButton())
            }

            Text(
                "Current simulated position: " +
                "\(pin.latitude, specifier: "%.5f"), " +
                "\(pin.longitude, specifier: "%.5f")"
            )
            .font(.system(size: 10, design: .monospaced))
            .foregroundStyle(.white.opacity(0.45))
        }
        .panel()
    }

    private func coordinateField(
        _ label: String,
        text: Binding<String>
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .tracking(1)
                .foregroundStyle(.purple.opacity(0.9))

            TextField("0.000000", text: text)
                .keyboardType(.numbersAndPunctuation)
                .font(
                    .system(
                        size: 14,
                        weight: .semibold,
                        design: .monospaced
                    )
                )
                .padding(11)
                .background(
                    Color.black.opacity(0.35),
                    in: RoundedRectangle(cornerRadius: 10)
                )
        }
        .frame(maxWidth: .infinity)
    }

    private var joystickCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            title(
                "VIRTUAL JOYSTICK",
                icon: "gamecontroller.fill"
            )

            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("MOVEMENT SPEED")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.5))

                    Slider(
                        value: $model.speed,
                        in: 1...20,
                        step: 1
                    )
                    .tint(.purple)

                    Text("\(Int(model.speed))x speed")
                        .font(
                            .system(
                                size: 11,
                                weight: .bold,
                                design: .monospaced
                            )
                        )
                        .foregroundStyle(.purple)
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 5) {
                    moveButton(
                        "arrow.up",
                        north: 1,
                        east: 0
                    )

                    HStack(spacing: 5) {
                        moveButton(
                            "arrow.left",
                            north: 0,
                            east: -1
                        )

                        moveButton(
                            "arrow.down",
                            north: -1,
                            east: 0
                        )

                        moveButton(
                            "arrow.right",
                            north: 0,
                            east: 1
                        )
                    }
                }
            }
        }
        .panel()
    }

    private func moveButton(
        _ icon: String,
        north: Double,
        east: Double
    ) -> some View {
        Button {
            model.move(north: north, east: east)
            recenter()
        } label: {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 34)
                .background(
                    Color.purple.opacity(0.25),
                    in: RoundedRectangle(cornerRadius: 9)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9)
                        .stroke(Color.purple.opacity(0.35))
                )
        }
    }

    private var routeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            title(
                "ROUTE SIMULATOR",
                icon: "point.topleft.down.to.point.bottomright.curvepath"
            )

            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Berlin → Paris")
                        .font(.system(size: 13, weight: .bold))

                    Text("Demo route • adjustable speed")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.45))
                }

                Spacer()

                Button {
                    if model.isRouting {
                        model.stopRoute()
                    } else {
                        model.startRoute()
                    }
                } label: {
                    Text(
                        model.isRouting
                        ? "STOP"
                        : "START ROUTE"
                    )
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(0.8)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                }
                .buttonStyle(NeonButton())
            }

            if model.isRouting {
                ProgressView(value: model.routeProgress)
                    .tint(.purple)
            }
        }
        .panel()
    }

    private var savedCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            title(
                "SAVED LOCATIONS",
                icon: "bookmark.fill"
            )

            ForEach(model.places.prefix(5)) { place in
                Button {
                    model.load(place)
                    recenter()
                } label: {
                    HStack {
                        Image(systemName: "mappin.circle.fill")
                            .foregroundStyle(.purple)

                        Text(place.name)
                            .font(.system(size: 12, weight: .semibold))

                        Spacer()

                        Text(
                            String(
                                format: "%.3f, %.3f",
                                place.latitude,
                                place.longitude
                            )
                        )
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.4))

                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.white.opacity(0.3))
                    }
                    .padding(9)
                    .background(
                        Color.black.opacity(0.2),
                        in: RoundedRectangle(cornerRadius: 9)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .panel()
    }

    private func title(
        _ text: String,
        icon: String
    ) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .foregroundStyle(.purple)

            Text(text)
                .font(.system(size: 10, weight: .heavy))
                .tracking(1.4)
                .foregroundStyle(.white.opacity(0.85))
        }
    }

    private func recenter() {
        camera = .region(
            MKCoordinateRegion(
                center: pin,
                span: MKCoordinateSpan(
                    latitudeDelta: 0.08,
                    longitudeDelta: 0.08
                )
            )
        )
    }
}

struct NeonButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .heavy))
            .tracking(1)
            .foregroundStyle(.white)
            .padding(.vertical, 13)
            .background(
                LinearGradient(
                    colors: [
                        Color.purple,
                        Color(
                            red: 0.36,
                            green: 0.12,
                            blue: 0.72
                        )
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 11)
            )
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct SoftButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.purple)
            .background(
                Color.purple.opacity(0.16),
                in: RoundedRectangle(cornerRadius: 11)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11)
                    .stroke(Color.purple.opacity(0.4))
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

extension View {
    func panel() -> some View {
        padding(14)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .background(
                LinearGradient(
                    colors: [
                        Color(
                            red: 0.105,
                            green: 0.075,
                            blue: 0.17
                        ),
                        Color(
                            red: 0.065,
                            green: 0.045,
                            blue: 0.11
                        )
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 17)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 17)
                    .stroke(
                        Color.purple.opacity(0.22),
                        lineWidth: 1
                    )
            )
    }
}
