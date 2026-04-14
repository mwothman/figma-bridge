import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_shell_config.dart';
import '../../models/theme_mapping.dart';
import '../../providers/app_provider.dart';
import '../../services/figma_service.dart';
import '../../widgets/common/section_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _tokenController;
  bool _tokenObscured = true;
  bool _validatingToken = false;
  String? _tokenStatus;
  bool _tokenValid = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<AppProvider>();
    _tokenController = TextEditingController(text: provider.figmaToken);
  }

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _validateAndSaveToken() async {
    final token = _tokenController.text.trim();
    if (token.isEmpty) return;

    setState(() {
      _validatingToken = true;
      _tokenStatus = null;
    });

    try {
      final service = FigmaService(token: token);
      final handle = await service.validateToken();
      if (!mounted) return;
      await context.read<AppProvider>().saveFigmaToken(token);
      setState(() {
        _tokenValid = true;
        _tokenStatus = 'Connected as $handle';
      });
    } on FigmaServiceException catch (e) {
      setState(() {
        _tokenValid = false;
        _tokenStatus = e.message;
      });
    } catch (e) {
      setState(() {
        _tokenValid = false;
        _tokenStatus = 'Validation failed: $e';
      });
    } finally {
      setState(() => _validatingToken = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FigmaTokenSection(
                controller: _tokenController,
                obscured: _tokenObscured,
                validating: _validatingToken,
                status: _tokenStatus,
                valid: _tokenValid,
                onToggleObscure: () => setState(() => _tokenObscured = !_tokenObscured),
                onValidate: _validateAndSaveToken,
              ),
              const SizedBox(height: 24),
              const _AppShellSection(),
              const SizedBox(height: 24),
              const _ThemeMappingsSection(),
              const SizedBox(height: 24),
              const _AppearanceSection(),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Figma Token Section ───────────────────────────────────────────────────

class _FigmaTokenSection extends StatelessWidget {
  final TextEditingController controller;
  final bool obscured;
  final bool validating;
  final String? status;
  final bool valid;
  final VoidCallback onToggleObscure;
  final VoidCallback onValidate;

  const _FigmaTokenSection({
    required this.controller,
    required this.obscured,
    required this.validating,
    required this.status,
    required this.valid,
    required this.onToggleObscure,
    required this.onValidate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      title: 'Figma API Token',
      subtitle: 'Get your token from Figma → Account Settings → Personal Access Tokens',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  obscureText: obscured,
                  decoration: InputDecoration(
                    labelText: 'Personal Access Token',
                    hintText: 'figd_...',
                    suffixIcon: IconButton(
                      icon: Icon(obscured ? Icons.visibility : Icons.visibility_off),
                      onPressed: onToggleObscure,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: validating ? null : onValidate,
                child: validating
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Validate & Save'),
              ),
            ],
          ),
          if (status != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  valid ? Icons.check_circle : Icons.error,
                  size: 16,
                  color: valid ? theme.colorScheme.primary : theme.colorScheme.error,
                ),
                const SizedBox(width: 6),
                Text(
                  status!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: valid ? theme.colorScheme.primary : theme.colorScheme.error,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ─── App Shell Section ─────────────────────────────────────────────────────

class _AppShellSection extends StatelessWidget {
  const _AppShellSection();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final config = provider.shellConfig;

    return SectionCard(
      title: 'App Shell Configuration',
      subtitle: 'Tell the generator what your app shell already provides so it won\'t duplicate them',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ShellToggle(
            label: 'Has AppBar',
            value: config.hasAppBar,
            onChanged: (v) => provider.saveShellConfig(config.copyWith(hasAppBar: v)),
          ),
          _ShellToggle(
            label: 'Has Bottom Navigation Bar',
            value: config.hasBottomNav,
            onChanged: (v) => provider.saveShellConfig(config.copyWith(hasBottomNav: v)),
          ),
          if (config.hasBottomNav) ...[
            const SizedBox(height: 8),
            _BottomNavTabsEditor(config: config, provider: provider),
          ],
          _ShellToggle(
            label: 'Has Drawer',
            value: config.hasDrawer,
            onChanged: (v) => provider.saveShellConfig(config.copyWith(hasDrawer: v)),
          ),
          _ShellToggle(
            label: 'Has FAB (Floating Action Button)',
            value: config.hasFab,
            onChanged: (v) => provider.saveShellConfig(config.copyWith(hasFab: v)),
          ),
          const SizedBox(height: 16),
          Text('Responsive Strategy', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'mediaquery', label: Text('MediaQuery'), icon: Icon(Icons.phone_android)),
              ButtonSegment(value: 'layoutbuilder', label: Text('LayoutBuilder'), icon: Icon(Icons.view_compact)),
              ButtonSegment(value: 'mixed', label: Text('Mixed'), icon: Icon(Icons.auto_fix_high)),
            ],
            selected: {config.responsiveStrategy},
            onSelectionChanged: (s) =>
                provider.saveShellConfig(config.copyWith(responsiveStrategy: s.first)),
          ),
        ],
      ),
    );
  }
}

class _ShellToggle extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ShellToggle({required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(label),
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
    );
  }
}

