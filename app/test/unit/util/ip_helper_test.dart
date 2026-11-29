import 'package:localsend_app/model/address_family_preference.dart';
import 'package:localsend_app/util/ip_helper.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:test/test.dart';

void main() {
  group('IpHelper.isIpv6', () {
    test('should detect IPv4', () {
      expect(IpHelper.isIpv6('192.168.1.1'), false);
    });

    test('should detect plain IPv6', () {
      expect(IpHelper.isIpv6('2001:db8::1'), true);
      expect(IpHelper.isIpv6('::1'), true);
    });

    test('should detect scoped IPv6', () {
      expect(IpHelper.isIpv6('fe80::1%3'), true);
    });
  });

  group('IpHelper.isLinkLocalV6', () {
    test('should detect link-local addresses with and without scope', () {
      expect(IpHelper.isLinkLocalV6('fe80::1%3'), true);
      expect(IpHelper.isLinkLocalV6('fe80::1'), true);
    });

    test('should not detect other IPv6 scopes', () {
      expect(IpHelper.isLinkLocalV6('2001:db8::1'), false);
      expect(IpHelper.isLinkLocalV6('fd00::1'), false);
    });

    test('should not detect IPv4', () {
      expect(IpHelper.isLinkLocalV6('192.168.1.1'), false);
    });
  });

  group('IpHelper.kindOf', () {
    test('should classify address families', () {
      expect(IpHelper.kindOf('192.168.1.1'), AddressFamilyKind.ipv4);
      expect(IpHelper.kindOf('2001:db8::1'), AddressFamilyKind.ipv6);
      expect(IpHelper.kindOf('fd00::1'), AddressFamilyKind.ipv6);
      expect(IpHelper.kindOf('fe80::1%3'), AddressFamilyKind.ipv6LinkLocal);
    });
  });

  group('IpHelper.pickChannel', () {
    final v6Global = const HttpChannel(
      host: '2001:db8::1',
      port: 53317,
      https: false,
    );
    final v4 = const HttpChannel(
      host: '192.168.1.10',
      port: 53317,
      https: false,
    );
    final v6LinkLocal = const HttpChannel(
      host: 'fe80::1%3',
      port: 53317,
      https: false,
    );
    final signaling = const SignalingChannel(signalingServer: 'signal.example');

    test('should keep the core ranking by default', () {
      // The core ranks global IPv6 first.
      expect(
        IpHelper.pickChannel([
          v6Global,
          v4,
          v6LinkLocal,
        ], AddressFamilyPreference.defaultOrder),
        v6Global,
      );
    });

    test('should ignore signaling channels', () {
      expect(
        IpHelper.pickChannel([signaling], AddressFamilyPreference.defaultOrder),
        null,
      );
    });

    test('should prefer IPv4 over any IPv6', () {
      expect(
        IpHelper.pickChannel([
          v6Global,
          v4,
          v6LinkLocal,
        ], AddressFamilyPreference.preferIpv4),
        v4,
      );
    });

    test('should fall back to IPv6 when no IPv4 channel exists', () {
      expect(
        IpHelper.pickChannel([
          v6Global,
          v6LinkLocal,
        ], AddressFamilyPreference.preferIpv4),
        v6Global,
      );
    });

    test('should prefer global IPv6 over IPv4 and link-local', () {
      expect(
        IpHelper.pickChannel([
          v4,
          v6LinkLocal,
          v6Global,
        ], AddressFamilyPreference.preferIpv6),
        v6Global,
      );
    });

    test(
      'should prefer link-local IPv6 over IPv4 when no global IPv6 exists',
      () {
        expect(
          IpHelper.pickChannel([
            v4,
            v6LinkLocal,
          ], AddressFamilyPreference.preferIpv6),
          v6LinkLocal,
        );
      },
    );

    test('should fall back to IPv4 when no IPv6 channel exists', () {
      expect(
        IpHelper.pickChannel([v4], AddressFamilyPreference.preferIpv6),
        v4,
      );
    });
  });
}
