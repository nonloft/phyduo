import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const PhysicsDuoApp());
}

// ─── ВЕРСИЯ ПРИЛОЖЕНИЯ ───────────────────────────────────────────────────────
const String kAppVersion = '1.3.0';

// ─── ТЕМА DUOLINGO: СВЕТЛАЯ И ТЁМНАЯ ─────────────────────────────────────────
final ValueNotifier<bool> isDarkModeNotifier = ValueNotifier<bool>(true);

class AppTheme {
  final bool isDark;
  const AppTheme(this.isDark);

  Color get bg => isDark ? const Color(0xFF131F24) : Colors.white;
  Color get surface => isDark ? const Color(0xFF18252D) : Colors.white;
  Color get cardBg => isDark ? const Color(0xFF1D2C34) : const Color(0xFFF7F7F7);
  Color get border => isDark ? const Color(0xFF2C3E47) : const Color(0xFFE5E5E5);
  Color get textPrimary => isDark ? Colors.white : const Color(0xFF4B4B4B);
  Color get textSecondary => isDark ? const Color(0xFF9EABB2) : const Color(0xFF666666);
  Color get textMuted => isDark ? const Color(0xFF6B7E88) : const Color(0xFFAFAFAF);

  Color get greenLight => isDark ? const Color(0xFF1B381A) : const Color(0xFFD7FFB8);
  Color get greenText => isDark ? const Color(0xFF7AE024) : const Color(0xFF46A302);

  Color get blueLight => isDark ? const Color(0xFF153346) : const Color(0xFFDDF4FF);
  Color get blueText => isDark ? const Color(0xFF48C6FF) : const Color(0xFF1899D6);

  Color get orangeLight => isDark ? const Color(0xFF3B2810) : const Color(0xFFFFF3E0);
  Color get orangeText => isDark ? const Color(0xFFFFB347) : const Color(0xFFFF9600);

  Color get purpleLight => isDark ? const Color(0xFF321945) : const Color(0xFFF3E5F5);
  Color get purpleText => isDark ? const Color(0xFFDE99FF) : const Color(0xFFA559D8);

  Color get redLight => isDark ? const Color(0xFF3D1619) : const Color(0xFFFFDFE0);
  Color get redText => isDark ? const Color(0xFFFF6B6B) : const Color(0xFFD33636);

  Color get chipBg => isDark ? const Color(0xFF20323B) : Colors.white;
  Color get chipBorder => isDark ? const Color(0xFF334A56) : const Color(0xFFE5E5E5);
  Color get chipShadow => isDark ? const Color(0xFF10191D) : const Color(0xFFD6D6D6);
}

// ─── ЦВЕТОВАЯ ПАЛИТРА АКЦЕНТОВ DUOLINGO ──────────────────────────────────────
const kGreen = Color(0xFF58CC02);
const kGreenDark = Color(0xFF46A302);

const kBlue = Color(0xFF1CB0F6);
const kBlueDark = Color(0xFF1899D6);

const kRed = Color(0xFFFF4B4B);
const kRedDark = Color(0xFFD33636);

const kOrange = Color(0xFFFF9600);
const kPurple = Color(0xFFCE82FF);
const kPurpleDark = Color(0xFFA559D8);

const kGray = Color(0xFFAFAFAF);

// ─── МАТЕМАТИЧЕСКИЕ ВИДЖЕТЫ ──────────────────────────────────────────────────

/// Настоящая вертикальная двухэтажная дробь с горизонтальной чертой
class Frac extends StatelessWidget {
  final Widget num;
  final Widget den;
  final Color color;
  final double scale;

  const Frac({super.key, required this.num, required this.den, this.color = Colors.white, this.scale = 1.0});

  @override
  Widget build(BuildContext context) {
    return IntrinsicWidth(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            child: num,
          ),
          Container(
            height: 2,
            color: color,
            margin: const EdgeInsets.symmetric(vertical: 2),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            child: den,
          ),
        ],
      ),
    );
  }
}

/// Нижний индекс (subscript)
class Sub extends StatelessWidget {
  final String base;
  final String sub;
  final double size;
  final Color color;

  const Sub(this.base, this.sub, {super.key, this.size = 20, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(base, style: TextStyle(fontSize: size, fontWeight: FontWeight.w900, color: color, fontFamily: 'monospace')),
        Transform.translate(
          offset: Offset(0, size * 0.18),
          child: Text(sub, style: TextStyle(fontSize: size * 0.65, fontWeight: FontWeight.w900, color: color, fontFamily: 'monospace')),
        ),
      ],
    );
  }
}

/// Базовый текст символа/переменной
class Fmt extends StatelessWidget {
  final String text;
  final double size;
  final Color color;

  const Fmt(this.text, {super.key, this.size = 20, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w900,
        color: color,
        fontFamily: 'monospace',
      ),
    );
  }
}

/// Умный рендер математического текста с разбором индексов
Widget _renderMathSegment(String text, double size, Color color) {
  if (text == 'l₀') return Sub('l', '0', size: size, color: color);
  if (text == 'V₀') return Sub('V', '0', size: size, color: color);
  if (text == 'ρабс') return Sub('ρ', 'абс', size: size, color: color);
  if (text == 'ρн') return Sub('ρ', 'н', size: size, color: color);
  if (text == 'pн') return Sub('p', 'н', size: size, color: color);
  if (text == 'F_A') return Sub('F', 'A', size: size, color: color);

  if (text.contains('l₀')) {
    final parts = text.split('l₀');
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (parts[0].isNotEmpty) Fmt(parts[0], size: size, color: color),
        Sub('l', '0', size: size, color: color),
        if (parts.length > 1 && parts[1].isNotEmpty) Fmt(parts[1], size: size, color: color),
      ],
    );
  }
  if (text.contains('V₀')) {
    final parts = text.split('V₀');
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (parts[0].isNotEmpty) Fmt(parts[0], size: size, color: color),
        Sub('V', '0', size: size, color: color),
        if (parts.length > 1 && parts[1].isNotEmpty) Fmt(parts[1], size: size, color: color),
      ],
    );
  }
  if (text.contains('ρабс')) {
    final parts = text.split('ρабс');
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (parts[0].isNotEmpty) Fmt(parts[0], size: size, color: color),
        Sub('ρ', 'абс', size: size, color: color),
        if (parts.length > 1 && parts[1].isNotEmpty) Fmt(parts[1], size: size, color: color),
      ],
    );
  }
  if (text.contains('ρн')) {
    final parts = text.split('ρн');
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (parts[0].isNotEmpty) Fmt(parts[0], size: size, color: color),
        Sub('ρ', 'н', size: size, color: color),
        if (parts.length > 1 && parts[1].isNotEmpty) Fmt(parts[1], size: size, color: color),
      ],
    );
  }
  if (text.contains('pн')) {
    final parts = text.split('pн');
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (parts[0].isNotEmpty) Fmt(parts[0], size: size, color: color),
        Sub('p', 'н', size: size, color: color),
        if (parts.length > 1 && parts[1].isNotEmpty) Fmt(parts[1], size: size, color: color),
      ],
    );
  }

  return Fmt(text, size: size, color: color);
}

// ─── ШАБЛОНЫ ДЛЯ КОНСТРУКТОРА С ДРОБЯМИ ──────────────────────────────────────
enum TemplateType {
  fraction, // Числитель / Знаменатель
  product2, // Слот1 · Слот2
  product3, // Слот1 · Слот2 · Слот3
  expansion, // Слот1 · (1 + Слот2 · Δt)
}

class FormulaTemplate {
  final TemplateType type;
  final String prefix;
  final String? suffix;
  final List<String> correctSlots;
  final List<String> slotLabels;
  final List<String> pool;

  const FormulaTemplate({
    required this.type,
    required this.prefix,
    this.suffix,
    required this.correctSlots,
    required this.slotLabels,
    required this.pool,
  });
}

// ─── МОДЕЛЬ ФОРМУЛЫ ──────────────────────────────────────────────────────────
class FormulaItem {
  final int id;
  final String title;
  final String cat;
  final String vars;
  final String definition;
  final List<String> defTokens;
  final List<String> defDistractors;
  final Widget Function(double size, Color color) render;
  final FormulaTemplate template;

  const FormulaItem({
    required this.id,
    required this.title,
    required this.cat,
    required this.vars,
    required this.definition,
    required this.defTokens,
    required this.defDistractors,
    required this.render,
    required this.template,
  });
}

