import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:govipala/main.dart';
import 'package:govipala/models/machine.dart';
import 'package:govipala/screens/admin/admin_panel_layout.dart';
import 'package:govipala/screens/app_shell.dart';
import 'package:govipala/screens/owner/add_availability_screen.dart';
import 'package:govipala/screens/owner/add_edit_machine_screen.dart';
import 'package:govipala/services/admin_api_service.dart';
import 'package:govipala/theme/app_theme.dart';
import 'package:govipala/widgets/govi_button.dart';

http.Response _jsonResponse(Object data, [int statusCode = 200]) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(data)),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

http.Client _createMockAdminClient({bool failRequests = false}) {
  return MockClient((request) async {
    if (failRequests) {
      return _jsonResponse({'message': 'Server error'}, 500);
    }

    final path = request.url.path;
    if (path.endsWith('/admin/stats')) {
      return _jsonResponse({
        'users': {
          'total_users': 7,
          'farmers': 3,
          'owners': 2,
          'both_roles': 1,
          'admins': 1,
          'active_users': 6,
          'suspended_users': 1,
        },
        'machines': {
          'total_machines': 5,
          'active_machines': 4,
          'inactive_machines': 1,
        },
        'bookings': {
          'total_bookings': 12,
          'pending_bookings': 3,
          'confirmed_bookings': 5,
          'in_progress_bookings': 1,
          'completed_bookings': 2,
          'cancelled_bookings': 1,
          'bookings_today': 4,
        },
      });
    }

    if (path.endsWith('/admin/users')) {
      if (request.method == 'POST') {
        return _jsonResponse({
          'id': 'user-new-1',
          'full_name': 'නව පරිශීලක',
          'phone_number': '+94771112233',
          'role': 'farmer',
          'gn_division': 'Padaviya Town',
          'preferred_lang': 'si',
          'status': 'active',
        }, 201);
      }
      return _jsonResponse({
        'users': [
          {
            'id': 'u1',
            'full_name': 'අනුර කුමාර (Anura Kumara)',
            'phone_number': '+94775551122',
            'role': 'farmer',
            'gn_division': 'Padaviya East',
            'preferred_lang': 'si',
            'status': 'active',
          },
          {
            'id': 'u2',
            'full_name': 'සුනිල් පෙරේරා (Sunil Perera)',
            'phone_number': '+94771234567',
            'role': 'both',
            'gn_division': 'Padaviya Town',
            'preferred_lang': 'si',
            'status': 'suspended',
          },
          {
            'id': 'u3',
            'full_name': 'පද්ධති පරිපාලක (Govipala Admin)',
            'email': 'admin@govipala.lk',
            'role': 'admin',
            'gn_division': 'Padaviya Town',
            'preferred_lang': 'si',
            'status': 'active',
          },
        ],
      });
    }

    if (path.endsWith('/admin/machines')) {
      return _jsonResponse({
        'machines': [
          {
            'id': 'm1',
            'owner_id': 'u2',
            'machine_type': 'four_wheel_tractor',
            'brand': 'Kubota',
            'drive_type': '4wd',
            'model_name': 'MU4501',
            'rate_amount': 3500,
            'rate_unit': 'hour',
            'service_gn_divisions': ['Padaviya Town', 'Sripura'],
            'is_active': true,
            'owner_name': 'සුනිල් පෙරේරා',
            'owner_phone': '+94771234567',
          },
          {
            'id': 'm2',
            'owner_id': 'u2',
            'machine_type': 'combine_harvester',
            'brand': 'Claas',
            'model_name': 'Crop Tiger',
            'rate_amount': 12000,
            'rate_unit': 'acre',
            'service_gn_divisions': ['Padaviya East'],
            'is_active': false,
            'owner_name': 'සුනිල් පෙරේරා',
            'owner_phone': '+94771234567',
          },
        ],
      });
    }

    if (path.endsWith('/admin/audit-log')) {
      return _jsonResponse({
        'logs': [
          {
            'id': 'log1',
            'admin_id': 'u3',
            'admin_name': 'Govipala Admin',
            'action': 'UPDATE_USER_STATUS',
            'target_table': 'users',
            'target_id': '12345678-abcd-efgh',
            'before_data': {'status': 'active'},
            'after_data': {'status': 'suspended'},
            'reason': 'Repeated no-show complaints',
            'created_at': '2026-12-15T06:00:00.000Z',
          },
        ],
      });
    }

    return _jsonResponse({});
  });
}

