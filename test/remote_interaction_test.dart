import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_asr/app/app_state.dart';
import 'package:pocket_asr/remote/remote_outbox.dart';
import 'package:pocket_asr/remote/remote_protocol.dart';

void main() {
  test('withdrawal shows failure and waits for the confirmed status', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final state = AppState();
    addTearDown(state.dispose);
    var rejectWithdrawal = true;
    var cancelled = false;
    var cancelRequests = 0;
    server.listen((request) async {
      final response = request.response;
      response.headers.contentType = ContentType.json;
      if (request.uri.path.endsWith('/cancel')) {
        cancelRequests++;
        response.statusCode = rejectWithdrawal
            ? HttpStatus.serviceUnavailable
            : HttpStatus.accepted;
        response.write('{}');
      } else {
        response.write(
          jsonEncode({
            'jobs': [
              {'id': 'job', 'status': cancelled ? 'cancelled' : 'running'},
            ],
          }),
        );
      }
      await response.close();
    });
    state.addRemoteHost(
      RemoteHost(
        id: 'computer',
        name: 'Computer',
        host: InternetAddress.loopbackIPv4.address,
        port: server.port,
        token: 'test-token',
      ),
    );
    final outbox = state.remoteOutbox;
    await outbox.tick();
    final item = outbox.items.single;
    await outbox.withdraw(item);
    expect(item.status, OutboxStatus.running);
    expect(item.withdrawing, isFalse);
    expect(item.withdrawFailed, isTrue);

    rejectWithdrawal = false;
    final request = outbox.withdraw(item);
    await outbox.withdraw(item);
    await request;
    expect(cancelRequests, 2);
    expect(item.status, OutboxStatus.running);
    expect(item.withdrawing, isTrue);
    expect(item.withdrawFailed, isFalse);

    cancelled = true;
    await outbox.tick();
    expect(item.status, OutboxStatus.cancelled);
    expect(item.withdrawing, isFalse);
  });
}
