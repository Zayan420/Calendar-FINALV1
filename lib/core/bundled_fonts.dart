/// অ্যাপের ভেতরে বাঁধা ফন্ট (ফাইল assets/fonts/-এ, pubspec.yaml-এর fonts অংশে ঘোষিত) — ইন্টারনেট লাগে না।
/// নাম বদলালে pubspec.yaml-এর `family:` নামও একই রাখতে হবে।
const bundledBnFonts = <String>[
  'Kalpurush',
  'SolaimanLipi',
  'Siyam Rupali',
  'Akaash',
  'Adorsho Lipi',
  'BenSen',
  'Ekushey Lohit',
];
const bundledArFonts = <String>['Al Qalam Quranic'];
const bundledFonts = <String>{...bundledBnFonts, ...bundledArFonts};
