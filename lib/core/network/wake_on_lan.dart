import 'dart:io';
import 'dart:typed_data';

/// Sends a Wake-on-LAN magic packet to [mac].
///
/// Broadcast UDP on ports 9 and 7; no response is expected, so a successful
/// send only means the datagram left this machine.
Future<void> sendMagicPacket(String mac) async {
  final target = _parseMac(mac);
  final packet = Uint8List(6 + 16 * 6);
  for (var i = 0; i < 6; i++) {
    packet[i] = 0xFF;
  }
  for (var repeat = 0; repeat < 16; repeat++) {
    for (var i = 0; i < 6; i++) {
      packet[6 + repeat * 6 + i] = target[i];
    }
  }
  final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
  try {
    socket.broadcastEnabled = true;
    for (final port in const [9, 7]) {
      socket.send(packet, InternetAddress('255.255.255.255'), port);
    }
  } finally {
    socket.close();
  }
}

/// Accepts `aa:bb:cc:dd:ee:ff`, `aa-bb-...` and `aabb.ccdd.eeff`.
Uint8List _parseMac(String mac) {
  final hex = mac.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
  if (hex.length != 12) {
    throw FormatException('Invalid MAC address', mac);
  }
  final bytes = Uint8List(6);
  for (var i = 0; i < 6; i++) {
    bytes[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return bytes;
}

bool isValidMac(String mac) {
  try {
    _parseMac(mac);
    return true;
  } on FormatException {
    return false;
  }
}
