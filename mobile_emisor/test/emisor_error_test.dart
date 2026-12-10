import 'package:app_movil/audio/audio_error.dart';
import 'package:app_movil/ui/emisor_error.dart';
import 'package:flutter_test/flutter_test.dart';

EmisorError _map(AudioSenderErrorKind kind) =>
    emisorErrorForSender(AudioSenderException(kind));

void main() {
  group('emisorErrorForSender', () {
    test('maps microphone permission denial', () {
      expect(
        _map(AudioSenderErrorKind.permissionDenied),
        EmisorError.microphonePermission,
      );
    });

    test('maps a microphone that cannot start', () {
      expect(
        _map(AudioSenderErrorKind.microphoneUnavailable),
        EmisorError.microphoneUnavailable,
      );
    });

    test('maps a capture failure after streaming starts', () {
      expect(_map(AudioSenderErrorKind.capture), EmisorError.microphoneStopped);
    });

    test('maps a UDP/network failure', () {
      expect(_map(AudioSenderErrorKind.network), EmisorError.network);
    });

    test('maps internal misuse to a generic error', () {
      for (final kind in [
        AudioSenderErrorKind.disposed,
        AudioSenderErrorKind.alreadyStreaming,
        AudioSenderErrorKind.invalidPort,
      ]) {
        expect(_map(kind), EmisorError.unexpected);
      }
    });
  });

  group('EmisorError messages', () {
    test('are non-empty and safe to show to the user', () {
      final technicalMarkers = [
        'Exception',
        'SocketException',
        'PlatformException',
        'Error:',
        'null',
      ];

      for (final error in EmisorError.values) {
        expect(error.title, isNotEmpty);
        expect(error.message, isNotEmpty);
        for (final marker in technicalMarkers) {
          expect(error.title, isNot(contains(marker)));
          expect(error.message, isNot(contains(marker)));
        }
      }
    });
  });
}