class _BottomNavTabsEditor extends StatefulWidget {
  final AppShellConfig config;
  final AppProvider provider;

  const _BottomNavTabsEditor({required this.config, required this.provider});

  @override
  State<_BottomNavTabsEditor> createState() => _BottomNavTabsEditorState();
}

class _BottomNavTabsEditorState extends State<_BottomNavTabsEditor> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _addTab() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    final tabs = [...widget.config.bottomNavTabs, name];
    widget.provider.saveShellConfig(widget.config.copyWith(bottomNavTabs: tabs));
    _controller.clear();
  }

  void _removeTab(int index) {
    final tabs = [...widget.config.bottomNavTabs]..removeAt(index);
    widget.provider.saveShellConfig(widget.config.copyWith(bottomNavTabs: tabs));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Bottom Nav Tabs', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...widget.config.bottomNavTabs.asMap().entries.map(
                  (e) => Chip(
                    label: Text(e.value),
                    onDeleted: () => _removeTab(e.key),
                  ),
                ),
            SizedBox(
              width: 160,
              child: TextField(
                controller: _controller,
                decoration: const InputDecoration(
                  hintText: 'Add tab name',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onSubmitted: (_) => _addTab(),
              ),
            ),
            IconButton.filled(
              icon: const Icon(Icons.add),
              onPressed: _addTab,
              iconSize: 18,
            ),
          ],
        ),
      ],
    );
  }
}

// ─── Theme Mappings Section ────────────────────────────────────────────────

class _ThemeMappingsSection extends StatelessWidget {
  const _ThemeMappingsSection();

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Theme Mappings',
      subtitle: 'Map Figma color hex values and text style names to Material 3 theme references',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ColorMappingsTable(),
          const SizedBox(height: 20),
          _TextStyleMappingsTable(),
        ],
      ),
    );
  }
}

class _ColorMappingsTable extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final colors = provider.themeMappings.colors;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Color Mappings', style: theme.textTheme.titleSmall),
            TextButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add'),
              onPressed: () => _showAddColorDialog(context, provider),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (colors.isEmpty)
          Text('No color mappings. Add one above.', style: theme.textTheme.bodySmall)
        else
          ...colors.asMap().entries.map((e) => _ColorMappingRow(
                index: e.key,
                mapping: e.value,
                provider: provider,
              )),
      ],
    );
  }

  void _showAddColorDialog(BuildContext context, AppProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => _AddColorMappingDialog(provider: provider),
    );
  }
}

class _ColorMappingRow extends StatelessWidget {
  final int index;
  final dynamic mapping;
  final AppProvider provider;

  const _ColorMappingRow({required this.index, required this.mapping, required this.provider});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: _parseHex(mapping.hexColor),
              border: Border.all(color: theme.colorScheme.outline),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(width: 100, child: Text(mapping.hexColor, style: theme.textTheme.bodySmall)),
          const SizedBox(width: 8),
          const Icon(Icons.arrow_forward, size: 14),
          const SizedBox(width: 8),
          Expanded(child: Text(mapping.themeReference, style: theme.textTheme.bodySmall)),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 16),
            onPressed: () {
              final colors = [...provider.themeMappings.colors]..removeAt(index);
              provider.saveThemeMappings(provider.themeMappings.copyWith(colors: colors));
            },
          ),
        ],
      ),
    );
  }

  Color _parseHex(String hex) {
    try {
      final h = hex.replaceAll('#', '');
      return Color(int.parse('FF$h', radix: 16));
    } catch (_) {
      return Colors.grey;
    }
  }
}

class _AddColorMappingDialog extends StatefulWidget {
  final AppProvider provider;
  const _AddColorMappingDialog({required this.provider});

  @override
  State<_AddColorMappingDialog> createState() => _AddColorMappingDialogState();
}

