import 'dart:ui';

/// Single flat palette for all in-code art and UI. Add colours here, never inline in screens.
class Pal {
  Pal._();

  // World
  static const skyTop = Color(0xFF8ED1FC);
  static const skyBottom = Color(0xFFE6F6FF);
  static const hillFar = Color(0xFF9AD37B);
  static const hillNear = Color(0xFF7FC36B);
  static const grass = Color(0xFFA8DB82);
  static const pavement = Color(0xFFE3D3AE);
  static const curb = Color(0xFFB89F72);
  static const shadow = Color(0x33000000);
  static const outline = Color(0xFF3B2F2F);

  // Materials
  static const brick = Color(0xFFC8553D);
  static const brickDark = Color(0xFF9E3D2B);
  static const wood = Color(0xFF8B5E3C);
  static const woodLight = Color(0xFFB98558);
  static const stone = Color(0xFFB8B8B0);
  static const stoneDark = Color(0xFF8C8C86);
  static const plaster = Color(0xFFF6E7C8);
  static const white = Color(0xFFFFFFFF);
  static const windowBlue = Color(0xFF9AD6F5);
  static const roofRed = Color(0xFFD04A3A);
  static const roofBlue = Color(0xFF4A78C2);
  static const roofTeal = Color(0xFF2F9E8F);
  static const awningRed = Color(0xFFE4572E);
  static const awningYellow = Color(0xFFF2B134);
  static const leaf = Color(0xFF4CAF50);
  static const water = Color(0xFF5BB8E8);
  static const crossRed = Color(0xFFE53935);

  // Money
  static const gold = Color(0xFFFFC107);
  static const goldDark = Color(0xFFC79100);
  static const cash = Color(0xFF58B368);
  static const cashDark = Color(0xFF2F8A47);

  // UI
  static const cream = Color(0xFFFFF6E5);
  static const panel = Color(0xFFFFFBF2);
  static const teal = Color(0xFF2A9D8F);
  static const tealDark = Color(0xFF1F7A6F);
  static const orange = Color(0xFFF4A261);
  static const ink = Color(0xFF2B2D42);
  static const inkSoft = Color(0xFF6B6F85);
  static const danger = Color(0xFFE76F51);
  static const locked = Color(0xFF9AA0A6);
  static const adBadge = Color(0xFF5C6BC0);

  // Purple theme (Round 2 bottom bar & cards)
  static const purple = Color(0xFF6F4BD1);
  static const purpleDeep = Color(0xFF3C2290);
  static const purpleDark = Color(0xFF4C2A9E);
  static const purpleLight = Color(0xFF8B6CE6);

  // Convenient UI aliases
  static const red = Color(0xFFE53935);
  static const green = Color(0xFF58B368);
  static const goldLight = Color(0xFFFFD54F);
  static const sand = Color(0xFFF6E7C8);
}