// ─── 16 ФОРМУЛ С РЕАЛЬНЫМИ ШАБЛОНАМИ ДРОБЕЙ ──────────────────────────────────
final List<FormulaItem> kFormulas = [
  // 1
  FormulaItem(
    id: 1,
    title: 'Гидростатическое давление',
    cat: 'Гидростатика',
    vars: 'p (давление, Па), ρ (плотность, кг/м³), g (9.8 м/с²), h (глубина, м)',
    definition: 'Давление столба жидкости на дно или стенки сосуда',
    defTokens: ['Давление', 'столба', 'жидкости', 'на', 'дно', 'или', 'стенки', 'сосуда'],
    defDistractors: ['газа', 'поршня', 'ускорение'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [Fmt('p', size: s, color: c), Fmt(' = ', size: s, color: c), Fmt('ρ · g · h', size: s, color: c)],
    ),
    template: const FormulaTemplate(
      type: TemplateType.product3,
      prefix: 'p = ',
      slotLabels: ['Плотность ρ', 'Ускорение g', 'Высота h'],
      correctSlots: ['ρ', 'g', 'h'],
      pool: ['ρ', 'g', 'h', 'm', 'V', 'S'],
    ),
  ),
  // 2
  FormulaItem(
    id: 2,
    title: 'Поверхностное натяжение (основная)',
    cat: 'Пов. натяжение',
    vars: 'σ (Н/м или Дж/м²), A (работа, Дж), ΔS (площадь, м²), F (сила, Н), l (длина, м)',
    definition: 'Отношение работы по созданию поверхности к её площади',
    defTokens: ['Отношение', 'работы', 'по', 'созданию', 'поверхности', 'к', 'её', 'площади'],
    defDistractors: ['объёму', 'времени', 'температуре'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Fmt('σ = ', size: s, color: c),
        Frac(num: Fmt('A', size: s * 0.8, color: c), den: Fmt('ΔS', size: s * 0.8, color: c), color: c),
        Fmt(' = ', size: s, color: c),
        Frac(num: Fmt('F', size: s * 0.8, color: c), den: Fmt('l', size: s * 0.8, color: c), color: c),
      ],
    ),
    template: const FormulaTemplate(
      type: TemplateType.fraction,
      prefix: 'σ = ',
      slotLabels: ['Числитель (Работа A)', 'Знаменатель (Площадь ΔS)'],
      correctSlots: ['A', 'ΔS'],
      pool: ['A', 'ΔS', 'F', 'l', 'm', 'V'],
    ),
  ),
  // 3
  FormulaItem(
    id: 3,
    title: 'Поверхностное натяжение (отрыв капель)',
    cat: 'Пов. натяжение',
    vars: 'm (масса капель, кг), g (9.8 м/с²), n (число капель), d (диаметр, м)',
    definition: 'Поверхностное натяжение по методу отрыва капель',
    defTokens: ['Поверхностное', 'натяжение', 'по', 'методу', 'отрыва', 'капель'],
    defDistractors: ['кипения', 'сжатия', 'кристаллизации'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Fmt('σ = ', size: s, color: c),
        Frac(
          num: Fmt('m · g', size: s * 0.75, color: c),
          den: Fmt('n · 0,9 · π · d', size: s * 0.75, color: c),
          color: c,
        ),
      ],
    ),
    template: const FormulaTemplate(
      type: TemplateType.fraction,
      prefix: 'σ = ',
      slotLabels: ['Числитель (сила тяжести капель)', 'Знаменатель (периметр отрыва)'],
      correctSlots: ['m · g', 'n · 0,9 · π · d'],
      pool: ['m · g', 'n · 0,9 · π · d', 'ρ · g · h', '2 · R', 'F · l'],
    ),
  ),
  // 4
  FormulaItem(
    id: 4,
    title: 'Поверхностное натяжение (капилляры)',
    cat: 'Пов. натяжение',
    vars: 'ρ (плотность, кг/м³), h (высота поднятия, м), R (радиус капилляра, м)',
    definition: 'Поверхностное натяжение при подъёме жидкости в капилляре',
    defTokens: ['Поверхностное', 'натяжение', 'при', 'подъёме', 'жидкости', 'в', 'капилляре'],
    defDistractors: ['опускании', 'газе', 'сосоуде'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Fmt('σ = ', size: s, color: c),
        Frac(
          num: Fmt('ρ · g · h · R', size: s * 0.75, color: c),
          den: Fmt('2', size: s * 0.75, color: c),
          color: c,
        ),
      ],
    ),
    template: const FormulaTemplate(
      type: TemplateType.fraction,
      prefix: 'σ = ',
      slotLabels: ['Числитель (ρ · g · h · R)', 'Знаменатель'],
      correctSlots: ['ρ · g · h · R', '2'],
      pool: ['ρ · g · h · R', '2', 'm · g', 'd', 'π'],
    ),
  ),
  // 5
  FormulaItem(
    id: 5,
    title: 'Коэффициент линейного расширения',
    cat: 'Тепловое расш.',
    vars: 'α (К⁻¹), Δl (удлинение, м), l₀ (нач. длина, м), Δt (разница темп., °C)',
    definition: 'Относительное удлинение стержня при нагревании на один градус',
    defTokens: ['Относительное', 'удлинение', 'стержня', 'при', 'нагревании', 'на', 'один', 'градус'],
    defDistractors: ['объём', 'массы', 'сжатии'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Fmt('α = ', size: s, color: c),
        Frac(
          num: Fmt('Δl', size: s * 0.8, color: c),
          den: Row(mainAxisSize: MainAxisSize.min, children: [Sub('l', '0', size: s * 0.8, color: c), Fmt(' · Δt', size: s * 0.8, color: c)]),
          color: c,
        ),
      ],
    ),
    template: const FormulaTemplate(
      type: TemplateType.fraction,
      prefix: 'α = ',
      slotLabels: ['Числитель (удлинение Δl)', 'Знаменатель (l₀ · Δt)'],
      correctSlots: ['Δl', 'l₀ · Δt'],
      pool: ['Δl', 'l₀ · Δt', 'ΔV', 'V₀ · Δt', '3 · α'],
    ),
  ),
  // 6
  FormulaItem(
    id: 6,
    title: 'Длина тела при заданной температуре',
    cat: 'Тепловое расш.',
    vars: 'l (конечная длина, м), l₀ (нач. длина, м), α (коэф. линейного расш.), Δt (°C)',
    definition: 'Длина твёрдого тела с учётом линейного теплового расширения',
    defTokens: ['Длина', 'твёрдого', 'тела', 'с', 'учётом', 'линейного', 'теплового', 'расширения'],
    defDistractors: ['объёма', 'массы', 'давления'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Fmt('l = ', size: s, color: c),
        Sub('l', '0', size: s, color: c),
        Fmt(' · (1 + α · Δt)', size: s, color: c),
      ],
    ),
    template: const FormulaTemplate(
      type: TemplateType.expansion,
      prefix: 'l = ',
      slotLabels: ['Начальная длина', 'Коэффициент расширения'],
      correctSlots: ['l₀', 'α'],
      pool: ['l₀', 'α', 'V₀', 'β', 'm'],
    ),
  ),
  // 7
  FormulaItem(
    id: 7,
    title: 'Коэффициент объёмного расширения',
    cat: 'Тепловое расш.',
    vars: 'β (К⁻¹), ΔV (изм. объема, м³), V₀ (нач. объем, м³), Δt (°C)',
    definition: 'Относительное изменение объёма тела при изменении температуры',
    defTokens: ['Относительное', 'изменение', 'объёма', 'тела', 'при', 'изменении', 'температуры'],
    defDistractors: ['длины', 'площади', 'давления'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Fmt('β = ', size: s, color: c),
        Frac(
          num: Fmt('ΔV', size: s * 0.8, color: c),
          den: Row(mainAxisSize: MainAxisSize.min, children: [Sub('V', '0', size: s * 0.8, color: c), Fmt(' · Δt', size: s * 0.8, color: c)]),
          color: c,
        ),
      ],
    ),
    template: const FormulaTemplate(
      type: TemplateType.fraction,
      prefix: 'β = ',
      slotLabels: ['Числитель (изменение объёма ΔV)', 'Знаменатель (V₀ · Δt)'],
      correctSlots: ['ΔV', 'V₀ · Δt'],
      pool: ['ΔV', 'V₀ · Δt', 'Δl', 'l₀ · Δt', 'α'],
    ),
  ),
  // 8
  FormulaItem(
    id: 8,
    title: 'Объём тела при заданной температуре',
    cat: 'Тепловое расш.',
    vars: 'V (конечный объем, м³), V₀ (нач. объем, м³), β (коэф. объемного расш.), Δt (°C)',
    definition: 'Объём тела с учётом температурного объёмного расширения',
    defTokens: ['Объём', 'тела', 'с', 'учётом', 'температурного', 'объёмного', 'расширения'],
    defDistractors: ['длина', 'плотность', 'скорость'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Fmt('V = ', size: s, color: c),
        Sub('V', '0', size: s, color: c),
        Fmt(' · (1 + β · Δt)', size: s, color: c),
      ],
    ),
    template: const FormulaTemplate(
      type: TemplateType.expansion,
      prefix: 'V = ',
      slotLabels: ['Начальный объём', 'Коэффициент расширения'],
      correctSlots: ['V₀', 'β'],
      pool: ['V₀', 'β', 'l₀', 'α', '3'],
    ),
  ),
  // 9
  FormulaItem(
    id: 9,
    title: 'Связь коэффициентов линейного и объёмного расширения',
    cat: 'Тепловое расш.',
    vars: 'β (коэф. объемного расширения), α (коэф. линейного расширения)',
    definition: 'Коэффициент объёмного расширения равен утроенному линейному',
    defTokens: ['Коэффициент', 'объёмного', 'расширения', 'равен', 'утроенному', 'линейному'],
    defDistractors: ['удвоенному', 'половине', 'квадрату'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [Fmt('β = 3 · α', size: s, color: c)],
    ),
    template: const FormulaTemplate(
      type: TemplateType.product2,
      prefix: 'β = ',
      slotLabels: ['Множитель', 'Коэффициент α'],
      correctSlots: ['3', 'α'],
      pool: ['3', 'α', '2', '4', 'l₀'],
    ),
  ),
  // 10
  FormulaItem(
    id: 10,
    title: 'Теплота плавления и кристаллизации',
    cat: 'Фазовые переходы',
    vars: 'Q (количество теплоты, Дж), m (масса, кг), λ (уд. теплота плавления, Дж/кг)',
    definition: 'Количество теплоты для плавления кристаллического тела массы m',
    defTokens: ['Количество', 'теплоты', 'для', 'плавления', 'кристаллического', 'тела', 'массы', 'm'],
    defDistractors: ['парообразования', 'нагревания', 'охлаждения'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [Fmt('Q = m · λ', size: s, color: c)],
    ),
    template: const FormulaTemplate(
      type: TemplateType.product2,
      prefix: 'Q = ',
      slotLabels: ['Масса тела m', 'Удельная теплота плавления λ'],
      correctSlots: ['m', 'λ'],
      pool: ['m', 'λ', 'r', 'c', 'Δt'],
    ),
  ),
  // 11
  FormulaItem(
    id: 11,
    title: 'Механическое напряжение',
    cat: 'Деформация',
    vars: 'σ (напряжение, Па), F (сила упругости, Н), S (площадь сечения, м²)',
    definition: 'Отношение модуля упругой силы к площади поперечного сечения',
    defTokens: ['Отношение', 'модуля', 'упругой', 'силы', 'к', 'площади', 'поперечного', 'сечения'],
    defDistractors: ['длине', 'объёму', 'массе'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Fmt('σ = ', size: s, color: c),
        Frac(num: Fmt('F', size: s * 0.8, color: c), den: Fmt('S', size: s * 0.8, color: c), color: c),
      ],
    ),
    template: const FormulaTemplate(
      type: TemplateType.fraction,
      prefix: 'σ = ',
      slotLabels: ['Числитель (Сила упругости F)', 'Знаменатель (Площадь сечения S)'],
      correctSlots: ['F', 'S'],
      pool: ['F', 'S', 'l', 'E', 'Δl'],
    ),
  ),
  // 12
  FormulaItem(
    id: 12,
    title: 'Закон Гука (через модуль Юнга)',
    cat: 'Деформация',
    vars: 'σ (напряжение, Па), E (модуль Юнга, Па), Δl (удлинение, м), l (нач. длина, м)',
    definition: 'Механическое напряжение прямо пропорционально относительному удлинению',
    defTokens: ['Механическое', 'напряжение', 'прямо', 'пропорционально', 'относительному', 'удлинению'],
    defDistractors: ['обратно', 'квадратично', 'силе'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Fmt('σ = ', size: s, color: c),
        Frac(num: Fmt('E · Δl', size: s * 0.8, color: c), den: Fmt('l', size: s * 0.8, color: c), color: c),
      ],
    ),
    template: const FormulaTemplate(
      type: TemplateType.fraction,
      prefix: 'σ = ',
      slotLabels: ['Числитель (E · Δl)', 'Знаменатель (Длина l)'],
      correctSlots: ['E · Δl', 'l'],
      pool: ['E · Δl', 'l', 'F', 'S', 'l₀'],
    ),
  ),
  // 13
  FormulaItem(
    id: 13,
    title: 'Теплота парообразования (конденсации)',
    cat: 'Фазовые переходы',
    vars: 'Q (теплота, Дж), m (масса пара, кг), r (уд. теплота парообразования, Дж/кг)',
    definition: 'Количество теплоты для парообразования жидкости массы m',
    defTokens: ['Количество', 'теплоты', 'для', 'парообразования', 'жидкости', 'массы', 'm'],
    defDistractors: ['плавления', 'сгорания', 'кристаллизации'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [Fmt('Q = m · r', size: s, color: c)],
    ),
    template: const FormulaTemplate(
      type: TemplateType.product2,
      prefix: 'Q = ',
      slotLabels: ['Масса пара m', 'Удельная теплота парообразования r'],
      correctSlots: ['m', 'r'],
      pool: ['m', 'r', 'λ', 'c', 'Δt'],
    ),
  ),
  // 14
  FormulaItem(
    id: 14,
    title: 'Плотность вещества',
    cat: 'Основные величины',
    vars: 'ρ (плотность, кг/м³), m (масса тела, кг), V (объем тела, м³)',
    definition: 'Плотность вещества равна отношению массы тела к его объёму',
    defTokens: ['Плотность', 'вещества', 'равна', 'отношению', 'массы', 'тела', 'к', 'его', 'объёму'],
    defDistractors: ['площади', 'длине', 'температуре'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Fmt('ρ = ', size: s, color: c),
        Frac(num: Fmt('m', size: s * 0.8, color: c), den: Fmt('V', size: s * 0.8, color: c), color: c),
      ],
    ),
    template: const FormulaTemplate(
      type: TemplateType.fraction,
      prefix: 'ρ = ',
      slotLabels: ['Числитель (Масса m)', 'Знаменатель (Объём V)'],
      correctSlots: ['m', 'V'],
      pool: ['m', 'V', 'S', 'g', 'p'],
    ),
  ),
  // 15
  FormulaItem(
    id: 15,
    title: 'Относительная влажность (через плотность)',
    cat: 'Влажность воздуха',
    vars: 'B (влажность, %), ρ_абс (абс. плотность), ρ_н (плотность насыщ. пара)',
    definition: 'Отношение абсолютной влажности к плотности насыщенного водяного пара',
    defTokens: ['Отношение', 'абсолютной', 'влажности', 'к', 'плотности', 'насыщенного', 'водяного', 'пара'],
    defDistractors: ['сухого', 'давления', 'температуры'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Fmt('B = ', size: s, color: c),
        Frac(
          num: Sub('ρ', 'абс', size: s * 0.75, color: c),
          den: Sub('ρ', 'н', size: s * 0.75, color: c),
          color: c,
        ),
        Fmt(' · 100%', size: s, color: c),
      ],
    ),
    template: const FormulaTemplate(
      type: TemplateType.fraction,
      prefix: 'B = ',
      suffix: ' · 100%',
      slotLabels: ['Числитель (Абс. плотность ρабс)', 'Знаменатель (Насыщ. плотность ρн)'],
      correctSlots: ['ρабс', 'ρн'],
      pool: ['ρабс', 'ρн', 'p', 'pн', 'm'],
    ),
  ),
  // 16
  FormulaItem(
    id: 16,
    title: 'Относительная влажность (через давление)',
    cat: 'Влажность воздуха',
    vars: 'B (влажность, %), p (парциальное давление, Па), p_н (давление насыщ. пара, Па)',
    definition: 'Отношение парциального давления пара к давлению насыщенного пара',
    defTokens: ['Отношение', 'парциального', 'давления', 'пара', 'к', 'давлению', 'насыщенного', 'пара'],
    defDistractors: ['плотности', 'атмосферного', 'температуре'],
    render: (s, c) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Fmt('B = ', size: s, color: c),
        Frac(
          num: Fmt('p', size: s * 0.8, color: c),
          den: Sub('p', 'н', size: s * 0.75, color: c),
          color: c,
        ),
        Fmt(' · 100%', size: s, color: c),
      ],
    ),
    template: const FormulaTemplate(
      type: TemplateType.fraction,
      prefix: 'B = ',
      suffix: ' · 100%',
      slotLabels: ['Числитель (Давление пара p)', 'Знаменатель (Насыщ. давление pн)'],
      correctSlots: ['p', 'pн'],
      pool: ['p', 'pн', 'ρабс', 'ρн', 'T'],
    ),
  ),
];

