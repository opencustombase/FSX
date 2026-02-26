import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fsx_lsp/fsx_lsp.dart';

Future<void> main() async {
  final session = FsxLspSession();
  final framer = _LspFramer();

  await for (final chunk in stdin) {
    framer.addChunk(chunk);
    final incoming = framer.takeMessages();
    for (final message in incoming) {
      final outgoing = session.handleIncoming(message);
      for (final payload in outgoing) {
        _writeLspMessage(payload);
      }

      final method = message['method'];
      final hasId = message.containsKey('id');
      if (!hasId && method == 'exit') {
        exit(session.shutdownRequested ? 0 : 1);
      }
    }
  }
}

void _writeLspMessage(Map<String, Object?> payload) {
  final body = utf8.encode(jsonEncode(payload));
  stdout.add(utf8.encode('Content-Length: ${body.length}\r\n\r\n'));
  stdout.add(body);
}

class _LspFramer {
  List<int> _buffer = <int>[];

  void addChunk(List<int> chunk) {
    _buffer = <int>[..._buffer, ...chunk];
  }

  List<Map<String, Object?>> takeMessages() {
    final out = <Map<String, Object?>>[];

    while (true) {
      final headerEnd = _indexOfSequence(_buffer, const <int>[13, 10, 13, 10]);
      if (headerEnd < 0) {
        break;
      }

      final headerBytes = _buffer.sublist(0, headerEnd);
      final headerText = ascii.decode(headerBytes, allowInvalid: true);
      final length = _parseContentLength(headerText);
      if (length == null) {
        _buffer = _buffer.sublist(headerEnd + 4);
        continue;
      }

      final bodyStart = headerEnd + 4;
      final bodyEnd = bodyStart + length;
      if (_buffer.length < bodyEnd) {
        break;
      }

      final bodyBytes = _buffer.sublist(bodyStart, bodyEnd);
      final bodyText = utf8.decode(bodyBytes, allowMalformed: true);
      final decoded = jsonDecode(bodyText);
      if (decoded is Map<String, dynamic>) {
        out.add(decoded.cast<String, Object?>());
      }
      _buffer = _buffer.sublist(bodyEnd);
    }

    return out;
  }

  int? _parseContentLength(String headers) {
    for (final line in headers.split('\r\n')) {
      final parts = line.split(':');
      if (parts.length < 2) {
        continue;
      }
      if (parts.first.trim().toLowerCase() == 'content-length') {
        return int.tryParse(parts.sublist(1).join(':').trim());
      }
    }
    return null;
  }

  int _indexOfSequence(List<int> haystack, List<int> needle) {
    if (needle.isEmpty || haystack.length < needle.length) {
      return -1;
    }
    for (var i = 0; i <= haystack.length - needle.length; i++) {
      var ok = true;
      for (var j = 0; j < needle.length; j++) {
        if (haystack[i + j] != needle[j]) {
          ok = false;
          break;
        }
      }
      if (ok) {
        return i;
      }
    }
    return -1;
  }
}
