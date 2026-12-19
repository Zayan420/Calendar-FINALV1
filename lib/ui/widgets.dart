import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:flutter/material.dart';

Future<int> pickColor(BuildContext c, int initial) async {
  final r = await showColorPickerDialog(
    c,
    Color(initial),
    title: const Text('রঙ বাছাই করুন'),
    showColorCode: true,
    pickersEnabled: const <ColorPickerType, bool>{
      ColorPickerType.both: false,
      ColorPickerType.primary: true,
      ColorPickerType.accent: true,
      ColorPickerType.wheel: true,
    },
  );
  return r.toARGB32();
}

class ColorDot extends StatelessWidget {
  final int color;
  final double size;
  const ColorDot(this.color, {super.key, this.size = 14});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: Color(color), shape: BoxShape.circle),
      );
}

/// রঙিন অ্যাকসেন্ট প্যালেট — আইকন/শিরোনামে নির্দিষ্ট সংখ্যা থেকে সব সময় একই রং বসে (ডার্ক/লাইট দুটোতেই পড়া যায়)
const accentPalette = <Color>[
  Color(0xFF1E88E5), // নীল
  Color(0xFF8E24AA), // বেগুনি
  Color(0xFFE53935), // লাল
  Color(0xFFFB8C00), // কমলা
  Color(0xFF43A047), // সবুজ
  Color(0xFF00ACC1), // টিল
  Color(0xFFD81B60), // গোলাপি
  Color(0xFF5E35B1), // ইন্ডিগো
  Color(0xFFF4B400), // হলুদ
  Color(0xFF6D4C41), // বাদামি
];
Color accentFor(int n) => accentPalette[n.abs() % accentPalette.length];
Color accentForText(String s) => accentFor(s.codeUnits.fold(7, (a, c) => a * 31 + c));

/// রঙিন গোল-কোণা পটভূমিতে আইকন (সেটিংস ইত্যাদির তালিকায়)
class ColorIcon extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final double size;
  const ColorIcon(this.icon, {super.key, this.color, this.size = 38});
  @override
  Widget build(BuildContext context) {
    final c = color ?? accentFor(icon.codePoint);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.withAlpha(235), Color.lerp(c, Colors.black, 0.22)!.withAlpha(235)],
        ),
        boxShadow: [BoxShadow(color: c.withAlpha(60), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: Colors.white, size: size * 0.56),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = accentForText(text);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 18,
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(color: c, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

void snack(BuildContext c, String msg) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(msg)));

/// সাল লম্বালম্বি (বাম পাশে): ২ ০ ২ ৬
class VerticalYear extends StatelessWidget {
  final String text;
  final double size;
  const VerticalYear(this.text, {super.key, this.size = 40});
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.primary;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final ch in text.split(''))
          Text(ch,
              style: TextStyle(
                  fontSize: size, height: 1.05, fontWeight: FontWeight.w800, color: c.withAlpha(190))),
      ],
    );
  }
}
