import Foundation
import Network

/// The networks that this iPhone is connected to directly.
/// `NWParameters.acceptLocalOnly` has the same purpose, but in the simulator it also closes each local connection, so no test could check the server.
struct LocalLink {
    struct Subnet {
        let interface: String
        let address: Data
        let mask: Data
    }

    let subnets: [Subnet]

    /// A VPN and mobile data use point-to-point interfaces. They are not a local network.
    static var current: LocalLink {
        var first: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&first) == 0 else { return LocalLink(subnets: []) }
        defer { freeifaddrs(first) }
        let subnets = sequence(first: first, next: { $0?.pointee.ifa_next }).compactMap { item -> Subnet? in
            guard let item = item?.pointee, Int32(item.ifa_flags) & IFF_UP != 0, Int32(item.ifa_flags) & IFF_POINTOPOINT == 0,
                  let address = bytes(item.ifa_addr), let mask = bytes(item.ifa_netmask, family: item.ifa_addr.pointee.sa_family), mask.count == address.count else { return nil }
            return Subnet(interface: String(cString: item.ifa_name), address: address, mask: mask)
        }
        return LocalLink(subnets: subnets)
    }

    private static func bytes(_ pointer: UnsafeMutablePointer<sockaddr>?, family: sa_family_t? = nil) -> Data? {
        guard let pointer else { return nil }
        // Darwin stores a mask without its last zero bytes, so `sa_len` can be shorter than the structure.
        func copy<T>(_ value: T) -> T {
            var value = value
            withUnsafeMutableBytes(of: &value) { $0.copyMemory(from: UnsafeRawBufferPointer(start: pointer, count: min(Int(pointer.pointee.sa_len), $0.count))) }
            return value
        }
        switch Int32(family ?? pointer.pointee.sa_family) {
        case AF_INET: return withUnsafeBytes(of: copy(sockaddr_in()).sin_addr) { Data($0) }
        case AF_INET6: return withUnsafeBytes(of: copy(sockaddr_in6()).sin6_addr) { Data($0) }
        default: return nil
        }
    }

    /// `interfaces` are the names from the path of the accepted connection. A VPN can use the same addresses as the home network, so the address alone proves nothing.
    func contains(_ endpoint: NWEndpoint, through interfaces: [String]) -> Bool {
        // `subnets` has no point-to-point interface. One unknown interface refuses the connection.
        guard case let .hostPort(host, _) = endpoint, !interfaces.isEmpty, interfaces.allSatisfy({ name in subnets.contains { $0.interface == name } }) else { return false }
        // The other side is on this device.
        if interfaces.contains("lo0") { return true }
        switch host {
        case let .ipv4(address): return contains(address.rawValue, interfaces)
        case let .ipv6(address): return address.isLinkLocal || contains(address.asIPv4?.rawValue ?? address.rawValue, interfaces)
        default: return false
        }
    }

    private func contains(_ remote: Data, _ interfaces: [String]) -> Bool {
        subnets.contains { subnet in
            // A mask of zero would contain every address.
            interfaces.contains(subnet.interface) && subnet.address.count == remote.count && subnet.mask.contains { $0 != 0 } && zip(zip(remote, subnet.address), subnet.mask).allSatisfy { $0.0 & $1 == $0.1 & $1 }
        }
    }
}