// ─── ХРАНИЛИЩЕ ───────────────────────────────────────────────────────────────
class HistoryEntry {
  final String date;
  final String mode;
  final int score;
  final int total;
  final int grade;
  final int timeSec;
  final int xp;

  HistoryEntry({
    required this.date,
    required this.mode,
    required this.score,
    required this.total,
    required this.grade,
    required this.timeSec,
    required this.xp,
  });

  Map<String, dynamic> toJson() => {
        'date': date,
        'mode': mode,
        'score': score,
        'total': total,
        'grade': grade,
        'timeSec': timeSec,
        'xp': xp,
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> j) => HistoryEntry(
        date: j['date'] ?? '',
        mode: j['mode'] ?? '',
        score: j['score'] ?? 0,
        total: j['total'] ?? 10,
        grade: j['grade'] ?? 2,
        timeSec: j['timeSec'] ?? 0,
        xp: j['xp'] ?? 0,
      );
}

int calcGrade(int score, int total) {
  if (total == 0) return 2;
  final p = (score / total) * 100;
  if (p >= 95) return 5;
  if (p >= 85) return 4;
  if (p >= 65) return 3;
  return 2;
}

class StorageService {
  static List<HistoryEntry> history = [];
  static int xp = 0;
  static bool isDarkMode = true;
  static bool checkUpdates = true;

  static File _getFile() {
    final fNew = File('/data/data/com.nonloft.phyduo/duo_data.json');
    if (fNew.existsSync()) return fNew;
    final fOld = File('/data/data/com.physicsduo.physics_duo/duo_data.json');
    if (fOld.existsSync()) return fOld;
    return fNew;
  }

  static void load() {
    try {
      final f = _getFile();
      if (f.existsSync()) {
        final data = jsonDecode(f.readAsStringSync());
        xp = data['xp'] ?? 0;
        isDarkMode = data['isDark'] ?? true;
        checkUpdates = data['checkUpdates'] ?? true;
        isDarkModeNotifier.value = isDarkMode;
        final list = data['history'] as List? ?? [];
        history = list.map((e) => HistoryEntry.fromJson(e)).toList();
      }
    } catch (_) {}
  }

  static void save(HistoryEntry e) {
    history.insert(0, e);
    xp += e.xp;
    _saveToFile();
  }

  static void toggleTheme() {
    isDarkMode = !isDarkMode;
    isDarkModeNotifier.value = isDarkMode;
    _saveToFile();
  }

  static void setCheckUpdates(bool val) {
    checkUpdates = val;
    _saveToFile();
  }

  static void _saveToFile() {
    try {
      final f = File('/data/data/com.nonloft.phyduo/duo_data.json');
      f.parent.createSync(recursive: true);
      f.writeAsStringSync(jsonEncode({
        'xp': xp,
        'isDark': isDarkMode,
        'checkUpdates': checkUpdates,
        'history': history.map((h) => h.toJson()).toList(),
      }));
    } catch (_) {}
  }

  static void clear() {
    history.clear();
    xp = 0;
    _saveToFile();
  }
}

// ─── ПРОВЕРКА ОБНОВЛЕНИЙ НА GITHUB ───────────────────────────────────────────
class UpdateChecker {
  static const String repoOwner = 'nonloft';
  static const String repoName = 'phyduo';

  static Future<void> check(BuildContext context, {bool manual = false}) async {
    if (!StorageService.checkUpdates && !manual) return;

    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 4);
      final req = await client.getUrl(Uri.parse('https://api.github.com/repos/$repoOwner/$repoName/releases/latest'));
      req.headers.set('User-Agent', 'PhyDuo-App');
      req.headers.set('Accept', 'application/vnd.github+json');
      final resp = await req.close().timeout(const Duration(seconds: 5));

      if (resp.statusCode == 200) {
        final body = await resp.transform(utf8.decoder).join();
        final json = jsonDecode(body) as Map<String, dynamic>;
        final latestTag = json['tag_name'] as String? ?? '';
        final releaseName = json['name'] as String? ?? latestTag;
        final releaseBody = json['body'] as String? ?? '';
        final assets = json['assets'] as List? ?? [];
        String? apkUrl;
        for (var a in assets) {
          if (a is Map && (a['name']?.toString().endsWith('.apk') ?? false)) {
            apkUrl = a['browser_download_url']?.toString();
            break;
          }
        }

        final cleanLatest = latestTag.replaceAll(RegExp(r'[^0-9.]'), '');
        final cleanCurrent = kAppVersion.replaceAll(RegExp(r'[^0-9.]'), '');

        if (_isNewer(cleanLatest, cleanCurrent)) {
          if (context.mounted) {
            _showUpdateDialog(context, releaseName, releaseBody, apkUrl);
          }
          return;
        } else if (manual) {
          if (context.mounted) {
            _showUpToDateDialog(context);
          }
          return;
        }
      } else if (manual) {
        if (context.mounted) {
          _showPrivateRepoDialog(context);
        }
        return;
      }
    } catch (_) {
      if (manual && context.mounted) {
        _showPrivateRepoDialog(context);
      }
    }
  }

  static bool _isNewer(String latest, String current) {
    final lParts = latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final cParts = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (int i = 0; i < max(lParts.length, cParts.length); i++) {
      final l = i < lParts.length ? lParts[i] : 0;
      final c = i < cParts.length ? cParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }

  static void _showPrivateRepoDialog(BuildContext context) {
    final isDark = isDarkModeNotifier.value;
    final theme = AppTheme(isDark);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: theme.border, width: 2)),
        title: Row(
          children: [
            const Icon(Icons.lock_rounded, color: kOrange, size: 24),
            const SizedBox(width: 8),
            Text('Репозиторий приватный', style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w900, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Репозиторий сейчас находится в приватной разработке.\n\nКак только приложение выйдет в публичный релиз на GitHub — автоматические обновления заработают напрямую для всех!',
              style: TextStyle(color: theme.textSecondary, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: theme.greenLight, borderRadius: BorderRadius.circular(8)),
              child: Text('Текущая версия: v$kAppVersion (актуальная)', style: TextStyle(color: theme.greenText, fontWeight: FontWeight.w800, fontSize: 12)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Понятно', style: TextStyle(color: kBlue, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  static void _showUpToDateDialog(BuildContext context) {
    final isDark = isDarkModeNotifier.value;
    final theme = AppTheme(isDark);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: theme.border, width: 2)),
        title: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: kGreen, size: 24),
            const SizedBox(width: 8),
            Text('Обновлений нет', style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w900, fontSize: 18)),
          ],
        ),
        content: Text(
          'У вас уже установлена самая последняя версия PhyDuo (v$kAppVersion).',
          style: TextStyle(color: theme.textSecondary, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отлично', style: TextStyle(color: kGreen, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  static void _showUpdateDialog(BuildContext context, String title, String body, String? apkUrl) {
    final isDark = isDarkModeNotifier.value;
    final theme = AppTheme(isDark);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: theme.border, width: 2)),
        title: Row(
          children: [
            const Icon(Icons.system_update_rounded, color: kGreen, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title, style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w900, fontSize: 18)),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Доступна новая версия приложения!', style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w800, fontSize: 14)),
              const SizedBox(height: 8),
              if (body.isNotEmpty)
                Text(body, style: TextStyle(color: theme.textSecondary, fontSize: 13, height: 1.3)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Позже', style: TextStyle(color: theme.textMuted, fontWeight: FontWeight.w700)),
          ),
          if (apkUrl != null)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kGreen,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                try {
                  Process.run('am', ['start', '-a', 'android.intent.action.VIEW', '-d', apkUrl]);
                } catch (_) {}
              },
              child: const Text('Скачать APK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
            ),
        ],
      ),
    );
  }
}

// ─── ПРИЛОЖЕНИЕ С ДИНАМИЧЕСКОЙ ТЁМНОЙ ТЕМОЙ ──────────────────────────────────
class PhysicsDuoApp extends StatelessWidget {
  const PhysicsDuoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: isDarkModeNotifier,
      builder: (context, isDark, _) {
        final theme = AppTheme(isDark);
        return MaterialApp(
          title: 'Физика Дуо',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: isDark ? Brightness.dark : Brightness.light,
            fontFamily: 'Roboto',
            scaffoldBackgroundColor: theme.bg,
            colorScheme: ColorScheme.fromSeed(
              seedColor: kGreen,
              brightness: isDark ? Brightness.dark : Brightness.light,
              surface: theme.surface,
            ),
          ),
          home: const MainShell(),
        );
      },
    );
  }
}

// ─── ГЛАВНАЯ ОБОЛОЧКА ────────────────────────────────────────────────────────
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    StorageService.load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UpdateChecker.check(context);
    });
  }

  void _openSettingsSheet(BuildContext context, AppTheme theme) {
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: theme.border, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.tune_rounded, color: theme.greenText, size: 24),
                    const SizedBox(width: 8),
                    Text('Настройки PhyDuo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: theme.textPrimary)),
                  ],
                ),
                const SizedBox(height: 14),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: kGreen,
                  title: Text('Тёмная тема', style: TextStyle(fontWeight: FontWeight.w800, color: theme.textPrimary, fontSize: 15)),
                  subtitle: Text('Переключение между светлым и тёмным оформлением', style: TextStyle(fontSize: 12, color: theme.textMuted)),
                  value: StorageService.isDarkMode,
                  onChanged: (val) {
                    setState(() => StorageService.toggleTheme());
                    setModalState(() {});
                  },
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: kGreen,
                  title: Text('Проверять обновления на GitHub', style: TextStyle(fontWeight: FontWeight.w800, color: theme.textPrimary, fontSize: 15)),
                  subtitle: Text('Автоматически проверять свежие релизы при запуске', style: TextStyle(fontSize: 12, color: theme.textMuted)),
                  value: StorageService.checkUpdates,
                  onChanged: (val) {
                    setState(() => StorageService.setCheckUpdates(val));
                    setModalState(() {});
                  },
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: kBlue, width: 2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.refresh_rounded, color: kBlue, size: 18),
                    label: const Text('Проверить обновления сейчас', style: TextStyle(color: kBlue, fontWeight: FontWeight.w900)),
                    onPressed: () {
                      Navigator.pop(ctx);
                      UpdateChecker.check(context, manual: true);
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    'PhyDuo v$kAppVersion • GitHub: nonloft/phyduo',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: theme.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openQuiz(String mode, {List<FormulaItem>? customList, int? targetCount}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizScreen(
          mode: mode,
          customList: customList,
          targetCount: targetCount,
          onComplete: (entry) {
            setState(() {
              StorageService.save(entry);
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = isDarkModeNotifier.value;
    final theme = AppTheme(isDark);

    // Добавляем ValueKey для моментального чистого ререндера при смене темы без артефактов
    final screens = [
      TestsScreen(key: ValueKey('tests_$isDark'), onStart: _openQuiz),
      HistoryScreen(key: ValueKey('history_$isDark'), onClear: () => setState(() => StorageService.clear())),
      HandbookScreen(key: ValueKey('handbook_$isDark')),
      DictationScreen(key: ValueKey('dictation_$isDark'), onStart: _openQuiz),
    ];

    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        elevation: 0,
        centerTitle: false,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: theme.greenLight, borderRadius: BorderRadius.circular(10)),
              child: Icon(Icons.science_rounded, size: 20, color: theme.greenText),
            ),
            const SizedBox(width: 8),
            Text(
              'PhyDuo',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: theme.greenText),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: theme.greenLight, borderRadius: BorderRadius.circular(6)),
              child: Text(
                'v$kAppVersion',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: theme.greenText),
              ),
            ),
          ],
        ),
        actions: [
          // Кнопка настроек и проверки обновлений
          IconButton(
            icon: Icon(
              Icons.settings_rounded,
              color: isDark ? theme.textSecondary : const Color(0xFF666666),
              size: 22,
            ),
            tooltip: 'Настройки и обновления',
            onPressed: () => _openSettingsSheet(context, theme),
          ),
          // Векторная кнопка темы (День / Ночь)
          IconButton(
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: isDark ? const Color(0xFFFFD54F) : kGray,
              size: 22,
            ),
            tooltip: isDark ? 'Включить светлую тему' : 'Включить тёмную тему',
            onPressed: () {
              setState(() {
                StorageService.toggleTheme();
              });
            },
          ),
          // Векторный бейдж огня (стрик)
          Container(
            margin: const EdgeInsets.only(right: 6),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: theme.orangeLight, borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                Icon(Icons.whatshot_rounded, size: 16, color: theme.orangeText),
                const SizedBox(width: 4),
                Text('${StorageService.history.length}',
                    style: TextStyle(fontWeight: FontWeight.w900, color: theme.orangeText, fontSize: 13)),
              ],
            ),
          ),
          // Векторный бейдж молнии (опыт)
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2E2A12) : const Color(0xFFFFFDE7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.bolt_rounded, size: 16, color: Color(0xFFFBC02D)),
                const SizedBox(width: 4),
                Text('${StorageService.xp}',
                    style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFFBC02D), fontSize: 13)),
              ],
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: theme.border, height: 1),
        ),
      ),
      body: screens[_tab],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: theme.border, width: 2)),
          color: theme.bg,
        ),
        child: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          backgroundColor: theme.bg,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: kGreen,
          unselectedItemColor: theme.textMuted,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.school_rounded), label: 'Тесты'),
            BottomNavigationBarItem(icon: Icon(Icons.leaderboard_rounded), label: 'История'),
            BottomNavigationBarItem(icon: Icon(Icons.menu_book_rounded), label: 'Формулы'),
            BottomNavigationBarItem(icon: Icon(Icons.tune_rounded), label: 'Диктант'),
          ],
        ),
      ),
    );
  }
}

