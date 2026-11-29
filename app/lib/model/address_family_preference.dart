/// Which address family to prefer when a discovered device offers several
/// ways to reach it (IPv4, global IPv6, link-local IPv6).
///
/// The discovery core already ranks channels "best first"
/// (global IPv6 → IPv4 → link-local IPv6, see the core's address preference).
/// This setting only re-orders that ranking before dialing.
enum AddressFamilyPreference {
  /// Keep the ranking of the discovery core.
  defaultOrder,

  /// Dial IPv4 channels before any IPv6 channel.
  preferIpv4,

  /// Dial IPv6 channels (global first, then link-local) before IPv4 channels.
  preferIpv6,
}
