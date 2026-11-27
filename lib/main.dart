import 'package:flutter/material.dart';
import 'constants/nim_config.dart';
import 'models/admin.dart';
import 'models/user.dart';
import 'services/admin_service.dart';
import 'services/api_service.dart';

void main() {
  runApp(const Praktikum8App());
}

class Praktikum8App extends StatelessWidget {
  final ApiService? apiService;
  final AdminService? adminService;

  const Praktikum8App({
    super.key,
    this.apiService,
    this.adminService,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Praktikum 8 - User & Admin CRUD',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 1.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: HomePage(
        apiService: apiService,
        adminService: adminService,
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  final ApiService? apiService;
  final AdminService? adminService;

  const HomePage({
    super.key,
    this.apiService,
    this.adminService,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late final ApiService _apiService;
  late final AdminService _adminService;
  late final TabController _tabController;

  final TextEditingController _userSearchController = TextEditingController(
    text: '${NimConfig.userId}',
  );
  final TextEditingController _adminSearchController = TextEditingController(
    text: '${NimConfig.adminId}',
  );

  List<User> _users = [];
  List<Admin> _admins = [];
  bool _loadingUsers = false;
  bool _loadingAdmins = false;
  String _statusMessage = 'Memuat data User dan Admin...';

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? ApiService();
    _adminService = widget.adminService ?? AdminService();
    _tabController = TabController(length: 2, vsync: this);
    _loadInitialData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _userSearchController.dispose();
    _adminSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _fetchUsers(),
      _fetchAdmins(),
    ]);
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : const Color(0xFF1565C0),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ==================== OPERASI USER ====================

  Future<void> _fetchUsers() async {
    setState(() => _loadingUsers = true);
    try {
      final users = await _apiService.getUsers();
      if (!mounted) return;
      setState(() {
        _users = users;
        _statusMessage = _apiService.lastOperationLog;
      });
    } catch (e) {
      _showSnack('Error GET User: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loadingUsers = false);
    }
  }

  Future<void> _showUserDetail(int id) async {
    try {
      final user = await _apiService.getUser(id);
      if (!mounted) return;
      setState(() => _statusMessage = _apiService.lastOperationLog);
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.person, color: Color(0xFF1565C0)),
              const SizedBox(width: 8),
              Expanded(child: Text('Detail User #${user.id}')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow('ID', '${user.id}'),
              _detailRow('Nama', user.name),
              _detailRow('Email', user.email),
              _detailRow('Kota (City)', user.city),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    } catch (e) {
      _showSnack('$e', isError: true);
    }
  }

  Future<void> _postNimUser() async {
    try {
      final created = await _apiService.createUser(
        id: NimConfig.userId,
        name: 'Mahasiswa NIM ${NimConfig.nim}',
        email: 'user.${NimConfig.userId}@student.ac.id',
        city: 'Jakarta',
      );
      await _fetchUsers();
      if (!mounted) return;
      setState(() => _statusMessage = _apiService.lastOperationLog);
      _showSnack('POST berhasil: User ID ${created.id} (${created.name})');
    } catch (e) {
      _showSnack('Error POST User: $e', isError: true);
    }
  }

  Future<void> _putUser(User user) async {
    final nameCtrl = TextEditingController(text: '${user.name} (Updated)');
    final emailCtrl = TextEditingController(
      text: 'updated.${user.id}@student.ac.id',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('PUT User #${user.id}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Baru',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailCtrl,
              decoration: const InputDecoration(
                labelText: 'Email Baru',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan PUT'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final updated = await _apiService.updateUser(
          id: user.id,
          name: nameCtrl.text.trim(),
          email: emailCtrl.text.trim(),
          city: user.city,
        );
        await _fetchUsers();
        if (!mounted) return;
        setState(() => _statusMessage = _apiService.lastOperationLog);
        _showSnack('PUT berhasil: ${updated.name} (${updated.email})');
      } catch (e) {
        _showSnack('Error PUT User: $e', isError: true);
      }
    }
    nameCtrl.dispose();
    emailCtrl.dispose();
  }

  Future<void> _quickPutNimUser() async {
    try {
      final existing = _users.where((u) => u.id == NimConfig.userId);
      final target = existing.isNotEmpty
          ? existing.first
          : const User(
              id: NimConfig.userId,
              name: 'Mahasiswa NIM ${NimConfig.nim}',
              email: 'user.${NimConfig.userId}@student.ac.id',
              city: 'Jakarta',
            );
      final updated = await _apiService.updateUser(
        id: target.id,
        name: 'Mahasiswa Updated ${NimConfig.nim}',
        email: 'updated.${NimConfig.userId}@kampus.ac.id',
        city: target.city,
      );
      await _fetchUsers();
      if (!mounted) return;
      setState(() => _statusMessage = _apiService.lastOperationLog);
      _showSnack('PUT ID ${updated.id}: ${updated.name}');
    } catch (e) {
      _showSnack('Error PUT User: $e', isError: true);
    }
  }

  Future<void> _patchUser(int id) async {
    try {
      final patched = await _apiService.patchUser(id);
      await _fetchUsers();
      if (!mounted) return;
      setState(() => _statusMessage = _apiService.lastOperationLog);
      _showSnack('PATCH berhasil: ${patched.name}');
    } catch (e) {
      _showSnack('$e', isError: true);
    }
  }

  Future<void> _deleteUser(int id) async {
    try {
      await _apiService.deleteUser(id);
      await _fetchUsers();
      if (!mounted) return;
      setState(() => _statusMessage = _apiService.lastOperationLog);
      _showSnack('DELETE berhasil: User ID $id telah dihapus');
    } catch (e) {
      _showSnack('Error DELETE User: $e', isError: true);
    }
  }

  // ==================== OPERASI ADMIN ====================

  Future<void> _fetchAdmins() async {
    setState(() => _loadingAdmins = true);
    try {
      final admins = await _adminService.getAdmins();
      if (!mounted) return;
      setState(() {
        _admins = admins;
        _statusMessage = _adminService.lastOperationLog;
      });
    } catch (e) {
      _showSnack('Error GET Admin: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loadingAdmins = false);
    }
  }

  Future<void> _showAdminDetail(int id) async {
    try {
      final admin = await _adminService.getAdmin(id);
      if (!mounted) return;
      setState(() => _statusMessage = _adminService.lastOperationLog);
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.admin_panel_settings, color: Color(0xFF00695C)),
              const SizedBox(width: 8),
              Expanded(child: Text('Detail Admin #${admin.id}')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow('ID', '${admin.id}'),
              _detailRow('Nama', admin.name),
              _detailRow('Email', admin.email),
              _detailRow('Department', admin.department),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
            FilledButton.tonal(
              onPressed: () {
                Navigator.pop(ctx);
                _confirmDeleteAdmin(admin.id);
              },
              style: FilledButton.styleFrom(
                foregroundColor: Colors.red.shade700,
              ),
              child: const Text('Hapus Admin'),
            ),
          ],
        ),
      );
    } catch (e) {
      _showSnack('$e', isError: true);
    }
  }

  Future<void> _confirmDeleteAdmin(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Hapus Admin'),
        content: Text(
          'Apakah Anda yakin ingin menghapus Admin dengan ID $id menggunakan deleteAdmin($id)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _deleteAdmin(id);
    }
  }

  Future<void> _deleteAdmin(int id) async {
    try {
      await _adminService.deleteAdmin(id);
      await _fetchAdmins();
      if (!mounted) return;
      setState(() => _statusMessage = _adminService.lastOperationLog);
      _showSnack('DELETE Admin berhasil: Admin ID $id telah dihapus');
    } catch (e) {
      _showSnack('Error DELETE Admin: $e', isError: true);
    }
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Colors.black87, fontSize: 14),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  // ==================== BUILD UI ====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Praktikum 8 - User & Admin CRUD'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          IconButton(
            tooltip: 'Refresh Data',
            onPressed: _loadInitialData,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.people), text: 'User (CRUD)'),
            Tab(icon: Icon(Icons.admin_panel_settings), text: 'Admin (GET & DELETE)'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildNimInfoBanner(),
          _buildStatusLogBar(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildUserTab(),
                _buildAdminTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNimInfoBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      color: const Color(0xFFE3F2FD),
      child: Wrap(
        spacing: 12,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _chipInfo('NIM', NimConfig.nim, const Color(0xFF1565C0)),
          _chipInfo('N', '${NimConfig.nValue}', const Color(0xFF6A1B9A)),
          _chipInfo(
            'ID User (1499+N)',
            '${NimConfig.userId}',
            const Color(0xFF2E7D32),
          ),
          _chipInfo(
            'ID Admin (792+N)',
            '${NimConfig.adminId}',
            const Color(0xFF00695C),
          ),
        ],
      ),
    );
  }

  Widget _chipInfo(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusLogBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      color: const Color(0xFF263238),
      child: Row(
        children: [
          const Icon(Icons.terminal, size: 15, color: Colors.lightGreenAccent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _statusMessage,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontFamily: 'monospace',
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Column(
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _postNimUser,
                    icon: const Icon(Icons.person_add, size: 18),
                    label: const Text('POST (${NimConfig.userId})'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: _quickPutNimUser,
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('PUT (${NimConfig.userId})'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _patchUser(NimConfig.userId),
                    icon: const Icon(Icons.auto_fix_high, size: 18),
                    label: const Text('PATCH (${NimConfig.userId})'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _deleteUser(NimConfig.userId),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('DELETE (${NimConfig.userId})'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _userSearchController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Cari Detail User berdasarkan ID',
                        hintText: 'Contoh: 1605 atau 1',
                        isDense: true,
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final id = int.tryParse(_userSearchController.text.trim());
                      if (id == null) {
                        _showSnack('Masukkan ID User yang valid', isError: true);
                        return;
                      }
                      _showUserDetail(id);
                    },
                    child: const Text('Detail'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _loadingUsers
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: _users.length,
                  itemBuilder: (context, index) {
                    final user = _users[index];
                    final isNimUser = user.id == NimConfig.userId;
                    return Card(
                      color: isNimUser ? const Color(0xFFE8F5E9) : null,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        onTap: () => _showUserDetail(user.id),
                        leading: CircleAvatar(
                          backgroundColor: isNimUser
                              ? const Color(0xFF2E7D32)
                              : const Color(0xFF1565C0),
                          foregroundColor: Colors.white,
                          child: Text(
                            '${user.id}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                        title: Text(
                          user.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.email),
                            Text(
                              'Kota: ${user.city}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: Wrap(
                          spacing: 2,
                          children: [
                            IconButton(
                              tooltip: 'PUT (Edit Nama & Email)',
                              icon: const Icon(Icons.edit, size: 20),
                              onPressed: () => _putUser(user),
                            ),
                            IconButton(
                              tooltip: 'PATCH (+ Flutter Developer)',
                              icon: const Icon(Icons.auto_fix_high, size: 20),
                              onPressed: () => _patchUser(user.id),
                            ),
                            IconButton(
                              tooltip: 'DELETE User',
                              icon: Icon(
                                Icons.delete,
                                size: 20,
                                color: Colors.red.shade700,
                              ),
                              onPressed: () => _deleteUser(user.id),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildAdminTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Column(
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _fetchAdmins,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF00695C),
                    ),
                    icon: const Icon(Icons.download, size: 18),
                    label: const Text('GET All Admins'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _showAdminDetail(NimConfig.adminId),
                    icon: const Icon(Icons.badge, size: 18),
                    label: const Text('Detail (${NimConfig.adminId})'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _confirmDeleteAdmin(NimConfig.adminId),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                    ),
                    icon: const Icon(Icons.delete_forever, size: 18),
                    label: const Text('DELETE (${NimConfig.adminId})'),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      _adminService.resetDeletedAdmins();
                      _fetchAdmins();
                    },
                    icon: const Icon(Icons.restore, size: 18),
                    label: const Text('Reset'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _adminSearchController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Cari Detail Admin berdasarkan ID',
                        hintText: 'Contoh: 898 atau 1',
                        isDense: true,
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final id =
                          int.tryParse(_adminSearchController.text.trim());
                      if (id == null) {
                        _showSnack(
                          'Masukkan ID Admin yang valid',
                          isError: true,
                        );
                        return;
                      }
                      _showAdminDetail(id);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF00695C),
                    ),
                    child: const Text('Detail'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _loadingAdmins
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: _admins.length,
                  itemBuilder: (context, index) {
                    final admin = _admins[index];
                    final isNimAdmin = admin.id == NimConfig.adminId;
                    return Card(
                      color: isNimAdmin ? const Color(0xFFE0F2F1) : null,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        onTap: () => _showAdminDetail(admin.id),
                        leading: CircleAvatar(
                          backgroundColor: isNimAdmin
                              ? const Color(0xFF00695C)
                              : Colors.teal.shade700,
                          foregroundColor: Colors.white,
                          child: Text(
                            '${admin.id}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                admin.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (isNimAdmin)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF00695C),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'ID NIM',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(admin.email),
                            Text(
                              'Department: ${admin.department}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          tooltip: 'Hapus Admin',
                          icon: Icon(
                            Icons.delete,
                            color: Colors.red.shade700,
                          ),
                          onPressed: () => _confirmDeleteAdmin(admin.id),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