// ─── ЭКРАН 1: ТЕСТЫ ──────────────────────────────────────────────────────────
class TestsScreen extends StatelessWidget {
  final void Function(String mode, {List<FormulaItem>? customList, int? targetCount}) onStart;

  const TestsScreen({super.key, required this.onStart});

  @override
  Widget build(BuildContext context) {
    final isDark = isDarkModeNotifier.value;
    final theme = AppTheme(isDark);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _gradeScaleBanner(),
        const SizedBox(height: 16),

        _duoCard(
          theme: theme,
          icon: Icons.extension_rounded,
          iconColor: kPurple,
          title: 'Дуо-Конструктор (слоты дробей)',
          badge: 'СБОРКА ДРОБЕЙ',
          badgeBg: theme.purpleLight,
          badgeColor: theme.purpleText,
          desc: 'На экране двухэтажная дробь: перетаскивай блоки в числитель и знаменатель! Все 16 формул.',
          btnText: 'Собрать формулы (16)',
          btnColor: kPurple,
          btnShadow: kPurpleDark,
          onTap: () => onStart('constructor', targetCount: 16),
        ),

        _duoCard(
          theme: theme,
          icon: Icons.auto_stories_rounded,
          iconColor: const Color(0xFF00ACC1),
          title: 'Сборка определений из слов',
          badge: 'ДУОЛИНГО СТИЛЬ',
          badgeBg: isDark ? const Color(0xFF13343B) : const Color(0xFFE0F7FA),
          badgeColor: isDark ? const Color(0xFF4DD0E1) : const Color(0xFF00838F),
          desc: 'Собери физическое определение закона из отдельных блоков-слов. 16 определений.',
          btnText: 'Собрать определения (16)',
          btnColor: const Color(0xFF00ACC1),
          btnShadow: const Color(0xFF00838F),
          onTap: () => onStart('definition', targetCount: 16),
        ),

        _duoCard(
          theme: theme,
          icon: Icons.shuffle_rounded,
          iconColor: kGreen,
          title: 'Случайный микс 50/50',
          badge: 'ЭКЗАМЕН (10)',
          badgeBg: theme.greenLight,
          badgeColor: theme.greenText,
          desc: '10 случайных вопросов вперемешку: Формула ➔ Название и Название ➔ Формула. Оценка от 2 до 5.',
          btnText: 'Начать микс (10)',
          btnColor: kGreen,
          btnShadow: kGreenDark,
          onTap: () => onStart('mix', targetCount: 10),
        ),

        _duoCard(
          theme: theme,
          icon: Icons.functions_rounded,
          iconColor: kBlue,
          title: 'Формула ➔ Название',
          badge: 'УГАДАЙ ЗАКОН',
          badgeBg: theme.blueLight,
          badgeColor: theme.blueText,
          desc: 'На экране появляется формула с двухэтажными дробями — выбери, что она выражает.',
          btnText: 'Тренировать (10)',
          btnColor: kBlue,
          btnShadow: kBlueDark,
          onTap: () => onStart('formulaToName', targetCount: 10),
        ),

        _duoCard(
          theme: theme,
          icon: Icons.edit_note_rounded,
          iconColor: kOrange,
          title: 'Название ➔ Формула',
          badge: 'ВЫБЕРИ ФОРМУЛУ',
          badgeBg: theme.orangeLight,
          badgeColor: theme.orangeText,
          desc: 'Дано название величины — выбери правильную формулу из 4 вариантов с реальными дробями.',
          btnText: 'Тренировать (10)',
          btnColor: kOrange,
          btnShadow: const Color(0xFFD67D00),
          onTap: () => onStart('nameToFormula', targetCount: 10),
        ),
      ],
    );
  }

  Widget _gradeScaleBanner() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1F2B36),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2C3E47), width: 1.5),
          boxShadow: const [BoxShadow(color: Color(0xFF10191D), offset: Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.military_tech_rounded, size: 18, color: Color(0xFFFFD54F)),
                SizedBox(width: 6),
                Text('ШКОЛЬНАЯ ШКАЛА ОЦЕНОК:',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 0.5)),
              ],
            ),
            const SizedBox(height: 8),
            ...[
              ['100-95%', 'Оценка 5 (Отлично!)'],
              ['94-85%', 'Оценка 4 (Хорошо)'],
              ['84-65%', 'Оценка 3 (Удовл.)'],
              ['< 65%', 'Оценка 2 (Не зачтено)'],
            ].map((row) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: RichText(
                    text: TextSpan(children: [
                      TextSpan(text: row[0], style: const TextStyle(color: Color(0xFFFFE082), fontWeight: FontWeight.w900, fontSize: 13)),
                      TextSpan(text: ' ➔ ${row[1]}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                    ]),
                  ),
                )),
          ],
        ),
      );

  Widget _duoCard({
    required AppTheme theme,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String badge,
    required Color badgeBg,
    required Color badgeColor,
    required String desc,
    required String btnText,
    required Color btnColor,
    required Color btnShadow,
    required VoidCallback onTap,
  }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: theme.border, width: 2),
          boxShadow: [BoxShadow(color: theme.border, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, size: 24, color: iconColor),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: theme.textPrimary))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(8)),
                child: Text(badge, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: badgeColor)),
              ),
            ]),
            const SizedBox(height: 8),
            Text(desc, style: TextStyle(fontSize: 13, color: theme.textSecondary, fontWeight: FontWeight.w600, height: 1.3)),
            const SizedBox(height: 14),
            DuoButton(label: btnText, color: btnColor, shadowColor: btnShadow, onTap: onTap),
          ],
        ),
      );
}

// ─── ЭКРАН 2: ИСТОРИЯ ────────────────────────────────────────────────────────
class HistoryScreen extends StatelessWidget {
  final VoidCallback onClear;

  const HistoryScreen({super.key, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final isDark = isDarkModeNotifier.value;
    final theme = AppTheme(isDark);

    final list = StorageService.history;
    final total = list.length;
    final avg = total == 0 ? 0.0 : list.map((e) => e.grade).reduce((a, b) => a + b) / total;

    final c5 = list.where((e) => e.grade == 5).length;
    final c4 = list.where((e) => e.grade == 4).length;
    final c3 = list.where((e) => e.grade == 3).length;
    final c2 = list.where((e) => e.grade == 2).length;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: theme.bg,
            border: Border(bottom: BorderSide(color: theme.border, width: 2)),
          ),
          child: Row(
            children: [
              Icon(Icons.history_rounded, size: 22, color: theme.textPrimary),
              const SizedBox(width: 8),
              Text('История оценок', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: theme.textPrimary)),
              const Spacer(),
              if (total > 0)
                GestureDetector(
                  onTap: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        backgroundColor: theme.surface,
                        title: Text('Очистить историю?', style: TextStyle(color: theme.textPrimary)),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Отмена')),
                          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Очистить', style: TextStyle(color: kRed))),
                        ],
                      ),
                    );
                    if (ok == true) onClear();
                  },
                  child: const Text('Очистить', style: TextStyle(color: kRed, fontWeight: FontWeight.w900, fontSize: 13)),
                ),
            ],
          ),
        ),
        if (total > 0)
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.border, width: 2),
              boxShadow: [BoxShadow(color: theme.border, offset: const Offset(0, 3))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('ВСЕГО ТЕСТОВ', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textMuted)),
                    Text('$total', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: theme.textPrimary)),
                  ]),
                ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
                    Text('СРЕДНИЙ БАЛЛ', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textMuted)),
                    Text(avg.toStringAsFixed(1), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: theme.greenText)),
                  ]),
                ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('5 / 4 / 3 / 2', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: theme.textMuted)),
                    Text('$c5 / $c4 / $c3 / $c2', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: theme.textPrimary)),
                  ]),
                ),
              ],
            ),
          ),
        Expanded(
          child: total == 0
              ? Center(
                  child: Text('История пуста.\nПройди свой первый тест!',
                      textAlign: TextAlign.center, style: TextStyle(color: theme.textMuted, fontWeight: FontWeight.w700, fontSize: 15)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: total,
                  itemBuilder: (_, i) => _historyCard(list[i], theme),
                ),
        ),
      ],
    );
  }

  Widget _historyCard(HistoryEntry e, AppTheme theme) {
    Color col = kGreen;
    Color bg = theme.greenLight;
    if (e.grade == 4) {
      col = kBlue;
      bg = theme.blueLight;
    } else if (e.grade == 3) {
      col = kOrange;
      bg = theme.orangeLight;
    } else if (e.grade == 2) {
      col = kRed;
      bg = theme.redLight;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border, width: 2),
        boxShadow: [BoxShadow(color: theme.border, offset: const Offset(0, 3))],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: Border.all(color: col, width: 3)),
            alignment: Alignment.center,
            child: Text('${e.grade}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: col)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.mode, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: theme.textPrimary)),
              Text('${e.date} • ${e.timeSec}с', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: theme.textMuted)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${e.score}/${e.total}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: col)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('+${e.xp} ', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFFFBC02D))),
                const Icon(Icons.bolt_rounded, size: 13, color: Color(0xFFFBC02D)),
              ],
            ),
          ]),
        ],
      ),
    );
  }
}

// ─── ЭКРАН 3: СПРАВОЧНИК ──────────────────────────────────────────────────────
class HandbookScreen extends StatefulWidget {
  const HandbookScreen({super.key});

  @override
  State<HandbookScreen> createState() => _HandbookScreenState();
}

class _HandbookScreenState extends State<HandbookScreen> {
  String _query = '';
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = isDarkModeNotifier.value;
    final theme = AppTheme(isDark);

