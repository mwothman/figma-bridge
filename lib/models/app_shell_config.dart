class AppShellConfig {
  final bool hasAppBar;
  final bool hasBottomNav;
  final List<String> bottomNavTabs;
  final bool hasDrawer;
  final bool hasFab;
  final String responsiveStrategy; // 'mediaquery' | 'layoutbuilder' | 'mixed'

  const AppShellConfig({
    this.hasAppBar = true,
    this.hasBottomNav = false,
    this.bottomNavTabs = const [],
    this.hasDrawer = false,
    this.hasFab = false,
    this.responsiveStrategy = 'mixed',
  });

  AppShellConfig copyWith({
    bool? hasAppBar,
    bool? hasBottomNav,
    List<String>? bottomNavTabs,
    bool? hasDrawer,
    bool? hasFab,
    String? responsiveStrategy,
  }) {
    return AppShellConfig(
      hasAppBar: hasAppBar ?? this.hasAppBar,
      hasBottomNav: hasBottomNav ?? this.hasBottomNav,
      bottomNavTabs: bottomNavTabs ?? this.bottomNavTabs,
      hasDrawer: hasDrawer ?? this.hasDrawer,
      hasFab: hasFab ?? this.hasFab,
      responsiveStrategy: responsiveStrategy ?? this.responsiveStrategy,
    );
  }

  Map<String, dynamic> toJson() => {
        'hasAppBar': hasAppBar,
        'hasBottomNav': hasBottomNav,
        'bottomNavTabs': bottomNavTabs,
        'hasDrawer': hasDrawer,
        'hasFab': hasFab,
        'responsiveStrategy': responsiveStrategy,
      };

  factory AppShellConfig.fromJson(Map<String, dynamic> json) => AppShellConfig(
        hasAppBar: json['hasAppBar'] ?? true,
        hasBottomNav: json['hasBottomNav'] ?? false,
        bottomNavTabs: List<String>.from(json['bottomNavTabs'] ?? []),
        hasDrawer: json['hasDrawer'] ?? false,
        hasFab: json['hasFab'] ?? false,
        responsiveStrategy: json['responsiveStrategy'] ?? 'mixed',
      );
}
