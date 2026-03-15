# Spec 02 — Theme & Design System

## Goal
Create a Google Photos-inspired Material 3 theme with consistent colors, typography, and reusable style constants.

## Depends On
- Spec 01 (project exists)

## Files to Create/Modify

### [NEW] `lib/app/theme.dart`

Define a `AppTheme` class with a static `lightTheme` getter returning `ThemeData`.

### Design Tokens

| Token | Value | Notes |
|-------|-------|-------|
| Primary color | `Color(0xFF1A73E8)` | Google Blue |
| Surface | `Colors.white` | Clean white background |
| On-surface | `Color(0xFF202124)` | Google dark grey |
| Secondary | `Color(0xFF5F6368)` | Google grey |
| Selection accent | `Color(0xFF1A73E8)` with 20% opacity | Multi-select overlay |
| Error | `Color(0xFFD93025)` | Google red |
| Font family | `'Google Sans'` fallback `'Roboto'` | Via Google Fonts or bundled |

### Theme Configuration

```dart
class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.light(
      primary: Color(0xFF1A73E8),
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: Color(0xFF202124),
      secondary: Color(0xFF5F6368),
      error: Color(0xFFD93025),
    ),
    // App bar: white bg, no elevation, dark text
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Color(0xFF202124),
      elevation: 0,
      scrolledUnderElevation: 1,
    ),
    // Bottom nav: white bg, Google Blue selected
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: Color(0xFF1A73E8),
      unselectedItemColor: Color(0xFF5F6368),
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
    // FAB: Google Blue
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: Color(0xFF1A73E8),
      foregroundColor: Colors.white,
      shape: StadiumBorder(),
    ),
    // Cards: subtle rounded corners
    cardTheme: CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    // Input fields
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      filled: true,
      fillColor: Color(0xFFF1F3F4),
    ),
  );
}
```

### [MODIFY] `lib/main.dart`

Replace the inline `ThemeData` with:

```dart
import 'app/theme.dart';
// ...
theme: AppTheme.light,
```

## Acceptance Criteria

- [ ] `AppTheme.light` compiles and produces a valid `ThemeData`
- [ ] App bar renders white with dark text
- [ ] Bottom navigation uses Google Blue for selected item
- [ ] FAB uses Google Blue with white icon
- [ ] Input fields have rounded grey fill