void main() {
  tearDown(() {
    AdminApiService.client = http.Client();
  });

  testWidgets('Govipala starts on LoginScreen without layout errors', (WidgetTester tester) async {
    await tester.pumpWidget(const GovipalaApp());
    await tester.pumpAndSettle();

    expect(find.text('ගොවිපල | Govipala'), findsOneWidget);
    expect(find.byType(GoviButton), findsOneWidget);
    expect(find.text('Logout'), findsNothing);
    expect(find.text('ඉවත්වන්න (Logout)'), findsNothing);
    expect(find.text('Online'), findsNothing);
  });

  testWidgets('AdminPanelLayout switches all 4 tabs and opens dialogs cleanly on desktop',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    AdminApiService.client = _createMockAdminClient();

    await tester.pumpWidget(
      MaterialApp(
        theme: GoviTheme.lightTheme,
        home: AppShell(initialMode: AppViewMode.admin),
      ),
    );
    await tester.pumpAndSettle();

    // Verify top header & all 4 tabs are visible
    expect(find.text('ගොවිපල පරිපාලක පුවරුව (Govipala Admin)'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
    expect(find.text('Online'), findsNothing);
    expect(find.text('පුවරුව (Dashboard)'), findsOneWidget);
    expect(find.text('පරිශීලකයින් (Users)'), findsOneWidget);
    expect(find.text('යන්ත්‍ර (Machines)'), findsOneWidget);
    expect(find.text('විගණනය (Audit Log)'), findsOneWidget);

    // Dashboard data rendered
    expect(find.text('පද්ධති තත්ත්ව සාරාංශය (System Overview)'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);

    // Switch to Users tab
    await tester.tap(find.text('පරිශීලකයින් (Users)'));
    await tester.pumpAndSettle();
    expect(find.text('පරිශීලක කළමනාකරණය (User Management)'), findsOneWidget);
    expect(find.text('අනුර කුමාර (Anura Kumara)'), findsOneWidget);
    expect(find.text('සුනිල් පෙරේරා (Sunil Perera)'), findsOneWidget);
    // Admin user should NOT have a suspend button
    expect(find.text('අත්හිටුවන්න'), findsOneWidget);
    expect(find.text('සක්‍රීය කරන්න'), findsOneWidget);

    // Open Add User dialog & close it cleanly
    await tester.tap(find.text('නව පරිශීලක (Add User)'));
    await tester.pumpAndSettle();
    expect(find.text('නව පරිශීලකයෙකු ලියාපදිංචි කිරීම (Add User)'), findsOneWidget);
    await tester.tap(find.text('අවලංගු කරන්න'));
    await tester.pumpAndSettle();

    // Switch to Machines tab
    await tester.tap(find.text('යන්ත්‍ර (Machines)'));
    await tester.pumpAndSettle();
    expect(find.text('යන්ත්‍ර කළමනාකරණය (Machine Management)'), findsOneWidget);
    expect(find.text('Kubota MU4501'), findsOneWidget);

    // Open Deactivate ReasonDialog & cancel cleanly
    await tester.tap(find.text('අක්‍රීය කරන්න (Deactivate)'));
    await tester.pumpAndSettle();
    expect(find.text('යන්ත්‍රය අක්‍රීය කිරීම (Deactivate Machine)'), findsOneWidget);
    await tester.tap(find.text('අවලංගු කරන්න (Cancel)'));
    await tester.pumpAndSettle();

    // Switch to Audit Log tab and expand item
    await tester.tap(find.text('විගණනය (Audit Log)'));
    await tester.pumpAndSettle();
    expect(find.text('විගණන සටහන් (Admin Audit Log)'), findsOneWidget);
    expect(find.text('UPDATE_USER_STATUS'), findsOneWidget);
    await tester.tap(find.text('UPDATE_USER_STATUS'));
    await tester.pumpAndSettle();
    expect(find.text('වෙනස් කිරීමට පෙර (Before):'), findsOneWidget);
  });

  testWidgets('AdminPanelLayout renders cleanly on narrow mobile screen and handles API errors',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    AdminApiService.client = _createMockAdminClient(failRequests: true);

    await tester.pumpWidget(
      MaterialApp(
        theme: GoviTheme.lightTheme,
        home: AdminPanelLayout(onSwitchToMobileApp: () {}, onLogout: () {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('පරිපාලක (Admin)'), findsOneWidget);
    expect(find.text('නැවත උත්සාහ කරන්න (Retry)', skipOffstage: false), findsNWidgets(4));
  });

  testWidgets('AddAvailabilityScreen shows only passed owner machines and handles empty list',
      (WidgetTester tester) async {
    final ownerMachine = MachineModel(
      id: 'owner-m1',
      ownerId: 'owner-1',
      machineType: MachineType.fourWheelTractor,
      brand: 'Massey Ferguson',
      driveType: DriveType.fourWheel,
      modelName: '240 Di',
      rateAmount: 3500,
      rateUnit: RateUnit.hour,
      serviceGnDivisions: const ['Padaviya Town'],
      isActive: true,
      createdAt: DateTime(2026, 11, 20),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: GoviTheme.lightTheme,
        home: AddAvailabilityScreen(ownerMachines: [ownerMachine]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Massey Ferguson 240 Di'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: GoviTheme.lightTheme,
        home: const AddAvailabilityScreen(ownerMachines: []),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('No machines registered under your account'), findsOneWidget);
  });

  testWidgets('AddAvailabilityScreen works on narrow mobile screen with Sinhala locale',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ownerMachine = MachineModel(
      id: 'owner-m1',
      ownerId: 'owner-1',
      machineType: MachineType.fourWheelTractor,
      brand: 'Massey Ferguson',
      driveType: DriveType.fourWheel,
      modelName: '240 Di',
      rateAmount: 3500,
      rateUnit: RateUnit.hour,
      serviceGnDivisions: const ['Padaviya Town'],
      isActive: true,
      createdAt: DateTime(2026, 11, 20),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: GoviTheme.lightTheme,
        locale: const Locale('si'),
        supportedLocales: const [Locale('si'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: AddAvailabilityScreen(ownerMachines: [ownerMachine]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('වේලාවන් සුරකින්න (Publish Slots)'), findsOneWidget);

    // Open DatePicker under Sinhala locale and close it cleanly
    await tester.tap(find.text('වෙනස් කරන්න'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.byType(TextButton).first);
    await tester.pumpAndSettle();
  });

  testWidgets('AddEditMachineScreen renders Section 8 time slots alongside brand and model',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: GoviTheme.lightTheme,
        locale: const Locale('si'),
        supportedLocales: const [Locale('si'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const AddEditMachineScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2. වෙළඳ නාමය (Brand):'), findsOneWidget);
    expect(find.text('4. මෝඩලය (Model Name - Optional):'), findsOneWidget);
    expect(find.text('8. ලබාගත හැකි වේලාවන් (Available Time Slots):'), findsOneWidget);
    expect(find.text('උදෑසන වාරය (Morning)'), findsOneWidget);
    expect(find.text('වෙනත් වේලාවක් (Custom Time)'), findsOneWidget);
  });
}
