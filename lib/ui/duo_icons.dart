// ডুয়োটোন গোল আইকন — প্রতিটার নিজের রঙের নরম গ্রেডিয়েন্ট বৃত্ত, ওপরে হালকা আলো, নিচে নরম ছায়া;
// ভেতরের ছবি ওই রঙেরই গাঢ় শেডে (দুই টোন: গাঢ় + হালকা)।
// ব্যবহার: DuoCircleIcon('age', size: 62)  — বয়স গণনা (জলপাই), দিন গণনা (গোলাপি),
//          ডিউটি (ইন্ডিগো), কাউন্টডাউন (রুপালি), সেটিংস (স্যালমন)।
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class _Duo {
  final String c1, c2, dark; // হালকা, মাঝারি, গাঢ় শেড
  final String glyph; // ৪৮×৪৮ গ্রিডে ছবি; D = গাঢ় রঙ
  const _Duo(this.c1, this.c2, this.dark, this.glyph);
}

// ছবির ভেতরে "D" নামে গাঢ় রঙ বসে ({D})। দ্বিতীয় টোন = একই রঙ কম অপাসিটিতে।
const Map<String, _Duo> _duo = {
  // বয়স গণনা — জলপাই (Olive): জন্মদিনের কেক
  'age': _Duo('#DCE58F', '#AFBC47', '#4A5410', r'''
<rect x="23" y="13.2" width="2.4" height="6" rx="1.2" fill="{D}"/>
<path d="M24.2 8c1.7 1.9 1.7 3.5 0 4.5-1.7-1-1.7-2.6 0-4.5z" fill="{D}"/>
<rect x="12" y="27" width="24" height="9.5" rx="3.6" fill="{D}" fill-opacity=".38"/>
<rect x="15" y="19.6" width="18" height="7.6" rx="3.2" fill="{D}"/>
<path d="M15 31.2c2 2 4 2 6 0s4-2 6 0 4 2 6 0 3-1.4 3-1.4" fill="none" stroke="#fff" stroke-opacity=".55" stroke-width="1.6" stroke-linecap="round"/>
'''),
  // ডিউটি — ইন্ডিগো (Indigo): সেফটি হেলমেট
  'duty': _Duo('#A9B1F7', '#5F6FD0', '#1C2270', r'''
<path d="M12.5 31a11.5 11.5 0 0 1 23 0z" fill="{D}"/>
<rect x="9.5" y="30.4" width="29" height="4.4" rx="2.2" fill="{D}" fill-opacity=".42"/>
<rect x="22.1" y="16.6" width="3.8" height="9.4" rx="1.9" fill="#fff" fill-opacity=".55"/>
<path d="M16.2 26.4a8 8 0 0 1 3.6-6" fill="none" stroke="#fff" stroke-opacity=".5" stroke-width="1.7" stroke-linecap="round"/>
'''),
  // কাউন্টডাউন — রুপালি (Silver): বালুঘড়ি
  'countdown': _Duo('#F4F6F9', '#B4BCC8', '#434C5A', r'''
<rect x="14" y="10.8" width="20" height="3.6" rx="1.8" fill="{D}"/>
<rect x="14" y="33.6" width="20" height="3.6" rx="1.8" fill="{D}"/>
<path d="M16.5 14.4h15v4.4c0 3.6-3.6 5.4-6 7.2 2.4 1.8 6 3.6 6 7.2v.4h-15v-.4c0-3.6 3.6-5.4 6-7.2-2.4-1.8-6-3.6-6-7.2z" fill="{D}" fill-opacity=".38"/>
<path d="M19.6 15.6h8.8c0 2.2-2.2 3.4-4.4 4.8-2.2-1.4-4.4-2.6-4.4-4.8z" fill="{D}"/>
<path d="M18.6 33.2h10.8c0-2.8-2.6-4.2-5.4-6-2.8 1.8-5.4 3.2-5.4 6z" fill="{D}"/>
'''),
  // সেটিংস — স্যালমন (Salmon): গিয়ার
  'settings': _Duo('#FFCDBE', '#F78F7A', '#8A2D1F', r'''
<g fill="{D}">
<rect x="22.1" y="9.6" width="3.8" height="7" rx="1.5"/>
<rect x="22.1" y="9.6" width="3.8" height="7" rx="1.5" transform="rotate(45 24 24)"/>
<rect x="22.1" y="9.6" width="3.8" height="7" rx="1.5" transform="rotate(90 24 24)"/>
<rect x="22.1" y="9.6" width="3.8" height="7" rx="1.5" transform="rotate(135 24 24)"/>
<rect x="22.1" y="9.6" width="3.8" height="7" rx="1.5" transform="rotate(180 24 24)"/>
<rect x="22.1" y="9.6" width="3.8" height="7" rx="1.5" transform="rotate(225 24 24)"/>
<rect x="22.1" y="9.6" width="3.8" height="7" rx="1.5" transform="rotate(270 24 24)"/>
<rect x="22.1" y="9.6" width="3.8" height="7" rx="1.5" transform="rotate(315 24 24)"/>
</g>
<circle cx="24" cy="24" r="7.4" fill="none" stroke="{D}" stroke-width="4.6"/>
<circle cx="24" cy="24" r="2.8" fill="{D}" fill-opacity=".4"/>
'''),
};

/// নরম গ্রেডিয়েন্ট বৃত্ত + আলো + ছায়া (৪৮×৪৮ গ্রিড) — ছবির নিচের স্তর
String _circleBase(String c1, String c2) => '<defs>'
    '<linearGradient id="g" x1="0" y1="0" x2="0.35" y2="1"><stop offset="0" stop-color="$c1"/><stop offset="1" stop-color="$c2"/></linearGradient>'
    '<radialGradient id="h" cx="0.3" cy="0.18" r="0.75"><stop offset="0" stop-color="#fff" stop-opacity=".55"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>'
    '</defs>'
    '<circle cx="24" cy="26.4" r="21" fill="$c2" opacity=".16"/>'
    '<circle cx="24" cy="25.2" r="21" fill="$c2" opacity=".26"/>'
    '<circle cx="24" cy="24" r="21" fill="url(#g)"/>'
    '<circle cx="24" cy="24" r="21" fill="url(#h)"/>'
    '<circle cx="24" cy="24" r="20.6" fill="none" stroke="#fff" stroke-opacity=".4" stroke-width=".8"/>';

class DuoCircleIcon extends StatelessWidget {
  final String name;
  final double size;
  const DuoCircleIcon(this.name, {super.key, this.size = 52});

  static bool has(String name) => _duo.containsKey(name);

  @override
  Widget build(BuildContext context) {
    final d = _duo[name];
    if (d == null) return SizedBox(width: size, height: size);
    final svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">'
        '${_circleBase(d.c1, d.c2)}${d.glyph.replaceAll('{D}', d.dark)}</svg>';
    return SizedBox(width: size, height: size, child: SvgPicture.string(svg, width: size, height: size));
  }
}
