import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/rate_text.dart';

/// Opens [address] and gives its text, or null when the answer is of no use.
/// Throws a [SocketException] when the site can't be reached at all.
typedef FetchText = Future<String?> Function(Uri address);

const _limit = 256 * 1024;

/// The only place where the app uses the internet. `AppStore` calls it only
/// for a site that the person has agreed to.
///
/// It sends no cookies, follows no redirects, and never connects to an address
/// inside the phone or the home network.
Future<String?> fetchText(Uri address) async {
  if (!isPublicAddress(address)) return null;
  final client = HttpClient()
    ..userAgent = 'Magpence'
    ..connectionTimeout = const Duration(seconds: 10)
    ..findProxy = ((_) => 'DIRECT')
    // Checks the address that it connects to, and not only the name, which
    // could stand for one in the home network.
    ..connectionFactory = (uri, _, _) async {
      final found = await InternetAddress.lookup(uri.host);
      if (found.isEmpty || !found.every(isPublicIp)) {
        throw const HttpException('Not a public address');
      }
      return SecureSocket.startConnect(found.first, uri.port);
    };
  try {
    return await _read(client, address).timeout(const Duration(seconds: 20));
  } on SocketException {
    rethrow;
  } on Exception {
    return null;
  } finally {
    client.close(force: true);
  }
}

Future<String?> _read(HttpClient client, Uri address) async {
  final request = await client.getUrl(address);
  request
    ..followRedirects = false
    ..headers.set(HttpHeaders.acceptHeader, 'application/json');
  final response = await request.close();
  if (response.statusCode != HttpStatus.ok) return null;
  final bytes = <int>[];
  await for (final part in response) {
    bytes.addAll(part);
    if (bytes.length > _limit) return null;
  }
  return utf8.decode(bytes);
}

/// Whether [ip] is on the open internet.
bool isPublicIp(InternetAddress ip) {
  var b = ip.rawAddress;
  if (ip.type == InternetAddressType.IPv6) {
    // An IPv4 address written as an IPv6 one.
    final mapped =
        b.take(10).every((x) => x == 0) && b[10] == 0xFF && b[11] == 0xFF;
    // Only 2000::/3 is in use for the internet. 2002::/16 and 64:ff9b::/96
    // can hold an IPv4 address of any kind.
    if (!mapped) return b[0] & 0xE0 == 0x20 && !(b[0] == 0x20 && b[1] == 0x02);
    b = b.sublist(12);
  }
  return switch ((b[0], b[1])) {
    (0 || 10 || 127, _) => false,
    (100, >= 64 && < 128) => false,
    (169, 254) => false,
    (172, >= 16 && < 32) => false,
    (192, 168) => false,
    (192, 0) => b[2] != 0 && b[2] != 2,
    (198, 18 || 19) => false,
    (>= 224, _) => false,
    _ => true,
  };
}
