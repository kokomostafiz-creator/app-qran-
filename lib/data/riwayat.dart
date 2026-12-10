/// Riwayat (readings) of the Quran. Only Hafs has page data in the app for now.
class Riwaya {
  const Riwaya({required this.nameAr, required this.nameEn, required this.available});

  final String nameAr;
  final String nameEn;
  final bool available;
}

const riwayat = <Riwaya>[
  Riwaya(nameAr: 'حفص عن عاصم', nameEn: 'Hafs an Asim', available: true),
  Riwaya(nameAr: 'ورش عن نافع', nameEn: 'Warsh an Nafi', available: false),
  Riwaya(nameAr: 'قالون عن نافع', nameEn: 'Qalun an Nafi', available: false),
  Riwaya(nameAr: 'الدوري عن أبي عمرو', nameEn: 'Ad-Duri an Abi Amr', available: false),
  Riwaya(nameAr: 'البزي عن ابن كثير', nameEn: 'Al-Bazzi an Ibn Kathir', available: false),
  Riwaya(nameAr: 'قنبل عن ابن كثير', nameEn: 'Qunbul an Ibn Kathir', available: false),
  Riwaya(nameAr: 'شعبة عن عاصم', nameEn: 'Shu\'bah an Asim', available: false),
  Riwaya(nameAr: 'خلف عن حمزة', nameEn: 'Khalaf an Hamzah', available: false),
  Riwaya(nameAr: 'خلاد عن حمزة', nameEn: 'Khallad an Hamzah', available: false),
  Riwaya(nameAr: 'أبو الحارث عن الكسائي', nameEn: 'Abu al-Harith an Al-Kisai', available: false),
  Riwaya(nameAr: 'الدوري عن الكسائي', nameEn: 'Ad-Duri an Al-Kisai', available: false),
  Riwaya(nameAr: 'هشام عن ابن عامر', nameEn: 'Hisham an Ibn Amir', available: false),
  Riwaya(nameAr: 'ابن ذكوان عن ابن عامر', nameEn: 'Ibn Dhakwan an Ibn Amir', available: false),
  Riwaya(nameAr: 'رويس عن يعقوب', nameEn: 'Ruways an Yaqub', available: false),
  Riwaya(nameAr: 'روح عن يعقوب', nameEn: 'Rawh an Yaqub', available: false),
  Riwaya(nameAr: 'إسحاق عن أبي جعفر', nameEn: 'Ishaq an Abi Jafar', available: false),
  Riwaya(nameAr: 'ابن وردان عن أبي جعفر', nameEn: 'Ibn Wardan an Abi Jafar', available: false),
  Riwaya(nameAr: 'ابن جماز عن أبي جعفر', nameEn: 'Ibn Jammaz an Abi Jafar', available: false),
];
