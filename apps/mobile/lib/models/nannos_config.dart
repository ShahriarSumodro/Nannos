import 'package:flutter/material.dart';

/// Mirrors apps/web/src/lib/nannos-config.ts. Keep ids in sync.
class Swatch {
  const Swatch(this.id, this.label, this.hex);
  final String id, label;
  final int hex;
  Color get color => Color(hex);
}

class Opt {
  const Opt(this.id, this.label);
  final String id, label;
}

const bodyColors = [
  Swatch('cream', 'Cream', 0xFFF4EBDD),
  Swatch('coral', 'Coral', 0xFFFF7A59),
  Swatch('mint', 'Mint', 0xFF7FDDB5),
  Swatch('sky', 'Sky', 0xFF8CC8FF),
  Swatch('lilac', 'Lilac', 0xFFC3B1FF),
  Swatch('butter', 'Butter', 0xFFFFD86B),
  Swatch('blush', 'Blush', 0xFFF7B2C8),
  Swatch('charcoal', 'Charcoal', 0xFF3A3644),
];
const fabricColors = [
  Swatch('ink', 'Ink', 0xFF26213A),
  Swatch('tomato', 'Tomato', 0xFFE94B3C),
  Swatch('forest', 'Forest', 0xFF3F7D58),
  Swatch('denim', 'Denim', 0xFF3F6FB5),
  Swatch('mustard', 'Mustard', 0xFFE3A72F),
  Swatch('bubblegum', 'Bubblegum', 0xFFF07BB0),
  Swatch('snow', 'Snow', 0xFFF7F7F2),
  Swatch('grape', 'Grape', 0xFF7A5BD1),
];
const eyeColors = [
  Swatch('cyan', 'Cyan', 0xFF5CF2FF),
  Swatch('amber', 'Amber', 0xFFFFB347),
  Swatch('lime', 'Lime', 0xFFB8FF5C),
  Swatch('pink', 'Pink', 0xFFFF8FD1),
  Swatch('white', 'White', 0xFFF5F7FF),
  Swatch('violet', 'Violet', 0xFFB79CFF),
];
const outfits = [Opt('none', 'No outfit'), Opt('tshirt', 'T-shirt'), Opt('hoodie', 'Hoodie'), Opt('scarf', 'Scarf'), Opt('overalls', 'Overalls')];
const headwear = [
  Opt('none', 'Nothing'), Opt('headband', 'Headband'), Opt('beanie', 'Beanie'), Opt('cap', 'Cap'),
  Opt('headphones', 'Headphones'), Opt('antenna', 'Antenna'), Opt('catears', 'Cat ears'), Opt('sprout', 'Sprout'),
];
const eyeStyles = [Opt('round', 'Round'), Opt('pill', 'Pill'), Opt('pixel', 'Pixel'), Opt('sleepy', 'Sleepy'), Opt('star', 'Star'), Opt('heart', 'Heart')];

T _find<T>(List<T> list, bool Function(T) f, T fallback) {
  for (final x in list) {
    if (f(x)) return x;
  }
  return fallback;
}

class NannosConfig {
  const NannosConfig(this.values);
  final Map<String, String> values;

  static const defaults = NannosConfig({
    'body': 'cream', 'outfit': 'hoodie', 'outfitColor': 'tomato', 'headwear': 'none', 'headwearColor': 'ink',
    'hair': 'tuft', 'hairColor': 'cocoa', 'eyes': 'round', 'eyeColor': 'cyan', 'accessory': 'none', 'accessoryColor': 'mustard',
  });

  factory NannosConfig.fromJson(Map<String, dynamic>? j) {
    if (j == null) return defaults;
    return NannosConfig({...defaults.values, for (final e in j.entries) e.key: '${e.value}'});
  }

  Map<String, String> toJson() => values;
  String get query => Uri(queryParameters: values).query;
  String operator [](String k) => values[k] ?? defaults.values[k]!;

  Color get bodyColor => _find(bodyColors, (s) => s.id == this['body'], bodyColors.first).color;
  Color get eyeColor => _find(eyeColors, (s) => s.id == this['eyeColor'], eyeColors.first).color;
  Color get outfitColor => _find(fabricColors, (s) => s.id == this['outfitColor'], fabricColors.first).color;
  String get eyeStyle => this['eyes'];

  String describe() {
    String l(List<dynamic> list, String id) => _find(list, (dynamic s) => s.id == id, list.first).label as String;
    final parts = <String>[l(bodyColors, this['body'])];
    if (this['outfit'] != 'none') parts.add(l(outfits, this['outfit']));
    if (this['headwear'] != 'none') parts.add(l(headwear, this['headwear']));
    parts.add('${l(eyeStyles, this['eyes'])} eyes');
    return parts.join(' · ');
  }
}