class _AddColorMappingDialogState extends State<_AddColorMappingDialog> {
  final _hexController = TextEditingController();
  String _selectedRef = 'colorScheme.primary';

  static const _colorRefs = [
    'colorScheme.primary',
    'colorScheme.onPrimary',
    'colorScheme.primaryContainer',
    'colorScheme.secondary',
    'colorScheme.onSecondary',
    'colorScheme.tertiary',
    'colorScheme.surface',
    'colorScheme.onSurface',
    'colorScheme.surfaceContainerHighest',
    'colorScheme.outline',
    'colorScheme.error',
    'colorScheme.onError',
  ];

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Color Mapping'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _hexController,
            decoration: const InputDecoration(
              labelText: 'Hex Color',
              hintText: '#6750A4',
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _selectedRef,
            decoration: const InputDecoration(labelText: 'Theme Reference'),
            items: _colorRefs
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) => setState(() => _selectedRef = v!),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final hex = _hexController.text.trim();
            if (hex.isEmpty) return;
            final colors = [
              ...widget.provider.themeMappings.colors,
              ColorMapping(hexColor: hex.startsWith('#') ? hex : '#$hex', themeReference: _selectedRef),
            ];
            widget.provider.saveThemeMappings(widget.provider.themeMappings.copyWith(colors: colors));
            Navigator.pop(context);
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}

class _TextStyleMappingsTable extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final styles = provider.themeMappings.textStyles;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Text Style Mappings', style: theme.textTheme.titleSmall),
            TextButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add'),
              onPressed: () => _showAddDialog(context, provider),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (styles.isEmpty)
          Text('No text style mappings.', style: theme.textTheme.bodySmall)
        else
          ...styles.asMap().entries.map((e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(e.value.figmaStyle, style: theme.textTheme.bodySmall)),
                    const Icon(Icons.arrow_forward, size: 14),
                    const SizedBox(width: 8),
                    Expanded(child: Text(e.value.themeReference, style: theme.textTheme.bodySmall)),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 16),
                      onPressed: () {
                        final list = [...provider.themeMappings.textStyles]..removeAt(e.key);
                        provider.saveThemeMappings(provider.themeMappings.copyWith(textStyles: list));
                      },
                    ),
                  ],
                ),
              )),
      ],
    );
  }

  void _showAddDialog(BuildContext context, AppProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => _AddTextStyleDialog(provider: provider),
    );
  }
}

class _AddTextStyleDialog extends StatefulWidget {
  final AppProvider provider;
  const _AddTextStyleDialog({required this.provider});

  @override
  State<_AddTextStyleDialog> createState() => _AddTextStyleDialogState();
}

class _AddTextStyleDialogState extends State<_AddTextStyleDialog> {
  final _figmaController = TextEditingController();
  String _selectedRef = 'textTheme.bodyMedium';

  static const _textRefs = [
    'textTheme.displayLarge',
    'textTheme.displayMedium',
    'textTheme.displaySmall',
    'textTheme.headlineLarge',
    'textTheme.headlineMedium',
    'textTheme.headlineSmall',
    'textTheme.titleLarge',
    'textTheme.titleMedium',
    'textTheme.titleSmall',
    'textTheme.bodyLarge',
    'textTheme.bodyMedium',
    'textTheme.bodySmall',
    'textTheme.labelLarge',
    'textTheme.labelMedium',
    'textTheme.labelSmall',
  ];

  @override
  void dispose() {
    _figmaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Text Style Mapping'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _figmaController,
            decoration: const InputDecoration(
              labelText: 'Figma Style Name',
              hintText: 'e.g. Headline Large',
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _selectedRef,
            decoration: const InputDecoration(labelText: 'Theme Reference'),
            items: _textRefs
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) => setState(() => _selectedRef = v!),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final figmaStyle = _figmaController.text.trim();
            if (figmaStyle.isEmpty) return;
            final styles = [
              ...widget.provider.themeMappings.textStyles,
              TextStyleMapping(figmaStyle: figmaStyle, themeReference: _selectedRef),
            ];
            widget.provider.saveThemeMappings(widget.provider.themeMappings.copyWith(textStyles: styles));
            Navigator.pop(context);
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}

// ─── Appearance Section ────────────────────────────────────────────────────

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return SectionCard(
      title: 'Appearance',
      child: SegmentedButton<ThemeMode>(
        segments: const [
          ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode)),
          ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto)),
          ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode)),
        ],
        selected: {provider.themeMode},
        onSelectionChanged: (s) => provider.saveThemeMode(s.first),
      ),
    );
  }
}
