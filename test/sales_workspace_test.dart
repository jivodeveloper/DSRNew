import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jivodsr/core/router/shell/sales_workspace.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_day.dart';
import 'package:jivodsr/features/attendance/domain/entities/attendance_status.dart';
import 'package:jivodsr/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:jivodsr/features/dashboard/domain/entities/user_details.dart';
import 'package:jivodsr/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:jivodsr/features/salesentry/presentation/screens/promotersalesentry.dart';

Widget _app(Future<AttendanceDay> Function() attendance) => ProviderScope(
  retry: (_, _) => null,
  overrides: [
    userDetailsProvider.overrideWith(
      (ref) async => UserDetails.fromJson({
        'id': 1,
        'username': 'promoter',
        'organization': 1,
        'organization_name': 'Test',
        'personType': 'PROMOTER',
      }),
    ),
    attendanceTodayProvider.overrideWith((ref) => attendance()),
  ],
  child: const MaterialApp(home: Scaffold(body: SalesWorkspace())),
);

void main() {
  for (final status in <AttendanceStatus?>[null, ...AttendanceStatus.values]) {
    testWidgets('sales access for attendance $status', (tester) async {
      await tester.pumpWidget(
        _app(
          () async => AttendanceDay(
            date: DateTime.now(),
            status: status,
            retailerId: 456,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final allowed =
          status == AttendanceStatus.present ||
          status == AttendanceStatus.halfDay;
      expect(
        find.byType(PromoterSalesentry),
        allowed ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Go to attendance'),
        allowed ? findsNothing : findsOneWidget,
      );
    });
  }

  testWidgets('present without saved shop cannot open sales', (tester) async {
    await tester.pumpWidget(
      _app(
        () async => AttendanceDay(
          date: DateTime.now(),
          status: AttendanceStatus.present,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PromoterSalesentry), findsNothing);
    expect(find.textContaining('No shop is saved'), findsOneWidget);
  });

  testWidgets(
    'attendance loading and failure keep sales closed; retry opens it',
    (tester) async {
      final pending = Completer<AttendanceDay>();
      var calls = 0;
      await tester.pumpWidget(
        _app(() {
          calls++;
          return calls == 1
              ? pending.future
              : Future.value(
                  AttendanceDay(
                    date: DateTime.now(),
                    status: AttendanceStatus.present,
                    retailerId: 456,
                  ),
                );
        }),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(PromoterSalesentry), findsNothing);
      pending.completeError(StateError('Offline'));
      await tester.pumpAndSettle();
      expect(find.text('Unable to check today’s attendance.'), findsOneWidget);
      expect(find.byType(PromoterSalesentry), findsNothing);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.byType(PromoterSalesentry), findsOneWidget);
    },
  );
}
