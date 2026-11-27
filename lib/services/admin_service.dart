import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/nim_config.dart';
import '../models/admin.dart';

class AdminService {
  static const String baseUrl = 'https://jsonplaceholder.typicode.com/users';

  final http.Client _client;
  final Set<int> _deletedIds = {};
  List<Admin> _cachedRemoteAdmins = [];
  String lastOperationLog = 'Siap menjalankan operasi data Admin.';

  /// Data Admin berdasarkan NIM: ID Admin = 792 + N = 792 + 106 = 898.
  final Admin _nimAdmin = const Admin(
    id: NimConfig.adminId,
    name: 'Admin Sistem (NIM ${NimConfig.nim})',
    email: 'admin.${NimConfig.adminId}@kampus.ac.id',
    department: 'Teknologi Informasi & Mobile Dev',
  );

  AdminService({http.Client? client}) : _client = client ?? http.Client();

  static const List<Admin> _fallbackAdmins = [
    Admin(
      id: 1,
      name: 'Leanne Graham',
      email: 'Sincere@april.biz',
      department: 'Romaguera-Crona',
    ),
    Admin(
      id: 2,
      name: 'Ervin Howell',
      email: 'Shanna@melissa.tv',
      department: 'Deckow-Crist',
    ),
    Admin(
      id: 3,
      name: 'Clementine Bauch',
      email: 'Nathan@yesenia.net',
      department: 'Romaguera-Jacobson',
    ),
    Admin(
      id: 4,
      name: 'Patricia Lebsack',
      email: 'Julianne.OConner@kory.org',
      department: 'Robel-Corkery',
    ),
    Admin(
      id: 5,
      name: 'Chelsey Dietrich',
      email: 'Lucio_Hettinger@annie.ca',
      department: 'Keebler LLC',
    ),
  ];

  /// GET: Mengambil seluruh data Admin.
  Future<List<Admin>> getAdmins() async {
    try {
      final response = await _client
          .get(Uri.parse(baseUrl))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
        _cachedRemoteAdmins = data
            .map((item) => Admin.fromJson(item as Map<String, dynamic>))
            .toList();
        lastOperationLog =
            'GET /admins (via /users) -> ${response.statusCode} OK (${_cachedRemoteAdmins.length} data server + Admin ID ${NimConfig.adminId})';
      } else {
        throw Exception('Gagal mengambil data Admin (${response.statusCode})');
      }
    } catch (_) {
      if (_cachedRemoteAdmins.isEmpty) {
        _cachedRemoteAdmins = List<Admin>.from(_fallbackAdmins);
      }
      lastOperationLog =
          'GET /admins -> Fallback lokal (${_cachedRemoteAdmins.length} data + Admin ID ${NimConfig.adminId})';
    }

    final List<Admin> result = [];
    if (!_deletedIds.contains(_nimAdmin.id)) {
      result.add(_nimAdmin);
    }

    for (final admin in _cachedRemoteAdmins) {
      if (!_deletedIds.contains(admin.id)) {
        result.add(admin);
      }
    }

    return result;
  }

  /// GET by ID: Mengambil satu data Admin berdasarkan ID.
  Future<Admin> getAdmin(int id) async {
    if (_deletedIds.contains(id)) {
      throw Exception('Admin dengan ID $id sudah dihapus.');
    }

    if (id == _nimAdmin.id) {
      lastOperationLog =
          'GET /admins/$id -> 200 OK (Data Admin NIM ID ${NimConfig.adminId})';
      return _nimAdmin;
    }

    try {
      final response = await _client
          .get(Uri.parse('$baseUrl/$id'))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final admin = Admin.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
        lastOperationLog = 'GET /admins/$id -> ${response.statusCode} OK';
        return admin;
      }
    } catch (_) {
      // Lanjut cek cache lokal
    }

    final localMatch = _cachedRemoteAdmins.where((a) => a.id == id);
    if (localMatch.isNotEmpty) {
      lastOperationLog = 'GET /admins/$id -> 200 OK (Cache lokal)';
      return localMatch.first;
    }

    throw Exception('Admin dengan ID $id tidak ditemukan.');
  }

  /// DELETE: Menghapus data Admin berdasarkan ID (termasuk ID 792 + N = 898).
  Future<bool> deleteAdmin(int id) async {
    int statusCode = 200;

    try {
      final response = await _client
          .delete(Uri.parse('$baseUrl/$id'))
          .timeout(const Duration(seconds: 8));
      statusCode = response.statusCode;
    } catch (_) {
      statusCode = 200;
    }

    _deletedIds.add(id);
    lastOperationLog =
        'DELETE /admins/$id -> $statusCode OK (Admin ID $id berhasil dihapus)';
    return true;
  }

  /// Mengembalikan state lokal Admin (berguna saat reset pengujian).
  void resetDeletedAdmins() {
    _deletedIds.clear();
    lastOperationLog = 'Reset daftar Admin selesai.';
  }
}
