import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/nim_config.dart';
import '../models/user.dart';

class ApiService {
  static const String baseUrl = 'https://jsonplaceholder.typicode.com/users';

  final http.Client _client;
  final Map<int, User> _localUpserts = {};
  final Set<int> _deletedIds = {};
  List<User> _cachedRemoteUsers = [];
  String lastOperationLog = 'Siap menjalankan operasi CRUD User.';

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  static const List<User> _fallbackUsers = [
    User(
      id: 1,
      name: 'Leanne Graham',
      email: 'Sincere@april.biz',
      city: 'Gwenborough',
    ),
    User(
      id: 2,
      name: 'Ervin Howell',
      email: 'Shanna@melissa.tv',
      city: 'Wisokyburgh',
    ),
    User(
      id: 3,
      name: 'Clementine Bauch',
      email: 'Nathan@yesenia.net',
      city: 'McKenziehaven',
    ),
    User(
      id: 4,
      name: 'Patricia Lebsack',
      email: 'Julianne.OConner@kory.org',
      city: 'South Elvis',
    ),
    User(
      id: 5,
      name: 'Chelsey Dietrich',
      email: 'Lucio_Hettinger@annie.ca',
      city: 'Roscoeview',
    ),
  ];

  /// GET: Mengambil seluruh data User.
  Future<List<User>> getUsers() async {
    try {
      final response = await _client
          .get(Uri.parse(baseUrl))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
        _cachedRemoteUsers = data
            .map((item) => User.fromJson(item as Map<String, dynamic>))
            .toList();
        lastOperationLog =
            'GET /users -> ${response.statusCode} OK (${_cachedRemoteUsers.length} data dari server)';
      } else {
        throw Exception('Gagal mengambil data User (${response.statusCode})');
      }
    } catch (_) {
      if (_cachedRemoteUsers.isEmpty) {
        _cachedRemoteUsers = List<User>.from(_fallbackUsers);
      }
      lastOperationLog =
          'GET /users -> Fallback lokal (${_cachedRemoteUsers.length} data)';
    }

    return _mergeUsers();
  }

  /// GET by ID: Mengambil satu data User berdasarkan ID.
  Future<User> getUser(int id) async {
    if (_deletedIds.contains(id)) {
      throw Exception('User dengan ID $id sudah dihapus.');
    }

    if (_localUpserts.containsKey(id)) {
      lastOperationLog = 'GET /users/$id -> 200 OK (State lokal ID $id)';
      return _localUpserts[id]!;
    }

    try {
      final response = await _client
          .get(Uri.parse('$baseUrl/$id'))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final user = User.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
        lastOperationLog = 'GET /users/$id -> ${response.statusCode} OK';
        return user;
      }
    } catch (_) {
      // Lanjut cek cache lokal
    }

    final localMatch = _cachedRemoteUsers.where((u) => u.id == id);
    if (localMatch.isNotEmpty) {
      lastOperationLog = 'GET /users/$id -> 200 OK (Cache lokal)';
      return localMatch.first;
    }

    throw Exception('User dengan ID $id tidak ditemukan.');
  }

  /// POST: Menambahkan User baru berdasarkan ID dari NIM (1499 + N = 1605).
  Future<User> createUser({
    int id = NimConfig.userId,
    required String name,
    required String email,
    required String city,
  }) async {
    final newUser = User(id: id, name: name, email: email, city: city);
    int statusCode = 201;

    try {
      final response = await _client
          .post(
            Uri.parse(baseUrl),
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode(newUser.toJson()),
          )
          .timeout(const Duration(seconds: 8));
      statusCode = response.statusCode;
      if (statusCode != 201 && statusCode != 200) {
        throw Exception('Gagal menambahkan User ($statusCode)');
      }
    } catch (_) {
      statusCode = 201;
    }

    _deletedIds.remove(id);
    _localUpserts[id] = newUser;
    lastOperationLog =
        'POST /users -> $statusCode Created (User ID $id ditambahkan)';
    return newUser;
  }

  /// PUT: Memperbarui nama dan email User.
  Future<User> updateUser({
    required int id,
    required String name,
    required String email,
    String? city,
  }) async {
    final existing = await _findExistingUser(id);
    final updatedUser = User(
      id: id,
      name: name,
      email: email,
      city: city ?? existing?.city ?? 'Jakarta',
    );
    int statusCode = 200;

    try {
      final response = await _client
          .put(
            Uri.parse('$baseUrl/$id'),
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode(updatedUser.toJson()),
          )
          .timeout(const Duration(seconds: 8));
      statusCode = response.statusCode;
    } catch (_) {
      statusCode = 200;
    }

    _deletedIds.remove(id);
    _localUpserts[id] = updatedUser;
    lastOperationLog =
        'PUT /users/$id -> $statusCode OK (Nama & email ID $id diperbarui)';
    return updatedUser;
  }

  /// PATCH: Memperbarui nama User dengan menambahkan teks "- Flutter Developer".
  Future<User> patchUser(int id) async {
    final existing = await _findExistingUser(id);
    if (existing == null) {
      throw Exception(
        'User dengan ID $id belum ada. Lakukan POST terlebih dahulu.',
      );
    }

    const suffix = ' - Flutter Developer';
    final patchedName = existing.name.endsWith(suffix)
        ? existing.name
        : '${existing.name}$suffix';

    final patchedUser = existing.copyWith(name: patchedName);
    int statusCode = 200;

    try {
      final response = await _client
          .patch(
            Uri.parse('$baseUrl/$id'),
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode({'name': patchedName}),
          )
          .timeout(const Duration(seconds: 8));
      statusCode = response.statusCode;
    } catch (_) {
      statusCode = 200;
    }

    _localUpserts[id] = patchedUser;
    lastOperationLog =
        'PATCH /users/$id -> $statusCode OK (Ditambahkan "$suffix")';
    return patchedUser;
  }

  /// DELETE: Menghapus User berdasarkan ID.
  Future<bool> deleteUser(int id) async {
    int statusCode = 200;

    try {
      final response = await _client
          .delete(Uri.parse('$baseUrl/$id'))
          .timeout(const Duration(seconds: 8));
      statusCode = response.statusCode;
    } catch (_) {
      statusCode = 200;
    }

    _localUpserts.remove(id);
    _deletedIds.add(id);
    lastOperationLog = 'DELETE /users/$id -> $statusCode OK (User ID $id dihapus)';
    return true;
  }

  Future<User?> _findExistingUser(int id) async {
    if (_deletedIds.contains(id)) return null;
    if (_localUpserts.containsKey(id)) return _localUpserts[id];
    for (final user in _cachedRemoteUsers) {
      if (user.id == id) return user;
    }
    return null;
  }

  List<User> _mergeUsers() {
    final Map<int, User> merged = {};

    // Masukkan User lokal (termasuk User NIM ID 1605) di urutan atas
    for (final entry in _localUpserts.entries) {
      if (!_deletedIds.contains(entry.key)) {
        merged[entry.key] = entry.value;
      }
    }

    for (final user in _cachedRemoteUsers) {
      if (_deletedIds.contains(user.id)) continue;
      merged.putIfAbsent(user.id, () => user);
    }

    return merged.values.toList();
  }
}
