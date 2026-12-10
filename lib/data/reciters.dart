/// Available reciters. Audio comes from EveryAyah (per-verse files). Their license is not confirmed yet.
class Reciter {
  const Reciter(
      {required this.id,
      required this.folder,
      required this.nameAr,
      required this.nameEn});

  final String id;
  final String folder;
  final String nameAr;
  final String nameEn;

  String localizedName(bool english) => english ? nameEn : nameAr;

  String ayahUrl(int surah, int ayah) {
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    // Use the canonical www host to avoid redirect/certificate issues in
    // Android media players and on some Huawei network stacks.
    return 'https://www.everyayah.com/data/$folder/$s$a.mp3';
  }
}

const reciters = <Reciter>[
  Reciter(
    id: 'minshawi_mujawwad',
    folder: 'Minshawy_Mujawwad_192kbps',
    nameAr: 'المنشاوي مجود',
    nameEn: 'Minshawi Mujawwad',
  ),
  Reciter(
      id: 'alafasy',
      folder: 'Alafasy_128kbps',
      nameAr: 'مشاري العفاسي',
      nameEn: 'Mishary Alafasy'),
  Reciter(
      id: 'husary',
      folder: 'Husary_128kbps',
      nameAr: 'محمود خليل الحصري',
      nameEn: 'Mahmoud Khalil Al-Husary'),
  Reciter(
      id: 'abdul_basit',
      folder: 'Abdul_Basit_Murattal_192kbps',
      nameAr: 'عبد الباسط عبد الصمد (مرتل)',
      nameEn: 'Abdul Basit (Murattal)'),
  Reciter(
      id: 'sudais',
      folder: 'Abdurrahmaan_As-Sudais_192kbps',
      nameAr: 'عبد الرحمن السديس',
      nameEn: 'Abdurrahman As-Sudais'),
  Reciter(
      id: 'maher',
      folder: 'MaherAlMuaiqly128kbps',
      nameAr: 'ماهر المعيقلي',
      nameEn: 'Maher Al-Muaiqly'),
  Reciter(
      id: 'hudhaify',
      folder: 'Hudhaify_128kbps',
      nameAr: 'علي الحذيفي',
      nameEn: 'Ali Al-Hudhaify'),
  Reciter(
      id: 'fares_abbad',
      folder: 'Fares_Abbad_64kbps',
      nameAr: 'فارس عباد',
      nameEn: 'Fares Abbad'),
  Reciter(
      id: 'nasser_alqatami',
      folder: 'Nasser_Alqatami_128kbps',
      nameAr: 'ناصر القطامي',
      nameEn: 'Nasser Al-Qatami'),
  Reciter(
      id: 'ahmed_alajamy',
      folder: 'ahmed_ibn_ali_al_ajamy_128kbps',
      nameAr: 'أحمد العجمي',
      nameEn: 'Ahmed Al-Ajamy'),
  Reciter(
    id: 'minshawi',
    folder: 'Minshawy_Murattal_128kbps',
    nameAr: 'محمد صديق المنشاوي',
    nameEn: 'Mohamed Siddiq El-Minshawi',
  ),
];

Reciter reciterById(String id) =>
    reciters.firstWhere((r) => r.id == id, orElse: () => reciters.first);