    final list = kFormulas.where((f) {
      final q = _query.toLowerCase();
      return f.title.toLowerCase().contains(q) || f.vars.toLowerCase().contains(q) || f.cat.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.bg,
            border: Border(bottom: BorderSide(color: theme.border, width: 2)),
          ),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: 'Поиск формулы или переменной...',
              hintStyle: TextStyle(color: theme.textMuted),
              prefixIcon: Icon(Icons.search, color: theme.textMuted),
              filled: true,
              fillColor: theme.cardBg,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (_, i) => _handbookItem(list[i], theme),
          ),
        ),
      ],
    );
  }

  Widget _handbookItem(FormulaItem f, AppTheme theme) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.border, width: 2),
          boxShadow: [BoxShadow(color: theme.border, offset: const Offset(0, 3))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: theme.greenLight, borderRadius: BorderRadius.circular(8)),
                child: Text('№${f.id}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: theme.greenText)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(f.title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: theme.textPrimary)),
              ),
            ]),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: BoxDecoration(color: theme.cardBg, borderRadius: BorderRadius.circular(12)),
              alignment: Alignment.center,
              child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: f.render(22, theme.greenText)),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: theme.blueText),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(f.definition, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: theme.textPrimary)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(f.vars, style: TextStyle(fontSize: 11, color: theme.textSecondary, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

// ─── ЭКРАН 4: СОБСТВЕННЫЙ ДИКТАНТ ─────────────────────────────────────────────
class DictationScreen extends StatefulWidget {
  final void Function(String mode, {List<FormulaItem>? customList, int? targetCount}) onStart;

  const DictationScreen({super.key, required this.onStart});

  @override
  State<DictationScreen> createState() => _DictationScreenState();
}

class _DictationScreenState extends State<DictationScreen> {
  final Set<int> _selectedIds = kFormulas.map((f) => f.id).toSet();
  String _mode = 'constructor';

  @override
  Widget build(BuildContext context) {
    final isDark = isDarkModeNotifier.value;
    final theme = AppTheme(isDark);

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.bg,
            border: Border(bottom: BorderSide(color: theme.border, width: 2)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(
              children: [
                Icon(Icons.tune_rounded, size: 20, color: theme.textPrimary),
                const SizedBox(width: 8),
                Text('Собственный диктант', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: theme.textPrimary)),
              ],
            ),
            const SizedBox(height: 4),
            Text('Выбери формулы и режим для персональной тренировки:',
                style: TextStyle(fontSize: 12, color: theme.textSecondary, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _modePill('constructor', 'Дроби / слоты', theme),
                  const SizedBox(width: 6),
                  _modePill('definition', 'Определения', theme),
                  const SizedBox(width: 6),
                  _modePill('mix', 'Микс 50/50', theme),
                  const SizedBox(width: 6),
                  _modePill('formulaToName', 'Формула ➔ Название', theme),
                  const SizedBox(width: 6),
                  _modePill('nameToFormula', 'Название ➔ Формула', theme),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() {
                      if (_selectedIds.length == kFormulas.length) {
                        _selectedIds.clear();
                      } else {
                        _selectedIds.addAll(kFormulas.map((f) => f.id));
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: theme.blueLight, borderRadius: BorderRadius.circular(8)),
                    child: Text(
                      _selectedIds.length == kFormulas.length ? 'Снять всё' : 'Выбрать все 16',
                      style: TextStyle(fontWeight: FontWeight.w900, color: theme.blueText, fontSize: 11),
                    ),
                  ),
                ),
                const Spacer(),
                Text('Выбрано: ${_selectedIds.length} из ${kFormulas.length}',
                    style: TextStyle(fontWeight: FontWeight.w900, color: theme.greenText, fontSize: 13)),
              ],
            ),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: kFormulas.length,
            itemBuilder: (_, i) {
              final f = kFormulas[i];
              final isChecked = _selectedIds.contains(f.id);

              return GestureDetector(
                onTap: () => setState(() {
                  isChecked ? _selectedIds.remove(f.id) : _selectedIds.add(f.id);
                }),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isChecked ? theme.greenLight : theme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isChecked ? kGreen : theme.border, width: 2),
                    boxShadow: [BoxShadow(color: isChecked ? kGreenDark : theme.border, offset: const Offset(0, 3))],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: isChecked ? kGreen : theme.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isChecked ? kGreen : theme.textMuted, width: 2),
                        ),
                        child: isChecked ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${f.id}. ${f.title}',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: isChecked ? theme.greenText : theme.textPrimary)),
                          const SizedBox(height: 4),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: f.render(16, isChecked ? theme.greenText : theme.textSecondary),
                          ),
                        ]),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.bg,
            border: Border(top: BorderSide(color: theme.border, width: 2)),
          ),
          child: DuoButton(
            label: _selectedIds.isEmpty
                ? 'Выбери хотя бы 1 формулу'
                : 'Начать диктант (${_selectedIds.length} из ${kFormulas.length})',
            color: _selectedIds.isEmpty ? theme.border : kGreen,
            shadowColor: _selectedIds.isEmpty ? theme.border : kGreenDark,
            onTap: _selectedIds.isEmpty
                ? null
                : () {
                    final selectedList = kFormulas.where((f) => _selectedIds.contains(f.id)).toList();
                    widget.onStart(_mode, customList: selectedList, targetCount: selectedList.length);
                  },
          ),
        ),
      ],
    );
  }

  Widget _modePill(String id, String title, AppTheme theme) {
    final active = _mode == id;
    return GestureDetector(
      onTap: () => setState(() => _mode = id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: active ? kGreen : theme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? kGreen : theme.border, width: 2),
        ),
        alignment: Alignment.center,
        child: Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: active ? Colors.white : theme.textMuted)),
      ),
    );
  }
}

// ─── СОХРАНЁННОЕ СОСТОЯНИЕ ВОПРОСА ДЛЯ ПЕРЕХОДА НАЗАД ────────────────────────
class _SavedQuestionState {
  dynamic selectedAnswer;
  Map<int, String?> slotValues;
  List<String> poolTokens;
  List<String> defAssembled;
  List<String> defPool;
  bool checked;
  bool isAnswerCorrect;

  _SavedQuestionState({
    required this.selectedAnswer,
    required this.slotValues,
    required this.poolTokens,
    required this.defAssembled,
    required this.defPool,
    required this.checked,
    required this.isAnswerCorrect,
  });
}

// ─── МОДЕЛИ ПЕРЕТАСКИВАНИЯ МОДУЛЕЙ ──────────────────────────────────────────
class _DefTokenDrag {
  final String text;
  final int? fromIndex;
  const _DefTokenDrag({required this.text, this.fromIndex});
}

class _FormulaDragData {
  final String text;
  final int? fromSlot;
  const _FormulaDragData({required this.text, this.fromSlot});
}

// ─── ЭКРАН ТЕСТА С АНИМАЦИЯМИ, КНОПКОЙ НАЗАД И РАБОТОЙ НАД ОШИБКАМИ ─────────
class QuizScreen extends StatefulWidget {
  final String mode;
  final List<FormulaItem>? customList;
  final int? targetCount;
  final void Function(HistoryEntry entry) onComplete;

  const QuizScreen({
    super.key,
    required this.mode,
    this.customList,
    this.targetCount,
    required this.onComplete,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with TickerProviderStateMixin {
  late List<_QuizQuestion> _questions;
  int _idx = 0;
  dynamic _selectedAnswer;
  bool _checked = false;
  bool _isAnswerCorrect = false;
  final List<Map<String, dynamic>> _mistakes = [];
  final List<FormulaItem> _failedFormulas = [];
  late DateTime _startTime;

  final Map<int, String?> _slotValues = {};
  List<String> _poolTokens = [];

  final List<String> _defAssembled = [];
  List<String> _defPool = [];
  int? _selectedInsertIndex;

  // История ответов для возможности возврата к предыдущему вопросу
  final Map<int, _SavedQuestionState> _savedStates = {};
  int _navDirection = 1; // 1 = вперед, -1 = назад (для анимации слайда)

  // Контроллеры анимаций
  late AnimationController _shakeCtrl;
  late AnimationController _bounceCtrl;
  late AnimationController _drawerCtrl;

  final _rand = Random();

  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now();

    // Анимация тряски карточки при ошибке
    _shakeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
    // Анимация упругого отскока при правильном ответе
    _bounceCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    // Анимация выкатывания нижней шторки
    _drawerCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));

    _initQuestions();
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    _bounceCtrl.dispose();
    _drawerCtrl.dispose();
    super.dispose();
  }

  void _initQuestions() {
    final source = widget.customList ?? kFormulas;

    int count = source.length;
    if (widget.customList == null) {
      if (widget.targetCount != null) {
        count = min(widget.targetCount!, source.length);
      } else {
        count = (widget.mode == 'constructor' || widget.mode == 'definition') ? source.length : min(10, source.length);
      }
    }

    final shuffledSource = [...source]..shuffle(_rand);
    final chosen = shuffledSource.take(count).toList();

    _questions = chosen.map((item) {
      String direction = widget.mode;
      if (direction == 'mix') {
        direction = _rand.nextBool() ? 'formulaToName' : 'nameToFormula';
      }

      final others = (kFormulas.where((f) => f.id != item.id).toList()..shuffle(_rand)).take(3).toList();

      if (direction == 'formulaToName') {
        final options = ([item, ...others]..shuffle(_rand)).map((f) => f.title).toList();
        return _QuizQuestion(
          type: 'formulaToName',
          formula: item,
          prompt: 'Какая физическая величина или закон описывается этой формулой?',
          options: options,
          correct: item.title,
        );
      } else if (direction == 'nameToFormula') {
        final options = ([item, ...others]..shuffle(_rand)).toList();
        return _QuizQuestion(
          type: 'nameToFormula',
          formula: item,
          prompt: 'Выберите правильную формулу для величины:',
          options: options,
          correct: item.id,
        );
      } else if (direction == 'definition') {
        final all = ([...item.defTokens, ...item.defDistractors]..shuffle(_rand));
        return _QuizQuestion(
          type: 'definition',
          formula: item,
          prompt: 'Соберите формулировку физического закона из блоков-слов:',
          options: all,
          correct: item.defTokens.join(' '),
        );
      } else {
        return _QuizQuestion(
          type: 'constructor',
          formula: item,
          prompt: item.template.type == TemplateType.fraction
              ? 'Заполните числитель и знаменатель дроби:'
              : 'Вставьте недостающие блоки в формулу:',
          options: ([...item.template.pool]..shuffle(_rand)),
          correct: item.template.correctSlots,
        );
      }
    }).toList();

    _loadQuestionState(_idx);
  }

  void _saveCurrentState() {
    _savedStates[_idx] = _SavedQuestionState(
      selectedAnswer: _selectedAnswer,
      slotValues: Map<int, String?>.from(_slotValues),
      poolTokens: List<String>.from(_poolTokens),
      defAssembled: List<String>.from(_defAssembled),
      defPool: List<String>.from(_defPool),
      checked: _checked,
      isAnswerCorrect: _isAnswerCorrect,
    );
  }

  void _loadQuestionState(int index) {
    _selectedInsertIndex = null;
    if (_savedStates.containsKey(index)) {
      final s = _savedStates[index]!;
      _selectedAnswer = s.selectedAnswer;
      _slotValues.clear();
      _slotValues.addAll(s.slotValues);
      _poolTokens = List<String>.from(s.poolTokens);
      _defAssembled.clear();
      _defAssembled.addAll(s.defAssembled);
      _defPool = List<String>.from(s.defPool);
      _checked = s.checked;
      _isAnswerCorrect = s.isAnswerCorrect;
      if (_checked) {
        _drawerCtrl.value = 1.0;
      } else {
        _drawerCtrl.value = 0.0;
      }
    } else {
      _selectedAnswer = null;
      _checked = false;
      _isAnswerCorrect = false;
      _slotValues.clear();
      _poolTokens.clear();
      _defAssembled.clear();
      _defPool.clear();
      _drawerCtrl.value = 0.0;

      if (_questions.isNotEmpty) {
        final q = _questions[index];
        if (q.type == 'constructor') {
          final tmpl = q.formula.template;
          for (int i = 0; i < tmpl.correctSlots.length; i++) {
            _slotValues[i] = null;
          }
          _poolTokens = List<String>.from(q.options as List<String>);
        } else if (q.type == 'definition') {
          _defPool = List<String>.from(q.options as List<String>);
        }
      }
    }
  }

  _QuizQuestion get _cur => _questions[_idx];

  @override
  Widget build(BuildContext context) {
    final isDark = isDarkModeNotifier.value;
    final theme = AppTheme(isDark);
    final q = _cur;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        _confirmExit(theme);
      },
      child: Scaffold(
        backgroundColor: theme.bg,
        body: SafeArea(
          child: Column(
            children: [
              // Верхняя полоска навигации с кнопкой НАЗАД (к предыдущему вопросу)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    // Кнопка выхода (X)
                    GestureDetector(
                      onTap: () => _confirmExit(theme),
                      child: Icon(Icons.close_rounded, color: theme.textMuted, size: 26),
                    ),
                    const SizedBox(width: 8),

                    // КНОПКА ВОЗВРАТА К ПРЕДЫДУЩЕМУ ВОПРОСУ (←)
                    if (_idx > 0)
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          setState(() {
                            _saveCurrentState();
                            _navDirection = -1;
                            _idx--;
                            _loadQuestionState(_idx);
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: theme.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: theme.border, width: 1.5),
                          ),
                          child: Icon(Icons.arrow_back_rounded, color: theme.textPrimary, size: 18),
                        ),
                      )
                    else
                      const SizedBox(width: 32),
                    const SizedBox(width: 8),

                    // Анимированный плавный индикатор прогресса
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: (_idx + 1) / _questions.length),
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          builder: (context, val, _) => LinearProgressIndicator(
                            value: val,
                            backgroundColor: theme.border,
                            valueColor: const AlwaysStoppedAnimation(kGreen),
                            minHeight: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Счётчик вопроса (например, 3/16)
                    Text('${_idx + 1}/${_questions.length}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: theme.textMuted)),
                  ],
                ),
              ),

