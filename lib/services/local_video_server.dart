import 'dart:io';

class LocalVideoServer {
  LocalVideoServer._(this._server, this.lanIpAddress);

  final HttpServer _server;
  final String? lanIpAddress;

  static Future<LocalVideoServer> start(File file) async {
    final server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    final instance = LocalVideoServer._(server, await _findLanIpAddress());
    server.listen((request) => instance._handle(request, file));
    return instance;
  }

  static Future<String?> _findLanIpAddress() async {
    for (final interface in await NetworkInterface.list()) {
      for (final address in interface.addresses) {
        if (address.type == InternetAddressType.IPv4 &&
            !address.isLoopback) {
          return address.address;
        }
      }
    }
    return null;
  }

  int get port => _server.port;

  String get url => 'http://${lanIpAddress ?? '127.0.0.1'}:$port/video';

  Future<void> close() => _server.close(force: true);

  Future<void> _handle(HttpRequest request, File file) async {
    try {
      final length = await file.length();
      final range = request.headers.value(HttpHeaders.rangeHeader);
      var start = 0;
      var end = length - 1;
      var partial = false;

      if (range != null) {
        final match = RegExp(r'bytes=(\d+)-(\d*)').firstMatch(range);
        if (match != null) {
          partial = true;
          start = int.parse(match.group(1)!);
          final endText = match.group(2)!;
          if (endText.isNotEmpty) {
            end = int.parse(endText).clamp(0, length - 1);
          }
        }
      }

      request.response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
      request.response.headers.set(
        HttpHeaders.contentLengthHeader,
        end - start + 1,
      );

      if (partial) {
        request.response.statusCode = HttpStatus.partialContent;
        request.response.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $start-$end/$length',
        );
      } else {
        request.response.statusCode = HttpStatus.ok;
      }

      if (request.method == 'HEAD') {
        await request.response.close();
        return;
      }

      await file.openRead(start, end + 1).pipe(request.response);
      await request.response.close();
    } catch (_) {
      request.response.statusCode = HttpStatus.internalServerError;
      await request.response.close();
    }
  }
}
