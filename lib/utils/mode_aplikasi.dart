import 'package:flutter/foundation.dart';

/// Bernilai true saat Firestore belum tersedia sehingga aplikasi berjalan
/// memakai [LayananLokal] (data di browser). Dipakai banner peringatan supaya
/// tidak ada yang mengira data sudah tersimpan di Cloud Firestore.
final ValueNotifier<bool> modeLokalAktif = ValueNotifier<bool>(false);
