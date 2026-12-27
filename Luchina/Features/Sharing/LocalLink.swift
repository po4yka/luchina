import Foundation
import Network

/// The networks that this iPhone is connected to directly.
/// `NWParameters.acceptLocalOnly` has the same purpose, but in the simulator it also closes each local connection, so no test could check the server.
struct LocalLink {
    struct Subnet {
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
            return Subnet(address: address, mask: mask)
        }
        return LocalLink(subnets: subnets)
    }

    private static func bytes(_ pointer: UnsafeMutablePointer<sockaddr>?, family: sa_family_t? = nil) -> Data? {
        guard let pointer else { return nil }
        switch Int32(family ?? pointer.pointee.sa_family) {
        case AF_INET: return pointer.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { withUnsafeBytes(of: $0.pointee.sin_addr) { Data($0) } }
        case AF_INET6: return pointer.withMemoryRebound(to: sockaddr_in6.self, capacity: 1) { withUnsafeBytes(of: $0.pointee.sin6_addr) { Data($0) } }
        default: return nil
        }
    }

    func contains(_ endpoint: NWEndpoint) -> Bool {
        guard case let .hostPort(host, _) = endpoint else { return false }
        switch host {
        case let .ipv4(address): return contains(address.rawValue)
        case let .ipv6(address): return address.isLinkLocal || contains(address.asIPv4?.rawValue ?? address.rawValue)
        default: return false
        }
    }

    private func contains(_ remote: Data) -> Bool {
        subnets.contains { subnet in
            // A mask of zero would contain every address.
            subnet.address.count == remote.count && subnet.mask.contains { $0 != 0 } && zip(zip(remote, subnet.address), subnet.mask).allSatisfy { $0.0 & $1 == $0.1 & $1 }
        }
    }
}