              // Основное содержимое с плавной анимацией смены вопроса (AnimatedSwitcher)
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: Offset(_navDirection > 0 ? 0.25 : -0.25, 0),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
                        child: child,
                      ),
                    );
                  },
                  child: SingleChildScrollView(
                    key: ValueKey<int>(_idx),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _typeBadge(q.type, theme),
                        const SizedBox(height: 8),
                        Text(q.prompt,
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: theme.textPrimary, height: 1.25)),
                        const SizedBox(height: 12),

                        // АНИМИРОВАННАЯ КАРТОЧКА: ТРЯСКА ПРИ ОШИБКЕ И ПРУЖИНА ПРИ УСПЕХЕ
                        AnimatedBuilder(
                          animation: Listenable.merge([_shakeCtrl, _bounceCtrl]),
                          builder: (context, child) {
                            final tShake = _shakeCtrl.value;
                            final shakeOffset = sin(tShake * pi * 8) * 12 * (1 - tShake);

                            final tBounce = _bounceCtrl.value;
                            final bounceScale = 1.0 + sin(tBounce * pi) * 0.06;

                            return Transform.translate(
                              offset: Offset(shakeOffset, 0),
                              child: Transform.scale(
                                scale: bounceScale,
                                child: child,
                              ),
                            );
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                            decoration: BoxDecoration(
                              color: theme.cardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _checked
                                    ? (_isAnswerCorrect ? kGreen : kRed)
                                    : theme.border,
                                width: _checked ? 2.5 : 2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: q.type == 'formulaToName'
                                ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: q.formula.render(24, theme.greenText))
                                : Text(q.formula.title,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: theme.textPrimary)),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Варианты интерактивного ответа
                        if (q.type == 'formulaToName') _buildFormulaToNameOptions(q, theme),
                        if (q.type == 'nameToFormula') _buildNameToFormulaOptions(q, theme),
                        if (q.type == 'constructor') _buildFractionTemplateConstructorUI(q, theme),
                        if (q.type == 'definition') _buildDefinitionUI(q, theme),
                      ],
                    ),
                  ),
                ),
              ),

              // Анимированный нижний выкатной ящик обратной связи
              _buildAnimatedBottomDrawer(theme),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmExit(AppTheme theme) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: theme.surface,
        title: Text('Прервать тест?', style: TextStyle(color: theme.textPrimary)),
        content: Text('Текущий результат не сохранится в истории.', style: TextStyle(color: theme.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Продолжить')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Выйти', style: TextStyle(color: kRed))),
        ],
      ),
    );
    if (ok == true && mounted) {
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  Widget _typeBadge(String type, AppTheme theme) {
    String txt = 'МИКС 50/50';
    IconData icon = Icons.shuffle_rounded;
    Color bg = theme.greenLight;
    Color fg = theme.greenText;

    if (type == 'formulaToName') {
      txt = 'ФОРМУЛА ➔ НАЗВАНИЕ';
      icon = Icons.functions_rounded;
      bg = theme.blueLight;
      fg = theme.blueText;
    } else if (type == 'nameToFormula') {
      txt = 'НАЗВАНИЕ ➔ ФОРМУЛА';
      icon = Icons.edit_note_rounded;
      bg = theme.orangeLight;
      fg = theme.orangeText;
    } else if (type == 'constructor') {
      txt = 'ШАБЛОН ДРОБИ (СЛОТЫ)';
      icon = Icons.extension_rounded;
      bg = theme.purpleLight;
      fg = theme.purpleText;
    } else if (type == 'definition') {
      txt = 'СБОРКА ОПРЕДЕЛЕНИЯ';
      icon = Icons.auto_stories_rounded;
      bg = theme.isDark ? const Color(0xFF13343B) : const Color(0xFFE0F7FA);
      fg = theme.isDark ? const Color(0xFF4DD0E1) : const Color(0xFF00838F);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(txt, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: fg, letterSpacing: 0.5)),
        ],
      ),
    );
  }

  // 1. Формула ➔ Название
  Widget _buildFormulaToNameOptions(_QuizQuestion q, AppTheme theme) {
    final list = q.options as List<String>;
    return Column(
      children: list.map((opt) {
        final isSel = _selectedAnswer == opt;
        Color borderColor = isSel ? kBlue : theme.border;
        Color bgColor = isSel ? theme.blueLight : theme.surface;
        Color textColor = isSel ? theme.blueText : theme.textPrimary;

        if (_checked) {
          if (opt == q.correct) {
            borderColor = kGreen;
            bgColor = theme.greenLight;
            textColor = theme.greenText;
          } else if (isSel) {
            borderColor = kRed;
            bgColor = theme.redLight;
            textColor = theme.redText;
          }
        }

        return GestureDetector(
          onTap: _checked
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  setState(() => _selectedAnswer = opt);
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor, width: 2),
              boxShadow: [BoxShadow(color: borderColor, offset: const Offset(0, 3))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(opt, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textColor)),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // 2. Название ➔ Формула
  Widget _buildNameToFormulaOptions(_QuizQuestion q, AppTheme theme) {
    final list = q.options as List<FormulaItem>;
    return Column(
      children: list.map((opt) {
        final isSel = _selectedAnswer == opt.id;
        Color borderColor = isSel ? kBlue : theme.border;
        Color bgColor = isSel ? theme.blueLight : theme.surface;
        Color renderColor = isSel ? theme.blueText : theme.greenText;

        if (_checked) {
          if (opt.id == q.correct) {
            borderColor = kGreen;
            bgColor = theme.greenLight;
            renderColor = theme.greenText;
          } else if (isSel) {
            borderColor = kRed;
            bgColor = theme.redLight;
            renderColor = theme.redText;
          }
        }

        return GestureDetector(
          onTap: _checked
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  setState(() => _selectedAnswer = opt.id);
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor, width: 2),
              boxShadow: [BoxShadow(color: borderColor, offset: const Offset(0, 3))],
            ),
            alignment: Alignment.center,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: opt.render(18, renderColor),
            ),
          ),
        );
      }).toList(),
    );
  }

  // 3. ШАБЛОН ДРОБИ С ПУСТЫМИ СЛОТАМИ
  Widget _buildFractionTemplateConstructorUI(_QuizQuestion q, AppTheme theme) {
    final tmpl = q.formula.template;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.border, width: 2),
            boxShadow: [BoxShadow(color: theme.border, offset: const Offset(0, 4))],
          ),
          child: Center(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    tmpl.prefix,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: theme.textPrimary, fontFamily: 'monospace'),
                  ),
                  if (tmpl.type == TemplateType.fraction)
                    _buildFractionSlots(tmpl, theme)
                  else if (tmpl.type == TemplateType.expansion)
                    _buildExpansionSlots(tmpl, theme)
                  else if (tmpl.type == TemplateType.product2)
                    _buildProduct2Slots(tmpl, theme)
                  else if (tmpl.type == TemplateType.product3)
                    _buildProduct3Slots(tmpl, theme),
                  if (tmpl.suffix != null)
                    Text(
                      tmpl.suffix!,
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: theme.textPrimary, fontFamily: 'monospace'),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),

        Row(
          children: [
            Icon(Icons.touch_app_rounded, size: 14, color: theme.textMuted),
            const SizedBox(width: 4),
            Text('ПЕРЕТАСКИВАЙ В СЛОТЫ, МЕНЯЙ ИЛИ ТАПАЙ:',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: theme.textMuted, letterSpacing: 0.5)),
            const Spacer(),
            if (_slotValues.values.any((v) => v != null) && !_checked)
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  setState(() {
                    for (int k in _slotValues.keys) {
                      final val = _slotValues[k];
                      if (val != null) {
                        _poolTokens.add(val);
                        _slotValues[k] = null;
                      }
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: theme.redLight, borderRadius: BorderRadius.circular(6)),
                  child: Row(
                    children: [
                      Icon(Icons.restart_alt_rounded, size: 12, color: theme.redText),
                      const SizedBox(width: 3),
                      Text('Сброс', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: theme.redText)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),

        // Банк токенов формулы с поддержкой возврата токена перетаскиванием
        DragTarget<_FormulaDragData>(
          onWillAcceptWithDetails: (details) => !_checked && details.data.fromSlot != null,
          onAcceptWithDetails: (details) {
            final data = details.data;
            if (data.fromSlot != null) {
              HapticFeedback.lightImpact();
              setState(() {
                _slotValues[data.fromSlot!] = null;
                _poolTokens.add(data.text);
              });
            }
          },
          builder: (context, candidateData, rejectedData) {
            final isHover = candidateData.isNotEmpty;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isHover ? theme.redLight : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isHover ? kRed : Colors.transparent, width: 2),
              ),
              child: Column(
                children: [
                  if (isHover)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.undo_rounded, size: 14, color: theme.redText),
                          const SizedBox(width: 4),
                          Text('Опустите сюда, чтобы извлечь из формулы',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: theme.redText)),
                        ],
                      ),
                    ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.center,
                    children: _poolTokens.map((tok) {
                      return Draggable<_FormulaDragData>(
                        data: _FormulaDragData(text: tok, fromSlot: null),
                        feedback: Material(
                          color: Colors.transparent,
                          child: Transform.scale(
                            scale: 1.12,
                            child: _mathBlockChip(tok, theme),
                          ),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.25,
                          child: _mathBlockChip(tok, theme),
                        ),
                        child: GestureDetector(
                          onTap: _checked
                              ? null
                              : () {
                                  HapticFeedback.lightImpact();
                                  for (int k in _slotValues.keys) {
                                    if (_slotValues[k] == null) {
                                      setState(() {
                                        _slotValues[k] = tok;
                                        _poolTokens.remove(tok);
                                      });
                                      break;
                                    }
                                  }
                                },
                          child: _mathBlockChip(tok, theme),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildFractionSlots(FormulaTemplate tmpl, AppTheme theme) {
    return IntrinsicWidth(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _dropSlot(slotIndex: 0, label: 'Числитель', currentVal: _slotValues[0], theme: theme),
          Container(
            height: 3,
            color: theme.textPrimary,
            margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          ),
          _dropSlot(slotIndex: 1, label: 'Знаменатель', currentVal: _slotValues[1], theme: theme),
        ],
      ),
    );
  }

  Widget _buildExpansionSlots(FormulaTemplate tmpl, AppTheme theme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _dropSlot(slotIndex: 0, label: tmpl.slotLabels[0], currentVal: _slotValues[0], theme: theme),
        Text(' · (1 + ', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: theme.textPrimary)),
        _dropSlot(slotIndex: 1, label: tmpl.slotLabels[1], currentVal: _slotValues[1], theme: theme),
        Text(' · Δt)', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: theme.textPrimary)),
      ],
    );
  }

  Widget _buildProduct2Slots(FormulaTemplate tmpl, AppTheme theme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _dropSlot(slotIndex: 0, label: tmpl.slotLabels[0], currentVal: _slotValues[0], theme: theme),
        Text(' · ', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: theme.textPrimary)),
        _dropSlot(slotIndex: 1, label: tmpl.slotLabels[1], currentVal: _slotValues[1], theme: theme),
      ],
    );
  }

  Widget _buildProduct3Slots(FormulaTemplate tmpl, AppTheme theme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _dropSlot(slotIndex: 0, label: tmpl.slotLabels[0], currentVal: _slotValues[0], theme: theme),
        Text(' · ', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: theme.textPrimary)),
        _dropSlot(slotIndex: 1, label: tmpl.slotLabels[1], currentVal: _slotValues[1], theme: theme),
        Text(' · ', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: theme.textPrimary)),
        _dropSlot(slotIndex: 2, label: tmpl.slotLabels[2], currentVal: _slotValues[2], theme: theme),
      ],
    );
  }

  Widget _dropSlot({
    required int slotIndex,
    required String label,
    required String? currentVal,
    required AppTheme theme,
  }) {
    return DragTarget<_FormulaDragData>(
      onWillAcceptWithDetails: (details) => !_checked,
      onAcceptWithDetails: (details) {
        final data = details.data;
        HapticFeedback.lightImpact();
        setState(() {
          if (data.fromSlot != null) {
            final from = data.fromSlot!;
            if (from != slotIndex) {
              final oldVal = _slotValues[slotIndex];
              _slotValues[slotIndex] = data.text;
              _slotValues[from] = oldVal;
            }
          } else {
            if (_slotValues[slotIndex] != null) {
              _poolTokens.add(_slotValues[slotIndex]!);
            }
            _poolTokens.remove(data.text);
            _slotValues[slotIndex] = data.text;
          }
        });
      },
      builder: (context, candidateData, rejectedData) {
        final isHover = candidateData.isNotEmpty;
        final isOccupied = currentVal != null;

        Color borderColor = isOccupied ? kGreen : (isHover ? kBlue : theme.border);
        Color bgColor = isOccupied ? theme.greenLight : (isHover ? theme.blueLight : theme.cardBg);

        if (_checked) {
          final tmpl = _cur.formula.template;
          final isCorrect = _slotValues[slotIndex] == tmpl.correctSlots[slotIndex];
          borderColor = isCorrect ? kGreen : kRed;
          bgColor = isCorrect ? theme.greenLight : theme.redLight;
        }

        Widget content;
        if (isOccupied) {
          final mathView = _renderMathSegment(
            currentVal,
            20,
            _checked
                ? (_slotValues[slotIndex] == _cur.formula.template.correctSlots[slotIndex] ? theme.greenText : theme.redText)
                : theme.greenText,
          );

          if (_checked) {
            content = mathView;
          } else {
            content = Draggable<_FormulaDragData>(
              data: _FormulaDragData(text: currentVal, fromSlot: slotIndex),
              feedback: Material(
                color: Colors.transparent,
                child: Transform.scale(
                  scale: 1.12,
                  child: _mathBlockChip(currentVal, theme),
                ),
              ),
              childWhenDragging: Opacity(
                opacity: 0.25,
                child: Text(
                  label,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: theme.textMuted),
                ),
              ),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  setState(() {
                    _poolTokens.add(currentVal);
                    _slotValues[slotIndex] = null;
                  });
                },
                child: mathView,
              ),
            );
          }
        } else {
          content = Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: isHover ? theme.blueText : theme.textMuted,
            ),
          );
        }

        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minWidth: 100, minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 2),
            boxShadow: isOccupied ? [BoxShadow(color: borderColor, offset: const Offset(0, 3))] : null,
          ),
          alignment: Alignment.center,
          child: content,
        );
      },
    );
  }

  Widget _mathBlockChip(String text, AppTheme theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: theme.chipBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.chipBorder, width: 2),
        boxShadow: [BoxShadow(color: theme.chipShadow, offset: const Offset(0, 3))],
      ),
      child: _renderMathSegment(text, 18, theme.textPrimary),
    );
  }

  // 4. СБОРКА ОПРЕДЕЛЕНИЯ ИЗ БЛОКОВ-СЛОВ (С ВСТАВКОЙ И ИЗВЛЕЧЕНИЕМ МЕЖДУ МОДУЛЯМИ)
  Widget _buildDefinitionUI(_QuizQuestion q, AppTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('СЛОТ СБОРКИ ОПРЕДЕЛЕНИЯ:',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: theme.textMuted, letterSpacing: 0.5)),
            const Spacer(),
            if (_defAssembled.isNotEmpty && !_checked) ...[
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  setState(() {
                    final last = _defAssembled.removeLast();
                    _defPool.add(last);
                    _selectedInsertIndex = null;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: theme.orangeLight, borderRadius: BorderRadius.circular(6)),
                  child: Row(
                    children: [
                      Icon(Icons.backspace_rounded, size: 12, color: theme.orangeText),
                      const SizedBox(width: 3),
                      Text('Стереть', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: theme.orangeText)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  setState(() {
                    _defPool.addAll(_defAssembled);
                    _defAssembled.clear();
                    _selectedInsertIndex = null;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: theme.redLight, borderRadius: BorderRadius.circular(6)),
                  child: Row(
                    children: [
                      Icon(Icons.restart_alt_rounded, size: 12, color: theme.redText),
                      const SizedBox(width: 3),
                      Text('Сброс', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: theme.redText)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),

        // Поле сборки определения
        DragTarget<_DefTokenDrag>(
          onWillAcceptWithDetails: (details) => !_checked,
          onAcceptWithDetails: (details) {
            final data = details.data;
            HapticFeedback.lightImpact();
            setState(() {
              if (data.fromIndex != null) {
                // Если бросили на общий контейнер изнутри, ничего не ломаем
              } else {
                _defPool.remove(data.text);
                final insertAt = _selectedInsertIndex ?? _defAssembled.length;
                _defAssembled.insert(insertAt.clamp(0, _defAssembled.length), data.text);
                _selectedInsertIndex = null;
              }
            });
          },
          builder: (context, candidateData, rejectedData) {
            final isHover = candidateData.isNotEmpty;

            return Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 88),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isHover ? theme.greenLight : theme.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isHover ? kGreen : theme.border, width: 2),
              ),
              child: _defAssembled.isEmpty
                  ? Center(
                      child: Text(
                        'Тапай по словам или перетаскивай их сюда',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: theme.textMuted, fontWeight: FontWeight.w700),
                      ),
                    )
                  : Wrap(
                      spacing: 2,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _buildDefInsertionTarget(0, theme),
                        for (int i = 0; i < _defAssembled.length; i++) ...[
                          _buildAssembledWordChip(i, _defAssembled[i], theme),
                          _buildDefInsertionTarget(i + 1, theme),
                        ],
                      ],
                    ),
            );
          },
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            Icon(Icons.touch_app_rounded, size: 14, color: theme.textMuted),
            const SizedBox(width: 4),
            Text('ДОСТУПНЫЕ СЛОВА (ТАПАЙ ИЛИ ТЯНИ):',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: theme.textMuted, letterSpacing: 0.5)),
            const Spacer(),
            Text('${_defPool.length} шт.', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: theme.textMuted)),
          ],
        ),
        const SizedBox(height: 8),

        // Банк доступных слов (поддерживает возврат слов обратно перетаскиванием)
        DragTarget<_DefTokenDrag>(
          onWillAcceptWithDetails: (details) => !_checked && details.data.fromIndex != null,
          onAcceptWithDetails: (details) {
            final data = details.data;
            if (data.fromIndex != null) {
              HapticFeedback.lightImpact();
              setState(() {
                _defAssembled.removeAt(data.fromIndex!);
                _defPool.add(data.text);
                _selectedInsertIndex = null;
              });
            }
          },
          builder: (context, candidateData, rejectedData) {
            final isHover = candidateData.isNotEmpty;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isHover ? theme.redLight : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isHover ? kRed : Colors.transparent, width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isHover)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.undo_rounded, size: 14, color: theme.redText),
                          const SizedBox(width: 4),
                          Text('Опустите сюда, чтобы вернуть слово в банк',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: theme.redText)),
                        ],
                      ),
                    ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 10,
                    children: _defPool.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final tok = entry.value;

                      return Draggable<_DefTokenDrag>(
                        data: _DefTokenDrag(text: tok, fromIndex: null),
                        feedback: Material(
                          color: Colors.transparent,
                          child: Transform.scale(
                            scale: 1.08,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: theme.chipBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: theme.chipBorder, width: 2),
                                boxShadow: [BoxShadow(color: theme.chipShadow, offset: const Offset(0, 3))],
                              ),
                              child: Text(tok, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: theme.textPrimary)),
                            ),
                          ),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.25,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                                color: theme.chipBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: theme.chipBorder, width: 2)),
                            child: Text(tok, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: theme.textPrimary)),
                          ),
                        ),
                        child: GestureDetector(
                          onTap: _checked
                              ? null
                              : () {
                                  HapticFeedback.lightImpact();
                                  setState(() {
                                    _defPool.removeAt(idx);
                                    if (_selectedInsertIndex != null) {
                                      final insertAt = _selectedInsertIndex!.clamp(0, _defAssembled.length);
                                      _defAssembled.insert(insertAt, tok);
                                      _selectedInsertIndex = insertAt + 1;
                                    } else {
                                      _defAssembled.add(tok);
                                    }
                                  });
                                },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: theme.chipBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: theme.chipBorder, width: 2),
                              boxShadow: [BoxShadow(color: theme.chipShadow, offset: const Offset(0, 3))],
                            ),
                            child: Text(tok, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: theme.textPrimary)),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // Слот вставки между модулями-словами
  Widget _buildDefInsertionTarget(int targetIdx, AppTheme theme) {
    if (_checked) return const SizedBox(width: 4);

    final isSelected = _selectedInsertIndex == targetIdx;

    return DragTarget<_DefTokenDrag>(
      onWillAcceptWithDetails: (details) => !_checked,
      onAcceptWithDetails: (details) {
        final data = details.data;
        HapticFeedback.lightImpact();
        setState(() {
          _selectedInsertIndex = null;
          if (data.fromIndex != null) {
            final from = data.fromIndex!;
            if (from == targetIdx || from == targetIdx - 1) return;
            final item = _defAssembled.removeAt(from);
            final insertAt = (targetIdx > from) ? targetIdx - 1 : targetIdx;
            _defAssembled.insert(insertAt.clamp(0, _defAssembled.length), item);
          } else {
            _defPool.remove(data.text);
            _defAssembled.insert(targetIdx.clamp(0, _defAssembled.length), data.text);
          }
        });
      },
      builder: (context, candidateData, rejectedData) {
        final isHover = candidateData.isNotEmpty;

        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() {
              _selectedInsertIndex = (_selectedInsertIndex == targetIdx) ? null : targetIdx;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: isHover ? 32 : (isSelected ? 16 : 8),
            height: 38,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: isHover
                  ? theme.greenLight
                  : (isSelected ? theme.blueLight : Colors.transparent),
              borderRadius: BorderRadius.circular(6),
              border: isHover
                  ? Border.all(color: kGreen, width: 2)
                  : (isSelected ? Border.all(color: kBlue, width: 2) : null),
            ),
            child: Center(
              child: isHover
                  ? const Icon(Icons.add_rounded, size: 18, color: kGreen)
                  : (isSelected
                      ? Container(width: 4, height: 20, decoration: BoxDecoration(color: kBlue, borderRadius: BorderRadius.circular(2)))
                      : Container(width: 2, height: 12, decoration: BoxDecoration(color: theme.border, borderRadius: BorderRadius.circular(1)))),
            ),
          ),
        );
      },
    );
  }

  // Модуль-слово в собранном предложении (можно извлечь тапом или перетаскиванием)
  Widget _buildAssembledWordChip(int idx, String tok, AppTheme theme) {
    final chipWidget = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.greenLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kGreen, width: 2),
        boxShadow: const [BoxShadow(color: kGreenDark, offset: Offset(0, 3))],
      ),
      child: Text(tok, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: theme.greenText)),
    );

    if (_checked) {
      return chipWidget;
    }

    return Draggable<_DefTokenDrag>(
      data: _DefTokenDrag(text: tok, fromIndex: idx),
      feedback: Material(
        color: Colors.transparent,
        child: Transform.scale(
          scale: 1.08,
          child: chipWidget,
        ),
      ),
      childWhenDragging: Opacity(
        opacity: 0.25,
        child: chipWidget,
      ),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          setState(() {
            _defAssembled.removeAt(idx);
            _defPool.add(tok);
            if (_selectedInsertIndex != null && _selectedInsertIndex! > idx) {
              _selectedInsertIndex = _selectedInsertIndex! - 1;
            }
          });
        },
        child: chipWidget,
      ),
    );
  }

  // АНИМИРОВАННЫЙ ВЫКАТНОЙ ЯЩИК ОБРАТНОЙ СВЯЗИ
  Widget _buildAnimatedBottomDrawer(AppTheme theme) {
    bool hasSelection = false;
    if (_cur.type == 'constructor') {
      hasSelection = _slotValues.values.every((v) => v != null);
    } else if (_cur.type == 'definition') {
      hasSelection = _defAssembled.isNotEmpty;
    } else {
      hasSelection = _selectedAnswer != null;
    }

    Color drawerBg = theme.surface;
    Color drawerBorder = theme.border;

    if (_checked) {
      if (_isAnswerCorrect) {
        drawerBg = theme.greenLight;
        drawerBorder = const Color(0xFF2E6B26);
      } else {
        drawerBg = theme.redLight;
        drawerBorder = const Color(0xFF752427);
      }
    }

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.2),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: _drawerCtrl, curve: Curves.easeOutBack)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          color: drawerBg,
          border: Border(top: BorderSide(color: drawerBorder, width: 2)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_checked) ...[
              Row(
                children: [
                  Icon(
                    _isAnswerCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                    size: 26,
                    color: _isAnswerCorrect ? theme.greenText : theme.redText,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_isAnswerCorrect ? 'Отлично!' : 'Не совсем...',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _isAnswerCorrect ? theme.greenText : theme.redText)),
                      if (!_isAnswerCorrect) ...[
                        const SizedBox(height: 4),
                        Text(
                          _cur.type == 'nameToFormula'
                              ? 'Правильно: ${_cur.formula.title}'
                              : (_cur.type == 'constructor'
                                  ? 'Правильно: ${_cur.formula.template.correctSlots.join(' / ')}'
                                  : 'Правильно: ${_cur.correct}'),
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: theme.redText),
                        ),
                      ],
                    ]),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            DuoButton(
              label: _checked ? (_idx + 1 < _questions.length ? 'Далее' : 'Завершить тест') : 'Проверить',
              color: _checked ? (_isAnswerCorrect ? kGreen : kRed) : (hasSelection ? kGreen : theme.border),
              shadowColor: _checked ? (_isAnswerCorrect ? kGreenDark : kRedDark) : (hasSelection ? kGreenDark : theme.border),
              textColor: (!hasSelection && !_checked) ? theme.textMuted : Colors.white,
              onTap: (!hasSelection && !_checked)
                  ? null
                  : () {
                      if (!_checked) {
                        _checkAnswer();
                      } else {
                        _nextQuestion();
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }

  void _checkAnswer() {
    final q = _cur;
    bool ok = false;

    if (q.type == 'constructor') {
      final tmpl = q.formula.template;
      bool allMatch = true;

      if (tmpl.type == TemplateType.fraction) {
        allMatch = (_slotValues[0] == tmpl.correctSlots[0] && _slotValues[1] == tmpl.correctSlots[1]);
      } else {
        for (int i = 0; i < tmpl.correctSlots.length; i++) {
          if (_slotValues[i] != tmpl.correctSlots[i]) {
            allMatch = false;
            break;
          }
        }
      }
      ok = allMatch;
      if (!ok) {
        final userStr = _slotValues.values.map((v) => v ?? '?').join(' / ');
        _mistakes.add({'title': q.formula.title, 'user': userStr, 'correct': tmpl.correctSlots.join(' / ')});
        if (!_failedFormulas.contains(q.formula)) {
          _failedFormulas.add(q.formula);
        }
      }
    } else if (q.type == 'definition') {
      final user = _defAssembled.join(' ');
      ok = user.trim() == (q.correct as String).trim();
      if (!ok) {
        _mistakes.add({'title': q.formula.title, 'user': user.isEmpty ? '—' : user, 'correct': q.correct});
        if (!_failedFormulas.contains(q.formula)) {
          _failedFormulas.add(q.formula);
        }
      }
    } else if (q.type == 'nameToFormula') {
      ok = _selectedAnswer == q.correct;
      if (!ok) {
        _mistakes.add({'title': q.formula.title, 'user': 'Неверный выбор', 'correct': q.formula.title});
        if (!_failedFormulas.contains(q.formula)) {
          _failedFormulas.add(q.formula);
        }
      }
    } else {
      ok = _selectedAnswer == q.correct;
      if (!ok) {
        _mistakes.add({'title': q.formula.title, 'user': _selectedAnswer ?? '—', 'correct': q.correct});
        if (!_failedFormulas.contains(q.formula)) {
          _failedFormulas.add(q.formula);
        }
      }
    }

    // Запуск сочной анимации и тактильной отдачи
    if (ok) {
      _bounceCtrl.forward(from: 0.0);
      HapticFeedback.mediumImpact();
    } else {
      _shakeCtrl.forward(from: 0.0);
      HapticFeedback.heavyImpact();
    }
    _drawerCtrl.forward(from: 0.0);

    setState(() {
      _checked = true;
      _isAnswerCorrect = ok;
      _saveCurrentState();
    });
  }

  void _nextQuestion() {
    _saveCurrentState();
    if (_idx + 1 < _questions.length) {
      setState(() {
        _navDirection = 1;
        _idx++;
        _loadQuestionState(_idx);
      });
    } else {
      _showFinalResults();
    }
  }

  void _showFinalResults() {
    // Подсчет точного финального балла на основе сохранённых состояний
    int calculatedScore = 0;
    for (int i = 0; i < _questions.length; i++) {
      if (_savedStates[i]?.isAnswerCorrect == true) {
        calculatedScore++;
      }
    }

    final total = _questions.length;
    final grade = calcGrade(calculatedScore, total);
    final timeSec = DateTime.now().difference(_startTime).inSeconds;
    final xp = calculatedScore * 15 + 10;

    String modeName = 'Случайный микс 50/50';
    if (widget.customList != null) {
      modeName = widget.customList!.length == _failedFormulas.length && _failedFormulas.isNotEmpty
          ? 'Работа над ошибками'
          : 'Собственный диктант';
    } else if (widget.mode == 'formulaToName') {
      modeName = 'Формула ➔ Название';
    } else if (widget.mode == 'nameToFormula') {
      modeName = 'Название ➔ Формула';
    } else if (widget.mode == 'constructor') {
      modeName = 'Дуо-Конструктор (слоты дробей)';
    } else if (widget.mode == 'definition') {
      modeName = 'Сборка определений';
    }

    final entry = HistoryEntry(
      date: '${DateTime.now().day.toString().padLeft(2, '0')}.${DateTime.now().month.toString().padLeft(2, '0')} ${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}',
      mode: modeName,
      score: calculatedScore,
      total: total,
      grade: grade,
      timeSec: timeSec,
      xp: xp,
    );

    widget.onComplete(entry);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          entry: entry,
          mistakes: _mistakes,
          failedFormulas: _failedFormulas,
          mode: widget.mode,
          customList: widget.customList,
          targetCount: widget.targetCount,
          onComplete: widget.onComplete,
        ),
      ),
    );
  }
}

