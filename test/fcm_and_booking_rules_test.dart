import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_projects/helpers/simple_deep_link_handler.dart';
import 'package:flutter_projects/services/app_update_service.dart';
import 'package:flutter_projects/services/google_calendar_service.dart';
import 'package:flutter_projects/services/notification_topic_service.dart';
import 'package:flutter_projects/services/session_guard.dart';
import 'package:flutter_projects/view/auth/reset_password_screen.dart';
import 'package:flutter_projects/view/student/reservations/services/reservations_service.dart';

void main() {
  group('NotificationTopicService.normalizePushRoute', () {
    test('maps booking_accepted and booking_cursando to booking_detail', () {
      final accepted = NotificationTopicService.normalizePushRoute({
        'type': 'booking_accepted',
        'screen': 'booking_detail',
        'booking_id': '123',
      });
      expect(accepted['target'], 'booking_detail');
      expect(accepted['booking_id'], '123');

      final cursandoWithoutScreen = NotificationTopicService.normalizePushRoute({
        'type': 'booking_cursando',
        'booking_id': '456',
      });
      expect(cursandoWithoutScreen['target'], 'booking_detail');
      expect(cursandoWithoutScreen['booking_id'], '456');
    });

    test('decodes single and double encoded data_tutor JSON payloads', () {
      final inner = jsonEncode({
        'id': 77,
        'token': 'stu_tok_xyz',
        'meeting_link': 'https://meet.google.com/abc-defg-hij',
      });
      final doubleEncoded = jsonEncode(inner);

      final direct = NotificationTopicService.normalizePushRoute({
        'type': 'solicitud_tutor_personalizada',
        'screen': 'solicitud_detalle',
        'data_tutor': doubleEncoded,
      });
      expect(direct['target'], 'solicitud_detalle');
      expect(direct['token'], 'stu_tok_xyz');

      final ready = NotificationTopicService.normalizePushRoute({
        'type': 'estudiante_unido_meet',
        'data_tutor': inner,
      });
      expect(ready['target'], 'tutoria_lista');
      expect(ready['meet_link'], 'https://meet.google.com/abc-defg-hij');
    });

    test('maps tutor_verified to tutor_detail', () {
      final verified = NotificationTopicService.normalizePushRoute({
        'type': 'tutor_verified',
        'tutor_id': '99',
      });
      expect(verified['target'], 'tutor_detail');
    });

    test('hasNavigableTarget hides dead action button on feed/general pushes', () {
      expect(NotificationTopicService.hasNavigableTarget(''), isFalse);
      expect(NotificationTopicService.hasNavigableTarget('feed'), isFalse);
      expect(NotificationTopicService.hasNavigableTarget('general'), isFalse);
      expect(NotificationTopicService.hasNavigableTarget('booking_detail'), isTrue);
      expect(NotificationTopicService.hasNavigableTarget('solicitud_detalle'), isTrue);
      expect(NotificationTopicService.hasNavigableTarget('solicitud_tutor'), isTrue);
    });
  });

  group('AppUpdateService.resolveUpdateMode (Play Store priorities)', () {
    test('priority 0 and 1 stay silent (none)', () {
      expect(
        AppUpdateService.resolveUpdateMode(
          updateAvailable: true,
          priority: 0,
          immediateAllowed: true,
          flexibleAllowed: true,
        ),
        AppUpdateMode.none,
      );
      expect(
        AppUpdateService.resolveUpdateMode(
          updateAvailable: true,
          priority: 1,
          immediateAllowed: true,
          flexibleAllowed: true,
        ),
        AppUpdateMode.none,
      );
    });

    test('priority 2 and 3 use optional flexible update', () {
      expect(
        AppUpdateService.resolveUpdateMode(
          updateAvailable: true,
          priority: 2,
          immediateAllowed: true,
          flexibleAllowed: true,
        ),
        AppUpdateMode.flexible,
      );
      expect(
        AppUpdateService.resolveUpdateMode(
          updateAvailable: true,
          priority: 3,
          immediateAllowed: true,
          flexibleAllowed: true,
        ),
        AppUpdateMode.flexible,
      );
    });

    test('priority 4 and 5 use mandatory immediate update', () {
      expect(
        AppUpdateService.resolveUpdateMode(
          updateAvailable: true,
          priority: 4,
          immediateAllowed: true,
          flexibleAllowed: true,
        ),
        AppUpdateMode.immediate,
      );
      expect(
        AppUpdateService.resolveUpdateMode(
          updateAvailable: true,
          priority: 5,
          immediateAllowed: true,
          flexibleAllowed: true,
        ),
        AppUpdateMode.immediate,
      );
    });
  });

  group('SessionGuard.shouldForceRelogin (Historia 1)', () {
    test('forces relogin strictly on 401 and ignores offline/500/403', () {
      expect(SessionGuard.shouldForceRelogin(401), isTrue);
      expect(SessionGuard.shouldForceRelogin(200), isFalse);
      expect(SessionGuard.shouldForceRelogin(403), isFalse);
      expect(SessionGuard.shouldForceRelogin(422), isFalse);
      expect(SessionGuard.shouldForceRelogin(500), isFalse);
      expect(SessionGuard.shouldForceRelogin(0), isFalse);
    });
  });

  group('SimpleDeepLinkHandler.resolveCalendarFeedback (Historia 2)', () {
    test('distinguishes connected, cancelled, no_refresh_token and error', () {
      final ok = SimpleDeepLinkHandler.resolveCalendarFeedback(
        connected: true,
        calendarEmail: 'gabriel@gmail.com',
      );
      expect(ok.isSuccess, isTrue);
      expect(ok.message, contains('gabriel@gmail.com'));

      final cancelled = SimpleDeepLinkHandler.resolveCalendarFeedback(
        connected: false,
        cancelled: 'true',
        errorCode: 'access_denied',
      );
      expect(cancelled.isSuccess, isFalse);
      expect(cancelled.isWarning, isTrue);
      expect(cancelled.message, contains('cancelada'));

      final noRefresh = SimpleDeepLinkHandler.resolveCalendarFeedback(
        connected: false,
        errorCode: 'no_refresh_token',
      );
      expect(noRefresh.isSuccess, isFalse);
      expect(noRefresh.isWarning, isFalse);
      expect(noRefresh.message, contains('permanente'));

      final genericErr = SimpleDeepLinkHandler.resolveCalendarFeedback(
        connected: false,
        errorCode: 'token_error',
      );
      expect(genericErr.isSuccess, isFalse);
      expect(genericErr.isWarning, isFalse);
    });
  });

  group('ResetPassword in-app validation (Historia 5)', () {
    test('validates emails and 6-digit OTP reset codes strictly', () {
      expect(ResetPassword.isValidEmail('diego@classgo.com'), isTrue);
      expect(ResetPassword.isValidEmail('correo_invalido'), isFalse);
      expect(ResetPassword.isValidResetCode('482913'), isTrue);
      expect(ResetPassword.isValidResetCode('12345'), isFalse);
      expect(ResetPassword.isValidResetCode('12ab56'), isFalse);
    });
  });

  group('Regla D1: ReservationsService.filterRecentReservations', () {
    test('excludes No completado (3) and Rechazado (4) from active cards', () {
      final now = DateTime(2026, 12, 20, 10, 0);
      final items = [
        ReservationItem(
          id: 1,
          tutorName: 'Tutor A',
          subjectName: 'Mate',
          start: now.add(const Duration(minutes: 20)),
          end: now.add(const Duration(minutes: 40)),
          status: 'Aceptado',
          meetingLink: 'https://meet.google.com/aaa',
        ),
        ReservationItem(
          id: 2,
          tutorName: 'Tutor B',
          subjectName: 'Física',
          start: now.add(const Duration(minutes: 10)),
          end: now.add(const Duration(minutes: 30)),
          status: 'No completado',
          meetingLink: '',
        ),
        ReservationItem(
          id: 3,
          tutorName: 'Tutor C',
          subjectName: 'Química',
          start: now.add(const Duration(minutes: 15)),
          end: now.add(const Duration(minutes: 35)),
          status: '4',
          meetingLink: '',
        ),
        ReservationItem(
          id: 4,
          tutorName: 'Tutor D',
          subjectName: 'Inglés',
          start: now.add(const Duration(minutes: 5)),
          end: now.add(const Duration(minutes: 25)),
          status: 'Cursando',
          meetingLink: 'https://meet.google.com/bbb',
        ),
      ];

      final filtered = ReservationsService.filterRecentReservations(
        items,
        now: now,
        maxResults: 5,
      );

      expect(filtered.map((e) => e.id).toList(), [4, 1]);
    });
  });

  group('Regla D3: GoogleCalendarConnection.fromStatus', () {
    test('distinguishes ok, missing and needs_reconnect states', () {
      final ok = GoogleCalendarConnection.fromStatus({
        'connected': true,
        'status': 'ok',
        'needs_reconnect': false,
        'calendar_info': {'id': 'tutor@gmail.com', 'summary': 'Mi Calendario'},
      });
      expect(ok.connected, isTrue);
      expect(ok.needsReconnect, isFalse);
      expect(ok.displayName, 'Mi Calendario');

      final expired = GoogleCalendarConnection.fromStatus({
        'connected': true,
        'status': 'needs_reconnect',
        'needs_reconnect': true,
      });
      expect(expired.connected, isFalse);
      expect(expired.needsReconnect, isTrue);

      final missing = GoogleCalendarConnection.fromStatus({
        'connected': false,
        'status': 'missing',
      });
      expect(missing.connected, isFalse);
      expect(missing.needsReconnect, isFalse);
    });
  });
}
