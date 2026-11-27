/// Konfigurasi angka berdasarkan NIM mahasiswa.
///
/// NIM: 20240801160
/// Tiga digit terakhir: 160 -> angka tengah (6) digeser ke belakang -> 106
/// Nilai N  = 106
/// ID User  = 1499 + N = 1605
/// ID Admin = 792 + N  = 898
class NimConfig {
  static const String nim = '20240801160';
  static const int nValue = 106;
  static const int userId = 1499 + nValue; // 1605
  static const int adminId = 792 + nValue; // 898
}