// ─── ЭКРАН РЕЗУЛЬТАТА С «РАБОТОЙ НАД ОШИБКАМИ» ────────────────────────────────
class ResultScreen extends StatelessWidget {
  final HistoryEntry entry;
  final List<Map<String, dynamic>> mistakes;
  final List<FormulaItem> failedFormulas;
  final String mode;
  final List<FormulaItem>? customList;
  final int? targetCount;
  final void Function(HistoryEntry entry) onComplete;

  const ResultScreen({
    super.key,
    required this.entry,
    required this.mistakes,
    required this.failedFormulas,
    required this.mode,
    this.customList,
    this.targetCount,
    required this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = isDarkModeNotifier.value;
    final theme = AppTheme(isDark);

    Color col = kGreen;
    Color bg = theme.greenLight;
    String gradeTitle = 'Оценка 5 — Отлично!';
    if (entry.grade == 4) {
      col = kBlue;
      bg = theme.blueLight;
      gradeTitle = 'Оценка 4 — Хорошо!';
    } else if (entry.grade == 3) {
      col = kOrange;
      bg = theme.orangeLight;
      gradeTitle = 'Оценка 3 — Удовлетворительно';
    } else if (entry.grade == 2) {
      col = kRed;
      bg = theme.redLight;
      gradeTitle = 'Оценка 2 — Не зачтено';
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
      },
      child: Scaffold(
        backgroundColor: theme.bg,
        appBar: AppBar(
          backgroundColor: theme.bg,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.close, color: theme.textMuted, size: 28),
            onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
          ),
          centerTitle: true,
          title: Text('Результаты теста', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: theme.textPrimary)),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const SizedBox(height: 10),
                    Center(
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: Border.all(color: col, width: 4)),
                        alignment: Alignment.center,
                        child: Text('${entry.grade}', style: TextStyle(fontSize: 52, fontWeight: FontWeight.w900, color: col)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(gradeTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: col)),
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: Text('Правильно: ${entry.score} из ${entry.total} (${(entry.score / entry.total * 100).round()}%)',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: theme.textMuted)),
                    ),
                    const SizedBox(height: 20),

                    // Статистика с векторными иконками
                    Row(
                      children: [
                        _statBox('ОПЫТ', '+${entry.xp}', Icons.bolt_rounded, const Color(0xFFFBC02D), isDark ? const Color(0xFF2E2A12) : const Color(0xFFFFFDE7), theme),
                        const SizedBox(width: 8),
                        _statBox('ВРЕМЯ', '${entry.timeSec} с', Icons.timer_rounded, theme.blueText, theme.blueLight, theme),
                        const SizedBox(width: 8),
                        _statBox('ТОЧНОСТЬ', '${(entry.score / entry.total * 100).round()}%', Icons.track_changes_rounded, theme.greenText, theme.greenLight, theme),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // БЛОК «РАБОТА НАД ОШИБКАМИ» (ЕСЛИ БЫЛИ ОШИБКИ)
                    if (failedFormulas.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.orangeLight,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: kOrange, width: 2),
                          boxShadow: [BoxShadow(color: theme.border, offset: const Offset(0, 4))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(color: kOrange, borderRadius: BorderRadius.circular(10)),
                                  child: const Icon(Icons.school_rounded, color: Colors.white, size: 20),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Работа над ошибками', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: theme.orangeText)),
                                      Text('Повтори ${failedFormulas.length} формул до 100%', style: TextStyle(fontSize: 12, color: theme.textSecondary, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            DuoButton(
                              label: 'Исправить ошибки (${failedFormulas.length})',
                              color: kOrange,
                              shadowColor: const Color(0xFFD67D00),
                              onTap: () {
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) => QuizScreen(
                                      mode: mode,
                                      customList: failedFormulas,
                                      targetCount: failedFormulas.length,
                                      onComplete: onComplete,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // Разбор ошибок
                    if (mistakes.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: theme.greenLight, borderRadius: BorderRadius.circular(16)),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.verified_rounded, size: 20, color: theme.greenText),
                            const SizedBox(width: 8),
                            Text('Превосходно! Все ответы правильные!',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: theme.greenText)),
                          ],
                        ),
                      )
                    else ...[
                      Text('СПИСОК ОШИБОК:',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: theme.textMuted, letterSpacing: 0.5)),
                      const SizedBox(height: 10),
                      ...mistakes.map((m) => Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.redLight,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFF6B2225)),
                            ),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(m['title'] ?? '', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: theme.textPrimary)),
                              const SizedBox(height: 4),
                              Text('Твой ответ: ${m['user']}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.redText)),
                              const SizedBox(height: 2),
                              Text('Правильно: ${m['correct']}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: theme.greenText)),
                            ]),
                          )),
                    ],
                  ],
                ),
              ),

              // Кнопки действий
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.bg,
                  border: Border(top: BorderSide(color: theme.border, width: 2)),
                ),
                child: Column(children: [
                  DuoButton(
                    label: 'Ещё раз (новый рандом)',
                    color: kGreen,
                    shadowColor: kGreenDark,
                    onTap: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => QuizScreen(
                            mode: mode,
                            customList: customList,
                            targetCount: targetCount,
                            onComplete: onComplete,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  DuoButton(
                    label: 'В главное меню',
                    color: theme.surface,
                    shadowColor: theme.border,
                    textColor: theme.textPrimary,
                    hasBorder: true,
                    onTap: () {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statBox(String label, String value, IconData icon, Color fg, Color bg, AppTheme theme) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: fg.withValues(alpha: 0.3))),
          child: Column(children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 13, color: fg),
                const SizedBox(width: 4),
                Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: fg)),
              ],
            ),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: theme.textPrimary)),
          ]),
        ),
      );
}

