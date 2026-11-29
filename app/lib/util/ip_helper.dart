import 'dart:io';

import 'package:collection/collection.dart';
import 'package:localsend_app/model/address_family_preference.dart';
import 'package:localsend_isolates/model/device.dart';

extension StringIpExt on String {
  String get visualId => split('.').last;
}

/// How the address of a channel should be labeled.
enum AddressFamilyKind {
  ipv4,
  ipv6,
  ipv6LinkLocal,
}

extension IpHelperListExt on List<String> {
  /// The hashtag codes of the local IPv4 addresses, for display.
  String get hashtagCodes {
    final codes = <String>{};
    for (final address in this) {
      if (IpHelper.isIpv6(address)) {
        continue;
      }
      codes.add('#${address.visualId}');
    }
    return codes.join(' ');
  }

  /// The first [count] IPv4 addresses, used as scan interfaces.
  /// Subnet scanning is IPv4-only; IPv6 devices are found via multicast.
  List<String> takeIpv4(int count) {
    final result = <String>[];
    for (final address in this) {
      if (IpHelper.isIpv6(address)) {
        continue;
      }
      result.add(address);
      if (result.length >= count) {
        return result;
      }
    }
    return result;
  }
}

class IpHelper {
  /// Whether the host is an IPv6 address (optionally scoped, `fe80::1%3`).
  static bool isIpv6(String host) {
    return host.split('%').first.contains(':');
  }

  /// Whether the host is a link-local IPv6 address (`fe80::/10`).
  static bool isLinkLocalV6(String host) {
    if (!isIpv6(host)) {
      return false;
    }
    final address = InternetAddress.tryParse(host.split('%').first);
    if (address == null || address.type != InternetAddressType.IPv6) {
      return false;
    }
    final bytes = address.rawAddress;
    return bytes[0] == 0xfe && bytes[1] & 0xc0 == 0x80;
  }

  /// The address family a channel's host belongs to, for display.
  static AddressFamilyKind kindOf(String host) {
    if (!isIpv6(host)) {
      return AddressFamilyKind.ipv4;
    }
    if (isLinkLocalV6(host)) {
      return AddressFamilyKind.ipv6LinkLocal;
    }
    return AddressFamilyKind.ipv6;
  }

  /// Picks the channel to dial from the channels of a device, honoring the
  /// user's address family preference.
  ///
  /// The channels arrive ranked "best first" from the discovery core
  /// (global IPv6 → IPv4 → link-local IPv6, reachable before untested before
  /// failed). The preference only re-orders between address families; within
  /// one family, the core ranking is kept.
  static HttpChannel? pickChannel(
    List<DeviceChannel> channels,
    AddressFamilyPreference preference,
  ) {
    final http = channels.whereType<HttpChannel>().toList();
    switch (preference) {
      case AddressFamilyPreference.defaultOrder:
        return http.firstOrNull;
      case AddressFamilyPreference.preferIpv4:
        final v4 = http.where((c) => !isIpv6(c.host)).firstOrNull;
        return v4 ?? http.firstOrNull;
      case AddressFamilyPreference.preferIpv6:
        final v6 = http.where((c) => isIpv6(c.host)).toList();
        final global = v6.where((c) => !isLinkLocalV6(c.host)).firstOrNull;
        final linkLocal = v6.where((c) => isLinkLocalV6(c.host)).firstOrNull;
        return global ?? linkLocal ?? http.firstOrNull;
    }
  }
}
