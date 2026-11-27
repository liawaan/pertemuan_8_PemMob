import 'package:flutter_test/flutter_test.dart';
import 'package:tugas_pert_8/constants/nim_config.dart';
import 'package:tugas_pert_8/main.dart';
import 'package:tugas_pert_8/models/admin.dart';
import 'package:tugas_pert_8/models/user.dart';
import 'package:tugas_pert_8/services/admin_service.dart';
import 'package:tugas_pert_8/services/api_service.dart';

void main() {
  group('Konfigurasi NIM 20240801160', () {
    test('Nilai N, ID User, dan ID Admin sesuai rumus', () {
      expect(NimConfig.nim, '20240801160');
      expect(NimConfig.nValue, 106);
      expect(NimConfig.userId, 1605); // 1499 + 106
      expect(NimConfig.adminId, 898); // 792 + 106
    });
  });

  group('Model User & Admin JSON Parsing', () {
    test('User.fromJson mendukung format nested address.city dan flat city', () {
      final fromNested = User.fromJson({
        'id': 1,
        'name': 'Leanne Graham',
        'email': 'Sincere@april.biz',
        'address': {'city': 'Gwenborough'},
      });
      expect(fromNested.id, 1);
      expect(fromNested.city, 'Gwenborough');

      final fromFlat = User.fromJson({
        'id': 1605,
        'name': 'Mahasiswa NIM 20240801160',
        'email': 'user.1605@student.ac.id',
        'city': 'Jakarta',
      });
      expect(fromFlat.id, 1605);
      expect(fromFlat.city, 'Jakarta');
    });

    test('Admin.fromJson mendukung format company.name dan flat department', () {
      final fromNested = Admin.fromJson({
        'id': 1,
        'name': 'Leanne Graham',
        'email': 'Sincere@april.biz',
        'company': {'name': 'Romaguera-Crona'},
      });
      expect(fromNested.id, 1);
      expect(fromNested.department, 'Romaguera-Crona');

      final fromFlat = Admin.fromJson({
        'id': 898,
        'name': 'Admin Sistem',
        'email': 'admin.898@kampus.ac.id',
        'department': 'Teknologi Informasi',
      });
      expect(fromFlat.id, 898);
      expect(fromFlat.department, 'Teknologi Informasi');
    });
  });

  group('Operasi CRUD ApiService & AdminService', () {
    test('ApiService CRUD lengkap untuk User ID 1605', () async {
      final apiService = ApiService();

      // GET
      final initialUsers = await apiService.getUsers();
      expect(initialUsers, isNotEmpty);

      // POST ID 1605
      final created = await apiService.createUser(
        id: NimConfig.userId,
        name: 'Mahasiswa NIM 20240801160',
        email: 'user.1605@student.ac.id',
        city: 'Jakarta',
      );
      expect(created.id, 1605);

      // GET by ID 1605
      final fetched = await apiService.getUser(1605);
      expect(fetched.name, 'Mahasiswa NIM 20240801160');

      // PUT
      final updated = await apiService.updateUser(
        id: 1605,
        name: 'Mahasiswa Updated',
        email: 'updated.1605@kampus.ac.id',
      );
      expect(updated.name, 'Mahasiswa Updated');
      expect(updated.email, 'updated.1605@kampus.ac.id');

      // PATCH (- Flutter Developer)
      final patched = await apiService.patchUser(1605);
      expect(patched.name, 'Mahasiswa Updated - Flutter Developer');

      // DELETE
      final deleted = await apiService.deleteUser(1605);
      expect(deleted, isTrue);
      expect(() => apiService.getUser(1605), throwsException);
    });

    test('AdminService GET All, GET by ID 898, dan DELETE ID 898', () async {
      final adminService = AdminService();

      // GET All
      final admins = await adminService.getAdmins();
      expect(admins.any((a) => a.id == 898), isTrue);

      // GET by ID 898
      final admin898 = await adminService.getAdmin(898);
      expect(admin898.id, 898);
      expect(admin898.department, isNotEmpty);

      // DELETE ID 898
      final deleted = await adminService.deleteAdmin(898);
      expect(deleted, isTrue);
      expect(() => adminService.getAdmin(898), throwsException);
    });
  });

  testWidgets('Render halaman utama dengan Tab User dan Tab Admin',
      (WidgetTester tester) async {
    await tester.pumpWidget(const Praktikum8App());
    await tester.pumpAndSettle();

    expect(find.text('Praktikum 8 - User & Admin CRUD'), findsOneWidget);
    expect(find.text('User (CRUD)'), findsOneWidget);
    expect(find.text('Admin (GET & DELETE)'), findsOneWidget);
    expect(find.text('20240801160'), findsOneWidget);
    expect(find.text('1605'), findsAtLeastNWidgets(1));
    expect(find.text('898'), findsAtLeastNWidgets(1));
  });
}