// ─── ДУОЛИНГО КНОПКА (3D НАЖАТИЕ) ────────────────────────────────────────────
class DuoButton extends StatefulWidget {
  final String label;
  final Color color;
  final Color shadowColor;
  final Color textColor;
  final bool hasBorder;
  final VoidCallback? onTap;

  const DuoButton({
    super.key,
    required this.label,
    required this.color,
    required this.shadowColor,
    this.textColor = Colors.white,
    this.hasBorder = false,
    this.onTap,
  });

  @override
  State<DuoButton> createState() => _DuoButtonState();
}

class _DuoButtonState extends State<DuoButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 60),
        width: double.infinity,
        margin: EdgeInsets.only(top: _pressed ? 4 : 0),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(16),
          border: widget.hasBorder ? Border.all(color: widget.shadowColor, width: 2) : null,
          boxShadow: _pressed || !enabled
              ? []
              : [BoxShadow(color: widget.shadowColor, offset: const Offset(0, 4), blurRadius: 0)],
        ),
        alignment: Alignment.center,
        child: Text(
          widget.label.toUpperCase(),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: widget.textColor,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }
}

// Вспомогательный класс вопроса
class _QuizQuestion {
  final String type;
  final FormulaItem formula;
  final String prompt;
  final dynamic options;
  final dynamic correct;

  _QuizQuestion({
    required this.type,
    required this.formula,
    required this.prompt,
    required this.options,
    required this.correct,
  });
}
